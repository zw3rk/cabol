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

type parse_result =
  | Not_residual
  | Residual of leg list
  | Residual_error of string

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
  String.starts_with ~prefix:"require-tx-" (String.lowercase_ascii line)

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
  let lines =
    src |> String.split_on_char '\n'
    |> List.map String.trim
    |> List.filter (fun s -> not (is_comment s))
  in
  let legs = ref [] in
  let residual_kw = ref false in
  let signer_count_seen = ref false in
  let lower_bound_seen = ref false in
  let value_paid_to_seen = ref false in
  let err = ref None in
  let residual_candidate = List.exists is_residual_candidate lines in
  List.iter
    (fun line ->
      if !err = None then
        let low = String.lowercase_ascii line in
        let toks = split_words line in
        match toks with
        | [] -> ()
        | a :: _ when String.lowercase_ascii a = "program" -> ()
        | a :: _ when String.lowercase_ascii a = "params" -> ()
        | a :: _ when String.lowercase_ascii a = "purpose" -> ()
        | a :: _ when String.lowercase_ascii a = "accept" -> ()
        | a :: _ when String.lowercase_ascii a = "reject" && residual_candidate ->
            err :=
              Some
                "residual SC surface: REJECT is not allowed (use ACCEPT; \
                 missing requirements reject on-chain)"
        | a :: _ when String.lowercase_ascii a = "reject" ->
            (* Ordinary case/when reject branches → not residual SC route. *)
            ()
        | a :: b :: [] when String.lowercase_ascii a = "require-tx-signed-by" ->
            residual_kw := true;
            (match validate_authorized_token b with
            | Some msg -> err := Some msg
            | None -> legs := Signer (strip_q b) :: !legs)
        | a :: threshold_token :: authorized
          when String.lowercase_ascii a = "require-tx-signer-count" ->
            residual_kw := true;
            if !signer_count_seen then
              err :=
                Some
                  "residual SC surface: multiple require-tx-signer-count \
                   clauses are not allowed"
            else (
              signer_count_seen := true;
              match int_of_string_opt threshold_token with
              | None ->
                  err :=
                    Some
                      (Printf.sprintf
                         "residual SC surface: invalid signer-count threshold \
                          integer %S"
                         threshold_token)
              | Some threshold -> (
                  match List.find_map validate_authorized_token authorized with
                  | Some msg -> err := Some msg
                  | None ->
                      let authorized = List.map strip_q authorized in
                      (match validate_signer_count ~threshold ~authorized with
                      | Some msg -> err := Some msg
                      | None ->
                          legs := Signer_count (threshold, authorized) :: !legs)))
        | a :: [] when String.lowercase_ascii a = "require-tx-signer-count" ->
            residual_kw := true;
            if !signer_count_seen then
              err :=
                Some
                  "residual SC surface: multiple require-tx-signer-count \
                   clauses are not allowed"
            else (
              signer_count_seen := true;
              err :=
                Some
                  "residual SC surface: signer-count requires a threshold and \
                   at least one authorized PKH")
        | a :: b :: [] when String.lowercase_ascii a = "require-tx-lower-bound"
          -> (
            residual_kw := true;
            if !lower_bound_seen then
              err :=
                Some
                  "residual SC surface: multiple lower-bound clauses \
                   (require-tx-lower-bound) are not allowed"
            else (
              lower_bound_seen := true;
              match int_of_string_opt b with
              | Some n -> legs := Valid n :: !legs
              | None ->
                  err :=
                    Some
                      (Printf.sprintf
                         "residual SC surface: invalid lower-bound int %S" b)))
        | a :: b :: c :: []
          when String.lowercase_ascii a = "require-tx-value-paid-to" -> (
            residual_kw := true;
            if !value_paid_to_seen then
              err :=
                Some
                  "residual SC surface: multiple value-paid-to clauses \
                   (require-tx-value-paid-to) are not allowed"
            else (
              value_paid_to_seen := true;
              match int_of_string_opt c with
              | Some n -> legs := Paid (strip_q b, n) :: !legs
              | None ->
                  err :=
                    Some
                      (Printf.sprintf
                         "residual SC surface: invalid value-paid-to need %S" c)))
        | _ when String.starts_with ~prefix:"require-tx-" low ->
            residual_kw := true;
            err :=
              Some
                (Printf.sprintf
                   "residual SC surface: malformed residual require %S" line)
        | _ when residual_candidate ->
            (* After residual-tx requires started, no other surface lines. *)
            err :=
              Some
                (Printf.sprintf
                   "residual SC surface: unknown line (not ignored): %S" line)
        | _ ->
            (* Ordinary require/let/if/case → not residual SC route. *)
            ())
    lines;
  match !err with
  | Some msg -> Residual_error msg
  | None ->
      let legs = List.rev !legs in
      let mixed_with =
        List.find_map
          (function
            | Signer _ -> Some "require-tx-signed-by"
            | Valid _ -> Some "require-tx-lower-bound"
            | Paid _ -> Some "require-tx-value-paid-to"
            | Signer_count (_, _) -> None)
          legs
      in
      if List.exists (function Signer_count (_, _) -> true | _ -> false) legs then
        match mixed_with with
        | Some keyword ->
            Residual_error
              (Printf.sprintf
                 "residual SC surface: require-tx-signer-count cannot be mixed \
                  with %s"
                 keyword)
        | None -> Residual legs
      else if !residual_kw && legs <> [] then Residual legs
      else if !residual_kw && legs = [] then
        Residual_error "residual SC surface: residual keywords but no valid legs"
      else Not_residual

let compile_legs ?(residual_mode = Arts.Residual) (legs : leg list) :
    Cabol_backend.Compile.compile_outcome =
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

let error_outcome msg : Cabol_backend.Compile.compile_outcome =
  {
    artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"PC-RESIDUAL-SC" ~message:msg
          ~language_id:"pascard" ~origin:Cabol_backend.Diagnostic.Parser ();
      ];
  }

(** [Some outcome] when [src] is residual-SC surface (success or residual error).
    [None] when the program is not residual-SC (fall through to full parser). *)
let try_compile ?residual_mode (src : string) :
    Cabol_backend.Compile.compile_outcome option =
  match parse_legs src with
  | Not_residual -> None
  | Residual_error msg -> Some (error_outcome msg)
  | Residual legs ->
      let residual_mode =
        match residual_mode with Some m -> m | None -> mode_of_src src
      in
      Some (compile_legs ~residual_mode legs)
