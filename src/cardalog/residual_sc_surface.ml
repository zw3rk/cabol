(** W8/W11: CardaLog residual SC surface → Residual_sc_pred.

      tx_signed_by(ben).
      tx_lower_bound(1000).
      tx_paid_to(ben, 40).
      :- residual_sc.

    Wave 11 (D012): residual SC route requires [:- residual_sc.] goal.
    Multi tx_signed_by → residual And. Unknown non-comment lines → error. *)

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

type parse_result =
  | Not_residual
  | Residual of leg list
  | Residual_count of signer_count
  | Residual_mint of mint_facts
  (* C7: [datum(...)] declaration, its legs, and the declaration's line (the
     legs' fragment sites hang off the declaration site). *)
  | Residual_datum of datum_field list * leg list * int
  | Residual_error of string * int option
      (** Message plus the 1-based source line it is about, when the failure
          is about a particular line. *)

let decode_hex (value : string) : bytes option =
  let n = String.length value in
  if n = 0 || n mod 2 <> 0 then None
  else
    try
      Some
        (Bytes.init (n / 2) (fun index ->
             Char.chr (int_of_string ("0x" ^ String.sub value (index * 2) 2))))
    with _ -> None

let strip_q s =
  let n = String.length s in
  if n >= 2 && s.[0] = '"' && s.[n - 1] = '"' then String.sub s 1 (n - 2)
  else s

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

let parse_signer_count_fact line =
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
                        (function Ok signer -> signer | Error _ -> assert false)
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
                    else if duplicate_strings authorized then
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
          (match parse_signer_count_fact line with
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
  | None, Some _, false ->
      Residual_error
        ("residual SC surface: tx_signer_count requires :- residual_sc.", None)
  | None, Some fact, true -> Residual_count fact

let parse_legs (src : string) : parse_result =
  (* Numbered so a rejection can name a line; comment and blank filtering
     makes list position meaningless as a location. *)
  let lines =
    src |> String.split_on_char '\n'
    |> List.mapi (fun index text -> (index + 1, String.trim text))
    |> List.filter (fun (_, s) ->
           s <> ""
           && not (String.length s > 0 && (s.[0] = '%' || s.[0] = '#')))
  in
  let has_residual_intent =
    List.exists
      (fun (_, line) ->
        is_residual_goal line || is_tx_candidate line
        || starts_with_ci line "datum(")
      lines
  in
  if not has_residual_intent then Not_residual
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
  let statement_body line =
    let s = String.trim line in
    let n = String.length s in
    if n = 0 || s.[n - 1] <> '.' then None
    else
      let body = String.trim (String.sub s 0 (n - 1)) in
      if body = "" || body.[String.length body - 1] <> ')' then None
      else Some body
  in
  (* C7 datum declaration: [datum(label(Var)::kind, ...).] Fields are
     positional — the first declared field is datum field 0 — and the kind
     annotation selects the on-chain decode. The same eight-field ceiling the
     other bounded walks use. *)
  let datum_field_bound = 8 in
  let parse_datum_fact line =
    let module F = Cabol_backend.Residual_sc_fragment in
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
            let parse_spec spec =
              match String.index_opt spec '(' with
              | None ->
                  Error
                    "residual SC surface: datum field must be label(Variable)::kind"
              | Some open_pos -> (
                  match String.index_from_opt spec (open_pos + 1) ')' with
                  | None ->
                      Error
                        "residual SC surface: datum field must be \
                         label(Variable)::kind"
                  | Some close_pos ->
                      let label = String.trim (String.sub spec 0 open_pos) in
                      let var =
                        String.trim
                          (String.sub spec (open_pos + 1)
                             (close_pos - open_pos - 1))
                      in
                      let rest =
                        String.trim
                          (String.sub spec (close_pos + 1)
                             (String.length spec - close_pos - 1))
                      in
                      let annotation =
                        if
                          String.length rest >= 2
                          && String.sub rest 0 2 = "::"
                        then
                          Some
                            (String.trim
                               (String.sub rest 2 (String.length rest - 2)))
                        else None
                      in
                      match annotation with
                      | None ->
                          Error
                            "residual SC surface: datum field needs a ::bytes \
                             or ::int annotation"
                      | Some kind ->
                          if not (is_datum_label_token label) then
                            Error
                              (Printf.sprintf
                                 "residual SC surface: datum field label %S \
                                  must be a lowercase name"
                                 label)
                          else if
                            is_reserved_signer_token label
                            || is_signer_operator label
                            || is_signer_structural label
                          then
                            Error
                              (Printf.sprintf
                                 "residual SC surface: datum field label %S is \
                                  reserved"
                                 label)
                          else if not (is_datum_var_token var) then
                            Error
                              (Printf.sprintf
                                 "residual SC surface: datum field %S must \
                                  bind an uppercase variable, found %S"
                                 label var)
                          else if is_reserved_signer_token var then
                            Error
                              (Printf.sprintf
                                 "residual SC surface: datum variable %S is \
                                  reserved"
                                 var)
                          else
                            match String.lowercase_ascii kind with
                            | "bytes" ->
                                Ok
                                  { field_label = label; field_var = var;
                                    field_kind = F.Datum_bytes }
                            | "int" ->
                                Ok
                                  { field_label = label; field_var = var;
                                    field_kind = F.Datum_int }
                            | _ ->
                                Error
                                  (Printf.sprintf
                                     "residual SC surface: datum field %S \
                                      must be annotated ::bytes or ::int, \
                                      found ::%S"
                                     label kind))
            in
            let parsed = List.map parse_spec specs in
            (match List.find_map (function Error m -> Some m | Ok _ -> None) parsed with
             | Some msg -> Error msg
             | None ->
                 let fields =
                   List.map
                     (function Ok f -> f | Error _ -> assert false)
                     parsed
                 in
                 let labels = List.map (fun f -> f.field_label) fields in
                 let vars = List.map (fun f -> f.field_var) fields in
                 if duplicate_strings labels then
                   malformed "duplicate datum field labels are not allowed"
                 else if duplicate_strings vars then
                   malformed "duplicate datum variables are not allowed"
                 else if List.length fields > datum_field_bound then
                   malformed
                     (Printf.sprintf
                        "datum(...) binds at most %d fields" datum_field_bound)
                 else Ok fields)
        with _ -> malformed "malformed datum declaration")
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
                      | Some value when value >= 0 && tx_id <> "" ->
                          mint_seen := true;
                          authority := Some (tx_id, value)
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
              with _ ->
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
        else if String.trim low = "always_accept." then (
          hit := true;
          if !mint_seen then err := Some (mint_mix ())
          else if !datum_seen then err := Some (datum_mix "always_accept")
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
              with _ ->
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
              with _ ->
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
              with _ ->
                err := Some "residual SC surface: malformed tx_signed_by"))
        else if String.starts_with ~prefix:"tx_lower_bound(" low then (
          match statement_body line with
          | None -> err := Some "residual SC surface: malformed tx_lower_bound"
          | Some line_s -> (
              try
                let i = String.index line_s '(' in
                let j = String.rindex line_s ')' in
                let n = String.trim (String.sub line_s (i + 1) (j - i - 1)) in
                if quote_count n = 0 && is_datum_var_token n then (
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
                  | Some d ->
                      if !has_validity then
                        err :=
                          Some
                            "residual SC surface: duplicate tx_lower_bound facts \
                             are not allowed"
                      else (
                        hit := true;
                        has_validity := true;
                        legs := Valid d :: !legs)
                  | None ->
                      err :=
                        Some
                          (Printf.sprintf
                             "residual SC surface: invalid tx_lower_bound %S" n)
              with _ ->
                err := Some "residual SC surface: malformed tx_lower_bound"))
        else if String.starts_with ~prefix:"tx_paid_to(" low then (
          match statement_body line with
          | None -> err := Some "residual SC surface: malformed tx_paid_to"
          | Some line_s -> (
              try
                let i = String.index line_s '(' in
                let j = String.rindex line_s ')' in
                let inner = String.sub line_s (i + 1) (j - i - 1) in
                match String.split_on_char ',' inner with
                | [ a; n ] -> (
                    match int_of_string_opt (String.trim n) with
                    | Some need ->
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
                    | None ->
                        err :=
                          Some
                            (Printf.sprintf
                               "residual SC surface: invalid tx_paid_to need %S" n))
                | _ -> err := Some "residual SC surface: malformed tx_paid_to"
              with _ -> err := Some "residual SC surface: malformed tx_paid_to"))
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
        (* D012: require residual_sc goal for residual SC product route. *)
        (* Minting facts satisfy the residual goal on their own: they carry no
           tx_* legs, but they are still a residual SC program. *)
        if List.mem Always_accept !legs && !has_residual_sc_goal then
          Residual (List.rev !legs)
        else if !mint_seen && !has_residual_sc_goal then
          Residual_mint { mint_one = !mint_one; authority = !authority }
        else if !hit && (!legs <> [] || !datum_seen) && !has_residual_sc_goal
        then (
          (* A datum(...) declaration may stand alone: it still gates the
             Spending purpose and the datum shape, accepting a well-formed
             spending context with no further demand. [!datum_fields] is
             assigned once, in declaration order — field 0 is the first
             declared field — so no rev here. *)
          if !datum_seen then
            Residual_datum (!datum_fields, List.rev !legs, !datum_line)
          else Residual (List.rev !legs))
        else if !hit && (!legs <> [] || !datum_seen) then
          (* Fall through to normal CardaLog surface (Not residual special route). *)
          Not_residual
        else if !has_residual_sc_goal && !legs = [] && not !datum_seen then
          Residual_error
            ( "residual SC surface: :- residual_sc. but no tx_* or minting facts",
              None )
        else Not_residual)

(** FC02: exact redeemer message conjoined with the signer facts. *)
let compile_redeemer ?(residual_mode = Arts.Residual) (legs : leg list) =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let fail m = invalid_arg ("cardalog residual SC redeemer: " ^ m) in
  let loc line =
    { Cabol_common.Ast.filename = "cardalog-residual-sc.clog";
      line_start = line; line_end = line; col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function Ok v -> v | Error e -> fail (Fragment.error_message e) in
  if
    List.exists
      (function
        | Valid _ | Paid _ | Signer_bound _ | Valid_bound _ | Valid_from_datum ->
            true
        | _ -> false)
      legs
  then
    fail
      "tx_redeemer_message composes with tx_signed_by only; tx_lower_bound and \
       tx_paid_to are not yet wired to this route";
  let scope = get (Fragment.scope "cardalog-fc02-redeemer") in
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
                   ~reject:"cardalog: required signer is absent" ~success:acc),
              i + 1 )
        | _ -> (acc, i))
      (inner, 0) legs
    |> fst
  in
  let inner = with_signers success in
  let fragment =
    match
      (List.find_map (function Redeemer_message m -> Some m | _ -> None) legs,
       List.find_map (function Redeemer_sha256 h -> Some h | _ -> None) legs)
    with
    | Some _, Some _ ->
        fail "tx_redeemer_message and tx_redeemer_sha256 cannot be combined"
    | None, Some hex ->
        let digest =
          match decode_hex hex with
          | Some v -> v
          | None -> fail "tx_redeemer_sha256 digest is not valid hex"
        in
        get
          (Fragment.redeemer_hash_is ~scope ~context_var:"ctx" ~digest
             ~site:(site "fc06-hashlock" 1)
             ~reject:"cardalog: preimage does not open the hashlock"
             ~success:inner)
    | None, None -> inner
    | Some message, None ->
        get
          (Fragment.redeemer_message_is ~scope ~context_var:"ctx"
             ~message:(Bytes.of_string message) ~site:(site "fc02-redeemer" 1)
             ~reject:"cardalog: redeemer message does not match" ~success:inner)
  in
  let program =
    Cabol_backend.Cps_builder.program ~name:"cardalog-fc02-redeemer"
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
  Cabol_backend.Compile.compile_from_cps config input

(** W10-D008: deadline projected from the Spending datum, conjoined with the
    signer legs. *)
let compile_datum_deadline ?(residual_mode = Arts.Residual) (legs : leg list) =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let fail m = invalid_arg ("cardalog residual SC datum deadline: " ^ m) in
  let loc line =
    { Cabol_common.Ast.filename = "cardalog-residual-sc";
      line_start = line; line_end = line; col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function Ok v -> v | Error e -> fail (Fragment.error_message e) in
  if
    List.exists
      (function
        | Paid _ | Signer_bound _ | Valid_bound _ -> true
        | _ -> false)
      legs
  then
    fail
      "tx_lower_bound(datum_deadline) composes with tx_signed_by only; tx_paid_to is not yet wired to this route";
  let scope = get (Fragment.scope "cardalog-fc01-datum-deadline") in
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
                   ~reject:"cardalog: required signer is absent" ~success:acc),
              i + 1 )
        | _ -> (acc, i))
      (inner, 0) legs
    |> fst
  in
  let fragment =
    get
      (Fragment.validity_lower_at_least_datum_deadline ~scope ~context_var:"ctx"
         ~site:(site "fc01-datum-deadline" 1)
         ~reject:"cardalog: validity lower bound is before the datum deadline"
         ~success:(with_signers success))
  in
  let program =
    Cabol_backend.Cps_builder.program ~name:"cardalog-fc01-datum-deadline"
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
  Cabol_backend.Compile.compile_from_cps config input

(** C7: [datum(...)] binding. Every declared field is projected from the
    spending datum and decoded on chain, outermost first, and the legs read
    their operands from the bound variables instead of source literals. One
    compiled artifact therefore serves every agreement: the beneficiary and
    the deadline live in the datum, and changing them changes the decision
    without recompiling. [line] is the declaration's source line; the field
    sites hang off it. *)
let compile_datum_bound ?(residual_mode = Arts.Residual)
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
            (Fragment.validity_starts_at_or_after_bound ~scope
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
                (Fragment.validity_starts_at_or_after ~scope ~context_var:"ctx"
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
              (Fragment.signer_present ~scope ~context_var:"ctx"
                 ~pkh:(Bytes.of_string pkh)
                 ~site:(site "datum-signer" line)
                 ~reject:"cardalog: required signer is absent" ~success:acc)
        | Signer_bound var ->
            let binder, field = lookup var in
            get
              (Fragment.signer_present_bound ~scope ~context_var:"ctx"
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
  Cabol_backend.Compile.compile_from_cps config input

let compile_legs ?(residual_mode = Arts.Residual) (legs : leg list) =
  if
    List.exists
      (function Signer_bound _ | Valid_bound _ -> true | _ -> false)
      legs
  then
    invalid_arg
      "cardalog residual SC: datum variables require a datum(...) declaration"
  else if List.mem Valid_from_datum legs then
    compile_datum_deadline ~residual_mode legs
  else if List.mem Always_accept legs then
    if List.exists (function Always_accept -> false | _ -> true) legs then
      invalid_arg
        "cardalog residual SC: always_accept states no condition and cannot be \
         combined with other facts"
    else R.compile_accept_all ~residual_mode ()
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

let compile_signer_count ?(residual_mode = Arts.Residual)
    ({ threshold; authorized } : signer_count) =
  R.compile_signer_count_ge ~residual_mode ~authorized ~threshold ()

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
        Cabol_backend.Diagnostic.error ~code:"CLOG-RESIDUAL-SC" ~message:msg
          ?primary ~language_id:"cardalog"
          ~origin:Cabol_backend.Diagnostic.Parser ();
      ];
  }

(** FC04 bound: the same eight-element ceiling the other bounded walks use. *)
let mint_bound = 8

(** Compile the FC04 minting facts into one residual; the facts compose through
    the fragment success continuation and the purpose gate excludes Spending. *)
let compile_mint ?(residual_mode = Arts.Residual)
    ({ mint_one; authority } : mint_facts) =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let fail message = invalid_arg ("cardalog residual SC minting: " ^ message) in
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
  let scope = get (Fragment.scope "cardalog-fc04-mint") in
  let success = get (Fragment.unit_success ~scope ~site:(site "fc04-accept" 1)) in
  let with_mint inner =
    if not mint_one then inner
    else
      get
        (Fragment.minting_exactly_one_token ~scope ~context_var:"ctx"
           ~max_policies:mint_bound ~site:(site "fc04-mint-one" 2)
           ~reject:"cardalog: policy must mint exactly one token" ~success:inner)
  in
  let with_authority inner =
    match authority with
    | None -> inner
    | Some (tx_id, index) ->
        get
          (Fragment.minting_authority_input_spent ~scope ~context_var:"ctx"
             ~tx_id:(Bytes.of_string tx_id) ~index ~max_inputs:mint_bound
             ~site:(site "fc04-authority" 3)
             ~reject:"cardalog: authority reference must be spent exactly once"
             ~success:inner)
  in
  let fragment = with_authority (with_mint success) in
  let program =
    Cabol_backend.Cps_builder.program ~name:"cardalog-fc04-mint"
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
      purpose = Some Cabol_kernel.Script_context.Minting;
      source_map_locs = None }
  in
  Cabol_backend.Compile.compile_from_cps config input

let try_compile ?residual_mode (src : string) =
  match parse_legs src with
  | Not_residual -> None
  | Residual_error (msg, line) -> Some (error_outcome ?line msg)
  | Residual legs ->
      let residual_mode =
        match residual_mode with Some m -> m | None -> mode_of_src src
      in
      Some (compile_legs ~residual_mode legs)
  | Residual_count fact ->
      let residual_mode =
        match residual_mode with Some m -> m | None -> mode_of_src src
      in
      Some (compile_signer_count ~residual_mode fact)
  | Residual_mint mint ->
      let residual_mode =
        match residual_mode with Some m -> m | None -> mode_of_src src
      in
      Some (compile_mint ~residual_mode mint)
  | Residual_datum (fields, legs, line) ->
      let residual_mode =
        match residual_mode with Some m -> m | None -> mode_of_src src
      in
      Some (compile_datum_bound ~residual_mode ~fields ~line legs)
