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

(** Pretty-print a constant *)
let rec pp_constant ppf = function
  | Integer n -> fprintf ppf "(con integer %s)" (Z.to_string n)
  | ByteString bytes ->
      fprintf ppf "(con bytestring #%s)" (hex_of_bytes bytes)
  | String s -> fprintf ppf "(con string \"%s\")" (string_literal s)
  | Unit -> fprintf ppf "(con unit ())"
  | Bool b -> fprintf ppf "(con bool %s)" (if b then "True" else "False")
  | Data d -> fprintf ppf "(con data %a)" pp_data d
  | List (ty, cs) ->
      fprintf ppf "(con (list %a) [%a])" pp_builtin_type ty
        (pp_print_list ~pp_sep:(fun ppf () -> fprintf ppf ", ") pp_constant)
        cs
  | Pair (ty1, ty2, c1, c2) ->
      fprintf ppf "(con (pair %a %a) (%a, %a))" pp_builtin_type ty1
        pp_builtin_type ty2 pp_constant c1 pp_constant c2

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

(** Collect arguments from nested applications *)
let rec view = function TLocated (_, term) -> view term | term -> term

let rec collect_args acc term =
  match view term with
  | Apply (f, x) -> collect_args (x :: acc) f
  | term -> (term, acc)

(** Pretty-print a term with proper parentheses and indentation *)
let rec pp_term ppf term =
  match view term with
  | Var name -> pp_name ppf name
  | Delay t -> fprintf ppf "@[<hv 2>(delay@ %a)@]" pp_term t
  | Lambda (name, body) ->
      fprintf ppf "@[<hv 2>(lam %a@ %a)@]" pp_name name pp_term body
  | Apply _ as app -> (
      (* Collect all arguments for iterated application *)
      let f, args = collect_args [] app in
      match args with
      | [] -> pp_term ppf f (* Should not happen *)
      | _ ->
          (* Use formatting box for proper indentation *)
          fprintf ppf "@[<hv 2>[%a" pp_term f;
          List.iter (fprintf ppf "@ %a" pp_term) args;
          fprintf ppf "]@]")
  | Constant c -> pp_constant ppf c
  | Force t -> fprintf ppf "@[<hv 2>(force@ %a)@]" pp_term t
  | Error -> fprintf ppf "(error)"
  | Builtin b -> fprintf ppf "(builtin %a)" pp_default_fun b
  | Constr (tag, []) -> fprintf ppf "(constr %d)" tag
  | Constr (tag, fields) ->
      fprintf ppf "@[<hv 2>(constr %d" tag;
      List.iter (fprintf ppf "@ %a" pp_term) fields;
      fprintf ppf ")@]"
  | Case (scrutinee, branches) ->
      fprintf ppf "@[<hv 2>(case@ %a" pp_term scrutinee;
      List.iter (fprintf ppf "@ %a" pp_term) branches;
      fprintf ppf ")@]"
  (* M59: defensive, unreachable — [view] above strips [TLocated] wrappers
     recursively, so this match cannot observe one; kept for exhaustiveness. *)
  | TLocated _ -> assert false

(** Pretty-print a program *)
let pp_program ppf prog =
  let major, minor, patch = prog.version in
  fprintf ppf "@[<v 0>(program %d.%d.%d@ %a)@]" major minor patch pp_term
    prog.term

(** Convert term to string *)
let string_of_term t = asprintf "%a" pp_term t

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
  let buf = Buffer.create 1024 in
  let ppf = Format.formatter_of_buffer buf in
  (* max-margin keeps every horizontal-or-vertical box in horizontal
     mode regardless of nesting depth. *)
  Format.pp_set_margin ppf 1_000_000_000;
  Format.pp_set_max_indent ppf 1_000_000_000;
  pp_program ppf p;
  Format.pp_print_flush ppf ();
  Buffer.contents buf
