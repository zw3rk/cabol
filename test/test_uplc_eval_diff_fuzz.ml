(** Lane D — differential UPLC evaluator fuzz & proptest suite.

    Compares, on exact normalized resulting values (not merely
    accept/reject):

    - [Eval_reference] (the recursive reference evaluator) against
      [pluc] 0.2.0 (per-case contained subprocess; ~25 ms/case, so the
      default battery + 500 random cases finish in well under a
      minute) and, where aiken 1.1.17 supports the construct, against
      [aiken uplc eval];
    - [Dap_engine] (the steppable CEK) against [Eval_reference] on
      verdicts and final values, and against [pluc --costs-stdout] on
      exact @(cpu, mem)@: [Dap_engine] charges Cardano-exact Plutus
      V3 pricing (startup 100/100, 16_000/100 per entered CEK node,
      plus each saturated builtin's pinned cost at its argument
      machine sizes; see [Plutus_v3_cost_model]), so terminating
      cases must match [pluc] with delta 0. Failing cases print no
      [pluc] cost line and are counted separately
      ([cost_error_nocost]). A calibration suite additionally runs
      the real [comparison/v3-bench] CABOL contracts
      (vesting/escrow/minting/auction) through both engines.

    Sources of truth pinned by the audit (see [lode/STATE.md]):

    - [Uplc_ast] terms: Var (named/De Bruijn), Lambda, Apply, Delay,
      Force, Error, Builtin, Constant, Constr, Case (PV11/UPLC 1.1.0).
      Textual syntax for both oracles is
      [(program 1.1.0 <term>)] with application as nested brackets
      [[f a] b], [Case]/[Constr] branches and fields space-separated
      (brackets there would parse as one application).
    - [Eval_reference] implements every [default_fun] in the arity
      table (all Plutus V3 + PV11 builtins incl. bitwise, BLS x17,
      expModInteger, dropList, lookupCoin/unValueData) and all term
      forms. [Dap_engine] mirrors it transition-for-transition over
      the shared [saturate_builtin], with its own continuation stack.
    - [aiken uplc eval] 1.1.17 gaps (probed): [Case] on builtin
      constants fails ("attempted to case a non-const") while
      [Case] on [Constr] works; [dropList] and [expModInteger]
      panic (exit 101); a bare [Value]/[MlResult]/BLS-element final
      fails to unlift; out-of-i64 slice/shift/rotate amounts wrap
      instead of failing. Such cases are bucketed as
      aiken-unsupported, never as evaluator failures.

    Known [pluc] divergences (not evaluator bugs): [G1_add(P,P)] and
    [G2_add(P,P)] yield infinity under pinned [pluc] instead of [2P]
    (the G2 case is the divergence documented in
    [test_eval_crypto_parity]); the reference evaluator follows
    canonical BLS arithmetic via blst. Terms exhibiting the doubling
    pattern are bucketed separately. Bare [MlResult] finals are
    compared by class only (tower-basis byte encodings differ across
    implementations; exact values are compared through
    [finalVerify]).

    Environment overrides:

    - [UPLC_FUZZ_CASES]: number of seeded random cases (default 500).
    - [UPLC_FUZZ_SEED]: RNG seed (default 20261217).
    - [UPLC_FUZZ_NO_EXTERNAL=1]: skip [pluc]/[aiken] (internal
      [Eval_reference] vs [Dap_engine] only — for environments
      without the nix oracles).
    - [UPLC_FUZZ_AIKEN=0]: skip [aiken] cross-checks.

    Every divergence is shrunk to a minimal counterexample by the
    structural shrinker below before being reported. Regression
    cases for each fixed evaluator bug are labelled [regression:]. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module E = Cabol_backend.Eval_reference
module Pluc = Cabol_backend.Pluc_process
module DE = Cabol_dap.Dap_engine
module DC = Cabol_dap.Dap_compile

(* ------------------------------------------------------------------ *)
(* Small helpers                                                       *)
(* ------------------------------------------------------------------ *)

let env_int name ~default =
  match Sys.getenv_opt name with
  | None -> default
  | Some s -> (match int_of_string_opt s with Some n -> n | None -> default)

let fuzz_cases = max 0 (env_int "UPLC_FUZZ_CASES" ~default:500)
let fuzz_seed = env_int "UPLC_FUZZ_SEED" ~default:20261217
let no_external = Sys.getenv_opt "UPLC_FUZZ_NO_EXTERNAL" = Some "1"
let aiken_enabled = Sys.getenv_opt "UPLC_FUZZ_AIKEN" <> Some "0"

let hex_of_bytes bs =
  let buf = Buffer.create (Bytes.length bs * 2) in
  Bytes.iter (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c))) bs;
  Buffer.contents buf

let bytes_of_hex hex =
  let n = String.length hex in
  Bytes.init (n / 2) (fun i ->
      let v c =
        if c >= '0' && c <= '9' then Char.code c - Char.code '0'
        else if c >= 'a' && c <= 'f' then 10 + Char.code c - Char.code 'a'
        else if c >= 'A' && c <= 'F' then 10 + Char.code c - Char.code 'A'
        else 0
      in
      Char.chr ((v hex.[2 * i] * 16) + v hex.[2 * i + 1]))

(** xorshift64* — deterministic across runs and platforms. *)
type rng = { mutable state : Int64.t }

let rng_create seed =
  let s = Int64.logxor (Int64.of_int seed) 0x9E3779B97F4A7C15L in
  { state = if s = 0L then 1L else s }

let rng_next r =
  let x = ref r.state in
  x := Int64.logxor !x (Int64.shift_left !x 13);
  x := Int64.logxor !x (Int64.shift_right_logical !x 7);
  x := Int64.logxor !x (Int64.shift_left !x 17);
  r.state <- !x;
  !x

let rng_int r n =
  if n <= 0 then 0
  else Int64.(to_int (rem (abs (rng_next r)) (of_int n)))

let rng_bool r p =
  (* p in [0,100] *)
  rng_int r 100 < p

let rng_pick r xs =
  match xs with
  | [] -> failwith "rng_pick: empty"
  | _ -> List.nth xs (rng_int r (List.length xs))

let fresh_counter = ref 0

let fresh_name base =
  let n = !fresh_counter in
  incr fresh_counter;
  U.Name (base, n)

(* UTF-8 decoding to codepoints (for canonical string keys). *)
let codepoints_of_utf8 s =
  let n = String.length s in
  let cont i = i < n && Char.code s.[i] land 0xC0 = 0x80 in
  let b i = Char.code s.[i] in
  let rec go i acc =
    if i >= n then Some (List.rev acc)
    else
      let c = b i in
      if c < 0x80 then go (i + 1) (c :: acc)
      else if c < 0xE0 && c >= 0xC2 && cont (i + 1) then
        go (i + 2) (((c land 0x1F) lsl 6) lor (b (i + 1) land 0x3F) :: acc)
      else if c < 0xF0 && c >= 0xE0 && cont (i + 1) && cont (i + 2) then
        go (i + 3)
          ((((c land 0x0F) lsl 12) lor ((b (i + 1) land 0x3F) lsl 6)
            lor (b (i + 2) land 0x3F))
          :: acc)
      else if c < 0xF5 && c >= 0xF0 && cont (i + 1) && cont (i + 2) && cont (i + 3) then
        go (i + 4)
          ((((c land 0x07) lsl 18) lor ((b (i + 1) land 0x3F) lsl 12)
            lor ((b (i + 2) land 0x3F) lsl 6) lor (b (i + 3) land 0x3F))
          :: acc)
      else None
  in
  match go 0 [] with
  | None -> None
  | Some cps ->
      (* Surrogate halves decode structurally; reject them here so the
         canonical key never equates distinct byte strings. *)
      if List.exists (fun cp -> cp >= 0xD800 && cp <= 0xDFFF) cps then None
      else Some cps

(** Canonical string literal body: escapes + decimal codepoints for
    everything non-printable-ASCII. Shared by both key sides. *)
let canon_string_body_of_codepoints cps =
  let buf = Buffer.create 32 in
  List.iter
    (fun cp ->
      match cp with
      | 0x22 -> Buffer.add_string buf "\\\""
      | 0x5C -> Buffer.add_string buf "\\\\"
      | 0x0A -> Buffer.add_string buf "\\n"
      | 0x0D -> Buffer.add_string buf "\\r"
      | 0x09 -> Buffer.add_string buf "\\t"
      | _ when cp >= 0x20 && cp < 0x7F -> Buffer.add_char buf (Char.chr cp)
      | _ -> Buffer.add_string buf (Printf.sprintf "\\%d" cp))
    cps;
  Buffer.contents buf

(* ------------------------------------------------------------------ *)
(* Textual UPLC printer (for [pluc]/[aiken])                            *)
(*                                                                     *)
(* Application is nested brackets [[f a] b]; [Case] branches and      *)
(* [Constr] fields are space-separated (a bracketed list there        *)
(* parses as a single application). Constants use pluc's output       *)
(* grammar, which both oracles accept on input.                       *)
(* ------------------------------------------------------------------ *)

let escape_string_for_text s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\%d" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

let rec ty_text = function
  | U.TyInteger -> "integer"
  | U.TyByteString -> "bytestring"
  | U.TyString -> "string"
  | U.TyUnit -> "unit"
  | U.TyBool -> "bool"
  | U.TyData -> "data"
  | U.TyList t -> "(list " ^ ty_text t ^ ")"
  | U.TyPair (a, b) -> "(pair " ^ ty_text a ^ " " ^ ty_text b ^ ")"

let rec data_text = function
  | U.I z -> "(I " ^ Z.to_string z ^ ")"
  | U.B bs -> "(B #" ^ hex_of_bytes bs ^ ")"
  | U.DataList ds ->
      "(List [" ^ String.concat ", " (List.map data_text ds) ^ "])"
  | U.Map pairs ->
      "(Map ["
      ^ String.concat ", "
          (List.map (fun (k, v) -> "(" ^ data_text k ^ ", " ^ data_text v ^ ")") pairs)
      ^ "])"
  | U.Constr (tag, fields) ->
      "(Constr " ^ Z.to_string tag ^ " ["
      ^ String.concat ", " (List.map data_text fields)
      ^ "])"

(** Bare element rendering inside list/pair constants (pluc output
    grammar: plain scalars, [()]-cells, nested brackets). *)
let rec bare_const_text = function
  | U.Integer z -> Z.to_string z
  | U.ByteString bs -> "#" ^ hex_of_bytes bs
  | U.String s -> escape_string_for_text s
  | U.Unit -> "()"
  | U.Bool b -> if b then "True" else "False"
  | U.Data d -> data_text d
  | U.List (_, xs) ->
      "[" ^ String.concat ", " (List.map bare_const_text xs) ^ "]"
  | U.Pair (_, _, x, y) ->
      "(" ^ bare_const_text x ^ ", " ^ bare_const_text y ^ ")"

let const_text = function
  | U.Integer z -> "(con integer " ^ Z.to_string z ^ ")"
  | U.ByteString bs -> "(con bytestring #" ^ hex_of_bytes bs ^ ")"
  | U.String s -> "(con string " ^ escape_string_for_text s ^ ")"
  | U.Unit -> "(con unit ())"
  | U.Bool b -> "(con bool " ^ (if b then "True" else "False") ^ ")"
  | U.Data d -> "(con data " ^ data_text d ^ ")"
  | U.List (ty, xs) ->
      "(con (list " ^ ty_text ty ^ ") ["
      ^ String.concat ", " (List.map bare_const_text xs)
      ^ "])"
  | U.Pair (a, b, x, y) ->
      "(con (pair " ^ ty_text a ^ " " ^ ty_text b ^ ") ("
      ^ bare_const_text x ^ ", " ^ bare_const_text y ^ "))"

let name_text = function
  | U.Name (s, u) -> Printf.sprintf "%s_%d" s u
  | U.DeBruijn i -> Printf.sprintf "!%d" i

let rec term_text = function
  | U.TLocated (_, t) -> term_text t
  | U.Var n -> name_text n
  | U.Lambda (n, body) -> "(lam " ^ name_text n ^ " " ^ term_text body ^ ")"
  | U.Apply (f, x) -> "[" ^ term_text f ^ " " ^ term_text x ^ "]"
  | U.Constant c -> const_text c
  | U.Force t -> "(force " ^ term_text t ^ ")"
  | U.Delay t -> "(delay " ^ term_text t ^ ")"
  | U.Error -> "(error)"
  | U.Builtin b -> "(builtin " ^ U.string_of_builtin b ^ ")"
  | U.Constr (tag, fields) ->
      "(constr "
      ^ string_of_int tag
      ^ (match fields with
        | [] -> ""
        | _ -> " " ^ String.concat " " (List.map term_text fields))
      ^ ")"
  | U.Case (scrutinee, branches) ->
      "(case "
      ^ term_text scrutinee
      ^ (match branches with
        | [] -> ""
        | _ -> " " ^ String.concat " " (List.map term_text branches))
      ^ ")"

let program_text term = "(program 1.1.0 " ^ term_text term ^ ")"

let term_brief t =
  let s = term_text t in
  if String.length s > 300 then String.sub s 0 300 ^ "..." else s

(** Whether a term mentions De Bruijn variables (textual oracles and
    the [Dap_engine] wrapper lambda handle De Bruijn differently). *)
let rec has_debruijn = function
  | U.TLocated (_, t) -> has_debruijn t
  | U.Var (U.DeBruijn _) -> true
  | U.Var (U.Name _) -> false
  | U.Lambda (_, t) | U.Delay t | U.Force t -> has_debruijn t
  | U.Apply (f, x) -> has_debruijn f || has_debruijn x
  | U.Constr (_, fs) -> List.exists has_debruijn fs
  | U.Case (s, bs) -> has_debruijn s || List.exists has_debruijn bs
  | U.Constant _ | U.Error | U.Builtin _ -> false

(* ------------------------------------------------------------------ *)
(* S-expression parsing + canonical keys                               *)
(* ------------------------------------------------------------------ *)

type sexp =
  | SAtom of string
  | SStr of int list
  | SNode of sexp list
  | SBracket of sexp list

module Sexp_parse = struct
  type tok =
    | TLParen
    | TRParen
    | TLBrack
    | TRBrack
    | TAtom of string
    | TStr of int list

  let tokenize text =
    let n = String.length text in
    let is_space c = c = ' ' || c = '\n' || c = '\r' || c = '\t' || c = ',' in
    (* String literals become byte lists. [pluc] escapes non-printables
       as \n/\r/\t, decimal codepoints (\233, \128512) and control
       names (\NUL, \SOH, ...); [aiken] escapes bytes as \xHH. All are
       resolved to bytes here and UTF-8-decoded at canon time. *)
    let control_names =
      [ ("NUL", 0); ("SOH", 1); ("STX", 2); ("ETX", 3); ("EOT", 4);
        ("ENQ", 5); ("ACK", 6); ("BEL", 7); ("BS", 8); ("HT", 9);
        ("LF", 10); ("VT", 11); ("FF", 12); ("CR", 13); ("SO", 14);
        ("SI", 15); ("DLE", 16); ("DC1", 17); ("DC2", 18); ("DC3", 19);
        ("DC4", 20); ("NAK", 21); ("SYN", 22); ("ETB", 23); ("CAN", 24);
        ("EM", 25); ("SUB", 26); ("ESC", 27); ("FS", 28); ("GS", 29);
        ("RS", 30); ("US", 31); ("DEL", 127) ]
    in
    let utf8_bytes_of_cp cp =
      if cp < 0x80 then [ cp ]
      else if cp < 0x800 then [ 0xC0 lor (cp lsr 6); 0x80 lor (cp land 0x3F) ]
      else if cp < 0x10000 then
        [ 0xE0 lor (cp lsr 12); 0x80 lor ((cp lsr 6) land 0x3F);
          0x80 lor (cp land 0x3F) ]
      else
        [ 0xF0 lor (cp lsr 18); 0x80 lor ((cp lsr 12) land 0x3F);
          0x80 lor ((cp lsr 6) land 0x3F); 0x80 lor (cp land 0x3F) ]
    in
    let rec read_string i acc =
      if i >= n then (List.rev acc, i)
      else
        match text.[i] with
        | '"' -> (List.rev acc, i + 1)
        | '\\' ->
            if i + 1 >= n then (List.rev (92 :: acc), i + 1)
            else (
              match text.[i + 1] with
              | 'n' -> read_string (i + 2) (10 :: acc)
              | 'r' -> read_string (i + 2) (13 :: acc)
              | 't' -> read_string (i + 2) (9 :: acc)
              | '"' -> read_string (i + 2) (34 :: acc)
              | '\\' -> read_string (i + 2) (92 :: acc)
              | 'x'|'X' ->
                  let hexval c =
                    if c >= '0' && c <= '9' then Char.code c - Char.code '0'
                    else if c >= 'a' && c <= 'f' then 10 + Char.code c - Char.code 'a'
                    else if c >= 'A' && c <= 'F' then 10 + Char.code c - Char.code 'A'
                    else 0
                  in
                  if i + 3 < n then
                    read_string (i + 4)
                      ((hexval text.[i + 2] * 16) + hexval text.[i + 3] :: acc)
                  else read_string (i + 2) (Char.code 'x' :: acc)
              | '0'..'9' ->
                  let j = ref (i + 1) in
                  let v = ref 0 in
                  while !j < n && text.[!j] >= '0' && text.[!j] <= '9' do
                    v := (!v * 10) + (Char.code text.[!j] - Char.code '0');
                    incr j
                  done;
                  read_string !j (List.rev_append (utf8_bytes_of_cp !v) acc)
              | 'A'..'Z' ->
                  let j = ref (i + 1) in
                  while
                    !j < n
                    && ((text.[!j] >= 'A' && text.[!j] <= 'Z')
                        || (text.[!j] >= '0' && text.[!j] <= '9'))
                  do
                    incr j
                  done;
                  let name = String.sub text (i + 1) (!j - (i + 1)) in
                  (match List.assoc_opt name control_names with
                  | Some cp ->
                      read_string !j (List.rev_append (utf8_bytes_of_cp cp) acc)
                  | None ->
                      (* unknown name: emit its bytes literally *)
                      let rec emit k acc =
                        if k >= !j then acc
                        else emit (k + 1) (Char.code text.[k] :: acc)
                      in
                      read_string !j (emit (i + 1) acc))
              | c -> read_string (i + 2) (Char.code c :: acc))
        | c -> read_string (i + 1) (Char.code c :: acc)
    in
    let rec go i acc =
      if i >= n then List.rev acc
      else
        let c = text.[i] in
        if is_space c then go (i + 1) acc
        else if c = '(' then go (i + 1) (TLParen :: acc)
        else if c = ')' then go (i + 1) (TRParen :: acc)
        else if c = '[' then go (i + 1) (TLBrack :: acc)
        else if c = ']' then go (i + 1) (TRBrack :: acc)
        else if c = '"' then
          let cps, j = read_string (i + 1) [] in
          go j (TStr cps :: acc)
        else
          let j = ref (i + 1) in
          while
            !j < n
            && (not (is_space text.[!j]))
            && text.[!j] <> '(' && text.[!j] <> ')' && text.[!j] <> '['
            && text.[!j] <> ']' && text.[!j] <> '"'
          do
            incr j
          done;
          go !j (TAtom (String.sub text i (!j - i)) :: acc)
    in
    go 0 []

  let parse text =
    let rec parse_seq close toks wrap acc =
      match toks with
      | [] -> None
      | t :: rest when t = close -> Some (wrap (List.rev acc), rest)
      | _ -> (
          match parse_expr toks with
          | Some (sx, rest) -> parse_seq close rest wrap (sx :: acc)
          | None -> None)
    and parse_expr = function
      | [] -> None
      | TLParen :: rest -> parse_seq TRParen rest (fun xs -> SNode xs) []
      | TLBrack :: rest -> parse_seq TRBrack rest (fun xs -> SBracket xs) []
      | TAtom a :: rest -> Some (SAtom a, rest)
      | TStr cps :: rest -> Some (SStr cps, rest)
      | _ :: rest -> parse_expr rest
    in
    match parse_expr (tokenize text) with
    | Some (sx, _) -> Some sx
    | None -> None
end

(** Canonical string body from a byte list (oracle string tokens are
    byte lists after escape resolution; see [Sexp_parse]). *)
let string_body_of_bytes bs =
  let s =
    Bytes.to_string (Bytes.init (List.length bs) (fun i -> Char.chr (List.nth bs i)))
  in
  match codepoints_of_utf8 s with
  | Some cps -> canon_string_body_of_codepoints cps
  | None ->
      "#invalid:"
      ^ String.concat ""
          (List.map (fun b -> Printf.sprintf "%02x" b) bs)

let rec sexp_canon = function
  | SAtom a -> a
  | SStr bs -> "\"" ^ string_body_of_bytes bs ^ "\""
  | SNode xs -> "(" ^ String.concat " " (List.map sexp_canon xs) ^ ")"
  | SBracket xs -> "[" ^ String.concat " " (List.map sexp_canon xs) ^ "]"

let parse_sexp text = Sexp_parse.parse text

let norm_int_text a =
  try Z.to_string (Z.of_string a) with _ -> a

let lower_hex_of_hash a =
  let h =
    if String.length a > 0 && (a.[0] = '#' || a.[0] = '~') then
      String.sub a 1 (String.length a - 1)
    else if String.length a > 2 && String.sub a 0 2 = "0x" then
      String.sub a 2 (String.length a - 2)
    else a
  in
  String.lowercase_ascii h

type bty =
  | BInt
  | BBytes
  | BStr
  | BUnit
  | BBool
  | BData
  | BList of bty
  | BPair of bty * bty
  | BUnknown of string

let rec bty_of_sexp = function
  | SAtom "integer" -> BInt
  | SAtom "bytestring" -> BBytes
  | SAtom "string" -> BStr
  | SAtom "unit" -> BUnit
  | SAtom "bool" -> BBool
  | SAtom "data" -> BData
  | SAtom a -> BUnknown a
  | SNode [ SAtom "list"; t ] -> BList (bty_of_sexp t)
  | SNode [ SAtom "pair"; a; b ] -> BPair (bty_of_sexp a, bty_of_sexp b)
  | sx -> BUnknown (sexp_canon sx)

let rec tykey_of_bty = function
  | BInt -> "integer"
  | BBytes -> "bytestring"
  | BStr -> "string"
  | BUnit -> "unit"
  | BBool -> "bool"
  | BData -> "data"
  | BList t -> "(list " ^ tykey_of_bty t ^ ")"
  | BPair (a, b) -> "(pair " ^ tykey_of_bty a ^ " " ^ tykey_of_bty b ^ ")"
  | BUnknown s -> s

let rec tykey_of_uty = function
  | U.TyInteger -> "integer"
  | U.TyByteString -> "bytestring"
  | U.TyString -> "string"
  | U.TyUnit -> "unit"
  | U.TyBool -> "bool"
  | U.TyData -> "data"
  | U.TyList t -> "(list " ^ tykey_of_uty t ^ ")"
  | U.TyPair (a, b) -> "(pair " ^ tykey_of_uty a ^ " " ^ tykey_of_uty b ^ ")"

(** Bare constants in oracle output are token streams, not trees:
    a [Data] inside a list/pair constant prints as bare tokens
    ([I 1], [B #aa], [Constr 7 [...]], ...) with commas dropped by
    the tokenizer. Parse one constant from the front of a token
    stream, returning (key, rest). *)
let rec parse_data_stream (toks : sexp list) : string * sexp list =
  let all_data inner =
    let rec loop acc = function
      | [] -> List.rev acc
      | ts ->
          let k, rest = parse_data_stream ts in
          loop (k :: acc) rest
    in
    loop [] inner
  in
  let bracket_datas = function SBracket inner :: rest -> (all_data inner, rest) | _ -> ([], toks) in
  match toks with
  | SNode [ SAtom "I"; SAtom n ] :: rest -> ("dI:" ^ norm_int_text n, rest)
  | SAtom "I" :: SAtom n :: rest -> ("dI:" ^ norm_int_text n, rest)
  | SNode [ SAtom "B"; SAtom h ] :: rest -> ("dB:" ^ lower_hex_of_hash h, rest)
  | SAtom "B" :: SAtom h :: rest -> ("dB:" ^ lower_hex_of_hash h, rest)
  | SAtom "List" :: (SBracket _ :: _ as tail) ->
      let ds, rest = bracket_datas tail in
      ("dL:[" ^ String.concat "," ds ^ "]", rest)
  | SNode [ SAtom "List"; SBracket inner ] :: rest ->
      ("dL:[" ^ String.concat "," (all_data inner) ^ "]", rest)
  | SAtom "Map" :: (SBracket entries :: _ as tail) ->
      let _, rest = bracket_datas tail in
      let pair_keys =
        List.map
          (function
            | SNode kids ->
                let k, rest1 = parse_data_stream kids in
                let v, _ = parse_data_stream rest1 in
                "(" ^ k ^ "," ^ v ^ ")"
            | other -> sexp_canon other)
          entries
      in
      ("dM:[" ^ String.concat "," pair_keys ^ "]", rest)
  | SNode [ SAtom "Map"; SBracket entries ] :: rest ->
      let pair_keys =
        List.map
          (function
            | SNode kids ->
                let k, rest1 = parse_data_stream kids in
                let v, _ = parse_data_stream rest1 in
                "(" ^ k ^ "," ^ v ^ ")"
            | other -> sexp_canon other)
          entries
      in
      ("dM:[" ^ String.concat "," pair_keys ^ "]", rest)
  | SAtom "Constr" :: SAtom tag :: (SBracket _ :: _ as tail) ->
      let ds, rest = bracket_datas tail in
      ("dC:" ^ norm_int_text tag ^ ":[" ^ String.concat "," ds ^ "]", rest)
  | SNode [ SAtom "Constr"; SAtom tag; SBracket inner ] :: rest ->
      ("dC:" ^ norm_int_text tag ^ ":[" ^ String.concat "," (all_data inner) ^ "]", rest)
  | other :: rest -> ("gen:" ^ sexp_canon other, rest)
  | [] -> ("gen:<eof>", [])

let data_key_of_sexp sx = fst (parse_data_stream [ sx ])

let rec parse_const_stream (ty : bty) (toks : sexp list) : string * sexp list =
  match (ty, toks) with
  | BInt, SAtom n :: rest -> ("i:" ^ norm_int_text n, rest)
  | BBytes, SAtom h :: rest -> ("bs:" ^ lower_hex_of_hash h, rest)
  | BStr, SStr bs :: rest -> ("s:" ^ string_body_of_bytes bs, rest)
  | BStr, SAtom a :: rest -> ("s:" ^ a, rest)
  | BBool, SAtom b :: rest -> ("b:" ^ String.lowercase_ascii b, rest)
  | BUnit, SNode [] :: rest -> ("u", rest)
  | BData, _ -> parse_data_stream toks
  | BList t, SBracket inner :: rest ->
      let rec loop acc = function
        | [] -> List.rev acc
        | ts ->
            let k, rest = parse_const_stream t ts in
            loop (k :: acc) rest
      in
      ("l:" ^ tykey_of_bty t ^ ":[" ^ String.concat "," (loop [] inner) ^ "]", rest)
  | BPair (a, b), SNode kids :: rest ->
      let ka, rest1 = parse_const_stream a kids in
      let kb, _ = parse_const_stream b rest1 in
      ("p:(" ^ ka ^ "," ^ kb ^ ")", rest)
  | _, other :: rest -> ("gen:" ^ sexp_canon other, rest)
  | _, [] -> ("gen:<eof>", [])


type interp =
  | IKey of string
  | IPartial of string * string list * int

let key_of_interp = function
  | IKey k -> k
  | IPartial (name, args, forces) ->
      "bi:" ^ name ^ ":" ^ string_of_int (List.length args) ^ "@"
      ^ string_of_int forces ^ ":[" ^ String.concat "," args ^ "]"

let rec interpret_sexp sx : interp =
  match sx with
  | SNode [ SAtom "program"; _; body ] -> interpret_sexp body
  | SNode [ SAtom "con"; SAtom "integer"; SAtom n ] ->
      IKey ("i:" ^ norm_int_text n)
  | SNode [ SAtom "con"; SAtom "bytestring"; SAtom h ] ->
      IKey ("bs:" ^ lower_hex_of_hash h)
  | SNode [ SAtom "con"; SAtom "string"; SStr bs ] ->
      IKey ("s:" ^ string_body_of_bytes bs)
  | SNode [ SAtom "con"; SAtom "bool"; SAtom b ] ->
      IKey ("b:" ^ String.lowercase_ascii b)
  | SNode [ SAtom "con"; SAtom "unit"; SNode [] ] -> IKey "u"
  | SNode [ SAtom "con"; SAtom "data"; d ] -> IKey (data_key_of_sexp d)
  | SNode [ SAtom "con"; SAtom "value"; SBracket entries ] ->
      let entry_key = function
        | SNode [ SAtom cur; SBracket toks ] ->
            let tok_key = function
              | SNode [ SAtom t; SAtom n ] ->
                  "(#" ^ lower_hex_of_hash t ^ "," ^ norm_int_text n ^ ")"
              | other -> sexp_canon other
            in
            "(#" ^ lower_hex_of_hash cur ^ ",["
            ^ String.concat "," (List.map tok_key toks)
            ^ "])"
        | other -> sexp_canon other
      in
      IKey ("v:[" ^ String.concat "," (List.map entry_key entries) ^ "]")
  | SNode [ SAtom "con"; SAtom "bls12_381_G1_element"; SAtom h ] ->
      IKey ("g1:" ^ lower_hex_of_hash h)
  | SNode [ SAtom "con"; SAtom "bls12_381_G2_element"; SAtom h ] ->
      IKey ("g2:" ^ lower_hex_of_hash h)
  | SNode [ SAtom "con"; SAtom "bls12_381_mlresult"; SAtom _h ] ->
      (* Bare MlResult byte encodings differ by tower basis across
         implementations (probed: no limb permutation relates them);
         compare class here and exact values through finalVerify. *)
      IKey "ml:opaque"
  | SNode [ SAtom "con"; SNode [ SAtom "list"; ty_sx ]; SBracket elems ] ->
      let ty = bty_of_sexp ty_sx in
      let rec loop acc = function
        | [] -> List.rev acc
        | ts ->
            let k, rest = parse_const_stream ty ts in
            loop (k :: acc) rest
      in
      IKey ("l:" ^ tykey_of_bty ty ^ ":[" ^ String.concat "," (loop [] elems) ^ "]")
  | SNode [ SAtom "con"; SNode [ SAtom "pair"; a_sx; b_sx ]; SNode kids ] ->
      let ka, rest1 =
        parse_const_stream (bty_of_sexp a_sx) kids
      in
      let kb, _ = parse_const_stream (bty_of_sexp b_sx) rest1 in
      IKey ("p:(" ^ ka ^ "," ^ kb ^ ")")
  | SNode (SAtom "lam" :: _) -> IKey "closure"
  | SNode [ SAtom "builtin"; SAtom name ] -> IPartial (name, [], 0)
  | SNode [ SAtom "delay"; body ] ->
      IKey ("delay:" ^ sexp_canon body)
  | SNode [ SAtom "force"; x ] -> (
      match interpret_sexp x with
      | IPartial (name, args, forces) -> IPartial (name, args, forces + 1)
      | IKey k -> IKey ("force:(" ^ k ^ ")"))
  | SNode (SAtom "constr" :: SAtom tag :: fields) ->
      IKey
        ("constr:" ^ norm_int_text tag ^ ":("
        ^ String.concat "," (List.map (fun f -> key_of_interp (interpret_sexp f)) fields)
        ^ ")")
  | SBracket [ f; a ] -> (
      match interpret_sexp f with
      | IPartial (name, args, forces) ->
          IPartial (name, args @ [ key_of_interp (interpret_sexp a) ], forces)
      | ik ->
          IKey
            ("app:[" ^ key_of_interp ik ^ " "
            ^ key_of_interp (interpret_sexp a) ^ "]"))
  | _ -> IKey ("gen:" ^ sexp_canon sx)

let key_of_oracle_sexp sx = key_of_interp (interpret_sexp sx)

(* Internal value keys, in the same format. *)

let rec data_key_internal = function
  | U.I z -> "dI:" ^ Z.to_string z
  | U.B bs -> "dB:" ^ hex_of_bytes bs
  | U.DataList ds ->
      "dL:[" ^ String.concat "," (List.map data_key_internal ds) ^ "]"
  | U.Map pairs ->
      "dM:["
      ^ String.concat ","
          (List.map
             (fun (k, v) -> "(" ^ data_key_internal k ^ "," ^ data_key_internal v ^ ")")
             pairs)
      ^ "]"
  | U.Constr (tag, fields) ->
      "dC:" ^ Z.to_string tag ^ ":["
      ^ String.concat "," (List.map data_key_internal fields)
      ^ "]"

let rec const_key_internal = function
  | U.Integer z -> "i:" ^ Z.to_string z
  | U.ByteString bs -> "bs:" ^ hex_of_bytes bs
  | U.String s -> (
      match codepoints_of_utf8 s with
      | Some cps -> "s:" ^ canon_string_body_of_codepoints cps
      | None -> "s:#invalid:" ^ hex_of_bytes (Bytes.of_string s))
  | U.Unit -> "u"
  | U.Bool b -> "b:" ^ string_of_bool b
  | U.Data d -> data_key_internal d
  | U.List (ty, xs) ->
      "l:" ^ tykey_of_uty ty ^ ":["
      ^ String.concat "," (List.map const_key_internal xs)
      ^ "]"
  | U.Pair (_, _, x, y) ->
      "p:(" ^ const_key_internal x ^ "," ^ const_key_internal y ^ ")"

let rec value_key_internal = function
  | E.VConst c -> const_key_internal c
  | E.VValue xs ->
      let entry (cur, toks) =
        "(#"
        ^ hex_of_bytes cur
        ^ ",["
        ^ String.concat ","
            (List.map
               (fun (t, n) -> "(#" ^ hex_of_bytes t ^ "," ^ Z.to_string n ^ ")")
               toks)
        ^ "])"
      in
      "v:[" ^ String.concat "," (List.map entry xs) ^ "]"
  | E.VClosure _ -> "closure"
  | E.VBuiltin (b, acc, f) ->
      "bi:" ^ U.string_of_builtin b ^ ":" ^ string_of_int (List.length acc)
      ^ "@" ^ string_of_int f ^ ":["
      ^ String.concat "," (List.map value_key_internal acc)
      ^ "]"
  | E.VDelay (_, body) ->
      let canon =
        match parse_sexp (term_text body) with
        | Some sx -> sexp_canon sx
        | None -> "?"
      in
      "delay:" ^ canon
  | E.VConstr (tag, fields) ->
      "constr:" ^ string_of_int tag ^ ":("
      ^ String.concat "," (List.map value_key_internal fields)
      ^ ")"
  | E.VBlsG1 p -> "g1:" ^ hex_of_bytes p
  | E.VBlsG2 p -> "g2:" ^ hex_of_bytes p
  | E.VBlsMl _p ->
      (* See [interpret_sexp]: bare MlResult compared by class. *)
      "ml:opaque"

let key_of_eval_outcome = function
  | E.Success v -> "ok:" ^ value_key_internal v
  | E.Failure _ -> "fail"
  | E.Unsupported _ -> "unsupported"

(* ------------------------------------------------------------------ *)
(* Internal runners: [Eval_reference] and [Dap_engine]                 *)
(* ------------------------------------------------------------------ *)

let eval_key term =
  try key_of_eval_outcome (E.run (U.mk_program ~version:(1, 1, 0) term))
  with exn -> "fail:exception:" ^ Printexc.to_string exn

(** Run a raw term through [Dap_engine]: wrap it under a fresh anchor
    lambda (its argument is ignored); [Dap_engine.create] then
    applies the wrapper to [Unit]. De Bruijn indices count from the
    innermost binder, so the outer anchor (bottom of stack) does not
    disturb closed terms; open De Bruijn terms are internal-only
    battery cases with out-of-range indices on both sides. *)
let dap_anchor = U.Name ("dapanchor", 2_000_000_000)

(** The wrapped term [Dap_engine.create] actually evaluates for a raw
    fuzz term: the anchor lambda applied to [Unit]. Cost parity runs
    [pluc] on exactly this term so both sides charge the same
    startup + Apply + Lambda + Const wrapper. *)
let dap_wrapped_term term = U.Apply (U.Lambda (dap_anchor, term), U.Constant U.Unit)

(** Run a raw term through [Dap_engine], returning its outcome key
    and cumulative exact ExBudget. *)
let dap_run term =
  try
    let wrapped = U.Lambda (dap_anchor, term) in
    let compiled : DC.compiled =
      {
        program = U.mk_program ~version:(1, 1, 0) wrapped;
        source_map = None;
        spans = [];
        language_id = "cabol";
        source_path = "uplc-fuzz";
      }
    in
    let machine = DE.create compiled ~arg:U.Unit in
    let key =
      match DE.continue_run machine with
      | DE.Finished outcome -> key_of_eval_outcome outcome
      | DE.Stopped _ -> "stopped"
    in
    let b = DE.budget machine in
    (key, b.DE.cpu, b.DE.mem)
  with exn -> ("fail:exception:" ^ Printexc.to_string exn, 0L, 0L)

let dap_key term =
  let key, _, _ = dap_run term in
  key

(* ------------------------------------------------------------------ *)
(* External oracles: [pluc] (primary) and [aiken uplc eval]            *)
(*                                                                     *)
(* Mechanism (probed): per-case contained subprocesses through the   *)
(* shared [Pluc_process.run_contained] harness. [pluc] startup is    *)
(* ~25 ms/case measured; a persistent [--repl] process is faster on  *)
(* paper but splits results (stdout) from errors (stderr) with       *)
(* empty result lines for failing cases, which makes batch pairing   *)
(* fragile, and one nonterminating case would stall the batch. The   *)
(* per-case contained run has a hard wall-clock bound, captures both *)
(* streams separately, and needs no stdin quoting (program text goes *)
(* through a temp file): 850 default cases ~= 25 s, 2350 deep cases  *)
(* ~= 60 s — comfortably inside the suite timeout.                    *)
(* ------------------------------------------------------------------ *)

type oracle_result =
  | OKey of string
  | OFailure
  | OParseFailure of string
  | OCrash of string
  | OTimeout
  | OUnsupported of string
  | OUnavailable

let oracle_string = function
  | OKey k -> k
  | OFailure -> "fail"
  | OParseFailure m -> "parse-failure:" ^ m
  | OCrash m -> "crash:" ^ m
  | OTimeout -> "timeout"
  | OUnsupported m -> "unsupported:" ^ m
  | OUnavailable -> "unavailable"

let command_available cmd =
  Sys.command ("command -v " ^ cmd ^ " >/dev/null 2>&1") = 0

let pluc_is_available =
  lazy (not no_external && command_available "pluc")

let aiken_is_available =
  lazy (not no_external && aiken_enabled && command_available "aiken")

let includes hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    if i + n > h then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

let run_program_text ~program ~args text =
  Pluc.with_temp_files ~prefix:"uplc_fuzz_" (fun input _output ->
      match Pluc.try_write_text input text with
      | Error message -> Error message
      | Ok () ->
          let argv =
            Array.of_list (program :: List.map (fun a -> if a = "@FILE@" then input else a) args)
          in
          (match
             Pluc.run_contained ~program ~argv
               ~environment:(Unix.environment ())
               ~cwd:(Sys.getcwd ())
               ~stdin:Pluc.Dev_null_stdin ~wall_seconds:20.0
               ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
               ~output_bytes:Pluc.max_output_bytes
           with
           | Error failure -> Error (Pluc.contained_failure_message failure)
           | Ok result -> Ok result))

(** One [pluc] run now serves both oracles: [--costs-stdout] puts the
    result on the first stdout line and the cost line after it, so a
    single subprocess yields the value key and the exact
    @(cpu, mem)@. On evaluation failure [pluc] prints no cost line
    (probed: error/division-by-zero/type-mismatch runs emit only the
    error), so [cost] is [None] there — the cost checker records
    that honestly instead of comparing DAP's accrued-to-failure
    budget against nothing. *)
type pluc_entry = {
  pluc_result : oracle_result;
  pluc_cost : (Int64.t * Int64.t) option;
}

(** [Int64]-exact cost-line parse. [Pluc_process.cost_line_of_output]
    returns native-[int] costs and rejects values past the 63-bit
    OCaml [int] (e.g. the saturating [Int64.max_int] CPU of a huge
    [dropList] count); parity here is over [Int64.t], so parse the
    decimal fields directly and clamp at [Int64.max_int]. *)
let parse_pluc_cost (stdout : string) : (Int64.t * Int64.t) option =
  let find_sub hay needle =
    let n = String.length needle and h = String.length hay in
    let rec go i =
      if i + n > h then None
      else if String.sub hay i n = needle then Some i
      else go (i + 1)
    in
    go 0
  in
  let parse_at i =
    let rec skip j =
      if
        j < String.length stdout
        && (stdout.[j] = ' ' || stdout.[j] = '\t')
      then skip (j + 1)
      else j
    in
    let rec go j acc =
      if j < String.length stdout && stdout.[j] >= '0' && stdout.[j] <= '9' then
        go (j + 1)
          (Z.add
             (Z.mul acc (Z.of_int 10))
             (Z.of_int (Char.code stdout.[j] - Char.code '0')))
      else (acc, j)
    in
    go (skip i) Z.zero
  in
  let clamp z =
    if Z.compare z (Z.of_int64 Int64.max_int) > 0 then Int64.max_int
    else Z.to_int64 z
  in
  match find_sub stdout "cpu:" with
  | None -> None
  | Some ci -> (
      let cpu_z, _ = parse_at (ci + 4) in
      match find_sub stdout "mem:" with
      | None -> None
      | Some mi ->
          let mem_z, _ = parse_at (mi + 4) in
          Some (clamp cpu_z, clamp mem_z))

let pluc_cache : (string, pluc_entry) Hashtbl.t = Hashtbl.create 1024

let pluc_entry_for_text text =
  match Hashtbl.find_opt pluc_cache text with
  | Some e -> e
  | None ->
      let e =
        match
          run_program_text ~program:"pluc"
            ~args:[ "--costs-stdout"; "@FILE@" ]
            text
        with
        | Error message ->
            {
              pluc_result =
                (if includes message "timed out" || includes message "timeout"
                 then OTimeout
                 else OCrash message);
              pluc_cost = None;
            }
        | Ok result ->
            let stdout = Bytes.to_string result.Pluc.stdout in
            let stderr = Bytes.to_string result.Pluc.stderr in
            let combined = stdout ^ "\n" ^ stderr in
            let cost = parse_pluc_cost stdout in
            let result_line =
              match String.split_on_char '\n' stdout with
              | "" :: rest -> String.concat "\n" rest
              | lines -> String.concat "\n" lines
            in
            let first_line =
              match String.split_on_char '\n' result_line with
              | line :: _ -> line
              | [] -> ""
            in
            let r =
              match result.Pluc.status with
              | Pluc.Signaled sig_ ->
                  OCrash (Printf.sprintf "signal %d" sig_)
              | Pluc.Exited 0 -> (
                  match parse_sexp first_line with
                  | Some sx ->
                      let key = "ok:" ^ key_of_oracle_sexp sx in
                      if includes key "invalid-data" then
                        OCrash "pluc invalid-data print"
                      else OKey key
                  | None ->
                      OParseFailure
                        ("pluc success unparseable: " ^ first_line))
              | Pluc.Exited _ ->
                  if
                    includes combined "Evaluation error"
                    || includes combined "Type mismatch"
                    || includes combined "Case out of bounds"
                    || includes combined "Cannot apply"
                    || includes combined "Cannot force"
                  then OFailure
                  else if includes combined "Parse error" then
                    OParseFailure combined
                  else OParseFailure ("pluc nonzero exit: " ^ combined)
            in
            { pluc_result = r; pluc_cost = cost }
      in
      Hashtbl.replace pluc_cache text e;
      e

let pluc_result_for_text text = (pluc_entry_for_text text).pluc_result

let pluc_key term =
  if Lazy.force pluc_is_available then pluc_result_for_text (program_text term)
  else OUnavailable

(** Exact @(cpu, mem)@ [pluc] charged for the DAP-wrapped term, from
    the same cached run family (keyed by the wrapped program text). *)
let pluc_cost_for_term term =
  if Lazy.force pluc_is_available then
    (pluc_entry_for_text (program_text (dap_wrapped_term term))).pluc_cost
  else None

(** Extract the ["result"] JSON string from [aiken uplc eval] output. *)
let json_result_string text =
  let find_sub hay needle =
    let n = String.length needle and h = String.length hay in
    let rec go i =
      if i + n > h then None
      else if String.sub hay i n = needle then Some i
      else go (i + 1)
    in
    go 0
  in
  match find_sub text "\"result\"" with
  | None -> None
  | Some at ->
      let n = String.length text in
      let i = ref (at + 8) in
      while !i < n && (text.[!i] = ' ' || text.[!i] = ':' || text.[!i] = '\n') do
        incr i
      done;
      if !i >= n || text.[!i] <> '"' then None
      else (
        let buf = Buffer.create 256 in
        let add_cp cp =
          if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
          else if cp < 0x800 then (
            Buffer.add_char buf (Char.chr (0xC0 lor (cp lsr 6)));
            Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F))))
          else (
            Buffer.add_char buf (Char.chr (0xE0 lor (cp lsr 12)));
            Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
            Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F))))
        in
        let rec loop i =
          if i >= n then ()
          else
            match text.[i] with
            | '"' -> ()
            | '\\' ->
                if i + 1 >= n then ()
                else (
                  match text.[i + 1] with
                  | 'n' -> Buffer.add_char buf '\n'; loop (i + 2)
                  | 't' -> Buffer.add_char buf '\t'; loop (i + 2)
                  | 'r' -> Buffer.add_char buf '\r'; loop (i + 2)
                  | 'u' ->
                      if i + 5 < n then (
                        (match
                           int_of_string_opt
                             ("0x" ^ String.sub text (i + 2) 4)
                         with
                        | Some cp -> add_cp cp
                        | None -> Buffer.add_char buf 'u');
                        loop (i + 6))
                      else loop (i + 1)
                  | c -> Buffer.add_char buf c; loop (i + 2))
            | c -> Buffer.add_char buf c; loop (i + 1)
        in
        loop (!i + 1);
        Some (Buffer.contents buf))

let aiken_result_for_text text =
  match run_program_text ~program:"aiken" ~args:[ "uplc"; "eval"; "@FILE@" ] text with
  | Error message ->
      if includes message "timed out" || includes message "timeout" then
        OTimeout
      else if includes message "No such file" then OUnavailable
      else OUnsupported message
  | Ok result ->
      let stdout = Bytes.to_string result.Pluc.stdout in
      let stderr = Bytes.to_string result.Pluc.stderr in
      (match result.Pluc.status with
      | Pluc.Signaled sig_ ->
          OUnsupported (Printf.sprintf "aiken signal %d" sig_)
      | Pluc.Exited 0 -> (
          match json_result_string stdout with
          | Some inner -> (
              match parse_sexp inner with
              | Some sx -> OKey ("ok:" ^ key_of_oracle_sexp sx)
              | None -> OUnsupported ("aiken result unparseable: " ^ inner))
          | None -> OUnsupported ("aiken no result field: " ^ stdout))
      | Pluc.Exited code ->
          let combined = stdout ^ "\n" ^ stderr in
          if code = 101 then OUnsupported "aiken panic (exit 101)"
          else if includes combined "error at" then
            OUnsupported ("aiken parse: " ^ combined)
          else OFailure)

let aiken_key term =
  if Lazy.force aiken_is_available then
    aiken_result_for_text (program_text term)
  else OUnavailable

(** The documented [pluc] doubling divergence: [G1_add]/[G2_add] of
    a point with itself yields infinity under pinned [pluc] instead
    of [2P]. See the header. *)
let rec contains_point_double = function
  | U.TLocated (_, t) -> contains_point_double t
  | U.Apply (U.Apply (U.Builtin (U.Bls12_381_G1_add | U.Bls12_381_G2_add), a), b)
    when a = b ->
      true
  | U.Apply (f, x) -> contains_point_double f || contains_point_double x
  | U.Lambda (_, t) | U.Delay t | U.Force t -> contains_point_double t
  | U.Constr (_, fs) -> List.exists contains_point_double fs
  | U.Case (s, bs) ->
      contains_point_double s || List.exists contains_point_double bs
  | U.Var _ | U.Constant _ | U.Error | U.Builtin _ -> false

(** [aiken] wraps out-of-i64 slice/shift/rotate amounts instead of
    failing (probed); bucket those shape mismatches as unsupported. *)
let rec contains_i64_sensitive = function
  | U.TLocated (_, t) -> contains_i64_sensitive t
  | U.Builtin (U.SliceByteString | U.ShiftByteString | U.RotateByteString) ->
      true
  | U.Apply (f, x) -> contains_i64_sensitive f || contains_i64_sensitive x
  | U.Lambda (_, t) | U.Delay t | U.Force t -> contains_i64_sensitive t
  | U.Constr (_, fs) -> List.exists contains_i64_sensitive fs
  | U.Case (s, bs) ->
      contains_i64_sensitive s || List.exists contains_i64_sensitive bs
  | U.Var _ | U.Constant _ | U.Error | U.Builtin _ -> false

(** Whether the term mentions [aiken]-unsupported constructs for
    bucketing: any [Case] on a non-constr scrutinee head, [dropList],
    [expModInteger]. (Bare [Value]/BLS finals are handled by outcome
    shape at the call site.) *)
let rec aiken_unsupported_shape = function
  | U.TLocated (_, t) -> aiken_unsupported_shape t
  | U.Case ((U.Constant _ | U.Var _ | U.Apply _ | U.Builtin _ | U.Force _), _) ->
      true
  | U.Case (s, bs) -> aiken_unsupported_shape s || List.exists aiken_unsupported_shape bs
  | U.Builtin (U.DropList | U.ExpModInteger) -> true
  | U.Apply (f, x) -> aiken_unsupported_shape f || aiken_unsupported_shape x
  | U.Lambda (_, t) | U.Delay t | U.Force t -> aiken_unsupported_shape t
  | U.Constr (_, fs) -> List.exists aiken_unsupported_shape fs
  | U.Var _ | U.Constant _ | U.Error | U.Builtin _ -> false

(* ------------------------------------------------------------------ *)
(* Term-building helpers (shared by generator and battery)             *)
(* ------------------------------------------------------------------ *)

let t_int z = U.Constant (U.Integer z)
let t_bool b = U.Constant (U.Bool b)
let t_bytes bs = U.Constant (U.ByteString bs)
let t_str s = U.Constant (U.String s)
let t_unit = U.Constant U.Unit
let t_data d = U.Constant (U.Data d)
let app_all f args = List.fold_left (fun t a -> U.Apply (t, a)) f args
let builtin_term b = U.Builtin b
let forced_builtin_term b = Cabol_uplc.Codegen_textual.force_builtin b
let bapp b args = app_all (builtin_term b) args
let fapp b args = app_all (forced_builtin_term b) args

let t_list_int zs =
  U.Constant (U.List (U.TyInteger, List.map (fun z -> U.Integer z) zs))

let t_list_bytes bss =
  U.Constant (U.List (U.TyByteString, List.map (fun bs -> U.ByteString bs) bss))

let t_list_string ss =
  U.Constant (U.List (U.TyString, List.map (fun s -> U.String s) ss))

let t_list_data ds =
  U.Constant (U.List (U.TyData, List.map (fun d -> U.Data d) ds))

let t_list_pairdata pairs =
  U.Constant
    (U.List
       ( U.TyPair (U.TyData, U.TyData),
         List.map
           (fun (k, v) -> U.Pair (U.TyData, U.TyData, U.Data k, U.Data v))
           pairs ))

let t_pair_int_bool z b =
  U.Constant (U.Pair (U.TyInteger, U.TyBool, U.Integer z, U.Bool b))

let t_pair_data k v =
  U.Constant (U.Pair (U.TyData, U.TyData, U.Data k, U.Data v))

(* ------------------------------------------------------------------ *)
(* Seeded generator: sorts, constants, well-typed + adversarial terms  *)
(*                                                                     *)
(* All generated terms are structurally terminating (no fixed-point  *)
(* or self-application): recursion only enters through generated     *)
(* subterms. [Delay] bodies are generated closed (empty env) so a    *)
(* delay final value has a comparable closed textual form.           *)
(* ------------------------------------------------------------------ *)

type sort =
  | SInt
  | SBytes
  | SString
  | SBool
  | SUnit
  | SData
  | SListInt
  | SListBytes
  | SListString
  | SListData
  | SListPairData
  | SPairIntBool
  | SPairDataData
  | SG1
  | SG2
  | SMl
  | SValue
  | SFun
  | SConstrVal
  | SAny

let all_sorts =
  [ SInt; SBytes; SString; SBool; SUnit; SData; SListInt; SListBytes;
    SListString; SListData; SListPairData; SPairIntBool; SPairDataData;
    SG1; SG2; SMl; SValue; SFun; SConstrVal ]

let int_pool r =
  let specials =
    [ Z.zero; Z.one; Z.minus_one; Z.of_int 2; Z.of_int (-2); Z.of_int 7;
      Z.of_int (-7); Z.of_int 23; Z.of_int 24; Z.of_int 255; Z.of_int 256;
      Z.of_int 8191; Z.of_int 8192; Z.of_int 8193; Z.of_int 65535;
      Z.shift_left Z.one 31; Z.pred (Z.shift_left Z.one 63);
      Z.shift_left Z.one 63; Z.pred (Z.shift_left Z.one 64);
      Z.shift_left Z.one 64; Z.pred (Z.shift_left Z.one 127);
      Z.neg (Z.shift_left Z.one 127); Z.pred (Z.shift_left Z.one 128);
      Z.shift_left Z.one 256 ]
  in
  if rng_bool r 65 then rng_pick r specials
  else Z.of_int (rng_int r 2001 - 1000)

let small_int_pool r =
  if rng_bool r 80 then Z.of_int (rng_int r 41 - 20) else int_pool r

let bytes_const r =
  let specials =
    [ Bytes.empty;
      bytes_of_hex "00";
      bytes_of_hex "ff";
      bytes_of_hex "deadbeef";
      Bytes.make 63 '\xaa';
      Bytes.make 64 '\xaa';
      Bytes.make 65 '\xaa';
      Bytes.make 32 '\x11';
      Bytes.make 33 '\x02';
      Bytes.make 48 '\x55';
      Bytes.make 64 '\x77';
      Bytes.make 96 '\x99' ]
  in
  if rng_bool r 55 then rng_pick r specials
  else
    let n = rng_int r 9 in
    Bytes.init n (fun _ -> Char.chr (rng_int r 256))

let string_pool =
  [ ""; "a"; "hello"; "héllo"; "€uro"; "emoji😀ok"; "a\"b\\c\nd";
    "tab\tsep"; "line1\r\nline2"; String.make 100 'x'; "0"; "\\\\" ]

let rec data_const r depth =
  let pick_leaf () =
    if rng_bool r 55 then U.I (small_int_pool r) else U.B (bytes_const r)
  in
  if depth <= 0 then pick_leaf ()
  else
    match rng_int r 100 with
    | 0_29 -> pick_leaf ()
    | 30_49 ->
        U.DataList (List.init (rng_int r 4) (fun _ -> data_const r (depth - 1)))
    | 50_69 ->
        U.Map
          (List.init (rng_int r 3) (fun _ ->
               (data_const r (depth - 1), data_const r (depth - 1))))
    | _ ->
        let tag =
          rng_pick r
            [ Z.zero; Z.one; Z.of_int 2; Z.of_int 6; Z.of_int 7;
              Z.of_int 8; Z.of_int 127; Z.of_int 128; Z.of_int 255;
              Z.of_int 1000; Z.pred (Z.shift_left Z.one 63) ]
        in
        U.Constr (tag, List.init (rng_int r 4) (fun _ -> data_const r (depth - 1)))

let rec const_of_sort r sort =
  match sort with
  | SInt -> t_int (int_pool r)
  | SBytes -> t_bytes (bytes_const r)
  | SString -> t_str (rng_pick r string_pool)
  | SBool -> t_bool (rng_bool r 50)
  | SUnit -> t_unit
  | SData -> t_data (data_const r 2)
  | SListInt ->
      t_list_int (List.init (rng_int r 4) (fun _ -> small_int_pool r))
  | SListBytes ->
      t_list_bytes (List.init (rng_int r 4) (fun _ -> bytes_const r))
  | SListString ->
      t_list_string (List.init (rng_int r 4) (fun _ -> rng_pick r string_pool))
  | SListData ->
      t_list_data (List.init (rng_int r 4) (fun _ -> data_const r 1))
  | SListPairData ->
      t_list_pairdata
        (List.init (rng_int r 3) (fun _ ->
             (data_const r 1, data_const r 1)))
  | SPairIntBool -> t_pair_int_bool (small_int_pool r) (rng_bool r 50)
  | SPairDataData -> t_pair_data (data_const r 1) (data_const r 1)
  | SG1 ->
      fapp U.Bls12_381_G1_hashToGroup
        [ t_bytes (bytes_const r); t_bytes (bytes_const r) ]
  | SG2 ->
      fapp U.Bls12_381_G2_hashToGroup
        [ t_bytes (bytes_const r); t_bytes (bytes_const r) ]
  | SMl ->
      fapp U.Bls12_381_millerLoop
        [ const_of_sort r SG1; const_of_sort r SG2 ]
  | SValue -> fapp U.UnValueData [ t_data (data_const r 2) ]
  | SFun ->
      let x = fresh_name "id" in
      U.Lambda (x, U.Var x)
  | SConstrVal ->
      U.Constr (rng_int r 4, List.init (rng_int r 3) (fun _ -> const_of_sort r SInt))
  | SAny -> const_of_sort r (rng_pick r all_sorts)

let env_vars_of_sort env sort =
  List.filter (fun (_, s) -> s = sort) env

let gen_leaf r env sort =
  let matching = env_vars_of_sort env sort in
  if matching <> [] && rng_bool r 60 then
    let name, _ = rng_pick r matching in
    U.Var name
  else const_of_sort r sort

(** Builtin applications producing the wanted sort: (builtin, arg
    sorts). Polymorphic heads are force-wrapped by [fapp]; adversarial
    mutations below may drop the wrapper, swap an argument sort,
    truncate (partial) or over-apply. *)
let rec builtin_options_for_sort r sort =
  let open U in
  match sort with
  | SInt ->
      [ (AddInteger, [ SInt; SInt ]); (SubtractInteger, [ SInt; SInt ]);
        (MultiplyInteger, [ SInt; SInt ]); (DivideInteger, [ SInt; SInt ]);
        (QuotientInteger, [ SInt; SInt ]); (RemainderInteger, [ SInt; SInt ]);
        (ModInteger, [ SInt; SInt ]); (LengthOfByteString, [ SBytes ]);
        (IndexByteString, [ SBytes; SInt ]);
        (ByteStringToInteger, [ SBool; SBytes ]);
        (CountSetBits, [ SBytes ]); (FindFirstSetBit, [ SBytes ]);
        (ExpModInteger, [ SInt; SInt; SInt ]); (UnIData, [ SData ]);
        (HeadList, [ SListInt ]); (FstPair, [ SPairIntBool ]);
        (LookupCoin, [ SBytes; SBytes; SValue ]) ]
  | SBytes ->
      [ (AppendByteString, [ SBytes; SBytes ]);
        (ConsByteString, [ SInt; SBytes ]);
        (SliceByteString, [ SInt; SInt; SBytes ]);
        (Sha2_256, [ SBytes ]); (Sha3_256, [ SBytes ]);
        (Blake2b_256, [ SBytes ]); (Blake2b_224, [ SBytes ]);
        (Keccak_256, [ SBytes ]); (Ripemd_160, [ SBytes ]);
        (EncodeUtf8, [ SString ]);
        (IntegerToByteString, [ SBool; SInt; SInt ]);
        (AndByteString, [ SBool; SBytes; SBytes ]);
        (OrByteString, [ SBool; SBytes; SBytes ]);
        (XorByteString, [ SBool; SBytes; SBytes ]);
        (ComplementByteString, [ SBytes ]);
        (ShiftByteString, [ SBytes; SInt ]);
        (RotateByteString, [ SBytes; SInt ]);
        (WriteBitByteString, [ SBytes; SListInt; SBool ]);
        (ReplicateByte, [ SInt; SInt ]);
        (SerialiseData, [ SData ]); (UnBData, [ SData ]);
        (Bls12_381_G1_compress, [ SG1 ]); (Bls12_381_G2_compress, [ SG2 ]) ]
  | SString ->
      [ (AppendString, [ SString; SString ]); (DecodeUtf8, [ SBytes ]) ]
  | SBool ->
      [ (EqualsInteger, [ SInt; SInt ]); (LessThanInteger, [ SInt; SInt ]);
        (LessThanEqualsInteger, [ SInt; SInt ]);
        (EqualsByteString, [ SBytes; SBytes ]);
        (LessThanByteString, [ SBytes; SBytes ]);
        (LessThanEqualsByteString, [ SBytes; SBytes ]);
        (EqualsString, [ SString; SString ]); (TestBitByteString, [ SBytes; SInt ]);
        (NullList, [ SListInt ]); (EqualsData, [ SData; SData ]);
        (Bls12_381_G1_equal, [ SG1; SG1 ]); (Bls12_381_G2_equal, [ SG2; SG2 ]);
        (Bls12_381_finalVerify, [ SMl; SMl ]);
        (VerifyEd25519Signature, [ SBytes; SBytes; SBytes ]);
        (VerifyEcdsaSecp256k1Signature, [ SBytes; SBytes; SBytes ]);
        (VerifySchnorrSecp256k1Signature, [ SBytes; SBytes; SBytes ]);
        (SndPair, [ SPairIntBool ]) ]
  | SUnit -> []
  | SData ->
      [ (ConstrData, [ SInt; SListData ]); (MapData, [ SListPairData ]);
        (ListData, [ SListData ]); (IData, [ SInt ]); (BData, [ SBytes ]) ]
  | SListInt ->
      [ (MkCons, [ SInt; SListInt ]); (TailList, [ SListInt ]);
        (DropList, [ SInt; SListInt ]) ]
  | SListBytes -> [ (MkCons, [ SBytes; SListBytes ]); (TailList, [ SListBytes ]) ]
  | SListString ->
      [ (MkCons, [ SString; SListString ]); (TailList, [ SListString ]) ]
  | SListData ->
      [ (MkCons, [ SData; SListData ]); (TailList, [ SListData ]);
        (UnListData, [ SData ]) ]
  | SListPairData ->
      [ (MkCons, [ SPairDataData; SListPairData ]);
        (TailList, [ SListPairData ]); (UnMapData, [ SData ]) ]
  | SPairIntBool -> []
  | SPairDataData -> [ (MkPairData, [ SData; SData ]) ]
  | SG1 ->
      [ (Bls12_381_G1_add, [ SG1; SG1 ]); (Bls12_381_G1_neg, [ SG1 ]);
        (Bls12_381_G1_scalarMul, [ SInt; SG1 ]);
        (Bls12_381_G1_hashToGroup, [ SBytes; SBytes ]);
        (Bls12_381_G1_uncompress, [ SBytes ]) ]
  | SG2 ->
      [ (Bls12_381_G2_add, [ SG2; SG2 ]); (Bls12_381_G2_neg, [ SG2 ]);
        (Bls12_381_G2_scalarMul, [ SInt; SG2 ]);
        (Bls12_381_G2_hashToGroup, [ SBytes; SBytes ]);
        (Bls12_381_G2_uncompress, [ SBytes ]) ]
  | SMl ->
      [ (Bls12_381_millerLoop, [ SG1; SG2 ]);
        (Bls12_381_mulMlResult, [ SMl; SMl ]) ]
  | SValue -> [ (UnValueData, [ SData ]) ]
  | SFun -> []
  | SConstrVal -> []
  | SAny ->
      let s = rng_pick r all_sorts in
      builtin_options_for_sort r s

and gen_builtin_app r depth env sort =
  match builtin_options_for_sort r sort with
  | [] -> None
  | options ->
      let b, arg_sorts = rng_pick r options in
      let gen_arg s =
        if rng_bool r 12 then gen_term r (depth - 1) env (rng_pick r all_sorts)
        else gen_term r (depth - 1) env s
      in
      let args = List.map gen_arg arg_sorts in
      let args =
        if rng_bool r 6 then args @ [ gen_leaf r env SInt ] else args
      in
      let args =
        if rng_bool r 7 && List.length args > 1 then
          let rec take n = function
            | [] -> []
            | _ :: _ when n <= 0 -> []
            | x :: xs -> x :: take (n - 1) xs
          in
          take (List.length args - 1) args
        else args
      in
      let head =
        if rng_bool r 15 then builtin_term b
        else forced_builtin_term b
      in
      Some (app_all head args)

and gen_case r depth env sort scrutinee_sort branch_counts =
  let branch () = gen_term r (depth - 1) env sort in
  let branches = List.init (rng_pick r branch_counts) (fun _ -> branch ()) in
  let scrutinee =
    match scrutinee_sort with
    | `Bool -> gen_term r (depth - 1) env SBool
    | `Int -> gen_term r (depth - 1) env SInt
    | `Unit -> t_unit
    | `PairIB -> const_of_sort r SPairIntBool
    | `ListInt -> gen_term r (depth - 1) env SListInt
    | `ConstrVal -> gen_term r (depth - 1) env SConstrVal
  in
  U.Case (scrutinee, branches)

and gen_constructive r depth env sort =
  let open U in
  let roll = rng_int r 100 in
  if roll < 18 then
    (* ifThenElse, sometimes with an Error in a branch *)
    let branch () =
      if rng_bool r 10 then U.Error else gen_term r (depth - 1) env sort
    in
    fapp IfThenElse
      [ gen_term r (depth - 1) env SBool; branch (); branch () ]
  else if roll < 28 then
    fapp Trace [ gen_term r (depth - 1) env SString; gen_term r (depth - 1) env sort ]
  else if roll < 36 then
    fapp ChooseUnit [ t_unit; gen_term r (depth - 1) env sort ]
  else if roll < 46 then
    fapp ChooseList
      [ List.nth [ SListInt; SListBytes; SListData; SListPairData ]
          (rng_int r 4)
        |> gen_term r (depth - 1) env;
        gen_term r (depth - 1) env sort; gen_term r (depth - 1) env sort ]
  else if roll < 54 then
    fapp ChooseData
      [ gen_term r (depth - 1) env SData;
        gen_term r (depth - 1) env sort; gen_term r (depth - 1) env sort;
        gen_term r (depth - 1) env sort; gen_term r (depth - 1) env sort;
        gen_term r (depth - 1) env sort ]
  else if roll < 62 then
    (* Force (Delay (closed body))) *)
    U.Force (U.Delay (gen_term r (depth - 1) [] sort))
  else if roll < 72 then
    (* Case on a builtin constant or a Constr value *)
    (match sort with
    | SBool ->
        gen_case r depth env sort `Bool [ 0; 1; 2; 2; 2; 3 ]
    | SUnit -> gen_case r depth env sort `Unit [ 0; 1; 1; 2 ]
    | SListInt ->
        (* cons branch is a two-argument lambda *)
        let cons_branch =
          let a = fresh_name "h" and b = fresh_name "t" in
          U.Lambda (a, U.Lambda (b, gen_term r (depth - 1) ((a, SInt) :: (b, SListInt) :: env) sort))
        in
        let nil_branch = gen_term r (depth - 1) env sort in
        U.Case (gen_term r (depth - 1) env SListInt, rng_pick r [ []; [ cons_branch ]; [ cons_branch; nil_branch ]; [ cons_branch; nil_branch; nil_branch ] ])
    | _ ->
        if rng_bool r 50 then
          gen_case r depth env sort `Int [ 0; 1; 2; 2; 3 ]
        else if rng_bool r 50 then
          gen_case r depth env sort `Bool [ 0; 1; 2; 2; 3 ]
        else
          gen_constructive_constr_case r depth env sort)
  else if roll < 82 then
    (* beta-redex with a fresh (sometimes shadowing) binder *)
    let binder_sort = rng_pick r all_sorts in
    let name =
      if env <> [] && rng_bool r 30 then fst (rng_pick r env)
      else fresh_name "x"
    in
    let arg = gen_term r (depth - 1) env binder_sort in
    let body = gen_term r (depth - 1) ((name, binder_sort) :: env) sort in
    U.Apply (U.Lambda (name, body), arg)
  else if roll < 90 then
    (* Constr term (as a value in its own right) *)
    let tag = rng_int r 5 in
    U.Constr
      ( tag,
        List.init (rng_int r 4) (fun _ ->
            gen_term r (depth - 1) env (rng_pick r all_sorts)) )
  else if roll < 95 then U.Error
  else gen_leaf r env sort

and gen_constructive_constr_case r depth env sort =
  let open U in
  let tag = rng_int r 4 in
  let nfields = rng_int r 3 in
  let field_sorts = List.init nfields (fun _ -> rng_pick r all_sorts) in
  let scrutinee =
    U.Constr (tag, List.map (fun s -> gen_term r (depth - 1) env s) field_sorts)
  in
  let branch_for i =
    if i = tag then
      let binders =
        List.fold_left
          (fun (acc_env, acc_names) s ->
            let n = fresh_name "f" in
            ((n, s) :: acc_env, acc_names @ [ n ]))
          (env, []) field_sorts
      in
      let env', names = binders in
      let body = gen_term r (depth - 1) env' sort in
      List.fold_right (fun n acc -> U.Lambda (n, acc)) names body
    else gen_term r (depth - 1) env sort
  in
  let count = rng_pick r [ 0; 1; 2; 3; 4; 5 ] in
  U.Case (scrutinee, List.init count branch_for)

and gen_term r depth env sort =
  let sort = if sort = SAny then rng_pick r all_sorts else sort in
  if depth <= 0 then gen_leaf r env sort
  else
    let roll = rng_int r 100 in
    if roll < 48 then
      (match gen_builtin_app r depth env sort with
      | Some t -> t
      | None -> gen_constructive r depth env sort)
    else if roll < 86 then gen_constructive r depth env sort
    else if roll < 93 then (
      (* adversarial wrappers *)
      match rng_int r 3 with
      | 0 -> U.Force (gen_term r (depth - 1) env sort)
      | 1 -> U.Apply (gen_term r (depth - 1) env sort, gen_term r (depth - 1) env SAny)
      | _ -> U.Delay (gen_term r (depth - 1) [] sort) |> fun d -> U.Force d)
    else gen_leaf r env sort

let gen_random_case r =
  let sort = rng_pick r all_sorts in
  gen_term r 4 [] sort

(* ------------------------------------------------------------------ *)
(* Comprehensive targeted edge-case battery                            *)
(*                                                                     *)
(* One entry per probe of the audit checklist. Labels prefixed       *)
(* [regression:] pin the evaluator fixes found by differential       *)
(* probing (force-count application check, lazy [ifThenElse],       *)
(* [trace] message type, 64-bit shift/rotate amounts, [constrData]   *)
(* tag range, [mkCons] element type, [serialiseData] CBOR).          *)
(* ------------------------------------------------------------------ *)

let zi n = Z.of_int n
let bs h = t_bytes (bytes_of_hex h)
let dI n = U.I (zi n)
let dB h = U.B (bytes_of_hex h)

let lam1 base body = U.Lambda (fresh_name base, body)

let battery_part1 : (string * U.term) list =
  let open U in
  let x1 = Name ("x", 901) in
  let x2 = Name ("x", 902) in
  let y = Name ("y", 903) in
  let add a b = bapp AddInteger [ a; b ] in
  [
    (* --- lambda calculus: shadowing, capture, delay/force, error --- *)
    ("identity", U.Apply (U.Lambda (x1, U.Var x1), t_int (zi 42)));
    ("shadowing same name",
      U.Apply
        ( U.Lambda (x1, U.Apply (U.Lambda (x1, U.Var x1), t_int (zi 7))),
        t_int (zi 99) ));
    ("shadowing distinct uniques same base",
      U.Apply
        (U.Lambda (x1, U.Apply (U.Lambda (x2, U.Var x1), t_int (zi 7))),
         t_int (zi 99)));
    ("capture avoidance",
      U.Apply
        ( U.Apply
            (U.Lambda (x1, U.Lambda (y, U.Var x1)), t_int (zi 5)),
          t_int (zi 6) ));
    ("const function discards arg",
      U.Apply (U.Lambda (x1, t_int (zi 3)), U.Error));
    ("nested beta",
      U.Apply
        (U.Lambda (x1, add (U.Var x1) (U.Var x1)), t_int (zi 21)));
    ("delay force identity",
      U.Force (U.Delay (U.Lambda (x1, U.Var x1))));
    ("force delay const", U.Force (U.Delay (t_int (zi 5))));
    ("force delay error body fails", U.Force (U.Delay U.Error));
    ("delay as final value closed", U.Delay (add (t_int (zi 1)) (t_int (zi 2))));
    ("error term", U.Error);
    ("error in function position", U.Apply (U.Error, t_int (zi 1)));
    ("error in argument position", add U.Error (t_int (zi 1)));
    ("force constant fails", U.Force (t_int (zi 1)));
    ("force lambda fails", U.Force (U.Lambda (x1, U.Var x1)));
    ("force monomorphic builtin fails", U.Force (U.Builtin AddInteger));
    ("force polymorphic once ok (fstPair needs 2: partial key)",
      U.Force (U.Builtin FstPair));
    ("force fstPair twice ok", U.Force (U.Force (U.Builtin FstPair)));
    ("force ifThenElse twice fails",
      U.Force (U.Force (U.Builtin IfThenElse)));
    ("force delay of delay", U.Force (U.Delay (U.Delay (t_int (zi 1)))));

    (* --- ifThenElse / choose* / trace control --- *)
    ("ifThenElse strict untaken error fails (true branch taken)",
      fapp IfThenElse [ t_bool true; t_int (zi 1); U.Error ]);
    ("ifThenElse strict untaken error fails (false branch taken)",
      fapp IfThenElse [ t_bool false; U.Error; t_int (zi 2) ]);
    ("ifThenElse delay-wrapped untaken error skipped (compiled pattern)",
      U.Force
        (fapp IfThenElse [ t_bool true; U.Delay (t_int (zi 1)); U.Delay U.Error ]));
    ("ifThenElse delay branch value",
      fapp IfThenElse [ t_bool true; U.Delay (t_int (zi 1)); t_int (zi 2) ]);
    ("ifThenElse non-bool condition fails",
      fapp IfThenElse [ t_int (zi 1); t_int (zi 2); t_int (zi 3) ]);
    ("regression: ifThenElse unforced fails",
      bapp IfThenElse [ t_bool true; t_int (zi 1); t_int (zi 2) ]);
    ("regression: fstPair one force fails",
      U.Apply (U.Force (U.Builtin FstPair), t_pair_int_bool (zi 5) true));
    ("regression: headList unforced fails",
      bapp HeadList [ t_list_int [ zi 1; zi 2 ] ]);
    ("regression: trace unforced fails",
      bapp Trace [ t_str "hi"; t_int (zi 1) ]);
    ("regression: trace non-string message fails",
      fapp Trace [ t_int (zi 5); t_int (zi 6) ]);
    ("trace string ok", fapp Trace [ t_str "hi"; t_int (zi 6) ]);
    ("chooseUnit ok", fapp ChooseUnit [ t_unit; t_int (zi 7) ]);
    ("chooseUnit non-unit fails",
      fapp ChooseUnit [ t_int (zi 1); t_int (zi 7) ]);
    ("chooseList empty", fapp ChooseList [ t_list_int []; t_int (zi 1); t_int (zi 2) ]);
    ("chooseList cons", fapp ChooseList [ t_list_int [ zi 1 ]; t_int (zi 1); t_int (zi 2) ]);
    ("chooseData I branch",
      fapp ChooseData
        [ t_data (dI 5); t_int (zi 0); t_int (zi 1); t_int (zi 2);
          t_int (zi 3); t_int (zi 4) ]);
    ("chooseData Constr branch (7-arg lambda form)",
      app_all (forced_builtin_term ChooseData)
        [ t_data (U.Constr (zi 0, []));
          lam1 "a" (t_int (zi 0)); lam1 "a" (t_int (zi 1));
          lam1 "a" (t_int (zi 2)); lam1 "a" (t_int (zi 3));
          lam1 "a" (t_int (zi 4)); t_unit ]);
    ("regression: chooseData unforced fails",
      bapp ChooseData
        [ t_data (dI 5); t_int (zi 0); t_int (zi 1); t_int (zi 2);
          t_int (zi 3); t_int (zi 4) ]);

    (* --- constructor values --- *)
    ("constr 0 fields value", U.Constr (0, []));
    ("constr 1 field", U.Constr (1, [ t_int (zi 5) ]));
    ("constr 4 fields",
      U.Constr (3, [ t_int (zi 1); t_bool true; t_bytes (bytes_of_hex "aa"); t_unit ]));
    ("constr error field fails", U.Constr (0, [ U.Error ]));
    ("constr closure field final", U.Constr (0, [ U.Lambda (x1, U.Var x1) ]));
    ("constr applied fails", U.Apply (U.Constr (0, []), t_int (zi 1)));

    (* --- Case on every scrutinee shape --- *)
    ("case bool true 2 branches",
      U.Case (t_bool true, [ t_int (zi 10); t_int (zi 20) ]));
    ("case bool false 2 branches",
      U.Case (t_bool false, [ t_int (zi 10); t_int (zi 20) ]));
    ("case bool false 1 branch",
      U.Case (t_bool false, [ t_int (zi 10) ]));
    ("case bool true 1 branch fails",
      U.Case (t_bool true, [ t_int (zi 10) ]));
    ("case bool false 3 branches fails",
      U.Case (t_bool false, [ t_int (zi 10); t_int (zi 20); t_int (zi 30) ]));
    ("case bool 0 branches fails", U.Case (t_bool false, []));
    ("case bool untaken error lazy",
      U.Case (t_bool true, [ U.Error; t_int (zi 2) ]));
    ("case int 0", U.Case (t_int (zi 0), [ t_int (zi 10); t_int (zi 20) ]));
    ("case int 1",
      U.Case (t_int (zi 1), [ t_int (zi 10); t_int (zi 20); t_int (zi 30) ]));
    ("case int out of range fails",
      U.Case (t_int (zi 2), [ t_int (zi 10); t_int (zi 20) ]));
    ("case int negative fails", U.Case (t_int (zi (-1)), [ t_int (zi 10) ]));
    ("case int huge fails",
      U.Case (t_int (Z.shift_left Z.one 70), [ t_int (zi 10) ]));
    ("case int 0 branches fails", U.Case (t_int (zi 0), []));
    ("case unit 1 branch", U.Case (t_unit, [ t_int (zi 10) ]));
    ("case unit 2 branches fails",
      U.Case (t_unit, [ t_int (zi 10); t_int (zi 20) ]));
    ("case unit 0 branches fails", U.Case (t_unit, []));
    ("case pair applies branch (fst)",
      let a = fresh_name "a" and b = fresh_name "b" in
      U.Case
        ( t_pair_int_bool (zi 3) true,
          [ U.Lambda (a, U.Lambda (b, U.Var a)) ] ));
    ("case pair applies branch (snd)",
      let a = fresh_name "a" and b = fresh_name "b" in
      U.Case
        ( t_pair_int_bool (zi 3) true,
          [ U.Lambda (a, U.Lambda (b, U.Var b)) ] ));
    ("case pair const branch fails",
      U.Case (t_pair_int_bool (zi 3) true, [ t_int (zi 1) ]));
    ("case pair 2 branches fails",
      U.Case
        ( t_pair_int_bool (zi 3) true,
          [ lam1 "a" (lam1 "b" (t_int (zi 1))); t_int (zi 2) ] ));
    ("case list nil 2 branches",
      U.Case (t_list_int [], [ lam1 "h" (lam1 "t" (t_int (zi 1))); t_int (zi 99) ]));
    ("case list nil 1 branch fails",
      U.Case (t_list_int [], [ lam1 "h" (lam1 "t" (t_int (zi 1))) ]));
    ("case list cons 1 branch",
      let h = fresh_name "h" in
      let t = fresh_name "t" in
      U.Case
        ( t_list_int [ zi 7; zi 8 ],
          [ U.Lambda (h, U.Lambda (t, U.Var h)) ] ));
    ("case list cons 2 branches",
      let h = fresh_name "h" in
      let t = fresh_name "t" in
      U.Case
        ( t_list_int [ zi 7; zi 8 ],
          [ U.Lambda (h, U.Lambda (t, U.Var h)); t_int (zi 99) ] ));
    ("case list 3 branches fails",
      U.Case
        ( t_list_int [ zi 7 ],
          [ lam1 "h" (lam1 "t" (t_int (zi 1))); t_int (zi 2); t_int (zi 3) ] ));
    ("case list 0 branches fails", U.Case (t_list_int [ zi 7 ], []));
    ("case constr tag0 no fields",
      U.Case (U.Constr (0, []), [ t_int (zi 42) ]));
    ("case constr tag1 field applied",
      let xx = fresh_name "x" in
      U.Case
        ( U.Constr (1, [ t_int (zi 5) ]),
          [ t_int (zi 0); U.Lambda (xx, bapp MultiplyInteger [ U.Var xx; t_int (zi 2) ]) ] ));
    ("case constr tag2 two fields",
      let a = fresh_name "a" and b = fresh_name "b" in
      U.Case
        ( U.Constr (0, [ t_int (zi 5); t_int (zi 6) ]),
          [ U.Lambda (a, U.Lambda (b, add (U.Var a) (U.Var b))) ] ));
    ("case constr out of range tag fails",
      U.Case (U.Constr (5, []), [ t_int (zi 1) ]));
    ("case constr branch not lambda fails",
      U.Case (U.Constr (0, [ t_int (zi 1) ]), [ t_int (zi 9) ]));
    ("case on bytestring fails", U.Case (bs "aa", [ t_int (zi 1) ]));
    ("case on string fails", U.Case (t_str "x", [ t_int (zi 1) ]));
    ("case on data fails", U.Case (t_data (dI 5), [ t_int (zi 1) ]));
    ("case on lambda fails", U.Case (U.Lambda (x1, U.Var x1), [ t_int (zi 1) ]));
    ("case on builtin fails", U.Case (U.Builtin AddInteger, [ t_int (zi 1) ]));
    ("case on delay fails",
      U.Case (U.Delay (t_int (zi 1)), [ t_int (zi 1) ]));
  ]

let battery_part2 : (string * U.term) list =
  let open U in
  let i64max = Z.pred (Z.shift_left Z.one 63) in
  let i64min = Z.neg (Z.shift_left Z.one 63) in
  let u64max = Z.pred (Z.shift_left Z.one 64) in
  [
    (* --- integers: arithmetic, division signs, comparisons, huge --- *)
    ("add signs", bapp AddInteger [ t_int (zi (-5)); t_int (zi 3) ]);
    ("subtract signs", bapp SubtractInteger [ t_int (zi 5); t_int (zi (-3)) ]);
    ("multiply huge",
      bapp MultiplyInteger
        [ t_int (Z.shift_left Z.one 128); t_int (Z.shift_left Z.one 128) ]);
    ("divide +/+", bapp DivideInteger [ t_int (zi 7); t_int (zi 2) ]);
    ("divide +/- (floor)", bapp DivideInteger [ t_int (zi 7); t_int (zi (-2)) ]);
    ("divide -/+ (floor)", bapp DivideInteger [ t_int (zi (-7)); t_int (zi 2) ]);
    ("divide -/- (floor)", bapp DivideInteger [ t_int (zi (-7)); t_int (zi (-2)) ]);
    ("quotient +/- (trunc)", bapp QuotientInteger [ t_int (zi 7); t_int (zi (-2)) ]);
    ("quotient -/+ (trunc)", bapp QuotientInteger [ t_int (zi (-7)); t_int (zi 2) ]);
    ("remainder +/-", bapp RemainderInteger [ t_int (zi 7); t_int (zi (-2)) ]);
    ("remainder -/-", bapp RemainderInteger [ t_int (zi (-7)); t_int (zi (-2)) ]);
    ("mod +/-", bapp ModInteger [ t_int (zi 7); t_int (zi (-2)) ]);
    ("mod -/+", bapp ModInteger [ t_int (zi (-7)); t_int (zi 2) ]);
    ("mod -/-", bapp ModInteger [ t_int (zi (-7)); t_int (zi (-2)) ]);
    ("divide by zero fails", bapp DivideInteger [ t_int (zi 1); t_int (zi 0) ]);
    ("quotient by zero fails", bapp QuotientInteger [ t_int (zi 1); t_int (zi 0) ]);
    ("remainder by zero fails", bapp RemainderInteger [ t_int (zi 1); t_int (zi 0) ]);
    ("mod by zero fails", bapp ModInteger [ t_int (zi 1); t_int (zi 0) ]);
    ("divide exact neg", bapp DivideInteger [ t_int (zi (-6)); t_int (zi 3) ]);
    ("equalsInteger true", bapp EqualsInteger [ t_int (zi 4); t_int (zi 4) ]);
    ("lessThanInteger huge",
      bapp LessThanInteger
        [ t_int (Z.shift_left Z.one 200); t_int (Z.shift_left Z.one 201) ]);
    ("lessThanEqualsInteger eq",
      bapp LessThanEqualsInteger [ t_int (zi (-1)); t_int (zi (-1)) ]);
    ("addInteger wrong type fails",
      bapp AddInteger [ t_bool true; t_int (zi 1) ]);
    ("expMod basic",
      bapp ExpModInteger [ t_int (zi 2); t_int (zi 10); t_int (zi 1000) ]);
    ("expMod exp 0", bapp ExpModInteger [ t_int (zi 5); t_int (zi 0); t_int (zi 7) ]);
    ("expMod modulus 1", bapp ExpModInteger [ t_int (zi 2); t_int (zi 10); t_int (zi 1) ]);
    ("expMod modulus 0 fails",
      bapp ExpModInteger [ t_int (zi 2); t_int (zi 10); t_int (zi 0) ]);
    ("expMod modulus negative fails",
      bapp ExpModInteger [ t_int (zi 2); t_int (zi 10); t_int (zi (-5)) ]);
    ("expMod negative exponent invertible",
      bapp ExpModInteger [ t_int (zi 2); t_int (zi (-1)); t_int (zi 5) ]);
    ("expMod negative exponent non-invertible fails",
      bapp ExpModInteger [ t_int (zi 2); t_int (zi (-1)); t_int (zi 4) ]);
    ("expMod negative base",
      bapp ExpModInteger [ t_int (zi (-2)); t_int (zi 3); t_int (zi 5) ]);
    ("expMod huge exponent",
      bapp ExpModInteger
        [ t_int (zi 7); t_int (Z.shift_left Z.one 100); t_int (zi 97) ]);

    (* --- bytestrings and strings --- *)
    ("appendByteString", bapp AppendByteString [ bs "aa"; bs "bbcc" ]);
    ("appendByteString empty", bapp AppendByteString [ bs ""; bs "aa" ]);
    ("consByteString 0", bapp ConsByteString [ t_int (zi 0); bs "aa" ]);
    ("consByteString 255", bapp ConsByteString [ t_int (zi 255); bs "aa" ]);
    ("consByteString -1 fails", bapp ConsByteString [ t_int (zi (-1)); bs "aa" ]);
    ("consByteString 256 fails", bapp ConsByteString [ t_int (zi 256); bs "aa" ]);
    ("sliceByteString basic",
      bapp SliceByteString [ t_int (zi 1); t_int (zi 2); bs "01020304" ]);
    ("sliceByteString negative start clamps",
      bapp SliceByteString [ t_int (zi (-3)); t_int (zi 2); bs "01020304" ]);
    ("sliceByteString negative len clamps empty",
      bapp SliceByteString [ t_int (zi 1); t_int (zi (-2)); bs "01020304" ]);
    ("sliceByteString start past end",
      bapp SliceByteString [ t_int (zi 99); t_int (zi 2); bs "0102" ]);
    ("sliceByteString len past end",
      bapp SliceByteString [ t_int (zi 2); t_int (zi 99); bs "01020304" ]);
    ("sliceByteString start i64 overflow fails",
      bapp SliceByteString [ t_int (Z.add i64max (zi 1)); t_int (zi 1); bs "aa" ]);
    ("sliceByteString len i64 overflow fails",
      bapp SliceByteString [ t_int (zi 0); t_int (Z.add i64max (zi 1)); bs "aa" ]);
    ("lengthOfByteString empty", bapp LengthOfByteString [ bs "" ]);
    ("lengthOfByteString 3", bapp LengthOfByteString [ bs "010203" ]);
    ("indexByteString in bounds", bapp IndexByteString [ bs "0a14"; t_int (zi 1) ]);
    ("indexByteString out of bounds fails",
      bapp IndexByteString [ bs "0a14"; t_int (zi 2) ]);
    ("indexByteString negative fails",
      bapp IndexByteString [ bs "0a14"; t_int (zi (-1)) ]);
    ("equalsByteString", bapp EqualsByteString [ bs "aa"; bs "aa" ]);
    ("lessThanByteString prefix",
      bapp LessThanByteString [ bs "aa"; bs "aa00" ]);
    ("lessThanEqualsByteString eq",
      bapp LessThanEqualsByteString [ bs "ab"; bs "aa" ]);
    ("appendString", bapp AppendString [ t_str "foo"; t_str "bar" ]);
    ("equalsString", bapp EqualsString [ t_str "héllo"; t_str "héllo" ]);
    ("encodeUtf8 ascii", bapp EncodeUtf8 [ t_str "hello" ]);
    ("encodeUtf8 unicode", bapp EncodeUtf8 [ t_str "héllo😀" ]);
    ("decodeUtf8 ascii valid", bapp DecodeUtf8 [ bs "68656c6c6f" ]);
    ("decodeUtf8 unicode valid", bapp DecodeUtf8 [ bs "c3a9" ]);
    ("decodeUtf8 emoji valid", bapp DecodeUtf8 [ bs "f09f9880" ]);
    ("decodeUtf8 ff invalid fails", bapp DecodeUtf8 [ bs "ff" ]);
    ("decodeUtf8 overlong fails", bapp DecodeUtf8 [ bs "c080" ]);
    ("decodeUtf8 surrogate fails", bapp DecodeUtf8 [ bs "eda080" ]);
    ("decodeUtf8 truncated fails", bapp DecodeUtf8 [ bs "e282" ]);
    ("decodeUtf8 lone continuation fails", bapp DecodeUtf8 [ bs "80" ]);
    ("decodeUtf8 beyond U+10FFFF fails", bapp DecodeUtf8 [ bs "f4908080" ]);
    ("decodeUtf8 NUL", bapp DecodeUtf8 [ bs "00" ]);
    ("decodeUtf8 SOH", bapp DecodeUtf8 [ bs "01" ]);
    ("decodeUtf8 US", bapp DecodeUtf8 [ bs "1f" ]);
    ("decodeUtf8 DEL", bapp DecodeUtf8 [ bs "7f" ]);
    ("integerToByteString BE minimal zero",
      bapp IntegerToByteString [ t_bool true; t_int (zi 0); t_int (zi 0) ]);
    ("integerToByteString BE padded",
      bapp IntegerToByteString [ t_bool true; t_int (zi 4); t_int (zi 258) ]);
    ("integerToByteString LE padded",
      bapp IntegerToByteString [ t_bool false; t_int (zi 4); t_int (zi 258) ]);
    ("integerToByteString LE minimal",
      bapp IntegerToByteString [ t_bool false; t_int (zi 0); t_int (zi 258) ]);
    ("integerToByteString too small width fails",
      bapp IntegerToByteString [ t_bool true; t_int (zi 1); t_int (zi 256) ]);
    ("integerToByteString negative value fails",
      bapp IntegerToByteString [ t_bool true; t_int (zi 0); t_int (zi (-1)) ]);
    ("integerToByteString negative width fails",
      bapp IntegerToByteString [ t_bool true; t_int (zi (-1)); t_int (zi 5) ]);
    ("integerToByteString width 8193 fails",
      bapp IntegerToByteString [ t_bool true; t_int (zi 8193); t_int (zi 1) ]);
    ("integerToByteString width 8192 length",
      bapp LengthOfByteString
        [ bapp IntegerToByteString [ t_bool true; t_int (zi 8192); t_int (zi 1) ] ]);
    ("byteStringToInteger BE",
      bapp ByteStringToInteger [ t_bool true; bs "0102" ]);
    ("byteStringToInteger LE",
      bapp ByteStringToInteger [ t_bool false; bs "0102" ]);
    ("byteStringToInteger empty",
      bapp ByteStringToInteger [ t_bool true; bs "" ]);
    ("byteStringToInteger long",
      bapp ByteStringToInteger [ t_bool true; bs "ffffffffffffffffffff" ]);

    (* --- PV11 bitwise --- *)
    ("andByteString pad=true unequal",
      bapp AndByteString [ t_bool true; bs "ff"; bs "0f00" ]);
    ("andByteString pad=false unequal",
      bapp AndByteString [ t_bool false; bs "ff"; bs "0f00" ]);
    ("andByteString pad=true unequal swapped",
      bapp AndByteString [ t_bool true; bs "0f00"; bs "ff" ]);
    ("orByteString pad=true unequal",
      bapp OrByteString [ t_bool true; bs "f0"; bs "0f00" ]);
    ("orByteString pad=false unequal",
      bapp OrByteString [ t_bool false; bs "f0"; bs "0f00" ]);
    ("xorByteString pad=true unequal",
      bapp XorByteString [ t_bool true; bs "ff"; bs "0f00" ]);
    ("xorByteString pad=false unequal",
      bapp XorByteString [ t_bool false; bs "ff"; bs "0f00" ]);
    ("andByteString both empty",
      bapp AndByteString [ t_bool true; bs ""; bs "" ]);
    ("complementByteString", bapp ComplementByteString [ bs "0f55" ]);
    ("complementByteString empty", bapp ComplementByteString [ bs "" ]);
    ("readBit set", bapp TestBitByteString [ bs "80"; t_int (zi 7) ]);
    ("readBit clear", bapp TestBitByteString [ bs "80"; t_int (zi 0) ]);
    ("readBit out of range fails",
      bapp TestBitByteString [ bs "80"; t_int (zi 8) ]);
    ("readBit negative fails",
      bapp TestBitByteString [ bs "80"; t_int (zi (-1)) ]);
    ("readBit empty fails", bapp TestBitByteString [ bs ""; t_int (zi 0) ]);
    ("writeBits set",
      bapp WriteBitByteString [ bs "00"; t_list_int [ zi 0; zi 7 ]; t_bool true ]);
    ("writeBits clear",
      bapp WriteBitByteString [ bs "ff"; t_list_int [ zi 0; zi 7 ]; t_bool false ]);
    ("writeBits empty index list",
      bapp WriteBitByteString [ bs "aa"; t_list_int []; t_bool true ]);
    ("writeBits out of range fails",
      bapp WriteBitByteString [ bs "aa"; t_list_int [ zi 8 ]; t_bool true ]);
    ("writeBits negative index fails",
      bapp WriteBitByteString [ bs "aa"; t_list_int [ zi (-1) ]; t_bool true ]);
    ("replicateByte 3", bapp ReplicateByte [ t_int (zi 3); t_int (zi 65) ]);
    ("replicateByte 0", bapp ReplicateByte [ t_int (zi 0); t_int (zi 65) ]);
    ("replicateByte negative count fails",
      bapp ReplicateByte [ t_int (zi (-1)); t_int (zi 65) ]);
    ("replicateByte byte 256 fails",
      bapp ReplicateByte [ t_int (zi 3); t_int (zi 256) ]);
    ("replicateByte 8193 fails",
      bapp ReplicateByte [ t_int (zi 8193); t_int (zi 65) ]);
    ("replicateByte 8192 length",
      bapp LengthOfByteString
        [ bapp ReplicateByte [ t_int (zi 8192); t_int (zi 65) ] ]);
    ("shiftByteString left", bapp ShiftByteString [ bs "01"; t_int (zi 1) ]);
    ("shiftByteString right", bapp ShiftByteString [ bs "80"; t_int (zi (-1)) ]);
    ("shiftByteString zero", bapp ShiftByteString [ bs "ab"; t_int (zi 0) ]);
    ("shiftByteString huge in-range vanishes",
      bapp ShiftByteString [ bs "ff"; t_int i64max ]);
    ("regression: shiftByteString i64 overflow fails",
      bapp ShiftByteString [ bs "ff"; t_int (Z.add i64max (zi 1)) ]);
    ("regression: shiftByteString i64 underflow fails",
      bapp ShiftByteString [ bs "ff"; t_int (Z.sub i64min (zi 1)) ]);
    ("rotateByteString positive", bapp RotateByteString [ bs "81"; t_int (zi 1) ]);
    ("rotateByteString negative", bapp RotateByteString [ bs "81"; t_int (zi (-1)) ]);
    ("rotateByteString full turn", bapp RotateByteString [ bs "81"; t_int (zi 8) ]);
    ("rotateByteString empty", bapp RotateByteString [ bs ""; t_int (zi 3) ]);
    ("rotateByteString huge in-range",
      bapp RotateByteString [ bs "81"; t_int i64max ]);
    ("regression: rotateByteString i64 overflow fails",
      bapp RotateByteString [ bs "81"; t_int (Z.add i64max (zi 1)) ]);
    ("countSetBits empty", bapp CountSetBits [ bs "" ]);
    ("countSetBits ff", bapp CountSetBits [ bs "ff" ]);
    ("countSetBits mixed", bapp CountSetBits [ bs "f0aa" ]);
    ("findFirstSetBit empty", bapp FindFirstSetBit [ bs "" ]);
    ("findFirstSetBit none set", bapp FindFirstSetBit [ bs "0000" ]);
    ("findFirstSetBit at 0", bapp FindFirstSetBit [ bs "01" ]);
    ("findFirstSetBit at 7", bapp FindFirstSetBit [ bs "80" ]);
    ("findFirstSetBit at 9", bapp FindFirstSetBit [ bs "0080" ]);
    ("u64max sanity (no-op probe value)",
      bapp EqualsInteger [ t_int u64max; t_int u64max ]);
  ]

let battery_part3 : (string * U.term) list =
  let open U in
  let ser d = bapp SerialiseData [ t_data d ] in
  let g1h msg dst =
    bapp Bls12_381_G1_hashToGroup [ t_bytes msg; t_bytes dst ]
  in
  let g2h msg dst =
    bapp Bls12_381_G2_hashToGroup [ t_bytes msg; t_bytes dst ]
  in
  let ada_value =
    U.Map
      [ (dB "", U.Map [ (dB "", dI 5) ]);
        (dB "6161616161616161616161616161616161616161616161616161616161", U.Map [ (dB "746f6b", dI (-7)) ]) ]
  in
  [
    (* --- Data constructors/selectors --- *)
    ("constrData basic",
      bapp ConstrData [ t_int (zi 3); t_list_data [ dI 1; dB "aa" ] ]);
    ("regression: constrData negative tag fails",
      bapp ConstrData [ t_int (zi (-1)); t_list_data [] ]);
    ("regression: constrData tag 2^64 fails",
      bapp ConstrData [ t_int (Z.shift_left Z.one 64); t_list_data [] ]);
    ("constrData tag i64max ok",
      bapp ConstrData
        [ t_int (Z.pred (Z.shift_left Z.one 63)); t_list_data [] ]);
    ("mapData roundtrip",
      bapp MapData [ t_list_pairdata [ (dI 1, dB "aa"); (dI 2, dI 3) ] ]);
    ("listData roundtrip",
      bapp ListData [ t_list_data [ dI 1; U.DataList [ dB "bb" ] ] ]);
    ("iData", bapp IData [ t_int (zi (-42)) ]);
    ("bData", bapp BData [ bs "dead" ]);
    ("unConstrData", bapp UnConstrData [ t_data (U.Constr (zi 2, [ dI 9 ])) ]);
    ("unConstrData wrong variant fails", bapp UnConstrData [ t_data (dI 1) ]);
    ("unMapData", bapp UnMapData [ t_data (U.Map [ (dI 1, dB "aa") ]) ]);
    ("unMapData wrong variant fails", bapp UnMapData [ t_data (dB "aa") ]);
    ("unListData", bapp UnListData [ t_data (U.DataList [ dI 1 ]) ]);
    ("unListData wrong variant fails", bapp UnListData [ t_data (dI 1) ]);
    ("unIData", bapp UnIData [ t_data (dI 123) ]);
    ("unBData", bapp UnBData [ t_data (dB "cafe") ]);
    ("unIData wrong variant fails", bapp UnIData [ t_data (dB "aa") ]);
    ("equalsData equal nested",
      bapp EqualsData
        [ t_data (U.Constr (zi 1, [ U.DataList [ dI 2 ] ]));
          t_data (U.Constr (zi 1, [ U.DataList [ dI 2 ] ])) ]);
    ("equalsData not equal",
      bapp EqualsData [ t_data (dI 1); t_data (dI 2) ]);
    ("mkPairData", bapp MkPairData [ t_data (dI 1); t_data (dB "aa") ]);
    ("mkPairData wrong type fails",
      bapp MkPairData [ t_int (zi 1); t_data (dB "aa") ]);
    ("mkNilData", bapp MkNilData [ t_unit ]);
    ("mkNilData non-unit fails", bapp MkNilData [ t_int (zi 1) ]);
    ("mkNilPairData", bapp MkNilPairData [ t_unit ]);
    ("fstPair forced twice",
      fapp FstPair [ t_pair_int_bool (zi 5) true ]);
    ("sndPair forced twice",
      fapp SndPair [ t_pair_int_bool (zi 5) true ]);
    ("fstPair wrong type fails", fapp FstPair [ t_int (zi 1) ]);
    ("headList ok", fapp HeadList [ t_list_int [ zi 1; zi 2 ] ]);
    ("headList empty fails", fapp HeadList [ t_list_int [] ]);
    ("tailList ok", fapp TailList [ t_list_int [ zi 1; zi 2 ] ]);
    ("tailList empty fails", fapp TailList [ t_list_int [] ]);
    ("nullList empty", fapp NullList [ t_list_int [] ]);
    ("nullList cons", fapp NullList [ t_list_bytes [ bytes_of_hex "aa" ] ]);
    ("dropList 0", fapp DropList [ t_int (zi 0); t_list_int [ zi 1; zi 2 ] ]);
    ("dropList negative count", fapp DropList [ t_int (zi (-3)); t_list_int [ zi 1 ] ]);
    ("dropList 1", fapp DropList [ t_int (zi 1); t_list_int [ zi 1; zi 2; zi 3 ] ]);
    ("dropList past end", fapp DropList [ t_int (zi 99); t_list_int [ zi 1 ] ]);
    ("dropList huge count",
      fapp DropList [ t_int (Z.shift_left Z.one 70); t_list_int [ zi 1; zi 2 ] ]);
    ("dropList empty list", fapp DropList [ t_int (zi 5); t_list_int [] ]);
    ("mkCons int ok",
      fapp MkCons [ t_int (zi 5); t_list_int [ zi 6 ] ]);
    ("regression: mkCons element type mismatch fails",
      fapp MkCons [ t_int (zi 5); bapp MkNilPairData [ t_unit ] ]);
    ("regression: mkCons bytes into int list fails",
      fapp MkCons [ bs "aa"; t_list_int [] ]);
    ("mkCons pairdata ok",
      fapp MkCons [ t_pair_data (dI 1) (dI 2); t_list_pairdata [] ]);

    (* --- Value builtins --- *)
    ("unValueData valid", bapp UnValueData [ t_data ada_value ]);
    ("lookupCoin hit",
      bapp LookupCoin [ bs ""; bs ""; bapp UnValueData [ t_data ada_value ] ]);
    ("lookupCoin token hit",
      bapp LookupCoin
        [ bs "6161616161616161616161616161616161616161616161616161616161";
          bs "746f6b"; bapp UnValueData [ t_data ada_value ] ]);
    ("lookupCoin miss",
      bapp LookupCoin [ bs "aa"; bs "bb"; bapp UnValueData [ t_data ada_value ] ]);
    ("unValueData zero quantity fails",
      bapp UnValueData
        [ t_data (U.Map [ (dB "", U.Map [ (dB "", dI 0) ]) ]) ]);
    ("unValueData unsorted currency fails",
      bapp UnValueData
        [ t_data
            (U.Map
               [ (dB "bb", U.Map [ (dB "", dI 1) ]);
                 (dB "aa", U.Map [ (dB "", dI 2) ]) ]) ]);
    ("unValueData empty inner map fails",
      bapp UnValueData [ t_data (U.Map [ (dB "", U.Map []) ]) ]);
    ("unValueData oversized currency fails",
      bapp UnValueData
        [ t_data
            (U.Map [ (U.B (Bytes.make 33 '\xaa'), U.Map [ (dB "", dI 1) ]) ]) ]);
    ("unValueData quantity at bound fails",
      bapp UnValueData
        [ t_data
            (U.Map
               [ (dB "", U.Map [ (dB "", U.I (Z.shift_left Z.one 127)) ]) ]) ]);
    ("unValueData non-map fails", bapp UnValueData [ t_data (dI 1) ]);
    ("lookupCoin wrong value type fails",
      bapp LookupCoin [ bs ""; bs ""; t_data ada_value ]);

    (* --- hashes and signature verification --- *)
    ("sha2_256 abc", bapp Sha2_256 [ bs "616263" ]);
    ("sha2_256 empty", bapp Sha2_256 [ bs "" ]);
    ("sha3_256 abc", bapp Sha3_256 [ bs "616263" ]);
    ("keccak_256 abc", bapp Keccak_256 [ bs "616263" ]);
    ("blake2b_256 abc", bapp Blake2b_256 [ bs "616263" ]);
    ("blake2b_224 abc", bapp Blake2b_224 [ bs "616263" ]);
    ("ripemd_160 empty", bapp Ripemd_160 [ bs "" ]);
    ("ripemd_160 long", bapp Ripemd_160 [ bs "6162636465666768696a6b6c6d6e6f707172737475767778797a31323334353637383940" ]);
    ("sha2_256 wrong type fails", bapp Sha2_256 [ t_int (zi 1) ]);
    ("ed25519 random 32/64 (false)",
      bapp VerifyEd25519Signature
        [ t_bytes (Bytes.make 32 '\x11'); bs "00ff"; t_bytes (Bytes.make 64 '\x22') ]);
    ("ed25519 vector (agreement either way)",
      bapp VerifyEd25519Signature
        [ bs "d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a";
          bs "";
          bs "e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e06522490155500" ]);
    ("ed25519 short pk fails",
      bapp VerifyEd25519Signature
        [ bs "aabb"; bs ""; t_bytes (Bytes.make 64 '\x22') ]);
    ("ed25519 short sig fails",
      bapp VerifyEd25519Signature
        [ t_bytes (Bytes.make 32 '\x11'); bs ""; bs "aabb" ]);
    ("ecdsa random triple (agreement)",
      bapp VerifyEcdsaSecp256k1Signature
        [ t_bytes (Bytes.make 33 '\x02'); t_bytes (Bytes.make 32 '\x33');
          t_bytes (Bytes.make 64 '\x44') ]);
    ("ecdsa short pk fails",
      bapp VerifyEcdsaSecp256k1Signature
        [ bs "02"; t_bytes (Bytes.make 32 '\x33'); t_bytes (Bytes.make 64 '\x44') ]);
    ("ecdsa short msg fails",
      bapp VerifyEcdsaSecp256k1Signature
        [ t_bytes (Bytes.make 33 '\x02'); bs "aa"; t_bytes (Bytes.make 64 '\x44') ]);
    ("schnorr random triple (agreement)",
      bapp VerifySchnorrSecp256k1Signature
        [ t_bytes (Bytes.make 32 '\x11'); bs "msg"; t_bytes (Bytes.make 64 '\x22') ]);
    ("schnorr short pk fails",
      bapp VerifySchnorrSecp256k1Signature
        [ bs "aa"; bs "msg"; t_bytes (Bytes.make 64 '\x22') ]);
    ("schnorr short sig fails",
      bapp VerifySchnorrSecp256k1Signature
        [ t_bytes (Bytes.make 32 '\x11'); bs "msg"; bs "aa" ]);

    (* --- BLS12-381 --- *)
    ("g1 hash compress",
      bapp Bls12_381_G1_compress [ g1h (bytes_of_hex "616263") (bytes_of_hex "64657374") ]);
    ("g2 hash compress",
      bapp Bls12_381_G2_compress [ g2h (bytes_of_hex "616263") (bytes_of_hex "64657374") ]);
    ("g1 hash empty dst compress",
      bapp Bls12_381_G1_compress [ g1h (bytes_of_hex "61") Bytes.empty ]);
    ("g1 hash dst 255 ok",
      bapp Bls12_381_G1_equal
        [ g1h (bytes_of_hex "61") (Bytes.make 255 '\x64');
          g1h (bytes_of_hex "61") (Bytes.make 255 '\x64') ]);
    ("g1 hash dst 256 fails",
      bapp Bls12_381_G1_equal
        [ g1h (bytes_of_hex "61") (Bytes.make 256 '\x64');
          g1h (bytes_of_hex "61") (Bytes.make 256 '\x64') ]);
    ("g2 hash dst 256 fails",
      bapp Bls12_381_G2_equal
        [ g2h (bytes_of_hex "61") (Bytes.make 256 '\x64');
          g2h (bytes_of_hex "61") (Bytes.make 256 '\x64') ]);
    ("g1 uncompress identity compress rt",
      bapp Bls12_381_G1_compress
        [ bapp Bls12_381_G1_uncompress
            [ t_bytes (Bytes.cat (Bytes.of_string "\xc0") (Bytes.make 47 '\x00')) ] ]);
    ("g2 uncompress identity compress rt",
      bapp Bls12_381_G2_compress
        [ bapp Bls12_381_G2_uncompress
            [ t_bytes (Bytes.cat (Bytes.of_string "\xc0") (Bytes.make 95 '\x00')) ] ]);
    ("g1 uncompress random 48 (agreement)",
      bapp Bls12_381_G1_compress
        [ bapp Bls12_381_G1_uncompress [ t_bytes (Bytes.make 48 '\x55') ] ]);
    ("g2 uncompress random 96 (agreement)",
      bapp Bls12_381_G2_compress
        [ bapp Bls12_381_G2_uncompress [ t_bytes (Bytes.make 96 '\x55') ] ]);
    ("g1 uncompress wrong length fails",
      bapp Bls12_381_G1_uncompress [ bs "aabb" ]);
    ("g2 uncompress wrong length fails",
      bapp Bls12_381_G2_uncompress [ bs "aabb" ]);
    ("g1 add neg identity via scalarMul 0",
      bapp Bls12_381_G1_equal
        [ bapp Bls12_381_G1_add
            [ g1h (bytes_of_hex "61") (bytes_of_hex "64");
              bapp Bls12_381_G1_neg [ g1h (bytes_of_hex "61") (bytes_of_hex "64") ] ];
          bapp Bls12_381_G1_scalarMul
            [ t_int (zi 0); g1h (bytes_of_hex "62") (bytes_of_hex "64") ] ]);
    ("g1 scalarMul 0 is identity compress eq",
      bapp Bls12_381_G1_equal
        [ bapp Bls12_381_G1_scalarMul
            [ t_int (zi 0); g1h (bytes_of_hex "61") (bytes_of_hex "64") ];
          bapp Bls12_381_G1_scalarMul
            [ t_int (zi 0); g1h (bytes_of_hex "62") (bytes_of_hex "64") ] ]);
    ("g1 scalarMul negative",
      bapp Bls12_381_G1_equal
        [ bapp Bls12_381_G1_scalarMul
            [ t_int (zi (-1)); g1h (bytes_of_hex "61") (bytes_of_hex "64") ];
          bapp Bls12_381_G1_neg [ g1h (bytes_of_hex "61") (bytes_of_hex "64") ] ]);
    ("g2 scalarMul 2 vs add distinct points",
      bapp Bls12_381_G2_equal
        [ bapp Bls12_381_G2_add
            [ g2h (bytes_of_hex "61") (bytes_of_hex "64");
              g2h (bytes_of_hex "62") (bytes_of_hex "64") ];
          bapp Bls12_381_G2_add
            [ g2h (bytes_of_hex "62") (bytes_of_hex "64");
              g2h (bytes_of_hex "61") (bytes_of_hex "64") ] ]);
    ("g1 add self equals scalarMul 2 (canonical)",
      bapp Bls12_381_G1_equal
        [ bapp Bls12_381_G1_scalarMul
            [ t_int (zi 2); g1h (bytes_of_hex "61") (bytes_of_hex "64") ];
          bapp Bls12_381_G1_add
            [ g1h (bytes_of_hex "61") (bytes_of_hex "64");
              g1h (bytes_of_hex "61") (bytes_of_hex "64") ] ]);
    ("known pluc divergence: g2 add self vs scalarMul 2",
      bapp Bls12_381_G2_equal
        [ bapp Bls12_381_G2_scalarMul
            [ t_int (zi 2); g2h (bytes_of_hex "61") (bytes_of_hex "64") ];
          bapp Bls12_381_G2_add
            [ g2h (bytes_of_hex "61") (bytes_of_hex "64");
              g2h (bytes_of_hex "61") (bytes_of_hex "64") ] ]);
    ("millerLoop mulMlResult squared vs self finalVerify",
      let ml =
        bapp Bls12_381_millerLoop
          [ g1h (bytes_of_hex "61") (bytes_of_hex "64");
            g2h (bytes_of_hex "62") (bytes_of_hex "64") ]
      in
      bapp Bls12_381_finalVerify
        [ bapp Bls12_381_mulMlResult [ ml; ml ]; ml ]);
    ("finalVerify distinct false",
      bapp Bls12_381_finalVerify
        [ bapp Bls12_381_millerLoop
            [ g1h (bytes_of_hex "61") (bytes_of_hex "64");
              g2h (bytes_of_hex "62") (bytes_of_hex "64") ];
          bapp Bls12_381_millerLoop
            [ g1h (bytes_of_hex "63") (bytes_of_hex "64");
              g2h (bytes_of_hex "62") (bytes_of_hex "64") ] ]);
    ("finalVerify zero MlResult (agreement probe)",
      let inf_g1 =
        bapp Bls12_381_G1_uncompress
          [ t_bytes (Bytes.cat (Bytes.of_string "\xc0") (Bytes.make 47 '\x00')) ]
      in
      let ml =
        bapp Bls12_381_millerLoop
          [ inf_g1; g2h (bytes_of_hex "62") (bytes_of_hex "64") ]
      in
      bapp Bls12_381_finalVerify [ ml; ml ]);
    ("g1 add wrong type fails",
      bapp Bls12_381_G1_add [ t_int (zi 1); g1h (bytes_of_hex "61") (bytes_of_hex "64") ]);
    ("mlresult bare final (exact bytes)",
      bapp Bls12_381_millerLoop
        [ g1h (bytes_of_hex "61") (bytes_of_hex "64");
          g2h (bytes_of_hex "62") (bytes_of_hex "64") ]);
    ("g1 element bare final",
      g1h (bytes_of_hex "616263") (bytes_of_hex "64657374"));

    (* --- partial / over-application / wrong types --- *)
    ("partial addInteger final", bapp AddInteger [ t_int (zi 2) ]);
    ("bare addInteger final", U.Builtin AddInteger);
    ("partial forced fstPair final", U.Force (U.Builtin FstPair));
    ("forced ifThenElse final", U.Force (U.Builtin IfThenElse));
    ("over-applied addInteger fails",
      bapp AddInteger [ t_int (zi 1); t_int (zi 2); t_int (zi 3) ]);
    ("apply constant fails", U.Apply (t_int (zi 1), t_int (zi 2)));
    ("apply delay fails", U.Apply (U.Delay (t_int (zi 1)), t_int (zi 2)));
    ("apply builtin result fails",
      U.Apply (bapp AddInteger [ t_int (zi 1); t_int (zi 2) ], t_int (zi 3)));
    ("force partial monomorphic fails",
      U.Force (bapp AddInteger [ t_int (zi 1) ]));
    ("iData wrong type fails", bapp IData [ bs "aa" ]);
    ("unIData non-data fails", bapp UnIData [ t_int (zi 1) ]);
    ("headList non-list fails", fapp HeadList [ t_int (zi 1) ]);
    ("lengthOfByteString wrong type fails",
      bapp LengthOfByteString [ t_int (zi 1) ]);
    ("serialiseData wrong type fails", bapp SerialiseData [ t_int (zi 1) ]);
  ]
  @ (let ints =
       [ Z.zero; Z.one; zi 23; zi 24; zi 255; zi 256; zi 65535; zi 65536;
         Z.pred (Z.shift_left Z.one 32); Z.shift_left Z.one 32;
         Z.pred (Z.shift_left Z.one 64); Z.shift_left Z.one 64;
         Z.neg (zi 1); Z.neg (zi 24); Z.neg (zi 1000);
         Z.neg (Z.shift_left Z.one 64);
         Z.sub (Z.neg (Z.shift_left Z.one 64)) Z.one;
         Z.pred (Z.shift_left Z.one 128);
         Z.neg (Z.shift_left Z.one 127) ]
     in
     List.map
       (fun z -> ("regression: serialiseData I " ^ Z.to_string z, ser (U.I z)))
       ints)
  @ (let bytess =
       [ 0; 1; 23; 24; 63; 64; 65; 127; 128; 300 ]
     in
     List.map
       (fun n ->
         ( "regression: serialiseData B len " ^ string_of_int n,
           ser (U.B (Bytes.make n '\xaa')) ))
       bytess)
  @ [ ("regression: serialiseData List empty", ser (U.DataList []));
      ("regression: serialiseData List 1", ser (U.DataList [ dI 1 ]));
      ("regression: serialiseData List 25",
        ser (U.DataList (List.init 25 (fun _ -> dI 1))));
      ("regression: serialiseData Map empty", ser (U.Map []));
      ("regression: serialiseData Map 1", ser (U.Map [ (dI 1, dI 2) ]));
      ("regression: serialiseData Map 2",
        ser (U.Map [ (dI 1, dI 2); (dI 3, dI 4) ]));
      ("regression: serialiseData Map 25",
        ser (U.Map (List.init 25 (fun i -> (dI i, dI i)))));
      ("regression: serialiseData nested",
        ser
          (U.Constr
             ( zi 2,
               [ U.DataList [ dI 1 ];
                 U.Map [ (dB "aa", U.Constr (zi 0, [])) ] ] ))) ]
  @ (let tags = [ 0; 1; 6; 7; 8; 100; 127; 128; 129; 255; 256; 1000; 65535 ] in
     List.map
       (fun t ->
         ( "regression: serialiseData Constr tag " ^ string_of_int t ^ " f1",
           ser (U.Constr (zi t, [ dI 1 ])) ))
       tags
     @ List.map
         (fun t ->
           ( "regression: serialiseData Constr tag " ^ string_of_int t ^ " f0",
             ser (U.Constr (zi t, [])) ))
         [ 0; 7; 128 ])

(** [expModInteger] size-role probes: the base>modulus limb case
    carries [pluc]'s extra half-charge (see
    [Plutus_v3_cost_model] in [src/backend/plutus_v3_cost_model.ml]);
    the equal-limb and smaller-base cases must not. *)
let expmod_cost_battery : (string * U.term) list =
  let w n = Z.pred (Z.shift_left Z.one (64 * n)) in
  [
    ( "cost: expMod base words2 > modulus words1",
      bapp U.ExpModInteger [ t_int (w 2); t_int (zi 10); t_int (zi 1000) ] );
    ( "cost: expMod base words3 > modulus words2",
      bapp U.ExpModInteger [ t_int (w 3); t_int (w 2); t_int (w 2) ] );
    ( "cost: expMod base words == modulus words",
      bapp U.ExpModInteger [ t_int (w 2); t_int (zi 7); t_int (w 2) ] );
    ( "cost: expMod base words1 < modulus words2",
      bapp U.ExpModInteger [ t_int (zi 5); t_int (zi 3); t_int (w 2) ] );
    ( "cost: serialiseData I (-2^64) encoding-magnitude boundary",
      bapp U.SerialiseData [ t_data (U.I (Z.neg (Z.shift_left Z.one 64))) ] );
    ( "cost: equalsData I (-2^64) vs I (2^64)",
      bapp U.EqualsData
        [
          t_data (U.I (Z.neg (Z.shift_left Z.one 64)));
          t_data (U.I (Z.shift_left Z.one 64));
        ] );
  ]

let battery = battery_part1 @ battery_part2 @ battery_part3 @ expmod_cost_battery

(** Cases compared only between the two internal evaluators: De
    Bruijn terms (no faithful textual-oracle form), unbound names,
    negative-tag Data (unreachable from oracle text), and the
    [mkCons] closure-head representation limit (pinned [pluc]
    segfaults there; both internal evaluators fail cleanly). *)
let internal_only_battery : (string * U.term) list =
  let open U in
  let db0 = Var (DeBruijn 0) in
  [
    ("debruijn identity", Apply (Lambda (Name ("x", 1), db0), Constant (Integer (zi 9))));
    ("debruijn nested capture",
      Apply
        ( Apply
            (Lambda
               ( Name ("x", 2),
                 Lambda (Name ("y", 3), Var (DeBruijn 1)) ),
              Constant (Integer (zi 5)) ),
          Constant (Integer (zi 6)) ));
    ("debruijn shadow",
      Apply
        ( Lambda
            ( Name ("x", 4),
              Apply
                (Lambda (Name ("x", 5), db0), Constant (Integer (zi 7))) ),
          Constant (Integer (zi 99)) ));
    ("debruijn out of range fails", Var (DeBruijn 3));
    ("debruijn under delay force",
      Force (Delay (Apply (Lambda (Name ("x", 6), db0), Constant (Integer (zi 4))))));
    ("debruijn in constr field",
      Apply
        ( Lambda
            ( Name ("x", 7),
              Constr (0, [ Var (DeBruijn 0); Constant (Integer (zi 1)) ]) ),
          Constant (Integer (zi 8)) ));
    ("unbound named var fails", Var (Name ("ghost", 4242)));
    ("serialiseData negative constr tag fails (internal)",
      bapp SerialiseData [ t_data (U.Constr (zi (-1), [])) ]);
    ("unConstrData negative tag (internal)",
      bapp UnConstrData [ t_data (U.Constr (zi (-1), [ dI 5 ])) ]);
    ("mkCons closure head fails cleanly (internal)",
      fapp MkCons
        [ Lambda (Name ("x", 8), Var (Name ("x", 8)));
          bapp MkNilData [ t_unit ] ]);
  ]

(* ------------------------------------------------------------------ *)
(* Structural shrinker                                                 *)
(*                                                                     *)
(* [shrink_candidates t] enumerates one-step reductions: replace any *)
(* subterm by a smaller alternative (unit/error/constants, children, *)
(* dropped applications/arguments/branches/fields/elements,         *)
(* simplified integers). [shrink pred t] greedily descends while     *)
(* [pred] keeps holding, bounded. The predicate is supplied by the   *)
(* caller (oracle divergence, internal divergence, or a structural  *)
(* pattern in the shrinker unit test).                               *)
(* ------------------------------------------------------------------ *)

let rec shrink_data_candidates : U.data -> U.data list = function
  | U.I z ->
      let simp =
        [ Z.zero; Z.one; Z.minus_one ]
        |> List.filter (fun v -> Z.abs v < Z.abs z)
      in
      List.map (fun v -> U.I v) simp
  | U.B bs ->
      let half = Bytes.sub bs 0 (Bytes.length bs / 2) in
      let one = if Bytes.length bs = 0 then [] else [ Bytes.sub bs 0 1 ] in
      List.map (fun b -> U.B b) (List.filter (fun b -> Bytes.length b < Bytes.length bs) (Bytes.empty :: half :: one))
  | U.DataList ds ->
      let drops =
        List.mapi
          (fun i _ -> List.filteri (fun j _ -> j <> i) ds)
          ds
      in
      List.map (fun ds -> U.DataList ds) drops
      @ List.concat
          (List.mapi
             (fun i d ->
               List.map
                 (fun d' ->
                   U.DataList (List.mapi (fun j x -> if j = i then d' else x) ds))
                 (shrink_data_candidates d))
             ds)
      @ [ U.I Z.zero ]
  | U.Map pairs ->
      let drops =
        List.mapi (fun i _ -> List.filteri (fun j _ -> j <> i) pairs) pairs
      in
      List.map (fun ps -> U.Map ps) drops
      @ List.concat
          (List.mapi
             (fun i (k, v) ->
               List.map
                 (fun k' -> U.Map (List.mapi (fun j p -> if j = i then (k', v) else p) pairs))
                 (shrink_data_candidates k)
               @ List.map
                   (fun v' -> U.Map (List.mapi (fun j p -> if j = i then (k, v') else p) pairs))
                   (shrink_data_candidates v))
             pairs)
      @ [ U.I Z.zero ]
  | U.Constr (tag, fields) ->
      let drops =
        List.mapi (fun i _ -> List.filteri (fun j _ -> j <> i) fields) fields
      in
      List.map (fun fs -> (U.Constr (tag, fs) : U.data)) drops
      @ List.concat
          (List.mapi
             (fun i d ->
               List.map
                 (fun d' ->
                   (U.Constr (tag, List.mapi (fun j x -> if j = i then d' else x) fields) : U.data))
                 (shrink_data_candidates d))
             fields)
      @ [ U.I Z.zero; (U.Constr (Z.zero, []) : U.data) ]

let rec shrink_const_candidates = function
  | U.Integer z ->
      [ Z.zero; Z.one; Z.minus_one; Z.of_int 2; Z.of_int (-2) ]
      |> List.filter (fun v -> Z.abs v < Z.abs z || (v = Z.zero && z <> Z.zero))
      |> List.map (fun v -> U.Integer v)
  | U.ByteString bs ->
      let half = Bytes.sub bs 0 (Bytes.length bs / 2) in
      (Bytes.empty :: (if Bytes.length bs = 0 then [] else [ half ]))
      |> List.filter (fun b -> Bytes.length b < Bytes.length bs)
      |> List.map (fun b -> U.ByteString b)
  | U.String s ->
      [ ""; String.sub s 0 (String.length s / 2) ]
      |> List.filter (fun x -> String.length x < String.length s)
      |> List.map (fun x -> U.String x)
  | U.Bool _ -> [ U.Bool false ]
  | U.Unit -> []
  | U.Data d -> List.map (fun d -> U.Data d) (shrink_data_candidates d)
  | U.List (ty, xs) ->
      let drops = List.mapi (fun i _ -> List.filteri (fun j _ -> j <> i) xs) xs in
      List.map (fun xs -> U.List (ty, xs)) drops
      @ List.concat
          (List.mapi
             (fun i c ->
               List.map
                 (fun c' -> U.List (ty, List.mapi (fun j x -> if j = i then c' else x) xs))
                 (shrink_const_candidates c))
             xs)
      @ [ U.List (ty, []) ]
  | U.Pair (a, b, x, y) ->
      List.map (fun x' -> U.Pair (a, b, x', y)) (shrink_const_candidates x)
      @ List.map (fun y' -> U.Pair (a, b, x, y')) (shrink_const_candidates y)

let rec shrink_candidates (t : U.term) : U.term list =
  let generic =
    [ U.Constant U.Unit; U.Error; U.Constant (U.Integer Z.zero);
      U.Constant (U.Bool true) ]
  in
  let structural =
    match t with
    | U.TLocated (_, inner) -> shrink_candidates inner
    | U.Var _ -> []
    | U.Lambda (n, body) ->
        body :: List.map (fun b -> U.Lambda (n, b)) (shrink_candidates body)
    | U.Apply (f, x) ->
        f :: x
        :: (List.map (fun f' -> U.Apply (f', x)) (shrink_candidates f)
           @ List.map (fun x' -> U.Apply (f, x')) (shrink_candidates x))
    | U.Delay body ->
        body :: List.map (fun b -> U.Delay b) (shrink_candidates body)
    | U.Force body ->
        body :: List.map (fun b -> U.Force b) (shrink_candidates body)
    | U.Constant c -> List.map (fun c -> U.Constant c) (shrink_const_candidates c)
    | U.Constr (tag, fields) ->
        let drops =
          List.mapi (fun i _ -> List.filteri (fun j _ -> j <> i) fields) fields
        in
        List.map (fun fs -> U.Constr (tag, fs)) drops
        @ List.concat
            (List.mapi
               (fun i f ->
                 List.map
                   (fun f' ->
                     U.Constr (tag, List.mapi (fun j x -> if j = i then f' else x) fields))
                   (shrink_candidates f))
               fields)
    | U.Case (scrutinee, branches) ->
        let drops =
          List.mapi (fun i _ -> List.filteri (fun j _ -> j <> i) branches) branches
        in
        List.map (fun bs -> U.Case (scrutinee, bs)) drops
        @ List.map
            (fun s -> U.Case (s, branches))
            (shrink_candidates scrutinee)
        @ List.concat
            (List.mapi
               (fun i b ->
                 List.map
                   (fun b' ->
                     U.Case
                       ( scrutinee,
                         List.mapi (fun j x -> if j = i then b' else x) branches ))
                   (shrink_candidates b))
               branches)
    | U.Error | U.Builtin _ -> []
  in
  generic @ structural

let shrink ?(max_calls = 600) (pred : U.term -> bool) (term : U.term) :
    U.term =
  let calls = ref 0 in
  let seen : (string, unit) Hashtbl.t = Hashtbl.create 256 in
  let try_pred t =
    if !calls >= max_calls then false
    else (
      let key = term_text t in
      if Hashtbl.mem seen key then false
      else (
        Hashtbl.replace seen key ();
        incr calls;
        pred t))
  in
  let rec loop current =
    let candidates =
      shrink_candidates current
      |> List.filter (fun c -> term_text c <> term_text current)
    in
    match List.find_opt try_pred candidates with
    | Some next -> loop next
    | None -> current
  in
  loop term

let rec term_contains_pattern (pat : U.term) (t : U.term) : bool =
  if t = pat then true
  else
    match t with
    | U.TLocated (_, inner) -> term_contains_pattern pat inner
    | U.Lambda (_, b) | U.Delay b | U.Force b -> term_contains_pattern pat b
    | U.Apply (f, x) -> term_contains_pattern pat f || term_contains_pattern pat x
    | U.Constr (_, fs) -> List.exists (term_contains_pattern pat) fs
    | U.Case (s, bs) ->
        term_contains_pattern pat s || List.exists (term_contains_pattern pat) bs
    | U.Var _ | U.Constant _ | U.Error | U.Builtin _ -> false

(* ------------------------------------------------------------------ *)
(* Differential checker                                                *)
(* ------------------------------------------------------------------ *)

type counters = {
  mutable n_battery : int;
  mutable n_random : int;
  mutable n_pluc_checked : int;
  mutable n_pluc_known_g2 : int;
  mutable n_pluc_skipped : int;
  mutable n_aiken_checked : int;
  mutable n_aiken_skipped : int;
  mutable n_cost_checked : int;
  mutable n_cost_error_nocost : int;
  mutable n_cost_skipped : int;
  mutable n_calib_checked : int;
  mutable failures : string list;
}

let new_counters () =
  {
    n_battery = 0;
    n_random = 0;
    n_pluc_checked = 0;
    n_pluc_known_g2 = 0;
    n_pluc_skipped = 0;
    n_aiken_checked = 0;
    n_aiken_skipped = 0;
    n_cost_checked = 0;
    n_cost_error_nocost = 0;
    n_cost_skipped = 0;
    n_calib_checked = 0;
    failures = [];
  }

let normalize_key k =
  if String.length k >= 15 && String.sub k 0 15 = "fail:exception:" then
    "fail:exception"
  else k

(** External-divergence predicate used by the shrinker: both sides
    classified, keys differ, not the known G2-doubling [pluc] bug. *)
let external_divergent term =
  let ek = normalize_key (eval_key term) in
  match pluc_key term with
  | OKey k -> normalize_key k <> ek && not (contains_point_double term)
  | OFailure -> ek <> "fail" && not (contains_point_double term)
  | OParseFailure _ | OCrash _ | OTimeout | OUnsupported _ | OUnavailable ->
      false

let internal_divergent term =
  normalize_key (eval_key term) <> normalize_key (dap_key term)

let combined_divergent term = external_divergent term || internal_divergent term

let add_failure c msg =
  c.failures <- msg :: c.failures;
  Printf.eprintf "FAIL %s\n%!" msg

(** Exact @(cpu, mem)@ parity: [Dap_engine] on the wrapped term vs
    [pluc --costs-stdout] on the same wrapped program. Only reached
    when the {e value} already agrees with [pluc] (or is the known
    BLS-doubling divergence, whose costs are value-independent
    constants). Failing terms: [pluc] prints no cost line, recorded
    in [n_cost_error_nocost] — there is nothing to compare against. *)
let check_cost_parity (c : counters) ~section ~label term ek =
  let is_success =
    String.length ek > 3 && String.sub ek 0 3 = "ok:"
  in
  match pluc_cost_for_term term with
  | Some (pcpu, pmem) ->
      let _, dcpu, dmem = dap_run term in
      if Int64.equal dcpu pcpu && Int64.equal dmem pmem then
        c.n_cost_checked <- c.n_cost_checked + 1
      else
        add_failure c
          (Printf.sprintf
             "[%s] %s: (cpu,mem) parity fails\\n  term: %s\\n  dap=(%s,%s) \
              pluc=(%s,%s) delta=(%s,%s)"
             section label (term_brief term) (Int64.to_string dcpu)
             (Int64.to_string dmem) (Int64.to_string pcpu)
             (Int64.to_string pmem)
             (Int64.to_string (Int64.sub dcpu pcpu))
             (Int64.to_string (Int64.sub dmem pmem)))
  | None ->
      if is_success then
        add_failure c
          (Printf.sprintf
             "[%s] %s: pluc succeeded but printed no cost line\\n  term: %s"
             section label (term_brief term))
      else c.n_cost_error_nocost <- c.n_cost_error_nocost + 1

let rec check_case (c : counters) ~section ~label ~ext ~aiken_sample term =
  let ek_raw = eval_key term in
  let ek = normalize_key ek_raw in
  let dk = normalize_key (dap_key term) in
  if ek <> dk then begin
    let shrunk =
      if ext then shrink combined_divergent term
      else shrink internal_divergent term
    in
    add_failure c
      (Printf.sprintf
         "[%s] %s: Eval_reference vs Dap_engine diverge\n  original: %s\n  \
          shrunk:   %s\n  eval=%s\n  dap=%s\n  shrunk eval=%s dap=%s"
         section label (term_brief term) (term_brief shrunk) ek dk
         (eval_key shrunk) (dap_key shrunk))
  end;
  if ext && not (has_debruijn term) then begin
    match pluc_key term with
    | OUnavailable -> c.n_pluc_skipped <- c.n_pluc_skipped + 1
    | OCrash m ->
        c.n_pluc_skipped <- c.n_pluc_skipped + 1;
        Printf.eprintf "SKIP(pluc crash) [%s] %s: %s\n%!" section label m
    | OTimeout ->
        add_failure c
          (Printf.sprintf "[%s] %s: pluc timeout\n  term: %s" section label
             (term_brief term))
    | OParseFailure m ->
        add_failure c
          (Printf.sprintf
             "[%s] %s: pluc parse failure (printer/oracle issue)\n  term: \
              %s\n  pluc: %s"
             section label (term_brief term)
             (String.sub m 0 (min (String.length m) 300)))
    | OUnsupported _ -> c.n_pluc_skipped <- c.n_pluc_skipped + 1
    | (OKey _ | OFailure) as pk ->
        let pk_key =
          match pk with OKey k -> normalize_key k | OFailure -> "fail" | _ -> ""
        in
        if pk_key = ek then begin
          c.n_pluc_checked <- c.n_pluc_checked + 1;
          check_cost_parity c ~section ~label term ek;
          if aiken_sample then check_aiken c ~section ~label ~ek term
        end
        else if contains_point_double term then begin
          c.n_pluc_known_g2 <- c.n_pluc_known_g2 + 1;
          check_cost_parity c ~section ~label term ek
        end
        else begin
          let shrunk = shrink external_divergent term in
          add_failure c
            (Printf.sprintf
               "[%s] %s: Eval_reference vs pluc diverge\n  original: %s\n  \
                shrunk:   %s\n  eval=%s\n  pluc=%s\n  shrunk eval=%s\n  \
                shrunk pluc=%s"
               section label (term_brief term) (term_brief shrunk) ek pk_key
               (eval_key shrunk) (oracle_string (pluc_key shrunk)))
        end
  end

and check_aiken (c : counters) ~section ~label ~ek term =
  if Lazy.force aiken_is_available then
    match aiken_key term with
    | OUnavailable -> c.n_aiken_skipped <- c.n_aiken_skipped + 1
    | OUnsupported _ -> c.n_aiken_skipped <- c.n_aiken_skipped + 1
    | OTimeout ->
        add_failure c
          (Printf.sprintf "[%s] %s: aiken timeout\n  term: %s" section label
             (term_brief term))
    | OCrash m ->
        c.n_aiken_skipped <- c.n_aiken_skipped + 1;
        Printf.eprintf "SKIP(aiken crash) [%s] %s: %s\n%!" section label m
    | OParseFailure m ->
        add_failure c
          (Printf.sprintf "[%s] %s: aiken result unparseable: %s" section
             label m)
    | (OKey _ | OFailure) as ak ->
        let ak_key =
          match ak with OKey k -> normalize_key k | OFailure -> "fail" | _ -> ""
        in
        if ak_key = ek then c.n_aiken_checked <- c.n_aiken_checked + 1
        else if
          (ek = "fail" && contains_i64_sensitive term)
          || aiken_unsupported_shape term
          || String.length ek > 3
             && (String.sub ek 0 3 = "ok:"
                 && (String.length ek > 5
                     && (String.sub ek 3 2 = "v:"
                         || String.sub ek 3 2 = "g1"
                         || String.sub ek 3 2 = "g2"
                         || String.sub ek 3 3 = "ml:")))
        then c.n_aiken_skipped <- c.n_aiken_skipped + 1
        else
          add_failure c
            (Printf.sprintf
               "[%s] %s: Eval_reference/pluc vs aiken diverge\n  term: %s\n  \
                eval=%s\n  aiken=%s"
               section label (term_brief term) ek ak_key)

let print_summary c =
  Printf.printf
    "uplc-diff-fuzz: battery=%d random=%d pluc_checked=%d pluc_known_double=%d \
     pluc_skipped=%d aiken_checked=%d aiken_skipped=%d cost_checked=%d \
     cost_error_nocost=%d calib_checked=%d failures=%d\n%!"
    c.n_battery c.n_random c.n_pluc_checked c.n_pluc_known_g2
    c.n_pluc_skipped c.n_aiken_checked c.n_aiken_skipped c.n_cost_checked
    c.n_cost_error_nocost c.n_calib_checked
    (List.length c.failures)

let require_pluc_or_skip () =
  if not no_external && not (Lazy.force pluc_is_available) then
    assert_failure
      "pluc is required for the differential suite (run under \
       `nix develop`), or set UPLC_FUZZ_NO_EXTERNAL=1 for internal-only \
       comparison"

(* ------------------------------------------------------------------ *)
(* Tests                                                               *)
(* ------------------------------------------------------------------ *)

(* ------------------------------------------------------------------ *)
(* Contract calibration: real CABOL contracts from
   [comparison/v3-bench] through [Dap_engine] and
   [pluc --costs-stdout] on the bench ScriptContext vectors
   ([comparison/v3-bench/vectors.py] shapes, accept and reject).
   Accepting vectors must match @(cpu, mem)@ with delta 0; rejecting
   vectors must agree on the verdict ([pluc] prints no cost line for
   them — counted in [n_cost_error_nocost], never compared). *)

module Calib = struct
  let dc tag fields : U.data = U.Constr (Z.of_int tag, fields)
  let di n = U.I (Z.of_int n)
  let db bs = U.B bs
  let dl xs = U.DataList xs
  let dmap pairs = U.Map pairs
  let rep _n c = Bytes.make 28 c

  let seller = rep 28 'S'
  let bidder_a = rep 28 'A'
  let bidder_b = rep 28 'B'
  let random = rep 28 'R'
  let buyer = rep 28 'U'
  let beneficiary = rep 28 'V'
  let owner = Bytes.make 28 '\x0a'
  let policy = rep 28 'P'
  let other_policy = rep 28 'Q'
  let script_hash = rep 28 'H'
  let other_script = rep 28 'O'
  let txid = Bytes.make 32 't'
  let token = Bytes.of_string "NFT"
  let mint_token = Bytes.of_string "TKN"
  let deadline = 1000
  let min_bid = 100
  let price = 1000

  let nothing_d = dc 1 []
  let just_d d = dc 0 [ d ]
  let ref_d = dc 0 [ db txid; di 0 ]
  let addr_pkh pkh = dc 0 [ dc 0 [ db pkh ]; nothing_d ]
  let addr_script h = dc 0 [ dc 1 [ db h ]; nothing_d ]

  let value_d lovelace assets =
    let ada =
      if lovelace > 0 then [ (db (Bytes.of_string ""), dmap [ (db (Bytes.of_string ""), di lovelace) ]) ]
      else []
    in
    let by_policy : (bytes * (bytes * int) list) list =
      List.fold_left
        (fun acc (pol, tok, qty) ->
          match List.assoc_opt pol acc with
          | Some toks -> List.remove_assoc pol acc @ [ (pol, toks @ [ (tok, qty) ]) ]
          | None -> acc @ [ (pol, [ (tok, qty) ]) ])
        [] assets
    in
    dmap
      (ada
      @ List.map
          (fun (pol, toks) ->
            (db pol, dmap (List.map (fun (tok, qty) -> (db tok, di qty)) toks)))
          by_policy)

  let txout addr lovelace assets inline =
    dc 0
      [
        addr;
        value_d lovelace assets;
        (match inline with Some d -> dc 2 [ d ] | None -> dc 0 []);
        nothing_d;
      ]

  let txin out = dc 0 [ ref_d; out ]
  let fin t = dc 1 [ di t ]
  let neg_inf = dc 0 []
  let pos_inf = dc 2 []
  let bound ext closed = dc 0 [ ext; dc (if closed then 1 else 0) [] ]
  let range_ lo hi = dc 0 [ bound lo true; bound hi true ]
  let spending datum = dc 1 [ ref_d; just_d datum ]
  let minting_info pol = dc 0 [ db pol ]

  let ctx ~inputs ?outputs:(outputs = []) ~rng ~sigs ~redeemer ~info
      ?(mint : U.data option) () =
    let tx =
      dc 0
        [
          dl inputs;
          dl [];
          dl outputs;
          di 0;
          (match mint with Some m -> m | None -> dmap []);
          dl [];
          dmap [];
          rng;
          dl (List.map db sigs);
          dmap [];
          dmap [];
          db txid;
          dmap [];
          dl [];
          nothing_d;
          nothing_d;
        ]
    in
    dc 0 [ tx; redeemer; info ]

  let nft = [ (policy, token, 1) ]
  let unit_r = dc 0 []
  let bid who amt = dc 0 [ db who; di amt ]
  let top_some who amt = dc 0 [ bid who amt ]
  let top_none = dc 1 []

  let adatum ?(seller = seller) ?(dl = deadline) top =
    dc 0 [ db seller; db policy; db token; di min_bid; di dl; top ]

  let close_r = dc 1 []

  let cont ?(addr = addr_script script_hash) ?(assets = nft) lovelace datum =
    txout addr lovelace assets (Some datum)

  let auction_ctx datum outputs rng sigs redeemer info =
    ctx
      ~inputs:[ txin (txout (addr_script script_hash) 0 nft (Some datum)) ]
      ~outputs ~rng ~sigs ~redeemer
      ~info:(match info with Some i -> i | None -> spending datum)
      ()

  let r_before = range_ neg_inf (fin 999)
  let r_at = range_ neg_inf (fin 1000)
  let r_posinf = range_ neg_inf pos_inf
  let r_after = range_ (fin 1000) pos_inf
  let r_l999 = range_ (fin 999) pos_inf
  let r0 = range_ (fin 0) pos_inf

  type vector = { vname : string; accept : bool; ctx : U.data }

  let vesting_vectors () =
    let datum = dc 0 [ db beneficiary; di deadline ] in
    let v rng sigs info =
      ctx
        ~inputs:[ txin (txout (addr_script script_hash) 5000 [] None) ]
        ~rng ~sigs ~redeemer:unit_r
        ~info:(match info with Some i -> i | None -> spending datum)
        ()
    in
    [
      { vname = "V1-after-deadline-signed"; accept = true;
        ctx = v (range_ (fin 1001) pos_inf) [ beneficiary ] None };
      { vname = "V2-late-multi-signer"; accept = true;
        ctx = v (range_ (fin 5000) pos_inf) [ random; beneficiary ] None };
      { vname = "V3-bounded-range"; accept = true;
        ctx = v (range_ (fin 2000) (fin 3000)) [ beneficiary ] None };
      { vname = "R1-unsigned"; accept = false;
        ctx = v (range_ (fin 1001) pos_inf) [] None };
      { vname = "R2-wrong-signer"; accept = false;
        ctx = v (range_ (fin 1001) pos_inf) [ random ] None };
      { vname = "R3-at-deadline"; accept = false;
        ctx = v (range_ (fin 1000) pos_inf) [ beneficiary ] None };
      { vname = "R4-before-deadline"; accept = false;
        ctx = v (range_ (fin 999) pos_inf) [ beneficiary ] None };
      { vname = "R5-neg-inf-lower"; accept = false;
        ctx = v (range_ neg_inf pos_inf) [ beneficiary ] None };
      { vname = "R6-wrong-purpose"; accept = false;
        ctx = v (range_ (fin 1001) pos_inf) [ beneficiary ]
          (Some (dc 0 [ db policy ])) };
    ]

  let escrow_vectors () =
    let datum = dc 0 [ db buyer; db seller; di price ] in
    let release = dc 0 [] and refund = dc 1 [] in
    let e ?info redeemer sigs outputs =
      ctx
        ~inputs:[ txin (txout (addr_script script_hash) price [] None) ]
        ~outputs ~rng:r0 ~sigs ~redeemer
        ~info:(match info with Some i -> i | None -> spending datum)
        ()
    in
    let payee_out who amt = txout (addr_pkh who) amt [] None in
    [
      { vname = "E1-release"; accept = true;
        ctx = e release [ buyer ] [ payee_out seller price ] };
      { vname = "E2-release-split-outputs"; accept = true;
        ctx = e release [ buyer ] [ payee_out seller 600; payee_out seller 400 ] };
      { vname = "E3-release-overpay"; accept = true;
        ctx = e release [ buyer ] [ payee_out seller 1500 ] };
      { vname = "E4-refund"; accept = true;
        ctx = e refund [ seller ] [ payee_out buyer price ] };
      { vname = "R1-release-unsigned"; accept = false;
        ctx = e release [] [ payee_out seller price ] };
      { vname = "R2-release-signed-by-seller"; accept = false;
        ctx = e release [ seller ] [ payee_out seller price ] };
      { vname = "R3-release-underpaid"; accept = false;
        ctx = e release [ buyer ] [ payee_out seller (price - 1) ] };
      { vname = "R4-release-wrong-payee"; accept = false;
        ctx = e release [ buyer ] [ payee_out random price ] };
      { vname = "R5-refund-signed-by-buyer"; accept = false;
        ctx = e refund [ buyer ] [ payee_out buyer price ] };
      { vname = "R6-refund-underpaid"; accept = false;
        ctx = e refund [ seller ] [ payee_out buyer (price - 1) ] };
      { vname = "R7-refund-wrong-payee"; accept = false;
        ctx = e refund [ seller ] [ payee_out random price ] };
      { vname = "R8-bad-redeemer-tag"; accept = false;
        ctx = e (dc 2 []) [ buyer ] [ payee_out seller price ] };
      { vname = "R9-wrong-purpose"; accept = false;
        ctx = e ~info:(dc 0 [ db policy ]) release [ buyer ]
          [ payee_out seller price ] };
    ]

  let mint_value entries =
    let by_policy : (bytes * (bytes * int) list) list =
      List.fold_left
        (fun acc (pol, tok, qty) ->
          match List.assoc_opt pol acc with
          | Some toks -> List.remove_assoc pol acc @ [ (pol, toks @ [ (tok, qty) ]) ]
          | None -> acc @ [ (pol, [ (tok, qty) ]) ])
        [] entries
    in
    dmap
      (List.map
         (fun (pol, toks) ->
           (db pol, dmap (List.map (fun (tok, qty) -> (db tok, di qty)) toks)))
         by_policy)

  let minting_vectors () =
    let m ?info mint sigs =
      ctx
        ~inputs:[ txin (txout (addr_pkh random) 5000 [] None) ]
        ~rng:r0 ~sigs ~redeemer:unit_r
        ~info:(match info with Some i -> i | None -> minting_info policy)
        ~mint ()
    in
    let one = mint_value [ (policy, mint_token, 1) ] in
    [
      { vname = "M1-mint-one"; accept = true; ctx = m one [ owner ] };
      { vname = "M2-mint-one-with-foreign-policy"; accept = true;
        ctx =
          m
            (mint_value
               [ (other_policy, Bytes.of_string "x", 5);
                 (policy, mint_token, 1) ])
            [ owner; random ] };
      { vname = "R1-unsigned"; accept = false; ctx = m one [] };
      { vname = "R2-wrong-signer"; accept = false; ctx = m one [ random ] };
      { vname = "R3-quantity-two"; accept = false;
        ctx = m (mint_value [ (policy, mint_token, 2) ]) [ owner ] };
      { vname = "R4-burn"; accept = false;
        ctx = m (mint_value [ (policy, mint_token, -1) ]) [ owner ] };
      { vname = "R5-wrong-token-name"; accept = false;
        ctx = m (mint_value [ (policy, Bytes.of_string "ABC", 1) ]) [ owner ] };
      { vname = "R6-extra-token-same-policy"; accept = false;
        ctx =
          m
            (mint_value
               [ (policy, mint_token, 1); (policy, Bytes.of_string "ABC", 1) ])
            [ owner ] };
      { vname = "R7-nothing-minted-under-policy"; accept = false;
        ctx = m (mint_value [ (other_policy, mint_token, 1) ]) [ owner ] };
      { vname = "R8-wrong-purpose"; accept = false;
        ctx = m ~info:(spending (dc 0 [])) one [ owner ] };
    ]

  let auction_vectors () =
    let first_out = [ cont 150 (adatum (top_some bidder_a 150)) ] in
    let a1 ?rng ?sigs ?outputs ?datum ?redeemer () =
      auction_ctx
        (match datum with Some d -> d | None -> adatum top_none)
        (match outputs with Some o -> o | None -> first_out)
        (match rng with Some r -> r | None -> r_before)
        (match sigs with Some s -> s | None -> [ bidder_a ])
        (match redeemer with Some r -> r | None -> bid bidder_a 150)
        None
    in
    let refund_a = txout (addr_pkh bidder_a) 100 [] None in
    let new_cont = cont 200 (adatum (top_some bidder_b 200)) in
    let outbid ?outputs ?sigs () =
      auction_ctx (adatum (top_some bidder_a 150))
        (match outputs with
        | Some o -> o
        | None -> [ refund_a; refund_a; new_cont ])
        r_before
        (match sigs with Some s -> s | None -> [ bidder_b ])
        (bid bidder_b 200) None
    in
    let close_win ?rng ?sigs ?outputs () =
      auction_ctx (adatum (top_some bidder_b 200))
        (match outputs with
        | Some o -> o
        | None ->
            [
              txout (addr_pkh seller) 200 [] None;
              txout (addr_pkh bidder_b) 0 nft None;
            ])
        (match rng with Some r -> r | None -> r_after)
        (match sigs with Some s -> s | None -> [ seller ])
        close_r None
    in
    let close_nobid ?sigs ?outputs () =
      auction_ctx (adatum top_none)
        (match outputs with
        | Some o -> o
        | None -> [ txout (addr_pkh seller) 0 nft None ])
        r_after
        (match sigs with Some s -> s | None -> [ seller ])
        close_r None
    in
    let tampered top ?seller ?dl () =
      a1 ~outputs:[ cont 150 (adatum ?seller ?dl top) ] ()
    in
    let v vname accept ctx = { vname; accept; ctx } in
    [
      v "A1-first-bid" true (a1 ());
      v "A2-outbid-split-refund-100+100" true (outbid ());
      v "A3-close-winner" true (close_win ());
      v "A4-close-no-bids" true (close_nobid ());
      v "A5-close-winner-signed-by-winner" true
        (close_win ~sigs:[ bidder_b ] ());
      v "R1-wrong-purpose" false
        (auction_ctx (adatum top_none) first_out r_before [ bidder_a ]
           (bid bidder_a 150) (Some (dc 0 [ db policy ])));
      v "R2-missing-sig" false (a1 ~sigs:[] ());
      v "R3-at-deadline" false (a1 ~rng:r_at ());
      v "R3b-posinf-upper" false (a1 ~rng:r_posinf ());
      v "R4-not-greater" false
        (auction_ctx (adatum (top_some bidder_a 150))
           [
             txout (addr_pkh bidder_a) 100 [] None;
             txout (addr_pkh bidder_a) 100 [] None;
             cont 150 (adatum (top_some bidder_b 150));
           ]
           r_before [ bidder_b ] (bid bidder_b 150) None);
      v "R4b-below-minbid" false
        (a1 ~outputs:[ cont 50 (adatum (top_some bidder_a 50)) ]
           ~redeemer:(bid bidder_a 50) ());
      v "R5-short-refund" false
        (outbid ~outputs:[ txout (addr_pkh bidder_a) 100 [] None; new_cont ] ());
      v "R5b-no-refund" false (outbid ~outputs:[ new_cont ] ());
      v "R5c-refund-wrong-pkh" false
        (outbid
           ~outputs:[ txout (addr_pkh random) 150 [] None; new_cont ] ());
      v "R6-two-continuing" false
        (a1
           ~outputs:
             [
               cont 150 (adatum (top_some bidder_a 150));
               cont 150 (adatum (top_some bidder_a 150));
             ]
           ());
      v "R6b-no-continuing" false (a1 ~outputs:[] ());
      v "R7-missing-nft" false
        (a1 ~outputs:[ cont ~assets:[] 150 (adatum (top_some bidder_a 150)) ] ());
      v "R7b-underpaid-ada" false
        (a1 ~outputs:[ cont 100 (adatum (top_some bidder_a 150)) ] ());
      v "R7c-datum-wrong-bidder" false (tampered (top_some bidder_b 150) ());
      v "R7c-datum-wrong-amount" false (tampered (top_some bidder_a 151) ());
      v "R7c-datum-wrong-deadline" false
        (tampered (top_some bidder_a 150) ~dl:2000 ());
      v "R7c-datum-wrong-seller" false
        (tampered (top_some bidder_a 150) ~seller:random ());
      v "R7e-other-script" false
        (a1
           ~outputs:
             [
               cont ~addr:(addr_script other_script) 150
                 (adatum (top_some bidder_a 150));
             ]
           ());
      v "R8-close-early" false (close_win ~rng:(range_ neg_inf (fin 999)) ());
      v "R8b-close-lower-999" false (close_win ~rng:r_l999 ());
      v "R9-unauthorized-close" false (close_win ~sigs:[ random ] ());
      v "R9b-underpaid-seller" false
        (close_win
           ~outputs:
             [
               txout (addr_pkh seller) 199 [] None;
               txout (addr_pkh bidder_b) 0 nft None;
             ]
           ());
      v "R9c-nft-not-to-winner" false
        (close_win
           ~outputs:
             [
               txout (addr_pkh seller) 200 [] None;
               txout (addr_pkh bidder_b) 0 [] None;
             ]
           ());
      v "R9d-nobid-close-unsigned" false (close_nobid ~sigs:[ random ] ());
      v "R9e-nft-not-returned" false
        (close_nobid ~outputs:[ txout (addr_pkh random) 0 nft None ] ());
    ]

  let vectors_for = function
    | "vesting" -> vesting_vectors ()
    | "escrow" -> escrow_vectors ()
    | "minting" -> minting_vectors ()
    | "auction" -> auction_vectors ()
    | _ -> []
end

let slurp_upward rel =
  let candidates =
    List.init 8 (fun i ->
        let prefix =
          if i = 0 then "" else String.concat "/" (List.init i (fun _ -> "..")) ^ "/"
        in
        prefix ^ rel)
  in
  match List.find_opt Sys.file_exists candidates with
  | None -> failwith ("calibration source not found: " ^ rel)
  | Some path ->
      let ic = open_in_bin path in
      Fun.protect ~finally:(fun () -> close_in ic) (fun () ->
          In_channel.input_all ic)

let compile_calibration name src =
  let path = name ^ ".cabol" in
  match DC.compile ~source_path:path src with
  | Ok compiled -> Ok compiled
  | Error msg -> (
      match DC.compile ~unchecked:[ "ledger-context" ] ~source_path:path src with
      | Ok compiled -> Ok compiled
      | Error _ -> Error msg)

let run_calibration_vector (c : counters) ~contract
    (compiled : DC.compiled) (vec : Calib.vector) =
  let machine = DE.create compiled ~arg:(U.Data vec.ctx) in
  let outcome = DE.continue_run machine in
  let b = DE.budget machine in
  let dap_accept =
    match outcome with DE.Finished (E.Success _) -> true | _ -> false
  in
  let arg_text = "(con data " ^ data_text vec.ctx ^ ")" in
  let prog_text = program_text compiled.DC.program.U.term in
  let label = contract ^ "/" ^ vec.vname in
  match
    run_program_text ~program:"pluc"
      ~args:[ "--costs-stdout"; "--arg"; arg_text; "@FILE@" ]
      prog_text
  with
  | Error msg ->
      add_failure c
        (Printf.sprintf "[calibration] %s: pluc run failed: %s" label msg)
  | Ok res -> (
      let stdout = Bytes.to_string res.Pluc.stdout in
      let pluc_accept = res.Pluc.status = Pluc.Exited 0 in
      let pluc_cost = parse_pluc_cost stdout in
      (match pluc_cost with
      | Some (pcpu, pmem) ->
          Printf.printf
            "calibration %s accept=%b dap=(%s,%s) pluc=(%s,%s)\n%!" label
            vec.accept (Int64.to_string b.DE.cpu) (Int64.to_string b.DE.mem)
            (Int64.to_string pcpu) (Int64.to_string pmem)
      | None ->
          Printf.printf
            "calibration %s accept=%b dap=(%s,%s) pluc=<no cost line>\n%!"
            label vec.accept (Int64.to_string b.DE.cpu)
            (Int64.to_string b.DE.mem));
      if dap_accept <> vec.accept then
        add_failure c
          (Printf.sprintf
             "[calibration] %s: Dap_engine verdict accept=%b, expected %b"
             label dap_accept vec.accept);
      if pluc_accept <> vec.accept then
        add_failure c
          (Printf.sprintf
             "[calibration] %s: pluc verdict accept=%b, expected %b (stderr=%s)"
             label pluc_accept vec.accept
             (let s = Bytes.to_string res.Pluc.stderr in
              String.sub s 0 (min (String.length s) 200)));
      (match (vec.accept, pluc_cost) with
      | true, Some (pcpu, pmem) ->
          if Int64.equal b.DE.cpu pcpu && Int64.equal b.DE.mem pmem then
            c.n_calib_checked <- c.n_calib_checked + 1
          else
            add_failure c
              (Printf.sprintf
                 "[calibration] %s: (cpu,mem) parity fails dap=(%s,%s) \
                  pluc=(%s,%s) delta=(%s,%s)"
                 label (Int64.to_string b.DE.cpu) (Int64.to_string b.DE.mem)
                 (Int64.to_string pcpu) (Int64.to_string pmem)
                 (Int64.to_string (Int64.sub b.DE.cpu pcpu))
                 (Int64.to_string (Int64.sub b.DE.mem pmem)))
      | true, None ->
          add_failure c
            (Printf.sprintf
               "[calibration] %s: accepting vector but pluc printed no \
                cost line"
               label)
      | false, Some _ ->
          add_failure c
            (Printf.sprintf
               "[calibration] %s: rejecting vector but pluc printed a \
                cost line"
               label)
      | false, None ->
          c.n_cost_error_nocost <- c.n_cost_error_nocost + 1;
          c.n_calib_checked <- c.n_calib_checked + 1))

let test_contract_calibration _ =
  require_pluc_or_skip ();
  let c = new_counters () in
  List.iter
    (fun name ->
      let src =
        slurp_upward
          ("comparison/v3-bench/contracts/cabol/" ^ name ^ ".cabol")
      in
      match compile_calibration name src with
      | Error msg ->
          add_failure c
            (Printf.sprintf "[calibration] %s: compile failed: %s" name msg)
      | Ok compiled ->
          List.iter
            (fun vec -> run_calibration_vector c ~contract:name compiled vec)
            (Calib.vectors_for name))
    [ "vesting"; "escrow"; "minting"; "auction" ];
  print_summary c;
  assert_bool
    (Printf.sprintf "%d calibration failure(s):\n%s" (List.length c.failures)
       (String.concat "\n---\n" (List.rev c.failures)))
    (c.failures = [])

let test_shrinker_unit _ =
  let pat =
    bapp U.AddInteger [ t_int (zi 5); t_int (zi 0) ]
  in
  let term =
    let x = fresh_name "x" in
    bapp U.MultiplyInteger
      [ bapp U.AddInteger
          [ t_int (zi 5);
            U.Apply
              ( U.Lambda
                  ( x,
                    bapp U.AddInteger
                      [ bapp U.AddInteger [ t_int (zi 5); t_int (zi 0) ];
                        U.Var x ] ),
                t_int (zi 0) ) ];
        t_int (zi 3) ]
  in
  assert_bool "fixture must contain the pattern"
    (term_contains_pattern pat term);
  let shrunk = shrink (fun t -> term_contains_pattern pat t) term in
  assert_equal ~printer:term_text pat shrunk

let test_internal_battery _ =
  let c = new_counters () in
  List.iter
    (fun (label, term) ->
      c.n_battery <- c.n_battery + 1;
      check_case c ~section:"internal" ~label ~ext:false
        ~aiken_sample:false term)
    internal_only_battery;
  assert_bool
    (String.concat "\n---\n" (List.rev c.failures))
    (c.failures = [])

let test_step_budget _ =
  let x = U.Name ("omega", 1) in
  let omega =
    U.Apply
      (U.Lambda (x, U.Apply (U.Var x, U.Var x)), U.Lambda (x, U.Apply (U.Var x, U.Var x)))
  in
  (match E.run (U.mk_program omega) with
  | E.Failure _ -> ()
  | other ->
      assert_failure
        ("omega must exhaust the step budget, got "
        ^ E.string_of_outcome other));
  (* A deep but terminating term still evaluates. *)
  let rec nest n =
    if n = 0 then t_int (zi 1)
    else bapp U.AddInteger [ t_int (zi 1); nest (n - 1) ]
  in
  (match E.run (U.mk_program (nest 200)) with
  | E.Success (E.VConst (U.Integer z)) ->
      assert_equal ~printer:Z.to_string (zi 201) z
  | other ->
      assert_failure ("deep term must succeed, got " ^ E.string_of_outcome other))

let test_battery _ =
  require_pluc_or_skip ();
  let c = new_counters () in
  List.iteri
    (fun idx (label, term) ->
      c.n_battery <- c.n_battery + 1;
      check_case c ~section:"battery" ~label ~ext:true
        ~aiken_sample:true term;
      ignore idx)
    battery;
  print_summary c;
  assert_bool
    (Printf.sprintf "%d battery failure(s):\n%s" (List.length c.failures)
       (String.concat "\n---\n" (List.rev c.failures)))
    (c.failures = [])

let test_random _ =
  require_pluc_or_skip ();
  let c = new_counters () in
  let r = rng_create fuzz_seed in
  for idx = 1 to fuzz_cases do
    let term = gen_random_case r in
    c.n_random <- c.n_random + 1;
    check_case c
      ~section:(Printf.sprintf "random seed=%dcase=%d" fuzz_seed idx)
      ~label:"random" ~ext:true
      ~aiken_sample:(idx mod 5 = 0) term
  done;
  print_summary c;
  assert_bool
    (Printf.sprintf "%d random failure(s):\n%s" (List.length c.failures)
       (String.concat "\n---\n" (List.rev c.failures)))
    (c.failures = [])

let () =
  run_test_tt_main
    ("uplc-eval-diff-fuzz"
    >::: [
           "shrinker unit" >:: test_shrinker_unit;
           "internal-only battery (debruijn etc.)" >:: test_internal_battery;
           "step budget" >:: test_step_budget;
           "targeted battery vs pluc (+aiken)" >:: test_battery;
           "seeded random differential" >:: test_random;
           "contract calibration vs pluc (vesting/escrow/minting/auction)"
           >:: test_contract_calibration;
         ])





