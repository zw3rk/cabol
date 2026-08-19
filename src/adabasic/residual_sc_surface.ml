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
    field at the wrong element kind, is a located error. *)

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
let error_outcome ?line ?(filename = "") msg =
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
        Cabol_backend.Diagnostic.error ~code:"ABAS-RESIDUAL-SC" ~message:msg
          ?primary ~language_id:"adabasic"
          ~origin:Cabol_backend.Diagnostic.Parser ();
      ];
  }

let try_compile ?residual_mode (src : string) =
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
