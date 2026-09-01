(** Test-only W8/W11 PasCard residual SC surface → Residual_sc_pred.

    Residual-SC-only programs (line surface; not full Menhir):

      program Name
      require-tx-signed-by <pkh>   (* may repeat — And of all *)
      require-tx-signer-count <threshold> <authorized-pkh>...
      require-tx-lower-bound <deadline>
      require-tx-value-paid-to <addr> <need>
      accept

    Wave 11 integrity (D009–D011):
    - unknown non-comment lines → hard error (not silent ignore)
    - reject → hard error on residual SC route
    - malformed ints → hard error
    - multi signer → residual And (not find_map collapse)

    The line-DSL CORE — hex decoding, the [MODE] directive, the mint/purity
    guards, and the fragment plumbing of the shared compile routes — lives
    in [Cabol_backend.Residual_line_dsl], shared with the AdaBasic and
    CardaLog forks (adversarial review S5). This file is the PasCard
    dialect: its grammar, its keyword spellings, and thin wrappers.

    2026-08-21 (review S2/S4/S6):
    - the honesty stamp is selected by a parsed [MODE RESIDUAL] /
      [MODE FIXTURE-RESIDUAL] directive, never by comment text;
    - a minting leg mixed with a spending leg is a located refusal naming
      both requirements — the residual route refuses exactly what the
      structured lower refuses, so no requirement is ever silently dropped;
    - unsupported combinations come back as located diagnostics, never as
      escaping [Invalid_argument]. *)

module R = Cabol_backend.Residual_sc_pred
module Arts = Cabol_backend.Backend_artifacts
module Dsl = Cabol_backend.Residual_line_dsl

type leg =
  | Signer of string
  | Signer_count of int * string list
  | Valid of int
  | Paid of string * int
  (* FC04 one-shot minting. These claim the Minting purpose, so they cannot
     share a program with the Spending legs above. *)
  | Mint_one
  | Authority of string * int
  (* FC02: exact redeemer message bytes. *)
  | Redeemer_message of string
  (* FC06: frozen sha256 hashlock, hex-encoded in source. *)
  | Redeemer_sha256 of string
  (* W10-D007: FC00 as a genuine unit residual, not the host accept path. *)
  | Always_accept
  (* W10-D008: deadline projected from the Spending datum. *)
  | Valid_from_datum

type parse_result =
  | Not_residual
  | Residual of Dsl.mode_directive option * leg list
  | Residual_error of string * int option
      (** Message plus the 1-based source line it is about, when the failure
          is about a particular line. Whole-program failures ("no accept
          line") legitimately have none. *)

(* The PasCard dialect's spelling of each leg class, for the shared purity
   messages. *)
let pascard_fe : Dsl.fe =
  {
    Dsl.fe_id = "pascard";
    fe_language_version = "0.1.0-rc1";
    fe_diag_code = "PC-RESIDUAL-SC";
    fe_filename = "pascard-residual-sc.pascard";
    fe_leg_name =
      (function
        | Dsl.Leg_signer -> "require-tx-signed-by"
        | Dsl.Leg_valid -> "require-tx-lower-bound"
        | Dsl.Leg_paid -> "require-tx-value-paid-to"
        | Dsl.Leg_count -> "require-tx-signer-count"
        | Dsl.Leg_mint -> "require-mints-one/require-authority"
        | Dsl.Leg_redeemer -> "require-tx-redeemer-message/require-tx-redeemer-sha256"
        | Dsl.Leg_always_accept -> "require-always-accept"
        | Dsl.Leg_datum_deadline -> "require-tx-lower-bound datum-deadline"
        | Dsl.Leg_datum_bound -> "datum-bound requirements");
  }

let strip_q = Dsl.strip_q_any
let decode_hex = Dsl.decode_hex

let reserved_tokens =
  [
    "program";
    "params";
    "purpose";
    "redeemer";
    "schema";
    "type";
    "enum";
    "variant";
    "record";
    "accept";
    "reject";
    "let";
    "function";
    "end-function";
    "call";
    "add";
    "require-eq";
    "require-ne";
    "require-lt";
    "require-le";
    "require-gt";
    "require-ge";
    "require-between";
    "require-true";
    "require-false";
    "require-schema-lock";
    "if-true-accept";
    "if-eq-accept";
    "if-ne-accept";
    "if-gt-accept";
    "if-ge-accept";
    "if-eq";
    "if-ne";
    "if-lt";
    "if-le";
    "if-gt";
    "if-ge";
    "else";
    "end-if";
    "case";
    "when";
    "otherwise";
    "end-case";
    "begin";
    "end";
    "var";
    "integer";
    "boolean";
    "lovelace-leq";
    "require-value-leq";
    "bound";
    "require-len";
    "list";
    "threshold";
    "of";
    "and";
    "spending";
    "minting";
    "rewarding";
    "certifying";
    "voting";
    "proposing";
    "unit";
    "true";
    "false";
    "opaque";
    "require-tx-signed-by";
    "require-tx-signer-count";
    "require-tx-lower-bound";
    "require-tx-value-paid-to";
    "require-mints-one";
    "require-authority";
    "require-tx-redeemer-message";
    "require-tx-redeemer-sha256";
    "require-always-accept";
    "mode";
  ]

let operator_tokens =
  [
    "=";
    "<>";
    "<";
    ">";
    "<=";
    ">=";
    ":=";
    "+";
    "-";
    "*";
    "/";
    "==";
    "(";
    ")";
    "[";
    "]";
    "{";
    "}";
    ",";
    ";";
    ":";
    ".";
  ]

let validate_authorized_token token =
  let contains_quote s = String.contains s '"' || String.contains s '\'' in
  let properly_quoted s =
    let n = String.length s in
    if n < 2 then false
    else
      let quote = s.[0] in
      let matching_end = (quote = '"' || quote = '\'') && s.[n - 1] = quote in
      if not matching_end then false
      else
        let rec no_inner_quote i =
          if i >= n - 1 then true
          else if s.[i] = '"' || s.[i] = '\'' then false
          else no_inner_quote (i + 1)
        in
        no_inner_quote 1
  in
  if contains_quote token && not (properly_quoted token) then
    Some
      (Printf.sprintf
         "residual SC surface: malformed quoting in authorized PKH token %S"
         token)
  else
    let normalized = strip_q token |> String.lowercase_ascii in
    if List.mem normalized reserved_tokens then
      Some
        (Printf.sprintf
           "residual SC surface: reserved structural token %S cannot be an \
            authorized PKH"
           token)
    else if List.mem normalized operator_tokens then
      Some
        (Printf.sprintf
           "residual SC surface: operator token %S cannot be an authorized PKH"
           token)
    else None

let is_comment s =
  let t = String.trim s in
  t = ""
  || (String.length t > 0 && t.[0] = '#')
  || String.starts_with ~prefix:"//" t

(** Remove the block-comment forms understood by the normal lexer before the
    line-oriented compatibility parser classifies residual clauses. Keeping
    newlines preserves its line structure. Quoted compatibility tokens have
    no escape syntax; a matching quote terminates them, and comment delimiters
    inside them are copied as data. *)
let strip_block_comments (src : string) : (string, string) result =
  let len = String.length src in
  let out = Buffer.create len in
  let rec normal i =
    if i >= len then Ok (Buffer.contents out)
    else if i + 1 < len && src.[i] = '(' && src.[i + 1] = '*' then (
      Buffer.add_char out ' ';
      paren (i + 2))
    else if src.[i] = '{' then (
      Buffer.add_char out ' ';
      brace (i + 1))
    else if src.[i] = '"' || src.[i] = '\'' then (
      Buffer.add_char out src.[i];
      quoted src.[i] (i + 1))
    else if src.[i] = '#'
            || (i + 1 < len && src.[i] = '/' && src.[i + 1] = '/')
    then (
      Buffer.add_char out src.[i];
      line_comment (i + 1))
    else (
      Buffer.add_char out src.[i];
      normal (i + 1))
  and quoted quote i =
    if i >= len then Ok (Buffer.contents out)
    else (
      Buffer.add_char out src.[i];
      if src.[i] = quote then normal (i + 1) else quoted quote (i + 1))
  and line_comment i =
    if i >= len then Ok (Buffer.contents out)
    else (
      Buffer.add_char out src.[i];
      if src.[i] = '\n' then normal (i + 1) else line_comment (i + 1))
  and paren i =
    if i >= len then
      Error "residual SC surface: unterminated (* block comment"
    else if i + 1 < len && src.[i] = '*' && src.[i + 1] = ')' then
      normal (i + 2)
    else (
      if src.[i] = '\n' then Buffer.add_char out '\n';
      paren (i + 1))
  and brace i =
    if i >= len then
      Error "residual SC surface: unterminated { block comment"
    else if src.[i] = '}' then normal (i + 1)
    else (
      if src.[i] = '\n' then Buffer.add_char out '\n';
      brace (i + 1))
  in
  normal 0

let split_words s =
  let len = String.length s in
  let is_space c = Char.code c <= Char.code ' ' in
  let rec skip i =
    if i < len && is_space s.[i] then skip (i + 1) else i
  in
  let rec take i =
    if i < len && not (is_space s.[i]) then take (i + 1) else i
  in
  let rec loop i acc =
    let start = skip i in
    if start >= len then List.rev acc
    else
      let stop = take start in
      loop stop (String.sub s start (stop - start) :: acc)
  in
  loop 0 []

let first_duplicate xs =
  let rec loop seen = function
    | [] -> None
    | x :: rest ->
        if List.mem x seen then Some x else loop (x :: seen) rest
  in
  loop [] xs

(** The PasCard spelling of a MODE line: [MODE <argument>], two or more
    whitespace-separated tokens whose first is [mode] case-insensitively.
    Everything after the keyword is handed to the shared validator, so
    [MODE] alone and [MODE nonsense] are located errors rather than silently
    ignored lines. *)
let mode_argument (text : string) : string option =
  match split_words text with
  | [] -> None
  | keyword :: _ ->
      if String.equal (String.lowercase_ascii keyword) "mode" then
        Some (String.trim (String.concat " " (List.tl (split_words text))))
      else None

let is_residual_candidate line =
  let low = String.lowercase_ascii line in
  String.starts_with ~prefix:"require-tx-" low
  (* FC04 minting legs are residual SC too, though they name no tx_ field. *)
  || String.starts_with ~prefix:"require-mints-one" low
  || String.starts_with ~prefix:"require-authority" low
  || String.starts_with ~prefix:"require-tx-redeemer-message" low
  || String.starts_with ~prefix:"require-tx-redeemer-sha256" low
  || String.starts_with ~prefix:"require-always-accept" low

let is_identifier s =
  let is_alpha c =
    ('a' <= c && c <= 'z') || ('A' <= c && c <= 'Z') || c = '_'
  in
  let is_alnum c = is_alpha c || ('0' <= c && c <= '9') || c = '-' in
  let n = String.length s in
  n > 0
  && is_alpha s.[0]
  && (n = 1 || String.for_all is_alnum (String.sub s 1 (n - 1)))

let validate_signer_count ~(threshold : int) ~(authorized : string list) :
    string option =
  if threshold <= 0 then
    Some "residual SC surface: signer-count threshold must be greater than zero"
  else if authorized = [] then
    Some "residual SC surface: signer-count has no authorized PKH"
  else if List.exists (fun pkh -> String.length pkh = 0) authorized then
    Some "residual SC surface: signer-count has an empty authorized PKH"
  else
    match first_duplicate authorized with
    | Some pkh ->
        Some
          (Printf.sprintf
             "residual SC surface: duplicate authorized PKH %S in signer-count"
             pkh)
    | None when threshold > List.length authorized ->
        Some
          (Printf.sprintf
             "residual SC surface: signer-count threshold %d is greater than \
              authorized count %d"
             threshold (List.length authorized))
    | None -> None

let leg_class_of = function
  | Signer _ -> Some Dsl.Leg_signer
  | Signer_count _ -> Some Dsl.Leg_count
  | Valid _ -> Some Dsl.Leg_valid
  | Paid _ -> Some Dsl.Leg_paid
  | Mint_one | Authority _ -> Some Dsl.Leg_mint
  | Redeemer_message _ | Redeemer_sha256 _ -> Some Dsl.Leg_redeemer
  | Always_accept -> Some Dsl.Leg_always_accept
  | Valid_from_datum -> Some Dsl.Leg_datum_deadline

let parse_legs (src : string) : parse_result =
  let stripped, block_comment_error =
    match strip_block_comments src with
    | Ok stripped -> (stripped, None)
    | Error msg -> (src, Some msg)
  in
  (* Keep the 1-based source line number beside each line. Diagnostics have to
     point somewhere, and once comments are filtered out the position in this
     list is no longer the position in the file. Block-comment stripping
     preserves newlines, so these are the numbers the reader sees. *)
  let lines =
    stripped |> String.split_on_char '\n'
    |> List.mapi (fun index text -> (index + 1, String.trim text))
    |> List.filter (fun (_, text) -> not (is_comment text))
  in
  (* S4: pull the MODE directive out before the grammar runs, so a MODE line
     is a directive of this surface (parsed, at most one) rather than an
     unknown line, and no comment ever selects the stamp. *)
  let lines, directive, mode_error =
    match Dsl.scan_mode_lines ~mode_argument lines with
    | Dsl.Mode_scan_error (msg, line) ->
        (* Keep the lines: candidacy below must still see the residual
           requirements, and [err] already holds the directive's refusal so
           the grammar loop will not run. *)
        (lines, None, Some (msg, Some line))
    | Dsl.Mode_scan_ok (kept, directive) -> (kept, directive, None)
  in
  let legs = ref [] in
  let leg_lines = ref [] in
  let push leg lineno =
    legs := leg :: !legs;
    leg_lines := lineno :: !leg_lines
  in
  let residual_kw = ref false in
  let program_seen = ref false in
  let params_seen = ref false in
  let purpose_seen = ref false in
  let signer_count_seen = ref false in
  let lower_bound_seen = ref false in
  let value_paid_to_seen = ref false in
  let body_started = ref false in
  let accept_seen = ref false in
  (* An unterminated block comment is a whole-file condition: the opener's
     line is where a reader would look, but the parser only learns of it at
     EOF, so it is reported without a line rather than with a wrong one. *)
  let err = ref (Option.map (fun msg -> (msg, None)) block_comment_error) in
  if mode_error <> None && !err = None then err := mode_error;
  let residual_candidate =
    List.exists (fun (_, text) -> is_residual_candidate text) lines
  in
  List.iter
    (fun (lineno, line) ->
      if !err = None && residual_candidate then
        let low = String.lowercase_ascii line in
        let toks = split_words line in
        let first =
          match toks with [] -> None | token :: _ -> Some token
        in
        let first_is name =
          match first with
          | Some token -> String.equal (String.lowercase_ascii token) name
          | None -> false
        in
        let set_error msg =
          if !err = None then err := Some (msg, Some lineno)
        in
        let residual_body_started () =
          if !accept_seen then
            set_error
              "residual SC surface: accept must be final; residual requirement \
               appears after accept"
          else if not !program_seen then
            set_error
              "residual SC surface: program declaration must appear before \
               residual requirements"
          else (
            residual_kw := true;
            body_started := true)
        in
        if !accept_seen then
          if first_is "accept" then
            set_error
              "residual SC surface: duplicate accept line is not allowed"
          else if first_is "program" then
            set_error
              "residual SC surface: program declaration must be unique and \
               accept must be final"
          else if first_is "params" then
            set_error
              "residual SC surface: params line must appear before the residual \
               body and accept"
          else if first_is "purpose" then
            set_error
              "residual SC surface: purpose line must appear before the residual \
               body and accept"
          else if String.starts_with ~prefix:"require-tx-" low then
            set_error
              "residual SC surface: accept must follow all residual requirements"
          else if first_is "reject" then
            set_error
              "residual SC surface: REJECT is not allowed (use ACCEPT; missing \
               requirements reject on-chain)"
          else
            set_error
              (Printf.sprintf
                 "residual SC surface: accept must be the final substantive \
                  line; unexpected line %S"
                 line)
        else (
          match toks with
          | [] -> ()
          | _ when first_is "program" ->
              if !program_seen then
                set_error
                  "residual SC surface: duplicate program declaration is not \
                   allowed"
              else if !body_started then
                set_error
                  "residual SC surface: program declaration must appear before \
                   the residual body"
              else (
                match toks with
                | [ _; name ]
                  when is_identifier name
                       && not
                            (List.mem (String.lowercase_ascii name)
                               reserved_tokens) ->
                    program_seen := true
                | [ _ ] ->
                    set_error
                      "residual SC surface: program requires exactly one \
                       identifier"
                | _ ->
                    set_error
                      "residual SC surface: program requires exactly one \
                       identifier")
          | _ when first_is "params" ->
              if not !program_seen then
                set_error
                  "residual SC surface: program declaration must appear before \
                   params"
              else if !body_started then
                set_error
                  "residual SC surface: params line must appear before the \
                   residual body"
              else if !params_seen then
                set_error
                  "residual SC surface: duplicate params line is not allowed"
              else (
                match toks with
                | [ _; "ctx" ] -> params_seen := true
                | _ ->
                    set_error
                      "residual SC surface: params line must be exactly \
                       \"params ctx\"")
          | _ when first_is "purpose" ->
              if not !program_seen then
                set_error
                  "residual SC surface: program declaration must appear before \
                   purpose"
              else if !body_started then
                set_error
                  "residual SC surface: purpose line must appear before the \
                   residual body"
              else if !purpose_seen then
                set_error
                  "residual SC surface: duplicate purpose line is not allowed"
              else (
                match toks with
                | [ _; purpose ] when String.equal (String.lowercase_ascii purpose) "spending" ->
                    purpose_seen := true
                | _ ->
                    set_error
                      "residual SC surface: purpose line must be exactly \
                       \"purpose spending\"; only Spending is supported")
          | _ when first_is "accept" ->
              (match toks with
              | [ _ ] when not !program_seen ->
                  set_error
                    "residual SC surface: program declaration must appear \
                     before accept"
              | [ _ ] ->
                  accept_seen := true;
                  body_started := true
              | _ ->
                  set_error
                    "residual SC surface: accept must be a bare line with no \
                     extra tokens")
          | _ when first_is "reject" ->
              set_error
                "residual SC surface: REJECT is not allowed (use ACCEPT; \
                 missing requirements reject on-chain)"
          | [ a; d ]
            when String.lowercase_ascii a = "require-tx-lower-bound"
                 && String.lowercase_ascii d = "datum-deadline" ->
              residual_body_started ();
              if !err = None then push Valid_from_datum lineno
          | [ a ] when String.lowercase_ascii a = "require-always-accept" ->
              residual_body_started ();
              if !err = None then push Always_accept lineno
          | [ a; hex ]
            when String.lowercase_ascii a = "require-tx-redeemer-sha256" -> (
              residual_body_started ();
              if !err = None then
                let hex = strip_q hex in
                match decode_hex hex with
                | Some _ -> push (Redeemer_sha256 hex) lineno
                | None ->
                    (* Name the actual defect: "zz" is even-length but not
                       hexadecimal, and the old message claimed every bad
                       digest had odd length (adv0821 review). *)
                    let reason =
                      if String.length hex mod 2 <> 0 then "has odd length"
                      else "is not hexadecimal"
                    in
                    set_error
                      (Printf.sprintf
                         "residual SC surface: require-tx-redeemer-sha256 \
                          digest %S %s"
                         hex reason))
          | a :: rest
            when String.lowercase_ascii a = "require-tx-redeemer-message"
                 && rest <> [] -> (
              residual_body_started ();
              if !err = None then
                (* Quoted, possibly containing spaces, so rebuilt from the
                   remaining tokens rather than taken as a single one. *)
                let joined = String.trim (String.concat " " rest) in
                let n = String.length joined in
                if n >= 2
                   && ((joined.[0] = '"' && joined.[n - 1] = '"')
                      || (joined.[0] = '\'' && joined.[n - 1] = '\''))
                then push (Redeemer_message (String.sub joined 1 (n - 2))) lineno
                else
                  set_error
                    "residual SC surface: require-tx-redeemer-message expects \
                     a quoted message")
          | [ a ] when String.lowercase_ascii a = "require-mints-one" ->
              residual_body_started ();
              if !err = None then push Mint_one lineno
          | [ a; tx; index ] when String.lowercase_ascii a = "require-authority"
            -> (
              residual_body_started ();
              if !err = None then
                let tx_id = strip_q tx in
                match int_of_string_opt index with
                | Some value when value >= 0 && tx_id <> "" ->
                    push (Authority (tx_id, value)) lineno
                | _ ->
                    set_error
                      "residual SC surface: require-authority expects \
                       <tx-id> <non-negative index>")
          | a :: b :: [] when String.lowercase_ascii a = "require-tx-signed-by" ->
              residual_body_started ();
              if !err = None then
                (match validate_authorized_token b with
                | Some msg -> set_error msg
                | None -> push (Signer (strip_q b)) lineno)
          | a :: threshold_token :: authorized
            when String.lowercase_ascii a = "require-tx-signer-count" ->
              residual_body_started ();
              if !err = None then (
                if !signer_count_seen then
                  set_error
                    "residual SC surface: multiple require-tx-signer-count \
                     clauses are not allowed"
                else (
                  signer_count_seen := true;
                  match int_of_string_opt threshold_token with
                  | None ->
                      set_error
                        (Printf.sprintf
                           "residual SC surface: invalid signer-count threshold \
                            integer %S"
                           threshold_token)
                  | Some threshold -> (
                      match List.find_map validate_authorized_token authorized with
                      | Some msg -> set_error msg
                      | None ->
                          let authorized = List.map strip_q authorized in
                          match validate_signer_count ~threshold ~authorized with
                          | Some msg -> set_error msg
                          | None ->
                              push (Signer_count (threshold, authorized)) lineno)))
          | a :: [] when String.lowercase_ascii a = "require-tx-signer-count" ->
              residual_body_started ();
              if !err = None then (
                if !signer_count_seen then
                  set_error
                    "residual SC surface: multiple require-tx-signer-count \
                     clauses are not allowed"
                else (
                  signer_count_seen := true;
                  set_error
                    "residual SC surface: signer-count requires a threshold \
                     and at least one authorized PKH"))
          | a :: b :: [] when String.lowercase_ascii a = "require-tx-lower-bound"
            ->
              residual_body_started ();
              if !err = None then
                if !lower_bound_seen then
                  set_error
                    "residual SC surface: multiple lower-bound clauses \
                     (require-tx-lower-bound) are not allowed"
                else (
                  lower_bound_seen := true;
                  match int_of_string_opt b with
                  | Some n -> push (Valid n) lineno
                  | None ->
                      set_error
                        (Printf.sprintf
                           "residual SC surface: invalid lower-bound int %S" b))
          | a :: b :: c :: []
            when String.lowercase_ascii a = "require-tx-value-paid-to" ->
              residual_body_started ();
              if !err = None then
                if !value_paid_to_seen then
                  set_error
                    "residual SC surface: multiple value-paid-to clauses \
                     (require-tx-value-paid-to) are not allowed"
                else (
                  value_paid_to_seen := true;
                  match int_of_string_opt c with
                  | Some n -> push (Paid (strip_q b, n)) lineno
                  | None ->
                      set_error
                        (Printf.sprintf
                           "residual SC surface: invalid value-paid-to need %S"
                           c))
          | _ when String.starts_with ~prefix:"require-tx-" low ->
              residual_body_started ();
              if !err = None then
                set_error
                  (Printf.sprintf
                     "residual SC surface: malformed residual require %S" line)
          | _ ->
              set_error
                (Printf.sprintf
                   "residual SC surface: unknown line (not ignored): %S" line))
          )
    lines;
  if not residual_candidate then Not_residual
  else
    match !err with
    | Some (msg, line) -> Residual_error (msg, line)
    | None ->
      let numbered = List.rev (List.combine !legs !leg_lines) in
      let legs = List.map fst numbered in
      let mixed_with =
        List.find_map
          (function
            | Signer _ -> Some "require-tx-signed-by"
            | Valid _ -> Some "require-tx-lower-bound"
            | Paid _ -> Some "require-tx-value-paid-to"
            | Signer_count (_, _) -> None
            | Mint_one -> Some "require-mints-one"
            | Authority (_, _) -> Some "require-authority"
            | Redeemer_message _ -> Some "require-tx-redeemer-message"
            | Redeemer_sha256 _ -> Some "require-tx-redeemer-sha256"
            | Always_accept -> Some "require-always-accept"
            | Valid_from_datum -> Some "require-tx-lower-bound")
          legs
      in
      (* S2: a minting leg mixed with anything else is refused HERE, naming
         both requirements and pointing at the line of the requirement that
         would otherwise be silently dropped. The structured lower has always
         refused this mix; the residual route must refuse exactly the same
         programs, never drop a requirement. *)
      let mint_mix () =
        let has_mint =
          List.exists (function Mint_one | Authority _ -> true | _ -> false) legs
        in
        if not has_mint then None
        else
          let offending =
            List.find_opt
              (fun (leg, _) ->
                 match leg with
                 | Mint_one | Authority _ | Signer_count _ -> false
                 | _ -> true)
              numbered
          in
          match offending with
          | None -> None
          | Some (leg, line) ->
              let class_of =
                match leg_class_of leg with
                | Some (Dsl.Leg_mint | Dsl.Leg_count) -> Dsl.Leg_signer
                | Some other -> other
                | None -> Dsl.Leg_signer
              in
              Some
                ( Dsl.mint_mix_message pascard_fe ~offending:class_of,
                  Some line )
      in
      (* S6: an always-accept leg states no condition; the old route let it
         reach the compiler and crashed there. Refuse here, at the leg that
         cannot keep company. *)
      let always_mix () =
        if not (List.mem Always_accept legs) then None
        else
          let other =
            List.find_opt
              (fun (leg, _) ->
                 match leg with Always_accept | Signer_count _ -> false | _ -> true)
              numbered
          in
          match other with
          | None -> None
          | Some (_, line) ->
              Some (Dsl.always_accept_mix_message pascard_fe, Some line)
      in
        if not !program_seen then
          Residual_error
            ( "residual SC surface: program declaration is required exactly \
               once",
              None )
        else if not !accept_seen then
          Residual_error
            ( "residual SC surface: exactly one bare accept line is required \
               after all residual requirements",
              None )
        else if
          List.exists (function Signer_count (_, _) -> true | _ -> false) legs
        then
          match mixed_with with
          | Some keyword ->
              Residual_error
                ( Printf.sprintf
                    "residual SC surface: require-tx-signer-count cannot be \
                     mixed with %s"
                    keyword,
                  None )
          | None -> Residual (directive, legs)
        else
          match mint_mix () with
          | Some (msg, line) -> Residual_error (msg, line)
          | None ->
              (match always_mix () with
               | Some (msg, line) -> Residual_error (msg, line)
               | None ->
                   if !residual_kw && legs <> [] then Residual (directive, legs)
                   else if !residual_kw && legs = [] then
                     Residual_error
                       ("residual SC surface: residual keywords but no valid legs", None)
                   else Not_residual)

(** Compile the FC04 minting legs into one residual; they compose through the
    fragment success continuation and the purpose gate excludes Spending.
    No author MAX: the mint Value / input list is walked until null. *)
let compile_mint ?(residual_mode = Arts.Residual) (legs : leg list) :
    Cabol_backend.Compile.compile_outcome =
  (* Nothing may be dropped on the way here: the parse refuses every mint
     mix, and the wrapper re-checks so a future grammar change cannot bring
     a dropped requirement back silently (S2). *)
  match
    List.find_opt (function Mint_one | Authority _ -> false | _ -> true) legs
  with
  | Some leg ->
      let class_of =
        match leg_class_of leg with
        | Some c -> c
        | None -> Dsl.Leg_signer
      in
      Dsl.error_outcome ~code:"PC-RESIDUAL-SC" ~language_id:"pascard"
        (Dsl.mint_mix_message pascard_fe ~offending:class_of)
  | None ->
      let mint_one = List.mem Mint_one legs in
      let authority =
        List.find_map (function Authority (tx, ix) -> Some (tx, ix) | _ -> None) legs
      in
      Dsl.compile_mint_route pascard_fe ~residual_mode ~mint_one ~authority ()

(** FC02: exact redeemer message conjoined with the signer legs. *)
let compile_redeemer ?(residual_mode = Arts.Residual) (legs : leg list) :
    Cabol_backend.Compile.compile_outcome =
  if
    List.exists
      (function Valid _ | Paid _ | Signer_count (_, _) -> true | _ -> false)
      legs
  then
    Dsl.error_outcome ~code:"PC-RESIDUAL-SC" ~language_id:"pascard"
      "require-tx-redeemer-message composes with require-tx-signed-by only; \
       lower-bound, value-paid-to, and signer-count are not yet wired to this \
       route"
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
        Dsl.error_outcome ~code:"PC-RESIDUAL-SC" ~language_id:"pascard"
          "require-tx-redeemer-message and require-tx-redeemer-sha256 cannot \
           be combined"
    | _, Some hex -> (
        match decode_hex hex with
        | Some digest ->
            Dsl.compile_redeemer_route pascard_fe ~residual_mode ~signers
              ~digest ()
        | None ->
            Dsl.error_outcome ~code:"PC-RESIDUAL-SC" ~language_id:"pascard"
              "require-tx-redeemer-sha256 digest is not valid hex")
    | Some message, None ->
        Dsl.compile_redeemer_route pascard_fe ~residual_mode ~signers ~message ()
    | None, None ->
        (* Unreachable today — the parse only builds a redeemer leg when a
           redeemer keyword is present — but refusing beats crashing. *)
        Dsl.error_outcome ~code:"PC-RESIDUAL-SC" ~language_id:"pascard"
          "require-tx-redeemer-message composes with require-tx-signed-by only"

(** W10-D008: deadline projected from the Spending datum, conjoined with the
    signer legs. *)
let compile_datum_deadline ?(residual_mode = Arts.Residual) (legs : leg list) =
  if List.exists (function Paid _ -> true | _ -> false) legs then
    Dsl.error_outcome ~code:"PC-RESIDUAL-SC" ~language_id:"pascard"
      "require-tx-lower-bound datum-deadline composes with require-tx-signed-by \
       only; value-paid-to is not yet wired to this route"
  else
    let signers =
      List.filter_map (function Signer p -> Some p | _ -> None) legs
    in
    Dsl.compile_datum_deadline_route pascard_fe
      ~filename:(Some "pascard-residual-sc")
      ~residual_mode ~signers ()

let compile_datum_deadline_signers ?(residual_mode = Arts.Residual)
    ~(signers : string list) () : Cabol_backend.Compile.compile_outcome =
  compile_datum_deadline ~residual_mode
    (List.map (fun signer -> Signer signer) signers @ [ Valid_from_datum ])

let compile_legs ?(residual_mode = Arts.Residual) (legs : leg list) :
    Cabol_backend.Compile.compile_outcome =
  if List.mem Valid_from_datum legs then
    compile_datum_deadline ~residual_mode legs
  else if List.mem Always_accept legs then
    if List.exists (function Always_accept -> false | _ -> true) legs then
      (* S6: the old route raised Invalid_argument here and crashed the CLI.
         The parse now refuses this mix with a line; this is the backstop. *)
      Dsl.error_outcome ~code:"PC-RESIDUAL-SC" ~language_id:"pascard"
        (Dsl.always_accept_mix_message pascard_fe)
    else R.compile_accept_all ~residual_mode ()
  else if
    List.exists
      (function Mint_one | Authority (_, _) -> true | _ -> false)
      legs
  then compile_mint ~residual_mode legs
  else if
    List.exists
      (function Redeemer_message _ | Redeemer_sha256 _ -> true | _ -> false)
      legs
  then compile_redeemer ~residual_mode legs
  else
  match
    List.find_map
      (function Signer_count (threshold, authorized) ->
         Some (threshold, authorized) | _ -> None)
      legs
  with
  | Some (threshold, authorized) ->
      R.compile_signer_count_ge ~residual_mode ~authorized ~threshold ()
  | None ->
      let signers =
        List.filter_map (function Signer p -> Some p | _ -> None) legs
      in
      let paid =
        List.find_map (function Paid (a, n) -> Some (a, n) | _ -> None) legs
      in
      let valid = List.find_map (function Valid n -> Some n | _ -> None) legs in
      R.compile_residual_sc_legs ~residual_mode ~signers ?deadline:valid ?paid ()

(** Build the rejection diagnostic.

    [line] is attached as the primary span when the failure is about a
    particular line. Without it a caller is told what is wrong but not where,
    which is the difference between a parser and a scanner that happens to
    print a message -- and the qualification ladder asks for the former.
    Columns span the whole line: the surface matches on whole tokens, so
    narrowing to a column would claim precision the parser does not have. *)
let error_outcome ?line ?(filename = "") msg :
    Cabol_backend.Compile.compile_outcome =
  Dsl.error_outcome ~code:"PC-RESIDUAL-SC" ~language_id:"pascard" ?line
    ~filename msg

type classification =
  | Classified_not_residual
  | Classified_error of string * int option
  | Classified_residual of Arts.residual_mode * leg list

let classify ?residual_mode
    ?(purpose : Cabol_kernel.Script_context.purpose option = None)
    (src : string) : classification =
  match parse_legs src with
  | Not_residual -> Classified_not_residual
  | Residual_error (msg, line) -> Classified_error (msg, line)
  | Residual (directive, legs) -> (
      match purpose with
      | Some Cabol_kernel.Script_context.Spending | None -> (
          (* S4: the stamp comes from an explicit caller flag and/or the
             source's MODE directive — never from comment text. A flag that
             disagrees with the directive is a located refusal. *)
          match Dsl.resolve_mode ~caller:residual_mode ~directive with
          | Error (msg, line) -> Classified_error (msg, line)
          | Ok residual_mode -> Classified_residual (residual_mode, legs))
      | Some unsupported ->
          Classified_error
            ( Printf.sprintf
                "residual SC surface: purpose override %s is unsupported; \
                 this legacy route compiles only Spending"
                (Cabol_kernel.Script_context.purpose_to_string unsupported),
              None ))

(** [Some outcome] when [src] is residual-SC surface (success or residual error).
    [None] when the program is not residual-SC (fall through to full parser). *)
let try_compile ?residual_mode
    ?(purpose : Cabol_kernel.Script_context.purpose option = None)
    (src : string) :
    Cabol_backend.Compile.compile_outcome option =
  match classify ?residual_mode ~purpose src with
  | Classified_not_residual -> None
  | Classified_error (msg, line) -> Some (error_outcome ?line msg)
  | Classified_residual (residual_mode, legs) ->
      (* adv0821 N3: parity with the adabasic/cardalog forks — the compile
         route runs under [Dsl.guarding_route], so a future builder
         [Invalid_argument] on these legs becomes a located refusal instead
         of a CLI crash. *)
      Some
        (Dsl.guarding_route ~code:"PC-RESIDUAL-SC" ~language_id:"pascard"
           (fun () -> compile_legs ~residual_mode legs))
