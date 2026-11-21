(* M31: narrowing sub-surface, split verbatim from residual_sc_surface.ml.
   The shared pre-pass and helpers come from [Residual_sc_legs]; the TARGET
   token classifier ([record_target_of_token]) is shared with the record
   sub-surface, exactly as in the pre-split monolith. *)
open Residual_sc_legs
open Residual_sc_record
(* -------------------------------------------------------------------------- *)
(* m8: the narrowing route — one argument, paths from it, narrowing as the    *)
(* single operation that proves a constructor.                               *)
(*                                                                            *)
(* The record route above models the V3 argument as three peers (PURPOSE,     *)
(* DATUM TYPE, REDEEMER). This route models what the ledger actually passes:  *)
(* one ScriptContext named by the source (CONTEXT <name> AS SCRIPTCONTEXT),   *)
(* reached only by paths (CTX.TX.SIGNATORIES, CTX.REDEEMER), with one         *)
(* operation — WITH <path> AS <variant-or-record> ... END WITH — that proves  *)
(* a constructor and opens its fields into the body's scope. It appears       *)
(* twice in a vesting source: CTX.SCRIPT is a six-way sum (the narrowing      *)
(* states the purpose and is the S-02 gate), and the Spending DATUM field is  *)
(* a Maybe (the narrowing proves Just and the declared record's shape).       *)
(*                                                                            *)
(* The ledger shape is never restated here: every path and variant is         *)
(* resolved against Cabol_common.Ledger_v3, which takes its indices from      *)
(* Plutus_v3. The surface maps its spellings onto the ledger's names          *)
(* (KEYHASH onto PubKeyHash, TIME onto PosixTime) and matches both            *)
(* case-insensitively, COBOL-style.                                           *)
(* -------------------------------------------------------------------------- *)

module L = Cabol_common.Ledger_v3


(** The element kinds a declared record field can carry. KEYHASH is the
    ledger's PubKeyHash, TIME its PosixTime; the backend decodes one as bytes
    and the other as an integer, which is why only these two are spellable. *)
type narrow_kind = Narrow_keyhash | Narrow_time

type narrow_field = {
  nf_name : string;
  nf_kind : narrow_kind;
  nf_index : int;  (** position in the TYPE declaration = position in the Constr *)
}

(** A contract record type, declared by TYPE <Record> <field> AS <kind>, … *)
type narrow_record = {
  nr_name : string;
  nr_line : int;
  nr_fields : narrow_field list;
}

(** Which walk a narrowed record's fields bind through: the spending datum
    (inside the Maybe, so binding it proves Just) or the redeemer. *)
type record_origin = Origin_datum | Origin_redeemer

(** A field reference a leg's operand resolved to. *)
type field_ref = { fr_origin : record_origin; fr_index : int; fr_name : string }

(** A resolved leg operand. Literals are spelled as themselves (a quoted key,
    an integer); everything else names a value the source opened or projected
    by path, and the lowering binds it exactly once. *)
type narrow_op =
  | Op_key of string  (** a quoted literal key *)
  | Op_int of int  (** an integer literal *)
  | Op_field of field_ref  (** a field a record narrowing opened *)
  | Op_redeemer  (** CTX.REDEEMER read bare; the leg picks the decode *)
  | Op_ref_id  (** the spending TxOutRef's transaction id *)
  | Op_ref_index  (** the spending TxOutRef's output index *)
  | Op_policy  (** this script's own CurrencySymbol *)

type narrow_leg =
  | Leg_in of narrow_op * int  (** <operand> IN <list of keys> *)
  | Leg_validity of narrow_op * int  (** <posix time path> >= <operand> *)

(** The raw shape of a source: declarations plus a tree of WITH bodies. *)
type raw_item =
  | Raw_in of string * string * int  (* operand, keys path *)
  | Raw_validity of string * string * int  (* time path, operand *)
  | Raw_accept of int
  | Raw_with of raw_with

and raw_with = {
  rw_subject : string;
  rw_target : string;
  rw_line : int;
  rw_items : raw_item list;
}

type narrow_program = {
  np_target : Cabol_backend.Backend_config.target;
  np_context_name : string;
  np_context_line : int;
  np_head_line : int;
  np_records : narrow_record list;
  np_root : raw_item list;
}

let narrow_kind_of_token token =
  match String.uppercase_ascii token with
  | "KEYHASH" -> Some Narrow_keyhash
  | "TIME" -> Some Narrow_time
  | _ -> None

let ledger_element_of_kind = function
  | Narrow_keyhash -> L.PubKeyHash
  | Narrow_time -> L.PosixTime

(** A leg compares keys (the bytes family) or times (the int family); the
    families say which backend decode an element supports, nothing about the
    ledger's shape. *)
let element_is_bytes = function
  | L.Bytes | L.PubKeyHash | L.CurrencySymbol -> true
  | _ -> false

let element_is_int = function
  | L.Integer | L.PosixTime | L.Lovelace -> true
  | _ -> false

let field_ci (def : L.record_def) name =
  List.find_opt (fun f -> ci_equal f.L.name name) def.L.fields

let variant_ci name =
  List.find_opt (fun v -> ci_equal v.L.variant_name name) L.script_info

(** The ledger's type names, derived from Ledger_v3 rather than listed here:
    the records reachable from ScriptContext's fields, plus the six variants.
    A contract TYPE that reuses one of these names is refused — those names
    are supplied by the version, not the author's to declare. *)
let ledger_type_names =
  let rec ty_names ty acc =
    match ty with
    | L.Record name -> (
        match L.record name with
        | Some def ->
            if List.mem name acc then acc
            else
              List.fold_left
                (fun a f -> ty_names f.L.ty a)
                (name :: acc) def.L.fields
        | None -> acc)
    | L.List_of t | L.Maybe_of t -> ty_names t acc
    | L.Element _ | L.Sum _ -> acc
  in
  let records =
    ty_names (L.Record L.script_context.L.record_name) [] |> List.rev
  in
  records @ List.map (fun v -> v.L.variant_name) L.script_info

let is_ledger_type_name name =
  List.exists (fun n -> ci_equal n name) ledger_type_names

(** Does a source spell the narrowing route? Keyed on lines only this route
    accepts: a WITH line, an END WITH line, or the named CONTEXT declaration
    (its second token is a name, where the record route's second token is
    AS). The teaching grammar has no WITH, and its TYPE lines are
    TYPE <name> IS ENUM …, which no narrowing source writes. *)
let is_narrowing_candidate (src : string) : bool =
  src |> String.split_on_char '\n'
  |> List.exists (fun line ->
         if is_noise line then false
         else
           match line_tokens line |> List.map String.uppercase_ascii with
           | "WITH" :: _ | [ "END"; "WITH" ] -> true
           | "CONTEXT" :: _ :: "AS" :: _ -> true
           | _ -> false)

let is_narrow_keyword token =
  match String.uppercase_ascii token with
  | "PLUTUS" | "TYPE" | "CONTEXT" | "SCRIPTCONTEXT" | "WITH" | "AS" | "END"
  | "REQUIRE" | "IN" | "ACCEPT" | "PROGRAM" | "KEYHASH" | "TIME"
  | "PURPOSE" | "DATUM" | "REDEEMER" | "IGNORED" ->
      true
  | _ -> false

let is_valid_narrow_name token =
  token <> ""
  && not (String.contains token '.')
  && not (String.contains token '"')
  && not (is_narrow_keyword token)

(** Parse a narrowing-route source into a [narrow_program], or a located
    error. The line walk builds the WITH tree and enforces the purely textual
    rules (block structure, one ACCEPT, nothing after it but its END WITHs);
    everything about names, paths and types is the resolver's job below. *)
let parse_narrowing_program (lines : (int * string) list) :
    (narrow_program, string * int option) result =
  let ( >>= ) v f = match v with Error e -> Error e | Ok x -> f x in
  let context : (string * int) option ref = ref None in
  let plutus : (Cabol_backend.Backend_config.target * int) option ref =
    ref None
  in
  let program_line : int option ref = ref None in
  let records : narrow_record list ref = ref [] in
  let root : raw_item list ref = ref [] in
  (* WITH stack: the node under construction plus its reversed item list. *)
  let stack : (raw_with * raw_item list ref) list ref = ref [] in
  let accept_line : int option ref = ref None in
  let add_item item =
    match !stack with
    | (_, items) :: _ -> items := item :: !items
    | [] -> root := item :: !root
  in
  let parse_type_line ~line record_name rest =
    (* rest: the tokens after TYPE <Record>; comma-split like the record
       route's DATUM TYPE so "KEYHASH," stays one kind token. *)
    let current : narrow_field list ref = ref [] in
    let outcome =
      String.split_on_char ',' (String.concat " " rest)
      |> List.fold_left
           (fun acc segment ->
             if acc <> Ok () then acc
             else
               match line_tokens segment with
               | [ name; as_tok; kind ]
                 when String.uppercase_ascii as_tok = "AS" -> (
                   match narrow_kind_of_token kind with
                   | None ->
                       Error
                         ( Printf.sprintf
                             "TYPE field %S has kind %S; expected KEYHASH or \
                              TIME"
                             name kind,
                           Some line )
                   | Some kind ->
                       if
                         List.exists (fun f -> ci_equal f.nf_name name)
                           !current
                       then
                         Error
                           ( Printf.sprintf "duplicate field name %S" name,
                             Some line )
                       else (
                         current :=
                           !current
                           @ [
                               {
                                 nf_name = name;
                                 nf_kind = kind;
                                 nf_index = List.length !current;
                               };
                             ];
                         Ok ()))
               | _ ->
                   Error
                     ( Printf.sprintf
                         "malformed TYPE field %S; expected <field> AS <kind>"
                         (String.trim segment),
                       Some line ))
           (Ok ())
    in
    match outcome with
    | Error e -> Error e
    | Ok () ->
        if !current = [] then
          Error
            ("a TYPE declaration needs at least one <field> AS <kind>",
             Some line)
        else if
          List.exists (fun r -> ci_equal r.nr_name record_name) !records
        then
          Error
            ( Printf.sprintf "multiple TYPE declarations for %S" record_name,
              Some line )
        else if is_ledger_type_name record_name then
          Error
            ( Printf.sprintf
                "%S is a ledger type supplied by PLUTUS V3; a contract TYPE \
                 needs a name of its own"
                record_name,
              Some line )
        else (
          records :=
            !records
            @ [ { nr_name = record_name; nr_line = line; nr_fields = !current } ];
          Ok ())
  in
  let walk (acc : (unit, string * int option) result) (lineno, line) =
    if acc <> Ok () then acc
    else
      let toks = line_tokens line in
      let ut = List.map String.uppercase_ascii toks in
      let in_block = !stack <> [] in
      (* Once ACCEPT closed the program, only the END WITHs that lead out of
         its blocks may follow. *)
      let closing =
        match ut with [ "END"; "WITH" ] -> true | _ -> false
      in
      if !accept_line <> None && not closing then
        Error (Printf.sprintf "source after final ACCEPT %S" line, Some lineno)
      else
        match ut with
        | "PROGRAM" :: _ when !program_line = None && not in_block ->
            program_line := Some lineno;
            Ok ()
        | "PROGRAM" :: _ ->
            Error ("multiple PROGRAM lines", Some lineno)
        | "PLUTUS" :: _ when in_block ->
            Error
              ("the PLUTUS declaration must precede the first WITH",
               Some lineno)
        | [ "PLUTUS"; version ] -> (
            match !plutus with
            | Some _ -> Error ("multiple PLUTUS declarations", Some lineno)
            | None -> (
                match record_target_of_token version with
                | Some target ->
                    plutus := Some (target, lineno);
                    Ok ()
                | None ->
                    Error
                      ( Printf.sprintf
                          "unknown Plutus version %S; expected V1, V2 or V3"
                          version,
                        Some lineno )))
        | "PLUTUS" :: _ ->
            Error (Printf.sprintf "malformed PLUTUS line %S" line, Some lineno)
        | "CONTEXT" :: _ when in_block ->
            Error
              ("the CONTEXT declaration must precede the first WITH",
               Some lineno)
        | "CONTEXT" :: name :: "AS" :: [ "SCRIPTCONTEXT" ] -> (
            match !context with
            | Some _ -> Error ("multiple CONTEXT declarations", Some lineno)
            | None ->
                if not (is_valid_narrow_name name) then
                  Error
                    ( Printf.sprintf "invalid context name %S" name,
                      Some lineno )
                else if is_ledger_type_name name then
                  Error
                    ( Printf.sprintf
                        "the context name may not reuse the ledger type name \
                         %S"
                        name,
                      Some lineno )
                else (
                  context := Some (name, lineno);
                  Ok ()))
        | "CONTEXT" :: "AS" :: _ ->
            Error
              ( "the narrowing route names the argument: CONTEXT <name> AS \
                 SCRIPTCONTEXT",
                Some lineno )
        | "CONTEXT" :: _ ->
            Error
              ( Printf.sprintf "malformed CONTEXT declaration %S" line,
                Some lineno )
        | "TYPE" :: _ :: _ when in_block ->
            Error
              ("TYPE declarations belong before the first WITH", Some lineno)
        | "TYPE" :: record_name :: rest -> (
            match parse_type_line ~line:lineno record_name rest with
            | Ok () -> Ok ()
            | Error _ as e -> e)
        | [ "TYPE" ] ->
            Error
              ("TYPE needs a record name and fields; expected TYPE <Record> \
                <field> AS KEYHASH|TIME, …",
               Some lineno)
        | [ "WITH"; subject; as_tok; target ]
          when String.uppercase_ascii as_tok = "AS" ->
            if String.contains subject '"' then
              Error
                ( Printf.sprintf "invalid WITH subject %S" subject,
                  Some lineno )
            else if not (is_valid_narrow_name target) then
              Error
                ( Printf.sprintf "invalid WITH target %S" target,
                  Some lineno )
            else (
              stack :=
                ( {
                    rw_subject = subject;
                    rw_target = target;
                    rw_line = lineno;
                    rw_items = [];
                  },
                  ref [] )
                :: !stack;
              Ok ())
        | "WITH" :: _ ->
            Error
              ( Printf.sprintf
                  "malformed WITH line %S; expected WITH <path> AS <variant \
                   or record>"
                  line,
                Some lineno )
        | [ "END"; "WITH" ] -> (
            match !stack with
            | (node, items) :: rest ->
                stack := rest;
                add_item (Raw_with { node with rw_items = List.rev !items });
                Ok ()
            | [] -> Error ("END WITH without a matching WITH", Some lineno))
        | "REQUIRE" :: _ when not in_block ->
            Error ("a REQUIRE belongs inside a WITH body", Some lineno)
        | [ "ACCEPT" ] when not in_block ->
            Error ("ACCEPT belongs inside a WITH body", Some lineno)
        | [ "ACCEPT" ] -> (
            match !accept_line with
            | Some _ -> Error ("multiple ACCEPT lines", Some lineno)
            | None ->
                accept_line := Some lineno;
                add_item (Raw_accept lineno);
                Ok ())
        | "ACCEPT" :: _ ->
            Error
              ( Printf.sprintf "trailing tokens after ACCEPT %S" line,
                Some lineno )
        | "REQUIRE" :: _ :: "IN" :: [ _ ] ->
            add_item (Raw_in (List.nth toks 1, List.nth toks 3, lineno));
            Ok ()
        | "REQUIRE" :: _ :: ">=" :: [ _ ] ->
            add_item
              (Raw_validity (List.nth toks 1, List.nth toks 3, lineno));
            Ok ()
        | "REQUIRE" :: ("HAS_SIGNER" | "TX_LOWER_BOUND") :: _ ->
            Error
              ( "HAS_SIGNER and TX_LOWER_BOUND hide the path they read; write \
                 REQUIRE <key> IN CTX.TX.SIGNATORIES and REQUIRE \
                 CTX.TX.VALIDITY.FROM >= <time>",
                Some lineno )
        | "REQUIRE" :: _ ->
            Error
              ( Printf.sprintf
                  "malformed REQUIRE %S; expected REQUIRE <key> IN <keys> or \
                   REQUIRE <time> >= <time>"
                  line,
                Some lineno )
        | ("PURPOSE" | "DATUM" | "REDEEMER") :: _ ->
            Error
              ( "the narrowing route has no PURPOSE, DATUM or REDEEMER \
                 declarations: WITH <context>.SCRIPT AS <variant> states the \
                 purpose, and the datum and redeemer are paths from the named \
                 argument",
                Some lineno )
        | _ ->
            Error
              ( Printf.sprintf "unknown line (not allowed on this route) %S"
                  line,
                Some lineno )
  in
  let finish () =
    let head_line = Option.value ~default:1 !program_line in
    (match !stack with
    | (node, _) :: _ ->
        Error
          ( Printf.sprintf
              "WITH opened at line %d is never closed (missing END WITH)"
              node.rw_line,
            Some node.rw_line )
    | [] -> Ok ())
    >>= fun () ->
    (match !plutus with
    | Some (target, _) -> Ok target
    | None ->
        Error
          ( "the source declares no Plutus version; write PLUTUS V3 before \
             the requirements",
            Some head_line ))
    >>= fun target ->
    (match !context with
    | Some (name, line) -> Ok (name, line)
    | None ->
        Error
          ( "the source names no argument; write CONTEXT <name> AS \
             SCRIPTCONTEXT",
            Some head_line ))
    >>= fun (name, line) ->
    (match !accept_line with
    | Some _ -> Ok ()
    | None -> Error ("missing ACCEPT inside a WITH body", None))
    >>= fun () ->
    Ok
      {
        np_target = target;
        np_context_name = name;
        np_context_line = line;
        np_head_line = head_line;
        np_records = !records;
        np_root = List.rev !root;
      }
  in
  List.fold_left walk (Ok ()) lines >>= fun () -> finish ()

(* -------------------------------------------------------------------------- *)
(* Resolution: paths against Ledger_v3, the three scope rules, and the S-02   *)
(* exactly-once narrowing.                                                    *)
(* -------------------------------------------------------------------------- *)

type scope_entry = {
  se_name : string;
  se_ty : L.ty;
  se_prov : se_prov;
  se_line : int;
}

and se_prov =
  | Prov_context  (** the declared argument name *)
  | Prov_variant of L.variant_def  (** a field the variant narrowing opened *)
  | Prov_record of record_origin * narrow_field
      (** a field a record narrowing opened *)

type resolved_narrowing = {
  rs_target : Cabol_backend.Backend_config.target;
  rs_purpose : Cabol_kernel.Script_context.purpose;
  rs_purpose_line : int;
  rs_context_name : string;
  rs_context_line : int;
  rs_datum_records : (narrow_record * int) list;
  rs_redeemer_records : (narrow_record * int) list;
  rs_redeemer_value : (Cabol_backend.Residual_sc_fragment.datum_element * int)
    option;
  rs_ref_id : int option;
  rs_ref_index : int option;
  rs_policy : int option;
  rs_legs : (narrow_leg * int) list;
}

let purpose_of_variant_name name =
  match String.uppercase_ascii name with
  | "MINTING" -> Some Cabol_kernel.Script_context.Minting
  | "SPENDING" -> Some Cabol_kernel.Script_context.Spending
  | "REWARDING" -> Some Cabol_kernel.Script_context.Rewarding
  | "CERTIFYING" -> Some Cabol_kernel.Script_context.Certifying
  | "VOTING" -> Some Cabol_kernel.Script_context.Voting
  | "PROPOSING" -> Some Cabol_kernel.Script_context.Proposing
  | _ -> None

(** Resolve a dotted path against the scope and the ledger: the head must be
    a name in scope, every later segment a field of the record the path has
    reached. Fails at the first segment that is not a name, not a field, or
    not a record at all — with a message saying which. *)
let resolve_segments (scope : scope_entry list) (segments : string list) :
    (L.ty * scope_entry, string) result =
  match segments with
  | [] -> Error "an empty path names nothing"
  | head :: tail -> (
      match List.find_opt (fun e -> ci_equal e.se_name head) scope with
      | None -> Error (Printf.sprintf "%S is not a name in scope" head)
      | Some entry -> (
          let rec walk ty segs =
            match segs with
            | [] -> Ok ty
            | seg :: rest -> (
                match ty with
                | L.Record name -> (
                    match L.record name with
                    | Some def -> (
                        match field_ci def seg with
                        | Some f -> walk f.L.ty rest
                        | None ->
                            Error
                              (Printf.sprintf "%s has no field %S" name seg))
                    | None ->
                        Error (Printf.sprintf "unknown record type %s" name))
                | L.Sum name ->
                    Error
                      (Printf.sprintf
                         "%S is a %s; narrow it first: WITH … AS <variant>" seg
                         name)
                | L.Maybe_of t ->
                    Error
                      (Printf.sprintf
                         "%S is a Maybe %s; narrow it to a record first" seg
                         (L.string_of_ty t))
                | L.Element e ->
                    Error
                      (Printf.sprintf "%S is a single %s; it has no fields" seg
                         (L.element_name e))
                | L.List_of t ->
                    Error
                      (Printf.sprintf
                         "%S is a list of %s; no leg reaches into a list" seg
                         (L.string_of_ty t)))
          in
          match walk entry.se_ty tail with
          | Error m -> Error m
          | Ok ty -> Ok (ty, entry)))

(** A hint listing the names a failure could have used, so an unresolved name
    teaches rather than only refuses. *)
let scope_names_hint (scope : scope_entry list) =
  match
    List.filter_map
      (fun e ->
        match e.se_prov with
        | Prov_variant _ | Prov_record _ -> Some e.se_name
        | Prov_context -> None)
      scope
  with
  | [] -> ""
  | names ->
      " (names in scope: "
      ^ String.concat ", " (List.sort_uniq compare names)
      ^ ")"

(** Resolve one parsed program: check every path and operand against
    Ledger_v3 and the scope rules, and collect the bindings and legs the
    lowering needs. *)
let resolve_narrowing_program (np : narrow_program) :
    (resolved_narrowing, string * int option) result =
  let ( >>= ) v f = match v with Error e -> Error e | Ok x -> f x in
  let fail line message = Error (message, Some line) in
  let find_record name =
    List.find_opt (fun r -> ci_equal r.nr_name name) np.np_records
  in
  let script : (L.variant_def * int) option ref = ref None in
  let datum_records : (narrow_record * int) list ref = ref [] in
  let redeemer_records : (narrow_record * int) list ref = ref [] in
  let redeemer_value :
      (Cabol_backend.Residual_sc_fragment.datum_element * int) option ref =
    ref None
  in
  let ref_id : int option ref = ref None in
  let ref_index : int option ref = ref None in
  let policy : int option ref = ref None in
  let legs : (narrow_leg * int) list ref = ref [] in
  (* Shadowing is reported, not silently rebound: every name a narrowing
     opens is checked against the enclosing scope first, and the diagnostic
     names the line the shadowed name came from. *)
  let check_shadow scope line opened =
    match
      List.find_opt
        (fun e -> List.exists (fun s -> ci_equal s.se_name e.se_name) scope)
        opened
    with
    | Some clash -> (
        match
          List.find_opt (fun s -> ci_equal s.se_name clash.se_name) scope
        with
        | Some outer ->
            Error
              ( Printf.sprintf
                  "name %S opened here shadows the name opened at line %d; \
                   rename one"
                  clash.se_name outer.se_line,
                Some line )
        | None -> Error ("shadowed name " ^ clash.se_name, Some line))
    | None -> Ok opened
  in
  let open_record scope line origin target =
    match find_record target with
    | None ->
        fail line
          (Printf.sprintf
             "no TYPE declares %S; declare it before the WITH that names it"
             target)
    | Some record ->
        let opened =
          List.map
            (fun f ->
              {
                se_name = f.nf_name;
                se_ty = L.Element (ledger_element_of_kind f.nf_kind);
                se_prov = Prov_record (origin, f);
                se_line = line;
              })
            record.nr_fields
        in
        check_shadow scope line opened >>= fun opened ->
        (match origin with
        | Origin_datum -> datum_records := !datum_records @ [ (record, line) ]
        | Origin_redeemer ->
            redeemer_records := !redeemer_records @ [ (record, line) ]);
        Ok opened
  in
  (* An operand of a leg. [bytes_wanted] says which family the leg compares:
     IN a key list wants bytes, a time comparison wants an integer. *)
  let resolve_operand ~line ~bytes_wanted (scope : scope_entry list) token :
      (narrow_op, string * int option) result =
    let quoted =
      String.length token >= 2
      && token.[0] = '"'
      && token.[String.length token - 1] = '"'
    in
    if quoted then
      if bytes_wanted then
        let key = String.sub token 1 (String.length token - 2) in
        if key = "" then Error ("an empty key quotes nothing", Some line)
        else
          (* Lane 89 B4 (FAM-2): 56 hex characters decode to the 28
             real bytes; anything else quoted here is a located
             refusal — bare labels and short strings are not keys.
             Unquoted operands resolve through the WITH scope below. *)
          match Dsl.normalize_source_keyhash_strict ~line ~what:"IN" key with
          | Ok key -> Ok (Op_key key)
          | Error (msg, err_line) -> Error (msg, Some err_line)
      else
        Error
          ( Printf.sprintf "%S is a key; a time is written as a number" token,
            Some line )
    else
      match int_of_string_opt token with
      | Some n ->
          if bytes_wanted then
            Error
              ( Printf.sprintf
                  "%s is a number; IN compares keys — quote a literal as \
                   \"…\" or name one a WITH opened"
                  token,
                Some line )
          else Ok (Op_int n)
      | None -> (
          let segments = String.split_on_char '.' token in
          match resolve_segments scope segments with
          | Error m ->
              Error
                ( m ^ scope_names_hint scope
                  ^ (if bytes_wanted then
                       "; to compare a literal key, quote it (\"…\")"
                     else ""),
                  Some line )
          | Ok (ty, head) -> (
              match (segments, head.se_prov, ty) with
              | [ _ ], Prov_record (origin, field), L.Element _ ->
                  let fits =
                    match (field.nf_kind, bytes_wanted) with
                    | Narrow_keyhash, true | Narrow_time, false -> true
                    | _ -> false
                  in
                  if fits then
                    Ok
                      (Op_field
                         {
                           fr_origin = origin;
                           fr_index = field.nf_index;
                           fr_name = field.nf_name;
                         })
                  else
                    Error
                      ( Printf.sprintf
                          "field %S is %s; this leg needs a %s"
                          field.nf_name
                          (match field.nf_kind with
                          | Narrow_keyhash -> "KEYHASH"
                          | Narrow_time -> "TIME")
                          (if bytes_wanted then "KEYHASH" else "TIME"),
                        Some line )
              | [ _ ], Prov_variant v, L.Element L.CurrencySymbol
                when String.equal v.L.variant_name "Minting" ->
                  if bytes_wanted then (
                    if !policy = None then policy := Some line;
                    Ok Op_policy)
                  else
                    Error
                      ("POLICY is a CurrencySymbol (a key), not a time",
                       Some line )
              | [ _; seg ], Prov_variant v,
                ((L.Element (L.Bytes | L.Integer)) as e)
                when String.equal v.L.variant_name "Spending" -> (
                  match (String.uppercase_ascii seg, e) with
                  | "ID", L.Element L.Bytes ->
                      if bytes_wanted then (
                        if !ref_id = None then ref_id := Some line;
                        Ok Op_ref_id)
                      else
                        Error
                          ("REF.ID is the transaction id (a key), not a time",
                           Some line )
                  | "INDEX", L.Element L.Integer ->
                      if bytes_wanted then
                        Error
                          ("REF.INDEX is a number; IN compares keys", Some line)
                      else (
                        if !ref_index = None then ref_index := Some line;
                        Ok Op_ref_index)
                  | _ -> Error ("TxOutRef has only ID and INDEX", Some line))
              | _, Prov_context, L.Element L.Data -> (
                  match segments with
                  | [ _; second ] when ci_equal second "redeemer" -> (
                      (* Reading the redeemer bare picks its decode from the
                         leg; two legs reading it two ways is a shape
                         contradiction, and a narrowed redeemer is a record
                         whose fields, not itself, must be read. *)
                      match !redeemer_records with
                      | _ :: _ ->
                          Error
                            ( "the redeemer is narrowed to a record; read the \
                               fields that opened",
                              Some line )
                      | [] -> (
                          let element =
                            if bytes_wanted then
                              Cabol_backend.Residual_sc_fragment.Datum_bytes
                            else
                              Cabol_backend.Residual_sc_fragment.Datum_int
                          in
                          match !redeemer_value with
                          | Some (used, used_line) when used <> element ->
                              Error
                                ( Printf.sprintf
                                    "CTX.REDEEMER is read two ways (line %d \
                                     reads it as %s); a value has one shape"
                                    used_line
                                    (if used = Cabol_backend.Residual_sc_fragment.Datum_bytes
                                     then "a key"
                                     else "a time"),
                                  Some line )
                          | Some _ -> Ok Op_redeemer
                          | None ->
                              redeemer_value := Some (element, line);
                              Ok Op_redeemer ))
                  | _ ->
                      Error
                        ( "this path is undecoded Data; declare a TYPE and \
                           narrow it to read it",
                          Some line ))
              | _, _, L.Element L.Data ->
                  Error
                    ( "this value is undecoded Data; declare a TYPE and \
                       narrow it to read it",
                      Some line )
              | _, _, L.Element e
                when (bytes_wanted && element_is_int e)
                       || (not bytes_wanted && element_is_bytes e) ->
                  Error
                    ( Printf.sprintf
                        "%S is a %s; this leg compares %s"
                        token (L.element_name e)
                        (if bytes_wanted then "keys" else "times"),
                      Some line )
              | _, _, L.Element _ ->
                  Error
                    ( Printf.sprintf
                        "no leg binds %S yet; IN binds a name a WITH opened, \
                         CTX.REDEEMER, REF.ID or POLICY, and a time leg binds \
                         those plus a number"
                        token,
                      Some line )
              | _, _, (L.Record _ | L.Sum _ | L.Maybe_of _ | L.List_of _) ->
                  Error
                    ( Printf.sprintf "%S is a %s, not a value a leg compares"
                        token (L.string_of_ty ty),
                      Some line )))
  in
  let rec walk_items scope items =
    List.fold_left
      (fun acc item -> if acc <> Ok () then acc else walk_item scope item)
      (Ok ()) items
  and walk_item scope item =
    match item with
    | Raw_accept _ -> Ok ()
    | Raw_in (lhs_tok, rhs_tok, line) -> (
        (* The right of IN names where the keys live; it must be a path to a
           list of keys — under V3 that is <ctx>.TX.SIGNATORIES. *)
        match resolve_segments scope (String.split_on_char '.' rhs_tok) with
        | Error m -> fail line m
        | Ok (rhs_ty, _) -> (
            match rhs_ty with
            | L.List_of (L.Element e) when element_is_bytes e -> Ok e
            | ty ->
                fail line
                  (Printf.sprintf
                     "IN needs a list of keys; %S is a %s" rhs_tok
                     (L.string_of_ty ty)))
        >>= fun _ ->
        resolve_operand ~line ~bytes_wanted:true scope lhs_tok
        >>= fun op ->
        legs := !legs @ [ (Leg_in (op, line), line) ];
        Ok ())
    | Raw_validity (lhs_tok, rhs_tok, line) -> (
        match resolve_segments scope (String.split_on_char '.' lhs_tok) with
        | Error m -> fail line m
        | Ok (lhs_ty, _) -> (
            match lhs_ty with
            | L.Element e when element_is_int e -> Ok e
            | L.Record name when ci_equal name "Bound" -> Ok L.Integer
            | ty ->
                fail line
                  (Printf.sprintf
                     "the left of >= must name a time; %S is a %s" lhs_tok
                     (L.string_of_ty ty)))
        >>= fun _ ->
        resolve_operand ~line ~bytes_wanted:false scope rhs_tok
        >>= fun op ->
        legs := !legs @ [ (Leg_validity (op, line), line) ];
        Ok ())
    | Raw_with node -> (
        let segs = String.split_on_char '.' node.rw_subject in
        match resolve_segments scope segs with
        | Error m ->
            fail node.rw_line
              (m ^ scope_names_hint scope
               ^ "; names come from the argument and the fields WITH blocks \
                  open")
        | Ok (subject_ty, head_entry) -> (
            match subject_ty with
            | L.Sum _ -> (
                (* Narrowing the script states the purpose — exactly once,
                   and nothing else in the source can disagree with it. *)
                match variant_ci node.rw_target with
                | None ->
                    fail node.rw_line
                      (Printf.sprintf
                         "unknown variant %S; ScriptInfo is one of %s"
                         node.rw_target
                         (String.concat ", "
                            (List.map (fun v -> v.L.variant_name) L.script_info)))
                | Some variant -> (
                    match !script with
                    | Some (_, first_line) ->
                        fail node.rw_line
                          (Printf.sprintf
                             "the script is narrowed twice (line %d already \
                              did); a program states one purpose"
                             first_line)
                    | None ->
                        let opened =
                          List.map
                            (fun f ->
                              {
                                se_name = f.L.name;
                                se_ty = f.L.ty;
                                se_prov = Prov_variant variant;
                                se_line = node.rw_line;
                              })
                            variant.L.variant_fields
                        in
                        check_shadow scope node.rw_line opened
                        >>= fun opened ->
                        script := Some (variant, node.rw_line);
                        walk_items (scope @ opened) node.rw_items))
            | L.Maybe_of (L.Element L.Data) -> (
                (* The Maybe is a sum like any other: narrowing the datum
                   proves Just and the declared record's shape, and the
                   binding of the record's fields is the proof. *)
                open_record scope node.rw_line Origin_datum node.rw_target
                >>= fun opened ->
                walk_items (scope @ opened) node.rw_items)
            | L.Element L.Data -> (
                let is_redeemer_path =
                  match head_entry.se_prov with
                  | Prov_context -> (
                      match segs with
                      | [ _; second ] -> ci_equal second "redeemer"
                      | _ -> false)
                  | _ -> false
                in
                if is_redeemer_path then
                  open_record scope node.rw_line Origin_redeemer
                    node.rw_target
                  >>= fun opened ->
                  walk_items (scope @ opened) node.rw_items
                else
                  fail node.rw_line
                    "narrowing claims a Data value the walk can decode; only \
                     the spending datum (a Maybe) and the redeemer narrow to \
                     a record")
            | _ ->
                fail node.rw_line
                  (Printf.sprintf
                     "narrowing proves a constructor; %S is a %s"
                     node.rw_subject (L.string_of_ty subject_ty))))
  in
  walk_items
    [
      {
        se_name = np.np_context_name;
        se_ty = L.Record L.script_context.L.record_name;
        se_prov = Prov_context;
        se_line = np.np_context_line;
      };
    ]
    np.np_root
  >>= fun () ->
  (match !script with
  | Some (variant, line) -> Ok (variant, line)
  | None ->
      Error
        ( Printf.sprintf
            "the script is never narrowed; write WITH %s.SCRIPT AS <variant> \
             … END WITH — the narrowing states the purpose"
            np.np_context_name,
          Some np.np_context_line ))
  >>= fun (variant, purpose_line) ->
  match purpose_of_variant_name variant.L.variant_name with
  | Some purpose ->
      Ok
        {
          rs_target = np.np_target;
          rs_purpose = purpose;
          rs_purpose_line = purpose_line;
          rs_context_name = np.np_context_name;
          rs_context_line = np.np_context_line;
          rs_datum_records = !datum_records;
          rs_redeemer_records = !redeemer_records;
          rs_redeemer_value = !redeemer_value;
          rs_ref_id = !ref_id;
          rs_ref_index = !ref_index;
          rs_policy = !policy;
          rs_legs = !legs;
        }
  | None -> Error ("unknown purpose for " ^ variant.L.variant_name, None)

(* -------------------------------------------------------------------------- *)
(* Lowering: the narrowing gates the program (declare_purpose, outermost so  *)
(* it wins over anything a leg records), the bindings prove the constructors  *)
(* the source narrowed, and the legs compose conjunctively inside them.       *)
(* -------------------------------------------------------------------------- *)

(** The binder environment the legs look their operands up in. A record's
    fields are ALL bound, in declaration order — the binding is the proof
    the narrowing claimed, so it happens whether or not a leg reads the
    field. That is what makes a narrowed Maybe datum reject a Nothing. *)
type narrow_binders = {
  b_fields : ((record_origin * int) * string) list;
  b_redeemer : string option;
  b_ref_id : string option;
  b_ref_index : string option;
  b_policy : string option;
}

let compile_narrowing_program_with ?requested_optimization ?(residual_mode = Arts.Residual) ?output_file
    ?filename ?source (rs : resolved_narrowing) =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let fail message =
    invalid_arg ("adabasic narrowing: " ^ message)
  in
  let loc line =
    {
      Cabol_common.Ast.filename =
        Option.value filename ~default:"adabasic-residual-sc.abas";
      line_start = line;
      line_end = line;
      col_start = 0;
      col_end = 0;
    }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function
    | Ok value -> value
    | Error error -> fail (Fragment.error_message error)
  in
  let guard =
    match rs.rs_purpose with
    | Cabol_kernel.Script_context.Spending -> Fragment.Guard_spending
    | Cabol_kernel.Script_context.Minting -> Fragment.Guard_minting
    | Cabol_kernel.Script_context.Rewarding -> Fragment.Guard_rewarding
    | Cabol_kernel.Script_context.Certifying -> Fragment.Guard_certifying
    | Cabol_kernel.Script_context.Voting -> Fragment.Guard_voting
    | Cabol_kernel.Script_context.Proposing -> Fragment.Guard_proposing
  in
  let element_of_kind = function
    | Narrow_keyhash -> Fragment.Datum_bytes
    | Narrow_time -> Fragment.Datum_int
  in
  let scope = get (Fragment.scope "adabasic-scriptcontext-narrowing") in
  let accept =
    get (Fragment.unit_success ~scope ~site:(site "narrow-accept" 1))
  in
  let pending_fields =
    List.concat_map
      (fun (origin, records) ->
        List.concat_map
          (fun (r, line) ->
            List.map (fun f -> (origin, f, line)) r.nr_fields)
          records)
      [ (Origin_datum, rs.rs_datum_records);
        (Origin_redeemer, rs.rs_redeemer_records) ]
  in
  let rec chain (b : narrow_binders) (k : narrow_binders -> Fragment.fragment) :
      Fragment.fragment =
    if b.b_redeemer = None && rs.rs_redeemer_value <> None then
      let element, line = Option.get rs.rs_redeemer_value in
      get
        (Fragment.with_redeemer_value ~purpose:guard ~scope
           ~context_var:"ctx" ~element
           ~site:(site "narrow-redeemer-bind" line)
           ~reject:"adabasic: the redeemer is unreadable"
           ~body:(fun binder ->
             Ok (chain { b with b_redeemer = Some binder } k)))
    else if b.b_policy = None && rs.rs_policy <> None then
      let line = Option.get rs.rs_policy in
      get
        (Fragment.with_minting_policy ~scope ~context_var:"ctx"
           ~site:(site "narrow-policy-bind" line)
           ~reject:"adabasic: this script's policy id is unreadable"
           ~body:(fun binder ->
             Ok (chain { b with b_policy = Some binder } k)))
    else if b.b_ref_id = None && rs.rs_ref_id <> None then
      let line = Option.get rs.rs_ref_id in
      get
        (Fragment.with_spending_ref_field ~scope ~context_var:"ctx" ~index:0
           ~element:Fragment.Datum_bytes
           ~site:(site "narrow-ref-id-bind" line)
           ~reject:"adabasic: the spent output reference is unreadable"
           ~body:(fun binder ->
             Ok (chain { b with b_ref_id = Some binder } k)))
    else if b.b_ref_index = None && rs.rs_ref_index <> None then
      let line = Option.get rs.rs_ref_index in
      get
        (Fragment.with_spending_ref_field ~scope ~context_var:"ctx" ~index:1
           ~element:Fragment.Datum_int
           ~site:(site "narrow-ref-index-bind" line)
           ~reject:"adabasic: the spent output reference is unreadable"
           ~body:(fun binder ->
             Ok (chain { b with b_ref_index = Some binder } k)))
    else
      let rec chain_fields b pending k =
        match pending with
        | [] -> k b
        | (origin, f, line) :: rest -> (
            let bind ~site ~reject build =
              get
                (build ~scope ~context_var:"ctx" ~index:f.nf_index
                   ~element:(element_of_kind f.nf_kind) ~site ~reject
                   ~body:(fun binder ->
                     Ok
                       (chain_fields
                          { b with b_fields = ((origin, f.nf_index), binder) :: b.b_fields }
                          rest k)))
            in
            match origin with
            | Origin_datum ->
                bind
                  ~site:(site (Printf.sprintf "narrow-datum-%d-bind" f.nf_index) line)
                  ~reject:
                    (Printf.sprintf
                       "adabasic: the datum is absent or its field %S is \
                        unreadable"
                       f.nf_name)
                  Fragment.with_datum_field
            | Origin_redeemer ->
                bind
                  ~site:
                    (site
                       (Printf.sprintf "narrow-redeemer-%d-bind" f.nf_index)
                       line)
                  ~reject:
                    (Printf.sprintf
                       "adabasic: the redeemer is not the record this source \
                        declares (field %S is unreadable)"
                       f.nf_name)
                  (Fragment.with_redeemer_field ~purpose:guard ~d2_checks:false))
      in
      chain_fields b pending_fields k
  in
  let binder_var (b : narrow_binders) = function
    | Op_key _ | Op_int _ -> fail "a literal operand has no binder"
    | Op_redeemer -> (
        match b.b_redeemer with
        | Some v -> v
        | None -> fail "the redeemer is used but was not bound")
    | Op_ref_id -> (
        match b.b_ref_id with
        | Some v -> v
        | None -> fail "REF.ID is used but was not bound")
    | Op_ref_index -> (
        match b.b_ref_index with
        | Some v -> v
        | None -> fail "REF.INDEX is used but was not bound")
    | Op_policy -> (
        match b.b_policy with
        | Some v -> v
        | None -> fail "POLICY is used but was not bound")
    | Op_field fr -> (
        match
          List.assoc_opt (fr.fr_origin, fr.fr_index) b.b_fields
        with
        | Some v -> v
        | None -> fail ("field " ^ fr.fr_name ^ " is used but was not bound"))
  in
  let legs_frag (b : narrow_binders) =
    List.fold_left
      (fun (acc, index) (leg, line) ->
        match leg with
        | Leg_in (op, _) -> (
            let leg_site =
              site (Printf.sprintf "narrow-in-%d" index) line
            in
            match op with
            | Op_key key ->
                ( get
                    (Fragment.signer_present_d2 ~scope ~context_var:"ctx"
                       ~pkh:(Bytes.of_string key) ~site:leg_site
                       ~reject:"adabasic: the required signer is absent"
                       ~d2_checks:
                         (Cabol_common.Check_policy.d2_checks_wanted
                            requested_optimization)
                       ~success:acc),
                  index + 1 )
            | op ->
                ( get
                    (Fragment.signer_present_bound_d2 ~scope ~context_var:"ctx"
                       ~pkh_var:(binder_var b op) ~site:leg_site
                       ~reject:"adabasic: the required signer is absent"
                       ~d2_checks:
                         (Cabol_common.Check_policy.d2_checks_wanted
                            requested_optimization)
                       ~success:acc),
                  index + 1 ))
        | Leg_validity (op, _) -> (
            let leg_site =
              site (Printf.sprintf "narrow-validity-%d" index) line
            in
            match op with
            | Op_int deadline ->
                ( get
                    (Fragment.validity_starts_at_or_after_d2 ~scope
                       ~context_var:"ctx" ~deadline ~site:leg_site
                       ~d2_checks:
                         (Cabol_common.Check_policy.d2_checks_wanted
                            requested_optimization)
                       ~reject:
                         "adabasic: the validity range starts before the \
                          deadline"
                       ~success:acc),
                  index + 1 )
            | op ->
                ( get
                    (Fragment.validity_starts_at_or_after_bound_d2 ~scope
                       ~context_var:"ctx" ~deadline_var:(binder_var b op)
                       ~d2_checks:
                         (Cabol_common.Check_policy.d2_checks_wanted
                            requested_optimization)
                       ~site:leg_site
                       ~reject:
                         "adabasic: the validity range starts before the \
                          deadline"
                       ~success:acc),
                  index + 1 ))
      )
      (accept, 0) rs.rs_legs
      |> fst
  in
  let fragment =
    get
      (Fragment.declare_purpose ~purpose:guard ~scope ~context_var:"ctx"
         ~site:(site "narrow-purpose" rs.rs_purpose_line)
         ~reject:
           (Printf.sprintf
              "adabasic: the script does not run for the %s purpose"
              (Cabol_kernel.Script_context.purpose_to_string rs.rs_purpose))
         ~success:
           (chain
              {
                b_fields = [];
                b_redeemer = None;
                b_ref_id = None;
                b_ref_index = None;
                b_policy = None;
              }
              legs_frag))
  in
  (* Spending boundary: the spent output reference is checked explicitly
     before any body or REF.ID / REF.INDEX projection, also when the
     program never reads it. Lane 63: the discharged guard proves the
     per-purpose ScriptInfo payload shape the program may leave unread
     in its own walk, instead of a separate pre-walk ahead of it. The
     fused gate checks first-level Data kinds, TxOutRef / Credential /
     Maybe envelopes, TxCert / Voter / GovernanceAction tag bounds and
     the full ProposalProcedure shape; datum contents inside Just stay
     readers' business, as do per-variant arities (the envelope-only
     law). Lane 63r2: the fused gate's TxOutRef leg proves exactly the
     spent-ref law (Constr 0 [bytes; integer], exact arity 2, null-proven
     at every step), so the separate spent-ref prefix is dead code on
     this route: running it outside the gate faulted short
     ScriptContext/ScriptInfo envelopes in raw tailList/headList steps
     before the gate's named checks ran (-O1 kind move, review r1 B1).
     The prefix stays for the GEN-7 core route (Basic_spent_ref.guard),
     which has no fused gate. The narrowing route refuses [--unchecked]
     outright, so the unconditional gate matches the route contract. *)
  let gated_body = Fragment.term ~payload:true fragment in
  let raw_program =
    Cabol_backend.Cps_builder.program ~name:"adabasic-scriptcontext-narrowing"
      ~params:[ "ctx" ]
      ~body:gated_body
      ()
  in
  let program, source_map_locs =
    match output_file with
    | None -> raw_program, None
    | Some output_file ->
        let explicit = get (Fragment.to_source_map_locs ~output_file fragment) in
        match filename, source with
        | Some path, Some content ->
            let program_loc : Cabol_common.Ast.loc =
              {
                filename = path;
                line_start = 1;
                line_end = 1;
                col_start = 1;
                col_end = 1;
              }
            in
            let program, locs =
              Basic_signer_runtime.Cps_spans.attach_program ~program_loc
                ~explicit ~filename:path ~source:content raw_program
            in
            program, Some locs
        | _ -> raw_program, Some explicit
  in
  let config =
    let c = Cabol_backend.Backend_config.default () in
    {
      c with
      target = rs.rs_target;
      language_id = "adabasic";
      language_version = "0.0.0";
      pretty = true;
      emit_source_map = Option.is_some source_map_locs;
      residual_mode = Some residual_mode;
    }
  in
  let input : Cabol_backend.Backend_input.t =
    {
      program;
      source_files =
        (match filename, source with
        | Some path, Some content -> [ { path; content = Some content } ]
        | _ -> []);
      field_strategy = No_fields;
      language_id = "adabasic";
      language_version = "0.0.0";
      purpose = Some rs.rs_purpose;
      source_map_locs;
    }
  in
  Cabol_backend.Compile.compile_from_cps ?requested_optimization config input

let compile_narrowing_program ?residual_mode ?output_file ?filename ?source __p1 =
  compile_narrowing_program_with ?residual_mode ?output_file ?filename ?source __p1

(* PARITY-GATED ROUTE ARM (lane 89 r2, FAM-1 parity rule): the narrowing
   lowering above is shared by the compiling route (gate off, as on main)
   and the retirement diagnostic (gate armed at parity). The facade owns
   the gate and the message so every route names the same forward
   surface; this arm only executes the branch. *)
let route_narrowing_source ~retire ~retired_message ?requested_optimization
    ~residual_mode ?output_file ?filename ~lines src =
  if retire then
    let line =
      match lines with
      | (first, _) :: _ -> Some first
      | [] -> None
    in
    Some
      (Dsl.error_outcome ~code:"ABAS-SURFACE-RETIRED" ~language_id:"adabasic"
         ?line ?filename retired_message)
  else
    (* PARITY GAP: the narrowing route compiles as on main. The record
       and legacy routes below are untouched and still take everything
       they ever took. The compile still runs under the shared guard: an
       internal Invalid_argument becomes a located refusal instead of a
       CLI crash (S6). *)
    match parse_narrowing_program lines with
    | Error (msg, line) ->
        Some
          (Dsl.error_outcome ~code:"ABAS-SC-NARROW" ~language_id:"adabasic"
             ?line msg)
    | Ok program -> (
        match resolve_narrowing_program program with
        | Error (msg, line) ->
            Some
              (Dsl.error_outcome ~code:"ABAS-SC-NARROW" ~language_id:"adabasic"
                 ?line msg)
        | Ok resolved ->
            Some
              (Dsl.guarding_route ~code:"ABAS-SC-NARROW"
                 ~language_id:"adabasic" (fun () ->
                      compile_narrowing_program_with ?requested_optimization
                        ~residual_mode ?output_file ?filename ~source:src
                        resolved)))

