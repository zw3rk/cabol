(* M31: record sub-surface, split verbatim from residual_sc_surface.ml.
   The shared pre-pass and helpers come from [Residual_sc_legs]. *)
open Residual_sc_legs
(* ========================================================================== *)
(* WO 2026-08-20 — the script argument as a record                            *)
(* ========================================================================== *)

(** The element kind a record field carries. Mirrors the backend's
    [datum_element]: KEYHASH is bytes, TIME is an integer. *)
type record_element = Record_keyhash | Record_time

(** One field of the declared datum record. [rfield_index] is the field's
    position in the declaration — ordinary record projection is positional,
    which is what separates this route from the frozen KEYHASH=0/TIME=1
    mapping of the DATUM-line route above. *)
type record_field = {
  rfield_name : string;
  rfield_kind : record_element;
  rfield_index : int;
}

(** The redeemer half of the record: bound at an element kind, or explicitly
    ignored. There is no default — every argument is either read or marked
    IGNORED, and the absence of the statement itself is an error. *)
type record_redeemer =
  | Record_redeemer_ignored
  | Record_redeemer_bound of record_element

type record_leg =
  | Record_signer of string
      (** literal signer key, as on the legacy route *)
  | Record_signer_datum of string
      (** CONTEXT.DATUM.<field>, the field a KEYHASH *)
  | Record_signer_redeemer
      (** CONTEXT.REDEEMER, the redeemer bound AS KEYHASH *)
  | Record_deadline_literal of int
  | Record_deadline_datum of string
      (** CONTEXT.DATUM.<field>, the field a TIME *)
  | Record_deadline_redeemer
      (** CONTEXT.REDEEMER, the redeemer bound AS TIME *)

(** A parsed record-route source. The version and purpose are facts the source
    stated, not defaults: [record_target] is threaded into
    [Backend_config.target] (so a V1/V2 source is refused with the backend's
    BE-E011, not by a frontend-invented refusal), and [record_purpose] is both
    the [Backend_input] purpose and the redeemer binding's guard. *)
type record_program = {
  record_target : Cabol_backend.Backend_config.target;
  record_purpose : Cabol_kernel.Script_context.purpose;
  record_datum_type : string option;
  record_datum_line : int;
  record_fields : record_field list;
  record_redeemer : record_redeemer;
  record_redeemer_line : int;
  record_context_line : int;
  record_legs : (record_leg * int) list;
}

let record_purpose_of_token token =
  match String.uppercase_ascii token with
  | "SPENDING" -> Some Cabol_kernel.Script_context.Spending
  | "MINTING" -> Some Cabol_kernel.Script_context.Minting
  | "REWARDING" -> Some Cabol_kernel.Script_context.Rewarding
  | "CERTIFYING" -> Some Cabol_kernel.Script_context.Certifying
  | "VOTING" -> Some Cabol_kernel.Script_context.Voting
  | "PROPOSING" -> Some Cabol_kernel.Script_context.Proposing
  | _ -> None

(** The backend's purpose gate is a two-way sum (Guard_spending |
    Guard_minting). The other four V3 purposes are real — the grammar accepts
    them — but no gate exists for them yet, so a source declaring one is
    refused here, by name, rather than lowered under a borrowed gate. *)
let record_purpose_is_wired purpose =
  match purpose with
  | Cabol_kernel.Script_context.Spending
  | Cabol_kernel.Script_context.Minting ->
      true
  | Cabol_kernel.Script_context.Rewarding
  | Cabol_kernel.Script_context.Certifying
  | Cabol_kernel.Script_context.Voting
  | Cabol_kernel.Script_context.Proposing ->
      false

let record_target_of_token token =
  match String.uppercase_ascii token with
  | "V1" -> Some Cabol_backend.Backend_config.Cardano_uplc_v1
  | "V2" -> Some Cabol_backend.Backend_config.Cardano_uplc_v2
  | "V3" -> Some Cabol_backend.Backend_config.Cardano_uplc_v3
  | _ -> None

let record_element_of_token token =
  match String.uppercase_ascii token with
  | "KEYHASH" -> Some Record_keyhash
  | "TIME" -> Some Record_time
  | _ -> None

(** Does a source spell the record route? Keyed on the lines only this route
    accepts: PLUTUS, CONTEXT, REDEEMER openers and the DATUM TYPE declaration
    (a DATUM line with TYPE as its second token is a malformed declaration on
    the legacy route, never a valid one). PURPOSE alone does not key the
    route — the teaching grammar has PURPOSE lines of its own, and stealing
    them here would break sources that route already takes. *)
let is_record_candidate (src : string) : bool =
  src |> String.split_on_char '\n'
  |> List.exists (fun line ->
         if is_noise line then false
         else
           match line_tokens line |> List.map String.uppercase_ascii with
           | "PLUTUS" :: _ | "CONTEXT" :: _ | "REDEEMER" :: _
           | "DATUM" :: "TYPE" :: _ ->
               true
           | _ -> false)

(** How an operand spells a projection into the context record. Shared by the
    HAS_SIGNER and TX_LOWER_BOUND resolvers; the raw segment spelling is kept
    for diagnostics. *)
type record_projection =
  | Proj_field of string
  | Proj_redeemer
  | Proj_needs_field
  | Proj_bare_record
  | Proj_legacy_datum of string
  | Proj_unknown of string
  | Proj_literal

let classify_projection (token : string) : record_projection =
  let segments = String.split_on_char '.' token in
  let heads = List.map String.uppercase_ascii segments in
  match heads with
  | [ "CONTEXT" ] | [ "DATUM" ] -> Proj_bare_record
  | [ "CONTEXT"; "DATUM" ] -> Proj_needs_field
  | [ "CONTEXT"; "DATUM"; _field ] -> Proj_field (List.nth segments 2)
  | [ "CONTEXT"; "REDEEMER" ] -> Proj_redeemer
  | [ "CONTEXT"; other ] -> Proj_unknown other
  | "DATUM" :: _ -> Proj_legacy_datum token
  | _ -> Proj_literal

(** Parse a record-route source into a [record_program], or a located error.

    Mirrors [parse_legs]: the declarations (PLUTUS / PURPOSE / DATUM TYPE /
    DATUM IGNORED / CONTEXT / REDEEMER, in any order) must precede the
    requirements, ACCEPT is final, and every failure is reported at the line
    it is about. Cross-checks that need the whole source (purpose vs datum,
    OF vs DATUM TYPE, unused bindings) run after the line walk, each pointing
    at the declaration the reader must fix. *)
let parse_record_program (lines : (int * string) list) :
    (record_program, string * int option) result =
  let err = ref None in
  let err_line = ref None in
  let fail line message =
    if !err = None then (
      err_line := Some line;
      err := Some message)
  in
  let plutus : (Cabol_backend.Backend_config.target * int) option ref =
    ref None
  in
  let purpose :
      (Cabol_kernel.Script_context.purpose * string * int) option ref =
    ref None
  in
  let datum_type : (string * int) option ref = ref None in
  let datum_ignored : int option ref = ref None in
  let datum_fields : record_field list ref = ref [] in
  let context_decl : (string option * int) option ref = ref None in
  let redeemer_decl : (record_redeemer * int) option ref = ref None in
  let legs : (record_leg * int) list ref = ref [] in
  let require_seen = ref false in
  let saw_accept = ref false in
  let deadline_leg_seen = ref false in
  let program_line : int option ref = ref None in
  (* Field names match case-insensitively, COBOL-style, as on the legacy
     route; diagnostics quote the declared spelling. *)
  let find_field name =
    List.find_opt
      (fun field -> ci_equal field.rfield_name name)
      !datum_fields
  in
  let push leg line = legs := (leg, line) :: !legs in
  (* A projection operand for HAS_SIGNER: a KEYHASH field or the KEYHASH-bound
     redeemer. A bare DATUM.<field> is the legacy route's spelling — guide the
     author to the record spelling rather than silently accepting both. *)
  let resolve_signer_operand ~line token =
    match classify_projection token with
    | Proj_bare_record ->
        fail line
          (Printf.sprintf
             "the operand %S names the record itself; project a field \
              (CONTEXT.DATUM.<field> or CONTEXT.REDEEMER)"
             token)
    | Proj_needs_field -> fail line "CONTEXT.DATUM needs a field name"
    | Proj_legacy_datum _ ->
        fail line
          (Printf.sprintf
             "the record route spells the datum projection \
              CONTEXT.DATUM.<field>, not %S"
             token)
    | Proj_unknown other ->
        fail line
          (Printf.sprintf
             "unknown ScriptContext field %S; the record exposes DATUM and \
              REDEEMER"
             other)
    | Proj_field field -> (
        match find_field field with
        | None ->
            fail line
              (Printf.sprintf
                 "unknown datum field %S; declare it with DATUM TYPE \
                  <Record> … %s AS KEYHASH"
                 field field)
        | Some field_rec -> (
            match field_rec.rfield_kind with
            | Record_keyhash -> push (Record_signer_datum field) line
            | Record_time ->
                fail line
                  (Printf.sprintf
                     "datum field %S is TIME; HAS_SIGNER needs a KEYHASH field"
                     field)))
    | Proj_redeemer -> (
        match !redeemer_decl with
        | Some (Record_redeemer_bound Record_keyhash, _) ->
            push Record_signer_redeemer line
        | Some (Record_redeemer_bound Record_time, _) ->
            fail line
              "the redeemer is bound AS TIME; HAS_SIGNER needs it AS KEYHASH"
        | Some (Record_redeemer_ignored, _) ->
            fail line
              "the redeemer is IGNORED; bind it with REDEEMER AS KEYHASH \
               before reading CONTEXT.REDEEMER"
        | None -> fail line "REDEEMER must be declared before it is read")
    | Proj_literal ->
        let unquoted = strip_q token in
        if unquoted = "" then fail line "HAS_SIGNER needs a key"
        else
          (* Lane 89 B4 (FAM-2): 56 hex characters decode to the 28
             real bytes; bare labels and short strings are located
             refusals, not raw bytes. *)
          match
            Dsl.normalize_source_keyhash_strict ~line ~what:"HAS_SIGNER"
              unquoted
          with
          | Ok key -> push (Record_signer key) line
          | Error (msg, err_line) -> fail err_line msg
  in
  (* The same operand for TX_LOWER_BOUND >= …: an int literal, a TIME field,
     or the TIME-bound redeemer. At most one deadline leg per program. *)
  let resolve_deadline_operand ~line token =
    let emit leg =
      if !deadline_leg_seen then
        fail line "multiple TX_LOWER_BOUND clauses are not allowed"
      else (
        deadline_leg_seen := true;
        push leg line)
    in
    match classify_projection token with
    | Proj_literal -> (
        match int_of_string_opt token with
        | Some literal when literal < 0 ->
            (* DEF-I-02: a negative lower bound is trivially true on chain;
               reject at parse time, matching the legs route. *)
            fail line
              (Printf.sprintf "TX_LOWER_BOUND %S must not be negative" token)
        | Some literal -> emit (Record_deadline_literal literal)
        | None -> fail line (Printf.sprintf "invalid TX_LOWER_BOUND %S" token))
    | Proj_bare_record ->
        fail line "the operand names the record itself; project a field"
    | Proj_needs_field -> fail line "CONTEXT.DATUM needs a field name"
    | Proj_legacy_datum _ ->
        fail line
          (Printf.sprintf
             "the record route spells the datum projection \
              CONTEXT.DATUM.<field>, not %S"
             token)
    | Proj_unknown other ->
        fail line
          (Printf.sprintf
             "unknown ScriptContext field %S; the record exposes DATUM and \
              REDEEMER"
             other)
    | Proj_field field -> (
        match find_field field with
        | None ->
            fail line
              (Printf.sprintf
                 "unknown datum field %S; declare it with DATUM TYPE \
                  <Record> … %s AS TIME"
                 field field)
        | Some field_rec -> (
            match field_rec.rfield_kind with
            | Record_time -> emit (Record_deadline_datum field)
            | Record_keyhash ->
                fail line
                  (Printf.sprintf
                     "datum field %S is KEYHASH; TX_LOWER_BOUND needs a TIME \
                      field"
                     field)))
    | Proj_redeemer -> (
        match !redeemer_decl with
        | Some (Record_redeemer_bound Record_time, _) ->
            emit Record_deadline_redeemer
        | Some (Record_redeemer_bound Record_keyhash, _) ->
            fail line
              "the redeemer is bound AS KEYHASH; TX_LOWER_BOUND needs it AS \
               TIME"
        | Some (Record_redeemer_ignored, _) ->
            fail line
              "the redeemer is IGNORED; bind it with REDEEMER AS TIME before \
               reading CONTEXT.REDEEMER"
        | None -> fail line "REDEEMER must be declared before it is read")
  in
  let declare_datum_field ~line name kind_token =
    if name = "" || String.contains name '.' || String.contains name '"' then
      fail line (Printf.sprintf "invalid DATUM field name %S" name)
    else
      match record_element_of_token kind_token with
      | None ->
          fail line
            (Printf.sprintf
               "DATUM field %S has type %S; expected KEYHASH or TIME" name
               kind_token)
      | Some kind ->
          if
            List.exists (fun field -> ci_equal field.rfield_name name)
              !datum_fields
          then fail line (Printf.sprintf "duplicate DATUM field name %S" name)
          else
            datum_fields :=
              !datum_fields
              @ [
                  {
                    rfield_name = name;
                    rfield_kind = kind;
                    rfield_index = List.length !datum_fields;
                  };
                ]
  in
  List.iter
    (fun (lineno, line) ->
      if !err = None then err_line := Some lineno;
      if !err = None then
        let toks = line_tokens line in
        let ut = List.map String.uppercase_ascii toks in
        if !saw_accept then
          fail lineno (Printf.sprintf "source after final ACCEPT %S" line)
        else
          match ut with
          | "PROGRAM" :: _ when !program_line = None ->
              program_line := Some lineno
          | "PROGRAM" :: _ -> fail lineno "multiple PROGRAM lines"
          | [ "ACCEPT" ] ->
              if not !require_seen then
                fail lineno "ACCEPT must appear once after the requirements"
              else saw_accept := true
          | "ACCEPT" :: _ :: _ ->
              fail lineno
                (Printf.sprintf "trailing tokens after ACCEPT %S" line)
          | [ "PLUTUS"; version ] -> (
              match !plutus with
              | Some _ -> fail lineno "multiple PLUTUS declarations"
              | None -> (
                  match record_target_of_token version with
                  | Some target -> plutus := Some (target, lineno)
                  | None ->
                      fail lineno
                        (Printf.sprintf
                           "unknown Plutus version %S; expected V1, V2 or V3"
                           version)))
          | [ "PLUTUS" ] -> fail lineno "PLUTUS needs a version (V1, V2, V3)"
          | "PLUTUS" :: _ ->
              fail lineno (Printf.sprintf "malformed PLUTUS line %S" line)
          | [ "PURPOSE"; name ] -> (
              match !purpose with
              | Some _ -> fail lineno "multiple PURPOSE declarations"
              | None -> (
                  match record_purpose_of_token name with
                  | Some parsed -> purpose := Some (parsed, name, lineno)
                  | None ->
                      fail lineno
                        (Printf.sprintf
                           "unknown purpose %S; expected SPENDING, MINTING, \
                            REWARDING, CERTIFYING, VOTING or PROPOSING"
                           name)))
          | "PURPOSE" :: _ ->
              fail lineno (Printf.sprintf "malformed PURPOSE line %S" line)
          (* Operands are taken from the RAW tokens, not the case-folded ones:
             a literal signer key is compared as exact bytes on chain, so
             uppercasing it here would change who may satisfy the script. *)
          | [ "REQUIRE"; "HAS_SIGNER"; _ ] ->
              require_seen := true;
              resolve_signer_operand ~line:lineno (List.nth toks 2)
          | [ "REQUIRE"; "TX_LOWER_BOUND"; ">="; _ ] ->
              require_seen := true;
              resolve_deadline_operand ~line:lineno (List.nth toks 3)
          | "REQUIRE" :: ("HAS_SIGNER" | "TX_LOWER_BOUND") :: _ ->
              require_seen := true;
              fail lineno
                (Printf.sprintf "malformed residual REQUIRE %S" line)
          | "REQUIRE" :: keyword :: _ -> (
              require_seen := true;
              match keyword with
              | "HAS_SIGNER" | "TX_LOWER_BOUND" -> ()
              | _ ->
                  fail lineno
                    (Printf.sprintf
                       "the record route supports HAS_SIGNER and \
                        TX_LOWER_BOUND requirements, not %S"
                       keyword))
          | "DATUM" :: "TYPE" :: _ :: _ when !require_seen ->
              fail lineno
                "DATUM TYPE must be declared before the requirements"
          | "DATUM" :: "TYPE" :: record_name :: _ -> (
              (* One declaration line, comma-separated fields; the first
                 segment carries DATUM TYPE <Record>, the rest are
                 <field> AS <kind>. Splitting on the comma first keeps
                 "KEYHASH," a single kind token, as on the legacy route. *)
              match (!datum_type, !datum_ignored) with
              | Some _, _ ->
                  fail lineno
                    "multiple DATUM TYPE declarations are not allowed"
              | _, Some _ ->
                  fail lineno "DATUM TYPE and DATUM IGNORED cannot both appear"
              | None, None ->
                  if record_name = "" then
                    fail lineno "DATUM TYPE needs a record name"
                  else (
                    datum_type := Some (record_name, lineno);
                    String.split_on_char ',' line
                    |> List.iteri (fun index segment ->
                           if !err = None then
                             match
                               line_tokens segment
                               |> List.map (fun token ->
                                      (token, String.uppercase_ascii token))
                             with
                             | (_, "DATUM") :: (_, "TYPE") :: _ :: (name, _)
                               :: (_, "AS") :: [ (kind, _) ]
                               when index = 0 ->
                                 declare_datum_field ~line:lineno name kind
                             | (name, _) :: (_, "AS") :: [ (kind, _) ]
                               when index > 0 ->
                                 declare_datum_field ~line:lineno name kind
                             | _ ->
                                 fail lineno
                                   (Printf.sprintf
                                      "malformed DATUM TYPE declaration %S"
                                      (String.trim segment)))))
          | "DATUM" :: "TYPE" :: _ ->
              fail lineno "DATUM TYPE needs a record name and fields"
          | [ "DATUM"; "IGNORED" ] -> (
              match (!datum_type, !datum_ignored, !require_seen) with
              | _, _, true ->
                  fail lineno
                    "DATUM IGNORED must be declared before the requirements"
              | Some _, _, _ ->
                  fail lineno "DATUM TYPE and DATUM IGNORED cannot both appear"
              | None, Some _, _ ->
                  fail lineno "multiple DATUM IGNORED declarations"
              | None, None, false -> datum_ignored := Some lineno)
          | "DATUM" :: _ ->
              fail lineno
                (Printf.sprintf
                   "the record route declares the datum with DATUM TYPE \
                    <Record> <field> AS <kind>, … (or DATUM IGNORED), not %S"
                   line)
          | "CONTEXT" :: "AS" :: _ when !require_seen ->
              fail lineno
                "the CONTEXT declaration must precede the requirements"
          | [ "CONTEXT"; "AS"; "SCRIPTCONTEXT" ] -> (
              match !context_decl with
              | Some _ -> fail lineno "multiple CONTEXT declarations"
              | None -> context_decl := Some (None, lineno))
          | [ "CONTEXT"; "AS"; "SCRIPTCONTEXT"; "OF"; type_name ] -> (
              match !context_decl with
              | Some _ -> fail lineno "multiple CONTEXT declarations"
              | None -> context_decl := Some (Some type_name, lineno))
          | "CONTEXT" :: _ ->
              fail lineno
                (Printf.sprintf
                   "malformed CONTEXT declaration %S; expected CONTEXT AS \
                    SCRIPTCONTEXT [OF <DatumRecord>]"
                   line)
          | "REDEEMER" :: _ when !require_seen ->
              fail lineno
                "the REDEEMER declaration must precede the requirements"
          | [ "REDEEMER"; "IGNORED" ] -> (
              match !redeemer_decl with
              | Some _ -> fail lineno "multiple REDEEMER declarations"
              | None ->
                  redeemer_decl := Some (Record_redeemer_ignored, lineno))
          | [ "REDEEMER"; "AS"; kind ] -> (
              match !redeemer_decl with
              | Some _ -> fail lineno "multiple REDEEMER declarations"
              | None -> (
                  match record_element_of_token kind with
                  | Some element ->
                      redeemer_decl :=
                        Some (Record_redeemer_bound element, lineno)
                  | None ->
                      fail lineno
                        (Printf.sprintf
                           "REDEEMER AS %S: expected KEYHASH or TIME" kind)))
          | "REDEEMER" :: _ ->
              fail lineno
                (Printf.sprintf
                   "malformed REDEEMER declaration %S; expected REDEEMER \
                    IGNORED or REDEEMER AS KEYHASH|TIME"
                   line)
          | _ ->
              fail lineno
                (Printf.sprintf
                   "unknown line (not allowed on this route) %S"
                   line))
    lines;
  (* Post-walk cross-checks. Each is a small located check composed with
     [>>=] so the order the reader fixes things in is the order they are
     reported: program shape, version, context record, purpose fit, datum
     tie, unused bindings. *)
  let ( >>= ) v f = match v with Error e -> Error e | Ok x -> f x in
  let check shape =
    if !err <> None then Error (Option.get !err, !err_line)
    else if not !saw_accept then
      Error ("missing final ACCEPT after the requirements", None)
    else if !legs = [] then
      Error ("the record route needs at least one REQUIRE", None)
    else shape ()
  in
  let context_line =
    match !context_decl with Some (_, line) -> line | None -> 1
  in
  let datum_line = match !datum_type with Some (_, l) -> l | None -> 0 in
  let head_line = Option.value ~default:1 !program_line in
  let datum_leg_line =
    List.fold_left
      (fun acc (leg, line) ->
        match leg with
        | Record_signer_datum _ | Record_deadline_datum _ ->
            if acc = 0 || line < acc then line else acc
        | _ -> acc)
      0 !legs
  in
  let check_plutus () =
    match !plutus with
    | Some target -> Ok target
    | None ->
        Error
          ( "the source declares no Plutus version; write PLUTUS V3 before \
             the requirements",
            Some head_line )
  in
  let check_context () =
    match !context_decl with
    | Some (context_of, _) -> Ok context_of
    | None ->
        Error
          ( "the source declares no context record; write CONTEXT AS \
             SCRIPTCONTEXT",
            Some head_line )
  in
  let check_purpose () =
    match !purpose with
    | Some (parsed, _, line) -> Ok (parsed, line)
    | None ->
        Error
          ( "the source declares no purpose; write PURPOSE SPENDING (or \
             MINTING, …) before the requirements",
            Some context_line )
  in
  let check_purpose_wired (parsed, line) =
    if record_purpose_is_wired parsed then Ok parsed
    else
      Error
        ( Printf.sprintf
            "purpose %s is not wired to a purpose gate yet; SPENDING and \
             MINTING are supported"
            (Cabol_kernel.Script_context.purpose_to_string parsed),
          Some line )
  in
  (* Purpose narrows ScriptInfo: the datum lives inside the Spending variant,
     so a non-spending source that declares or reads it is a located error at
     the first line that touched it. *)
  let check_datum_under_purpose parsed =
    let spending = parsed = Cabol_kernel.Script_context.Spending in
    if spending
       || (!datum_type = None && !datum_ignored = None && datum_leg_line = 0)
    then Ok spending
    else
      let offending =
        match (!datum_type, !datum_ignored, datum_leg_line) with
        | Some (_, l), _, _ | None, Some l, _ -> l
        | None, None, l -> l
      in
      (* An IGNORED under a non-spending purpose is not a forbidden read but
         a statement about an argument that purpose does not have: Minting's
         ScriptInfo carries only a CurrencySymbol. *)
      if !datum_type = None && datum_leg_line = 0 then
        Error
          ( "the datum exists only under PURPOSE SPENDING; drop the DATUM \
             IGNORED line",
            Some offending )
      else
        Error
          ( "the datum is reachable only under PURPOSE SPENDING; it lives \
             inside the Spending variant of ScriptInfo",
            Some offending )
  in
  let check_spending_addresses_datum spending =
    let datum_state =
      if !datum_ignored <> None then `Ignored
      else if !datum_type <> None then `Typed
      else `Absent
    in
    if (not spending) || datum_state <> `Absent then Ok datum_state
    else
      Error
        ( "a spending source must address the datum: declare it (DATUM TYPE \
           …) or mark it DATUM IGNORED",
          Some context_line )
  in
  (* The OF clause ties the context record to the declared datum record. *)
  let check_context_of context_of datum_state =
    match (context_of, datum_state) with
    | Some type_name, `Ignored ->
        Error
          ( Printf.sprintf
              "CONTEXT AS SCRIPTCONTEXT OF %S names a datum record, but the \
               datum is IGNORED"
              type_name,
            Some context_line )
    | Some type_name, `Typed -> (
        match !datum_type with
        | Some (declared, _) when ci_equal declared type_name -> Ok ()
        | Some (declared, _) ->
            Error
              ( Printf.sprintf
                  "CONTEXT AS SCRIPTCONTEXT OF %S does not match the \
                   declared datum record %S"
                  type_name declared,
                Some context_line )
        | None -> Ok ())
    | None, `Typed ->
        Error
          ( "a declared datum record must be tied to the context: write \
             CONTEXT AS SCRIPTCONTEXT OF <DatumRecord>",
            Some context_line )
    | _ -> Ok ()
  in
  let check_datum_record () =
    match (!datum_type, !datum_fields) with
    | Some (_, line), [] ->
        Error
          ( "DATUM TYPE declares no fields; a datum record needs at least \
             one <field> AS <kind>",
            Some line )
    | Some (declared, _), fields -> Ok (declared, fields)
    | None, _ -> Ok ("", [])
  in
  (* Every declared field must be read; a field has no IGNORED marker of its
     own, so an unused one is dropped from the declaration. *)
  let check_fields_used (declared, fields) =
    let used name =
      List.exists
        (function
          | (Record_signer_datum used, _)
          | (Record_deadline_datum used, _) ->
              ci_equal used name
          | _ -> false)
        !legs
    in
    match List.find_opt (fun field -> not (used field.rfield_name)) fields with
    | Some field ->
        Error
          ( Printf.sprintf
              "datum field %S is declared but never used; drop it from the \
               DATUM TYPE declaration"
              field.rfield_name,
            Some datum_line )
    | None -> Ok (declared, fields)
  in
  let check_redeemer () =
    match !redeemer_decl with
    | Some (redeemer, line) -> Ok (redeemer, line)
    | None ->
        Error
          ( "the redeemer must be addressed: bind it (REDEEMER AS \
             KEYHASH|TIME) or mark it REDEEMER IGNORED",
            Some context_line )
  in
  let check_redeemer_used (redeemer, line) =
    let used =
      List.exists
        (function
          | (Record_signer_redeemer, _) | (Record_deadline_redeemer, _) -> true
          | _ -> false)
        !legs
    in
    match redeemer with
    | Record_redeemer_bound _ when not used ->
        Error
          ( "the redeemer is bound but never used; mark it REDEEMER IGNORED \
             instead",
            Some line )
    | _ -> Ok (redeemer, line)
  in
  check (fun () ->
      check_plutus ()
      >>= fun (target, _) ->
      check_context ()
      >>= fun context_of ->
      check_purpose ()
      >>= check_purpose_wired
      >>= fun parsed ->
      check_datum_under_purpose parsed
      >>= fun spending ->
      check_spending_addresses_datum spending
      >>= fun datum_state ->
      check_context_of context_of datum_state
      >>= fun () ->
      check_datum_record ()
      >>= check_fields_used
      >>= fun (declared, fields) ->
      check_redeemer ()
      >>= check_redeemer_used
      >>= fun (redeemer, redeemer_line) ->
      let datum_type_name, fields =
        match (datum_state, context_of) with
        | `Typed, Some _ -> (Some declared, fields)
        | `Typed, None ->
            (None, [])
            (* unreachable: check_context_of already refused a typed record
               with no OF *)
        | _ -> (None, [])
      in
      Ok
        {
          record_target = target;
          record_purpose = parsed;
          record_datum_type = datum_type_name;
          record_datum_line = datum_line;
          record_fields = fields;
          record_redeemer = redeemer;
          record_redeemer_line = redeemer_line;
          record_context_line = context_line;
          record_legs = List.rev !legs;
        })

(** Lower a parsed record-route program through the fragment API.

    The bindings go outermost and the legs innermost, so every bound variable
    is in scope for the legs that read it. The redeemer binding is outermost
    and carries the DECLARED purpose — the backend's outermost-wins rule: an
    inner signer leg records Spending, but a minting source stays a minting
    policy. A source that binds nothing (everything IGNORED, literal legs
    only) is wrapped in [with_decoded_context] under the declared purpose, so
    even the all-literal program is gated by what the source declared rather
    than by what a leg implies. The declared version is threaded into
    [Backend_config.target] untouched, which is the whole seam: a V1/V2
    source compiles as far as the backend and is refused there with
    BE-E011. *)
let compile_record_program_with ?requested_optimization ?(residual_mode = Arts.Residual)
    (rp : record_program) =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let fail message =
    invalid_arg ("adabasic ScriptContext record: " ^ message)
  in
  let loc line =
    {
      Cabol_common.Ast.filename = "adabasic-residual-sc.abas";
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
  let element_of = function
    | Record_keyhash -> Fragment.Datum_bytes
    | Record_time -> Fragment.Datum_int
  in
  let guard =
    match rp.record_purpose with
    | Cabol_kernel.Script_context.Spending -> Fragment.Guard_spending
    | Cabol_kernel.Script_context.Minting -> Fragment.Guard_minting
    | other ->
        fail
          ("purpose "
           ^ Cabol_kernel.Script_context.purpose_to_string other
           ^ " has no guard in the backend; the parse should have refused it")
  in
  let scope = get (Fragment.scope "adabasic-scriptcontext-record") in
  let accept =
    get (Fragment.unit_success ~scope ~site:(site "record-accept" 1))
  in
  let find_deadline () =
    List.find_opt
      (function
        | (Record_deadline_literal _, _) | (Record_deadline_datum _, _)
        | (Record_deadline_redeemer, _) ->
            true
        | _ -> false)
      rp.record_legs
  in
  let find_field_binder field binders =
    List.find_opt (fun (name, _) -> ci_equal name field) binders
  in
  let fragment =
    (* The deadline leg (at most one, by parse) wraps the accept, then the
       signer legs (any number, conjunctive) wrap that — same composition as
       the legacy route's compile_datum_bound. *)
    let standalone_legs ~field_binders ~redeemer_binder =
      let deadline_frag inner =
        match find_deadline () with
        | None -> inner
        | Some (Record_deadline_literal deadline, line) ->
            get
              (Fragment.validity_starts_at_or_after_d2 ~scope
                 ~context_var:"ctx" ~deadline
                 ~d2_checks:
                   (Cabol_common.Check_policy.d2_checks_wanted
                      requested_optimization)
                 ~site:(site "record-deadline-literal" line)
                 ~reject:
                   "adabasic: validity lower bound is before the deadline"
                 ~success:inner)
        | Some (Record_deadline_datum field, line) -> (
            match find_field_binder field field_binders with
            | Some (_, deadline_var) ->
                get
                  (Fragment.validity_starts_at_or_after_bound_d2 ~scope
                     ~context_var:"ctx" ~deadline_var
                     ~d2_checks:
                       (Cabol_common.Check_policy.d2_checks_wanted
                          requested_optimization)
                     ~site:(site "record-deadline-datum" line)
                     ~reject:
                       "adabasic: validity lower bound is before the datum \
                        deadline"
                     ~success:inner)
            | None ->
                fail ("datum field " ^ field ^ " is used but was not bound"))
        | Some (Record_deadline_redeemer, line) -> (
            match redeemer_binder with
            | Some deadline_var ->
                get
                  (Fragment.validity_starts_at_or_after_bound_d2 ~scope
                     ~context_var:"ctx" ~deadline_var
                     ~d2_checks:
                       (Cabol_common.Check_policy.d2_checks_wanted
                          requested_optimization)
                     ~site:(site "record-deadline-redeemer" line)
                     ~reject:
                       "adabasic: validity lower bound is before the \
                        redeemer's deadline"
                     ~success:inner)
            | None ->
                fail "the redeemer deadline is used but was not bound")
        | Some _ -> inner
      in
      let signers_frag inner =
        List.fold_left
          (fun (acc, index) (leg, line) ->
            let signer_site = site (Printf.sprintf "record-signer-%d" index) line in
            match leg with
            | Record_signer pkh ->
                ( get
                    (Fragment.signer_present_d2 ~scope ~context_var:"ctx"
                       ~pkh:(Bytes.of_string pkh) ~site:signer_site
                       ~reject:"adabasic: required signer is absent"
                       ~d2_checks:
                         (Cabol_common.Check_policy.d2_checks_wanted
                            requested_optimization)
                       ~success:acc),
                  index + 1 )
            | Record_signer_datum field -> (
                match find_field_binder field field_binders with
                | Some (_, pkh_var) ->
                    ( get
                        (Fragment.signer_present_bound_d2 ~scope
                           ~context_var:"ctx" ~pkh_var ~site:signer_site
                           ~reject:
                             "adabasic: the datum beneficiary is not a signer"
                           ~d2_checks:
                             (Cabol_common.Check_policy.d2_checks_wanted
                                requested_optimization)
                           ~success:acc),
                      index + 1 )
                | None ->
                    fail
                      ("datum field " ^ field ^ " is used but was not bound"))
            | Record_signer_redeemer -> (
                match redeemer_binder with
                | Some pkh_var ->
                    ( get
                        (Fragment.signer_present_bound_d2 ~scope
                           ~context_var:"ctx" ~pkh_var ~site:signer_site
                           ~reject:
                             "adabasic: the key named by the redeemer did not \
                              sign"
                           ~d2_checks:
                             (Cabol_common.Check_policy.d2_checks_wanted
                                requested_optimization)
                           ~success:acc),
                      index + 1 )
                | None ->
                    fail "the redeemer signer is used but was not bound")
            | _ -> (acc, index))
          (inner, 0) rp.record_legs
        |> fst
      in
      signers_frag (deadline_frag accept)
    in
    (* Bindings: the redeemer (under the declared purpose) outermost, then
       the datum fields in declaration order; each binder joins the list the
       legs look it up in. The continuations return fragments — the [Ok] the
       binding API wants is added at the innermost callback, as in the datum
       round's [with_bytes] / [with_time]. *)
    let field_site field =
      site
        (Printf.sprintf "record-datum-%d-bind" field.rfield_index)
        rp.record_datum_line
    in
    let field_reject field =
      Printf.sprintf "adabasic: datum field %S is unreadable"
        field.rfield_name
    in
    (* Every datum field is projected from one shared Spending datum walk:
       [with_spending_datum_unchecked] decodes ScriptContext to the datum a
       single time and each [with_datum_field_in_decoded] call walks tails
       and unwraps its element only. The envelope stays unchecked, exactly as
       the old per-field walks left it; the binder names are the same pure
       function of scope, site, and index the legs already resolve. *)
    let with_fields fields k =
      match fields with
      | [] -> k []
      | first :: _ ->
          let binder field =
            Fragment.datum_field_binder ~scope ~site:(field_site field)
              ~index:field.rfield_index
          in
          let inner =
            k (List.map (fun field -> (field.rfield_name, binder field)) fields)
          in
          let rec bind_fields datum inner = function
            | [] -> inner
            | field :: rest ->
                let rest_frag = bind_fields datum inner rest in
                get
                  (Fragment.with_datum_field_in_decoded_d2 ~datum
                     ~index:field.rfield_index
                     ~element:(element_of field.rfield_kind)
                     ~site:(field_site field) ~reject:(field_reject field)
                     ~d2_checks:
                       (Cabol_common.Check_policy.d2_checks_wanted
                          requested_optimization)
                     ~body:(fun _ -> Ok rest_frag))
          in
          get
            (Fragment.with_spending_datum_unchecked ~scope ~context_var:"ctx"
               ~arity:(List.length fields)
               ~site:(site "record-datum" rp.record_datum_line)
               ~reject:(field_reject first)
               ~body:(fun datum -> Ok (bind_fields datum inner fields)))
    in
    let with_redeemer k =
      match rp.record_redeemer with
      | Record_redeemer_ignored -> k None
      | Record_redeemer_bound element ->
          get
            (Fragment.with_redeemer_value ~purpose:guard ~scope
               ~context_var:"ctx" ~element:(element_of element)
               ~site:(site "record-redeemer-bind" rp.record_redeemer_line)
               ~reject:"adabasic: the redeemer is unreadable"
               ~body:(fun binder -> Ok (k (Some binder))))
    in
    let redeemer_bound =
      match rp.record_redeemer with
      | Record_redeemer_bound _ -> true
      | Record_redeemer_ignored -> false
    in
    if redeemer_bound || rp.record_fields <> [] then
      with_redeemer (fun redeemer_binder ->
          with_fields rp.record_fields (fun field_binders ->
              standalone_legs ~field_binders ~redeemer_binder))
    else
      (* Nothing is bound: every leg is literal, but the declared purpose
         still gates the program. The in-context leg variants share the one
         decoded context instead of each re-decoding it. *)
      get
        (Fragment.with_decoded_context_d2 ~purpose:guard ~scope
           ~context_var:"ctx"
           ~decoder_use_site:(site "record-decode" rp.record_context_line)
           ~stable_projection_site:None
           ~reject:"adabasic: the script context is malformed"
           ~d2_checks:
             (Cabol_common.Check_policy.d2_checks_wanted
                requested_optimization)
           ~body:(fun context ->
             let deadline_frag inner =
               match find_deadline () with
               | Some (Record_deadline_literal deadline, line) ->
                   get
                     (Fragment.validity_starts_at_or_after_in_context
                        ~context ~deadline
                        ~site:(site "record-deadline-literal" line)
                        ~reject:
                          "adabasic: validity lower bound is before the \
                           deadline"
                        ~success:inner)
               | _ -> inner
             in
             let signers_frag inner =
               List.fold_left
                 (fun (acc, index) (leg, line) ->
                   match leg with
                   | Record_signer pkh ->
                       ( get
                           (Fragment.signer_present_in_context ~context
                              ~pkh:(Bytes.of_string pkh)
                              ~site:
                                (site
                                   (Printf.sprintf "record-signer-%d" index)
                                   line)
                              ~reject:"adabasic: required signer is absent"
                              ~success:acc ()),
                         index + 1 )
                   | _ -> (acc, index))
                 (inner, 0) rp.record_legs
               |> fst
             in
             Ok (signers_frag (deadline_frag accept))))
  in
  let program =
    Cabol_backend.Cps_builder.program ~name:"adabasic-scriptcontext-record"
      ~params:[ "ctx" ]
      ~body:
        (* Spending boundary: the spent output reference is checked
           explicitly before the body, also when it is unused
           (Basic_spent_ref). *)
        (let body = Fragment.term fragment in
         if rp.record_purpose = Cabol_kernel.Script_context.Spending then
           Basic_spent_ref.guard ~context_var:"ctx" body
         else body)
      ()
  in
  let config =
    let c = Cabol_backend.Backend_config.default () in
    {
      c with
      target = rp.record_target;
      language_id = "adabasic";
      language_version = "0.0.0";
      pretty = true;
      emit_source_map = false;
      residual_mode = Some residual_mode;
    }
  in
  let input : Cabol_backend.Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "adabasic";
      language_version = "0.0.0";
      purpose = Some rp.record_purpose;
      source_map_locs = None;
    }
  in
  Cabol_backend.Compile.compile_from_cps ?requested_optimization config input

let compile_record_program ?residual_mode __p1 =
  compile_record_program_with ?residual_mode __p1

(* PARITY-GATED ROUTE ARM (lane 89 r2, FAM-1 parity rule): the record
   lowering above is shared by the compiling route (gate off, as on main)
   and the retirement diagnostic (gate armed at parity). The facade owns
   the gate and the message so every route names the same forward
   surface; this arm only executes the branch. *)
let route_record_source ~retire ~retired_message ?requested_optimization
    ~residual_mode ?filename ~lines () =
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
    (* PARITY GAP: the record route compiles as on main: its declarations
       (PLUTUS / DATUM TYPE / CONTEXT / REDEEMER lines) are unknown lines
       on the legacy scanner below. *)
    match parse_record_program lines with
    | Error (msg, line) ->
        Some
          (Dsl.error_outcome ~code:"ABAS-SC-RECORD" ~language_id:"adabasic"
             ?line msg)
    | Ok program ->
        Some
          (Dsl.guarding_route ~code:"ABAS-SC-RECORD"
             ~language_id:"adabasic" (fun () ->
                  compile_record_program_with ?requested_optimization
                    ~residual_mode program))

