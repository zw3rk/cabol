type lang =
  | Caboll
  | Pascard
  | Adabasic
  | Cardalog
  | Karda
  | Cardaql
  | Uplc_c
  | Spada
  | Forthano
  | Lamada
  | Linada
  | Adatalk
  | Obj_uplc

let bytes_of_int_list xs =
  Bytes.init (List.length xs) (fun i -> Char.chr (List.nth xs i))


let lang_name = function
  | Caboll -> "cabol"
  | Pascard -> "pascard"
  | Adabasic -> "adabasic"
  | Cardalog -> "cardalog"
  | Karda -> "karda"
  | Cardaql -> "cardaql"
  | Uplc_c -> "uplc-c"
  | Spada -> "spada"
  | Forthano -> "forthano"
  | Lamada -> "lamada"
  | Linada -> "linada"
  | Adatalk -> "adatalk"
  | Obj_uplc -> "obj-uplc"

let lang_of_extension ext =
  match String.lowercase_ascii ext with
  | ".cabol" -> Some Caboll
  | ".pascard" -> Some Pascard
  | ".abas" -> Some Adabasic
  | ".clog" -> Some Cardalog
  | ".karda" -> Some Karda
  | ".upql" -> Some Cardaql
  | ".upc" -> Some Uplc_c
  | ".ada" -> Some Spada
  | ".4th" -> Some Forthano
  | ".lama" -> Some Lamada
  | ".lina" -> Some Linada
  | ".atalk" -> Some Adatalk
  | ".m" -> Some Obj_uplc
  | _ -> None

type expectation = Accept | Reject | Budget of int option * int option

type literal =
  | LInt of int
  | LBytes of bytes
  | LList of literal list
  | LValue of Plutus_gen.value_map
  | LValidity of Plutus_gen.validity_range

type var_kind =
  | KInt of int * int
  | KHash28
  | KBytes of int * int
  | KValue
  | KValidity
  | KList of var_kind * int * int

type test_case =
  | Unit of { name : string; assigns : (string * literal) list; expect : expectation }
  | Property of {
      name : string;
      vars : (string * var_kind) list;
      assigns : (string * literal) list;
      expect : expectation;
    }

type spec = { cases : test_case list }

let empty = { cases = [] }
let has_tests s = s.cases <> []

let known_fields =
  [ "redeemer"; "deadline"; "beneficiary"; "signatory"; "signatories";
    "lovelace"; "fee"; "validity-lower"; "validity-upper"; "validity"; "value";
    "pot"; "fee-target"; "seller"; "redeemer-tag" ]

let normalize_field f =
  let f = String.lowercase_ascii (String.trim f) in
  String.map (fun c -> if c = '_' then '-' else c) f

let known_field f = List.mem (normalize_field f) known_fields

(* ---------- small text helpers ---------- *)

let trim = String.trim

let lowercase = String.lowercase_ascii

let starts_with_ci s prefix =
  let s = lowercase s and prefix = lowercase prefix in
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let strip_suffix_char s c =
  let n = String.length s in
  if n > 0 && s.[n - 1] = c then String.sub s 0 (n - 1) else s

let split_top_level ~sep s =
  (* split on char [sep] at paren/bracket depth 0 *)
  let n = String.length s in
  let rec loop i pd bd last acc =
    if i >= n then List.rev (String.sub s last (n - last) :: acc)
    else
      match s.[i] with
      | '(' -> loop (i + 1) (pd + 1) bd last acc
      | ')' -> loop (i + 1) (pd - 1) bd last acc
      | '[' -> loop (i + 1) pd (bd + 1) last acc
      | ']' -> loop (i + 1) pd (bd - 1) last acc
      | c when c = sep && pd = 0 && bd = 0 ->
          loop (i + 1) pd bd (i + 1) (String.sub s last (i - last) :: acc)
      | _ -> loop (i + 1) pd bd last acc
  in
  loop 0 0 0 0 []

let lines_of s = String.split_on_char '\n' s

let hex_to_bytes hex =
  let hex = trim hex in
  if String.length hex mod 2 <> 0 then None
  else
    let digit c =
      match c with
      | '0' .. '9' -> Some (Char.code c - Char.code '0')
      | 'a' .. 'f' -> Some (10 + Char.code c - Char.code 'a')
      | 'A' .. 'F' -> Some (10 + Char.code c - Char.code 'A')
      | _ -> None
    in
    let rec go i acc =
      if i >= String.length hex then Some (bytes_of_int_list (List.rev acc))
      else
        match (digit hex.[i], digit hex.[i + 1]) with
        | Some a, Some b -> go (i + 2) (((a * 16) + b) :: acc)
        | _ -> None
    in
    go 0 []

let bytes_to_hex bs =
  let buf = Buffer.create (Bytes.length bs * 2) in
  Bytes.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    bs;
  Buffer.contents buf

(* ---------- literal / kind / core-statement parsing ---------- *)

exception Parse_error of string

(** Current 1-based line / 0-based column while an extractor walks
    the source (Wave P0). Extractors set these per line (or per byte
    offset for the char-scanning surfaces) so every [fail] below —
    including the shared literal/kind parsers — raises a located
    [TEST-E0xx] message instead of a bare string. [0] = unknown
    (standalone [parse_uplc_pragma] calls keep the plain message). *)
let cur_line = ref 0
let cur_col0 = ref 0

let set_curpos line col0 =
  cur_line := line;
  cur_col0 := col0

let leading_col0 line =
  let n = String.length line in
  let rec go i =
    if i < n && (line.[i] = ' ' || line.[i] = '\t') then go (i + 1) else i
  in
  go 0

let line_col_at source off =
  let n = min (max 0 off) (String.length source) in
  let line = ref 1 and line_start = ref 0 in
  for i = 0 to n - 1 do
    if source.[i] = '\n' then (
      incr line;
      line_start := i + 1)
  done;
  (!line, n - !line_start)

let set_curpos_at source off =
  let line, col0 = line_col_at source off in
  set_curpos line col0

let contains_sub_here s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    if i + m > n then false
    else if String.sub s i m = sub then true
    else go (i + 1)
  in
  go 0

let test_error_code msg =
  if contains_sub_here msg "unterminated" then "TEST-E002"
  else if
    contains_sub_here msg "bad hex"
    || contains_sub_here msg "bad literal"
    || contains_sub_here msg "bad ada"
    || contains_sub_here msg "empty literal"
  then "TEST-E003"
  else if
    contains_sub_here msg "bad int kind"
    || contains_sub_here msg "bad bytes kind"
    || contains_sub_here msg "bad list kind"
    || contains_sub_here msg "bad kind"
  then "TEST-E004"
  else if contains_sub_here msg "unknown" then "TEST-E005"
  else if
    contains_sub_here msg "wants" || contains_sub_here msg "requires"
  then "TEST-E006"
  else if
    contains_sub_here msg "missing EXPECT"
    || contains_sub_here msg "unknown field"
    || contains_sub_here msg "does not fit"
  then "TEST-E007"
  else if
    contains_sub_here msg "bad set" || contains_sub_here msg "bad expect"
    || contains_sub_here msg "bad Karda"
  then "TEST-E008"
  else "TEST-E001"

let located_message msg =
  if !cur_line > 0 then
    Printf.sprintf "<test>:%d:%d: error: [%s] %s" !cur_line
      (!cur_col0 + 1) (test_error_code msg) msg
  else msg

let fail msg = raise (Parse_error (located_message msg))

let rec parse_literal s =
  let s = trim s in
  if s = "" then fail "empty literal"
  else if String.length s > 2 && String.sub s 0 2 = "0x" then (
    match hex_to_bytes (String.sub s 2 (String.length s - 2)) with
    | Some bs -> LBytes bs
    | None -> fail (Printf.sprintf "bad hex literal %S" s))
  else if s.[0] = '"' && String.length s >= 2 && s.[String.length s - 1] = '"' then
    LBytes (Bytes.of_string (String.sub s 1 (String.length s - 2)))
  else if s.[0] = '[' && s.[String.length s - 1] = ']' then (
    let inner = String.sub s 1 (String.length s - 2) in
    if trim inner = "" then LList []
    else LList (List.map parse_literal (split_top_level ~sep:',' inner)))
  else if starts_with_ci s "ada(" && s.[String.length s - 1] = ')' then (
    let inner = trim (String.sub s 4 (String.length s - 5)) in
    match int_of_string_opt inner with
    | Some n -> LValue (Plutus_gen.value_with_ada (Z.of_int n))
    | None -> fail (Printf.sprintf "bad ada literal %S" s))
  else
    match int_of_string_opt s with
    | Some n -> LInt n
    | None -> fail (Printf.sprintf "bad literal %S" s)

let rec parse_kind s =
  let s = trim s in
  let inner_of name s =
    if starts_with_ci s name && s.[String.length s - 1] = ')' then
      String.sub s (String.length name) (String.length s - String.length name - 1)
    else fail (Printf.sprintf "bad kind %S" s)
  in
  let ls = lowercase s in
  if ls = "hash28" then KHash28
  else if ls = "value" then KValue
  else if ls = "validity" then KValidity
  else if starts_with_ci s "int(" then (
    let parts = split_top_level ~sep:',' (inner_of "int(" s) in
    match List.map (fun p -> int_of_string_opt (trim p)) parts with
    | [ Some lo; Some hi ] -> KInt (lo, hi)
    | _ -> fail (Printf.sprintf "bad int kind %S" s))
  else if starts_with_ci s "bytes(" then (
    let parts = split_top_level ~sep:',' (inner_of "bytes(" s) in
    match List.map (fun p -> int_of_string_opt (trim p)) parts with
    | [ Some lo; Some hi ] -> KBytes (lo, hi)
    | _ -> fail (Printf.sprintf "bad bytes kind %S" s))
  else if starts_with_ci s "list(" then (
    let inner = inner_of "list(" s in
    (* list(kind, lo, hi): kind may itself contain commas inside parens *)
    let rec find_split i pd bd =
      if i >= String.length inner then None
      else
        match inner.[i] with
        | '(' -> find_split (i + 1) (pd + 1) bd
        | ')' -> find_split (i + 1) (pd - 1) bd
        | '[' -> find_split (i + 1) pd (bd + 1)
        | ']' -> find_split (i + 1) pd (bd - 1)
        | ',' when pd = 0 && bd = 0 -> Some i
        | _ -> find_split (i + 1) pd bd
    in
    (match find_split 0 0 0 with
    | None -> fail (Printf.sprintf "bad list kind %S" s)
    | Some i ->
        let kstr = String.sub inner 0 i in
        let rest = String.sub inner (i + 1) (String.length inner - i - 1) in
        (match List.map (fun p -> int_of_string_opt (trim p)) (split_top_level ~sep:',' rest) with
        | [ Some lo; Some hi ] -> KList (parse_kind kstr, lo, hi)
        | _ -> fail (Printf.sprintf "bad list kind %S" s))))
  else fail (Printf.sprintf "unknown kind %S" s)

let parse_vars s =
  let s = trim s in
  if s = "" then []
  else
    List.map
      (fun part ->
        let part = trim (strip_suffix_char (trim part) '.') in
        match String.index_opt part ':' with
        | None -> fail (Printf.sprintf "bad FORALL variable %S (want name:kind)" part)
        | Some i ->
            let name = normalize_field (String.sub part 0 i) in
            let kind = parse_kind (String.sub part (i + 1) (String.length part - i - 1)) in
            (name, kind))
      (split_top_level ~sep:',' s)

type core_stmt = CSet of string * literal | CExpect of expectation

let parse_expect_body s =
  let s = trim (lowercase s) in
  if s = "accept" then Accept
  else if s = "reject" then Reject
  else fail (Printf.sprintf "bad expectation %S" s)

let parse_budget_args s =
  (* "<cpu>" or "(<cpu>, <mem>)" or "<cpu>, <mem>" *)
  let s = trim s in
  let s =
    if String.length s >= 2 && String.sub s 0 2 = "<=" then
      trim (String.sub s 2 (String.length s - 2))
    else if String.length s > 0 && s.[0] = '<' then s
    else s
  in
  let s =
    if String.length s >= 2 && s.[0] = '(' && s.[String.length s - 1] = ')' then
      String.sub s 1 (String.length s - 2)
    else s
  in
  match List.map (fun p -> int_of_string_opt (trim p)) (split_top_level ~sep:',' s) with
  | [ Some cpu ] -> Budget (Some cpu, None)
  | [ Some cpu; Some mem ] -> Budget (Some cpu, Some mem)
  | _ -> fail (Printf.sprintf "bad budget %S" s)

let parse_core_stmt s =
  let s = trim s in
  if s = "" then None
  else if starts_with_ci s "set " || starts_with_ci s "set\t" then (
    let rest = trim (String.sub s 3 (String.length s - 3)) in
    match String.index_opt rest '=' with
    | None -> fail (Printf.sprintf "bad SET %S (want SET field = value)" s)
    | Some i ->
        let field = normalize_field (String.sub rest 0 i) in
        let lit = parse_literal (String.sub rest (i + 1) (String.length rest - i - 1)) in
        Some (CSet (field, lit)))
  else if starts_with_ci s "expect " then (
    let rest = trim (String.sub s 6 (String.length s - 6)) in
    if starts_with_ci rest "budget" then
      Some (CExpect (parse_budget_args (String.sub rest 6 (String.length rest - 6))))
    else Some (CExpect (parse_expect_body rest)))
  else fail (Printf.sprintf "unknown test statement %S" s)

let int_fields = [ "redeemer"; "deadline"; "lovelace"; "fee"; "validity-lower"; "validity-upper"; "pot"; "redeemer-tag" ]
let hash_fields = [ "beneficiary"; "signatory"; "fee-target"; "seller" ]

let validate_var (name, kind) =
  if not (known_field name) then fail (Printf.sprintf "unknown generated field %S" name);
  let ok =
    match kind with
    | KInt _ -> List.mem name int_fields
    | KHash28 | KBytes _ -> List.mem name hash_fields
    | KValue -> String.equal name "value"
    | KValidity -> String.equal name "validity"
    | KList (KHash28, _, _) -> String.equal name "signatories"
    | KList _ -> false
  in
  if not ok then fail (Printf.sprintf "kind does not fit field %S" name)

let validate_case name assigns expect_opt vars =
  List.iter validate_var vars;
  List.iter
    (fun (f, lit) ->
      if not (known_field f) then fail (Printf.sprintf "%s: unknown field %S" name f);
      let ok =
        match (f, lit) with
        | f, LInt _ -> List.mem f int_fields
        | f, LBytes _ -> List.mem f hash_fields
        | "signatories", LList _ -> true
        | "value", LValue _ -> true
        | _ -> false
      in
      if not ok then fail (Printf.sprintf "%s: literal does not fit field %S" name f))
    assigns;
  match expect_opt with
  | None -> fail (Printf.sprintf "%s: missing EXPECT" name)
  | Some e -> e

let finish_case ~is_property name vars stmts =
  let assigns, expects =
    List.fold_left
      (fun (a, e) -> function
        | CSet (f, l) -> ((f, l) :: a, e)
        | CExpect x -> (a, x :: e))
      ([], []) stmts
  in
  let assigns = List.rev assigns in
  let expect =
    validate_case name assigns (match List.rev expects with [] -> None | x :: _ -> Some x) vars
  in
  if is_property then Property { name; vars; assigns; expect }
  else Unit { name; assigns; expect }

let stmts_of_core_strings strs =
  List.filter_map parse_core_stmt strs

(** Parse one preprocessed C test pragma. The C frontend owns directive
    recognition, so disabled #ifdef branches and comments never create tests. *)
let parse_uplc_pragma text =
  try
    let text = trim text in
    if String.length text = 0 || text.[0] <> '"' then
      fail "expected #pragma test \"name\" : SET field = value; EXPECT ACCEPT";
    let stop = match String.index_from_opt text 1 '"' with
      | None -> fail "unterminated test name" | Some n -> n in
    let name = String.sub text 1 (stop - 1) in
    let rest = trim (String.sub text (stop + 1) (String.length text - stop - 1)) in
    if rest = "" || rest.[0] <> ':' then fail "expected ':' after test name";
    let body = String.sub rest 1 (String.length rest - 1) in
    let stmts = split_top_level ~sep:';' body
      |> List.filter (fun part -> trim part <> "")
      |> List.map (fun part -> match parse_core_stmt part with
          | Some stmt -> stmt
          | None -> fail ("unknown uplC test statement: " ^ trim part)) in
    Ok (finish_case ~is_property:false name [] stmts)
  with Parse_error msg -> Error msg

(* ---------- CABOL ---------- *)

let extract_cabol source =
  let ls = lines_of source in
  let starts_at =
    let rec go i = function
      | [] -> None
      | line :: _ when String.trim (lowercase line) = "test division." -> Some i
      | _ :: rest -> go (i + 1) rest
    in
    go 0 ls
  in
  match starts_at with
  | None -> Ok (source, empty)
  | Some start ->
      (* TEST DIVISION runs until END TEST DIVISION., the next
         ... DIVISION., or EOF; lines after its terminator (if any)
         are kept in the stripped source. *)
      let norm_line line =
        strip_suffix_char (trim (lowercase line)) '.'
      in
      let is_end_test line = norm_line line = "end test division" in
      let is_division line =
        let t = norm_line line in
        let n = String.length t and suf = " division" in
        n > String.length suf
        && String.sub t (n - String.length suf) (String.length suf) = suf
        && not (is_end_test line)
      in
      let body_lines, kept_after, consumed_end =
        let rec go acc = function
          | [] -> (List.rev acc, [], 0)
          | line :: rest when is_end_test line -> (List.rev acc, rest, 1)
          | line :: rest when is_division line -> (List.rev acc, line :: rest, 0)
          | line :: rest ->
              let body, kept, consumed = go (line :: acc) rest in
              (body, kept, consumed)
        in
        go [] (List.drop (start + 1) ls)
      in
      (* Wave P0: blank the stripped TEST DIVISION lines instead of
         deleting them, so compile errors after the block keep
         their original user line numbers. *)
      let kept =
        let blanks =
          List.init (1 + List.length body_lines + consumed_end) (fun _ -> "")
        in
        String.concat "\n" (List.take start ls @ blanks @ kept_after)
      in
      let cases = ref [] in
      let cur : (string * (string * var_kind) list * core_stmt list * bool) option ref = ref None in
      let flush () =
        match !cur with
        | None -> ()
        | Some (name, vars, stmts, is_prop) ->
            cases := finish_case ~is_property:is_prop name vars (List.rev stmts) :: !cases;
            cur := None
      in
      List.iteri
        (fun idx line ->
          set_curpos (start + 2 + idx) (leading_col0 line);
          let t = trim line in
          let t = strip_suffix_char t '.' in
          let t = trim t in
          if t = "" then ()
          else if starts_with_ci t "unit-test" then (
            flush ();
            let rest = trim (String.sub t (String.length "unit-test") (String.length t - String.length "unit-test")) in
            let name =
              if String.length rest >= 2 && rest.[0] = '"' then
                match String.index_from_opt rest 1 '"' with
                | Some j -> String.sub rest 1 (j - 1)
                | None -> fail "unterminated UNIT-TEST name"
              else fail "UNIT-TEST wants a quoted name"
            in
            cur := Some (name, [], [], false))
          else if starts_with_ci t "property" then (
            flush ();
            let rest = trim (String.sub t (String.length "property") (String.length t - String.length "property")) in
            if String.length rest = 0 || rest.[0] <> '"' then fail "PROPERTY wants a quoted name";
            let j =
              match String.index_from_opt rest 1 '"' with
              | Some j -> j
              | None -> fail "unterminated PROPERTY name"
            in
            let name = String.sub rest 1 (j - 1) in
            let tail = trim (String.sub rest (j + 1) (String.length rest - j - 1)) in
            if not (starts_with_ci tail "forall") then fail "PROPERTY wants FORALL";
            let vars_str = trim (String.sub tail 6 (String.length tail - 6)) in
            cur := Some (name, parse_vars vars_str, [], true))
          else
            match !cur with
            | None -> fail "statement outside UNIT-TEST/PROPERTY in TEST DIVISION"
            | Some (name, vars, stmts, is_prop) -> (
                match parse_core_stmt t with
                | None -> ()
                | Some st -> cur := Some (name, vars, st :: stmts, is_prop)))
        body_lines;
      flush ();
      Ok (kept, { cases = List.rev !cases })

(* ---------- PasCard ---------- *)

let find_word_ci s ~word from =
  let n = String.length s and w = String.length word in
  let rec go i =
    if i + w > n then None
    else if String.sub (lowercase (String.sub s i w)) 0 w = word then
      let before_ok = i = 0 || (not ((fun c -> (c>='a'&&c<='z')||(c>='A'&&c<='Z')||(c>='0'&&c<='9')) s.[i - 1]) && s.[i - 1] <> '_') in
      let after_ok = i + w >= n || (not ((fun c -> (c>='a'&&c<='z')||(c>='A'&&c<='Z')||(c>='0'&&c<='9')) s.[i + w]) && s.[i + w] <> '_') in
      if before_ok && after_ok then Some i else go (i + 1)
    else go (i + 1)
  in
  go from

let skip_ws s i =
  let n = String.length s in
  let rec go i =
    if i < n && (s.[i] = ' ' || s.[i] = '\t' || s.[i] = '\n' || s.[i] = '\r') then go (i + 1) else i
  in
  go i

let read_pascal_string s i =
  (* s.[i] = '\'' *)
  let buf = Buffer.create 16 in
  let n = String.length s in
  let rec go j =
    if j >= n then fail "unterminated PasCard test name"
    else if s.[j] = '\'' then
      if j + 1 < n && s.[j + 1] = '\'' then (
        Buffer.add_char buf '\'';
        go (j + 2))
      else (Buffer.contents buf, j + 1)
    else (
      Buffer.add_char buf s.[j];
      go (j + 1))
  in
  go (i + 1)

let extract_pascard source =
  let n = String.length source in
  let segments = ref [] in
  let cases = ref [] in
  let last_kept = ref 0 in
  let pos = ref 0 in
  let next_block from =
    let t = find_word_ci source ~word:"test" from in
    let pr = find_word_ci source ~word:"property" from in
    match (t, pr) with
    | None, None -> None
    | Some x, None -> Some (x, false)
    | None, Some x -> Some (x, true)
    | Some x, Some y -> if x < y then Some (x, false) else Some (y, true)
  in
  let rec loop () =
    match next_block !pos with
    | None -> Ok ()
    | Some (at, is_prop) ->
        let kw_len = if is_prop then 8 else 4 in
        let i = skip_ws source (at + kw_len) in
        if i >= n || source.[i] <> '\'' then (
          pos := at + kw_len;
          loop ())
        else begin
          set_curpos_at source i;
          let name, j = read_pascal_string source i in
          let j = skip_ws source j in
          let vars, j =
            if is_prop then (
              if j >= n || source.[j] <> '(' then
                fail "PasCard property wants (vars)";
              let depth = ref 0 and k = ref j and close = ref None in
              while !k < n && !close = None do
                (match source.[!k] with
                | '(' -> incr depth
                | ')' ->
                    decr depth;
                    if !depth = 0 then close := Some !k
                | _ -> ());
                incr k
              done;
              match !close with
              | None -> fail "unterminated PasCard property vars"
              | Some c ->
                  (parse_vars (String.sub source (j + 1) (c - j - 1)), c + 1))
            else ([], j)
          in
          let j = skip_ws source j in
          if
            not
              (j + 5 <= n
               && String.sub (lowercase (String.sub source j 5)) 0 5 = "begin")
          then fail "PasCard test block without begin";
          set_curpos_at source at;
          let body_start = j + 5 in
          (* find matching end (nesting-aware) *)
          let rec find_end k depth =
            if k >= n then fail "PasCard test block without end;"
            else
              let b = find_word_ci source ~word:"begin" k in
              let e = find_word_ci source ~word:"end" k in
              match (b, e) with
              | Some bb, Some ee when bb < ee ->
                  if depth = 0 then find_end (bb + 5) 1
                  else find_end (bb + 5) (depth + 1)
              | _, Some ee ->
                  if depth = 0 then ee else find_end (ee + 3) (depth - 1)
              | _ -> fail "PasCard test block without end;"
          in
          set_curpos_at source body_start;
          let end_at = find_end body_start 0 in
          let after = skip_ws source (end_at + 3) in
          let block_end =
            if after < n && source.[after] = ';' then after + 1 else end_at + 3
          in
          let body = String.sub source body_start (end_at - body_start) in
          let stmts = stmts_of_core_strings (String.split_on_char ';' body) in
          let case = finish_case ~is_property:is_prop name vars stmts in
          segments :=
            (let kept_seg = String.sub source !last_kept (at - !last_kept) in
             let block =
               String.sub source at (block_end - at)
             in
             let blanks =
               let c = ref 0 in
             String.iter (fun ch -> if ch = '\n' then incr c) block;
             String.make !c '\n'
             in
             kept_seg ^ blanks)
            :: !segments;
          cases := case :: !cases;
          last_kept := block_end;
          pos := block_end;
          loop ()
        end
  in
  (try loop () with Parse_error e -> fail e)
  |> fun _ ->
  let tail = String.sub source !last_kept (n - !last_kept) in
  Ok
    ( String.concat "" (List.rev !segments @ [ tail ]),
      { cases = List.rev !cases } )

(* ---------- AdaBasic ---------- *)

let extract_adabasic source =
  let ls = lines_of source in
  let kept = ref [] in
  let cases = ref [] in
  let cur = ref None in
  let flush () =
    match !cur with
    | None -> ()
    | Some (name, vars, stmts_rev, is_prop) ->
        cases := finish_case ~is_property:is_prop name vars (List.rev stmts_rev) :: !cases;
        cur := None
  in
  let line_idx = ref 0 in
  let located msg = located_message msg in
  let rec loop = function
    | [] -> (
        match !cur with
        | None -> Ok ()
        | Some _ -> Error (located "AdaBasic TEST/PROPERTY without END TEST/END PROPERTY"))
    | line :: rest -> (
        incr line_idx;
        set_curpos !line_idx (leading_col0 line);
        let t = trim line in
        let lt = lowercase t in
        match !cur with
        | None when starts_with_ci lt "test \"" || starts_with_ci lt "test '" -> (
            let q = t.[5] in
            (match String.index_from_opt t 6 q with
            | None -> Error (located "unterminated AdaBasic TEST name")
            | Some j ->
                let name = String.sub t 6 (j - 6) in
                kept := "" :: !kept;
                cur := Some (name, [], [], false);
                loop rest))
        | None when starts_with_ci lt "property \"" || starts_with_ci lt "property '" -> (
            let q = t.[9] in
            (match String.index_from_opt t 10 q with
            | None -> Error (located "unterminated AdaBasic PROPERTY name")
            | Some j ->
                let name = String.sub t 10 (j - 10) in
                let tail = trim (String.sub t (j + 1) (String.length t - j - 1)) in
                if not (starts_with_ci tail "forall") then
                  Error (located "AdaBasic PROPERTY wants FORALL")
                else
                  let vars_str = trim (String.sub tail 6 (String.length tail - 6)) in
                  kept := "" :: !kept;
                  cur := Some (name, parse_vars vars_str, [], true);
                  loop rest))
        | Some _ when starts_with_ci lt "end test" || starts_with_ci lt "end property" ->
            kept := "" :: !kept;
            flush ();
            loop rest
        | Some (name, vars, stmts, is_prop) ->
            kept := "" :: !kept;
            (match parse_core_stmt t with
            | None -> loop rest
            | Some st ->
                cur := Some (name, vars, st :: stmts, is_prop);
                loop rest)
        | None ->
            kept := line :: !kept;
            loop rest)
  in
  match loop ls with
  | Error e -> Error e
  | Ok () ->
      let stripped = String.concat "\n" (List.rev !kept) in
      Ok (stripped, { cases = List.rev !cases })

(* ---------- CardaLog ---------- *)

let convert_clog_pred s =
  let s = trim s in
  if s = "" then None
  else if starts_with_ci s "set(" && s.[String.length s - 1] = ')' then (
    let inner = String.sub s 4 (String.length s - 5) in
    match split_top_level ~sep:',' inner with
    | [ f; lit ] -> Some (Printf.sprintf "SET %s = %s" (trim f) (trim lit))
    | _ -> fail (Printf.sprintf "bad set/2 %S" s))
  else if starts_with_ci s "expect(" && s.[String.length s - 1] = ')' then (
    let inner = String.sub s 7 (String.length s - 8) in
    match split_top_level ~sep:',' inner with
    | [ w ] -> Some (Printf.sprintf "EXPECT %s" (trim w))
    | [ "budget"; cpu ] -> Some (Printf.sprintf "EXPECT BUDGET <= %s" (trim cpu))
    | [ "budget"; cpu; mem ] -> Some (Printf.sprintf "EXPECT BUDGET <= (%s, %s)" (trim cpu) (trim mem))
    | _ -> fail (Printf.sprintf "bad expect %S" s))
  else fail (Printf.sprintf "unknown CardaLog test predicate %S" s)

let extract_cardalog source =
  let n = String.length source in
  let is_test_start i =
    i = 0 || source.[i - 1] = '\n'
  in
  let at_kw i kw =
    let w = String.length kw in
    i + w + 1 <= n && String.sub source i w = kw && source.[i + w] = '('
  in
  let segments = ref [] in
  let cases = ref [] in
  let pos = ref 0 in
  let last_kept = ref 0 in
  let rec loop () =
    if !pos >= n then Ok ()
    else if is_test_start !pos && (at_kw !pos "test" || at_kw !pos "property") then (
      let is_prop = at_kw !pos "property" in
      let kw_len = if is_prop then 8 else 4 in
      let open_paren = !pos + kw_len in
      (* find matching close paren of header *)
      let depth = ref 0 and k = ref open_paren and close_ok = ref false in
      while !k < n && not !close_ok do
        (match source.[!k] with
        | '(' -> incr depth
        | ')' ->
            decr depth;
            if !depth = 0 then close_ok := true
        | _ -> ());
        if not !close_ok then incr k
      done;
      if not !close_ok then (
        set_curpos_at source !pos;
        Error (located_message "unterminated CardaLog test header"))
      else begin
        let header = String.sub source (open_paren + 1) (!k - open_paren - 1) in
        let name, vars =
          if is_prop then (
            match split_top_level ~sep:',' header with
            | name_part :: var_parts ->
                let vars_str =
                  let joined = String.concat "," var_parts in
                  let joined = trim joined in
                  if String.length joined >= 2 && joined.[0] = '['
                     && joined.[String.length joined - 1] = ']'
                  then String.sub joined 1 (String.length joined - 2)
                  else joined
                in
                (trim name_part, parse_vars vars_str)
            | [] -> fail "bad CardaLog property header")
          else (trim (strip_suffix_char header ','), [])
        in
        set_curpos_at source !pos;
        let k2 = skip_ws source (!k + 1) in
        if k2 + 1 >= n || String.sub source k2 2 <> ":-" then (
          set_curpos_at source k2;
          Error (located_message "CardaLog test wants :- body"))
        else begin
          let body_start = k2 + 2 in
          (* clause ends at '.' at depth 0 followed by ws/eof; every
             iteration strictly advances [m] (incl. bracket branches) *)
          let pd = ref 0 and bd = ref 0 and m = ref body_start and found = ref None in
          while !m < n && !found = None do
            (match source.[!m] with
            | '(' -> incr pd
            | ')' -> decr pd
            | '[' -> incr bd
            | ']' -> decr bd
            | '.' when !pd = 0 && !bd = 0 ->
                let nxt = if !m + 1 < n then Some source.[!m + 1] else None in
                (match nxt with
                | None -> found := Some !m
                | Some c when c = ' ' || c = '\t' || c = '\n' || c = '\r' -> found := Some !m
                | _ -> ())
            | _ -> ());
            incr m
          done;
          match !found with
          | None -> (
              set_curpos_at source body_start;
              Error
                (located_message
                   "CardaLog test clause without terminating ."))
          | Some dot ->
              let body = String.sub source body_start (dot - body_start) in
              let stmts =
                List.filter_map convert_clog_pred (split_top_level ~sep:',' body)
                |> stmts_of_core_strings
              in
              let case = finish_case ~is_property:is_prop name vars stmts in
              set_curpos_at source !pos;
              segments :=
                (let kept_seg =
                   String.sub source !last_kept (!pos - !last_kept)
                 in
                 let block = String.sub source !pos (dot + 1 - !pos) in
                 let blanks =
                   let c = ref 0 in
                   String.iter (fun ch -> if ch = '\n' then incr c) block;
                   String.make !c '\n'
                 in
                 kept_seg ^ blanks)
                :: !segments;
              cases := case :: !cases;
              pos := dot + 1;
              last_kept := dot + 1;
              loop ()
        end
      end)
    else (
      pos := !pos + 1;
      loop ())
  in
  match (try loop () with Parse_error e -> Error e) with
  | Error e -> Error e
  | Ok () ->
      let tail = String.sub source !last_kept (n - !last_kept) in
      Ok
        ( String.concat "" (List.rev !segments @ [ tail ]),
          { cases = List.rev !cases } )

(* ---------- Karda ---------- *)

let extract_karda source =
  let n = String.length source in
  let segments = ref [] in
  let cases = ref [] in
  let last_kept = ref 0 in
  let pos = ref 0 in
  let kw_at i =
    (* i points at '/'; returns (is_prop, open_bracket) or None *)
    if i + 6 <= n && String.sub source i 6 = "/prop[" then Some (true, i + 6)
    else if i + 6 <= n && String.sub source i 6 = "/test[" then Some (false, i + 6)
    else None
  in
  let only_ws_before_on_line i =
    let j = ref (i - 1) in
    let ok = ref true in
    while !j >= 0 && source.[!j] <> '\n' do
      if source.[!j] <> ' ' && source.[!j] <> '\t' && source.[!j] <> '\r' then
        ok := false;
      decr j
    done;
    !ok
  in
  let close_of open_bracket =
    (* every iteration strictly advances [k], incl. bracket branches *)
    let depth = ref 1 and k = ref open_bracket and found = ref None in
    while !k < n && !found = None do
      (match source.[!k] with
      | '[' -> incr depth
      | ']' ->
          decr depth;
          if !depth = 0 then found := Some !k
      | _ -> ());
      incr k
    done;
    !found
  in
  let case_of_content is_prop content =
    match split_top_level ~sep:';' content with
    | [] -> fail "empty Karda test annotation"
    | name_raw :: rest_segs ->
        let name = trim name_raw in
        let vars = ref [] in
        let stmts = ref [] in
        List.iter
          (fun seg ->
            let seg = trim seg in
            if seg = "" then ()
            else if starts_with_ci seg "set[" && seg.[String.length seg - 1] = ']' then (
              let inner = String.sub seg 4 (String.length seg - 5) in
              match split_top_level ~sep:';' inner with
              | [ f; lit ] -> (
                  match
                    parse_core_stmt
                      (Printf.sprintf "SET %s = %s" (trim f) (trim lit))
                  with
                  | Some st -> stmts := st :: !stmts
                  | None -> ())
              | _ -> fail (Printf.sprintf "bad Karda set %S" seg))
            else if
              starts_with_ci seg "expect["
              && seg.[String.length seg - 1] = ']'
            then (
              let inner = String.sub seg 7 (String.length seg - 8) in
              let parts = List.map trim (split_top_level ~sep:';' inner) in
              let core =
                match parts with
                | [ w ] -> Printf.sprintf "EXPECT %s" w
                | [ "budget"; cpu ] ->
                    Printf.sprintf "EXPECT BUDGET <= %s" cpu
                | [ "budget"; cpu; mem ] ->
                    Printf.sprintf "EXPECT BUDGET <= (%s, %s)" cpu mem
                | _ -> fail (Printf.sprintf "bad Karda expect %S" seg)
              in
              match parse_core_stmt core with
              | Some st -> stmts := st :: !stmts
              | None -> ())
            else if String.contains seg ':' then vars := parse_vars seg @ !vars
            else fail (Printf.sprintf "unknown Karda test segment %S" seg))
          rest_segs;
        finish_case ~is_property:is_prop name (List.rev !vars) (List.rev !stmts)
  in
  let rec loop () =
    if !pos >= n then Ok ()
    else if source.[!pos] = '/' && only_ws_before_on_line !pos then (
      match kw_at !pos with
      | None ->
          incr pos;
          loop ()
      | Some (is_prop, open_bracket) -> (
          match close_of open_bracket with
          | None -> (
              set_curpos_at source !pos;
              Error (located_message "Karda /test[...] without closing ]"))
          | Some close_at ->
              let content =
                String.sub source open_bracket (close_at - open_bracket)
              in
              set_curpos_at source !pos;
              let case = case_of_content is_prop content in
              segments :=
                (let kept_seg =
                   String.sub source !last_kept (!pos - !last_kept)
                 in
                 let block =
                   String.sub source !pos (close_at + 1 - !pos)
                 in
                 let blanks =
                   let c = ref 0 in
                   String.iter (fun ch -> if ch = '\n' then incr c) block;
                   String.make !c '\n'
                 in
                 kept_seg ^ blanks)
                :: !segments;
              cases := case :: !cases;
              last_kept := close_at + 1;
              pos := close_at + 1;
              loop ()))
    else (
      incr pos;
      loop ())
  in
  match (try loop () with Parse_error e -> Error e) with
  | Error e -> Error e
  | Ok () ->
      let tail = String.sub source !last_kept (n - !last_kept) in
      Ok
        ( String.concat "" (List.rev !segments @ [ tail ]),
          { cases = List.rev !cases } )

(* SQL comments carry test metadata without extending the executable grammar.
   Keep the original bytes: the SQL lexer already ignores these comments, so
   source maps and compile output are identical with and without extraction. *)
let extract_cardaql source =
  let cases = ref [] and current = ref None in
  List.iteri (fun idx raw_line ->
    set_curpos (idx + 1) (leading_col0 raw_line);
    let line = trim raw_line in
    if String.starts_with ~prefix:"-- @" line then begin
      let annotation = String.sub line 4 (String.length line - 4) |> trim in
      let lower = lowercase annotation in
      if starts_with_ci lower "test " then begin
        if !current <> None then fail "nested CardaQL test annotation";
        let text = String.sub annotation 5 (String.length annotation - 5) |> trim in
        let n = String.length text in
        if n < 2 || text.[0] <> '\'' || text.[n-1] <> '\'' then
          fail "CardaQL -- @test requires a quoted name";
        current := Some (String.sub text 1 (n-2), [])
      end else if lower = "end" then begin
        match !current with
        | None -> fail "CardaQL -- @end without -- @test"
        | Some (name, stmts) ->
            cases := finish_case ~is_property:false name [] (List.rev stmts) :: !cases;
            current := None
      end else begin
        match !current with
        | None -> fail "CardaQL test statement outside -- @test"
        | Some (name, stmts) ->
            match parse_core_stmt annotation with
            | None -> ()
            | Some stmt -> current := Some (name, stmt :: stmts)
      end
    end) (lines_of source);
  if !current <> None then fail "CardaQL -- @test without -- @end";
  Ok (source, { cases = List.rev !cases })

(* uplC inline tests are [#pragma test] directives (the same payloads
   the C preprocessor retains in the pragma list). They are inert for code
   generation, so extraction keeps the original source bytes and reuses
   [parse_uplc_pragma] (the same route the uplcc CLI test command uses
   via [Uplc_c_pragmas.tests]). *)
let extract_uplc_c source =
  let cases = ref [] in
  List.iteri
    (fun idx raw_line ->
      set_curpos (idx + 1) (leading_col0 raw_line);
      let line = trim raw_line in
      let prefix = "#pragma test" in
      if String.starts_with ~prefix line then
        let payload =
          trim (String.sub line (String.length prefix)
                  (String.length line - String.length prefix))
        in
        match parse_uplc_pragma payload with
        | Ok case -> cases := case :: !cases
        | Error msg -> fail msg)
    (lines_of source);
  Ok (source, { cases = List.rev !cases })

(* SPADA inline tests are Ada line-comment annotations
   ([-- @test 'name'] ... [-- @end]), mirroring the CardaQL route.
   Keep the original bytes: the Ada lexer already ignores these
   comments, so source maps and compile output are identical with
   and without extraction. *)
let extract_spada source =
  let cases = ref [] and current = ref None in
  List.iteri (fun idx raw_line ->
    set_curpos (idx + 1) (leading_col0 raw_line);
    let line = trim raw_line in
    if String.starts_with ~prefix:"-- @" line then begin
      let annotation = String.sub line 4 (String.length line - 4) |> trim in
      let lower = lowercase annotation in
      if starts_with_ci lower "test " then begin
        if !current <> None then fail "nested SPADA test annotation";
        let text = String.sub annotation 5 (String.length annotation - 5) |> trim in
        let n = String.length text in
        if n < 2 || text.[0] <> '\'' || text.[n-1] <> '\'' then
          fail "SPADA -- @test requires a quoted name";
        current := Some (String.sub text 1 (n-2), [])
      end else if lower = "end" then begin
        match !current with
        | None -> fail "SPADA -- @end without -- @test"
        | Some (name, stmts) ->
            cases := finish_case ~is_property:false name [] (List.rev stmts) :: !cases;
            current := None
      end else begin
        match !current with
        | None -> fail "SPADA test statement outside -- @test"
        | Some (name, stmts) ->
            match parse_core_stmt annotation with
            | None -> ()
            | Some stmt -> current := Some (name, stmt :: stmts)
      end
    end) (lines_of source);
  if !current <> None then fail "SPADA -- @test without -- @end";
  Ok (source, { cases = List.rev !cases })

(* Forthano/LamAda/LinAda/AdaTalk inline tests are comment annotations
   in each language's own line-comment idiom ([\\ @test 'name'],
   [; @test ...], [// @test ...], [" @test ... "]), mirroring the
   SPADA/CardaQL route. Keep the original bytes: every frontend lexer
   already ignores these comments, so source maps and compile output
   are identical with and without extraction. [~trailing_quote] strips
   the closing double quote of AdaTalk's quoted comments. *)
let extract_annotated ~prefix ~label ~trailing_quote source =
  let cases = ref [] and current = ref None in
  (* [@theorem] blocks belong to [<lang> blaster] (see
     [Blaster_family.scan_annotated]); skip them here so a source may
     carry both annotation kinds. *)
  let in_theorem = ref false in
  let plen = String.length prefix in
  List.iteri (fun idx raw_line ->
      set_curpos (idx + 1) (leading_col0 raw_line);
      let line = trim raw_line in
      if String.starts_with ~prefix line then begin
        let raw =
          String.sub line plen (String.length line - plen) |> trim
        in
        let raw =
          if trailing_quote && String.length raw > 0
             && raw.[String.length raw - 1] = '"' then
            trim (String.sub raw 0 (String.length raw - 1))
          else raw
        in
        let lower = lowercase raw in
        if !in_theorem then begin
          if lower = "end" then in_theorem := false
        end else if starts_with_ci lower "theorem " then begin
          (* Quoted [@theorem 'Name'] starts a Blaster block to skip;
             an unquoted mention is prose and opens nothing. *)
          let text =
            String.sub raw 8 (String.length raw - 8) |> trim
          in
          if String.length text >= 1 && text.[0] = '\'' then
            in_theorem := true
        end else if starts_with_ci lower "test " then begin
          if !current <> None then
            fail (label ^ " nested test annotation");
          let text =
            String.sub raw 5 (String.length raw - 5) |> trim
          in
          let n = String.length text in
          (* An unquoted [@test ...] line is prose mentioning tests
             (e.g. LinAda's vesting example header), not an annotation:
             ignore it. A following [@set] outside a block still fails
             loudly below. *)
          if n >= 1 && text.[0] = '\'' then begin
            if n < 2 || text.[n - 1] <> '\'' then
              fail (label ^ " @test requires a quoted name");
            current := Some (String.sub text 1 (n - 2), [])
          end
        end else if lower = "end" then begin
          match !current with
          | None -> fail (label ^ " -- @end without -- @test")
          | Some (name, stmts) ->
              cases :=
                finish_case ~is_property:false name [] (List.rev stmts)
                :: !cases;
              current := None
        end else begin
          match !current with
          | None -> fail (label ^ " test statement outside @test")
          | Some (name, stmts) -> (
              match parse_core_stmt raw with
              | None -> ()
              | Some stmt -> current := Some (name, stmt :: stmts))
        end
      end) (lines_of source);
  if !current <> None then fail (label ^ " @test without @end");
  Ok (source, { cases = List.rev !cases })

let extract_forthano = extract_annotated ~prefix:"\\ @" ~label:"Forthano"
  ~trailing_quote:false
let extract_lamada = extract_annotated ~prefix:"; @" ~label:"LamAda"
  ~trailing_quote:false
let extract_linada = extract_annotated ~prefix:"// @" ~label:"LinAda"
  ~trailing_quote:false
let extract_adatalk = extract_annotated ~prefix:"\" @" ~label:"AdaTalk"
  ~trailing_quote:true
let extract_obj_uplc =
  extract_annotated ~prefix:"// @" ~label:"Obj-uplC" ~trailing_quote:false

(* ---------- entry ---------- *)

let extract lang source =
  cur_line := 0;
  cur_col0 := 0;
  try
    match lang with
    | Caboll -> extract_cabol source
    | Pascard -> extract_pascard source
    | Adabasic -> extract_adabasic source
    | Cardalog -> extract_cardalog source
    | Karda -> extract_karda source
    | Cardaql -> extract_cardaql source
    | Uplc_c -> extract_uplc_c source
    | Spada -> extract_spada source
    | Forthano -> extract_forthano source
    | Lamada -> extract_lamada source
    | Linada -> extract_linada source
    | Adatalk -> extract_adatalk source
    | Obj_uplc -> extract_obj_uplc source
  with Parse_error e -> Error e

(* ---------- pretty printing ---------- *)

let bound_string = function
  | Plutus_gen.Neg_inf -> "-inf"
  | Plutus_gen.Pos_inf -> "+inf"
  | Plutus_gen.Finite (t, closed) ->
      Printf.sprintf "%s%s" (Z.to_string t) (if closed then "[]" else ")")

let rec pp_literal = function
  | LInt n -> string_of_int n
  | LBytes bs -> "0x" ^ bytes_to_hex bs
  | LList xs -> "[" ^ String.concat ", " (List.map pp_literal xs) ^ "]"
  | LValue v ->
      if v = Plutus_gen.value_empty then "ada(0)"
      else
        "value("
        ^ String.concat ", "
            (List.concat_map
               (fun (p, toks) ->
                 List.map
                   (fun (t, q) ->
                     Printf.sprintf "0x%s/0x%s=%s" (bytes_to_hex p) (bytes_to_hex t)
                       (Z.to_string q))
                   toks)
               v)
        ^ ")"
  | LValidity vr ->
      Printf.sprintf "validity(%s, %s)" (bound_string vr.lower) (bound_string vr.upper)

let pp_assignments lang assigns =
  List.map
    (fun (f, lit) ->
      let lv = pp_literal lit in
      match lang with
      | Caboll -> Printf.sprintf "SET %s = %s." (String.uppercase_ascii f) lv
      | Pascard -> Printf.sprintf "set %s = %s;" f lv
      | Adabasic -> Printf.sprintf "SET %s = %s" (String.uppercase_ascii f) lv
      | Cardalog -> Printf.sprintf "set(%s, %s)" f lv
      | Karda -> Printf.sprintf "set[%s;%s]" f lv
      | Cardaql -> Printf.sprintf "-- @set %s = %s" f lv
      | Uplc_c -> Printf.sprintf "SET %s = %s;" f lv
      | Spada -> Printf.sprintf "-- @set %s = %s" f lv
      | Forthano -> Printf.sprintf "\\ @set %s = %s" f lv
      | Lamada -> Printf.sprintf "; @set %s = %s" f lv
      | Linada -> Printf.sprintf "// @set %s = %s" f lv
      | Adatalk -> Printf.sprintf "\" @set %s = %s \"" f lv
      | Obj_uplc -> Printf.sprintf "// @set %s = %s" f lv)
    assigns
