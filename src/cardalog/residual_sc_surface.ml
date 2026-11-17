(** W8/W11: CardaLog residual SC surface → Residual_sc_pred.

      tx_signed_by(ben).
      tx_lower_bound(1000).
      tx_paid_to(ben, 40).

    [:- residual_sc.] is optional sugar that selects this residual route.
    The tx_* facts (and member/2 on the narrowing surface) already state
    the query. Multi tx_signed_by → residual And. Unknown non-comment
    lines → error.

    The record view (WO "the script argument as a record") is the newer
    spelling of this route: the source declares its Plutus version, its
    script purpose, and the datum/redeemer record shapes it reads —

      :- plutus(v3).
      :- purpose(spending).
      datum_type(vesting_datum, beneficiary(B)::bytes, deadline(D)::int).
      redeemer(_).
      tx_signed_by(B).
      tx_lower_bound(D).

    — and lowers through [Residual_sc_fragment] field projection instead of
    baked-in literals. See {!parse_record_surface} for the rules.

    The narrowing view (m8, "one argument, paths, narrowing") supersedes the
    record view as the preferred spelling and lives in
    {!Residual_sc_narrowing}: one declared argument, [script(Ctx, ...)] as
    the purpose-stating narrowing, and no datum/redeemer/ignore declarations.
    The record view and every earlier route keep compiling unchanged. *)

module R = Cabol_backend.Residual_sc_pred
module Arts = Cabol_backend.Backend_artifacts
module Dsl = Cabol_backend.Residual_line_dsl

(** L48: the guards above each of these unwraps have already refused every
    [Error]; an Error here is an internal inconsistency, reported through
    the shared typed error instead of [assert false]. *)
let invariant_unwrap ~site = Residual_sc_narrowing.invariant_unwrap ~site

(* The CardaLog dialect's spelling of each leg class, for the shared purity
   messages, and the identity the shared compile routes stamp. 2026-08-21
   (adversarial review S4/S5/S6): the line-DSL core — hex decoding, the
   [MODE] directive, the route-purity refusals, and the fragment plumbing
   of the redeemer / datum-deadline / mint routes — lives in
   [Cabol_backend.Residual_line_dsl], shared with the PasCard and AdaBasic
   forks; this file keeps the CardaLog dialect only. *)
let cardalog_fe : Dsl.fe =
  {
    Dsl.fe_id = "cardalog";
    fe_language_version = "0.0.0";
    fe_diag_code = "CLOG-RESIDUAL-SC";
    fe_filename = "cardalog-residual-sc.clog";
    fe_leg_name =
      (function
        | Dsl.Leg_signer -> "tx_signed_by"
        | Dsl.Leg_valid -> "tx_lower_bound"
        | Dsl.Leg_paid -> "tx_paid_to"
        | Dsl.Leg_count -> "tx_signer_count"
        | Dsl.Leg_mint -> "mints_exactly_one/authority_spent"
        | Dsl.Leg_redeemer -> "tx_redeemer_message/tx_redeemer_sha256"
        | Dsl.Leg_always_accept -> "always_accept"
        | Dsl.Leg_datum_deadline -> "tx_lower_bound(datum_deadline)"
        | Dsl.Leg_datum_bound -> "datum(...)-bound requirements");
  }

type leg =
  | Signer of string
  | Valid of int
  | Paid of string * int
  (* FC02: exact redeemer message bytes. *)
  | Redeemer_message of string
  (* FC06: frozen sha256 hashlock, hex-encoded in source. *)
  | Redeemer_sha256 of string
  (* W10-D005: FC00 as a genuine unit residual, not a THRESHOLD 0 fold. *)
  | Always_accept
  (* W10-D008: deadline projected from the Spending datum. *)
  | Valid_from_datum
  (* C7: operand is a datum variable bound by [datum(...)], not a literal.
     The string is the source variable name; the binder is resolved at
     compile time. *)
  | Signer_bound of string
  | Valid_bound of string

(** C7: one field of the declared datum shape. [field_kind] selects the
    on-chain decode; the label only names the field in diagnostics and
    on-chain reject messages. *)
type datum_field = {
  field_label : string;
  field_var : string;
  field_kind : Cabol_backend.Residual_sc_fragment.datum_element;
}

type signer_count = {
  threshold : int;
  authorized : string list;
}

(** FC04 one-shot minting facts. These claim the Minting purpose, so they
    cannot share a program with the Spending residual facts. *)
type mint_facts = {
  mint_one : bool;
  authority : (string * int) option;
}

(** The record view of the script argument (WO "the script argument as a
    record"). Plutus V3 passes one ScriptContext record; the source declares
    what it is: a target version, a purpose that narrows ScriptInfo, and the
    datum/redeemer shapes it reads. A [_] spec ignores a position without
    binding it — positional filler, because field indexes count every declared
    position. *)
type record_field =
  | Record_binding of datum_field
  | Record_skip

type redeemer_shape =
  | Redeemer_ignored
      (** [redeemer(_).] — the argument is seen and deliberately not consulted. *)
  | Redeemer_value of {
      var : string;
      kind : Cabol_backend.Residual_sc_fragment.datum_element;
    }
      (** [redeemer(V::bytes).] — the redeemer is a bare value, not a record. *)
  | Redeemer_record of record_field list
      (** [redeemer(label(Var)::kind, ...).] — the redeemer is a record. *)

type record_datum =
  | Datum_ignored
      (** [datum(_).] — the datum is seen and deliberately not consulted. *)
  | Datum_type of { name : string; fields : record_field list }
      (** [datum_type(name, label(Var)::kind, ...).] *)

type declared_purpose = Record_spending | Record_minting

(** A validated record-view program. [rp_target] carries what [:- plutus(v).]
    declared, so a V1/V2 source reaches the backend and is refused there
    (BE-E011) rather than being rewritten or refused by the frontend. *)
type record_program = {
  rp_target : Cabol_backend.Backend_config.target;
  rp_purpose : declared_purpose;
  rp_datum : record_datum option;
  rp_datum_line : int;
  rp_redeemer : redeemer_shape option;
  rp_redeemer_line : int;
  rp_legs : leg list;
  rp_mint_one : bool;
  rp_authority : (string * int) option;
}

type parse_result =
  | Not_residual
  | Residual of leg list
  | Residual_count of signer_count
  | Residual_mint of mint_facts
  (* C7: [datum(...)] declaration, its legs, and the declaration's line (the
     legs' fragment sites hang off the declaration site). *)
  | Residual_datum of datum_field list * leg list * int
  (* The record view: version + purpose + datum/redeemer shapes + legs. *)
  | Residual_record of record_program
  (* The narrowing view: one argument, paths from it, narrowing as the only
     constructor proof. *)
  | Residual_narrowing of Residual_sc_narrowing.program
  | Residual_error of string * int option
      (** Message plus the 1-based source line it is about, when the failure
          is about a particular line. *)

let decode_hex = Dsl.decode_hex

let strip_q = Dsl.strip_q_double

let starts_with_ci line prefix =
  String.starts_with ~prefix (String.lowercase_ascii line)

let is_count_candidate line = starts_with_ci line "tx_signer_count"

let is_tx_candidate line = starts_with_ci line "tx_"

let is_residual_goal line =
  let s = String.trim line in
  let n = String.length s in
  if n = 0 || s.[n - 1] <> '.' then false
  else
    let body = String.trim (String.sub s 0 (n - 1)) in
    let body = String.lowercase_ascii body in
    body = ":- residual_sc" || body = ":-residual_sc"

(** [always_accept.] / [accept.] — FC00, a genuine always-true fact/goal. *)
let is_always_accept_line line =
  let low = String.lowercase_ascii (String.trim line) in
  let n = String.length low in
  if n = 0 || low.[n - 1] <> '.' then false
  else
    let body = String.trim (String.sub low 0 (n - 1)) in
    body = "always_accept" || body = "accept"

(** The body of a [foo(...).] statement line without its trailing dot; [None]
    when the line is not a parenthesised statement ending in [.]. Shared by the
    residual routes' fact parsers. *)
let statement_body line =
  let s = String.trim line in
  let n = String.length s in
  if n = 0 || s.[n - 1] <> '.' then None
  else
    let body = String.trim (String.sub s 0 (n - 1)) in
    if body = "" || body.[String.length body - 1] <> ')' then None
    else Some body

(** Split a [`:- name.] or [`:- name(arg).] directive line. Returns the
    lowercased name and, for the argument form, the raw argument text with its
    original case. Non-directive lines (and malformed ones) are [None]; callers
    decide what a stray [:-] line means on their route. *)
let split_directive line =
  let s = String.trim line in
  let n = String.length s in
  if n = 0 || s.[n - 1] <> '.' then None
  else
    let body = String.trim (String.sub s 0 (n - 1)) in
    let bl = String.length body in
    if bl < 2 || body.[0] <> ':' || body.[1] <> '-' then None
    else
      let rest = String.trim (String.sub body 2 (bl - 2)) in
      if rest = "" then None
      else
        match String.index_opt rest '(' with
        | None -> Some (String.lowercase_ascii rest, None)
        | Some open_pos -> (
            match String.rindex_opt rest ')' with
            | Some close_pos when close_pos > open_pos ->
                let name = String.lowercase_ascii (String.trim (String.sub rest 0 open_pos)) in
                let arg = String.sub rest (open_pos + 1) (close_pos - open_pos - 1) in
                Some (name, Some arg)
            | _ -> None)

(* Numbered, comment-filtered lines — the pre-pass every route below starts
   from; the number is what lets a rejection point at one. *)
let numbered_lines (src : string) : (int * string) list =
  src |> String.split_on_char '\n'
  |> List.mapi (fun index text -> (index + 1, String.trim text))
  |> List.filter (fun (_, s) ->
         s <> ""
         && not (String.length s > 0 && (s.[0] = '%' || s.[0] = '#')))

(** The CardaLog spelling of a MODE directive: a [mode(<argument>).] fact,
    the Datalog form this dialect's declarations take. The argument is
    validated by the shared core; a malformed [mode(...)] is a located
    error, and a directive line is not a requirement — it never keys route
    intent. *)
let mode_argument (text : string) : string option =
  match statement_body text with
  | None -> None
  | Some body -> (
      let n = String.length body in
      if n > 5 && starts_with_ci body "mode(" && body.[n - 1] = ')' then
        Some (String.sub body 5 (n - 6))
      else if starts_with_ci body "mode" then
        Some (String.trim (String.sub body 4 (n - 4)))
      else None)

(** Drop spaces and tabs, so [datum( _ )] and [datum(_)] are one spelling. *)
let squish text =
  let n = String.length text in
  let buffer = Buffer.create n in
  String.iter
    (fun c ->
      if c <> ' ' && c <> '\t' && c <> '\r' then Buffer.add_char buffer c)
    text;
  Buffer.contents buffer

(** The record view's whole-datum ignore line, [datum(_).] *)
let is_datum_ignore_line line =
  match statement_body line with
  | None -> false
  | Some body -> String.equal (String.lowercase_ascii (squish body)) "datum(_)"

(** A record-view declaration line: a [:- plutus(v).] or [:- purpose(p).]
    directive, a [datum_type(...)] declaration, a [datum(_).] ignore, or a
    [redeemer(...)] declaration. Presence of any of these anywhere in the
    source makes the whole program a record-view program, order-independent. *)
let is_record_declaration line =
  match split_directive line with
  | Some ("plutus", Some _) | Some ("purpose", Some _) -> true
  | _ ->
      starts_with_ci line "datum_type("
      || starts_with_ci line "redeemer("
      || is_datum_ignore_line line

let duplicate_strings xs =
  List.length xs <> List.length (List.sort_uniq String.compare xs)

let quote_count s =
  let rec loop i count =
    if i = String.length s then count
    else loop (i + 1) (if s.[i] = '"' then count + 1 else count)
  in
  loop 0 0

let normalize_authorized_signer raw =
  let token = String.trim raw in
  if quote_count token = 0 then Ok token
  else
    let n = String.length token in
    if quote_count token = 2 && n >= 2 && token.[0] = '"' && token.[n - 1] = '"' then
      Ok (String.sub token 1 (n - 2))
    else Error token

let is_reserved_signer_token token =
  let token = String.lowercase_ascii token in
  List.mem token
    [
      "of";
      "fact";
      "rule";
      "threshold";
      "forbid";
      "predicate";
      "column";
      "residual_sc";
    ]
  || starts_with_ci token "tx_"

let is_signer_operator token =
  List.mem token [ "="; "<>"; "<"; ">"; "<="; ">=" ]

let is_signer_structural token =
  String.equal token ":-"

(** C7 datum variables follow the Datalog convention: an unquoted identifier
    beginning with an uppercase letter. Literals keep their old spelling, so
    [tx_signed_by(ben)] stays a literal while [tx_signed_by(B)] names a datum
    variable — but only in a program that declares [datum(...)], which is
    what the post-pass enforces. *)
let is_datum_var_token token =
  let n = String.length token in
  n > 0
  && token.[0] >= 'A'
  && token.[0] <= 'Z'
  && String.for_all
       (fun c ->
          (c >= 'A' && c <= 'Z')
          || (c >= 'a' && c <= 'z')
          || (c >= '0' && c <= '9')
          || c = '_')
       token

(* Field labels read like every other lowercase name in this surface. *)
let is_datum_label_token token =
  let n = String.length token in
  n > 0
  && token.[0] >= 'a'
  && token.[0] <= 'z'
  && String.for_all
       (fun c ->
          (c >= 'A' && c <= 'Z')
          || (c >= 'a' && c <= 'z')
          || (c >= '0' && c <= '9')
          || c = '_')
       token

(** Shared [label(Var)::kind] field-spec parser. [subject] names the construct
    in diagnostics ("datum field", "redeemer field") so the record view and the
    C7 [datum(...)] declaration read their variables with one set of rules and
    one spelling of every refusal. *)
let field_spec_of ~subject (spec : string) : (datum_field, string) result =
  match String.index_opt spec '(' with
  | None -> Error (Printf.sprintf "residual SC surface: %s must be label(Variable)::kind" subject)
  | Some open_pos -> (
      match String.index_from_opt spec (open_pos + 1) ')' with
      | None ->
          Error (Printf.sprintf "residual SC surface: %s must be label(Variable)::kind" subject)
      | Some close_pos ->
          let label = String.trim (String.sub spec 0 open_pos) in
          let var =
            String.trim (String.sub spec (open_pos + 1) (close_pos - open_pos - 1))
          in
          let rest =
            String.trim
              (String.sub spec (close_pos + 1) (String.length spec - close_pos - 1))
          in
          let annotation =
            if String.length rest >= 2 && String.sub rest 0 2 = "::" then
              Some (String.trim (String.sub rest 2 (String.length rest - 2)))
            else None
          in
          match annotation with
          | None ->
              Error
                (Printf.sprintf
                   "residual SC surface: %s needs a ::bytes or ::int annotation"
                   subject)
          | Some kind ->
              if not (is_datum_label_token label) then
                Error
                  (Printf.sprintf
                     "residual SC surface: %s label %S must be a lowercase name"
                     subject label)
              else if is_reserved_signer_token label || is_signer_operator label
                      || is_signer_structural label
              then
                Error
                  (Printf.sprintf "residual SC surface: %s label %S is reserved"
                     subject label)
              else if not (is_datum_var_token var) then
                Error
                  (Printf.sprintf
                     "residual SC surface: %s must bind an uppercase variable, found %S"
                     subject var)
              else if is_reserved_signer_token var then
                Error
                  (Printf.sprintf "residual SC surface: %s variable %S is reserved"
                     subject var)
              else
                match String.lowercase_ascii kind with
                | "bytes" ->
                    Ok { field_label = label; field_var = var;
                         field_kind = Cabol_backend.Residual_sc_fragment.Datum_bytes }
                | "int" ->
                    Ok { field_label = label; field_var = var;
                         field_kind = Cabol_backend.Residual_sc_fragment.Datum_int }
                | _ ->
                    Error
                      (Printf.sprintf
                         "residual SC surface: %s must be annotated ::bytes or ::int, found ::%S"
                         subject kind))

let parse_signer_count_fact ~lineno line =
  let prefix = "tx_signer_count" in
  let s = String.trim line in
  let n = String.length s in
  let malformed msg = Error ("residual SC surface: " ^ msg) in
  if n = 0 || s.[n - 1] <> '.' then
    malformed "tx_signer_count statement must end with '.'"
  else
    let body = String.trim (String.sub s 0 (n - 1)) in
    let lower_body = String.lowercase_ascii body in
    let prefix_len = String.length prefix in
    if
      String.length lower_body < prefix_len
      || String.sub lower_body 0 prefix_len <> prefix
    then malformed "malformed tx_signer_count predicate"
    else
      let suffix =
        String.trim
          (String.sub body prefix_len (String.length body - prefix_len))
      in
      let suffix_len = String.length suffix in
      if
        suffix_len < 2
        || suffix.[0] <> '('
        || suffix.[suffix_len - 1] <> ')'
      then
        malformed
          "malformed tx_signer_count (expected tx_signer_count(N,A,...))"
      else
        let inner = String.sub suffix 1 (suffix_len - 2) in
        if String.contains inner '(' || String.contains inner ')' then
          malformed "malformed tx_signer_count parentheses"
        else
          match String.split_on_char ',' inner with
          | [] -> malformed "tx_signer_count requires a threshold and signers"
          | threshold_s :: authorized_s ->
              let threshold_s = String.trim threshold_s in
              (match int_of_string_opt threshold_s with
              | None ->
                  malformed
                    (Printf.sprintf
                       "tx_signer_count threshold must be an integer, found %S"
                       threshold_s)
              | Some threshold when threshold <= 0 ->
                  malformed
                    (Printf.sprintf
                       "tx_signer_count threshold must be positive, found %d"
                       threshold)
              | Some threshold ->
                  let normalized =
                    List.map normalize_authorized_signer authorized_s
                  in
                  if List.exists Result.is_error normalized then
                    malformed
                      "tx_signer_count authorized signer CSV contains malformed quotes"
                  else
                    let authorized =
                      List.map
                        (invariant_unwrap ~site:"tx_signer_count authorized signer CSV")
                        normalized
                    in
                    if authorized = [] then
                      malformed
                        "tx_signer_count requires at least one authorized signer"
                    else if List.exists (String.equal "") authorized then
                      malformed
                        "tx_signer_count authorized signer CSV contains an empty position"
                    else if
                      List.exists is_reserved_signer_token authorized
                    then
                      let token =
                        List.find is_reserved_signer_token authorized
                      in
                      malformed
                        (Printf.sprintf
                           "tx_signer_count authorized signer CSV contains \
                            reserved/structural token %S"
                           token)
                    else if List.exists is_signer_structural authorized then
                      let token = List.find is_signer_structural authorized in
                      malformed
                        (Printf.sprintf
                           "tx_signer_count authorized signer CSV contains \
                            structural token %S"
                           token)
                    else if List.exists is_signer_operator authorized then
                      let token = List.find is_signer_operator authorized in
                      malformed
                        (Printf.sprintf
                           "tx_signer_count authorized signer CSV contains \
                            operator token %S"
                           token)
                    else
                      (* Order: raw stripped-token integrity above, then
                         exact 56-hex → 28 bytes, then duplicate/threshold on
                         the normalized axis. Binary values are not rechecked
                         as identifiers. *)
                      let rec normalize_all acc = function
                        | [] -> Ok (List.rev acc)
                        | pkh :: rest -> (
                            match
                              Dsl.normalize_source_keyhash ~line:lineno pkh
                            with
                            | Ok key -> normalize_all (key :: acc) rest
                            | Error (msg, _) -> Error msg)
                      in
                      match normalize_all [] authorized with
                      | Error msg -> Error msg
                      | Ok authorized ->
                          if duplicate_strings authorized then
                            malformed
                              "tx_signer_count authorized signer CSV contains duplicates"
                          else if threshold > List.length authorized then
                            malformed
                              (Printf.sprintf
                                 "tx_signer_count threshold %d exceeds authorized signer count %d"
                                 threshold (List.length authorized))
                          else Ok { threshold; authorized })

let parse_signer_count_surface lines =
  let count = ref None in
  let has_goal = ref false in
  let err = ref None in
  (* Guarded on [!err = None] throughout, so the last line examined is the
     one that failed. *)
  let err_line = ref None in
  List.iter
    (fun (lineno, line) ->
      if !err = None then err_line := Some lineno;
      if !err = None then
        if is_count_candidate line then
          (match parse_signer_count_fact ~lineno line with
          | Error msg -> err := Some msg
          | Ok fact ->
              if !count = None then count := Some fact
              else
                err :=
                  Some
                    "residual SC surface: multiple tx_signer_count facts are not allowed")
        else if is_residual_goal line then has_goal := true
        else if
          starts_with_ci line "tx_signed_by("
          || starts_with_ci line "tx_lower_bound("
          || starts_with_ci line "tx_paid_to("
        then
          err :=
            Some
              "residual SC surface: tx_signer_count cannot be mixed with \
               tx_signed_by, tx_lower_bound, or tx_paid_to"
        else
          err :=
            Some
              (Printf.sprintf
                 "residual SC surface: unexpected line in tx_signer_count \
                  program: %S"
                 line))
    lines;
  match (!err, !count, !has_goal) with
  | Some msg, _, _ -> Residual_error (msg, !err_line)
  | None, None, _ ->
      Residual_error ("residual SC surface: missing tx_signer_count fact", None)
  | None, Some fact, _ -> Residual_count fact

(** The record-view parser (WO "the script argument as a record").

    Runs only when a record declaration is present ({!is_record_declaration}),
    and then every substantive line must belong to the record view. Validation
    is a post-pass, so declaration and use order never matters: a use may name
    a variable whose declaration has not been seen yet.

    What this pass enforces, in order:
      - [:- residual_sc.] is optional sugar; the legs already state the query;
      - the Plutus version and the script purpose are declared — a source
        that says nothing about its target is refused here, because the
        backend cannot tell a declaration from an omission;
      - the purpose narrows what is reachable: a datum exists only under
        spending, and the mint facts / deadline leg only make sense where
        they do not contradict the declared purpose;
      - every variable a leg names is bound by a declaration, at the right
        kind, and every declared binding is used.

    A program that reads neither the datum nor the redeemer may simply not
    mention them; [datum(_).] and [redeemer(_).] are how a source says it saw
    the argument and deliberately did not consult it. *)
let parse_record_surface lines =
  let module FK = Cabol_backend.Residual_sc_fragment in
  let err = ref None in
  let err_line = ref None in
  let fail lineno msg =
    if !err = None then (err_line := Some lineno; err := Some msg)
  in
  let version = ref None in
  let purpose = ref None in
  let datum = ref None in
  let redeemer = ref None in
  let legs = ref [] in
  let bound_uses = ref [] in
  let has_validity = ref false in
  let validity_line = ref 0 in
  let mint_one = ref false in
  let authority = ref None in
  let mint_line = ref 0 in
  let first_record_line = ref None in
  let note_record_line lineno =
    if !first_record_line = None then first_record_line := Some lineno
  in
  let parse_version lineno arg =
    let v = String.lowercase_ascii (squish arg) in
    match v with
    | "v1" -> Some Cabol_backend.Backend_config.Cardano_uplc_v1
    | "v2" -> Some Cabol_backend.Backend_config.Cardano_uplc_v2
    | "v3" -> Some Cabol_backend.Backend_config.Cardano_uplc_v3
    | _ ->
        fail lineno
          (Printf.sprintf
             "residual SC surface: unsupported Plutus version %S: expected \
              plutus(v1), plutus(v2), or plutus(v3)"
             v);
        None
  in
  (* datum_type(name, label(Var)::kind, ...). The name is for diagnostics;
     the fields are positional, the first declared field being datum field 0.
     A [_] spec consumes a position without binding it, so a later field is
     reachable without forcing an earlier one to be used. *)
  let parse_datum_type lineno line =
    match statement_body line with
    | None ->
        fail lineno
          "residual SC surface: malformed datum_type declaration (expected \
           datum_type(name, label(Var)::kind, ...).)";
        None
    | Some body -> (
        try
          let i = String.index body '(' in
          let j = String.rindex body ')' in
          let inner = String.sub body (i + 1) (j - i - 1) in
          match String.split_on_char ',' inner with
          | [] | [ _ ] ->
              fail lineno
                "residual SC surface: datum_type(name, ...) must name at \
                 least one field";
              None
          | name_token :: spec_tokens ->
              let name = String.trim name_token in
              if
                List.exists
                  (fun t -> String.equal (String.trim t) "")
                  spec_tokens
              then
                (fail lineno
                   "residual SC surface: malformed datum_type declaration \
                    (empty field)";
                 None)
              else if not (is_datum_label_token name) then
                (fail lineno
                   (Printf.sprintf
                      "residual SC surface: datum_type name %S must be a \
                       lowercase name"
                      name);
                 None)
              else if
                is_reserved_signer_token name || is_signer_operator name
                || is_signer_structural name
              then
                (fail lineno
                   (Printf.sprintf
                      "residual SC surface: datum_type name %S is reserved"
                      name);
                 None)
              else
                let parsed =
                  List.map
                    (fun token ->
                      let token = String.trim token in
                      if token = "_" then Ok Record_skip
                      else
                        match field_spec_of ~subject:"datum field" token with
                        | Ok field -> Ok (Record_binding field)
                        | Error msg -> Error msg)
                    spec_tokens
                in
                (match
                   List.find_map
                     (function Error m -> Some m | Ok _ -> None)
                     parsed
                 with
                 | Some msg ->
                     fail lineno msg;
                     None
                 | None ->
                     let fields =
                       List.map
                         (invariant_unwrap ~site:"record surface field list")
                         parsed
                     in
                     let bound_fields =
                       List.filter_map
                         (function
                           | Record_binding f -> Some f
                           | Record_skip -> None)
                         fields
                     in
                     let labels =
                       List.map (fun f -> f.field_label) bound_fields
                     in
                     let vars = List.map (fun f -> f.field_var) bound_fields in
                     if duplicate_strings labels then
                       (fail lineno
                          "residual SC surface: duplicate datum_type field \
                           labels are not allowed";
                        None)
                     else if duplicate_strings vars then
                       (fail lineno
                          "residual SC surface: duplicate datum_type \
                           variables are not allowed";
                        None)
                     else Some (Datum_type { name; fields }))
        with Not_found | Invalid_argument _ | Failure _ ->
          fail lineno "residual SC surface: malformed datum_type declaration";
          None)
  in
  (* redeemer(_). / redeemer(V::bytes). / redeemer(label(Var)::kind, ...).
     The redeemer is not always a record — FC02's is a bare byte string,
     FC06's a bare preimage — so the bare form exists and needs its own kind
     annotation. *)
  let parse_redeemer lineno line =
    match statement_body line with
    | None ->
        fail lineno "residual SC surface: malformed redeemer declaration";
        None
    | Some body -> (
        try
          let i = String.index body '(' in
          let j = String.rindex body ')' in
          let inner = String.sub body (i + 1) (j - i - 1) in
          let squished = String.lowercase_ascii (squish inner) in
          if squished = "_" then Some Redeemer_ignored
          else if String.contains inner '(' then
            let tokens =
              List.map String.trim (String.split_on_char ',' inner)
            in
            if List.exists (fun t -> t = "") tokens then
              (fail lineno
                 "residual SC surface: malformed redeemer declaration \
                  (empty field)";
               None)
            else
              let parsed =
                List.map
                  (fun token ->
                    if token = "_" then Ok Record_skip
                    else
                      match field_spec_of ~subject:"redeemer field" token with
                      | Ok field -> Ok (Record_binding field)
                      | Error msg -> Error msg)
                  tokens
              in
              (match
                 List.find_map
                   (function Error m -> Some m | Ok _ -> None)
                   parsed
               with
               | Some msg ->
                   fail lineno msg;
                   None
               | None ->
                   let fields =
                     List.map
                       (invariant_unwrap ~site:"record surface field list")
                       parsed
                   in
                   let bound_fields =
                     List.filter_map
                       (function
                         | Record_binding f -> Some f
                         | Record_skip -> None)
                       fields
                   in
                   let labels =
                     List.map (fun f -> f.field_label) bound_fields
                   in
                   let vars = List.map (fun f -> f.field_var) bound_fields in
                   if duplicate_strings labels then
                     (fail lineno
                        "residual SC surface: duplicate redeemer field labels \
                         are not allowed";
                       None)
                   else if duplicate_strings vars then
                     (fail lineno
                        "residual SC surface: duplicate redeemer variables \
                         are not allowed";
                       None)
                   else Some (Redeemer_record fields))
          else
            (* bare value redeemer: V::kind *)
            (match String.split_on_char ':' (squish inner) with
             | var :: "" :: kind :: _ ->
                 let kind = String.lowercase_ascii kind in
                 if not (is_datum_var_token var) then
                   (fail lineno
                      (Printf.sprintf
                         "residual SC surface: redeemer(V::bytes) must bind \
                          an uppercase variable, found %S"
                         var);
                    None)
                 else if is_reserved_signer_token var then
                   (fail lineno
                      (Printf.sprintf
                         "residual SC surface: redeemer variable %S is reserved"
                         var);
                    None)
                 else
                   (match kind with
                    | "bytes" ->
                        Some (Redeemer_value { var; kind = FK.Datum_bytes })
                    | "int" -> Some (Redeemer_value { var; kind = FK.Datum_int })
                    | _ ->
                        fail lineno
                          "residual SC surface: redeemer(V::bytes) must be \
                           annotated ::bytes or ::int";
                        None)
             | _ ->
                 fail lineno
                   "residual SC surface: malformed redeemer declaration \
                    (expected redeemer(_), redeemer(V::bytes), or \
                    redeemer(label(Var)::kind, ...))";
                 None)
        with Not_found | Invalid_argument _ | Failure _ ->
          fail lineno "residual SC surface: malformed redeemer declaration";
          None)
  in
  (* Operand shapes shared with the C7 handlers: an unquoted uppercase token
     is a variable use, anything else a literal with quotes stripped. *)
  let operand_of body =
    try
      let i = String.index body '(' in
      let j = String.rindex body ')' in
      let raw = String.trim (String.sub body (i + 1) (j - i - 1)) in
      if quote_count raw = 0 && is_datum_var_token raw then Ok (`Var raw)
      else Ok (`Lit (strip_q raw))
    with Not_found | Invalid_argument _ | Failure _ -> Error "malformed"
  in
  List.iter
    (fun (lineno, line) ->
      if !err = None then err_line := Some lineno;
      if !err = None then
        let low = String.lowercase_ascii line in
        let () =
          match split_directive line with
          | Some ("residual_sc", None) ->
              (* Optional sugar: selects the residual route. The legs already
                 state the query. *)
              ()
          | Some ("residual_sc", Some _) ->
              fail lineno
                "residual SC surface: the residual goal takes no argument \
                 (:- residual_sc.)"
          | Some ("plutus", Some arg) ->
              note_record_line lineno;
              if !version <> None then
                fail lineno "residual SC surface: duplicate :- plutus declarations"
              else
                (match parse_version lineno arg with
                 | Some target -> version := Some (target, lineno)
                 | None -> ())
          | Some ("plutus", None) ->
              note_record_line lineno;
              fail lineno
                "residual SC surface: the Plutus version declaration needs an \
                 argument: :- plutus(v3)."
          | Some ("purpose", Some arg) ->
              note_record_line lineno;
              if !purpose <> None then
                fail lineno "residual SC surface: duplicate :- purpose declarations"
              else
                (match String.lowercase_ascii (squish arg) with
                 | "spending" -> purpose := Some (Record_spending, lineno)
                 | "minting" -> purpose := Some (Record_minting, lineno)
                 | other ->
                     fail lineno
                       (Printf.sprintf
                          "residual SC surface: purpose %S is not wired; this \
                           backend guards spending and minting only"
                          other))
          | Some ("purpose", None) ->
              note_record_line lineno;
              fail lineno
                "residual SC surface: the purpose declaration needs an \
                 argument: :- purpose(spending)."
          | Some (name, _) ->
              fail lineno
                (Printf.sprintf
                   "residual SC surface: unexpected directive :- %s; the \
                    record view allows plutus, purpose, and residual_sc"
                   name)
          | None ->
              if starts_with_ci line "datum_type(" then (
                note_record_line lineno;
                if !datum <> None then
                  fail lineno
                    "residual SC surface: duplicate datum_type/datum declarations"
                else
                  match parse_datum_type lineno line with
                  | Some shape -> datum := Some (shape, lineno)
                  | None -> ())
              else if is_datum_ignore_line line then (
                note_record_line lineno;
                if !datum <> None then
                  fail lineno
                    "residual SC surface: duplicate datum_type/datum declarations"
                else datum := Some (Datum_ignored, lineno))
              else if starts_with_ci line "datum(" then
                fail lineno
                  "residual SC surface: datum(...) is the pre-record \
                   declaration; the record view declares datum_type(name, ...) \
                   or ignores the datum with datum(_)"
              else if starts_with_ci line "redeemer(" then (
                note_record_line lineno;
                if !redeemer <> None then
                  fail lineno "residual SC surface: duplicate redeemer declarations"
                else
                  match parse_redeemer lineno line with
                  | Some shape -> redeemer := Some (shape, lineno)
                  | None -> ())
              else if starts_with_ci line "tx_signed_by(" then (
                match statement_body line with
                | None ->
                    fail lineno "residual SC surface: malformed tx_signed_by"
                | Some body -> (
                    match operand_of body with
                    | Error _ ->
                        fail lineno
                          "residual SC surface: malformed tx_signed_by"
                    | Ok (`Var v) ->
                        bound_uses := (v, lineno, true) :: !bound_uses;
                        legs := Signer_bound v :: !legs
                    | Ok (`Lit s) -> legs := Signer s :: !legs))
              else if starts_with_ci line "tx_lower_bound(" then (
                match statement_body line with
                | None ->
                    fail lineno "residual SC surface: malformed tx_lower_bound"
                | Some body -> (
                    match operand_of body with
                    | Error _ ->
                        fail lineno
                          "residual SC surface: malformed tx_lower_bound"
                    | Ok (`Var v) ->
                        if !has_validity then
                          fail lineno
                            "residual SC surface: duplicate tx_lower_bound \
                             facts are not allowed"
                        else (
                          has_validity := true;
                          validity_line := lineno;
                          bound_uses := (v, lineno, false) :: !bound_uses;
                          legs := Valid_bound v :: !legs)
                    | Ok (`Lit s) -> (
                        match int_of_string_opt s with
                        | Some d when d >= 0 ->
                            if !has_validity then
                              fail lineno
                                "residual SC surface: duplicate \
                                 tx_lower_bound facts are not allowed"
                            else (
                              has_validity := true;
                              validity_line := lineno;
                              legs := Valid d :: !legs)
                        | Some _ ->
                            (* DEF-K-03 (defect packet 2026-09-27): a negative
                               deadline slot is trivially true on-chain;
                               refuse at the line like the canonical route. *)
                            fail lineno
                              "residual SC surface: tx_lower_bound must be \
                               non-negative"
                        | None ->
                            fail lineno
                              (Printf.sprintf
                                 "residual SC surface: invalid tx_lower_bound %S"
                                 s))))
              else if starts_with_ci line "tx_paid_to(" then
                fail lineno
                  "residual SC surface: tx_paid_to is not wired to the record view"
              else if starts_with_ci line "tx_redeemer_message(" then
                fail lineno
                  "residual SC surface: tx_redeemer_message is the pre-record \
                   redeemer check; the record view binds the redeemer with \
                   redeemer(...)"
              else if starts_with_ci line "tx_redeemer_sha256(" then
                fail lineno
                  "residual SC surface: tx_redeemer_sha256 is the pre-record \
                   redeemer check; the record view binds the redeemer with \
                   redeemer(...)"
              else if is_count_candidate line then
                fail lineno
                  "residual SC surface: tx_signer_count cannot be combined \
                   with the record view"
              else if is_always_accept_line line then (
                if List.exists (function Always_accept -> true | _ -> false) !legs
                then
                  fail lineno
                    "residual SC surface: duplicate always_accept facts"
                else legs := Always_accept :: !legs)
              else if String.starts_with ~prefix:"mints_exactly_one" low then begin
                if !mint_one then
                  fail lineno
                    "residual SC surface: duplicate mints_exactly_one facts"
                else (
                  mint_one := true;
                  mint_line := lineno)
              end
              else if String.starts_with ~prefix:"authority_spent(" low then (
                match statement_body line with
                | None ->
                    fail lineno "residual SC surface: malformed authority_spent"
                | Some body -> (
                    try
                      let i = String.index body '(' in
                      let j = String.rindex body ')' in
                      let args = String.sub body (i + 1) (j - i - 1) in
                      match String.split_on_char ',' args with
                      | [ tx; index ] -> (
                          let tx_id = strip_q (String.trim tx) in
                          match int_of_string_opt (String.trim index) with
                          | Some value when value >= 0 && tx_id <> "" -> (
                              match
                                Dsl.normalize_source_txid ~line:lineno tx_id
                              with
                              | Ok tx_norm ->
                                  if !authority <> None then
                                    fail lineno
                                      "residual SC surface: duplicate \
                                       authority_spent facts"
                                  else (
                                    authority := Some (tx_norm, value);
                                    mint_line := lineno)
                              | Error (msg, line) -> fail line msg)
                          | _ ->
                              fail lineno
                                "residual SC surface: authority_spent expects \
                                 (<tx-id>, <non-negative index>)")
                      | _ ->
                          fail lineno
                            "residual SC surface: authority_spent expects \
                             (<tx-id>, <index>)"
                    with Not_found | Invalid_argument _ | Failure _ ->
                      fail lineno
                        "residual SC surface: malformed authority_spent"))
              else if
                String.starts_with ~prefix:"fact " low
                || String.starts_with ~prefix:"rule " low
                || String.starts_with ~prefix:"threshold" low
                || String.starts_with ~prefix:"forbid" low
                || String.starts_with ~prefix:"predicate" low
                || String.starts_with ~prefix:"column" low
              then
                fail lineno
                  "residual SC surface: FACT/RULE/THRESHOLD not allowed on \
                   residual_sc route (use normal CardaLog path)"
              else
                fail lineno
                  (Printf.sprintf
                     "residual SC surface: substantive line %S is not allowed \
                      in a record-view program"
                     line)
        in
        ())
    lines;
  let located msg line = Residual_error (msg, Some line) in
  match !err with
  | Some msg -> Residual_error (msg, !err_line)
  | None ->
      let first_line =
        match !first_record_line with Some l -> l | None -> 1
      in
      if !version = None then
        located
          "residual SC surface: the program does not declare its Plutus \
           version; state :- plutus(v3)."
          first_line
      else if !purpose = None then
        located
          "residual SC surface: the program does not declare its script \
           purpose; state :- purpose(spending). or :- purpose(minting)."
          first_line
      else
        let purpose_decl, purpose_line = Option.get !purpose in
        let target, _ = Option.get !version in
        (* The purpose narrows ScriptInfo: the datum exists only in the
           Spending variant, the mint facts only under Minting, and the
           deadline leg's guard is Spending. *)
        if purpose_decl = Record_minting && !datum <> None then
          let _, dline = Option.get !datum in
          located
            "residual SC surface: the datum lives in the Spending variant of \
             ScriptInfo; a minting program cannot name a datum"
            dline
        else if
          purpose_decl = Record_spending && (!mint_one || !authority <> None)
        then
          located
            "residual SC surface: mints_exactly_one/authority_spent claim the \
             Minting purpose; this program declares spending"
            !mint_line
        else if purpose_decl = Record_minting && !has_validity then
          located
            "residual SC surface: the deadline leg gates the spending purpose; \
             a minting program cannot state tx_lower_bound"
            !validity_line
        else
          (* Variable resolution and the declared-but-never-used rule. *)
          let datum_bindings =
            match !datum with
            | Some (Datum_type { fields; _ }, dline) ->
                List.filter_map
                  (function
                    | Record_binding f ->
                        Some
                          ( f.field_var,
                            f.field_kind,
                            Printf.sprintf "datum field %s(%s)" f.field_label
                              f.field_var,
                            dline )
                    | Record_skip -> None)
                  fields
            | _ -> []
          in
          let redeemer_bindings =
            match !redeemer with
            | Some (Redeemer_value { var; kind }, rline) ->
                [ (var, kind, "redeemer binding " ^ var, rline) ]
            | Some (Redeemer_record fields, rline) ->
                List.filter_map
                  (function
                    | Record_binding f ->
                        Some
                          ( f.field_var,
                            f.field_kind,
                            Printf.sprintf "redeemer field %s(%s)" f.field_label
                              f.field_var,
                            rline )
                    | Record_skip -> None)
                  fields
            | _ -> []
          in
          let bindings = datum_bindings @ redeemer_bindings in
          (* A variable bound by both declarations is reported at the later
             declaration — the one that introduced the collision. *)
          let cross_dup =
            List.find_map
              (fun (var, _, _, _) ->
                match
                  ( List.find_opt
                      (fun (v, _, _, _) -> String.equal v var)
                      datum_bindings,
                    List.find_opt
                      (fun (v, _, _, _) -> String.equal v var)
                      redeemer_bindings )
                with
                | Some (_, _, _, dline), Some (_, _, _, rline) ->
                    Some (var, max dline rline)
                | _ -> None)
              bindings
          in
          let resolve_use (var, uline, signer_use) =
            let predicate =
              if signer_use then "tx_signed_by" else "tx_lower_bound"
            in
            match
              List.find_opt (fun (v, _, _, _) -> String.equal v var) bindings
            with
            | None ->
                Some
                  ( Printf.sprintf
                      "residual SC surface: %s names the variable %S, which \
                       no datum_type or redeemer declaration binds"
                      predicate var,
                    uline )
            | Some (_, kind, _, _) ->
                let wanted =
                  if signer_use then FK.Datum_bytes else FK.Datum_int
                in
                if kind <> wanted then
                  Some
                    ( Printf.sprintf
                        "residual SC surface: %s names the variable %S, a %s \
                         binding; %s compares %s"
                        predicate var
                        (match kind with
                         | FK.Datum_bytes -> "bytes"
                         | FK.Datum_int -> "int")
                        predicate
                        (if signer_use then "bytes" else "integers"),
                      uline )
                else None
          in
          let used var =
            List.exists (fun (v, _, _) -> String.equal v var) !bound_uses
          in
          let unused =
            List.find_map
              (fun (var, _, desc, dline) ->
                if used var then None
                else
                  Some
                    ( Printf.sprintf
                        "residual SC surface: %s is declared but never used"
                        desc,
                      dline ))
              bindings
          in
          let resolved_legs = List.rev !legs in
          (match cross_dup with
           | Some (var, dup_line) ->
               located
                 (Printf.sprintf
                    "residual SC surface: the variable %S is bound by both \
                     the datum and the redeemer"
                    var)
                 dup_line
           | None -> (
               match List.find_map resolve_use (List.rev !bound_uses) with
               | Some (msg, line) -> located msg line
               | None -> (
                   match unused with
                   | Some (msg, line) -> located msg line
                   | None ->
                       let has_always =
                         List.mem Always_accept resolved_legs
                       in
                       let other_legs =
                         List.exists
                           (function Always_accept -> false | _ -> true)
                           resolved_legs
                       in
                       if has_always && (other_legs || !mint_one || !authority <> None)
                       then
                         Residual_error
                           ( "residual SC surface: always_accept states no \
                              condition and cannot be combined with other facts",
                             Some first_line )
                       else if
                         resolved_legs = [] && not !mint_one
                         && !authority = None
                       then
                         Residual_error
                           ( "residual SC surface: the record view states no \
                              demand",
                             Some first_line )
                       else if
                         purpose_decl = Record_minting
                         && (match !redeemer with
                             | Some (Redeemer_value _, _)
                             | Some (Redeemer_record _, _) ->
                                 false
                             | _ -> true)
                         && not !mint_one && !authority = None
                         && not has_always
                       then
                         (* Nothing outermost would record the Minting
                            purpose: every leg here gates Spending, so the
                            declared purpose would be silently lost. *)
                         located
                           "residual SC surface: nothing carries the Minting \
                            purpose — bind the redeemer or state a minting fact"
                           purpose_line
                       else
                         Residual_record
                           {
                             rp_target = target;
                             rp_purpose = purpose_decl;
                             rp_datum = Option.map fst !datum;
                             rp_datum_line =
                               (match !datum with
                                | Some (_, l) -> l
                                | None -> 0);
                             rp_redeemer = Option.map fst !redeemer;
                             rp_redeemer_line =
                               (match !redeemer with
                                | Some (_, l) -> l
                                | None -> 0);
                             rp_legs = resolved_legs;
                             rp_mint_one = !mint_one;
                             rp_authority = !authority;
                           })))

let parse_legs_lines (lines : (int * string) list) : parse_result =
  let has_record_intent =
    List.exists (fun (_, line) -> is_record_declaration line) lines
  in
  (* The narrowing view's markers (:- context / script(...)) are disjoint
     from every earlier route's, so detection is unambiguous. *)
  let has_narrowing_intent =
    List.exists (fun (_, line) -> Residual_sc_narrowing.is_marker line) lines
  in
  let has_residual_intent =
    has_narrowing_intent
    ||
    has_record_intent
    ||
    List.exists
      (fun (_, line) ->
        is_residual_goal line || is_tx_candidate line
        || starts_with_ci line "datum("
        || is_always_accept_line line)
      lines
  in
  if not has_residual_intent then Not_residual
  else if has_narrowing_intent then
    (match Residual_sc_narrowing.parse lines with
     | Error (msg, line) -> Residual_error (msg, line)
     | Ok program -> Residual_narrowing program)
  else if has_record_intent then parse_record_surface lines
  else if List.exists (fun (_, line) -> is_count_candidate line) lines then
    parse_signer_count_surface lines
  else
  let legs = ref [] in
  let hit = ref false in
  let has_residual_sc_goal = ref false in
  let mint_one = ref false in
  let authority = ref None in
  let mint_seen = ref false in
  let mint_mix () =
    "residual SC surface: mints_exactly_one/authority_spent claim the Minting \
     purpose and cannot be mixed with tx_signed_by, tx_lower_bound, or \
     tx_paid_to"
  in
  let has_validity = ref false in
  let has_paid = ref false in
  (* C7: the single datum(...) declaration and the variable uses that wait
     for it. [bound_uses] keeps the source line of each use so the post-pass
     can reject an unknown or wrongly-typed variable at its own line. *)
  let datum_fields : datum_field list ref = ref [] in
  let datum_line = ref 0 in
  let datum_seen = ref false in
  let bound_uses : (string * int * bool) list ref = ref [] in
  let datum_mix what =
    Printf.sprintf
      "residual SC surface: %s cannot be combined with datum(...) binding" what
  in
  let err = ref None in
  let err_line = ref None in
  (* C7 datum declaration: [datum(label(Var)::kind, ...).] Fields are
     positional — the first declared field is datum field 0 — and the kind
     annotation selects the on-chain decode. *)
  let parse_datum_fact line =
    let malformed msg = Error ("residual SC surface: " ^ msg) in
    match statement_body line with
    | None ->
        malformed
          "malformed datum declaration (expected datum(label(Var)::kind, ...).)"
    | Some line_s -> (
        try
          let i = String.index line_s '(' in
          let j = String.rindex line_s ')' in
          let inner = String.sub line_s (i + 1) (j - i - 1) in
          let specs = List.map String.trim (String.split_on_char ',' inner) in
          if List.exists (fun spec -> spec = "") specs then
            malformed "datum(...) must name at least one field"
          else
            let parse_spec spec = field_spec_of ~subject:"datum field" spec in
            let parsed = List.map parse_spec specs in
            (match List.find_map (function Error m -> Some m | Ok _ -> None) parsed with
             | Some msg -> Error msg
             | None ->
                 let fields =
                   List.map
                     (invariant_unwrap ~site:"record surface field list")
                     parsed
                 in
                 let labels = List.map (fun f -> f.field_label) fields in
                 let vars = List.map (fun f -> f.field_var) fields in
                 if duplicate_strings labels then
                   malformed "duplicate datum field labels are not allowed"
                 else if duplicate_strings vars then
                   malformed "duplicate datum variables are not allowed"
                 else Ok fields)
        with Not_found | Invalid_argument _ | Failure _ ->
          malformed "malformed datum declaration")
  in
  List.iter
    (fun (lineno, line) ->
      if !err = None then err_line := Some lineno;
      if !err = None then
        let low = String.lowercase_ascii line in
        if is_residual_goal line
        then has_residual_sc_goal := true
        else if String.starts_with ~prefix:"mints_exactly_one" low then (
          hit := true;
          if !datum_seen then err := Some (datum_mix "mints_exactly_one")
          else if !legs <> [] then err := Some (mint_mix ())
          else if !mint_one then
            err := Some "residual SC surface: duplicate mints_exactly_one facts"
          else (
            mint_seen := true;
            mint_one := true))
        else if String.starts_with ~prefix:"authority_spent(" low then (
          match statement_body line with
          | None -> err := Some "residual SC surface: malformed authority_spent"
          | Some line_s -> (
              try
                hit := true;
                if !datum_seen then err := Some (datum_mix "authority_spent")
                else if !legs <> [] then err := Some (mint_mix ())
                else if !authority <> None then
                  err :=
                    Some "residual SC surface: duplicate authority_spent facts"
                else
                  let i = String.index line_s '(' in
                  let j = String.rindex line_s ')' in
                  let args = String.sub line_s (i + 1) (j - i - 1) in
                  match String.split_on_char ',' args with
                  | [ tx; index ] -> (
                      let tx_id = strip_q (String.trim tx) in
                      match int_of_string_opt (String.trim index) with
                      | Some value when value >= 0 && tx_id <> "" -> (
                          match
                            Dsl.normalize_source_txid ~line:lineno tx_id
                          with
                          | Ok tx_norm ->
                              mint_seen := true;
                              authority := Some (tx_norm, value)
                          | Error (msg, line) ->
                              err := Some msg;
                              err_line := Some line)
                      | _ ->
                          err :=
                            Some
                              "residual SC surface: authority_spent expects \
                               (<tx-id>, <non-negative index>)")
                  | _ ->
                      err :=
                        Some
                          "residual SC surface: authority_spent expects \
                           (<tx-id>, <index>)"
              with Not_found | Invalid_argument _ | Failure _ ->
                err := Some "residual SC surface: malformed authority_spent"))
        else if starts_with_ci line "datum(" then (
          hit := true;
          if !mint_seen then err := Some (datum_mix "mints_exactly_one/authority_spent")
          else if !datum_seen then
            err :=
              Some "residual SC surface: duplicate datum(...) facts are not allowed"
          else if
            List.exists
              (function
                | Paid _ | Redeemer_message _ | Redeemer_sha256 _
                | Always_accept | Valid_from_datum ->
                    true
                | _ -> false)
              !legs
          then err := Some (datum_mix "tx_paid_to/tx_redeemer_*/always_accept")
          else
            match parse_datum_fact line with
            | Error msg -> err := Some msg
            | Ok fields ->
                datum_seen := true;
                datum_line := lineno;
                datum_fields := fields)
        else if String.trim low = "tx_lower_bound(datum_deadline)." then (
          hit := true;
          if !mint_seen then err := Some (mint_mix ())
          else if !datum_seen then
            err := Some (datum_mix "tx_lower_bound(datum_deadline)")
          else if !has_validity then
            err := Some "residual SC surface: duplicate tx_lower_bound facts"
          else (
            has_validity := true;
            legs := Valid_from_datum :: !legs))
        else if is_always_accept_line line then (
          hit := true;
          if !mint_seen then err := Some (mint_mix ())
          else if !datum_seen then err := Some (datum_mix "always_accept")
          else if List.exists (function Always_accept -> true | _ -> false) !legs
          then err := Some "residual SC surface: duplicate always_accept facts"
          else legs := Always_accept :: !legs)
        else if String.starts_with ~prefix:"tx_redeemer_sha256(" low then (
          match statement_body line with
          | None -> err := Some "residual SC surface: malformed tx_redeemer_sha256"
          | Some line_s -> (
              try
                hit := true;
                if !mint_seen then err := Some (mint_mix ())
                else if !datum_seen then
                  err := Some (datum_mix "tx_redeemer_sha256")
                else
                  let i = String.index line_s '(' in
                  let j = String.rindex line_s ')' in
                  let arg = String.trim (String.sub line_s (i + 1) (j - i - 1)) in
                  let hex = strip_q arg in
                  match decode_hex hex with
                  | Some _ -> legs := Redeemer_sha256 hex :: !legs
                  | None ->
                      err :=
                        Some
                          "residual SC surface: tx_redeemer_sha256 expects an \
                           even-length hex digest"
              with Not_found | Invalid_argument _ | Failure _ ->
                err := Some "residual SC surface: malformed tx_redeemer_sha256"))
        else if String.starts_with ~prefix:"tx_redeemer_message(" low then (
          match statement_body line with
          | None ->
              err := Some "residual SC surface: malformed tx_redeemer_message"
          | Some line_s -> (
              try
                hit := true;
                if !mint_seen then err := Some (mint_mix ())
                else if !datum_seen then
                  err := Some (datum_mix "tx_redeemer_message")
                else
                  let i = String.index line_s '(' in
                  let j = String.rindex line_s ')' in
                  let arg = String.trim (String.sub line_s (i + 1) (j - i - 1)) in
                  let n = String.length arg in
                  if n >= 2 && arg.[0] = '"' && arg.[n - 1] = '"' then
                    legs := Redeemer_message (String.sub arg 1 (n - 2)) :: !legs
                  else
                    err :=
                      Some
                        "residual SC surface: tx_redeemer_message expects a \
                         quoted message"
              with Not_found | Invalid_argument _ | Failure _ ->
                err := Some "residual SC surface: malformed tx_redeemer_message"))
        else if String.starts_with ~prefix:"tx_signed_by(" low then (
          match statement_body line with
          | None -> err := Some "residual SC surface: malformed tx_signed_by"
          | Some line_s -> (
              try
                hit := true;
                let i = String.index line_s '(' in
                let j = String.rindex line_s ')' in
                let raw = String.trim (String.sub line_s (i + 1) (j - i - 1)) in
                if !mint_seen then err := Some (mint_mix ())
                else if quote_count raw = 0 && is_datum_var_token raw then (
                  (* C7: uppercase unquoted operand — a datum variable use.
                     Whether [raw] is bound (and at the right type) is the
                     post-pass's call, at this line. *)
                  bound_uses := (raw, lineno, true) :: !bound_uses;
                  legs := Signer_bound raw :: !legs)
                else legs := Signer (strip_q raw) :: !legs
              with Not_found | Invalid_argument _ | Failure _ ->
                err := Some "residual SC surface: malformed tx_signed_by"))
        else if String.starts_with ~prefix:"tx_lower_bound(" low then (
          match statement_body line with
          | None -> err := Some "residual SC surface: malformed tx_lower_bound"
          | Some line_s -> (
              try
                let i = String.index line_s '(' in
                let j = String.rindex line_s ')' in
                let n = String.trim (String.sub line_s (i + 1) (j - i - 1)) in
                (* A deadline leg after a mint fact used to be accepted and
                   then SILENTLY DROPPED by the final mint classification
                   (Residual_mint carries no legs) — order-dependently: the
                   same legs in the other order were rejected by the mint
                   arm's [legs <> []] check. Reject here, at the deadline
                   line, so both orders refuse identically (adversarial
                   review: minting/deadline accepted by one view, rejected
                   by its equivalent). *)
                if !mint_seen then err := Some (mint_mix ())
                else if quote_count n = 0 && is_datum_var_token n then (
                  hit := true;
                  if !has_validity then
                    err :=
                      Some
                        "residual SC surface: duplicate tx_lower_bound facts \
                         are not allowed"
                  else (
                    has_validity := true;
                    bound_uses := (n, lineno, false) :: !bound_uses;
                    legs := Valid_bound n :: !legs))
                else
                  match int_of_string_opt n with
                  | Some d when d >= 0 ->
                      if !has_validity then
                        err :=
                          Some
                            "residual SC surface: duplicate tx_lower_bound facts \
                             are not allowed"
                      else (
                        hit := true;
                        has_validity := true;
                        legs := Valid d :: !legs)
                  | Some _ ->
                      (* DEF-K-03: a negative deadline slot is trivially true
                         on-chain; refuse at the line like the canonical
                         route. *)
                      err :=
                        Some
                          "residual SC surface: tx_lower_bound must be \
                           non-negative"
                  | None ->
                      err :=
                        Some
                          (Printf.sprintf
                             "residual SC surface: invalid tx_lower_bound %S" n)
              with Not_found | Invalid_argument _ | Failure _ ->
                err := Some "residual SC surface: malformed tx_lower_bound"))
        else if String.starts_with ~prefix:"tx_paid_to(" low then (
          match statement_body line with
          | None -> err := Some "residual SC surface: malformed tx_paid_to"
          | Some line_s -> (
              try
                let i = String.index line_s '(' in
                let j = String.rindex line_s ')' in
                let inner = String.sub line_s (i + 1) (j - i - 1) in
                (* Same order-independence fix as tx_lower_bound: a paid leg
                   after a mint fact must be refused at its line, never
                   silently dropped by the mint classification. *)
                if !mint_seen then err := Some (mint_mix ())
                else
                match String.split_on_char ',' inner with
                | [ a; n ] -> (
                    match int_of_string_opt (String.trim n) with
                    | Some need when need >= 0 ->
                        if !datum_seen then
                          err := Some (datum_mix "tx_paid_to")
                        else if !has_paid then
                          err :=
                            Some
                              "residual SC surface: duplicate tx_paid_to facts \
                               are not allowed"
                        else (
                          hit := true;
                          has_paid := true;
                          legs := Paid (strip_q (String.trim a), need) :: !legs)
                    | Some _ ->
                        (* DEF-K-03 (defect packet 2026-09-27): a negative
                           lovelace need is trivially true on-chain; refuse at
                           the line like the canonical route. *)
                        err :=
                          Some
                            "residual SC surface: tx_paid_to amount must be \
                             non-negative"
                    | None ->
                        err :=
                          Some
                            (Printf.sprintf
                               "residual SC surface: invalid tx_paid_to need %S" n))
                | _ -> err := Some "residual SC surface: malformed tx_paid_to"
              with Not_found | Invalid_argument _ | Failure _ ->
                err := Some "residual SC surface: malformed tx_paid_to"))
        else
          (* Every substantive line must belong to the residual route once
             residual intent has been detected, regardless of source order. *)
          if
            String.starts_with ~prefix:"fact " low
            || String.starts_with ~prefix:"rule " low
            || String.starts_with ~prefix:"threshold" low
            || String.starts_with ~prefix:"forbid" low
            || String.starts_with ~prefix:"predicate" low
            || String.starts_with ~prefix:"column" low
          then
            err :=
              Some
                "residual SC surface: FACT/RULE/THRESHOLD not allowed on \
                 residual_sc route (use normal CardaLog path)"
          else
            err :=
              Some
                (Printf.sprintf
                   "residual SC surface: substantive non-residual line %S \
                    is not allowed"
                   line))
    lines;
  (* C7 post-pass: resolve the datum variable uses against the declaration.
     Order-independent — the use may precede [datum(...)] in the source — so
     it runs after every line has been seen, and reports at the use's line. *)
  let check_datum_uses () =
    let uses = List.rev !bound_uses in
    if not !datum_seen then (
      (* No declaration: an uppercase signer operand reverts to the pre-C7
         literal reading. A validity operand cannot revert — it was never an
         integer — so it names its line. *)
      legs :=
        List.map
          (function Signer_bound v -> Signer v | leg -> leg)
          !legs;
      List.find_map
        (fun (var, line, signer_use) ->
          if signer_use then None
          else
            Some
              ( Printf.sprintf
                  "residual SC surface: tx_lower_bound names the variable %S \
                   but no datum(...) declaration binds it"
                  var,
                line ))
        uses)
    else
      List.find_map
        (fun (var, line, signer_use) ->
          let predicate = if signer_use then "tx_signed_by" else "tx_lower_bound" in
          match
            List.find_opt (fun f -> String.equal f.field_var var) !datum_fields
          with
          | None ->
              Some
                ( Printf.sprintf
                    "residual SC surface: %s names datum variable %S, which \
                     the datum(...) declaration does not bind"
                    predicate var,
                  line )
          | Some field ->
              let wanted =
                if signer_use then Cabol_backend.Residual_sc_fragment.Datum_bytes
                else Cabol_backend.Residual_sc_fragment.Datum_int
              in
              if field.field_kind <> wanted then
                Some
                  ( Printf.sprintf
                      "residual SC surface: %s names datum variable %S, a %s \
                       field; %s compares %s"
                      predicate var
                      (match field.field_kind with
                       | Cabol_backend.Residual_sc_fragment.Datum_bytes -> "bytes"
                       | Cabol_backend.Residual_sc_fragment.Datum_int -> "int")
                      predicate
                      (if signer_use then "bytes" else "integers"),
                    line )
              else None)
        uses
  in
  match !err with
  | Some msg -> Residual_error (msg, !err_line)
  | None -> (
      match check_datum_uses () with
      | Some (msg, line) -> Residual_error (msg, Some line)
      | None ->
        (* [:- residual_sc.] is optional sugar. The tx_* facts, minting facts,
           and always_accept already state the residual query. *)
        if List.mem Always_accept !legs then
          Residual (List.rev !legs)
        else if !mint_seen then
          Residual_mint { mint_one = !mint_one; authority = !authority }
        else if !hit && (!legs <> [] || !datum_seen) then (
          (* A datum(...) declaration may stand alone: it still gates the
             Spending purpose and the datum shape, accepting a well-formed
             spending context with no further demand. [!datum_fields] is
             assigned once, in declaration order — field 0 is the first
             declared field — so no rev here. *)
          if !datum_seen then
            Residual_datum (!datum_fields, List.rev !legs, !datum_line)
          else Residual (List.rev !legs))
        else if !has_residual_sc_goal && !legs = [] && not !datum_seen then
          Residual_error
            ( "residual SC surface: :- residual_sc. but no tx_* or minting facts",
              None )
        else Not_residual)

(** FC02: exact redeemer message conjoined with the signer facts. The
    fragment plumbing lives in the shared line-DSL core; this wrapper keeps
    the CardaLog combination rules and their spellings, and refuses with a
    located diagnostic where the old route raised [Invalid_argument] (S6). *)
let compile_redeemer_with ?requested_optimization ?(residual_mode = Arts.Residual) (legs : leg list) =
  if
    List.exists
      (function
        | Valid _ | Paid _ | Signer_bound _ | Valid_bound _ | Valid_from_datum ->
            true
        | _ -> false)
      legs
  then
    Dsl.error_outcome ~code:"CLOG-RESIDUAL-SC" ~language_id:"cardalog"
      "tx_redeemer_message composes with tx_signed_by only; tx_lower_bound and \
       tx_paid_to are not yet wired to this route"
  else
    let signers =
      List.filter_map (function Signer p -> Some p | _ -> None) legs
    in
    let message =
      List.find_map (function Redeemer_message m -> Some m | _ -> None) legs
    in
    let sha256 =
      List.find_map (function Redeemer_sha256 h -> Some h | _ -> None) legs
    in
    match (message, sha256) with
    | Some _, Some _ ->
        Dsl.error_outcome ~code:"CLOG-RESIDUAL-SC" ~language_id:"cardalog"
          "tx_redeemer_message and tx_redeemer_sha256 cannot be combined"
    | None, Some hex -> (
        match decode_hex hex with
        | Some digest ->
            Dsl.compile_redeemer_route_with ?requested_optimization cardalog_fe ~residual_mode ~signers
              ~digest ()
        | None ->
            Dsl.error_outcome ~code:"CLOG-RESIDUAL-SC" ~language_id:"cardalog"
              "tx_redeemer_sha256 digest is not valid hex")
    | Some message, None ->
        Dsl.compile_redeemer_route_with ?requested_optimization cardalog_fe ~residual_mode ~signers ~message ()
    | None, None ->
        Dsl.error_outcome ~code:"CLOG-RESIDUAL-SC" ~language_id:"cardalog"
          "tx_redeemer_message composes with tx_signed_by only"

(** W10-D008: deadline projected from the Spending datum, conjoined with
    the signer legs. The fragment plumbing lives in the shared line-DSL
    core. *)
let compile_redeemer ?residual_mode __p1 =
  compile_redeemer_with ?residual_mode __p1

let compile_datum_deadline_with ?requested_optimization ?(residual_mode = Arts.Residual) (legs : leg list) =
  if
    List.exists
      (function Paid _ | Signer_bound _ | Valid_bound _ -> true | _ -> false)
      legs
  then
    Dsl.error_outcome ~code:"CLOG-RESIDUAL-SC" ~language_id:"cardalog"
      "tx_lower_bound(datum_deadline) composes with tx_signed_by only; \
       tx_paid_to is not yet wired to this route"
  else
    let signers =
      List.filter_map (function Signer p -> Some p | _ -> None) legs
    in
    Dsl.compile_datum_deadline_route_with ?requested_optimization cardalog_fe ~filename:None ~residual_mode
      ~signers ()

(** C7: [datum(...)] binding. Every declared field is projected from the
    spending datum and decoded on chain, outermost first, and the legs read
    their operands from the bound variables instead of source literals. One
    compiled artifact therefore serves every agreement: the beneficiary and
    the deadline live in the datum, and changing them changes the decision
    without recompiling. [line] is the declaration's source line; the field
    sites hang off it. *)
let compile_datum_deadline ?residual_mode __p1 =
  compile_datum_deadline_with ?residual_mode __p1

let compile_datum_bound_with ?requested_optimization ?(residual_mode = Arts.Residual)
    ~(fields : datum_field list) ~(line : int) (legs : leg list) =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let fail m = invalid_arg ("cardalog residual SC datum bound: " ^ m) in
  let loc line =
    { Cabol_common.Ast.filename = "cardalog-residual-sc.clog";
      line_start = line; line_end = line; col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function Ok v -> v | Error e -> fail (Fragment.error_message e) in
  List.iter
    (function
      | Signer _ | Signer_bound _ | Valid _ | Valid_bound _ -> ()
      | Paid _ | Redeemer_message _ | Redeemer_sha256 _ | Always_accept
      | Valid_from_datum ->
          fail
            "datum(...) binding composes with tx_signed_by and tx_lower_bound \
             only")
    legs;
  let scope = get (Fragment.scope "cardalog-c7-datum-bound") in
  (* The legs under every binding. [bound] maps each source variable to its
     binder and the field it came from, so reject messages can name the
     field rather than a generated name. *)
  let core (bound : (string * (string * datum_field)) list) =
    let lookup var =
      match List.assoc_opt var bound with
      | Some (binder, field) -> (binder, field)
      | None ->
          fail ("datum variable " ^ var ^ " is not bound by the declaration")
    in
    let done_f =
      get (Fragment.unit_success ~scope ~site:(site "datum-accept" line))
    in
    let validity =
      match List.find_map (function Valid_bound v -> Some v | _ -> None) legs
      with
      | Some var ->
          let binder, field = lookup var in
          get
            (Fragment.validity_starts_at_or_after_bound ~d2_checks:false ~scope
               ~context_var:"ctx" ~deadline_var:binder
               ~site:(site ("datum-validity-" ^ field.field_var) line)
               ~reject:
                 ("cardalog: validity lower bound is before the datum "
                ^ field.field_label)
               ~success:done_f)
      | None -> (
          match List.find_map (function Valid d -> Some d | _ -> None) legs with
          | Some deadline ->
              get
                (Fragment.validity_starts_at_or_after ~d2_checks:false ~scope ~context_var:"ctx"
                   ~deadline ~site:(site "datum-validity" line)
                   ~reject:
                     "cardalog: validity lower bound is before the deadline"
                   ~success:done_f)
          | None -> done_f)
    in
    List.fold_left
      (fun acc leg ->
        match leg with
        | Signer pkh ->
            get
              (Fragment.signer_present ~d2_checks:false ~scope ~context_var:"ctx"
                 ~pkh:(Bytes.of_string pkh)
                 ~site:(site "datum-signer" line)
                 ~reject:"cardalog: required signer is absent" ~success:acc)
        | Signer_bound var ->
            let binder, field = lookup var in
            get
              (Fragment.signer_present_bound ~d2_checks:false ~scope ~context_var:"ctx"
                 ~pkh_var:binder
                 ~site:(site ("datum-signer-" ^ field.field_var) line)
                 ~reject:
                   ("cardalog: datum " ^ field.field_label ^ " did not sign")
                 ~success:acc)
        | _ -> acc)
      validity legs
  in
  let rec bind (bound : (string * (string * datum_field)) list) pending =
    match pending with
    | [] -> Ok (core bound)
    | (index, field) :: rest ->
        Fragment.with_datum_field ~scope ~context_var:"ctx" ~index
          ~element:field.field_kind
          ~site:(site ("datum-bind-" ^ field.field_label) line)
          ~reject:
            ("cardalog: datum field " ^ field.field_label ^ " is unreadable")
          ~body:(fun binder ->
            bind ((field.field_var, (binder, field)) :: bound) rest)
  in
  let fragment =
    get (bind [] (List.mapi (fun index field -> (index, field)) fields))
  in
  let program =
    Cabol_backend.Cps_builder.program ~name:"cardalog-c7-datum-bound"
      ~params:[ "ctx" ] ~body:(Fragment.term fragment) ()
  in
  let config =
    let c = Cabol_backend.Backend_config.default () in
    { c with language_id = "cardalog"; language_version = "0.0.0";
      pretty = true; emit_source_map = false;
      residual_mode = Some residual_mode }
  in
  let input : Cabol_backend.Backend_input.t =
    { program; source_files = []; field_strategy = No_fields;
      language_id = "cardalog"; language_version = "0.0.0";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None }
  in
  Cabol_backend.Compile.compile_from_cps ?requested_optimization config input

let compile_datum_bound ?residual_mode ~fields ~line __p1 =
  compile_datum_bound_with ?residual_mode ~fields ~line __p1

let compile_legs_with ?requested_optimization ?(residual_mode = Arts.Residual) (legs : leg list) =
  if
    List.exists
      (function Signer_bound _ | Valid_bound _ -> true | _ -> false)
      legs
  then
    (* S6: was a raw Invalid_argument escape. *)
    Dsl.error_outcome ~code:"CLOG-RESIDUAL-SC" ~language_id:"cardalog"
      "cardalog residual SC: datum variables require a datum(...) declaration"
  else if List.mem Valid_from_datum legs then
    compile_datum_deadline_with ?requested_optimization ~residual_mode legs
  else if List.mem Always_accept legs then
    if List.exists (function Always_accept -> false | _ -> true) legs then
      (* S6: the old route raised Invalid_argument here and crashed callers
         of try_compile. A located refusal names the leg and its rule. *)
      Dsl.error_outcome ~code:"CLOG-RESIDUAL-SC" ~language_id:"cardalog"
        (Dsl.always_accept_mix_message cardalog_fe)
    else
      Cardalog_public_private.compile_cardano_program_public_with ?requested_optimization
        ~filename:"cardalog-residual-sc.clog" ~source:"always_accept.\n"
        ~output_file:"cardalog-residual-sc.clog.uplc"
        [ Cardalog_public_private.Always_accept, 1 ]
      |> Option.value
           ~default:(R.compile_accept_all_with ?requested_optimization ~residual_mode ())
  else if
    List.exists
      (function Redeemer_message _ | Redeemer_sha256 _ -> true | _ -> false)
      legs
  then compile_redeemer_with ?requested_optimization ~residual_mode legs
  else
  let signers =
    List.filter_map (function Signer p -> Some p | _ -> None) legs
  in
  let paid =
    List.find_map (function Paid (a, n) -> Some (a, n) | _ -> None) legs
  in
  let valid = List.find_map (function Valid n -> Some n | _ -> None) legs in
  R.compile_residual_sc_legs_with ?requested_optimization ~residual_mode ~signers
    ?deadline:valid ?paid ()

let compile_legs ?residual_mode __p1 =
  compile_legs_with ?residual_mode __p1

let compile_signer_count_with ?requested_optimization ?(residual_mode = Arts.Residual)
    ({ threshold; authorized } : signer_count) =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let fail msg =
    Dsl.error_outcome ~code:"CLOG-RESIDUAL-SC" ~language_id:"cardalog" msg
  in
  let loc line : Cabol_common.Ast.loc =
    {
      filename = cardalog_fe.fe_filename;
      line_start = line;
      line_end = line;
      col_start = 0;
      col_end = 0;
    }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let ( let* ) = Result.bind in
  let built =
    let* scope = Fragment.scope "cardalog-fc03-signer-count" in
    let* success =
      Fragment.unit_success ~scope ~site:(site "fc03-accept" 1)
    in
    Fragment.bounded_authorized_signer_count_at_least ~d2_checks:false ~scope
      ~context_var:"ctx"
      ~authorized:(List.map Bytes.of_string authorized)
      ~threshold ?max_signatories:None ~loop_site:(site "fc03-count-loop" 2)
      ~membership_site:(site "fc03-count-membership" 3)
      ~sum_site:(site "fc03-count-sum" 4)
      ~threshold_site:(site "fc03-count-threshold" 5)
      ~overflow_site:(site "fc03-count-overflow" 6)
      ~reject:"cardalog: signer count below threshold"
      ~overflow_reject:"cardalog: too many signatories" ~success
  in
  match built with
  | Error e -> fail (Fragment.error_message e)
  | Ok fragment ->
      let program =
        Cabol_backend.Cps_builder.program
          ~name:"cardalog-fc03-signer-count" ~params:[ "ctx" ]
          ~body:(Fragment.term fragment) ()
      in
      let config =
        let c = Cabol_backend.Backend_config.default () in
        {
          c with
          language_id = "cardalog";
          language_version = cardalog_fe.fe_language_version;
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
          language_id = "cardalog";
          language_version = cardalog_fe.fe_language_version;
          purpose = Some Cabol_kernel.Script_context.Spending;
          source_map_locs = None;
        }
      in
      Cabol_backend.Compile.compile_from_cps ?requested_optimization config input

(** Public entry used by the typed family port and the line-policy route so
    both share one unique-count lowering after keyhash normalization. *)
let compile_signer_count ?residual_mode __p1 =
  compile_signer_count_with ?residual_mode __p1

let compile_signer_count_ge_with ?requested_optimization ?(residual_mode = Arts.Residual) ~authorized
    ~threshold () =
  compile_signer_count_with ?requested_optimization ~residual_mode { threshold; authorized }

(** The record-view compiler: what the source declared, lowered through the
    fragment API.

    One artifact serves every agreement: the datum and redeemer values are
    projected and decoded on chain, and the legs compare against the bound
    variables rather than source literals. The composition order is the
    declaration order — datum fields outermost, then the redeemer, then the
    mint facts, then the legs — so the outermost guard is the one the source
    declared: a datum walk records Spending, and a redeemer binding records
    the declared purpose, whatever the inner legs gate.

    [rp_target] flows into [Backend_config.target] as declared. A V1/V2
    source therefore reaches [compile_from_cps] and is refused there with
    BE-E011 — the honest seam, rather than a frontend refusal or a silent
    V3 rewrite. *)
let compile_signer_count_ge ?residual_mode ~authorized ~threshold __p1 =
  compile_signer_count_ge_with ?residual_mode ~authorized ~threshold __p1

let compile_record_view_with ?requested_optimization ?(residual_mode = Arts.Residual) (rp : record_program) =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let fail m = invalid_arg ("cardalog residual SC record view: " ^ m) in
  let loc line =
    { Cabol_common.Ast.filename = "cardalog-residual-sc.clog";
      line_start = line; line_end = line; col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function
    | Ok value -> value
    | Error error -> fail (Fragment.error_message error)
  in
  let guard =
    match rp.rp_purpose with
    | Record_spending -> Fragment.Guard_spending
    | Record_minting -> Fragment.Guard_minting
  in
  let scope = get (Fragment.scope "cardalog-record-view") in
  (* The innermost demand: the legs, reading bound variables by source name. *)
  let core (bound : (string * string) list) =
    let lookup var =
      match List.assoc_opt var bound with
      | Some binder -> binder
      | None -> fail ("variable " ^ var ^ " is not bound by a declaration")
    in
    let done_f =
      get (Fragment.unit_success ~scope ~site:(site "record-accept" 1))
    in
    let validity =
      match
        List.find_map
          (function Valid_bound v -> Some v | _ -> None)
          rp.rp_legs
      with
      | Some var ->
          get
            (Fragment.validity_starts_at_or_after_bound ~d2_checks:false ~scope
               ~context_var:"ctx" ~deadline_var:(lookup var)
               ~site:(site ("record-validity-" ^ var) 1)
               ~reject:
                 "cardalog: validity lower bound is before the datum deadline"
               ~success:done_f)
      | None -> (
          match
            List.find_map (function Valid d -> Some d | _ -> None) rp.rp_legs
          with
          | Some deadline ->
              get
                (Fragment.validity_starts_at_or_after ~d2_checks:false ~scope ~context_var:"ctx"
                   ~deadline ~site:(site "record-validity" 1)
                   ~reject:
                     "cardalog: validity lower bound is before the deadline"
                   ~success:done_f)
          | None -> done_f)
    in
    let _, folded =
      List.fold_left
        (fun (i, acc) leg ->
          match leg with
          | Signer pkh ->
              ( i + 1,
                get
                  (Fragment.signer_present ~d2_checks:false ~scope ~context_var:"ctx"
                     ~pkh:(Bytes.of_string pkh)
                     ~site:(site ("record-signer-" ^ string_of_int i) 1)
                     ~reject:"cardalog: required signer is absent" ~success:acc)
              )
          | Signer_bound var ->
              ( i + 1,
                get
                  (Fragment.signer_present_bound ~d2_checks:false ~scope ~context_var:"ctx"
                     ~pkh_var:(lookup var)
                     ~site:(site ("record-signer-" ^ string_of_int i) 1)
                     ~reject:"cardalog: the named key did not sign"
                     ~success:acc) )
          | _ -> (i, acc))
        (0, validity) rp.rp_legs
    in
    folded
  in
  (* The mint facts wrap the core; both record the Minting purpose, so a
     signer leg nested under them is a minting policy that requires a
     signature — the outermost declaration wins. *)
  let with_mint inner =
    if not rp.rp_mint_one then inner
    else
      get
        (Fragment.minting_exactly_one_token ~d2_checks:false ~scope ~context_var:"ctx"
           ?max_policies:None ~site:(site "record-mint-one" 1)
           ~reject:"cardalog: policy must mint exactly one token" ~success:inner)
  in
  let with_authority inner =
    match rp.rp_authority with
    | None -> inner
    | Some (tx_id, index) ->
        get
          (Fragment.minting_authority_input_spent ~d2_checks:false ~scope ~context_var:"ctx"
             ~tx_id:(Bytes.of_string tx_id) ~index ?max_inputs:None
             ~site:(site "record-authority" 1)
             ~reject:"cardalog: authority reference must be spent exactly once"
             ~success:inner)
  in
  (* The declared purpose is explicit on the redeemer binders — the redeemer
     exists under every purpose, so nothing here could infer it. *)
  let under_redeemer ~bound body =
    match rp.rp_redeemer with
    | Some (Redeemer_value { var; kind }) ->
        Fragment.with_redeemer_value ~purpose:guard ~scope ~context_var:"ctx"
          ~element:kind
          ~site:(site ("record-redeemer-" ^ var) rp.rp_redeemer_line)
          ~reject:("cardalog: redeemer " ^ var ^ " is unreadable")
          ~body:(fun binder -> body ((var, binder) :: bound))
    | Some (Redeemer_record fields) ->
        let rec bind idx remaining bound =
          match remaining with
          | [] -> body bound
          | Record_skip :: rest -> bind (idx + 1) rest bound
          | Record_binding f :: rest ->
              Fragment.with_redeemer_field ~purpose:guard ~scope
                ~context_var:"ctx" ~index:idx ~element:f.field_kind
                ~site:
                  (site ("record-redeemer-" ^ f.field_label) rp.rp_redeemer_line)
                ~reject:
                  ("cardalog: redeemer field " ^ f.field_label
                 ^ " is unreadable")
                ~body:(fun binder ->
                  bind (idx + 1) rest ((f.field_var, binder) :: bound))
        in
        bind 0 fields bound
    | _ -> body bound
  in
  (* The datum walk records the Spending gate itself. *)
  let under_datum body =
    match rp.rp_datum with
    | Some (Datum_type { name; fields }) ->
        let rec bind idx remaining bound =
          match remaining with
          | [] -> body bound
          | Record_skip :: rest -> bind (idx + 1) rest bound
          | Record_binding f :: rest ->
              Fragment.with_datum_field ~scope ~context_var:"ctx" ~index:idx
                ~element:f.field_kind
                ~site:(site ("record-datum-" ^ f.field_label) rp.rp_datum_line)
                ~reject:
                  ("cardalog: " ^ name ^ " field " ^ f.field_label
                 ^ " is unreadable")
                ~body:(fun binder ->
                  bind (idx + 1) rest ((f.field_var, binder) :: bound))
        in
        bind 0 fields []
    | _ -> body []
  in
  let inner =
    get
      (under_datum (fun bound ->
           under_redeemer ~bound (fun bound ->
               Ok (with_authority (with_mint (core bound))))))
  in
  (* FC00: always_accept is a real always-true demand. The declared purpose
     is the S-02 gate; the body imposes no further condition. *)
  let fragment =
    if List.mem Always_accept rp.rp_legs then
      if List.exists (function Always_accept -> false | _ -> true) rp.rp_legs
         || rp.rp_mint_one || rp.rp_authority <> None
      then
        fail
          "always_accept states no condition and cannot be combined with other \
           facts"
      else
        get
          (Fragment.with_decoded_context ~d2_checks:false ~purpose:guard ~scope
             ~context_var:"ctx"
             ~decoder_use_site:(site "record-always-accept" 1)
             ~stable_projection_site:None
             ~reject:"malformed ScriptContext"
             ~body:(fun _context -> Ok inner))
    else inner
  in
  let program =
    Cabol_backend.Cps_builder.program ~name:"cardalog-record-view"
      ~params:[ "ctx" ] ~body:(Fragment.term fragment) ()
  in
  let config =
    let c = Cabol_backend.Backend_config.default () in
    {
      c with
      target = rp.rp_target;
      language_id = "cardalog";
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
      language_id = "cardalog";
      language_version = "0.0.0";
      purpose =
        (match rp.rp_purpose with
         | Record_spending -> Some Cabol_kernel.Script_context.Spending
         | Record_minting -> Some Cabol_kernel.Script_context.Minting);
      source_map_locs = None;
    }
  in
  Cabol_backend.Compile.compile_from_cps ?requested_optimization config input

(** FC04 minting facts: walk bounds omitted — the source does not declare
    them. The fragment plumbing lives in the shared line-DSL core; the
    facts compose through the fragment success continuation and the purpose
    gate excludes Spending. The scanner refuses every minting mix at parse
    time (the fresh mint_seen guards), so nothing can be dropped on the way
    here. *)
let compile_record_view ?residual_mode __p1 =
  compile_record_view_with ?residual_mode __p1

let compile_mint_with ?requested_optimization ?(residual_mode = Arts.Residual)
    ({ mint_one; authority } : mint_facts) =
  Dsl.compile_mint_route_with ?requested_optimization cardalog_fe ~residual_mode ~mint_one ~authority ()

(** [line] becomes the primary span when the failure is about one line; see
    the PasCard surface for why the ladder needs it. *)
let compile_mint ?residual_mode __p1 =
  compile_mint_with ?residual_mode __p1

let error_outcome ?line ?(filename = "") msg =
  Dsl.error_outcome ~code:"CLOG-RESIDUAL-SC" ~language_id:"cardalog" ?line
    ~filename msg

let try_compile_with ?requested_optimization ?residual_mode (src : string) =
  (* S4: the honesty stamp is selected by an explicit caller flag and/or the
     source's parsed MODE directive — never by comment text. The directive is
     pulled out of the numbered lines once, here, so every route below sees a
     line list with the MODE line removed (numbering preserved) and the same
     resolved mode. The FE-specific routes still run under the shared guard:
     an internal Invalid_argument becomes a located refusal instead of a CLI
     crash (S6). *)
  match Dsl.scan_mode_lines ~mode_argument (numbered_lines src) with
  | Dsl.Mode_scan_error (msg, line) -> Some (error_outcome ~line msg)
  | Dsl.Mode_scan_ok (lines, directive) -> (
      match Dsl.resolve_mode ~caller:residual_mode ~directive with
      | Error (msg, line) -> Some (error_outcome ?line msg)
      | Ok residual_mode ->
          let guarded ~code compile =
            Some (Dsl.guarding_route ~code ~language_id:"cardalog" compile)
          in
          (match parse_legs_lines lines with
           | Not_residual -> None
           | Residual_error (msg, line) -> Some (error_outcome ?line msg)
           | Residual legs -> Some (compile_legs_with ?requested_optimization ~residual_mode legs)
           | Residual_count fact ->
               Some (compile_signer_count_with ?requested_optimization ~residual_mode fact)
           | Residual_mint mint -> Some (compile_mint_with ?requested_optimization ~residual_mode mint)
           | Residual_datum (fields, legs, line) ->
               guarded ~code:"CLOG-RESIDUAL-SC" (fun () ->
                   compile_datum_bound_with ?requested_optimization ~residual_mode ~fields ~line legs)
           | Residual_record rp ->
               guarded ~code:"CLOG-SC-RECORD" (fun () ->
                   compile_record_view_with ?requested_optimization ~residual_mode rp)
           | Residual_narrowing program ->
               guarded ~code:"CLOG-SC-NARROW" (fun () ->
                   Residual_sc_narrowing.compile_with ?requested_optimization ~residual_mode program)))
let try_compile ?residual_mode __p1 =
  try_compile_with ?residual_mode __p1

