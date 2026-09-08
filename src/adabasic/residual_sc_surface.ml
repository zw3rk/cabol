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

let is_noise s =
  let t = String.trim s in
  t = ""
  || (String.length t > 0 && t.[0] = '\'')
  || String.starts_with ~prefix:"REM" (String.uppercase_ascii t)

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
  let ci_equal a b =
    String.equal (String.uppercase_ascii a) (String.uppercase_ascii b)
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
let compile_redeemer ?(residual_mode = Arts.Residual) (legs : leg list) =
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
            Dsl.compile_redeemer_route adabasic_fe ~residual_mode ~signers
              ~digest ()
        | None ->
            Dsl.error_outcome ~code:"ABAS-RESIDUAL-SC" ~language_id:"adabasic"
              "REDEEMER_SHA256 digest is not valid hex")
    | Some message, None ->
        Dsl.compile_redeemer_route adabasic_fe ~residual_mode ~signers ~message ()
    | None, None ->
        Dsl.error_outcome ~code:"ABAS-RESIDUAL-SC" ~language_id:"adabasic"
          "REDEEMER_MESSAGE composes with HAS_SIGNER only"

(** W10-D008: deadline projected from the Spending datum, conjoined with the
    signer legs. The fragment plumbing lives in the shared line-DSL core. *)
let compile_datum_deadline ?(residual_mode = Arts.Residual) (legs : leg list) =
  if List.exists (function Paid _ -> true | _ -> false) legs then
    Dsl.error_outcome ~code:"ABAS-RESIDUAL-SC" ~language_id:"adabasic"
      "TX_LOWER_BOUND >= DATUM_DEADLINE composes with HAS_SIGNER only; \
       VALUE_PAID_TO is not yet wired to this route"
  else
    let signers =
      List.filter_map (function Signer p -> Some p | _ -> None) legs
    in
    Dsl.compile_datum_deadline_route adabasic_fe ~filename:None ~residual_mode
      ~signers ()

(** WO 2026-08-19: script arguments read from the declared datum, so one
    compiled artifact serves every agreement — changing the beneficiary or the
    deadline changes the datum, not the script. KEYHASH legs bind datum field 0
    (bytes) and TIME legs field 1 (integer); the literal signer and deadline
    legs still compose alongside them. The datum walk carries the S-02
    spending purpose gate, so a Minting context fails closed before any field
    is read. *)
let compile_datum_bound ?(residual_mode = Arts.Residual) (legs : leg list) =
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
     bound — only a field some leg reads is. *)
  let with_bytes k =
    match keyhash_use with
    | None -> k None
    | Some (field, line) ->
        get
          (Fragment.with_datum_field ~scope ~context_var:"ctx" ~index:0
             ~element:Fragment.Datum_bytes
             ~site:(site "datum-keyhash-bind" line)
             ~reject:
               (Printf.sprintf
                  "adabasic: datum KEYHASH field %S is unreadable" field)
             ~body:(fun binder -> Ok (k (Some binder))))
  in
  let with_time k =
    match time_use with
    | None -> k None
    | Some (field, line) ->
        get
          (Fragment.with_datum_field ~scope ~context_var:"ctx" ~index:1
             ~element:Fragment.Datum_int
             ~site:(site "datum-time-bind" line)
             ~reject:
               (Printf.sprintf
                  "adabasic: datum TIME field %S is unreadable" field)
             ~body:(fun binder -> Ok (k (Some binder))))
  in
  let fragment =
    with_bytes (fun keyhash_binder ->
        with_time (fun time_binder ->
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
                    (Fragment.validity_starts_at_or_after ~scope
                       ~context_var:"ctx" ~deadline
                       ~site:(site "datum-validity-literal" 1)
                       ~reject:
                         "adabasic: validity lower bound is before the deadline"
                       ~success:inner)
              | Some (`Field (field, line)) -> (
                  match time_binder with
                  | Some deadline_var ->
                      get
                        (Fragment.validity_starts_at_or_after_bound ~scope
                           ~context_var:"ctx" ~deadline_var
                           ~site:(site "datum-validity" line)
                           ~reject:
                             "adabasic: validity lower bound is before the \
                              datum deadline"
                           ~success:inner)
                  | None ->
                      fail
                        ("datum TIME field " ^ field
                       ^ " is used but was not bound"))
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
                               (site
                                  (Printf.sprintf "datum-signer-%d" index)
                                  1)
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
                                   "adabasic: the datum beneficiary is not a \
                                    signer"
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
            signers_frag (deadline_frag accept)))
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
  Cabol_backend.Compile.compile_from_cps config input

let compile_legs ?(residual_mode = Arts.Residual) (legs : leg list) =
  if List.mem Always_accept legs then
    if List.exists (function Always_accept -> false | _ -> true) legs then
      (* S6: the old route raised Invalid_argument here and crashed callers
         of try_compile. A located refusal names the leg and its rule. *)
      Dsl.error_outcome ~code:"ABAS-RESIDUAL-SC" ~language_id:"adabasic"
        (Dsl.always_accept_mix_message adabasic_fe)
    else R.compile_accept_all ~residual_mode ()
  else if
    List.exists
      (function Signer_from_datum _ | Deadline_from_datum _ -> true | _ -> false)
      legs
  then compile_datum_bound ~residual_mode legs
  else if List.mem Valid_from_datum legs then
    compile_datum_deadline ~residual_mode legs
  else if
    List.exists
      (function Redeemer_message _ | Redeemer_sha256 _ -> true | _ -> false)
      legs
  then compile_redeemer ~residual_mode legs
  else
  let signers =
    List.filter_map (function Signer p -> Some p | _ -> None) legs
  in
  let paid =
    List.find_map (function Paid (a, n) -> Some (a, n) | _ -> None) legs
  in
  let valid = List.find_map (function Valid n -> Some n | _ -> None) legs in
  R.compile_residual_sc_legs ~residual_mode ~signers ?deadline:valid ?paid ()

(** FC03 N-of-M via the fragment unique-count walk (authorized axis, each key
    at most once) with the SPEC signatory-list bound of eight. Teaching
    [Residual_sc_pred.compile_signer_count_ge] counts signatory occurrences
    and cannot qualify against the frozen unique-count vectors. *)
let compile_count ?(residual_mode = Arts.Residual)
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
      ~threshold ~max_signatories:8 ~loop_site:(site "fc03-count-loop" 2)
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
      Cabol_backend.Compile.compile_from_cps config input

(** Public entry used by the structured Surface route so both paths share one
    unique-count lowering after keyhash normalization. *)
let compile_signer_count_ge ?(residual_mode = Arts.Residual) ~authorized
    ~threshold () =
  compile_count ~residual_mode { threshold; authorized }

(** Compile the FC04 minting clauses into one residual. The clauses compose
    through the fragment success continuation (in the shared line-DSL core),
    and the purpose gate means a Spending ScriptContext satisfies neither.
    No author MAX: walk until null. The scanner refuses every minting mix at
    parse time, so nothing can be dropped on the way here. *)
let compile_mint ?(residual_mode = Arts.Residual)
    ({ mint_one; authority } : mint_clause) =
  Dsl.compile_mint_route adabasic_fe ~residual_mode ~mint_one ~authority ()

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
  let ci_equal a b =
    String.equal (String.uppercase_ascii a) (String.uppercase_ascii b)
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
          (* Keyhash parity with the CLI route: 56 hex characters decode to
             the 28 real bytes; a 56-character non-hex literal is a located
             refusal. *)
          match Dsl.normalize_source_keyhash ~line unquoted with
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
let compile_record_program ?(residual_mode = Arts.Residual)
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
  let ci_equal a b =
    String.equal (String.uppercase_ascii a) (String.uppercase_ascii b)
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
              (Fragment.validity_starts_at_or_after ~scope
                 ~context_var:"ctx" ~deadline
                 ~site:(site "record-deadline-literal" line)
                 ~reject:
                   "adabasic: validity lower bound is before the deadline"
                 ~success:inner)
        | Some (Record_deadline_datum field, line) -> (
            match find_field_binder field field_binders with
            | Some (_, deadline_var) ->
                get
                  (Fragment.validity_starts_at_or_after_bound ~scope
                     ~context_var:"ctx" ~deadline_var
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
                  (Fragment.validity_starts_at_or_after_bound ~scope
                     ~context_var:"ctx" ~deadline_var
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
                    (Fragment.signer_present ~scope ~context_var:"ctx"
                       ~pkh:(Bytes.of_string pkh) ~site:signer_site
                       ~reject:"adabasic: required signer is absent"
                       ~success:acc),
                  index + 1 )
            | Record_signer_datum field -> (
                match find_field_binder field field_binders with
                | Some (_, pkh_var) ->
                    ( get
                        (Fragment.signer_present_bound ~scope
                           ~context_var:"ctx" ~pkh_var ~site:signer_site
                           ~reject:
                             "adabasic: the datum beneficiary is not a signer"
                           ~success:acc),
                      index + 1 )
                | None ->
                    fail
                      ("datum field " ^ field ^ " is used but was not bound"))
            | Record_signer_redeemer -> (
                match redeemer_binder with
                | Some pkh_var ->
                    ( get
                        (Fragment.signer_present_bound ~scope
                           ~context_var:"ctx" ~pkh_var ~site:signer_site
                           ~reject:
                             "adabasic: the key named by the redeemer did not \
                              sign"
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
    let rec with_fields fields k =
      match fields with
      | [] -> k []
      | field :: rest ->
          get
            (Fragment.with_datum_field ~scope ~context_var:"ctx"
               ~index:field.rfield_index
               ~element:(element_of field.rfield_kind)
               ~site:
                 (site
                    (Printf.sprintf "record-datum-%d-bind" field.rfield_index)
                    rp.record_datum_line)
               ~reject:
                 (Printf.sprintf
                    "adabasic: datum field %S is unreadable"
                    field.rfield_name)
               ~body:(fun binder ->
                 Ok
                   (with_fields rest (fun rest_binders ->
                        k
                          ((field.rfield_name, binder) :: rest_binders)))))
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
        (Fragment.with_decoded_context ~purpose:guard ~scope
           ~context_var:"ctx"
           ~decoder_use_site:(site "record-decode" rp.record_context_line)
           ~stable_projection_site:None
           ~reject:"adabasic: the script context is malformed"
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
      ~params:[ "ctx" ] ~body:(Fragment.term fragment) ()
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
  Cabol_backend.Compile.compile_from_cps config input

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

let ci_equal a b = String.equal (String.uppercase_ascii a) (String.uppercase_ascii b)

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
          (* Keyhash parity with the CLI route: 56 hex characters decode to
             the 28 real bytes; 56 non-hex characters are a located
             refusal. *)
          match Dsl.normalize_source_keyhash ~line key with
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

let compile_narrowing_program ?(residual_mode = Arts.Residual) ?output_file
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
                  (Fragment.with_redeemer_field ~purpose:guard))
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
                    (Fragment.signer_present ~scope ~context_var:"ctx"
                       ~pkh:(Bytes.of_string key) ~site:leg_site
                       ~reject:"adabasic: the required signer is absent"
                       ~success:acc),
                  index + 1 )
            | op ->
                ( get
                    (Fragment.signer_present_bound ~scope ~context_var:"ctx"
                       ~pkh_var:(binder_var b op) ~site:leg_site
                       ~reject:"adabasic: the required signer is absent"
                       ~success:acc),
                  index + 1 ))
        | Leg_validity (op, _) -> (
            let leg_site =
              site (Printf.sprintf "narrow-validity-%d" index) line
            in
            match op with
            | Op_int deadline ->
                ( get
                    (Fragment.validity_starts_at_or_after ~scope
                       ~context_var:"ctx" ~deadline ~site:leg_site
                       ~reject:
                         "adabasic: the validity range starts before the \
                          deadline"
                       ~success:acc),
                  index + 1 )
            | op ->
                ( get
                    (Fragment.validity_starts_at_or_after_bound ~scope
                       ~context_var:"ctx" ~deadline_var:(binder_var b op)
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
  let raw_program =
    Cabol_backend.Cps_builder.program ~name:"adabasic-scriptcontext-narrowing"
      ~params:[ "ctx" ] ~body:(Fragment.term fragment) ()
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
  Cabol_backend.Compile.compile_from_cps config input

(** [line] becomes the primary span when the failure is about one line; see
    the PasCard surface for why the ladder needs it. *)
let error_outcome ?line ?(code = "ABAS-RESIDUAL-SC") ?(filename = "") msg =
  Dsl.error_outcome ~code ~language_id:"adabasic" ?line ~filename msg

let try_compile ?residual_mode ?output_file ?filename (src : string) =
  (* S4: the honesty stamp is selected by an explicit caller flag and/or the
     source's parsed MODE directive — never by comment text. The directive is
     pulled out of the numbered lines once, here, so every route below sees a
     line list with the MODE line removed (numbering preserved) and the same
     resolved mode. *)
  match Dsl.scan_mode_lines ~mode_argument (numbered_lines src) with
  | Dsl.Mode_scan_error (msg, line) -> Some (error_outcome ~line msg)
  | Dsl.Mode_scan_ok (lines, directive) -> (
      match Dsl.resolve_mode ~caller:residual_mode ~directive with
      | Error (msg, line) -> Some (error_outcome ?line msg)
      | Ok residual_mode ->
          if is_narrowing_candidate src then
            (* The narrowing route goes first: its WITH lines and named
               CONTEXT are unknown lines on every earlier route, so a
               narrowing source would otherwise die with a generic scanner
               error instead of this route's located diagnostics. The record
               and legacy routes below are untouched and still take
               everything they ever took. The compile still runs under the
               shared guard: an internal Invalid_argument becomes a located
               refusal instead of a CLI crash (S6). *)
            match parse_narrowing_program lines with
            | Error (msg, line) ->
                Some (error_outcome ?line ~code:"ABAS-SC-NARROW" msg)
            | Ok program -> (
                match resolve_narrowing_program program with
                | Error (msg, line) ->
                    Some (error_outcome ?line ~code:"ABAS-SC-NARROW" msg)
                | Ok resolved ->
                    Some
                      (Dsl.guarding_route ~code:"ABAS-SC-NARROW"
                         ~language_id:"adabasic" (fun () ->
                              compile_narrowing_program ~residual_mode
                                ?output_file ?filename ~source:src resolved)))
          else if is_record_candidate src then
            (* The record route is tried before the legacy scanner: its
               declarations (PLUTUS / DATUM TYPE / CONTEXT / REDEEMER lines)
               are unknown lines there. *)
            match parse_record_program lines with
            | Error (msg, line) ->
                Some (error_outcome ?line ~code:"ABAS-SC-RECORD" msg)
            | Ok program ->
                Some
                  (Dsl.guarding_route ~code:"ABAS-SC-RECORD"
                     ~language_id:"adabasic" (fun () ->
                          compile_record_program ~residual_mode program))
          else
            match parse_legs_lines lines with
            | Not_residual -> None
            | Residual_error (msg, line) -> Some (error_outcome ?line msg)
            | Residual legs ->
                Some
                  (Dsl.guarding_route ~code:"ABAS-RESIDUAL-SC"
                     ~language_id:"adabasic" (fun () ->
                          compile_legs ~residual_mode legs))
            | Residual_count count ->
                Some (compile_count ~residual_mode count)
            | Residual_mint mint ->
                Some (compile_mint ~residual_mode mint))
