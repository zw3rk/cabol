(** W8/W11: PasCard residual SC surface forms → Residual_sc_pred.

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
    - multi signer → residual And (not find_map collapse) *)

module R = Cabol_backend.Residual_sc_pred
module Arts = Cabol_backend.Backend_artifacts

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
  | Residual of leg list
  | Residual_error of string * int option
      (** Message plus the 1-based source line it is about, when the failure
          is about a particular line. Whole-program failures ("no accept
          line") legitimately have none. *)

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
  if n >= 2 && ((s.[0] = '"' && s.[n - 1] = '"') || (s.[0] = '\'' && s.[n - 1] = '\''))
  then String.sub s 1 (n - 2)
  else s

let contains_quote s =
  String.contains s '"' || String.contains s '\''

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
  let legs = ref [] in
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
              if !err = None then legs := Valid_from_datum :: !legs
          | [ a ] when String.lowercase_ascii a = "require-always-accept" ->
              residual_body_started ();
              if !err = None then legs := Always_accept :: !legs
          | [ a; hex ]
            when String.lowercase_ascii a = "require-tx-redeemer-sha256" -> (
              residual_body_started ();
              if !err = None then
                let hex = strip_q hex in
                match decode_hex hex with
                | Some _ -> legs := Redeemer_sha256 hex :: !legs
                | None ->
                    set_error
                      "residual SC surface: require-tx-redeemer-sha256 expects \
                       an even-length hex digest")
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
                then legs := Redeemer_message (String.sub joined 1 (n - 2)) :: !legs
                else
                  set_error
                    "residual SC surface: require-tx-redeemer-message expects \
                     a quoted message")
          | [ a ] when String.lowercase_ascii a = "require-mints-one" ->
              residual_body_started ();
              if !err = None then legs := Mint_one :: !legs
          | [ a; tx; index ] when String.lowercase_ascii a = "require-authority"
            -> (
              residual_body_started ();
              if !err = None then
                let tx_id = strip_q tx in
                match int_of_string_opt index with
                | Some value when value >= 0 && tx_id <> "" ->
                    legs := Authority (tx_id, value) :: !legs
                | _ ->
                    set_error
                      "residual SC surface: require-authority expects \
                       <tx-id> <non-negative index>")
          | a :: b :: [] when String.lowercase_ascii a = "require-tx-signed-by" ->
              residual_body_started ();
              if !err = None then
                (match validate_authorized_token b with
                | Some msg -> set_error msg
                | None -> legs := Signer (strip_q b) :: !legs)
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
                              legs :=
                                Signer_count (threshold, authorized) :: !legs)))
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
                  | Some n -> legs := Valid n :: !legs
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
                  | Some n -> legs := Paid (strip_q b, n) :: !legs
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
      let legs = List.rev !legs in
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
          | None -> Residual legs
        else if !residual_kw && legs <> [] then Residual legs
        else if !residual_kw && legs = [] then
          Residual_error
            ("residual SC surface: residual keywords but no valid legs", None)
        else Not_residual

(** FC04 bound: the same eight-element ceiling the other bounded walks use. *)
let mint_bound = 8

(** Compile the FC04 minting legs into one residual; they compose through the
    fragment success continuation and the purpose gate excludes Spending. *)
let compile_mint ?(residual_mode = Arts.Residual) (legs : leg list) :
    Cabol_backend.Compile.compile_outcome =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let fail message = invalid_arg ("pascard residual SC minting: " ^ message) in
  let loc line =
    { Cabol_common.Ast.filename = "pascard-residual-sc.pascard";
      line_start = line; line_end = line; col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function
    | Ok value -> value
    | Error error -> fail (Fragment.error_message error)
  in
  let scope = get (Fragment.scope "pascard-fc04-mint") in
  let success = get (Fragment.unit_success ~scope ~site:(site "fc04-accept" 1)) in
  let with_mint inner =
    if not (List.exists (function Mint_one -> true | _ -> false) legs) then inner
    else
      get
        (Fragment.minting_exactly_one_token ~scope ~context_var:"ctx"
           ~max_policies:mint_bound ~site:(site "fc04-mint-one" 2)
           ~reject:"pascard: policy must mint exactly one token" ~success:inner)
  in
  let with_authority inner =
    match
      List.find_map
        (function Authority (tx, ix) -> Some (tx, ix) | _ -> None) legs
    with
    | None -> inner
    | Some (tx_id, index) ->
        get
          (Fragment.minting_authority_input_spent ~scope ~context_var:"ctx"
             ~tx_id:(Bytes.of_string tx_id) ~index ~max_inputs:mint_bound
             ~site:(site "fc04-authority" 3)
             ~reject:"pascard: authority reference must be spent exactly once"
             ~success:inner)
  in
  let fragment = with_authority (with_mint success) in
  let program =
    Cabol_backend.Cps_builder.program ~name:"pascard-fc04-mint"
      ~params:[ "ctx" ] ~body:(Fragment.term fragment) ()
  in
  let config =
    let c = Cabol_backend.Backend_config.default () in
    { c with language_id = "pascard"; language_version = "0.1.0-rc1";
      pretty = true; emit_source_map = false;
      residual_mode = Some residual_mode }
  in
  let input : Cabol_backend.Backend_input.t =
    { program; source_files = []; field_strategy = No_fields;
      language_id = "pascard"; language_version = "0.1.0-rc1";
      purpose = Some Cabol_kernel.Script_context.Minting;
      source_map_locs = None }
  in
  Cabol_backend.Compile.compile_from_cps config input

(** FC02: exact redeemer message conjoined with the signer legs. *)
let compile_redeemer ?(residual_mode = Arts.Residual) (legs : leg list) :
    Cabol_backend.Compile.compile_outcome =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let fail m = invalid_arg ("pascard residual SC redeemer: " ^ m) in
  let loc line =
    { Cabol_common.Ast.filename = "pascard-residual-sc.pascard";
      line_start = line; line_end = line; col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function Ok v -> v | Error e -> fail (Fragment.error_message e) in
  if
    List.exists
      (function Valid _ | Paid _ | Signer_count (_, _) -> true | _ -> false)
      legs
  then
    fail
      "require-tx-redeemer-message composes with require-tx-signed-by only; \
       lower-bound, value-paid-to, and signer-count are not yet wired to this \
       route";
  let scope = get (Fragment.scope "pascard-fc02-redeemer") in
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
                   ~reject:"pascard: required signer is absent" ~success:acc),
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
        fail
          "require-tx-redeemer-message and require-tx-redeemer-sha256 cannot \
           be combined"
    | None, Some hex ->
        let digest =
          match decode_hex hex with
          | Some v -> v
          | None -> fail "require-tx-redeemer-sha256 digest is not valid hex"
        in
        get
          (Fragment.redeemer_hash_is ~scope ~context_var:"ctx" ~digest
             ~site:(site "fc06-hashlock" 1)
             ~reject:"pascard: preimage does not open the hashlock"
             ~success:inner)
    | None, None -> inner
    | Some message, None ->
        get
          (Fragment.redeemer_message_is ~scope ~context_var:"ctx"
             ~message:(Bytes.of_string message) ~site:(site "fc02-redeemer" 1)
             ~reject:"pascard: redeemer message does not match" ~success:inner)
  in
  let program =
    Cabol_backend.Cps_builder.program ~name:"pascard-fc02-redeemer"
      ~params:[ "ctx" ] ~body:(Fragment.term fragment) ()
  in
  let config =
    let c = Cabol_backend.Backend_config.default () in
    { c with language_id = "pascard"; language_version = "0.1.0-rc1";
      pretty = true; emit_source_map = false;
      residual_mode = Some residual_mode }
  in
  let input : Cabol_backend.Backend_input.t =
    { program; source_files = []; field_strategy = No_fields;
      language_id = "pascard"; language_version = "0.1.0-rc1";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None }
  in
  Cabol_backend.Compile.compile_from_cps config input

(** W10-D008: deadline projected from the Spending datum, conjoined with the
    signer legs. *)
let compile_datum_deadline ?(residual_mode = Arts.Residual) (legs : leg list) =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let fail m = invalid_arg ("pascard residual SC datum deadline: " ^ m) in
  let loc line =
    { Cabol_common.Ast.filename = "pascard-residual-sc";
      line_start = line; line_end = line; col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function Ok v -> v | Error e -> fail (Fragment.error_message e) in
  if List.exists (function Paid _ -> true | _ -> false) legs then
    fail "require-tx-lower-bound datum-deadline composes with require-tx-signed-by only; value-paid-to is not yet wired to this route";
  let scope = get (Fragment.scope "pascard-fc01-datum-deadline") in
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
                   ~reject:"pascard: required signer is absent" ~success:acc),
              i + 1 )
        | _ -> (acc, i))
      (inner, 0) legs
    |> fst
  in
  let fragment =
    get
      (Fragment.validity_lower_at_least_datum_deadline ~scope ~context_var:"ctx"
         ~site:(site "fc01-datum-deadline" 1)
         ~reject:"pascard: validity lower bound is before the datum deadline"
         ~success:(with_signers success))
  in
  let program =
    Cabol_backend.Cps_builder.program ~name:"pascard-fc01-datum-deadline"
      ~params:[ "ctx" ] ~body:(Fragment.term fragment) ()
  in
  let config =
    let c = Cabol_backend.Backend_config.default () in
    { c with language_id = "pascard"; language_version = "0.1.0-rc1";
      pretty = true; emit_source_map = false;
      residual_mode = Some residual_mode }
  in
  let input : Cabol_backend.Backend_input.t =
    { program; source_files = []; field_strategy = No_fields;
      language_id = "pascard"; language_version = "0.1.0-rc1";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None }
  in
  Cabol_backend.Compile.compile_from_cps config input

let compile_legs ?(residual_mode = Arts.Residual) (legs : leg list) :
    Cabol_backend.Compile.compile_outcome =
  if List.mem Valid_from_datum legs then
    compile_datum_deadline ~residual_mode legs
  else if List.mem Always_accept legs then
    if List.exists (function Always_accept -> false | _ -> true) legs then
      invalid_arg
        "pascard residual SC: require-always-accept states no condition and \
         cannot be combined with other requirements"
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

let contains_ci hay needle =
  let h = String.lowercase_ascii hay and n = String.lowercase_ascii needle in
  let nh = String.length h and nn = String.length n in
  let rec scan i =
    if i + nn > nh then false
    else if String.sub h i nn = n then true
    else scan (i + 1)
  in
  nn = 0 || scan 0

let mode_of_src (src : string) : Arts.residual_mode =
  if contains_ci src "fixture-residual" || contains_ci src "mode: fixture" then
    Arts.Fixture_residual
  else Arts.Residual

(** Build the rejection diagnostic.

    [line] is attached as the primary span when the failure is about a
    particular line. Without it a caller is told what is wrong but not where,
    which is the difference between a parser and a scanner that happens to
    print a message -- and the qualification ladder asks for the former.
    Columns span the whole line: the surface matches on whole tokens, so
    narrowing to a column would claim precision the parser does not have. *)
let error_outcome ?line ?(filename = "") msg :
    Cabol_backend.Compile.compile_outcome =
  let primary =
    Option.map
      (fun line : Cabol_backend.Diagnostic.loc ->
        { filename; line_start = line; line_end = line; col_start = 1;
          col_end = 1 })
      line
  in
  {
    artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"PC-RESIDUAL-SC" ~message:msg
          ?primary ~language_id:"pascard"
          ~origin:Cabol_backend.Diagnostic.Parser ();
      ];
  }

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
  | Residual legs -> (
      match purpose with
      | Some Cabol_kernel.Script_context.Spending | None ->
          let residual_mode =
            match residual_mode with Some mode -> mode | None -> mode_of_src src
          in
          Classified_residual (residual_mode, legs)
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
      Some (compile_legs ~residual_mode legs)
