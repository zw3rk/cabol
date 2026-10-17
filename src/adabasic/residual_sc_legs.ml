(** W8/W11: AdaBasic residual SC surface → Residual_sc_pred.

      PROGRAM Name
      DATUM <field> AS KEYHASH|TIME, <field> AS KEYHASH|TIME
      REQUIRE HAS_SIGNER <pkh>   (* may repeat — And *)
      REQUIRE HAS_SIGNER DATUM.<field>
      REQUIRE TX_LOWER_BOUND >= <deadline>
      REQUIRE TX_LOWER_BOUND >= DATUM.<field>
      REQUIRE VALUE_PAID_TO <addr> >= <need>
      REQUIRE SIGNER_COUNT N OF <pkh> ... <pkh>  (* N-of-M *)
      ACCEPT

    Wave 11: REJECT is a hard error on residual SC route (D010);
    once any residual candidate appears, unknown/ordinary lines and malformed
    ints are hard errors (D009); duplicate validity/payment legs are rejected;
    multi HAS_SIGNER is residual And (D011). SIGNER_COUNT is a distinct,
    strict route and cannot combine with legacy residual clauses. No LINQ.

    WO 2026-08-19: a DATUM line declares the spending-datum shape so
    HAS_SIGNER and TX_LOWER_BOUND can read their operand from it instead of a
    source literal. KEYHASH binds datum field 0 (bytes) and TIME binds field 1
    (integer) — the frozen V3 vesting shape Constr 0 [B beneficiary; I
    deadline] — so one compiled artifact serves every agreement: the agreement
    lives in the datum, not in the script. The declaration must precede the
    requirements, and a datum reference that names an undeclared field, or a
    field at the wrong element kind, is a located error.

    WO 2026-08-20: the script argument as a record. A source that names its
    context record — CONTEXT AS SCRIPTCONTEXT — states the whole ledger view:

      PLUTUS V3
      PURPOSE SPENDING
      DATUM TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME
      CONTEXT AS SCRIPTCONTEXT OF VestingDatum
      REDEEMER IGNORED
      REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary
      REQUIRE TX_LOWER_BOUND >= CONTEXT.DATUM.deadline
      ACCEPT

    Plutus V3 passes the script one argument and ScriptContext is a record, so
    binding script arguments is ordinary record-field projection
    (CONTEXT.DATUM.<field>, CONTEXT.REDEEMER), not a bespoke syntax. The datum
    is not an argument: it lives inside the Spending variant of ScriptInfo,
    which is why reaching it implies the Spending purpose — PURPOSE narrows
    the six-way ScriptInfo sum, and a non-spending source that touches the
    datum is a located error. Datum fields are positional by declaration
    order, so the record view is not frozen to the vesting shape the way the
    DATUM line above is. Every argument of the record is either bound or
    explicitly marked IGNORED; a declared-but-never-used binding is reported.
    The declared version is carried into Backend_config.target, so a V1/V2
    source surfaces the backend's BE-E011 refusal rather than silently
    compiling against V3 walks. *)

module R = Cabol_backend.Residual_sc_pred
module Arts = Cabol_backend.Backend_artifacts
module Dsl = Cabol_backend.Residual_line_dsl

(** Case-insensitive name equality, COBOL-style — shared by every sub-surface.
    M31 dedup: this body used to be defined four times across the monolith. *)
let ci_equal a b = String.equal (String.uppercase_ascii a) (String.uppercase_ascii b)

(* The AdaBasic dialect's spelling of each leg class, for the shared purity
   messages, and the identity the shared compile routes stamp. 2026-08-21
   (adversarial review S4/S5/S6): the line-DSL core — hex decoding, the
   [MODE] directive, the route-purity refusals, and the fragment plumbing
   of the redeemer / datum-deadline / mint routes — lives in
   [Cabol_backend.Residual_line_dsl], shared with the PasCard and CardaLog
   forks; this file keeps the AdaBasic dialect only. *)
let adabasic_fe : Dsl.fe =
  {
    Dsl.fe_id = "adabasic";
    fe_language_version = "0.0.0";
    fe_diag_code = "ABAS-RESIDUAL-SC";
    fe_filename = "adabasic-residual-sc.abas";
    fe_leg_name =
      (function
        | Dsl.Leg_signer -> "HAS_SIGNER"
        | Dsl.Leg_valid -> "TX_LOWER_BOUND"
        | Dsl.Leg_paid -> "VALUE_PAID_TO"
        | Dsl.Leg_count -> "SIGNER_COUNT"
        | Dsl.Leg_mint -> "MINTS_ONE/AUTHORITY"
        | Dsl.Leg_redeemer -> "REDEEMER_MESSAGE/REDEEMER_SHA256"
        | Dsl.Leg_always_accept -> "ALWAYS_ACCEPT"
        | Dsl.Leg_datum_deadline -> "TX_LOWER_BOUND >= DATUM_DEADLINE"
        | Dsl.Leg_datum_bound -> "DATUM-bound requirements");
  }

type leg =
  | Signer of string
  | Valid of int
  | Paid of string * int
  (* FC02: exact redeemer message bytes. *)
  | Redeemer_message of string
  (* FC06: frozen sha256 hashlock, hex-encoded in source. *)
  | Redeemer_sha256 of string
  (* W10-D008: deadline projected from the Spending datum. *)
  | Valid_from_datum
  (* WO 2026-08-19: signer key read from the declared datum's KEYHASH field
     (field 0). Carries the source field name and the REQUIRE line that uses
     it, so compile sites point at real source lines. *)
  | Signer_from_datum of string * int
  (* WO 2026-08-19: deadline read from the declared datum's TIME field
     (field 1). *)
  | Deadline_from_datum of string * int
  (* W10-D007 (AdaBasic): FC00 as a genuine unit residual, not the host path. *)
  | Always_accept

type count_clause = {
  threshold : int;
  authorized : string list;
}

(** FC04 one-shot minting clauses. These claim the Minting purpose, so they
    cannot share a program with the Spending residual clauses. *)
type mint_clause = {
  mint_one : bool;
  authority : (string * int) option;
}

type parse_result =
  | Not_residual
  | Residual of leg list
  | Residual_count of count_clause
  | Residual_mint of mint_clause
  | Residual_error of string * int option
      (** Message plus the 1-based source line it is about, when the failure
          is about a particular line. *)

let strip_q = Dsl.strip_q_double

let decode_hex = Dsl.decode_hex

let is_reserved_authorized_token token =
  match String.uppercase_ascii token with
  | "OF" | "ACCEPT" | "REQUIRE" | "PROGRAM" | "REJECT"
  | "SIGNER_COUNT" | "HAS_SIGNER" | "TX_LOWER_BOUND" | "VALUE_PAID_TO"
  | "MINTS_ONE" | "AUTHORITY" | "REDEEMER_MESSAGE" | "REDEEMER_SHA256"
  | "ALWAYS_ACCEPT" | "DATUM" | "KEYHASH" | "TIME" ->
      true
  | _ -> false

let is_operator_token token =
  List.mem token [ "="; "<>"; "<"; ">"; "<="; ">=" ]

let has_balanced_quotes token =
  let quote_count =
    String.fold_left (fun count c -> if c = '"' then count + 1 else count) 0
      token
  in
  quote_count = 0
  ||
  (quote_count = 2 && token.[0] = '"' && token.[String.length token - 1] = '"')

let is_valid_authorized_token raw normalized =
  has_balanced_quotes raw
  && normalized <> ""
  && (raw <> normalized || not (is_operator_token normalized))

(* DEF-I-01: [REM] comments out a line only as its first WORD — REM followed
   by a space or end-of-line — matching the lexer's [rem_comment_start]
   (syntax.ml) and the sibling noise predicates (surface.ml legacy scanner,
   adabasic_canonical_cli.ml). The previous bare "REM" prefix also swallowed
   typo'd keywords (REMQIRE …), silently deleting requirement lines and so
   compiling a weaker validator than the source states. *)
let is_noise s =
  let t = String.trim s in
  t = ""
  || (String.length t > 0 && t.[0] = '\'')
  ||
  let upper = String.uppercase_ascii t in
  String.starts_with ~prefix:"REM " upper || upper = "REM"

let line_tokens line =
  line |> String.split_on_char ' ' |> List.map String.trim
  |> List.filter (( <> ) "")

(* Numbered, noise-filtered lines — the shared pre-pass every route below
   starts from. Keeping the 1-based number beside each line is what lets a
   rejection point at one: comment filtering makes list position useless as
   a location. *)
let numbered_lines (src : string) : (int * string) list =
  src |> String.split_on_char '\n'
  |> List.mapi (fun index text -> (index + 1, String.trim text))
  |> List.filter (fun (_, s) ->
         not (is_noise s) && String.length s > 0 && s.[0] <> '\'')

(** The AdaBasic spelling of a MODE directive: [MODE RESIDUAL] /
    [MODE FIXTURE-RESIDUAL], case-insensitive, whitespace-separated. The
    argument is validated by the shared core; [MODE] alone and [MODE
    nonsense] are located errors, not silently ignored lines. A directive
    line is not a requirement — it never keys route candidacy. *)
let mode_argument (text : string) : string option =
  match line_tokens text with
  | [] -> None
  | keyword :: rest ->
      if String.equal (String.uppercase_ascii keyword) "MODE" then
        Some (String.concat " " rest)
      else None

(* Split attached parentheses so HAS_SIGNER(alice) and (x IN ys) are
   ordinary token sequences. The scanner stays sugar: REQUIRE HAS_SIGNER
   name is the same membership expression as HAS_SIGNER(name). *)
let explode_token token =
  if String.length token >= 2 && token.[0] = '"' then [ token ]
  else
    let buffer = Buffer.create (String.length token) in
    let acc = ref [] in
    let flush () =
      let piece = Buffer.contents buffer in
      Buffer.clear buffer;
      if piece <> "" then acc := piece :: !acc
    in
    String.iter
      (function
        | '(' ->
            flush ();
            acc := "(" :: !acc
        | ')' ->
            flush ();
            acc := ")" :: !acc
        | c -> Buffer.add_char buffer c)
      token;
    flush ();
    List.rev !acc

let explode_tokens tokens = List.concat_map explode_token tokens

let token_is_has_signer token =
  let u = String.uppercase_ascii token in
  String.equal u "HAS_SIGNER"
  || String.starts_with ~prefix:"HAS_SIGNER(" u

let tokens_have_has_signer tokens =
  List.exists token_is_has_signer tokens

let tokens_have_in tokens =
  List.exists (fun token -> String.uppercase_ascii token = "IN") tokens

let is_residual_candidate line =
  let toks = explode_tokens (line_tokens line) in
  let ut = List.map String.uppercase_ascii toks in
  match ut with
  | "REQUIRE" :: keyword :: _ ->
      List.mem keyword
        [ "HAS_SIGNER"; "TX_LOWER_BOUND"; "VALUE_PAID_TO"; "SIGNER_COUNT" ]
      || tokens_have_in ut
  | "LET" :: _ -> tokens_have_has_signer toks || tokens_have_in ut
  | "IF" :: "NOT" :: _ -> tokens_have_has_signer toks || tokens_have_in ut
  | _ -> false

let parse_has_signer_call (tokens : string list) :
    (string * string list) option =
  match List.map String.uppercase_ascii tokens, tokens with
  | "HAS_SIGNER" :: "(" :: _ :: ")" :: _,
    _ :: _ :: name :: _ :: rest ->
      Some (strip_q name, rest)
  | "HAS_SIGNER" :: _ :: _, _ :: name :: rest
    when name <> "(" && name <> ")" ->
      Some (strip_q name, rest)
  | _ -> None

let signer_collection_name name =
  let u = String.uppercase_ascii name in
  u = "SIGNERS" || u = "TXSIGNERS" || u = "TX.SIGNATORIES"
  || u = "SIGNATORIES" || String.ends_with ~suffix:"SIGNERS" u
  || String.ends_with ~suffix:"SIGNATORIES" u

let parse_in_membership (tokens : string list) :
    (string * string list) option =
  match List.map String.uppercase_ascii tokens, tokens with
  | "(" :: _ :: "IN" :: coll :: ")" :: _,
    _ :: name :: _ :: _list :: _ :: rest
    when signer_collection_name coll ->
      Some (strip_q name, rest)
  | _ :: "IN" :: coll :: _, name :: _ :: _list :: rest
    when signer_collection_name coll ->
      Some (strip_q name, rest)
  | _ -> None

let parse_membership_expr tokens =
  match parse_has_signer_call tokens with
  | Some _ as result -> result
  | None -> parse_in_membership tokens

let then_reject_rest rest =
  match List.map String.uppercase_ascii rest with
  | "THEN" :: "REJECT" :: _ -> true
  | _ -> false

let parse_legs_lines (lines : (int * string) list) : parse_result =
  let residual_candidate =
    List.exists (fun (_, s) -> is_residual_candidate s) lines
  in
  let legs = ref [] in
  let hit = ref false in
  let residual_seen = ref false in
  let saw_accept = ref false in
  let legacy_seen = ref false in
  let count_seen : count_clause option ref = ref None in
  let mint_one = ref false in
  let authority = ref None in
  let mint_seen = ref false in
  let mint_mix () =
    "residual SC surface: MINTS_ONE/AUTHORITY claim the Minting purpose and \
     cannot be mixed with HAS_SIGNER, TX_LOWER_BOUND, VALUE_PAID_TO, or \
     SIGNER_COUNT"
  in
  let valid_seen = ref false in
  let paid_seen = ref false in
  (* Declared datum shape: KEYHASH names field 0 (bytes), TIME names field 1
     (integer) — the V3 vesting datum the backend walk projects. At most one
     of each, so together the two names cover the whole datum. *)
  let datum_keyhash : (string * int) option ref = ref None in
  let datum_time : (string * int) option ref = ref None in
  let datum_declared () = !datum_keyhash <> None || !datum_time <> None in
  let datum_mix keyword =
    Printf.sprintf
      "residual SC surface: %s cannot be combined with a DATUM declaration"
      keyword
  in
  (* Field names match case-insensitively, COBOL-style; diagnostics quote the
     declared spelling. *)
  let find_datum_field field =
    match (!datum_keyhash, !datum_time) with
    | Some (name, _), _ when ci_equal name field -> Some `Keyhash
    | _, Some (name, _) when ci_equal name field -> Some `Time
    | _ -> None
  in
  let err = ref None in
  (* Every branch below is guarded by [!err = None], so once a line fails the
     loop stops doing work. That makes the last line it looked at the line
     that failed, which is exactly the one to blame. *)
  let err_line = ref None in
  (* LET name = HAS_SIGNER(pkh) binds a Boolean that REQUIRE name / IF NOT
     name THEN REJECT later consume. REQUIRE itself is IF NOT x THEN REJECT. *)
  let membership_lets : (string * string) list ref = ref [] in
  let lookup_membership name =
    let key = String.uppercase_ascii name in
    List.find_opt
      (fun (bound, _) -> String.uppercase_ascii bound = key)
      !membership_lets
  in
  let add_literal_signer ~(lineno : int) pkh =
    hit := true;
    residual_seen := true;
    if !count_seen <> None then
      err :=
        Some
          "residual SC surface: SIGNER_COUNT cannot be mixed with \
           legacy residual clauses"
    else if !mint_seen then err := Some (mint_mix ())
    else if String.uppercase_ascii pkh = "DATUM" then
      err :=
        Some
          "residual SC surface: HAS_SIGNER DATUM needs a field name \
           (write HAS_SIGNER DATUM.<field>)"
    else if
      String.starts_with ~prefix:"DATUM." (String.uppercase_ascii pkh)
    then (
      legacy_seen := true;
      let field = String.sub pkh 6 (String.length pkh - 6) in
      if field = "" then
        err :=
          Some "residual SC surface: HAS_SIGNER DATUM. needs a field name"
      else
        match find_datum_field field with
        | None ->
            err :=
              Some
                (Printf.sprintf
                   "residual SC surface: unknown datum field %S; \
                    declare it with DATUM %s AS KEYHASH"
                   field field)
        | Some `Time ->
            err :=
              Some
                (Printf.sprintf
                   "residual SC surface: datum field %S is TIME; \
                    HAS_SIGNER needs a KEYHASH field"
                   field)
        | Some `Keyhash ->
            legs := Signer_from_datum (field, Option.value !err_line ~default:1)
                    :: !legs)
    else (
      legacy_seen := true;
      (* Keyhash parity (review, AdaBasic highlights): a 56-hex-character
         literal is a real keyhash — decode it so the on-chain comparison
         sees the 28 bytes, exactly like the CLI route; a 56-character
         literal that is not hex is a located refusal. Short teaching names
         keep their raw bytes. *)
      match Dsl.normalize_source_keyhash ~line:lineno (strip_q pkh) with
      | Ok key ->
          legs := Signer key :: !legs
      | Error (msg, line) ->
          err := Some msg;
          err_line := Some line)
  in
  List.iter
    (fun (lineno, line) ->
      if !err = None then err_line := Some lineno;
      if !err = None then
        let u = String.uppercase_ascii line in
        let toks = explode_tokens (line_tokens line) in
        let ut = List.map String.uppercase_ascii toks in
        if !saw_accept then (
          hit := true;
          err :=
            Some
              (if ut = [ "ACCEPT" ] then
                 "residual SC surface: duplicate ACCEPT after final ACCEPT"
               else
                 Printf.sprintf
                   "residual SC surface: source after final ACCEPT %S" line))
        else match (ut, toks) with
        | "PROGRAM" :: _, _ when not residual_candidate -> ()
        | [ "PROGRAM"; _ ], _ -> ()
        | "PROGRAM" :: _, _ ->
            err :=
              Some
                (Printf.sprintf
                   "residual SC surface: malformed PROGRAM line %S" line)
        | "ACCEPT" :: _ :: _, _ when residual_candidate ->
            hit := true;
            err :=
              Some
                (Printf.sprintf
                   "residual SC surface: trailing tokens after ACCEPT %S" line)
        | [ "ACCEPT" ], _ when residual_candidate ->
            hit := true;
            if not !residual_seen then
              err :=
                Some
                  "residual SC surface: ACCEPT must appear once after all \
                   residual clauses"
            else saw_accept := true
        | "ACCEPT" :: _, _ -> ()
        | "DATUM" :: _, _ -> (
            (* The canonical grammar has no DATUM line (it rejects one as an
               unknown statement), so any source carrying a declaration ends
               up on this route — including redeemer-shaped sources, whose
               REQUIRE keyword is not one of the four the candidate flag
               watches. That is why this case is not gated on
               [residual_candidate]: the declaration must register for the
               requirements that follow, whatever kind they are. *)
            hit := true;
            if !residual_seen then
              err :=
                Some
                  "residual SC surface: DATUM must be declared before the \
                   requirements"
            else if datum_declared () then
              err :=
                Some
                  "residual SC surface: multiple DATUM declarations are not \
                   allowed"
            else
              let declare name ty =
                if
                  name = ""
                  || String.contains name '.'
                  || String.contains name '"'
                then
                  err :=
                    Some
                      (Printf.sprintf
                         "residual SC surface: invalid DATUM field name %S"
                         name)
                else
                  let clashes = function
                    | Some (other, _) -> ci_equal other name
                    | None -> false
                  in
                  match String.uppercase_ascii ty with
                  | "KEYHASH" ->
                      if !datum_keyhash <> None then
                        err :=
                          Some
                            "residual SC surface: only one KEYHASH datum field \
                             (field 0) is supported"
                      else if clashes !datum_time then
                        err :=
                          Some
                            (Printf.sprintf
                               "residual SC surface: duplicate DATUM field \
                                name %S"
                               name)
                      else datum_keyhash := Some (name, lineno)
                  | "TIME" ->
                      if !datum_time <> None then
                        err :=
                          Some
                            "residual SC surface: only one TIME datum field \
                             (field 1) is supported"
                      else if clashes !datum_keyhash then
                        err :=
                          Some
                            (Printf.sprintf
                               "residual SC surface: duplicate DATUM field \
                                name %S"
                               name)
                      else datum_time := Some (name, lineno)
                  | bad ->
                      err :=
                        Some
                          (Printf.sprintf
                             "residual SC surface: DATUM field %S has type %S; \
                              expected KEYHASH or TIME"
                             name bad)
              in
              (* One declaration line, comma-separated fields. Splitting on
                 the comma first keeps "KEYHASH," a single type token. *)
              String.split_on_char ',' line
              |> List.iteri (fun index segment ->
                     if !err = None then
                       match
                         line_tokens segment
                         |> List.map (fun token -> (token, String.uppercase_ascii token))
                       with
                       | (_, "DATUM") :: (name, _) :: (_, "AS") :: [ (ty, _) ]
                         when index = 0 ->
                           declare name ty
                       | (name, _) :: (_, "AS") :: [ (ty, _) ] when index > 0 ->
                           declare name ty
                       | _ ->
                           err :=
                             Some
                               (Printf.sprintf
                                  "residual SC surface: malformed DATUM \
                                   declaration %S"
                                  (String.trim segment))))
        | "REQUIRE" :: "SIGNER_COUNT" :: _, _ :: _ :: _ :: _ :: _ when
            !legacy_seen ->
            hit := true;
            err :=
              Some
                "residual SC surface: SIGNER_COUNT cannot be mixed with \
                 legacy residual clauses"
        | ( "REQUIRE" :: "SIGNER_COUNT" :: _ :: "OF" :: _,
            _ :: _ :: n :: _ :: authorized ) ->
            hit := true;
            residual_seen := true;
            if datum_declared () then
              err := Some (datum_mix "SIGNER_COUNT")
            else if !count_seen <> None then
              err :=
                Some
                  "residual SC surface: multiple SIGNER_COUNT clauses are \
                   not allowed"
            else (
              match int_of_string_opt n with
              | None ->
                  err :=
                    Some
                      (Printf.sprintf
                         "residual SC surface: invalid SIGNER_COUNT threshold \
                          %S" n)
              | Some threshold when threshold <= 0 ->
                  err :=
                    Some
                      "residual SC surface: SIGNER_COUNT threshold must be \
                       positive"
              | Some threshold ->
                  let authorized_raw = authorized in
                  let authorized_stripped = List.map strip_q authorized_raw in
                  if authorized_stripped = [] then
                    err :=
                      Some
                        "residual SC surface: SIGNER_COUNT requires \
                         authorized pkhs"
                  else if List.exists (fun pkh -> pkh = "") authorized_stripped
                  then
                    err :=
                      Some
                        "residual SC surface: SIGNER_COUNT authorized pkh \
                         cannot be empty"
                  else if
                    List.exists2
                      (fun raw normalized ->
                        not (is_valid_authorized_token raw normalized))
                      authorized_raw authorized_stripped
                  then
                    err :=
                      Some
                        "residual SC surface: SIGNER_COUNT authorized pkhs \
                         contain an invalid token"
                  else if
                    List.exists is_reserved_authorized_token authorized_stripped
                  then
                    err :=
                      Some
                        "residual SC surface: SIGNER_COUNT authorized pkhs \
                         cannot contain reserved tokens"
                  else
                    (* Exact 56-hex → 28 bytes; teaching names stay raw.
                       Duplicate checks run on the normalized axis. *)
                    let rec normalize_all acc = function
                      | [] -> Ok (List.rev acc)
                      | pkh :: rest -> (
                          match
                            Dsl.normalize_source_keyhash ~line:lineno pkh
                          with
                          | Ok key -> normalize_all (key :: acc) rest
                          | Error (msg, line) -> Error (msg, line))
                    in
                    match normalize_all [] authorized_stripped with
                    | Error (msg, line) ->
                        err := Some msg;
                        err_line := Some line
                    | Ok authorized ->
                        if
                          List.length
                            (List.sort_uniq String.compare authorized)
                          <> List.length authorized
                        then
                          err :=
                            Some
                              "residual SC surface: SIGNER_COUNT authorized \
                               pkhs must be unique"
                        else if threshold > List.length authorized then
                          err :=
                            Some
                              "residual SC surface: SIGNER_COUNT threshold \
                               exceeds authorized pkh count"
                        else count_seen := Some { threshold; authorized })
        | "REQUIRE" :: "SIGNER_COUNT" :: _, _ ->
            hit := true;
            residual_seen := true;
            err :=
              Some
                (Printf.sprintf
                   "residual SC surface: malformed SIGNER_COUNT REQUIRE %S"
                   line)
        | "REJECT" :: _, _ when residual_candidate ->
            hit := true;
            residual_seen := true;
            err :=
              Some
                "residual SC surface: REJECT is not allowed (use ACCEPT; \
                 missing requirements reject on-chain)"
        | "REJECT" :: _, _ ->
            (* Host-fold IF/ELSE REJECT → normal AdaBasic path. *)
            ()
        | [ "REQUIRE"; "REDEEMER_SHA256"; _ ], [ _; _; hex ] -> (
            hit := true;
            residual_seen := true;
            if !mint_seen then err := Some (mint_mix ())
            else if datum_declared () then err := Some (datum_mix "REDEEMER_SHA256")
            else
              let hex = strip_q hex in
              match decode_hex hex with
              | Some _ ->
                  legacy_seen := true;
                  legs := Redeemer_sha256 hex :: !legs
              | None ->
                  err :=
                    Some
                      "residual SC surface: REDEEMER_SHA256 expects an \
                       even-length hex digest")
        | "REQUIRE" :: "REDEEMER_MESSAGE" :: _, _ :: _ :: rest ->
            hit := true;
            residual_seen := true;
            if !mint_seen then err := Some (mint_mix ())
            else if datum_declared () then err := Some (datum_mix "REDEEMER_MESSAGE")
            else
              (* The message is quoted and may contain spaces, so it is taken
                 from the remaining raw tokens rather than a single one. *)
              let joined = String.trim (String.concat " " rest) in
              let n = String.length joined in
              if n >= 2 && joined.[0] = '"' && joined.[n - 1] = '"' then (
                legacy_seen := true;
                legs := Redeemer_message (String.sub joined 1 (n - 2)) :: !legs)
              else
                err :=
                  Some
                    "residual SC surface: REDEEMER_MESSAGE expects a quoted \
                     message"
        | [ "REQUIRE"; "ALWAYS_ACCEPT" ], _ ->
            hit := true;
            residual_seen := true;
            if !mint_seen then err := Some (mint_mix ())
            else if datum_declared () then err := Some (datum_mix "ALWAYS_ACCEPT")
            else legs := Always_accept :: !legs
        | [ "REQUIRE"; "MINTS_ONE" ], _ ->
            hit := true;
            residual_seen := true;
            if datum_declared () then err := Some (datum_mix "MINTS_ONE")
            else if !legacy_seen || !count_seen <> None then err := Some (mint_mix ())
            else if !mint_one then
              err :=
                Some "residual SC surface: multiple MINTS_ONE clauses are not allowed"
            else (
              mint_seen := true;
              mint_one := true)
        | [ "REQUIRE"; "AUTHORITY"; _; _ ], [ _; _; tx_id; index ] -> (
            hit := true;
            residual_seen := true;
            if datum_declared () then err := Some (datum_mix "AUTHORITY")
            else if !legacy_seen || !count_seen <> None then err := Some (mint_mix ())
            else if !authority <> None then
              err :=
                Some "residual SC surface: multiple AUTHORITY clauses are not allowed"
            else
              let tx = strip_q tx_id in
              match int_of_string_opt index with
              | Some value when value >= 0 && tx <> "" -> (
                  match Dsl.normalize_source_txid ~line:lineno tx with
                  | Ok tx_norm ->
                      mint_seen := true;
                      authority := Some (tx_norm, value)
                  | Error (msg, line) ->
                      err := Some msg;
                      err_line := Some line)
              | _ ->
                  err :=
                    Some
                      (Printf.sprintf
                         "residual SC surface: invalid AUTHORITY %S %S" tx_id
                         index))
        | [ "REQUIRE"; "HAS_SIGNER"; _ ], [ _; _; pkh ] ->
            add_literal_signer ~lineno pkh
        | "REQUIRE" :: "HAS_SIGNER" :: "(" :: _ :: ")" :: [],
          _ :: _ :: _ :: pkh :: _ :: [] ->
            add_literal_signer ~lineno pkh
        | "LET" :: _ :: "=" :: _, _ :: name :: _ :: rhs -> (
            match parse_membership_expr rhs with
            | Some (pkh, []) ->
                hit := true;
                if List.exists
                     (fun (bound, _) -> ci_equal bound name)
                     !membership_lets then
                  err :=
                    Some
                      (Printf.sprintf
                         "residual SC surface: duplicate LET membership \
                          binding %S"
                         name)
                else membership_lets := (name, pkh) :: !membership_lets
            | Some (_, leftover) ->
                hit := true;
                err :=
                  Some
                    (Printf.sprintf
                       "residual SC surface: trailing tokens after LET \
                        membership %S"
                       (String.concat " " leftover))
            | None ->
                if tokens_have_in (List.map String.uppercase_ascii rhs) then
                  err :=
                    Some
                      "residual SC surface: IN membership requires a \
                       signatories collection (SIGNERS / TX.SIGNATORIES)"
                else if residual_candidate then
                  err :=
                    Some
                      (Printf.sprintf
                         "residual SC surface: LET membership expected \
                          HAS_SIGNER(...) or x IN ys, got %S"
                         line)
                else ())
        | "IF" :: "NOT" :: _, _ :: _ :: rest -> (
            let consume pkh leftover =
              if not (then_reject_rest leftover) then
                err :=
                  Some
                    (Printf.sprintf
                       "residual SC surface: IF NOT membership must be \
                        IF NOT ... THEN REJECT, got %S"
                       line)
              else add_literal_signer ~lineno pkh
            in
            match parse_membership_expr rest with
            | Some (pkh, leftover) ->
                hit := true;
                consume pkh leftover
            | None ->
                (match rest with
                 | name :: leftover when then_reject_rest leftover ->
                     (match lookup_membership name with
                      | Some (_, pkh) ->
                          hit := true;
                          consume pkh leftover
                      | None ->
                          if residual_candidate then
                            err :=
                              Some
                                (Printf.sprintf
                                   "residual SC surface: IF NOT %S is not a \
                                    HAS_SIGNER / IN binding"
                                   name)
                          else ())
                 | _ ->
                     if tokens_have_in (List.map String.uppercase_ascii rest)
                     then
                       err :=
                         Some
                           "residual SC surface: IN membership requires a \
                            signatories collection (SIGNERS / TX.SIGNATORIES)"
                     else if residual_candidate then
                       err :=
                         Some
                           (Printf.sprintf
                              "residual SC surface: unknown line (not \
                               allowed) %S"
                              line)
                     else ()))
        | "REQUIRE" :: _, _ :: rest
          when
            (match parse_membership_expr rest with
             | Some (_, []) -> true
             | _ -> false) -> (
            match parse_membership_expr rest with
            | Some (pkh, []) -> add_literal_signer ~lineno pkh
            | _ -> ())
        | [ "REQUIRE"; name ], [ _; bound_name ]
          when lookup_membership bound_name <> None -> (
            match lookup_membership bound_name with
            | Some (_, pkh) -> add_literal_signer ~lineno pkh
            | None ->
                ignore name;
                ())
        | [ "REQUIRE"; "TX_LOWER_BOUND"; ">="; "DATUM_DEADLINE" ], _ ->
            hit := true;
            residual_seen := true;
            if !mint_seen then err := Some (mint_mix ())
            else if !valid_seen then
              err :=
                Some
                  "residual SC surface: multiple TX_LOWER_BOUND clauses are \
                   not allowed"
            else if datum_declared () then
              err :=
                Some
                  "residual SC surface: DATUM_DEADLINE is the undeclared \
                   spelling; write TX_LOWER_BOUND >= DATUM.<field>"
            else (
              legacy_seen := true;
              valid_seen := true;
              legs := Valid_from_datum :: !legs)
        | [ "REQUIRE"; "TX_LOWER_BOUND"; ">="; _ ], [ _; _; _; n ] -> (
            hit := true;
            residual_seen := true;
            if !count_seen <> None then
              err :=
                Some
                  "residual SC surface: SIGNER_COUNT cannot be mixed with \
                   legacy residual clauses"
            else if !mint_seen then err := Some (mint_mix ())
            else if !valid_seen then
              err :=
                Some
                  "residual SC surface: multiple TX_LOWER_BOUND clauses \
                   are not allowed"
            else (
              legacy_seen := true;
              valid_seen := true;
              match String.uppercase_ascii n with
              | "DATUM" ->
                  err :=
                    Some
                      "residual SC surface: TX_LOWER_BOUND DATUM needs a \
                       field name (write TX_LOWER_BOUND >= DATUM.<field>)"
              | u when String.starts_with ~prefix:"DATUM." u -> (
                  let field = String.sub n 6 (String.length n - 6) in
                  if field = "" then
                    err :=
                      Some
                        "residual SC surface: TX_LOWER_BOUND DATUM. needs a \
                         field name"
                  else
                    match find_datum_field field with
                    | None ->
                        err :=
                          Some
                            (Printf.sprintf
                               "residual SC surface: unknown datum field %S; \
                                declare it with DATUM %s AS TIME"
                               field field)
                    | Some `Keyhash ->
                        err :=
                          Some
                            (Printf.sprintf
                               "residual SC surface: datum field %S is \
                                KEYHASH; TX_LOWER_BOUND needs a TIME field"
                               field)
                    | Some `Time ->
                        legs := Deadline_from_datum (field, lineno) :: !legs)
              | _ -> (
                  match int_of_string_opt n with
                  | Some d when d < 0 ->
                      (* DEF-I-02: a negative lower bound is trivially true on
                         chain (validity lower bounds are non-negative), so it
                         must be a parse error — the same fail-closed shape as
                         SIGNER_COUNT <= 0 — not a silently weaker validator. *)
                      err :=
                        Some
                          (Printf.sprintf
                             "residual SC surface: TX_LOWER_BOUND must not be \
                              negative (got %S)"
                             n)
                  | Some d -> legs := Valid d :: !legs
                  | None ->
                      err :=
                        Some
                          (Printf.sprintf
                             "residual SC surface: invalid TX_LOWER_BOUND %S"
                             n))))
        | [ "REQUIRE"; "VALUE_PAID_TO"; _; ">="; _ ], [ _; _; addr; _; n ] -> (
            hit := true;
            residual_seen := true;
            if !count_seen <> None then
              err :=
                Some
                  "residual SC surface: SIGNER_COUNT cannot be mixed with \
                   legacy residual clauses"
            else if !mint_seen then err := Some (mint_mix ())
            else if datum_declared () then
              err :=
                Some
                  "residual SC surface: VALUE_PAID_TO cannot be combined with \
                   a DATUM declaration (the paid-to address cannot be read \
                   from the datum yet)"
            else if
              String.uppercase_ascii addr = "DATUM"
              || String.starts_with ~prefix:"DATUM."
                  (String.uppercase_ascii addr)
            then
              err :=
                Some
                  "residual SC surface: VALUE_PAID_TO cannot read the datum; \
                   give a literal address"
            else (
              legacy_seen := true;
              if !paid_seen then
                err :=
                  Some
                    "residual SC surface: multiple VALUE_PAID_TO clauses \
                     are not allowed"
              else (
                paid_seen := true;
                match int_of_string_opt n with
                | Some need when need < 0 ->
                    (* DEF-I-02: a negative lovelace minimum is trivially
                       satisfied by every output; reject at parse time instead
                       of emitting an always-true check. *)
                    err :=
                      Some
                        (Printf.sprintf
                           "residual SC surface: VALUE_PAID_TO must not be \
                            negative (got %S)"
                           n)
                | Some need -> legs := Paid (strip_q addr, need) :: !legs
                | None ->
                    err :=
                      Some
                        (Printf.sprintf
                           "residual SC surface: invalid VALUE_PAID_TO need %S"
                           n))))
        | _ when String.starts_with ~prefix:"REQUIRE HAS_SIGNER" u
                 || String.starts_with ~prefix:"REQUIRE TX_LOWER" u
                 || String.starts_with ~prefix:"REQUIRE VALUE_PAID" u ->
            (* Malformed residual require (token shape mismatched). *)
            hit := true;
            residual_seen := true;
            err :=
              Some
                (Printf.sprintf
                   "residual SC surface: malformed residual REQUIRE %S" line)
        | _ when residual_candidate ->
            err :=
              Some
                (Printf.sprintf
                   "residual SC surface: unknown line (not allowed) %S" line)
        | _ when !hit ->
            err :=
              Some
                (Printf.sprintf
                   "residual SC surface: unknown line (not ignored): %S" line)
        | _ ->
            (* Other REQUIRE / DIM / FOR EACH → not residual SC route. *)
            ())
    lines;
  match !err with
  | Some msg -> Residual_error (msg, !err_line)
  | None ->
      if residual_candidate && not !saw_accept then
        Residual_error
          ( "residual SC surface: missing final ACCEPT after residual clauses",
            None )
      else if !count_seen <> None && !legacy_seen then
        Residual_error
          ( "residual SC surface: SIGNER_COUNT cannot be mixed with legacy \
             residual clauses",
            None )
      else
        match !count_seen with
        | _ when !mint_seen ->
            Residual_mint { mint_one = !mint_one; authority = !authority }
        | Some count -> Residual_count count
        | None when !hit && !legs <> [] -> Residual (List.rev !legs)
        | None when !hit ->
            Residual_error
              ("residual SC surface: residual keywords but no valid legs", None)
        | None -> Not_residual

(** FC02: exact redeemer message conjoined with the signer legs, via the
    fragment API (the pred API has no redeemer check). The fragment plumbing
    lives in the shared line-DSL core; this wrapper keeps the AdaBasic
    combination rules and their spellings, and refuses with a located
    diagnostic where the old route raised [Invalid_argument] (S6). *)
let compile_redeemer_with ?requested_optimization ?(residual_mode = Arts.Residual) (legs : leg list) =
  if List.exists (function Valid _ | Paid _ -> true | _ -> false) legs then
    Dsl.error_outcome ~code:"ABAS-RESIDUAL-SC" ~language_id:"adabasic"
      "REDEEMER_MESSAGE composes with HAS_SIGNER only; TX_LOWER_BOUND and \
       VALUE_PAID_TO are not yet wired to this route"
  else
    let signers =
      List.filter_map (function Signer p -> Some p | _ -> None) legs
    in
    let message =
      List.find_map (function Redeemer_message m -> Some m | _ -> None) legs
    in
    let hashlock =
      List.find_map (function Redeemer_sha256 h -> Some h | _ -> None) legs
    in
    match (message, hashlock) with
    | Some _, Some _ ->
        Dsl.error_outcome ~code:"ABAS-RESIDUAL-SC" ~language_id:"adabasic"
          "REDEEMER_MESSAGE and REDEEMER_SHA256 cannot be combined"
    | None, Some hex -> (
        match decode_hex hex with
        | Some digest ->
            Dsl.compile_redeemer_route_with ?requested_optimization adabasic_fe ~residual_mode ~signers
              ~digest ()
        | None ->
            Dsl.error_outcome ~code:"ABAS-RESIDUAL-SC" ~language_id:"adabasic"
              "REDEEMER_SHA256 digest is not valid hex")
    | Some message, None ->
        Dsl.compile_redeemer_route_with ?requested_optimization adabasic_fe ~residual_mode ~signers ~message ()
    | None, None ->
        Dsl.error_outcome ~code:"ABAS-RESIDUAL-SC" ~language_id:"adabasic"
          "REDEEMER_MESSAGE composes with HAS_SIGNER only"

(** W10-D008: deadline projected from the Spending datum, conjoined with the
    signer legs. The fragment plumbing lives in the shared line-DSL core. *)
let compile_redeemer ?residual_mode __p1 =
  compile_redeemer_with ?residual_mode __p1

let compile_datum_deadline_with ?requested_optimization ?(residual_mode = Arts.Residual) (legs : leg list) =
  if List.exists (function Paid _ -> true | _ -> false) legs then
    Dsl.error_outcome ~code:"ABAS-RESIDUAL-SC" ~language_id:"adabasic"
      "TX_LOWER_BOUND >= DATUM_DEADLINE composes with HAS_SIGNER only; \
       VALUE_PAID_TO is not yet wired to this route"
  else
    let signers =
      List.filter_map (function Signer p -> Some p | _ -> None) legs
    in
    Dsl.compile_datum_deadline_route_with ?requested_optimization adabasic_fe ~filename:None ~residual_mode
      ~signers ()

(** WO 2026-08-19: script arguments read from the declared datum, so one
    compiled artifact serves every agreement — changing the beneficiary or the
    deadline changes the datum, not the script. KEYHASH legs bind datum field 0
    (bytes) and TIME legs field 1 (integer); the literal signer and deadline
    legs still compose alongside them. The datum walk carries the S-02
    spending purpose gate, so a Minting context fails closed before any field
    is read. *)
let compile_datum_deadline ?residual_mode __p1 =
  compile_datum_deadline_with ?residual_mode __p1

(** One datum field bound by the datum-bound route: which positional field,
    at which element kind, under which site, failing with which message. The
    binder name is the same pure function of scope, site, and index the legs
    resolve, so collecting the binds first changes no name. *)
type datum_bind = {
  db_binder : string;
  db_index : int;
  db_element : Cabol_backend.Residual_sc_fragment.datum_element;
  db_site : Cabol_backend.Residual_sc_fragment.site;
  db_reject : string;
  db_line : int;
}

let compile_datum_bound_with ?requested_optimization ?(residual_mode = Arts.Residual) (legs : leg list) =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let fail message =
    invalid_arg ("adabasic residual SC datum binding: " ^ message)
  in
  let loc line =
    { Cabol_common.Ast.filename = "adabasic-residual-sc.abas";
      line_start = line; line_end = line; col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function
    | Ok value -> value
    | Error error -> fail (Fragment.error_message error)
  in
  if
    List.exists
      (function
        | Paid _ | Redeemer_message _ | Redeemer_sha256 _ | Valid_from_datum
        | Always_accept ->
            true
        | Signer _ | Signer_from_datum _ | Valid _ | Deadline_from_datum _ ->
            false)
      legs
  then
    fail
      "the datum-bound route composes HAS_SIGNER and TX_LOWER_BOUND only; the \
       scanner rejects every other mixture with a located error, so reaching \
       this state means the surface and the compiler disagree";
  let scope = get (Fragment.scope "adabasic-datum-vesting") in
  let keyhash_use =
    List.find_map
      (function Signer_from_datum (f, l) -> Some (f, l) | _ -> None)
      legs
  in
  let time_use =
    List.find_map
      (function Deadline_from_datum (f, l) -> Some (f, l) | _ -> None)
      legs
  in
  (* Bindings go outermost (field 0, then field 1) and the legs innermost, so
     every bound variable is in scope for the legs that name it. The binders
     are threaded as options because a declared-but-unused field is not
     bound — only a field some leg reads is. Every bound field is projected
     from one shared Spending datum walk: [with_spending_datum_unchecked]
     decodes ScriptContext to the datum a single time and each
     [with_datum_field_in_decoded] call walks tails and unwraps its element
     only. The envelope stays unchecked, exactly as the old per-field walks
     left it. *)
  let make_bind ~index ~element ~site_name (use : (string * int) option)
      reject_of =
    match use with
    | None -> None
    | Some (field, line) ->
        let db_site = site site_name line in
        Some
          { db_binder =
              Fragment.datum_field_binder ~scope ~site:db_site ~index;
            db_index = index; db_element = element; db_site;
            db_reject = reject_of field; db_line = line }
  in
  let keyhash_bind =
    make_bind ~index:0 ~element:Fragment.Datum_bytes
      ~site_name:"datum-keyhash-bind" keyhash_use
      (Printf.sprintf "adabasic: datum KEYHASH field %S is unreadable")
  in
  let time_bind =
    make_bind ~index:1 ~element:Fragment.Datum_int
      ~site_name:"datum-time-bind" time_use
      (Printf.sprintf "adabasic: datum TIME field %S is unreadable")
  in
  (* Declaration order, outermost first — the same nesting the old per-field
     walks produced, so the observable failure order is unchanged. *)
  let datum_binds =
    (match keyhash_bind with None -> [] | Some bind -> [ bind ])
    @ (match time_bind with None -> [] | Some bind -> [ bind ])
  in
  let keyhash_binder = Option.map (fun bind -> bind.db_binder) keyhash_bind in
  let time_binder = Option.map (fun bind -> bind.db_binder) time_bind in
  let legs =
    let accept =
      get (Fragment.unit_success ~scope ~site:(site "datum-accept" 1))
    in
    let deadline_frag inner =
      match
        List.find_map
          (function
            | Valid n -> Some (`Literal n)
            | Deadline_from_datum (field, line) ->
                Some (`Field (field, line))
            | _ -> None)
          legs
      with
      | None -> inner
      | Some (`Literal deadline) ->
          get
            (Fragment.validity_starts_at_or_after ~scope ~context_var:"ctx"
               ~deadline
               ~site:(site "datum-validity-literal" 1)
               ~reject:"adabasic: validity lower bound is before the deadline"
               ~success:inner)
      | Some (`Field (field, line)) -> (
          match time_binder with
          | Some deadline_var ->
              get
                (Fragment.validity_starts_at_or_after_bound ~scope
                   ~context_var:"ctx" ~deadline_var
                   ~site:(site "datum-validity" line)
                   ~reject:
                     "adabasic: validity lower bound is before the datum \
                      deadline"
                   ~success:inner)
          | None ->
              fail ("datum TIME field " ^ field ^ " is used but was not bound"))
    in
    let signers_frag inner =
      List.fold_left
        (fun (acc, index) leg ->
          match leg with
          | Signer pkh ->
              ( get
                  (Fragment.signer_present ~scope ~context_var:"ctx"
                     ~pkh:(Bytes.of_string pkh)
                     ~site:
                       (site (Printf.sprintf "datum-signer-%d" index) 1)
                     ~reject:"adabasic: required signer is absent"
                     ~success:acc),
                index + 1 )
          | Signer_from_datum (field, line) -> (
              match keyhash_binder with
              | Some pkh_var ->
                  ( get
                      (Fragment.signer_present_bound ~scope
                         ~context_var:"ctx" ~pkh_var
                         ~site:
                           (site
                              (Printf.sprintf "datum-signer-%d" index)
                              line)
                         ~reject:
                           "adabasic: the datum beneficiary is not a signer"
                         ~success:acc),
                    index + 1 )
              | None ->
                  fail
                    ("datum KEYHASH field " ^ field
                   ^ " is used but was not bound"))
          | _ -> (acc, index))
        (inner, 0) legs
      |> fst
    in
    signers_frag (deadline_frag accept)
  in
  (* No bound field means no datum walk at all, exactly as before; otherwise
     one shared walk with one projection per bound field. *)
  let fragment =
    match datum_binds with
    | [] -> legs
    | first :: _ ->
        let rec bind_all datum inner = function
          | [] -> inner
          | bind :: rest ->
              let rest_frag = bind_all datum inner rest in
              get
                (Fragment.with_datum_field_in_decoded ~datum
                   ~index:bind.db_index ~element:bind.db_element
                   ~site:bind.db_site ~reject:bind.db_reject
                   ~body:(fun _ -> Ok rest_frag))
        in
        get
          (Fragment.with_spending_datum_unchecked ~scope ~context_var:"ctx"
             ~arity:2
             ~site:(site "datum-bind" first.db_line)
             ~reject:first.db_reject
             ~body:(fun datum -> Ok (bind_all datum legs datum_binds)))
  in
  let program =
    Cabol_backend.Cps_builder.program ~name:"adabasic-datum-vesting"
      ~params:[ "ctx" ] ~body:(Fragment.term fragment) ()
  in
  let config =
    let c = Cabol_backend.Backend_config.default () in
    { c with language_id = "adabasic"; language_version = "0.0.0";
      pretty = true; emit_source_map = false;
      residual_mode = Some residual_mode }
  in
  let input : Cabol_backend.Backend_input.t =
    { program; source_files = []; field_strategy = No_fields;
      language_id = "adabasic"; language_version = "0.0.0";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None }
  in
  Cabol_backend.Compile.compile_from_cps ?requested_optimization config input

let compile_datum_bound ?residual_mode __p1 =
  compile_datum_bound_with ?residual_mode __p1

let compile_legs_with ?requested_optimization ?(residual_mode = Arts.Residual) (legs : leg list) =
  if List.mem Always_accept legs then
    if List.exists (function Always_accept -> false | _ -> true) legs then
      (* S6: the old route raised Invalid_argument here and crashed callers
         of try_compile. A located refusal names the leg and its rule. *)
      Dsl.error_outcome ~code:"ABAS-RESIDUAL-SC" ~language_id:"adabasic"
        (Dsl.always_accept_mix_message adabasic_fe)
    else R.compile_accept_all_with ?requested_optimization ~residual_mode ()
  else if
    List.exists
      (function Signer_from_datum _ | Deadline_from_datum _ -> true | _ -> false)
      legs
  then compile_datum_bound_with ?requested_optimization ~residual_mode legs
  else if List.mem Valid_from_datum legs then
    compile_datum_deadline_with ?requested_optimization ~residual_mode legs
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
  R.compile_residual_sc_legs_with ?requested_optimization ~residual_mode ~signers ?deadline:valid ?paid ()

(** FC03 N-of-M via the fragment unique-count walk (authorized axis, each key
    at most once) with the SPEC signatory-list bound of eight. Teaching
    [Residual_sc_pred.compile_signer_count_ge] counts signatory occurrences
    and cannot qualify against the frozen unique-count vectors. *)
let compile_legs ?residual_mode __p1 =
  compile_legs_with ?residual_mode __p1

let compile_count_with ?requested_optimization ?(residual_mode = Arts.Residual)
    ({ threshold; authorized } : count_clause) =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let fail msg =
    Dsl.error_outcome ~code:"ABAS-RESIDUAL-SC" ~language_id:"adabasic" msg
  in
  let loc line : Cabol_common.Ast.loc =
    {
      filename = adabasic_fe.fe_filename;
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
    let* scope = Fragment.scope "adabasic-fc03-signer-count" in
    let* success =
      Fragment.unit_success ~scope ~site:(site "fc03-accept" 1)
    in
    Fragment.bounded_authorized_signer_count_at_least ~scope
      ~context_var:"ctx"
      ~authorized:(List.map Bytes.of_string authorized)
      ~threshold ?max_signatories:None ~loop_site:(site "fc03-count-loop" 2)
      ~membership_site:(site "fc03-count-membership" 3)
      ~sum_site:(site "fc03-count-sum" 4)
      ~threshold_site:(site "fc03-count-threshold" 5)
      ~overflow_site:(site "fc03-count-overflow" 6)
      ~reject:"adabasic: signer count below threshold"
      ~overflow_reject:"adabasic: too many signatories" ~success
  in
  match built with
  | Error e -> fail (Fragment.error_message e)
  | Ok fragment ->
      let program =
        Cabol_backend.Cps_builder.program
          ~name:"adabasic-fc03-signer-count" ~params:[ "ctx" ]
          ~body:(Fragment.term fragment) ()
      in
      let config =
        let c = Cabol_backend.Backend_config.default () in
        {
          c with
          language_id = "adabasic";
          language_version = adabasic_fe.fe_language_version;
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
          language_version = adabasic_fe.fe_language_version;
          purpose = Some Cabol_kernel.Script_context.Spending;
          source_map_locs = None;
        }
      in
      Cabol_backend.Compile.compile_from_cps ?requested_optimization config input

(** Public entry used by the structured Surface route so both paths share one
    unique-count lowering after keyhash normalization. *)
let compile_count ?residual_mode __p1 =
  compile_count_with ?residual_mode __p1

let compile_signer_count_ge_with ?requested_optimization ?(residual_mode = Arts.Residual) ~authorized
    ~threshold () =
  compile_count_with ?requested_optimization ~residual_mode { threshold; authorized }

(** Compile the FC04 minting clauses into one residual. The clauses compose
    through the fragment success continuation (in the shared line-DSL core),
    and the purpose gate means a Spending ScriptContext satisfies neither.
    No author MAX: walk until null. The scanner refuses every minting mix at
    parse time, so nothing can be dropped on the way here. *)
let compile_signer_count_ge ?residual_mode ~authorized ~threshold __p1 =
  compile_signer_count_ge_with ?residual_mode ~authorized ~threshold __p1

let compile_mint_with ?requested_optimization ?(residual_mode = Arts.Residual)
    ({ mint_one; authority } : mint_clause) =
  Dsl.compile_mint_route_with ?requested_optimization adabasic_fe ~residual_mode ~mint_one ~authority ()

let compile_mint ?residual_mode __p1 =
  compile_mint_with ?residual_mode __p1

