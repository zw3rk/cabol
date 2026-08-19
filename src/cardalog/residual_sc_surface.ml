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
      (fun (_, line) -> is_residual_goal line || is_tx_candidate line)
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
  List.iter
    (fun (lineno, line) ->
      if !err = None then err_line := Some lineno;
      if !err = None then
        let low = String.lowercase_ascii line in
        if is_residual_goal line
        then has_residual_sc_goal := true
        else if String.starts_with ~prefix:"mints_exactly_one" low then (
          hit := true;
          if !legs <> [] then err := Some (mint_mix ())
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
                if !legs <> [] then err := Some (mint_mix ())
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
        else if String.trim low = "tx_lower_bound(datum_deadline)." then (
          hit := true;
          if !mint_seen then err := Some (mint_mix ())
          else if !has_validity then
            err := Some "residual SC surface: duplicate tx_lower_bound facts"
          else (
            has_validity := true;
            legs := Valid_from_datum :: !legs))
        else if String.trim low = "always_accept." then (
          hit := true;
          if !mint_seen then err := Some (mint_mix ())
          else legs := Always_accept :: !legs)
        else if String.starts_with ~prefix:"tx_redeemer_sha256(" low then (
          match statement_body line with
          | None -> err := Some "residual SC surface: malformed tx_redeemer_sha256"
          | Some line_s -> (
              try
                hit := true;
                if !mint_seen then err := Some (mint_mix ())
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
                let pkh =
                  strip_q (String.trim (String.sub line_s (i + 1) (j - i - 1)))
                in
                if !mint_seen then err := Some (mint_mix ())
                else legs := Signer pkh :: !legs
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
                        if !has_paid then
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
  match !err with
  | Some msg -> Residual_error (msg, !err_line)
  | None ->
      (* D012: require residual_sc goal for residual SC product route. *)
      (* Minting facts satisfy the residual goal on their own: they carry no
         tx_* legs, but they are still a residual SC program. *)
      if List.mem Always_accept !legs && !has_residual_sc_goal then
        Residual (List.rev !legs)
      else if !mint_seen && !has_residual_sc_goal then
        Residual_mint { mint_one = !mint_one; authority = !authority }
      else if !hit && !legs <> [] && !has_residual_sc_goal then
        Residual (List.rev !legs)
      else if !hit && !legs <> [] then
        (* Fall through to normal CardaLog surface (Not residual special route). *)
        Not_residual
      else if !has_residual_sc_goal && !legs = [] then
        Residual_error
          ( "residual SC surface: :- residual_sc. but no tx_* or minting facts",
            None )
      else Not_residual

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
  if List.exists (function Valid _ | Paid _ -> true | _ -> false) legs then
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
  if List.exists (function Paid _ -> true | _ -> false) legs then
    fail "tx_lower_bound(datum_deadline) composes with tx_signed_by only; tx_paid_to is not yet wired to this route";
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

let compile_legs ?(residual_mode = Arts.Residual) (legs : leg list) =
  if List.mem Valid_from_datum legs then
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
