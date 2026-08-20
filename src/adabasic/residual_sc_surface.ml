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

let strip_q s =
  let n = String.length s in
  if n >= 2 && s.[0] = '"' && s.[n - 1] = '"' then String.sub s 1 (n - 2)
  else s

let decode_hex (value : string) : bytes option =
  let n = String.length value in
  if n = 0 || n mod 2 <> 0 then None
  else
    try
      Some
        (Bytes.init (n / 2) (fun index ->
             Char.chr (int_of_string ("0x" ^ String.sub value (index * 2) 2))))
    with _ -> None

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

let is_residual_candidate line =
  match line_tokens line |> List.map String.uppercase_ascii with
  | "REQUIRE" :: keyword :: _ ->
      List.mem keyword
        [ "HAS_SIGNER"; "TX_LOWER_BOUND"; "VALUE_PAID_TO"; "SIGNER_COUNT" ]
  | _ -> false

let parse_legs (src : string) : parse_result =
  (* Keep the 1-based source line beside each line so a rejection can point
     at one. Noise and comment filtering makes the list position useless for
     that, and a diagnostic without a location cannot tell a caller where to
     look. *)
  let lines =
    src |> String.split_on_char '\n'
    |> List.mapi (fun index text -> (index + 1, String.trim text))
    |> List.filter (fun (_, s) ->
           not (is_noise s) && String.length s > 0 && s.[0] <> '\'')
  in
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
  List.iter
    (fun (lineno, line) ->
      if !err = None then err_line := Some lineno;
      if !err = None then
        let u = String.uppercase_ascii line in
        let toks = line_tokens line in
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
                  let authorized = List.map strip_q authorized_raw in
                  if authorized = [] then
                    err :=
                      Some
                        "residual SC surface: SIGNER_COUNT requires \
                         authorized pkhs"
                  else if List.exists (fun pkh -> pkh = "") authorized then
                    err :=
                      Some
                        "residual SC surface: SIGNER_COUNT authorized pkh \
                         cannot be empty"
                  else if
                    List.exists2
                      (fun raw normalized ->
                        not (is_valid_authorized_token raw normalized))
                      authorized_raw authorized
                  then
                    err :=
                      Some
                        "residual SC surface: SIGNER_COUNT authorized pkhs \
                         contain an invalid token"
                  else if
                    List.exists is_reserved_authorized_token authorized
                  then
                    err :=
                      Some
                        "residual SC surface: SIGNER_COUNT authorized pkhs \
                         cannot contain reserved tokens"
                  else if
                    List.length (List.sort_uniq String.compare authorized)
                    <> List.length authorized
                  then
                    err :=
                      Some
                        "residual SC surface: SIGNER_COUNT authorized pkhs \
                         must be unique"
                  else if threshold > List.length authorized then
                    err :=
                      Some
                        "residual SC surface: SIGNER_COUNT threshold exceeds \
                         authorized pkh count"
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
              | Some value when value >= 0 && tx <> "" ->
                  mint_seen := true;
                  authority := Some (tx, value)
              | _ ->
                  err :=
                    Some
                      (Printf.sprintf
                         "residual SC surface: invalid AUTHORITY %S %S" tx_id
                         index))
        | [ "REQUIRE"; "HAS_SIGNER"; _ ], [ _; _; pkh ] -> (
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
              String.starts_with ~prefix:"DATUM."
                (String.uppercase_ascii pkh)
            then (
              legacy_seen := true;
              let field = String.sub pkh 6 (String.length pkh - 6) in
              if field = "" then
                err :=
                  Some
                    "residual SC surface: HAS_SIGNER DATUM. needs a field name"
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
                    legs := Signer_from_datum (field, lineno) :: !legs)
            else (
              legacy_seen := true;
              legs := Signer (strip_q pkh) :: !legs))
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
    fragment API (the pred API has no redeemer check). *)
let compile_redeemer ?(residual_mode = Arts.Residual) (legs : leg list) =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let fail m = invalid_arg ("adabasic residual SC redeemer: " ^ m) in
  let loc line =
    { Cabol_common.Ast.filename = "adabasic-residual-sc.abas";
      line_start = line; line_end = line; col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function Ok v -> v | Error e -> fail (Fragment.error_message e) in
  if List.exists (function Valid _ | Paid _ -> true | _ -> false) legs then
    fail
      "REDEEMER_MESSAGE composes with HAS_SIGNER only; TX_LOWER_BOUND and \
       VALUE_PAID_TO are not yet wired to this route";
  let scope = get (Fragment.scope "adabasic-fc02-redeemer") in
  let success = get (Fragment.unit_success ~scope ~site:(site "fc02-accept" 1)) in
  let with_signers inner =
    List.fold_left
      (fun (acc, i) leg ->
        match leg with
        | Signer pkh ->
            ( get
                (Fragment.signer_present ~scope ~context_var:"ctx"
                   ~pkh:(Bytes.of_string pkh)
                   ~site:(site (Printf.sprintf "fc02-signer-%d" i) (i + 1))
                   ~reject:"adabasic: required signer is absent" ~success:acc),
              i + 1 )
        | _ -> (acc, i))
      (inner, 0) legs
    |> fst
  in
  let inner = with_signers success in
  let hashlock =
    List.find_map (function Redeemer_sha256 h -> Some h | _ -> None) legs
  in
  let fragment =
    match
      (List.find_map (function Redeemer_message m -> Some m | _ -> None) legs,
       hashlock)
    with
    | Some _, Some _ ->
        fail "REDEEMER_MESSAGE and REDEEMER_SHA256 cannot be combined"
    | None, Some hex ->
        let digest =
          match decode_hex hex with
          | Some v -> v
          | None -> fail "REDEEMER_SHA256 digest is not valid hex"
        in
        get
          (Fragment.redeemer_hash_is ~scope ~context_var:"ctx" ~digest
             ~site:(site "fc06-hashlock" 1)
             ~reject:"adabasic: preimage does not open the hashlock"
             ~success:inner)
    | None, None -> inner
    | Some message, None ->
        get
          (Fragment.redeemer_message_is ~scope ~context_var:"ctx"
             ~message:(Bytes.of_string message) ~site:(site "fc02-redeemer" 1)
             ~reject:"adabasic: redeemer message does not match" ~success:inner)
  in
  let program =
    Cabol_backend.Cps_builder.program ~name:"adabasic-fc02-redeemer"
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

(** W10-D008: deadline projected from the Spending datum, conjoined with the
    signer legs. *)
let compile_datum_deadline ?(residual_mode = Arts.Residual) (legs : leg list) =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let fail m = invalid_arg ("adabasic residual SC datum deadline: " ^ m) in
  let loc line =
    { Cabol_common.Ast.filename = "adabasic-residual-sc.abas";
      line_start = line; line_end = line; col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function Ok v -> v | Error e -> fail (Fragment.error_message e) in
  if List.exists (function Paid _ -> true | _ -> false) legs then
    fail
      "TX_LOWER_BOUND >= DATUM_DEADLINE composes with HAS_SIGNER only; \
       VALUE_PAID_TO is not yet wired to this route";
  let scope = get (Fragment.scope "adabasic-fc01-datum-deadline") in
  let success = get (Fragment.unit_success ~scope ~site:(site "fc01-accept" 1)) in
  let with_signers inner =
    List.fold_left
      (fun (acc, i) leg ->
        match leg with
        | Signer pkh ->
            ( get
                (Fragment.signer_present ~scope ~context_var:"ctx"
                   ~pkh:(Bytes.of_string pkh)
                   ~site:(site (Printf.sprintf "fc01-signer-%d" i) (i + 1))
                   ~reject:"adabasic: required signer is absent" ~success:acc),
              i + 1 )
        | _ -> (acc, i))
      (inner, 0) legs
    |> fst
  in
  let fragment =
    get
      (Fragment.validity_lower_at_least_datum_deadline ~scope ~context_var:"ctx"
         ~site:(site "fc01-datum-deadline" 1)
         ~reject:"adabasic: validity lower bound is before the datum deadline"
         ~success:(with_signers success))
  in
  let program =
    Cabol_backend.Cps_builder.program ~name:"adabasic-fc01-datum-deadline"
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
      invalid_arg
        "adabasic residual SC: ALWAYS_ACCEPT states no condition and cannot be \
         combined with other requirements"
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

let compile_count ?(residual_mode = Arts.Residual)
    ({ threshold; authorized } : count_clause) =
  R.compile_signer_count_ge ~residual_mode ~authorized ~threshold ()

(** FC04 bound: the same eight-element ceiling the other bounded walks use, so
    an over-long mint Value or input list rejects rather than being truncated. *)
let mint_bound = 8

(** Compile the FC04 minting clauses into one residual. The clauses compose
    through the fragment success continuation, and the purpose gate means a
    Spending ScriptContext satisfies neither. *)
let compile_mint ?(residual_mode = Arts.Residual)
    ({ mint_one; authority } : mint_clause) =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let fail message = invalid_arg ("adabasic residual SC minting: " ^ message) in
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
  let scope = get (Fragment.scope "adabasic-fc04-mint") in
  let success = get (Fragment.unit_success ~scope ~site:(site "fc04-accept" 1)) in
  let with_mint inner =
    if not mint_one then inner
    else
      get
        (Fragment.minting_exactly_one_token ~scope ~context_var:"ctx"
           ~max_policies:mint_bound ~site:(site "fc04-mint-one" 2)
           ~reject:"adabasic: policy must mint exactly one token" ~success:inner)
  in
  let with_authority inner =
    match authority with
    | None -> inner
    | Some (tx_id, index) ->
        get
          (Fragment.minting_authority_input_spent ~scope ~context_var:"ctx"
             ~tx_id:(Bytes.of_string tx_id) ~index ~max_inputs:mint_bound
             ~site:(site "fc04-authority" 3)
             ~reject:"adabasic: authority reference must be spent exactly once"
             ~success:inner)
  in
  let fragment = with_authority (with_mint success) in
  let program =
    Cabol_backend.Cps_builder.program ~name:"adabasic-fc04-mint"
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
      purpose = Some Cabol_kernel.Script_context.Minting;
      source_map_locs = None }
  in
  Cabol_backend.Compile.compile_from_cps config input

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
let parse_record_program (src : string) :
    (record_program, string * int option) result =
  let lines =
    src |> String.split_on_char '\n'
    |> List.mapi (fun index text -> (index + 1, String.trim text))
    |> List.filter (fun (_, s) ->
           not (is_noise s) && String.length s > 0 && s.[0] <> '\'')
  in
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
        else push (Record_signer unquoted) line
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
                              ~success:acc),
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

let contains_ci hay needle =
  let h = String.lowercase_ascii hay and n = String.lowercase_ascii needle in
  let nh = String.length h and nn = String.length n in
  let rec scan i =
    if i + nn > nh then false
    else if String.sub h i nn = n then true
    else scan (i + 1)
  in
  nn = 0 || scan 0

let mode_of_src src =
  if contains_ci src "fixture-residual" || contains_ci src "mode: fixture" then
    Arts.Fixture_residual
  else Arts.Residual

(** [line] becomes the primary span when the failure is about one line; see
    the PasCard surface for why the ladder needs it. *)
let error_outcome ?line ?(code = "ABAS-RESIDUAL-SC") ?(filename = "") msg =
  let primary =
    Option.map
      (fun line : Cabol_backend.Diagnostic.loc ->
        { filename; line_start = line; line_end = line; col_start = 1;
          col_end = 1 })
      line
  in
  {
    Cabol_backend.Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code ~message:msg ?primary
          ~language_id:"adabasic"
          ~origin:Cabol_backend.Diagnostic.Parser ();
      ];
  }

let try_compile ?residual_mode (src : string) =
  (* The record route is tried first: its declarations (PLUTUS / DATUM TYPE /
     CONTEXT / REDEEMER lines) are unknown lines on the legacy scanner, so a
     record source would otherwise die with a generic scanner error instead
     of the record route's located diagnostics. Sources that spell neither
     route are untouched. *)
  if is_record_candidate src then
    match parse_record_program src with
    | Error (msg, line) -> Some (error_outcome ?line ~code:"ABAS-SC-RECORD" msg)
    | Ok program ->
        let residual_mode =
          match residual_mode with
          | Some m -> m
          | None -> mode_of_src src
        in
        Some (compile_record_program ~residual_mode program)
  else
  match parse_legs src with
  | Not_residual -> None
  | Residual_error (msg, line) -> Some (error_outcome ?line msg)
  | Residual legs ->
      let residual_mode =
        match residual_mode with Some m -> m | None -> mode_of_src src
      in
      Some (compile_legs ~residual_mode legs)
  | Residual_count count ->
      let residual_mode =
        match residual_mode with Some m -> m | None -> mode_of_src src
      in
      Some (compile_count ~residual_mode count)
  | Residual_mint mint ->
      let residual_mode =
        match residual_mode with Some m -> m | None -> mode_of_src src
      in
      Some (compile_mint ~residual_mode mint)
