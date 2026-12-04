(* Shared core of the FE residual line DSLs. See the .mli for the contract;
   this file is the single place the line-DSL core lives (review S5), and the
   place the S2/S4/S6 policy fixes are enforced for every FE at once. *)

module Fragment = Residual_sc_fragment
module Arts = Backend_artifacts

(* -------------------------------------------------------------------------- *)
(* Token helpers                                                               *)
(* -------------------------------------------------------------------------- *)

(* M56: canonical decoder lives in Cabol_common.Hex (empty and odd-length
   input reject, matching this copy's old edge cases). *)
let decode_hex (value : string) : bytes option = Cabol_common.Hex.decode value

let strip_q_double s =
  let n = String.length s in
  if n >= 2 && s.[0] = '"' && s.[n - 1] = '"' then String.sub s 1 (n - 2)
  else s

let strip_q_any s =
  let n = String.length s in
  if n >= 2 && ((s.[0] = '"' && s.[n - 1] = '"') || (s.[0] = '\'' && s.[n - 1] = '\''))
  then String.sub s 1 (n - 2)
  else s

(* -------------------------------------------------------------------------- *)
(* The MODE directive (S4)                                                     *)
(* -------------------------------------------------------------------------- *)

type mode_directive = {
  directive_mode : Arts.residual_mode;
  directive_line : int;
}

let mode_of_argument (argument : string) :
    (Arts.residual_mode, string) result =
  (* Accept the hyphen and the underscore spelling of FIXTURE-RESIDUAL so a
     dialect need not invent a second form. *)
  match
    String.lowercase_ascii (String.map (fun c -> if c = '_' then '-' else c) argument)
  with
  | "residual" -> Ok Arts.Residual
  | "fixture-residual" -> Ok Arts.Fixture_residual
  | other ->
      Error
        (Printf.sprintf
           "residual SC surface: MODE: expected RESIDUAL or FIXTURE-RESIDUAL, \
            found %S"
           other)

type mode_scan =
  | Mode_scan_ok of (int * string) list * mode_directive option
  | Mode_scan_error of string * int

let scan_mode_lines ~mode_argument (lines : (int * string) list) : mode_scan =
  let rec loop remaining kept directive =
    match remaining with
    | [] -> Mode_scan_ok (List.rev kept, directive)
    | (line, text) :: rest -> (
        match mode_argument text with
        | None -> loop rest ((line, text) :: kept) directive
        | Some argument -> (
            match directive with
            | Some { directive_line; _ } ->
                Mode_scan_error
                  (Printf.sprintf
                     "residual SC surface: multiple MODE directives (line %d \
                      already stated one)"
                     directive_line,
                   line)
            | None -> (
                match mode_of_argument argument with
                | Ok mode ->
                    loop rest kept (Some { directive_mode = mode; directive_line = line })
                | Error message -> Mode_scan_error (message, line))))
  in
  loop lines [] None

let resolve_mode ~caller ~directive :
    (Arts.residual_mode, string * int option) result =
  match (caller, directive) with
  | None, None -> Ok Arts.Residual
  | Some mode, None -> Ok mode
  | None, Some { directive_mode; _ } -> Ok directive_mode
  | Some mode, Some { directive_mode; directive_line = _ } when mode = directive_mode ->
      Ok mode
  | Some mode, Some { directive_mode; directive_line } ->
      Error
        ( Printf.sprintf
            "residual SC surface: the source declares MODE %s (line %d) but the \
             caller requested mode %s; remove one of them"
            (Arts.string_of_residual_mode directive_mode)
            directive_line
            (Arts.string_of_residual_mode mode),
          Some directive_line )

(* -------------------------------------------------------------------------- *)
(* Route identity and route purity                                             *)
(* -------------------------------------------------------------------------- *)

type leg_class =
  | Leg_signer
  | Leg_valid
  | Leg_paid
  | Leg_count
  | Leg_mint
  | Leg_redeemer
  | Leg_always_accept
  | Leg_datum_deadline
  | Leg_datum_bound

type fe = {
  fe_id : string;
  fe_language_version : string;
  fe_diag_code : string;
  fe_filename : string;
  fe_leg_name : leg_class -> string;
}

let mint_mix_message (fe : fe) ~(offending : leg_class) : string =
  Printf.sprintf
    "residual SC surface: %s claims the Minting purpose and cannot be mixed \
     with %s (minting predicates compose with each other only; a minting \
     validator has no Spending datum or signer legs here)"
    (fe.fe_leg_name Leg_mint) (fe.fe_leg_name offending)

let always_accept_mix_message (fe : fe) : string =
  Printf.sprintf
    "%s residual SC: %s states no condition and cannot be combined with other \
     requirements"
    fe.fe_id (fe.fe_leg_name Leg_always_accept)

(* -------------------------------------------------------------------------- *)
(* Located refusal outcomes                                                    *)
(* -------------------------------------------------------------------------- *)

let error_outcome ~code ~language_id ?line ?(filename = "") (message : string) :
    Compile.compile_outcome =
  let primary =
    Option.map
      (fun line : Diagnostic.loc ->
        { filename; line_start = line; line_end = line; col_start = 1; col_end = 1 })
      line
  in
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Diagnostic.error ~code ~message ?primary ~language_id
          ~origin:Diagnostic.Parser ();
      ];
  }

let guarding_route ~code ~language_id ?(filename = "") (route : unit -> Compile.compile_outcome) :
    Compile.compile_outcome =
  try route ()
  with Invalid_argument message ->
    error_outcome ~code ~language_id ~filename
      (message
      ^ " (internal: the scanner and the compiler disagree on this route; \
         refusing instead of crashing)")

(* -------------------------------------------------------------------------- *)
(* Shared compile routes                                                       *)
(* -------------------------------------------------------------------------- *)

(* Internal control flow for a refusal discovered mid-build. Raised and caught
   inside one route call; never escapes to a caller. *)
exception Route_refusal of string

let site_of ~(filename : string) name line : Fragment.site =
  {
    Fragment.stable_name = name;
    loc =
      {
        Cabol_common.Ast.filename;
        line_start = line;
        line_end = line;
        col_start = 0;
        col_end = 0;
      };
  }

let get = function
  | Ok value -> value
  | Error error -> raise (Route_refusal (Fragment.error_message error))

(* Common tail of every route: wrap the fragment in the one-argument program
   and lower it. Byte-for-byte the tail the three forks each carried. *)
let finish_route_with ?requested_optimization (fe : fe) ~route ~(purpose : Cabol_kernel.Script_context.purpose)
    ~(residual_mode : Arts.residual_mode) (fragment : Fragment.fragment) :
    Compile.compile_outcome =
  let program =
    Cps_builder.program ~name:route ~params:[ "ctx" ]
      ~body:(Fragment.term fragment) ()
  in
  let config =
    let c = Backend_config.default () in
    {
      c with
      language_id = fe.fe_id;
      language_version = fe.fe_language_version;
      pretty = true;
      emit_source_map = false;
      residual_mode = Some residual_mode;
    }
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = fe.fe_id;
      language_version = fe.fe_language_version;
      purpose = Some purpose;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

let run_route (fe : fe) (build : unit -> Compile.compile_outcome) :
    Compile.compile_outcome =
  try build () with
  | Route_refusal message ->
      error_outcome ~code:fe.fe_diag_code ~language_id:fe.fe_id message

let compile_redeemer_route_with ?requested_optimization (fe : fe) ~(residual_mode : Arts.residual_mode)
    ~(signers : string list) ?message ?digest () : Compile.compile_outcome =
  run_route fe (fun () ->
      let site = site_of ~filename:fe.fe_filename in
      let route = fe.fe_id ^ "-fc02-redeemer" in
      let scope = get (Fragment.scope route) in
      let success =
        get (Fragment.unit_success ~scope ~site:(site "fc02-accept" 1))
      in
      let with_signers inner =
        List.fold_left
          (fun (acc, i) pkh ->
             ( get
                 (Fragment.signer_present ~scope ~context_var:"ctx"
                    ~pkh:(Bytes.of_string pkh)
                    ~site:(site (Printf.sprintf "fc02-signer-%d" i) (i + 1))
                    ~reject:(fe.fe_id ^ ": required signer is absent")
                    ~success:acc),
               i + 1 ))
          (inner, 0) signers
        |> fst
      in
      let inner = with_signers success in
      let fragment =
        match (message, digest) with
        | Some _, Some _ ->
            raise
              (Route_refusal
                 "the redeemer message and the redeemer hashlock cannot be \
                  combined")
        | None, Some digest ->
            get
              (Fragment.redeemer_hash_is ~scope ~context_var:"ctx" ~digest
                 ~site:(site "fc06-hashlock" 1)
                 ~reject:(fe.fe_id ^ ": preimage does not open the hashlock")
                 ~success:inner)
        | None, None -> inner
        | Some message, None ->
            get
              (Fragment.redeemer_message_is ~scope ~context_var:"ctx"
                 ~message:(Bytes.of_string message)
                 ~site:(site "fc02-redeemer" 1)
                 ~reject:(fe.fe_id ^ ": redeemer message does not match")
                 ~success:inner)
      in
      finish_route_with ?requested_optimization fe ~route ~purpose:Cabol_kernel.Script_context.Spending
        ~residual_mode fragment)

let compile_redeemer_route __p1 ~residual_mode ~signers ?message ?digest __p2 =
  compile_redeemer_route_with __p1 ~residual_mode ~signers ?message ?digest __p2

let compile_datum_deadline_route_with ?requested_optimization (fe : fe) ~(filename : string option)
    ~(residual_mode : Arts.residual_mode) ~(signers : string list) () :
    Compile.compile_outcome =
  run_route fe (fun () ->
      let filename =
        match filename with Some name -> name | None -> fe.fe_filename
      in
      let site = site_of ~filename in
      let route = fe.fe_id ^ "-fc01-datum-deadline" in
      let scope = get (Fragment.scope route) in
      let success =
        get (Fragment.unit_success ~scope ~site:(site "fc01-accept" 1))
      in
      let with_signers inner =
        List.fold_left
          (fun (acc, i) pkh ->
             ( get
                 (Fragment.signer_present ~scope ~context_var:"ctx"
                    ~pkh:(Bytes.of_string pkh)
                    ~site:(site (Printf.sprintf "fc01-signer-%d" i) (i + 1))
                    ~reject:(fe.fe_id ^ ": required signer is absent")
                    ~success:acc),
               i + 1 ))
          (inner, 0) signers
        |> fst
      in
      let fragment =
        get
          (Fragment.validity_lower_at_least_datum_deadline ~scope
             ~context_var:"ctx"
             ~site:(site "fc01-datum-deadline" 1)
             ~reject:
               (fe.fe_id
                ^ ": validity lower bound is before the datum deadline")
             ~success:(with_signers success))
      in
      finish_route_with ?requested_optimization fe ~route ~purpose:Cabol_kernel.Script_context.Spending
        ~residual_mode fragment)

let compile_datum_deadline_route __p1 ~filename ~residual_mode ~signers __p2 =
  compile_datum_deadline_route_with __p1 ~filename ~residual_mode ~signers __p2

let compile_mint_route_with ?requested_optimization (fe : fe) ~(residual_mode : Arts.residual_mode)
    ~(mint_one : bool) ~(authority : (string * int) option) () :
    Compile.compile_outcome =
  run_route fe (fun () ->
      let site = site_of ~filename:fe.fe_filename in
      let route = fe.fe_id ^ "-fc04-mint" in
      let scope = get (Fragment.scope route) in
      let success =
        get (Fragment.unit_success ~scope ~site:(site "fc04-accept" 1))
      in
      let with_mint inner =
        if not mint_one then inner
        else
          get
            (Fragment.minting_exactly_one_token ~scope ~context_var:"ctx"
               ?max_policies:None ?ti_fields_var:None
               ~site:(site "fc04-mint-one" 2)
               ~reject:(fe.fe_id ^ ": policy must mint exactly one token")
               ?fail_term:None ~success:inner)
      in
      let with_authority inner =
        match authority with
        | None -> inner
        | Some (tx_id, index) ->
            get
              (Fragment.minting_authority_input_spent ~scope ~context_var:"ctx"
                 ~tx_id:(Bytes.of_string tx_id) ~index ?max_inputs:None
                 ?ti_fields_var:None
                 ~site:(site "fc04-authority" 3)
                 ~reject:
                   (fe.fe_id ^ ": authority reference must be spent exactly once")
                 ?fail_term:None ~success:inner)
      in
      let fragment = with_authority (with_mint success) in
      finish_route_with ?requested_optimization fe ~route ~purpose:Cabol_kernel.Script_context.Minting
        ~residual_mode fragment)

(* -------------------------------------------------------------------------- *)
(* Source-literal keyhash parity                                               *)
(* -------------------------------------------------------------------------- *)

let compile_mint_route __p1 ~residual_mode ~mint_one ~authority __p2 =
  compile_mint_route_with __p1 ~residual_mode ~mint_one ~authority __p2

let normalize_source_keyhash ~(line : int) (literal : string) :
    (string, string * int) result =
  if String.length literal <> 56 then Ok literal
  else
    match decode_hex literal with
    | Some bytes -> Ok (Bytes.to_string bytes)
    | None ->
        Error
          ( Printf.sprintf
              "residual SC surface: the 56-character keyhash %S is not \
               hexadecimal; a keyhash is 56 hex characters (28 bytes)"
              literal,
            line )

(* Lane 89 B4 (FAM-2): the strict keyhash entry point. Only exact-56-hex
   decodes; everything else is a located refusal. Additive: the teaching
   passthrough in [normalize_source_keyhash] is untouched for the family
   languages that still use it. *)
let normalize_source_keyhash_strict ~(line : int) ~(what : string)
    (literal : string) : (string, string * int) result =
  if String.length literal <> 56 then
    Error
      ( Printf.sprintf
          "%s needs a 56-hex-character keyhash (28 bytes); got %S — bare \
           labels and short strings are not keys"
          what literal,
        line )
  else
    match decode_hex literal with
    | Some bytes -> Ok (Bytes.to_string bytes)
    | None ->
        Error
          ( Printf.sprintf
              "%s: the 56-character keyhash %S is not hexadecimal; a keyhash \
               is 56 hex characters (28 bytes)"
              what literal,
            line )

let normalize_source_txid ~(line : int) (literal : string) :
    (string, string * int) result =
  if String.length literal <> 64 then Ok literal
  else
    match decode_hex literal with
    | Some bytes -> Ok (Bytes.to_string bytes)
    | None ->
        Error
          ( Printf.sprintf
              "residual SC surface: the 64-character TxId %S is not \
               hexadecimal; a TxId is 64 hex characters (32 bytes)"
              literal,
            line )
