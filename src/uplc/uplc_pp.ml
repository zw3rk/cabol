(** Pretty-printer for UPLC AST *)

open Uplc_ast
open Format

(** Encode a byte buffer as a lowercase hex string. UPLC textual syntax
    requires byte literals to follow the [#] prefix as raw hex
    (e.g. [#b4a3c2d1]); using OCaml's [String.escaped] would emit
    [\NNN] decimal escapes for non-printable bytes, which the pluc
    parser rejects. *)
let hex_of_bytes bytes =
  let buf = Buffer.create (Bytes.length bytes * 2) in
  Bytes.iter (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c))) bytes;
  Buffer.contents buf

(* DEF-A-09: OCaml's [String.escaped] emits [\ddd] decimal escapes (and
   [\b]) for control characters, which the pluc textual-UPLC parser
   rejects — the same failure mode [hex_of_bytes] documents for byte
   literals. Emit only the escapes the textual grammar defines and fail
   loudly on anything else, rather than silently emitting text the
   chain-side parser refuses. *)
let string_literal s =
  let buf = Buffer.create (String.length s + 2) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 || Char.code c = 0x7f ->
          failwith
            (Printf.sprintf
               "uplc_pp: string literal contains control character 0x%02x \
                that the textual UPLC grammar cannot represent"
               (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

(** Control-character escapes accepted by uplcrane's parser
    ([src/parser.rs] [parse_string_lit]): named escapes plus [\\^X]
    control escapes and [\\DEL]. Note uplcrane rejects [\\u00XX] —
    an earlier version of this printer emitted that form, which the
    live parser refuses as an unknown escape. (Cardano textual keeps
    the DEF-A-09 fail-loud behavior above.) *)
let string_literal_uplcrane s =
  let buf = Buffer.create (String.length s + 2) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\012' -> Buffer.add_string buf "\\f"
      | '\008' -> Buffer.add_string buf "\\b"
      | '\007' -> Buffer.add_string buf "\\a"
      | '\011' -> Buffer.add_string buf "\\v"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf
            (Printf.sprintf "\\^%c" (Char.chr (Char.code c + 64)))
      | '\127' -> Buffer.add_string buf "\\DEL"
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

(** Printing mode: Cardano textual (fail-closed FFI gate, DEF-A-09
    string escapes) vs uplcrane textual (FFI builtins admitted per
    gate, full control escapes). *)
type pp_mode = Cardano | Uplcrane

let string_literal_m = function
  | Cardano -> string_literal
  | Uplcrane -> string_literal_uplcrane

let ffi_gate_error b =
  failwith
    (Printf.sprintf
       "FFI-E4001: uplcrane builtin %s requires target uplcrane-v1 / uplcrane-v1-ext / \\
        uplcrane-v2; refusing to print on Cardano target"
       (string_of_builtin b))

(** Pretty-print a name *)
let pp_name ppf = function
  | name -> fprintf ppf "%s" (textual_name name)

(** Pretty-print a builtin type *)
let rec pp_builtin_type ppf = function
  | TyInteger -> fprintf ppf "integer"
  | TyByteString -> fprintf ppf "bytestring"
  | TyString -> fprintf ppf "string"
  | TyUnit -> fprintf ppf "unit"
  | TyBool -> fprintf ppf "bool"
  | TyList ty -> fprintf ppf "(list %a)" pp_builtin_type ty
  | TyPair (ty1, ty2) ->
      fprintf ppf "(pair %a %a)" pp_builtin_type ty1 pp_builtin_type ty2
  | TyData -> fprintf ppf "data"

(** Pretty-print data.

    Lane 91 r9b (R2-B2): uppercase constructor names — the pinned
    evaluator's text parser accepts only [Constr]/[Map]/[List]/[I]/[B].
    Same length as before, so source map positions are unchanged. *)
let rec pp_data ppf (d : data) =
  match d with
  | Constr (tag, fields) ->
      fprintf ppf "(Constr %s [%a])" (Z.to_string tag)
        (pp_print_list ~pp_sep:(fun ppf () -> fprintf ppf ", ") pp_data)
        fields
  | Map pairs ->
      fprintf ppf "(Map [%a])"
        (pp_print_list
           ~pp_sep:(fun ppf () -> fprintf ppf ", ")
           (fun ppf (k, v) -> fprintf ppf "(%a, %a)" pp_data k pp_data v))
        pairs
  | DataList ds ->
      fprintf ppf "(List [%a])"
        (pp_print_list ~pp_sep:(fun ppf () -> fprintf ppf ", ") pp_data)
        ds
  | I n -> fprintf ppf "(I %s)" (Z.to_string n)
  | B bytes -> fprintf ppf "(B #%s)" (hex_of_bytes bytes)

(** Constant payload (bare value form used inside list/pair
    literals): elements print as payloads, not nested [(con ...)]
    forms, matching the textual grammar. *)
let rec pp_constant_payload_m mode ppf = function
  | Integer n -> fprintf ppf "%s" (Z.to_string n)
  | ByteString bytes -> fprintf ppf "#%s" (hex_of_bytes bytes)
  | String s -> fprintf ppf "\"%s\"" (string_literal_m mode s)
  | Unit -> fprintf ppf "()"
  | Bool b -> fprintf ppf "%s" (if b then "True" else "False")
  | Data d -> fprintf ppf "%a" pp_data d
  | List (_, cs) ->
      fprintf ppf "[%a]"
        (pp_print_list
           ~pp_sep:(fun ppf () -> fprintf ppf ", ")
           (pp_constant_payload_m mode))
        cs
  | Pair (_, _, c1, c2) ->
      fprintf ppf "(%a, %a)" (pp_constant_payload_m mode) c1
        (pp_constant_payload_m mode) c2

(** Pretty-print a constant *)
let pp_constant_m mode ppf = function
  | Integer n -> fprintf ppf "(con integer %s)" (Z.to_string n)
  | ByteString bytes ->
      fprintf ppf "(con bytestring #%s)" (hex_of_bytes bytes)
  | String s ->
      fprintf ppf "(con string \"%s\")" (string_literal_m mode s)
  | Unit -> fprintf ppf "(con unit ())"
  | Bool b -> fprintf ppf "(con bool %s)" (if b then "True" else "False")
  | Data d -> fprintf ppf "(con data %a)" pp_data d
  | List (ty, cs) ->
      fprintf ppf "(con (list %a) [%a])" pp_builtin_type ty
        (pp_print_list
           ~pp_sep:(fun ppf () -> fprintf ppf ", ")
           (pp_constant_payload_m mode))
        cs
  | Pair (ty1, ty2, c1, c2) ->
      fprintf ppf "(con (pair %a %a) (%a, %a))" pp_builtin_type ty1
        pp_builtin_type ty2 (pp_constant_payload_m mode) c1
        (pp_constant_payload_m mode) c2

let pp_constant ppf c = pp_constant_m Cardano ppf c

(** Pretty-print a default function *)
let pp_default_fun ppf = function
  | AddInteger -> fprintf ppf "addInteger"
  | SubtractInteger -> fprintf ppf "subtractInteger"
  | MultiplyInteger -> fprintf ppf "multiplyInteger"
  | DivideInteger -> fprintf ppf "divideInteger"
  | QuotientInteger -> fprintf ppf "quotientInteger"
  | RemainderInteger -> fprintf ppf "remainderInteger"
  | ModInteger -> fprintf ppf "modInteger"
  | EqualsInteger -> fprintf ppf "equalsInteger"
  | LessThanInteger -> fprintf ppf "lessThanInteger"
  | LessThanEqualsInteger -> fprintf ppf "lessThanEqualsInteger"
  | AppendByteString -> fprintf ppf "appendByteString"
  | ConsByteString -> fprintf ppf "consByteString"
  | SliceByteString -> fprintf ppf "sliceByteString"
  | LengthOfByteString -> fprintf ppf "lengthOfByteString"
  | IndexByteString -> fprintf ppf "indexByteString"
  | EqualsByteString -> fprintf ppf "equalsByteString"
  | LessThanByteString -> fprintf ppf "lessThanByteString"
  | LessThanEqualsByteString -> fprintf ppf "lessThanEqualsByteString"
  | Sha2_256 -> fprintf ppf "sha2_256"
  | Sha3_256 -> fprintf ppf "sha3_256"
  | Blake2b_256 -> fprintf ppf "blake2b_256"
  | VerifyEd25519Signature -> fprintf ppf "verifyEd25519Signature"
  | VerifyEcdsaSecp256k1Signature -> fprintf ppf "verifyEcdsaSecp256k1Signature"
  | VerifySchnorrSecp256k1Signature ->
      fprintf ppf "verifySchnorrSecp256k1Signature"
  | AppendString -> fprintf ppf "appendString"
  | EqualsString -> fprintf ppf "equalsString"
  | EncodeUtf8 -> fprintf ppf "encodeUtf8"
  | DecodeUtf8 -> fprintf ppf "decodeUtf8"
  | IfThenElse -> fprintf ppf "ifThenElse"
  | ChooseUnit -> fprintf ppf "chooseUnit"
  | Trace -> fprintf ppf "trace"
  | FstPair -> fprintf ppf "fstPair"
  | SndPair -> fprintf ppf "sndPair"
  | ChooseList -> fprintf ppf "chooseList"
  | MkCons -> fprintf ppf "mkCons"
  | HeadList -> fprintf ppf "headList"
  | TailList -> fprintf ppf "tailList"
  | NullList -> fprintf ppf "nullList"
  | DropList -> fprintf ppf "dropList"
  | ChooseData -> fprintf ppf "chooseData"
  | ConstrData -> fprintf ppf "constrData"
  | MapData -> fprintf ppf "mapData"
  | ListData -> fprintf ppf "listData"
  | IData -> fprintf ppf "iData"
  | BData -> fprintf ppf "bData"
  | UnConstrData -> fprintf ppf "unConstrData"
  | UnMapData -> fprintf ppf "unMapData"
  | UnListData -> fprintf ppf "unListData"
  | UnIData -> fprintf ppf "unIData"
  | UnBData -> fprintf ppf "unBData"
  | EqualsData -> fprintf ppf "equalsData"
  | SerialiseData -> fprintf ppf "serialiseData"
  | LookupCoin -> fprintf ppf "lookupCoin"
  | UnValueData -> fprintf ppf "unValueData"
  | MkPairData -> fprintf ppf "mkPairData"
  | MkNilData -> fprintf ppf "mkNilData"
  | MkNilPairData -> fprintf ppf "mkNilPairData"
  (* Bitwise operations *)
  | AndByteString -> fprintf ppf "andByteString"
  | OrByteString -> fprintf ppf "orByteString"
  | XorByteString -> fprintf ppf "xorByteString"
  | ComplementByteString -> fprintf ppf "complementByteString"
  | ShiftByteString -> fprintf ppf "shiftByteString"
  | RotateByteString -> fprintf ppf "rotateByteString"
  | TestBitByteString -> fprintf ppf "readBit"
  | WriteBitByteString -> fprintf ppf "writeBits"
  | ReplicateByte -> fprintf ppf "replicateByte"
  (* Conversion operations *)
  | IntegerToByteString -> fprintf ppf "integerToByteString"
  | ByteStringToInteger -> fprintf ppf "byteStringToInteger"
  (* Additional cryptographic *)
  | Blake2b_224 -> fprintf ppf "blake2b_224"
  | Keccak_256 -> fprintf ppf "keccak_256"
  (* Chang-era population-count, bit-search, RIPEMD-160, modular exponentiation. *)
  | CountSetBits -> fprintf ppf "countSetBits"
  | FindFirstSetBit -> fprintf ppf "findFirstSetBit"
  | Ripemd_160 -> fprintf ppf "ripemd_160"
  | ExpModInteger -> fprintf ppf "expModInteger"
  (* BLS12-381 G1 operations *)
  | Bls12_381_G1_add -> fprintf ppf "bls12_381_G1_add"
  | Bls12_381_G1_neg -> fprintf ppf "bls12_381_G1_neg"
  | Bls12_381_G1_scalarMul -> fprintf ppf "bls12_381_G1_scalarMul"
  | Bls12_381_G1_equal -> fprintf ppf "bls12_381_G1_equal"
  | Bls12_381_G1_hashToGroup -> fprintf ppf "bls12_381_G1_hashToGroup"
  | Bls12_381_G1_compress -> fprintf ppf "bls12_381_G1_compress"
  | Bls12_381_G1_uncompress -> fprintf ppf "bls12_381_G1_uncompress"
  (* BLS12-381 G2 operations *)
  | Bls12_381_G2_add -> fprintf ppf "bls12_381_G2_add"
  | Bls12_381_G2_neg -> fprintf ppf "bls12_381_G2_neg"
  | Bls12_381_G2_scalarMul -> fprintf ppf "bls12_381_G2_scalarMul"
  | Bls12_381_G2_equal -> fprintf ppf "bls12_381_G2_equal"
  | Bls12_381_G2_hashToGroup -> fprintf ppf "bls12_381_G2_hashToGroup"
  | Bls12_381_G2_compress -> fprintf ppf "bls12_381_G2_compress"
  | Bls12_381_G2_uncompress -> fprintf ppf "bls12_381_G2_uncompress"
  (* BLS12-381 pairing operations *)
  | Bls12_381_millerLoop -> fprintf ppf "bls12_381_millerLoop"
  | Bls12_381_mulMlResult -> fprintf ppf "bls12_381_mulMlResult"
  | Bls12_381_finalVerify -> fprintf ppf "bls12_381_finalVerify"
  | FfiOpen -> fprintf ppf "ffiOpen"
  | FfiSym -> fprintf ppf "ffiSym"
  | FfiCall -> fprintf ppf "ffiCall"
  | FfiAlloc -> fprintf ppf "ffiAlloc"
  | FfiFree -> fprintf ppf "ffiFree"
  | FfiRead -> fprintf ppf "ffiRead"
  | FfiWrite -> fprintf ppf "ffiWrite"
  | FfiLoad32 -> fprintf ppf "ffiLoad32"
  | FfiStore32 -> fprintf ppf "ffiStore32"
  | FfiLoadI8 -> fprintf ppf "ffiLoadI8"
  | FfiStore8 -> fprintf ppf "ffiStore8"
  | FfiLoadU8 -> fprintf ppf "ffiLoadU8"
  | FfiLoad16 -> fprintf ppf "ffiLoad16"
  | FfiStore16 -> fprintf ppf "ffiStore16"
  | FfiLoad64 -> fprintf ppf "ffiLoad64"
  | FfiStore64 -> fprintf ppf "ffiStore64"
  | F32Add -> fprintf ppf "f32Add"
  | F32Sub -> fprintf ppf "f32Sub"
  | F32Mul -> fprintf ppf "f32Mul"
  | F32Div -> fprintf ppf "f32Div"
  | F32Lt -> fprintf ppf "f32Lt"
  | F64Add -> fprintf ppf "f64Add"
  | F64Sub -> fprintf ppf "f64Sub"
  | F64Mul -> fprintf ppf "f64Mul"
  | F64Div -> fprintf ppf "f64Div"
  | F64Lt -> fprintf ppf "f64Lt"
  | MemLoadI8 -> fprintf ppf "memLoadI8"
  | MemLoadU8 -> fprintf ppf "memLoadU8"
  | MemLoadI16 -> fprintf ppf "memLoadI16"
  | MemLoadU16 -> fprintf ppf "memLoadU16"
  | MemLoadI32 -> fprintf ppf "memLoadI32"
  | MemLoadU32 -> fprintf ppf "memLoadU32"
  | MemLoadI64 -> fprintf ppf "memLoadI64"
  | MemStore8 -> fprintf ppf "memStore8"
  | MemStore16 -> fprintf ppf "memStore16"
  | MemStore32 -> fprintf ppf "memStore32"
  | MemStore64 -> fprintf ppf "memStore64"
  | MemCopy -> fprintf ppf "memCopy"
  | MemMove -> fprintf ppf "memMove"
  | MemSet -> fprintf ppf "memSet"
  | MemCmp -> fprintf ppf "memCmp"
  | MemInit -> fprintf ppf "memInit"
  | I32Add -> fprintf ppf "i32Add"
  | I32Sub -> fprintf ppf "i32Sub"
  | I32Mul -> fprintf ppf "i32Mul"
  | I32DivS -> fprintf ppf "i32DivS"
  | I32DivU -> fprintf ppf "i32DivU"
  | I32RemS -> fprintf ppf "i32RemS"
  | I32RemU -> fprintf ppf "i32RemU"
  | I32And -> fprintf ppf "i32And"
  | I32Or -> fprintf ppf "i32Or"
  | I32Xor -> fprintf ppf "i32Xor"
  | I32Shl -> fprintf ppf "i32Shl"
  | I32ShrU -> fprintf ppf "i32ShrU"
  | I32Sar -> fprintf ppf "i32Sar"
  | FixedMul16 -> fprintf ppf "fixedMul16"
  | FixedDiv16 -> fprintf ppf "fixedDiv16"

(** Collect arguments from nested applications *)
let rec view = function TLocated (_, term) -> view term | term -> term

let rec collect_args acc term =
  match view term with
  | Apply (f, x) -> collect_args (x :: acc) f
  | term -> (term, acc)

(** Pretty-print a term with proper parentheses and indentation.
    The Cardano [pp_term] fails closed (FFI-E4001) on any uplcrane
    builtin; [pp_term_m] admits them per the gate flags. *)
let rec pp_term_m ?(allow_uplcrane_v2 = false) ~allow_uplcrane_ffi
      ~allow_uplcrane_ext mode ppf term =
  match view term with
  | Var name -> pp_name ppf name
  | Delay t ->
      fprintf ppf "@[<hv 2>(delay@ %a)@]"
        (pp_term_m ~allow_uplcrane_ffi ~allow_uplcrane_ext ~allow_uplcrane_v2 mode)
        t
  | Lambda (name, body) ->
      fprintf ppf "@[<hv 2>(lam %a@ %a)@]" pp_name name
        (pp_term_m ~allow_uplcrane_ffi ~allow_uplcrane_ext ~allow_uplcrane_v2 mode)
        body
  | Apply _ as app -> (
      let f, args = collect_args [] app in
      match args with
      | [] ->
          pp_term_m ~allow_uplcrane_ffi ~allow_uplcrane_ext ~allow_uplcrane_v2 mode ppf f
      | _ ->
          fprintf ppf "@[<hv 2>[%a"
            (pp_term_m ~allow_uplcrane_ffi ~allow_uplcrane_ext ~allow_uplcrane_v2 mode)
            f;
          List.iter
            (fprintf ppf "@ %a"
               (pp_term_m ~allow_uplcrane_ffi ~allow_uplcrane_ext ~allow_uplcrane_v2 mode))
            args;
          fprintf ppf "]@]")
  | Constant c -> pp_constant_m mode ppf c
  | Force t ->
      fprintf ppf "@[<hv 2>(force@ %a)@]"
        (pp_term_m ~allow_uplcrane_ffi ~allow_uplcrane_ext ~allow_uplcrane_v2 mode)
        t
  | Error -> fprintf ppf "(error)"
  | Builtin b ->
      let allowed =
        (is_uplcrane_ffi b && allow_uplcrane_ffi)
        || (is_uplcrane_ext_builtin b && allow_uplcrane_ext)
        || (is_uplcrane_v2_builtin b && allow_uplcrane_v2)
        || not (is_ffi_builtin b)
      in
      if allowed then fprintf ppf "(builtin %a)" pp_default_fun b
      else ffi_gate_error b
  | Constr (tag, []) -> fprintf ppf "(constr %d)" tag
  | Constr (tag, fields) ->
      fprintf ppf "@[<hv 2>(constr %d" tag;
      List.iter
        (fprintf ppf "@ %a"
           (pp_term_m ~allow_uplcrane_ffi ~allow_uplcrane_ext ~allow_uplcrane_v2 mode))
        fields;
      fprintf ppf ")@]"
  | Case (scrutinee, branches) ->
      fprintf ppf "@[<hv 2>(case@ %a"
        (pp_term_m ~allow_uplcrane_ffi ~allow_uplcrane_ext ~allow_uplcrane_v2 mode)
        scrutinee;
      List.iter
        (fprintf ppf "@ %a"
           (pp_term_m ~allow_uplcrane_ffi ~allow_uplcrane_ext ~allow_uplcrane_v2 mode))
        branches;
      fprintf ppf ")@]"
  | TLocated _ -> assert false

let pp_term =
  pp_term_m ~allow_uplcrane_ffi:false ~allow_uplcrane_ext:false Cardano

let pp_term_gated ?(allow_uplcrane_v2 = false) ~allow_uplcrane_ffi
      ~allow_uplcrane_ext =
  pp_term_m ~allow_uplcrane_v2 ~allow_uplcrane_ffi ~allow_uplcrane_ext Uplcrane

(** Pretty-print a program *)
let pp_program_m ?(allow_uplcrane_v2 = false) ~allow_uplcrane_ffi
      ~allow_uplcrane_ext mode ppf prog =
  let major, minor, patch = prog.version in
  fprintf ppf "@[<v 0>(program %d.%d.%d@ %a)@]" major minor patch
    (pp_term_m ~allow_uplcrane_ffi ~allow_uplcrane_ext ~allow_uplcrane_v2 mode)
    prog.term

let pp_program ppf prog =
  pp_program_m ~allow_uplcrane_ffi:false ~allow_uplcrane_ext:false Cardano
    ppf prog

let pp_program_gated ?(allow_uplcrane_v2 = false) ~allow_uplcrane_ffi
      ~allow_uplcrane_ext =
  pp_program_m ~allow_uplcrane_v2 ~allow_uplcrane_ffi ~allow_uplcrane_ext
    Uplcrane

(** Convert term to string *)
let string_of_term t = asprintf "%a" pp_term t

let string_of_term_gated ?(allow_uplcrane_v2 = false) ~allow_uplcrane_ffi
      ~allow_uplcrane_ext t =
  asprintf "%a"
    (pp_term_gated ~allow_uplcrane_v2 ~allow_uplcrane_ffi ~allow_uplcrane_ext)
    t

(** Convert program to string with gated uplcrane printing. *)
let string_of_program_gated ?(allow_uplcrane_v2 = false) ~allow_uplcrane_ffi
      ~allow_uplcrane_ext p =
  let buf = Buffer.create 1024 in
  let ppf = Format.formatter_of_buffer buf in
  Format.pp_set_margin ppf 80;
  pp_program_gated ~allow_uplcrane_v2 ~allow_uplcrane_ffi ~allow_uplcrane_ext
    ppf p;
  Format.pp_print_flush ppf ();
  Buffer.contents buf

(* ── Iterative compact printer ─────────────────────────────────────────
   [string_of_program_compact{,_gated}] used to reuse the Format printer
   with an effectively infinite margin. Format's [%a] machinery recurses
   once per nesting level (several JS frames per level under
   js_of_ocaml), which overflows a Web Worker stack (~4k trivial frames
   in Chrome) on deeply nested optimized terms even though the same
   compile fits comfortably in Node / native. The printer below walks
   the term with an explicit worklist and emits exactly the bytes the
   infinite-margin Format printer would: every [@[<hv _>] box stays
   horizontal, so [@] is a single space and the only newline is the
   program header break. Constants/builtins still go through the
   Format helpers above (their nesting is data depth, not term depth,
   and reusing them guarantees byte-identical leaves). *)
type compact_work = Emit of string | Term of term

let string_of_program_compact_m ?(allow_uplcrane_v2 = false)
    ~allow_uplcrane_ffi ~allow_uplcrane_ext mode (p : program) =
  let buf = Buffer.create 1024 in
  let leaf_string f x =
    let b = Buffer.create 64 in
    let ppf = Format.formatter_of_buffer b in
    f ppf x;
    Format.pp_print_flush ppf ();
    Buffer.contents b
  in
  let major, minor, patch = p.version in
  Buffer.add_string buf (Printf.sprintf "(program %d.%d.%d\n" major minor patch);
  let stack : compact_work list ref = ref [ Term p.term ] in
  let push_items_rev items =
    let rec go = function
      | [] -> ()
      | item :: rest -> stack := item :: !stack; go rest
    in
    go (List.rev items)
  in
  let push_sep_terms terms =
    List.concat_map (fun t -> [ Emit " "; Term t ]) terms
  in
  let rec run () =
    match !stack with
    | [] -> ()
    | Emit s :: rest ->
        stack := rest;
        Buffer.add_string buf s;
        run ()
    | Term t :: rest -> (
        stack := rest;
        match view t with
        | Var name -> Buffer.add_string buf (textual_name name)
        | Delay t ->
            Buffer.add_string buf "(delay ";
            push_items_rev [ Term t; Emit ")" ]
        | Lambda (name, body) ->
            Buffer.add_string buf "(lam ";
            Buffer.add_string buf (textual_name name);
            Buffer.add_string buf " ";
            push_items_rev [ Term body; Emit ")" ]
        | Apply _ as app -> (
            let f, args = collect_args [] app in
            match args with
            | [] -> stack := Term f :: !stack
            | _ ->
                Buffer.add_string buf "[";
                push_items_rev (Term f :: push_sep_terms args @ [ Emit "]" ]))
        | Constant c ->
            Buffer.add_string buf (leaf_string (pp_constant_m mode) c)
        | Force t ->
            Buffer.add_string buf "(force ";
            push_items_rev [ Term t; Emit ")" ]
        | Error -> Buffer.add_string buf "(error)"
        | Builtin b ->
            let allowed =
              (is_uplcrane_ffi b && allow_uplcrane_ffi)
              || (is_uplcrane_ext_builtin b && allow_uplcrane_ext)
              || (is_uplcrane_v2_builtin b && allow_uplcrane_v2)
              || not (is_ffi_builtin b)
            in
            if allowed then (
              Buffer.add_string buf "(builtin ";
              Buffer.add_string buf (leaf_string pp_default_fun b);
              Buffer.add_string buf ")")
            else ffi_gate_error b
        | Constr (tag, fields) ->
            Buffer.add_string buf (Printf.sprintf "(constr %d" tag);
            push_items_rev (push_sep_terms fields @ [ Emit ")" ])
        | Case (scrutinee, branches) ->
            Buffer.add_string buf "(case ";
            push_items_rev
              (Term scrutinee :: push_sep_terms branches @ [ Emit ")" ])
        | TLocated _ -> assert false);
        run ()
  in
  run ();
  Buffer.add_string buf ")";
  Buffer.contents buf

let string_of_program_compact_gated ?(allow_uplcrane_v2 = false)
    ~allow_uplcrane_ffi ~allow_uplcrane_ext p =
  string_of_program_compact_m ~allow_uplcrane_v2 ~allow_uplcrane_ffi
    ~allow_uplcrane_ext Uplcrane p

(** Convert program to string with the default 80-column wrap. *)
let string_of_program p =
  let buf = Buffer.create 256 in
  let ppf = Format.formatter_of_buffer buf in
  Format.pp_set_margin ppf 80;
  pp_program ppf p;
  Format.pp_print_flush ppf ();
  Buffer.contents buf

(** Convert program to compact (one-line term) string.

    Reuses {!pp_program} with an effectively-infinite margin so the
    [@[<hv 2>] boxes stay horizontal — Format never inserts a
    line break inside the term body. A single newline appears
    between [(program N.N.N] and the term to keep the textual
    output compatible with what {!Uplc_pp_compact} used to emit. *)
let string_of_program_compact p =
  string_of_program_compact_m ~allow_uplcrane_ffi:false
    ~allow_uplcrane_ext:false Cardano p
