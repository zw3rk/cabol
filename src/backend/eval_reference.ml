(** In-tree UPLC reference evaluator — BE-009 (programme residual).

    Fragment for C00 and residual integer comparisons used by PasCard
    [PEq]/[If] lowerings:

    - Constants, lam/apply, Error
    - Saturated [equalsInteger] / [lessThanInteger] / [lessThanEqualsInteger]
    - Saturated [ifThenElse]
    - Saturated [lookupCoin] / [unValueData] (Wave 4e; distinct native Value)
    - Delay (its body evaluates under [Force]); [Force] matches pluc
      0.2.0 on forcing values (CORRECTNESS-5/COMMENT-5): Delay bodies
      evaluate, polymorphic builtins instantiate within their force
      count, and forcing a constant, a lambda, a monomorphic builtin,
      or past the count fails. Applying a polymorphic builtin before
      its full force count fails with pluc's message. Legacy mode is
      strict (like the CEK: [ifThenElse] branch arguments evaluate
      before saturation; compiled code delay-wraps its branches for
      laziness); the observed cost mode carries [ifThenElse] branches
      as delays for pluc step accounting on such compiled terms.
      Some non-load-bearing error wordings still differ from pluc.
    - Cryptographic builtins via established libraries (Wave 2 Part B;
      no hand-rolled curve math), behind [Crypto_provider]: the
      native provider wires RIPEMD-160/hashes via [digestif], all 17
      BLS12-381 builtins via [bls12-381] (blst), ECDSA-secp256k1 and
      Schnorr BIP-340 via [Secp256k1_verify] (libsecp256k1 0.6.0), and
      Ed25519 via HACL*; the browser worker installs a
      [cabol_crypto.wasm]-backed provider instead.
      Failure semantics (length checks, DST bound, subgroup checks,
      low-S, …) are pinned differentially against pinned [pluc] in
      [test_eval_crypto_parity].
    - [serialiseData] → ledger-conformant CBOR (indefinite-length
      lists/byte-string chunks, definite maps, constr tags
      121+/1280+/102 per the ledger encoding), pinned differentially
      against [pluc] in [test_uplc_eval_diff_fuzz].

    Uncosted; step-bounded; not a full Plutus conformance oracle. See
    [lode/language-family/m1/BE-009-CONF.md]. *)

open Cabol_uplc

(* -------------------------------------------------------------------------- *)
(* Values / report                                                            *)
(* -------------------------------------------------------------------------- *)

type env = {
  named : (string * Uplc_ast.unique * value) list;
  stack : value list;
}

and value =
  | VConst of Uplc_ast.constant
  | VValue of (bytes * (bytes * Z.t) list) list
  | VClosure of env * Uplc_ast.name * Uplc_ast.term
  | VBuiltin of Uplc_ast.default_fun * value list * int
      (** Partially applied builtin (args collected left-to-right) plus
          the number of [Force] nodes already reduced on it. Forcing
          instantiates one type variable, so the count may not exceed
          the builtin's ∀-binders ([Codegen_textual.builtin_force_count]);
          it starts at 0 at each [Builtin] node. *)
  | VDelay of env * Uplc_ast.term
      (** Suspended [Delay] body (forced by [Force]). *)
  | VConstr of int * value list
      (** CIP-85 constructor value: tag and strict field values,
          evaluated left-to-right. *)
  | VBlsG1 of bytes
      (** BLS12-381 G1 element as its canonical compressed encoding
          (48 bytes). [Uplc_ast] has no BLS constant constructors —
          points arise only from builtins — so they live as dedicated
          evaluator values. Bytes (not an opaque library point) keep
          the evaluator provider-agnostic: [Crypto_provider]'s native
          provider decodes them via [Bls12_381], the browser provider
          passes them straight to [cabol_crypto.wasm]. *)
  | VBlsG2 of bytes (** Compressed G2 encoding (96 bytes). *)
  | VBlsMl of bytes
      (** Miller-loop result ([MlResult], an Fp12 element before
          final exponentiation) in the current provider's encoding
          (576 bytes under the Wasm provider). *)

type t =
  | Success of value
  | Failure of string
  | Unsupported of string
  (* Step budget exhaustion surfaces as [Unsupported] with the exact
     message "step budget exhausted" (see [is_step_exhausted]): it is
     NOT a genuine contract rejection (no Error term was reached), so
     EXPECT REJECT can never pass on exhaustion. *)

let empty_env : env = { named = []; stack = [] }

let max_steps = 50_000

(* -------------------------------------------------------------------------- *)
(* Cost-attribution observer (default-off instrumentation)                    *)
(* -------------------------------------------------------------------------- *)

(** CEK step kinds charged by the fixed evaluator (pluc). One charge per
    entered term; [KError] records entering an error term (pluc prints no
    total for a failing run, so the charge is a convention for partial
    attribution, not a cross-checked number). *)
type step_kind =
  | KVar
  | KLam
  | KApply
  | KForce
  | KDelay
  | KConst
  | KBuiltin
  | KCase
  | KError
  | KConstr

(** Default-off observer for the cost-attribution instrument. [None]
    (the only mode existing callers use) preserves the legacy strict
    evaluation exactly. [Some o] additionally:
    - reports every entered term via [on_step];
    - tracks the innermost enclosing binding via [on_push]/[on_pop];
    - reports every saturated builtin via [on_saturate];
    - skips evaluation of [ifThenElse] branch arguments (the fixed
      evaluator never visits them; they arrive wrapped as delays and
      the chosen one is forced by the surrounding code). *)
type observer = {
  on_step : step_kind -> unit;
  on_push : string option -> unit;
  on_pop : unit -> unit;
  on_saturate : Uplc_ast.default_fun -> value list -> unit;
}

let step_name = function
  | KVar -> "var"
  | KLam -> "lam"
  | KApply -> "apply"
  | KForce -> "force"
  | KDelay -> "delay"
  | KConst -> "const"
  | KBuiltin -> "builtin"
  | KCase -> "case"
  | KError -> "error"
  | KConstr -> "constr"

let scope_name = function
  | Uplc_ast.Name (s, _) -> Some s
  | Uplc_ast.DeBruijn _ -> None

let with_scope (obs : observer option) name f =
  (match obs with None -> () | Some o -> o.on_push name);
  let result = f () in
  (match obs with None -> () | Some o -> o.on_pop ());
  result

let note_step (obs : observer option) kind =
  match obs with None -> () | Some o -> o.on_step kind

(* -------------------------------------------------------------------------- *)
(* Environment                                                                *)
(* -------------------------------------------------------------------------- *)

let extend (env : env) (name : Uplc_ast.name) (v : value) : env =
  match name with
  | Uplc_ast.Name (s, u) ->
      { named = (s, u, v) :: env.named; stack = v :: env.stack }
  | Uplc_ast.DeBruijn _ -> { env with stack = v :: env.stack }

let lookup (env : env) (name : Uplc_ast.name) : (value, string) result =
  match name with
  | Uplc_ast.Name (s, u) -> (
      match
        List.find_map
          (fun (s', u', v) -> if s = s' && u = u' then Some v else None)
          env.named
      with
      | Some v -> Ok v
      | None ->
          Error (Printf.sprintf "unbound name %s#%d" s u))
  | Uplc_ast.DeBruijn i -> (
      match List.nth_opt env.stack i with
      | Some v -> Ok v
      | None -> Error (Printf.sprintf "unbound de Bruijn index %d" i))

(* -------------------------------------------------------------------------- *)
(* Builtin arities + application                                              *)
(* -------------------------------------------------------------------------- *)

(** Complete arity table for every [Uplc_ast.default_fun] (UPLC 1.1.0 /
    Plutus V3 builtin set). Arity is a static property of the builtin and
    is known even where evaluation is unsupported (see
    {!unsupported_reason}); nothing returns -1 any more. *)
let builtin_arity = function
  (* Integer arithmetic *)
  | Uplc_ast.AddInteger | Uplc_ast.SubtractInteger
  | Uplc_ast.MultiplyInteger | Uplc_ast.DivideInteger
  | Uplc_ast.QuotientInteger | Uplc_ast.RemainderInteger
  | Uplc_ast.ModInteger | Uplc_ast.EqualsInteger
  | Uplc_ast.LessThanInteger | Uplc_ast.LessThanEqualsInteger ->
      2
  (* ByteString *)
  | Uplc_ast.AppendByteString | Uplc_ast.ConsByteString
  | Uplc_ast.IndexByteString | Uplc_ast.EqualsByteString
  | Uplc_ast.LessThanByteString | Uplc_ast.LessThanEqualsByteString ->
      2
  | Uplc_ast.SliceByteString -> 3
  | Uplc_ast.LengthOfByteString -> 1
  (* Chang-era population-count, bit-search, RIPEMD-160, modular exponentiation *)
  | Uplc_ast.CountSetBits | Uplc_ast.FindFirstSetBit | Uplc_ast.Ripemd_160 ->
      1
  | Uplc_ast.ExpModInteger -> 3
  (* Cryptographic — arity known, evaluation support varies *)
  | Uplc_ast.Sha2_256 | Uplc_ast.Sha3_256 | Uplc_ast.Blake2b_256
  | Uplc_ast.Blake2b_224 | Uplc_ast.Keccak_256 ->
      1
  | Uplc_ast.VerifyEd25519Signature | Uplc_ast.VerifyEcdsaSecp256k1Signature
  | Uplc_ast.VerifySchnorrSecp256k1Signature ->
      3
  (* Bitwise (Chang-era; and/or/xor carry a fill/rounding Bool first) *)
  | Uplc_ast.AndByteString | Uplc_ast.OrByteString | Uplc_ast.XorByteString
  | Uplc_ast.WriteBitByteString ->
      3
  | Uplc_ast.ShiftByteString | Uplc_ast.RotateByteString
  | Uplc_ast.TestBitByteString | Uplc_ast.ReplicateByte ->
      2
  | Uplc_ast.ComplementByteString -> 1
  | Uplc_ast.IntegerToByteString -> 3
  | Uplc_ast.ByteStringToInteger -> 2
  (* BLS12-381 *)
  | Uplc_ast.Bls12_381_G1_add | Uplc_ast.Bls12_381_G1_scalarMul
  | Uplc_ast.Bls12_381_G1_equal | Uplc_ast.Bls12_381_G1_hashToGroup
  | Uplc_ast.Bls12_381_G2_add | Uplc_ast.Bls12_381_G2_scalarMul
  | Uplc_ast.Bls12_381_G2_equal | Uplc_ast.Bls12_381_G2_hashToGroup
  | Uplc_ast.Bls12_381_millerLoop | Uplc_ast.Bls12_381_mulMlResult
  | Uplc_ast.Bls12_381_finalVerify ->
      2
  | Uplc_ast.Bls12_381_G1_neg | Uplc_ast.Bls12_381_G1_compress
  | Uplc_ast.Bls12_381_G1_uncompress | Uplc_ast.Bls12_381_G2_neg
  | Uplc_ast.Bls12_381_G2_compress | Uplc_ast.Bls12_381_G2_uncompress ->
      1
  (* String *)
  | Uplc_ast.AppendString | Uplc_ast.EqualsString -> 2
  | Uplc_ast.EncodeUtf8 | Uplc_ast.DecodeUtf8 -> 1
  (* Bool / Unit / Tracing *)
  | Uplc_ast.IfThenElse -> 3
  (* H5: chooseUnit :: unit -> a -> a — strict second argument. *)
  | Uplc_ast.ChooseUnit -> 2
  | Uplc_ast.Trace -> 2
  (* Pairs *)
  | Uplc_ast.FstPair | Uplc_ast.SndPair -> 1
  (* Lists *)
  (* DEF-027: chooseList xs a b — empty → a, non-empty → b (Plutus order). *)
  | Uplc_ast.ChooseList -> 3
  | Uplc_ast.MkCons -> 2
  | Uplc_ast.HeadList | Uplc_ast.TailList | Uplc_ast.NullList -> 1
  (* PV11 / CIP-132: dropList takes the count plus the list. *)
  | Uplc_ast.DropList -> 2
  (* Data *)
  (* The on-chain Plutus builtin is chooseData :: Data -> a -> a -> a ->
     a -> a — the scrutinee plus FIVE branches (constr, map, list, int,
     bytestring), arity 6, returning the selected branch VALUE; any
     further application is an ordinary application of that value.
     The 7-argument shape is the in-tree O1 emission convention (the
     Data plus six lambdas over branch values, constr through string):
     under the real arity the builtin saturates at six arguments and
     the selected branch lambda is then applied to the sixth branch
     argument, which it ignores, recovering the value. Both shapes
     agree here and in pluc. *)
  | Uplc_ast.ChooseData -> 6
  | Uplc_ast.ConstrData -> 2
  | Uplc_ast.MapData | Uplc_ast.ListData | Uplc_ast.IData
  | Uplc_ast.BData | Uplc_ast.UnConstrData | Uplc_ast.UnMapData
  | Uplc_ast.UnListData | Uplc_ast.UnIData | Uplc_ast.UnBData
  | Uplc_ast.MkNilData | Uplc_ast.MkNilPairData ->
      1
  | Uplc_ast.EqualsData | Uplc_ast.MkPairData -> 2
  | Uplc_ast.SerialiseData -> 1
  (* Wave 4e Value builtins: lookupCoin :: ByteString -> ByteString ->
     Value -> Integer; unValueData :: Data -> Value. *)
  | Uplc_ast.LookupCoin -> 3
  | Uplc_ast.UnValueData -> 1
  (* uplcrane builtins (tags 101..126): arity table only so saturation
     is detected; evaluation refuses below. *)
  | Uplc_ast.FfiOpen | Uplc_ast.FfiAlloc | Uplc_ast.FfiFree -> 1
  | Uplc_ast.FfiSym | Uplc_ast.FfiRead | Uplc_ast.FfiWrite
  | Uplc_ast.FfiLoad32 | Uplc_ast.FfiLoadI8 | Uplc_ast.FfiLoadU8
  | Uplc_ast.FfiLoad16 | Uplc_ast.FfiLoad64
  | Uplc_ast.F32Add | Uplc_ast.F32Sub | Uplc_ast.F32Mul | Uplc_ast.F32Div
  | Uplc_ast.F32Lt | Uplc_ast.F64Add | Uplc_ast.F64Sub | Uplc_ast.F64Mul
  | Uplc_ast.F64Div | Uplc_ast.F64Lt -> 2
  | Uplc_ast.FfiCall | Uplc_ast.FfiStore32 | Uplc_ast.FfiStore8
  | Uplc_ast.FfiStore16 | Uplc_ast.FfiStore64 -> 3
  (* uplcrane-v2: arity only; evaluation refuses via [unsupported_reason]. *)
  | Uplc_ast.MemLoadI8 | Uplc_ast.MemLoadU8 | Uplc_ast.MemLoadI16
  | Uplc_ast.MemLoadU16 | Uplc_ast.MemLoadI32 | Uplc_ast.MemLoadU32
  | Uplc_ast.MemLoadI64 ->
      1
  | Uplc_ast.MemStore8 | Uplc_ast.MemStore16 | Uplc_ast.MemStore32
  | Uplc_ast.MemStore64 | Uplc_ast.MemInit | Uplc_ast.I32Add
  | Uplc_ast.I32Sub | Uplc_ast.I32Mul | Uplc_ast.I32DivS | Uplc_ast.I32DivU
  | Uplc_ast.I32RemS | Uplc_ast.I32RemU | Uplc_ast.I32And | Uplc_ast.I32Or
  | Uplc_ast.I32Xor | Uplc_ast.I32Shl | Uplc_ast.I32ShrU | Uplc_ast.I32Sar
  | Uplc_ast.FixedMul16 | Uplc_ast.FixedDiv16 ->
      2
  | Uplc_ast.MemCopy | Uplc_ast.MemMove | Uplc_ast.MemSet | Uplc_ast.MemCmp ->
      3

(** Builtins whose {e evaluation} is genuinely unavailable in-tree, with
    the reason. Reported as [Unsupported] naming the builtin the moment a
    saturated application is attempted — never faked, never silently
    wrong. Everything else in the arity table reduces in
    [reduce_builtin]. *)
let unsupported_reason (b : Uplc_ast.default_fun) : string option =
  if Uplc_ast.is_ffi_builtin b then
    Some
      (Printf.sprintf
         "FFI-E4001: uplcrane builtin %s requires the native uplcrane \
          runtime (uplcrane-v1 target); the Cardano reference evaluator \
          refuses it"
         (Uplc_ast.string_of_builtin b))
  else None

let as_integer = function
  | VConst (Uplc_ast.Integer z) -> Some z
  | _ -> None

let as_bool = function
  | VConst (Uplc_ast.Bool b) -> Some b
  | _ -> None

let as_bytestring = function
  | VConst (Uplc_ast.ByteString b) -> Some b
  | _ -> None

let as_string = function
  | VConst (Uplc_ast.String s) -> Some s
  | _ -> None

let as_const_list = function
  | VConst (Uplc_ast.List (ty, xs)) -> Some (ty, xs)
  | _ -> None

type step_err =
  | Step_fail of string
  | Step_unsup of string
  | Step_limit

(* -------------------------------------------------------------------------- *)
(* Wave 2 Part B: established-library crypto reductions                       *)
(*                                                                              *)
(* Failure-vs-value semantics below are pinned differentially against     *)
(* pinned [pluc] (see [test_eval_crypto_parity]): malformed encodings are   *)
(* [Step_fail] (the evaluator's [Failure]), cryptographically invalid but  *)
(* well-formed inputs are [false] where Plutus returns a Bool. Library      *)
(* exceptions never escape uncaught.                                      *)
(* -------------------------------------------------------------------------- *)

let as_bls_g1 = function VBlsG1 p -> Some p | _ -> None
let as_bls_g2 = function VBlsG2 p -> Some p | _ -> None
let as_bls_ml = function VBlsMl p -> Some p | _ -> None

let bool_value b = Ok (VConst (Uplc_ast.Bool b))
let bytes_value b = Ok (VConst (Uplc_ast.ByteString b))

(** All crypto reductions go through the installed [Crypto_provider]
    (native libraries by default; [cabol_crypto.wasm] in the browser).
    Provider exceptions (e.g. a JS trap in the browser) become
    [Library_failure], exactly like the historical library-exception
    mapping, so no exception escapes a builtin. *)
let bls_try f =
  try f () with _ -> Error Crypto_provider.Library_failure

let bls_wrap wrap fail_msg = function
  | Ok b -> Ok (wrap b)
  | Error _ -> Error (Step_fail fail_msg)

let z_of_bytes_be bs =
  let acc = ref Z.zero in
  for i = 0 to Bytes.length bs - 1 do
    acc := Z.add (Z.shift_left !acc 8) (Z.of_int (Char.code (Bytes.get bs i)))
  done;
  !acc

(* secp256k1 (CIP-0049 / BIP-340): group order n, kept only for the
   scalar range pre-checks that pin [pluc]'s failure semantics below.
   All curve arithmetic is libsecp256k1's, via [Secp256k1_verify]
   (thin stubs over Bitcoin Core libsecp256k1 0.6.0); no EC math is
   implemented in-tree. *)
let secp_n =
  Z.of_string
    "115792089237316195423570985008687907852837564279074904382605163141518161494337"

(** BIP-340 verification returning [Ok bool], or [Error] carrying the
    [pluc] failure message for a malformed public key. Signature-side
    malformations are [Ok false], matching [pluc]. *)
let schnorr_verify pk msg signature =
  let p = Crypto_provider.current () in
  if Bytes.length pk <> 32 then
    Error "Schnorr public key must be 32 bytes"
  else if Bytes.length signature <> 64 then
    Error "Schnorr signature must be 64 bytes"
  else
    match p.verify_schnorr_secp256k1 ~pk ~msg ~signature with
    | Crypto_provider.Valid -> Ok true
    | Crypto_provider.Invalid | Crypto_provider.Invalid_signature -> Ok false
    | Crypto_provider.Invalid_pubkey -> Error "Invalid Schnorr public key"

let ecdsa_verify pk msg signature =
  let p = Crypto_provider.current () in
  if Bytes.length pk <> 33 then
    Error "Invalid secp256k1 public key length"
  else if Bytes.length msg <> 32 then
    Error "ECDSA message must be 32 bytes"
  else if Bytes.length signature <> 64 then
    Error "Invalid ECDSA signature format"
  else
    let r = z_of_bytes_be (Bytes.sub signature 0 32) in
    let s = z_of_bytes_be (Bytes.sub signature 32 32) in
    if Z.geq r secp_n || Z.geq s secp_n then Error "Invalid ECDSA signature"
    else if Z.sign r = 0 || Z.sign s = 0 then Ok false
    else if Z.gt s (Z.div secp_n (Z.of_int 2)) then Ok false
    else
      match p.verify_ecdsa_secp256k1 ~pk ~msg ~signature with
      | Crypto_provider.Valid -> Ok true
      | Crypto_provider.Invalid -> Ok false
      | Crypto_provider.Invalid_pubkey -> Error "Invalid secp256k1 public key"
      | Crypto_provider.Invalid_signature -> Error "Invalid ECDSA signature"

(* -------------------------------------------------------------------------- *)
(* UPLC small-value helpers                                                   *)
(* -------------------------------------------------------------------------- *)

(** UPLC integer division family. Per Plutus: [divideInteger]/[modInteger]
    are FLOOR division/modulo (sign of the divisor), while
    [quotientInteger]/[remainderInteger] truncate toward zero (sign of
    the dividend). Zarith's [Z.fdiv]/[Z.erem] implement the floor pair;
    [Z.div]/[Z.rem] the truncating pair. Division by zero is a hard
    failure on chain. *)
let uplc_div name op x y =
  if Z.sign y = 0 then Error (Step_fail (name ^ ": divide by zero"))
  else Ok (VConst (Uplc_ast.Integer (op x y)))

(** Low byte of a non-negative integer. Callers first enforce their own
    protocol range; the integer-to-bytestring loop passes remainders only. *)
let byte_of_zint z = Char.chr (Z.to_int (Z.logand z (Z.of_int 0xff)))

let signed_int64_min = Z.neg (Z.shift_left Z.one 63)
let signed_int64_max = Z.pred (Z.shift_left Z.one 63)
let max_bytestring_output_length = 8192
let max_bytestring_output = Z.of_int max_bytestring_output_length
let uint64_max = Z.pred (Z.shift_left Z.one 64)

let fits_signed_int64 value =
  Z.geq value signed_int64_min && Z.leq value signed_int64_max

let word8_of_zint value =
  if Z.sign value < 0 || Z.gt value (Z.of_int 255) then None
  else Some (Char.chr (Z.to_int value))

let clamp_nonnegative_to_length value length =
  if Z.sign value <= 0 then 0
  else if Z.geq value (Z.of_int length) then length
  else Z.to_int value

(** Bit [i] of a ByteString seen as a big-endian unsigned integer: bit 0 is
    the LSB of the {e last} byte. INTERNAL helper for shift/rotate, whose
    own indices never leave the bytestring; the [testBitByteString] builtin
    itself must FAIL on out-of-range indices (Plutus readBit semantics), so
    callers that face user indices range-check before calling. *)
let bs_test_bit bs i =
  let len = Bytes.length bs in
  let byte_idx = len - 1 - (i / 8) in
  byte_idx >= 0 && (Char.code (Bytes.get bs byte_idx) land (1 lsl (i mod 8)) <> 0)

(** [bs_set_bit bs i b] returns a copy of [bs] with bit [i] set/cleared.
    Fails when [i] is at or beyond [8 × length] (Plutus writeBit does not
    grow the bytestring). *)
let bs_set_bit bs i set =
  let len = Bytes.length bs in
  let byte_idx = len - 1 - (i / 8) in
  if byte_idx < 0 then
    Error (Step_fail "writeBitByteString: index beyond bytestring")
  else (
    Bytes.set bs byte_idx
      (let mask = 1 lsl (i mod 8) in
       let cur = Char.code (Bytes.get bs byte_idx) in
       Char.chr (if set then cur lor mask else cur land (lnot mask land 0xff)));
    Ok (VConst (Uplc_ast.ByteString bs)))

(** Minimal (or [width]-padded) encoding of a non-negative integer,
    endianness-aware in BOTH branches (Plutus goSmallBE / goSmallLE):
    minimal bytes are MSB-first for big-endian and LSB-first for
    little-endian; padding zeros always land at the big end — at the
    low indices (front) when [big_endian], at the high indices (back)
    otherwise (COMMENT-4: the old wording put little-endian padding at
    the little end, but the code writes the payload at index 0 and
    leaves the fill zeros at the high indices). Empty for value 0 at
    width 0. Fails when the value does not fit [width] or the value is
    negative. *)
let integer_to_bytestring ~big_endian ~width z =
  if Z.sign z < 0 then
    Error (Step_fail "integerToByteString: negative value (no two's complement)")
  else if Z.sign width < 0 then
    Error (Step_fail "integerToByteString: negative width")
  else if Z.gt width max_bytestring_output then
    Error (Step_fail "integerToByteString: output exceeds 8192-byte limit")
  else
    let minimum_length = if Z.equal z Z.zero then 0 else (Z.numbits z + 7) / 8 in
    if minimum_length > max_bytestring_output_length then
      Error (Step_fail "integerToByteString: output exceeds 8192-byte limit")
    else
      let width = Z.to_int width in
      let rec minimal acc z =
        if Z.equal z Z.zero then acc
        else
          minimal (byte_of_zint (Z.rem z (Z.of_int 256)) :: acc)
            (Z.div z (Z.of_int 256))
      in
      (* [minimal] accumulates MSB-first (big-endian order). *)
      let min_be = Array.of_list (minimal [] z) in
      let min_bytes =
        if big_endian then min_be
        else
          Array.init (Array.length min_be) (fun i ->
              min_be.(Array.length min_be - 1 - i))
      in
      if width > 0 && Array.length min_bytes > width then
        Error (Step_fail "integerToByteString: value does not fit in width")
      else if width = 0 then
        Ok
          (VConst
             (Uplc_ast.ByteString
                (Bytes.init (Array.length min_bytes) (Array.get min_bytes))))
      else
        let pad = width - Array.length min_bytes in
        let out = Bytes.create width in
        Bytes.fill out 0 width '\000';
        Array.iteri
          (fun i b ->
            let pos = if big_endian then pad + i else i in
            Bytes.set out pos b)
          min_bytes;
        Ok (VConst (Uplc_ast.ByteString out))

(** Value of a ByteString as an unsigned integer, big- or little-endian. *)
let bytestring_to_integer ~big_endian bs =
  let len = Bytes.length bs in
  let fold =
    if big_endian then fun acc i -> Z.add (Z.mul acc (Z.of_int 256))
        (Z.of_int (Char.code (Bytes.get bs i)))
    else fun acc i -> Z.add (Z.mul acc (Z.of_int 256))
        (Z.of_int (Char.code (Bytes.get bs (len - 1 - i))))
  in
  let acc = ref Z.zero in
  for i = 0 to len - 1 do
    acc := fold !acc i
  done;
  Ok (VConst (Uplc_ast.Integer !acc))

(** Zip two ByteStrings bytewise with [op]; the shorter input contributes
    [pad] beyond its end; [fill_right] keeps the result as long as the
    longer input, otherwise as short as the shorter (Plutus rounding). *)
let bs_bitwise ~fill_right ~pad op xs ys =
  let lx = Bytes.length xs and ly = Bytes.length ys in
  let out_len = if fill_right then max lx ly else min lx ly in
  let at b i =
    if i < Bytes.length b then Char.code (Bytes.get b i) else pad
  in
  let out = Bytes.create out_len in
  for i = 0 to out_len - 1 do
    Bytes.set out i (Char.chr ((op (at xs i) (at ys i)) land 0xff))
  done;
  VConst (Uplc_ast.ByteString out)

(** Shift the bytestring's bits by [k] (positive toward the most
    significant bit), keeping the length; bits shifted past either end are
    lost. Implemented as a bit-loop over the big-endian bit numbering. *)
let bs_shift bs amount =
  let len = Bytes.length bs in
  let total = 8 * len in
  let out = Bytes.make len '\000' in
  let total_z = Z.of_int total in
  if Z.lt amount total_z && Z.gt amount (Z.neg total_z) then (
    let k = Z.to_int amount in
    if k >= 0 then
      (* left: out bit (i + k) = in bit i *)
      for i = 0 to total - 1 - k do
        if bs_test_bit bs i then ignore (bs_set_bit out (i + k) true)
      done
    else
      (* right by -k: out bit i = in bit (i - k) *)
      for i = 0 to total - 1 do
        if bs_test_bit bs (i - k) then ignore (bs_set_bit out i true)
      done);
  VConst (Uplc_ast.ByteString out)

(** Rotate the bytestring's bits by [k] (positive toward the most
    significant bit), wrapping within [8 × length] bits. *)
let bs_rotate bs amount =
  let len = Bytes.length bs in
  let total = 8 * len in
  if total = 0 then VConst (Uplc_ast.ByteString Bytes.empty)
  else
    let total_z = Z.of_int total in
    let remainder = Z.rem amount total_z in
    let normalized =
      if Z.sign remainder < 0 then Z.add remainder total_z else remainder
    in
    let r = Z.to_int normalized in
    let out = Bytes.make len '\000' in
    for i = 0 to total - 1 do
      if bs_test_bit bs i then ignore (bs_set_bit out ((i + r) mod total) true)
    done;
    VConst (Uplc_ast.ByteString out)

(** UTF-8 structural validation (overlong forms and surrogates rejected).
    [EncodeUtf8]/[DecodeUtf8] keep OCaml-string representation — the AST
    stores UPLC strings as their UTF-8 bytes — but decoding must still
    refuse invalid sequences rather than pass them through silently. *)
let valid_utf8 s =
  let n = String.length s in
  let cont i =
    i < n && Char.code s.[i] land 0xC0 = 0x80
  in
  let rec go i =
    i >= n
    ||
    let c = Char.code s.[i] in
    if c < 0x80 then go (i + 1)
    else if c < 0xC2 then false (* continuation or overlong 2-byte start *)
    else if c < 0xE0 then cont (i + 1) && go (i + 2)
    else if c < 0xF0 then
      (* 3-byte: reject surrogates D800–DFFF (encoded in bytes 1–2) *)
      cont (i + 1) && cont (i + 2)
      && not (c = 0xE0 && Char.code s.[i + 1] < 0xA0)
      && not (c = 0xED && Char.code s.[i + 1] >= 0xA0)
      && go (i + 3)
    else if c < 0xF5 then
      cont (i + 1) && cont (i + 2) && cont (i + 3)
      && not (c = 0xF0 && Char.code s.[i + 1] < 0x90)
      && not (c = 0xF4 && Char.code s.[i + 1] >= 0x90)
      && go (i + 4)
    else false
  in
  go 0

(** Whether a constant inhabits the given builtin type. Used by
    [mkCons] (pluc rejects a head whose type differs from the list
    element type). Nested list/pair constants must be homogeneous. *)
let rec constant_matches_type (ty : Uplc_ast.builtin_type)
    (c : Uplc_ast.constant) : bool =
  match (ty, c) with
  | Uplc_ast.TyInteger, Uplc_ast.Integer _ -> true
  | Uplc_ast.TyByteString, Uplc_ast.ByteString _ -> true
  | Uplc_ast.TyString, Uplc_ast.String _ -> true
  | Uplc_ast.TyUnit, Uplc_ast.Unit -> true
  | Uplc_ast.TyBool, Uplc_ast.Bool _ -> true
  | Uplc_ast.TyData, Uplc_ast.Data _ -> true
  | Uplc_ast.TyList elem_ty, Uplc_ast.List (elem_ty', xs) ->
      elem_ty = elem_ty'
      && List.for_all (constant_matches_type elem_ty) xs
  | Uplc_ast.TyPair (a_ty, b_ty), Uplc_ast.Pair (a_ty', b_ty', x, y) ->
      a_ty = a_ty' && b_ty = b_ty'
      && constant_matches_type a_ty x
      && constant_matches_type b_ty y
  | _ -> false

(** Ledger-conformant CBOR for [serialiseData] (the encoding pinned by
    the ledger spec and probed against [pluc]/[aiken]): integers are
    CBOR ints with RFC bignum (tags 2/3) beyond 64 bits; byte strings
    of at most 64 bytes are definite, longer ones are indefinite with
    64-byte chunks; lists are indefinite (empty is [0x80]); maps are
    definite-length; a constructor tag [n] is CBOR tag [121+n] for
    [n <= 6], tag [1280+(n-7)] for [7 <= n <= 127], and tag 102 with
    [[n, fields]] for [n >= 128]. Field lists inside a constructor use
    the list encoding. A negative constructor tag (unreachable from
    text) fails. *)
module Serialise_data = struct
  let put_byte buf b = Buffer.add_char buf (Char.chr b)

  let put_uint_header buf major value =
    let base = major lsl 5 in
    if Z.fits_int value then begin
      let v = Z.to_int value in
      if v < 24 then put_byte buf (base lor v)
      else if v < 256 then (
        put_byte buf (base lor 24);
        put_byte buf v)
      else if v < 65536 then (
        put_byte buf (base lor 25);
        put_byte buf ((v lsr 8) land 0xff);
        put_byte buf (v land 0xff))
      else if Z.leq value (Z.of_int 0xffffffff) then (
        put_byte buf (base lor 26);
        put_byte buf (Z.to_int (Z.logand (Z.shift_right value 24) (Z.of_int 0xff)));
        put_byte buf (Z.to_int (Z.logand (Z.shift_right value 16) (Z.of_int 0xff)));
        put_byte buf (Z.to_int (Z.logand (Z.shift_right value 8) (Z.of_int 0xff)));
        put_byte buf (Z.to_int (Z.logand value (Z.of_int 0xff))))
      else (
        put_byte buf (base lor 27);
        for i = 7 downto 0 do
          put_byte buf
            (Z.to_int (Z.logand (Z.shift_right value (8 * i)) (Z.of_int 0xff)))
        done)
    end
    else (
      put_byte buf (base lor 27);
      for i = 7 downto 0 do
        put_byte buf (Z.to_int (Z.logand (Z.shift_right value (8 * i)) (Z.of_int 0xff)))
      done)

  let minimal_bytes_be z =
    let rec go acc z =
      if Z.equal z Z.zero then acc
      else
        go (byte_of_zint (Z.rem z (Z.of_int 256)) :: acc)
          (Z.div z (Z.of_int 256))
    in
    match go [] z with
    | [] -> Bytes.make 1 '\000'
    | chars ->
        let bs = Bytes.create (List.length chars) in
        List.iteri (fun i c -> Bytes.set bs i c) chars;
        bs

  let put_int buf z =
    if Z.sign z >= 0 then
      if Z.leq z uint64_max then put_uint_header buf 0 z
      else (
        put_uint_header buf 6 (Z.of_int 2);
        let bs = minimal_bytes_be z in
        put_uint_header buf 2 (Z.of_int (Bytes.length bs));
        Buffer.add_bytes buf bs)
    else
      let m = Z.pred (Z.neg z) in
      if Z.leq m uint64_max then put_uint_header buf 1 m
      else (
        put_uint_header buf 6 (Z.of_int 3);
        let bs = minimal_bytes_be m in
        put_uint_header buf 2 (Z.of_int (Bytes.length bs));
        Buffer.add_bytes buf bs)

  let put_bytes buf bs =
    let len = Bytes.length bs in
    if len <= 64 then (
      put_uint_header buf 2 (Z.of_int len);
      Buffer.add_bytes buf bs)
    else (
      put_byte buf 0x5f;
      let rec chunks i =
        if i < len then (
          let n = min 64 (len - i) in
          put_uint_header buf 2 (Z.of_int n);
          Buffer.add_bytes buf (Bytes.sub bs i n);
          chunks (i + n))
      in
      chunks 0;
      put_byte buf 0xff)

  exception Negative_tag

  let rec put_data buf = function
    | Uplc_ast.I z -> put_int buf z
    | Uplc_ast.B bs -> put_bytes buf bs
    | Uplc_ast.DataList ds -> put_data_list buf ds
    | Uplc_ast.Map pairs ->
        put_uint_header buf 5 (Z.of_int (List.length pairs));
        List.iter
          (fun (k, v) ->
            put_data buf k;
            put_data buf v)
          pairs
    | Uplc_ast.Constr (tag, fields) ->
        if Z.sign tag < 0 then raise Negative_tag
        else (
          if Z.leq tag (Z.of_int 6) then
            put_uint_header buf 6 (Z.add tag (Z.of_int 121))
          else if Z.leq tag (Z.of_int 127) then
            put_uint_header buf 6
              (Z.add (Z.of_int 1280) (Z.sub tag (Z.of_int 7)))
          else (
            put_uint_header buf 6 (Z.of_int 102);
            put_uint_header buf 4 (Z.of_int 2);
            put_uint_header buf 0 tag);
          put_data_list buf fields)

  and put_data_list buf ds =
    match ds with
    | [] -> put_uint_header buf 4 Z.zero
    | _ ->
        put_byte buf 0x9f;
        List.iter (put_data buf) ds;
        put_byte buf 0xff

  let serialise d =
    let buf = Buffer.create 64 in
    try
      put_data buf d;
      Ok (VConst (Uplc_ast.ByteString (Buffer.to_bytes buf)))
    with Negative_tag ->
      Error (Step_fail "serialiseData: negative constructor tag")
end

let reduce_builtin (b : Uplc_ast.default_fun) (args : value list) :
    (value, step_err) result =
  match (b, args) with
  | Uplc_ast.EqualsInteger, [ a; c ] -> (
      match (as_integer a, as_integer c) with
      | Some x, Some y -> Ok (VConst (Uplc_ast.Bool (Z.equal x y)))
      | _ -> Error (Step_fail "equalsInteger: non-integer args"))
  | Uplc_ast.LessThanInteger, [ a; c ] -> (
      match (as_integer a, as_integer c) with
      | Some x, Some y -> Ok (VConst (Uplc_ast.Bool (Z.lt x y)))
      | _ -> Error (Step_fail "lessThanInteger: non-integer args"))
  | Uplc_ast.LessThanEqualsInteger, [ a; c ] -> (
      match (as_integer a, as_integer c) with
      | Some x, Some y -> Ok (VConst (Uplc_ast.Bool (Z.leq x y)))
      | _ -> Error (Step_fail "lessThanEqualsInteger: non-integer args"))
  | Uplc_ast.AddInteger, [ a; c ] -> (
      match (as_integer a, as_integer c) with
      | Some x, Some y -> Ok (VConst (Uplc_ast.Integer (Z.add x y)))
      | _ -> Error (Step_fail "addInteger: non-integer args"))
  | Uplc_ast.SubtractInteger, [ a; c ] -> (
      match (as_integer a, as_integer c) with
      | Some x, Some y -> Ok (VConst (Uplc_ast.Integer (Z.sub x y)))
      | _ -> Error (Step_fail "subtractInteger: non-integer args"))
  | Uplc_ast.MultiplyInteger, [ a; c ] -> (
      match (as_integer a, as_integer c) with
      | Some x, Some y -> Ok (VConst (Uplc_ast.Integer (Z.mul x y)))
      | _ -> Error (Step_fail "multiplyInteger: non-integer args"))
  | Uplc_ast.IfThenElse, [ cond; th; el ] -> (
      match as_bool cond with
      | Some true -> Ok th
      | Some false -> Ok el
      | None -> Error (Step_fail "ifThenElse: non-bool condition"))
  (* DEF-027: deterministic list branch selection (empty vs non-empty). *)
  | Uplc_ast.ChooseList, [ xs; if_nil; if_cons ] -> (
      match as_const_list xs with
      | Some (_, []) -> Ok if_nil
      | Some (_, _) -> Ok if_cons
      | None -> Error (Step_fail "chooseList: non-list arg"))
  | Uplc_ast.NullList, [ xs ] -> (
      match as_const_list xs with
      | Some (_, []) -> Ok (VConst (Uplc_ast.Bool true))
      | Some (_, _) -> Ok (VConst (Uplc_ast.Bool false))
      | None -> Error (Step_fail "nullList: non-list arg"))
  | Uplc_ast.HeadList, [ xs ] -> (
      match as_const_list xs with
      | Some (_, []) -> Error (Step_fail "headList: empty list")
      | Some (_, h :: _) -> Ok (VConst h)
      | None -> Error (Step_fail "headList: non-list arg"))
  | Uplc_ast.TailList, [ xs ] -> (
      match as_const_list xs with
      | Some (_, []) -> Error (Step_fail "tailList: empty list")
      | Some (ty, _ :: t) -> Ok (VConst (Uplc_ast.List (ty, t)))
      | None -> Error (Step_fail "tailList: non-list arg"))
  (* PV11 / CIP-132: drop the first [n] elements; a short list
     yields [] — never a failure — while a non-positive count returns
     the list unchanged. The result shares
     the physical tail cells of the input, exactly like [tailList], so
     the reuse instrument observes the same sharing. The count loop is
     iterative: counts are unbounded integers (probed up to 10^12) and
     must not consume stack. *)
  | Uplc_ast.DropList, [ n_v; xs_v ] -> (
      match (as_integer n_v, as_const_list xs_v) with
      | Some z, Some (ty, items) ->
          let k = ref z in
          let tail = ref items in
          let running = ref true in
          while !running do
            if Z.sign !k <= 0 then running := false
            else
              match !tail with
              | [] -> running := false
              | _ :: t ->
                  tail := t;
                  k := Z.pred !k
          done;
          Ok (VConst (Uplc_ast.List (ty, !tail)))
      | None, _ -> Error (Step_fail "dropList: non-integer count")
      | _, None -> Error (Step_fail "dropList: non-list arg"))
  | Uplc_ast.MkCons, [ h; t ] -> (
      match (h, as_const_list t) with
      | VConst hc, Some (ty, xs) ->
          if constant_matches_type ty hc then
            Ok (VConst (Uplc_ast.List (ty, hc :: xs)))
          else
            Error
              (Step_fail
                 "mkCons: element type does not match list element type")
      | _ -> Error (Step_fail "mkCons: head not const or tail not list"))
  | Uplc_ast.MkNilData, [ VConst Uplc_ast.Unit ] ->
      Ok (VConst (Uplc_ast.List (Uplc_ast.TyData, [])))
  | Uplc_ast.MkNilData, _ -> Error (Step_fail "mkNilData: expected unit")
  | Uplc_ast.IData, [ VConst (Uplc_ast.Integer z) ] ->
      Ok (VConst (Uplc_ast.Data (Uplc_ast.I z)))
  | Uplc_ast.IData, _ -> Error (Step_fail "iData: expected integer")
  | Uplc_ast.UnIData, [ VConst (Uplc_ast.Data (Uplc_ast.I z)) ] ->
      Ok (VConst (Uplc_ast.Integer z))
  | Uplc_ast.UnIData, _ -> Error (Step_fail "unIData: expected I Data")
  (* DEF-008: BData/UnBData so multicol B-key row residuals are CEK-observable. *)
  | Uplc_ast.BData, [ VConst (Uplc_ast.ByteString bs) ] ->
      Ok (VConst (Uplc_ast.Data (Uplc_ast.B bs)))
  (* W6-001/003: byte and Data equality for SC address/signer residual walks. *)
  (* W10-D004: the hashlock residuals need a real digest here, or every FC06
     program evaluates to Unsupported and its semantics cannot be observed.
     Digests go through the installed [Crypto_provider] (digestif
     natively, digestif C inside [cabol_crypto.wasm] in the browser);
     no hand-rolled cryptography. Keccak-256 is the pre-SHA3 padding
     variant and differs from sha3_256. *)
  | Uplc_ast.Sha2_256, [ a ] -> (
      match as_bytestring a with
      | Some x ->
          Ok
            (VConst
               (Uplc_ast.ByteString ((Crypto_provider.current ()).sha2_256 x)))
      | _ -> Error (Step_fail "sha2_256: non-bytestring arg"))
  | Uplc_ast.Sha3_256, [ a ] -> (
      match as_bytestring a with
      | Some x ->
          Ok
            (VConst
               (Uplc_ast.ByteString ((Crypto_provider.current ()).sha3_256 x)))
      | _ -> Error (Step_fail "sha3_256: non-bytestring arg"))
  | Uplc_ast.Keccak_256, [ a ] -> (
      match as_bytestring a with
      | Some x ->
          Ok
            (VConst
               (Uplc_ast.ByteString
                  ((Crypto_provider.current ()).keccak_256 x)))
      | _ -> Error (Step_fail "keccak_256: non-bytestring arg"))
  | Uplc_ast.Blake2b_256, [ a ] -> (
      match as_bytestring a with
      | Some x ->
          Ok
            (VConst
               (Uplc_ast.ByteString
                  ((Crypto_provider.current ()).blake2b_256 x)))
      | _ -> Error (Step_fail "blake2b_256: non-bytestring arg"))
  | Uplc_ast.Blake2b_224, [ a ] -> (
      match as_bytestring a with
      | Some x ->
          Ok
            (VConst
               (Uplc_ast.ByteString
                  ((Crypto_provider.current ()).blake2b_224 x)))
      | _ -> Error (Step_fail "blake2b_224: non-bytestring arg"))
  | Uplc_ast.Ripemd_160, [ a ] -> (
      match as_bytestring a with
      | Some x ->
          Ok
            (VConst
               (Uplc_ast.ByteString
                  ((Crypto_provider.current ()).ripemd_160 x)))
      | _ -> Error (Step_fail "ripemd_160: non-bytestring arg"))
  | Uplc_ast.VerifyEd25519Signature, [ pk; m; sig_ ] -> (
      match (as_bytestring pk, as_bytestring m, as_bytestring sig_) with
      | Some pk, Some m, Some sig_ ->
          if Bytes.length pk <> 32 then
            Error (Step_fail "Ed25519 public key must be 32 bytes")
          else if Bytes.length sig_ <> 64 then
            Error (Step_fail "Ed25519 signature must be 64 bytes")
          else
            bool_value
              ((Crypto_provider.current ()).verify_ed25519 ~pk ~msg:m
                 ~signature:sig_)
      | _ -> Error (Step_fail "verifyEd25519Signature: non-bytestring args"))
  | Uplc_ast.VerifyEcdsaSecp256k1Signature, [ pk; m; sig_ ] -> (
      match (as_bytestring pk, as_bytestring m, as_bytestring sig_) with
      | Some pk, Some m, Some sig_ -> (
          match (try ecdsa_verify pk m sig_ with _ -> Error "Invalid ECDSA signature") with
          | Ok b -> bool_value b
          | Error msg -> Error (Step_fail msg))
      | _ ->
          Error (Step_fail "verifyEcdsaSecp256k1Signature: non-bytestring args"))
  | Uplc_ast.VerifySchnorrSecp256k1Signature, [ pk; m; sig_ ] -> (
      match (as_bytestring pk, as_bytestring m, as_bytestring sig_) with
      | Some pk, Some m, Some sig_ -> (
          match schnorr_verify pk m sig_ with
          | Ok b -> bool_value b
          | Error msg -> Error (Step_fail msg))
      | _ ->
          Error (Step_fail "verifySchnorrSecp256k1Signature: non-bytestring args"))
  | Uplc_ast.EqualsByteString, [ a; c ] -> (
      match (a, c) with
      | VConst (Uplc_ast.ByteString x), VConst (Uplc_ast.ByteString y) ->
          Ok (VConst (Uplc_ast.Bool (Bytes.equal x y)))
      | _ -> Error (Step_fail "equalsByteString: non-bytestring args"))
  | Uplc_ast.EqualsData, [ a; c ] -> (
      match (a, c) with
      | VConst (Uplc_ast.Data x), VConst (Uplc_ast.Data y) ->
          Ok (VConst (Uplc_ast.Bool (x = y)))
      | _ -> Error (Step_fail "equalsData: non-Data args"))
  | Uplc_ast.BData, _ -> Error (Step_fail "bData: expected bytestring")
  | Uplc_ast.UnBData, [ VConst (Uplc_ast.Data (Uplc_ast.B bs)) ] ->
      Ok (VConst (Uplc_ast.ByteString bs))
  | Uplc_ast.UnBData, _ -> Error (Step_fail "unBData: expected B Data")  (* Tier-12: UnListData unwraps DataList into a walkable List Data (outputs
     residual / A1 FOR EACH). ListData is the inverse for residual builders. *)
  | Uplc_ast.UnListData, [ VConst (Uplc_ast.Data (Uplc_ast.DataList ds)) ] ->
      let consts = List.map (fun d -> Uplc_ast.Data d) ds in
      Ok (VConst (Uplc_ast.List (Uplc_ast.TyData, consts)))
  | Uplc_ast.UnListData, _ ->
      Error (Step_fail "unListData: expected Data (DataList _)")
  | Uplc_ast.ListData, [ VConst (Uplc_ast.List (Uplc_ast.TyData, xs)) ] ->
      let rec to_data acc = function
        | [] -> Ok (List.rev acc)
        | Uplc_ast.Data d :: rest -> to_data (d :: acc) rest
        | _ -> Error (Step_fail "listData: list elements not all Data")
      in
      (match to_data [] xs with
      | Error e -> Error e
      | Ok ds -> Ok (VConst (Uplc_ast.Data (Uplc_ast.DataList ds))))
  | Uplc_ast.ListData, _ ->
      Error (Step_fail "listData: expected List Data")
  (* DEF-002: UnMapData / MapData for Plutus-shaped Value residuals. *)
  | Uplc_ast.UnMapData, [ VConst (Uplc_ast.Data (Uplc_ast.Map pairs)) ] ->
      let pair_consts =
        List.map
          (fun (k, v) ->
            Uplc_ast.Pair
              (Uplc_ast.TyData, Uplc_ast.TyData, Uplc_ast.Data k, Uplc_ast.Data v))
          pairs
      in
      Ok
        (VConst
           (Uplc_ast.List
              (Uplc_ast.TyPair (Uplc_ast.TyData, Uplc_ast.TyData), pair_consts)))
  | Uplc_ast.UnMapData, _ ->
      Error (Step_fail "unMapData: expected Data (Map _)")
  | Uplc_ast.MapData, [ VConst (Uplc_ast.List (Uplc_ast.TyPair (TyData, TyData), xs)) ]
    ->
      let rec to_pairs acc = function
        | [] -> Ok (List.rev acc)
        | Uplc_ast.Pair (_, _, Uplc_ast.Data k, Uplc_ast.Data v) :: rest ->
            to_pairs ((k, v) :: acc) rest
        | _ -> Error (Step_fail "mapData: expected list of Data pairs")
      in
      (match to_pairs [] xs with
      | Error e -> Error e
      | Ok pairs -> Ok (VConst (Uplc_ast.Data (Uplc_ast.Map pairs))))
  | Uplc_ast.MapData, _ ->
      Error (Step_fail "mapData: expected List (Pair Data Data)")
  | Uplc_ast.ConstrData, [ tag_v; fields_v ] -> (
      match (as_integer tag_v, as_const_list fields_v) with
      | Some tag, Some (Uplc_ast.TyData, xs) ->
          let rec to_data acc = function
            | [] -> Ok (List.rev acc)
            | Uplc_ast.Data d :: rest -> to_data (d :: acc) rest
            | _ -> Error (Step_fail "constrData: field list not all Data")
          in
          if Z.sign tag < 0 || Z.gt tag uint64_max then
            Error
              (Step_fail "constrData: constructor tag too large or negative")
          else
            (match to_data [] xs with
            | Error e -> Error e
            | Ok fields ->
                Ok (VConst (Uplc_ast.Data (Uplc_ast.Constr (tag, fields)))))
      | Some _, Some _ ->
          Error (Step_fail "constrData: expected list of Data")
      | _ -> Error (Step_fail "constrData: expected integer tag and list"))
  | Uplc_ast.UnConstrData, [ VConst (Uplc_ast.Data (Uplc_ast.Constr (tag, fields))) ]
    ->
      (* Pair Integer (List Data) as constant Pair *)
      let field_consts =
        List.map (fun d -> Uplc_ast.Data d) fields
      in
      Ok
        (VConst
           (Uplc_ast.Pair
              ( Uplc_ast.TyInteger,
                Uplc_ast.TyList Uplc_ast.TyData,
                Uplc_ast.Integer tag,
                Uplc_ast.List (Uplc_ast.TyData, field_consts) )))
  | Uplc_ast.UnConstrData, _ ->
      Error (Step_fail "unConstrData: expected Constr Data")
  (* The PV11 Value type is distinct from Data. As in PlutusCore.Value,
     reject noncanonical encodings rather than sorting, coalescing,
     dropping zeroes, or treating a malformed entry as a miss. *)
  | Uplc_ast.UnValueData, [ VConst (Uplc_ast.Data d) ] ->
      let exception Invalid of string in
      let fail msg = raise (Invalid msg) in
      let limit = Z.shift_left Z.one 127 in
      let ordered label decode entries =
        let rec loop prev acc = function
          | [] -> List.rev acc
          | (key, value) :: rest ->
              let k = match key with
                | Uplc_ast.B b when Bytes.length b <= 32 -> b
                | Uplc_ast.B _ -> fail (label ^ " exceeds 32 bytes")
                | _ -> fail (label ^ " must be a byte string")
              in
              if Option.fold ~none:false ~some:(fun p -> Bytes.compare p k >= 0) prev
              then fail ("non-canonical (" ^ label ^ "s not strictly ascending)");
              loop (Some k) ((k, decode value) :: acc) rest
        in loop None [] entries
      in
      let quantity = function
        | Uplc_ast.I n ->
            if Z.lt n (Z.neg limit) || Z.geq n limit then
              fail "quantity out of range [-2^127, 2^127-1]";
            if Z.equal n Z.zero then fail "non-canonical (zero quantity)";
            n
        | _ -> fail "quantity must be an integer"
      in
      let tokens = function
        | Uplc_ast.Map [] -> fail "non-canonical (empty inner map)"
        | Uplc_ast.Map xs -> ordered "token name" quantity xs
        | _ -> fail "inner value must be a Map"
      in
      (try match d with
       | Uplc_ast.Map xs -> Ok (VValue (ordered "currency symbol" tokens xs))
       | _ -> fail "expected a Map"
       with Invalid msg -> Error (Step_fail ("unValueData: " ^ msg)))
  | Uplc_ast.UnValueData, _ ->
      Error (Step_fail "unValueData: expected Data argument")
  | Uplc_ast.LookupCoin, [ VConst (Uplc_ast.ByteString currency);
                           VConst (Uplc_ast.ByteString token); VValue xs ] ->
      let found = Option.bind (List.assoc_opt currency xs) (List.assoc_opt token) in
      Ok (VConst (Uplc_ast.Integer (Option.value ~default:Z.zero found)))
  | Uplc_ast.LookupCoin, _ ->
      Error (Step_fail "lookupCoin: expected two bytestrings and a Value")
  | Uplc_ast.FstPair, [ VConst (Uplc_ast.Pair (_, _, a, _)) ] ->
      Ok (VConst a)
  | Uplc_ast.FstPair, _ -> Error (Step_fail "fstPair: expected pair")
  | Uplc_ast.SndPair, [ VConst (Uplc_ast.Pair (_, _, _, b)) ] ->
      Ok (VConst b)
  | Uplc_ast.SndPair, _ -> Error (Step_fail "sndPair: expected pair")
  (* ---- Integer division family: UPLC follows Haskell's pairs —
     divide/mod are FLOOR and sign-of-DIVISOR (PlutusTx.Builtins.Internal:
     divideInteger = coerce (div @Integer), modInteger = coerce (mod)),
     quotient/rem are truncate-toward-zero and sign-of-DIVIDEND. zarith
     has fdiv (floor) and div/rem (truncate), but no sign-of-divisor
     mod — [haskell_mod] derives it from [rem]. ---- *)
  | Uplc_ast.DivideInteger, [ a; c ] -> (
      match (as_integer a, as_integer c) with
      | Some x, Some y -> uplc_div "divideInteger" Z.fdiv x y
      | _ -> Error (Step_fail "divideInteger: non-integer args"))
  | Uplc_ast.QuotientInteger, [ a; c ] -> (
      match (as_integer a, as_integer c) with
      | Some x, Some y -> uplc_div "quotientInteger" Z.div x y
      | _ -> Error (Step_fail "quotientInteger: non-integer args"))
  | Uplc_ast.RemainderInteger, [ a; c ] -> (
      match (as_integer a, as_integer c) with
      | Some x, Some y -> uplc_div "remainderInteger" Z.rem x y
      | _ -> Error (Step_fail "remainderInteger: non-integer args"))
  | Uplc_ast.ModInteger, [ a; c ] -> (
      match (as_integer a, as_integer c) with
      | Some x, Some y ->
          uplc_div "modInteger"
            (fun x y ->
              let r = Z.rem x y in
              if Z.sign r = 0 || Z.sign r = Z.sign y then r else Z.add r y)
            x y
      | _ -> Error (Step_fail "modInteger: non-integer args"))
  (* ---- ByteString structural family ---- *)
  | Uplc_ast.AppendByteString, [ a; c ] -> (
      match (as_bytestring a, as_bytestring c) with
      | Some xs, Some ys -> Ok (VConst (Uplc_ast.ByteString (Bytes.cat xs ys)))
      | _ -> Error (Step_fail "appendByteString: non-bytestring args"))
  | Uplc_ast.ConsByteString, [ a; c ] -> (
      match (as_integer a, as_bytestring c) with
      | Some n, Some ys -> (
          match word8_of_zint n with
          | Some byte ->
              Ok
                (VConst
                   (Uplc_ast.ByteString (Bytes.cat (Bytes.make 1 byte) ys)))
          | None ->
              Error (Step_fail "consByteString: byte must be in range 0..255"))
      | _ -> Error (Step_fail "consByteString: expected integer and bytestring"))
  | Uplc_ast.LengthOfByteString, [ a ] -> (
      match as_bytestring a with
      | Some xs ->
          Ok (VConst (Uplc_ast.Integer (Z.of_int (Bytes.length xs))))
      | _ -> Error (Step_fail "lengthOfByteString: non-bytestring arg"))
  | Uplc_ast.IndexByteString, [ a; c ] -> (
      match (as_bytestring a, as_integer c) with
      | Some xs, Some i
        when Z.sign i >= 0 && Z.lt i (Z.of_int (Bytes.length xs)) ->
          let index = Z.to_int i in
          Ok
            (VConst
               (Uplc_ast.Integer (Z.of_int (Char.code (Bytes.get xs index)))))
      | Some _, Some i when Z.sign i >= 0 ->
          Error (Step_fail "indexByteString: index out of bounds")
      | _ -> Error (Step_fail "indexByteString: expected bytestring and index"))
  | Uplc_ast.SliceByteString, [ a; c; d ] -> (
      match (as_integer a, as_integer c, as_bytestring d) with
      | Some from, Some len, Some xs ->
          if not (fits_signed_int64 from) then
            Error (Step_fail "sliceByteString: start outside signed 64-bit range")
          else if not (fits_signed_int64 len) then
            Error (Step_fail "sliceByteString: length outside signed 64-bit range")
          else
            let from = clamp_nonnegative_to_length from (Bytes.length xs) in
            let available = Bytes.length xs - from in
            let taken = clamp_nonnegative_to_length len available in
            Ok
              (VConst
                 (Uplc_ast.ByteString (Bytes.sub xs from taken)))
      | _ ->
          Error (Step_fail "sliceByteString: expected start, length and bytestring"))
  | Uplc_ast.LessThanByteString, [ a; c ] -> (
      match (as_bytestring a, as_bytestring c) with
      | Some xs, Some ys ->
          Ok (VConst (Uplc_ast.Bool (Bytes.compare xs ys < 0)))
      | _ -> Error (Step_fail "lessThanByteString: non-bytestring args"))
  | Uplc_ast.LessThanEqualsByteString, [ a; c ] -> (
      match (as_bytestring a, as_bytestring c) with
      | Some xs, Some ys ->
          Ok (VConst (Uplc_ast.Bool (Bytes.compare xs ys <= 0)))
      | _ -> Error (Step_fail "lessThanEqualsByteString: non-bytestring args"))
  (* ---- Bitwise family (bytestring = big-endian integer, bit 0 = LSB of
     the last byte; and/or/xor take a fill/rounding Bool first; AND pads
     with 0xff so a missing byte behaves as all-ones, OR/XOR with 0x00) ---- *)
  | Uplc_ast.AndByteString, [ fill; xs; ys ] -> (
      match (as_bool fill, as_bytestring xs, as_bytestring ys) with
      | Some fr, Some x, Some y ->
          Ok (bs_bitwise ~fill_right:fr ~pad:0xff (land) x y)
      | _ -> Error (Step_fail "andByteString: expected bool and bytestrings"))
  | Uplc_ast.OrByteString, [ fill; xs; ys ] -> (
      match (as_bool fill, as_bytestring xs, as_bytestring ys) with
      | Some fr, Some x, Some y ->
          Ok (bs_bitwise ~fill_right:fr ~pad:0x00 (lor) x y)
      | _ -> Error (Step_fail "orByteString: expected bool and bytestrings"))
  | Uplc_ast.XorByteString, [ fill; xs; ys ] -> (
      match (as_bool fill, as_bytestring xs, as_bytestring ys) with
      | Some fr, Some x, Some y ->
          Ok (bs_bitwise ~fill_right:fr ~pad:0x00 (lxor) x y)
      | _ -> Error (Step_fail "xorByteString: expected bool and bytestrings"))
  | Uplc_ast.ComplementByteString, [ a ] -> (
      match as_bytestring a with
      | Some xs ->
          Ok
            (VConst
               (Uplc_ast.ByteString
                  (Bytes.map (fun c -> Char.chr (lnot (Char.code c) land 0xff)) xs)))
      | _ -> Error (Step_fail "complementByteString: non-bytestring arg"))
  | Uplc_ast.ShiftByteString, [ a; c ] -> (
      match (as_bytestring a, as_integer c) with
      | Some xs, Some k ->
          if fits_signed_int64 k then Ok (bs_shift xs k)
          else
            Error
              (Step_fail
                 "shiftByteString: shift amount does not fit in a 64-bit \
                  integer")
      | _ -> Error (Step_fail "shiftByteString: expected bytestring and integer"))
  | Uplc_ast.RotateByteString, [ a; c ] -> (
      match (as_bytestring a, as_integer c) with
      | Some xs, Some k ->
          if fits_signed_int64 k then Ok (bs_rotate xs k)
          else
            Error
              (Step_fail
                 "rotateByteString: rotation amount does not fit in a \
                  64-bit integer")
      | _ ->
          Error (Step_fail "rotateByteString: expected bytestring and integer"))
  | Uplc_ast.TestBitByteString, [ a; c ] -> (
      match (as_bytestring a, as_integer c) with
      | Some xs, Some i when Z.sign i >= 0 ->
          (* Plutus readBit FAILS on out-of-range indices (negative or
             beyond 8 × length) — it does not read absent bits as 0. *)
          if Z.geq i (Z.of_int (8 * Bytes.length xs)) then
            Error (Step_fail "testBitByteString: index out of range")
          else Ok (VConst (Uplc_ast.Bool (bs_test_bit xs (Z.to_int i))))
      | Some _, Some _ ->
          Error (Step_fail "testBitByteString: negative bit index")
      | _ ->
          Error (Step_fail "testBitByteString: expected bytestring and index"))
  | Uplc_ast.WriteBitByteString, [ a; c; d ] ->
      (* Plutus [writeBits] takes a [List Integer] of indices (the CIR
         lowering builds that native list elementwise); every index is
         bounds-checked and an out-of-range index fails the whole
         builtin, matching [pluc]. Setting one flag at several indices
         commutes, so fold order is unobservable. *)
      (
      match (as_bytestring a, c, as_bool d) with
      | Some xs, VConst (Uplc_ast.List (Uplc_ast.TyInteger, items)), Some set ->
          let limit = Z.of_int (8 * Bytes.length xs) in
          let rec set_all acc = function
            | [] -> Ok (VConst (Uplc_ast.ByteString acc))
            | Uplc_ast.Integer i :: rest ->
                if Z.sign i < 0 || Z.geq i limit then
                  Error
                    (Step_fail "writeBitByteString: index beyond bytestring")
                else (
                  match bs_set_bit (Bytes.copy acc) (Z.to_int i) set with
                  | Ok (VConst (Uplc_ast.ByteString acc')) ->
                      set_all acc' rest
                  | Ok _ ->
                      Error (Step_fail "writeBitByteString: internal copy")
                  | Error e -> Error e)
            | _ ->
                Error
                  (Step_fail "writeBitByteString: index list must hold integers")
          in
          set_all (Bytes.copy xs) items
      | _ ->
          Error
            (Step_fail
               "writeBitByteString: expected bytestring, list of indices and bool"))
  | Uplc_ast.ReplicateByte, [ a; c ] -> (
      match (as_integer a, as_integer c) with
      | Some n, Some b ->
          if Z.sign n < 0 then Error (Step_fail "replicateByte: negative count")
          else if Z.gt n max_bytestring_output then
            Error (Step_fail "replicateByte: count exceeds 8192-byte limit")
          else (
            match word8_of_zint b with
            | None ->
                Error (Step_fail "replicateByte: byte must be in range 0..255")
            | Some byte ->
                let count = Z.to_int n in
                Ok
                  (VConst
                     (Uplc_ast.ByteString (Bytes.make count byte))))
      | _ -> Error (Step_fail "replicateByte: expected two integers"))
  | Uplc_ast.IntegerToByteString, [ a; c; d ] -> (
      match (as_bool a, as_integer c, as_integer d) with
      | Some big_endian, Some width, Some v ->
          integer_to_bytestring ~big_endian ~width v
      | _ ->
          Error
            (Step_fail
               "integerToByteString: expected bool, width and value integers"))
  | Uplc_ast.ByteStringToInteger, [ a; c ] -> (
      match (as_bool a, as_bytestring c) with
      | Some big_endian, Some xs -> bytestring_to_integer ~big_endian xs
      | _ -> Error (Step_fail "byteStringToInteger: expected bool and bytestring"))
  (* ---- Chang-era population-count, bit-search, modular exponentiation ---- *)
  | Uplc_ast.CountSetBits, [ a ] -> (
      match as_bytestring a with
      | Some xs ->
          let n = ref 0 in
          Bytes.iter
            (fun c ->
              let v = ref (Char.code c) in
              while !v <> 0 do
                n := !n + (!v land 1);
                v := !v lsr 1
              done)
            xs;
          Ok (VConst (Uplc_ast.Integer (Z.of_int !n)))
      | _ -> Error (Step_fail "countSetBits: non-bytestring arg"))
  | Uplc_ast.FindFirstSetBit, [ a ] -> (
      match as_bytestring a with
      | Some xs ->
          let total = 8 * Bytes.length xs in
          let rec go i =
            if i >= total then Z.minus_one
            else if bs_test_bit xs i then Z.of_int i
            else go (i + 1)
          in
          Ok (VConst (Uplc_ast.Integer (go 0)))
      | _ -> Error (Step_fail "findFirstSetBit: non-bytestring arg"))
  | Uplc_ast.ExpModInteger, [ a; c; d ] -> (
      match (as_integer a, as_integer c, as_integer d) with
      | Some base, Some exp, Some m ->
          if Z.sign m <= 0 then
            Error (Step_fail "expModInteger: non-positive modulus")
          else if Z.sign exp < 0 then (
            (* Negative exponent: modular inverse power, mirroring the
               ledger ([2^-1 mod 5 = 3]). Fails when the base is not
               invertible modulo [m]. *)
            match (try Some (Z.invert base m) with _ -> None) with
            | None ->
                Error (Step_fail "expModInteger: base not invertible")
            | Some inv ->
                Ok
                  (VConst
                     (Uplc_ast.Integer
                        (Z.powm inv (Z.neg exp) m))))
          else Ok (VConst (Uplc_ast.Integer (Z.powm base exp m)))
      | _ ->
          Error (Step_fail "expModInteger: expected three integers"))
  (* ---- BLS12-381 (Wave 2 Part B; native [bls12-381]/blst via
     [Crypto_provider], blst inside [cabol_crypto.wasm] in the browser).
     Argument orders are UPLC's, probed against [pluc]:
     [scalarMul(scalar, point)], [hashToGroup(msg, dst)] with the DST
     capped at 255 bytes, [millerLoop(g1, g2)], [finalVerify] comparing
     after final exponentiation. Scalars wrap modulo the group order
     ([Fr.of_z] reduces natively; the Wasm provider reduces via
     [Crypto_provider.scalar_to_be32]), matching [pluc] on 0,
     negatives, r and > r. Provider failures become [Step_fail],
     never uncaught. Points are canonical compressed bytes. ---- *)
  | Uplc_ast.Bls12_381_G1_add, [ a; c ] -> (
      match (as_bls_g1 a, as_bls_g1 c) with
      | Some x, Some y ->
          bls_wrap (fun b -> VBlsG1 b) "bls12_381_G1_add: library failure"
            (bls_try (fun () -> (Crypto_provider.current ()).bls_g1_add x y))
      | _ -> Error (Step_fail "bls12_381_G1_add: non-G1 args"))
  | Uplc_ast.Bls12_381_G1_neg, [ a ] -> (
      match as_bls_g1 a with
      | Some x ->
          bls_wrap (fun b -> VBlsG1 b) "bls12_381_G1_neg: library failure"
            (bls_try (fun () -> (Crypto_provider.current ()).bls_g1_neg x))
      | _ -> Error (Step_fail "bls12_381_G1_neg: non-G1 arg"))
  | Uplc_ast.Bls12_381_G1_scalarMul, [ a; c ] -> (
      match (as_integer a, as_bls_g1 c) with
      | Some n, Some x ->
          bls_wrap (fun b -> VBlsG1 b)
            "bls12_381_G1_scalarMul: library failure"
            (bls_try
               (fun () -> (Crypto_provider.current ()).bls_g1_scalar_mul n x))
      | _ ->
          Error (Step_fail "bls12_381_G1_scalarMul: expected integer and G1"))
  | Uplc_ast.Bls12_381_G1_equal, [ a; c ] -> (
      match (as_bls_g1 a, as_bls_g1 c) with
      | Some x, Some y -> (
          match
            bls_try (fun () -> (Crypto_provider.current ()).bls_g1_equal x y)
          with
          | Ok b -> bool_value b
          | Error _ ->
              Error (Step_fail "bls12_381_G1_equal: library failure"))
      | _ -> Error (Step_fail "bls12_381_G1_equal: non-G1 args"))
  | Uplc_ast.Bls12_381_G1_hashToGroup, [ a; c ] -> (
      match (as_bytestring a, as_bytestring c) with
      | Some msg, Some dst ->
          if Bytes.length dst > 255 then
            Error (Step_fail "bls12_381_G1_hashToGroup: DST too long (max 255 bytes)")
          else
            bls_wrap (fun b -> VBlsG1 b)
              "bls12_381_G1_hashToGroup: library failure"
              (bls_try
                 (fun () ->
                   (Crypto_provider.current ()).bls_g1_hash_to_group msg dst))
      | _ ->
          Error (Step_fail "bls12_381_G1_hashToGroup: non-bytestring args"))
  | Uplc_ast.Bls12_381_G1_compress, [ a ] -> (
      match as_bls_g1 a with
      | Some x -> (
          match
            bls_try (fun () -> (Crypto_provider.current ()).bls_g1_canonical x)
          with
          | Ok b -> bytes_value b
          | Error _ ->
              Error (Step_fail "bls12_381_G1_compress: library failure"))
      | _ -> Error (Step_fail "bls12_381_G1_compress: non-G1 arg"))
  | Uplc_ast.Bls12_381_G1_uncompress, [ a ] -> (
      match as_bytestring a with
      | Some x ->
          if Bytes.length x <> 48 then
            Error (Step_fail "bls12_381_G1_uncompress: Invalid compressed G1 size")
          else
            (match
               bls_try
                 (fun () -> (Crypto_provider.current ()).bls_g1_canonical x)
             with
             | Ok b -> Ok (VBlsG1 b)
             | Error _ ->
                 Error
                   (Step_fail
                      "bls12_381_G1_uncompress: Failed to uncompress G1 point"))
      | _ -> Error (Step_fail "bls12_381_G1_uncompress: non-bytestring arg"))
  | Uplc_ast.Bls12_381_G2_add, [ a; c ] -> (
      match (as_bls_g2 a, as_bls_g2 c) with
      | Some x, Some y ->
          bls_wrap (fun b -> VBlsG2 b) "bls12_381_G2_add: library failure"
            (bls_try (fun () -> (Crypto_provider.current ()).bls_g2_add x y))
      | _ -> Error (Step_fail "bls12_381_G2_add: non-G2 args"))
  | Uplc_ast.Bls12_381_G2_neg, [ a ] -> (
      match as_bls_g2 a with
      | Some x ->
          bls_wrap (fun b -> VBlsG2 b) "bls12_381_G2_neg: library failure"
            (bls_try (fun () -> (Crypto_provider.current ()).bls_g2_neg x))
      | _ -> Error (Step_fail "bls12_381_G2_neg: non-G2 arg"))
  | Uplc_ast.Bls12_381_G2_scalarMul, [ a; c ] -> (
      match (as_integer a, as_bls_g2 c) with
      | Some n, Some x ->
          bls_wrap (fun b -> VBlsG2 b)
            "bls12_381_G2_scalarMul: library failure"
            (bls_try
               (fun () -> (Crypto_provider.current ()).bls_g2_scalar_mul n x))
      | _ ->
          Error (Step_fail "bls12_381_G2_scalarMul: expected integer and G2"))
  | Uplc_ast.Bls12_381_G2_equal, [ a; c ] -> (
      match (as_bls_g2 a, as_bls_g2 c) with
      | Some x, Some y -> (
          match
            bls_try (fun () -> (Crypto_provider.current ()).bls_g2_equal x y)
          with
          | Ok b -> bool_value b
          | Error _ ->
              Error (Step_fail "bls12_381_G2_equal: library failure"))
      | _ -> Error (Step_fail "bls12_381_G2_equal: non-G2 args"))
  | Uplc_ast.Bls12_381_G2_hashToGroup, [ a; c ] -> (
      match (as_bytestring a, as_bytestring c) with
      | Some msg, Some dst ->
          if Bytes.length dst > 255 then
            Error (Step_fail "bls12_381_G2_hashToGroup: DST too long (max 255 bytes)")
          else
            bls_wrap (fun b -> VBlsG2 b)
              "bls12_381_G2_hashToGroup: library failure"
              (bls_try
                 (fun () ->
                   (Crypto_provider.current ()).bls_g2_hash_to_group msg dst))
      | _ ->
          Error (Step_fail "bls12_381_G2_hashToGroup: non-bytestring args"))
  | Uplc_ast.Bls12_381_G2_compress, [ a ] -> (
      match as_bls_g2 a with
      | Some x -> (
          match
            bls_try (fun () -> (Crypto_provider.current ()).bls_g2_canonical x)
          with
          | Ok b -> bytes_value b
          | Error _ ->
              Error (Step_fail "bls12_381_G2_compress: library failure"))
      | _ -> Error (Step_fail "bls12_381_G2_compress: non-G2 arg"))
  | Uplc_ast.Bls12_381_G2_uncompress, [ a ] -> (
      match as_bytestring a with
      | Some x ->
          if Bytes.length x <> 96 then
            Error (Step_fail "bls12_381_G2_uncompress: Invalid compressed G2 size")
          else
            (match
               bls_try
                 (fun () -> (Crypto_provider.current ()).bls_g2_canonical x)
             with
             | Ok b -> Ok (VBlsG2 b)
             | Error _ ->
                 Error
                   (Step_fail
                      "bls12_381_G2_uncompress: Failed to uncompress G2 point"))
      | _ -> Error (Step_fail "bls12_381_G2_uncompress: non-bytestring arg"))
  | Uplc_ast.Bls12_381_millerLoop, [ a; c ] -> (
      match (as_bls_g1 a, as_bls_g2 c) with
      | Some x, Some y ->
          bls_wrap (fun b -> VBlsMl b) "bls12_381_millerLoop: library failure"
            (bls_try
               (fun () -> (Crypto_provider.current ()).bls_miller_loop x y))
      | _ -> Error (Step_fail "bls12_381_millerLoop: expected G1 and G2"))
  | Uplc_ast.Bls12_381_mulMlResult, [ a; c ] -> (
      match (as_bls_ml a, as_bls_ml c) with
      | Some x, Some y ->
          bls_wrap (fun b -> VBlsMl b)
            "bls12_381_mulMlResult: library failure"
            (bls_try
               (fun () -> (Crypto_provider.current ()).bls_mul_ml_result x y))
      | _ -> Error (Step_fail "bls12_381_mulMlResult: non-MlResult args"))
  | Uplc_ast.Bls12_381_finalVerify, [ a; c ] -> (
      match (as_bls_ml a, as_bls_ml c) with
      | Some x, Some y -> (
          match
            bls_try (fun () -> (Crypto_provider.current ()).bls_final_verify x y)
          with
          | Ok b -> bool_value b
          | Error Crypto_provider.Zero_ml_result ->
              Error (Step_fail "bls12_381_finalVerify: zero MlResult")
          | Error _ ->
              Error (Step_fail "bls12_381_finalVerify: library failure"))
      | _ -> Error (Step_fail "bls12_381_finalVerify: non-MlResult args"))
  (* ---- String family. The AST stores UPLC strings as their UTF-8
     bytes (OCaml string), so encode is the identity and decode is
     validation + identity. ---- *)
  | Uplc_ast.AppendString, [ a; c ] -> (
      match (as_string a, as_string c) with
      | Some x, Some y -> Ok (VConst (Uplc_ast.String (x ^ y)))
      | _ -> Error (Step_fail "appendString: non-string args"))
  | Uplc_ast.EqualsString, [ a; c ] -> (
      match (as_string a, as_string c) with
      | Some x, Some y -> Ok (VConst (Uplc_ast.Bool (String.equal x y)))
      | _ -> Error (Step_fail "equalsString: non-string args"))
  | Uplc_ast.EncodeUtf8, [ a ] -> (
      match as_string a with
      | Some s -> Ok (VConst (Uplc_ast.ByteString (Bytes.of_string s)))
      | _ -> Error (Step_fail "encodeUtf8: non-string arg"))
  | Uplc_ast.DecodeUtf8, [ a ] -> (
      match as_bytestring a with
      | Some xs when valid_utf8 (Bytes.to_string xs) ->
          Ok (VConst (Uplc_ast.String (Bytes.to_string xs)))
      | Some _ -> Error (Step_fail "decodeUtf8: invalid UTF-8")
      | _ -> Error (Step_fail "decodeUtf8: non-bytestring arg"))
  (* ---- Unit / tracing ---- *)
  | Uplc_ast.ChooseUnit, [ u; a ] -> (
      match u with
      | VConst Uplc_ast.Unit -> Ok a
      | _ -> Error (Step_fail "chooseUnit: non-unit arg"))
  | Uplc_ast.Trace, [ msg; a ] -> (
      (* Traces are diagnostics; the reference evaluator drops them and
         yields the payload. No output is produced. The message must
         be a String constant (pluc: "Expected string constant"). *)
      match msg with
      | VConst (Uplc_ast.String _) -> Ok a
      | _ -> Error (Step_fail "trace: expected string message"))
  (* ---- Data constructors / selectors still missing above ---- *)
  | Uplc_ast.MkNilPairData, [ VConst Uplc_ast.Unit ] ->
      Ok (VConst (Uplc_ast.List (Uplc_ast.TyPair (Uplc_ast.TyData, Uplc_ast.TyData), [])))
  | Uplc_ast.MkNilPairData, _ ->
      Error (Step_fail "mkNilPairData: expected unit")
  | Uplc_ast.MkPairData, [ VConst (Uplc_ast.Data k); VConst (Uplc_ast.Data v) ] ->
      Ok
        (VConst
           (Uplc_ast.Pair (Uplc_ast.TyData, Uplc_ast.TyData,
             Uplc_ast.Data k, Uplc_ast.Data v)))
  | Uplc_ast.MkPairData, _ ->
      Error (Step_fail "mkPairData: expected two Data")
  | Uplc_ast.ChooseData, [ d; c; m; l; i; by ] -> (
      (* Real Plutus semantics: return the selected branch VALUE
         as-is — no unit application inside the builtin. A 7th
         argument (the in-tree O1 emission's sixth branch) is an
         ordinary application handled by the generic Apply path: the
         selected branch is a lambda that ignores it. NOTE: this
         backend's Data model has no String variant, so a sixth
         branch is unreachable from a Data scrutinee. *)
      match d with
      | VConst (Uplc_ast.Data (Uplc_ast.Constr _)) -> Ok c
      | VConst (Uplc_ast.Data (Uplc_ast.Map _)) -> Ok m
      | VConst (Uplc_ast.Data (Uplc_ast.DataList _)) -> Ok l
      | VConst (Uplc_ast.Data (Uplc_ast.I _)) -> Ok i
      | VConst (Uplc_ast.Data (Uplc_ast.B _)) -> Ok by
      | _ -> Error (Step_fail "chooseData: non-Data scrutinee"))
  | Uplc_ast.SerialiseData, [ VConst (Uplc_ast.Data d) ] ->
      Serialise_data.serialise d
  | Uplc_ast.SerialiseData, _ ->
      Error (Step_fail "serialiseData: expected Data argument")
  | _ ->
      (* Unreachable for the builtins implemented above; arity support is
         total, so landing here means an implemented builtin met an
         argument shape it explicitly rejects only in code (a bug) or a
         genuinely unhandled case. Unsupported builtins (crypto / BLS /
         serialiseData) are intercepted in [eval] with a named reason. *)
      Error
        (Step_unsup
           (Printf.sprintf "Builtin %s (not in BE-009 residual fragment)"
              (Uplc_ast.string_of_builtin b)))

(* -------------------------------------------------------------------------- *)
(* Eval                                                                       *)
(* -------------------------------------------------------------------------- *)

let rec eval (obs : observer option) (steps : int) (env : env)
    (term : Uplc_ast.term) : (value, step_err) result =
  if steps <= 0 then Error Step_limit
  else
    let steps = steps - 1 in
    (* Apply an evaluated function to an evaluated argument: the
       machine application shared by explicit [Apply] nodes (after
       their own function/argument evaluation) and [Case] branch
       application (whose components are already values). No syntax is
       visited here, so no step is charged: the caller charges its own
       node ([KApply] for an application, [KCase] for a case). Closure
       scopes, partial builtins, saturation charging, and
       invalid-function failures mirror each other on both paths. *)
    let apply_value fv xv =
      match fv with
      | VClosure (env', n, body) ->
          with_scope obs (scope_name n) (fun () ->
              eval obs steps (extend env' n xv) body)
      | VBuiltin (b, acc, f) -> (
          let needed = Codegen_textual.builtin_force_count b in
          if f < needed then
            Error
              (Step_fail
                 (Printf.sprintf
                    "Cannot apply polymorphic builtin %s: expects %d \
                     force(s) before arguments (got %d)"
                    (Uplc_ast.string_of_builtin b) needed f))
          else
          let acc' = acc @ [ xv ] in
          let ar = builtin_arity b in
          if List.length acc' < ar then Ok (VBuiltin (b, acc', f))
          else if List.length acc' = ar then (
            (match obs with
            | None -> ()
            | Some o -> o.on_saturate b acc');
            (* Arity is total; unsupported builtins (serialiseData)
               are named with their reason at saturation — a saturated
               application can never be reduced, so refuse it instead
               of reducing wrongly. *)
            match unsupported_reason b with
            | Some reason -> Error (Step_unsup reason)
            | None -> (
                match b with
                | Uplc_ast.IfThenElse -> (
                    match obs with
                    | None -> reduce_builtin b acc'
                    | Some o -> (
                        (* Instrumented mode only: the fixed evaluator
                           skips both branch arguments, charges one
                           force for applying the chosen branch thunk
                           to unit, and enters the chosen branch term
                           once here; the surrounding force then
                           enters its body. Totals match pluc
                           exactly (every step costs the same). *)
                        let force_branch = function
                          | VDelay (e, t) ->
                              o.on_step KForce;
                              eval (Some o) steps e t
                          | v -> Ok v
                        in
                        match acc' with
                        | [ cond; th; el ] -> (
                            match as_bool cond with
                            | Some true -> force_branch th
                            | Some false -> force_branch el
                            | None ->
                                Error
                                  (Step_fail
                                     "ifThenElse: non-bool condition"))
                        | _ -> Error (Step_fail "ifThenElse: bad arity")))
                | _ -> reduce_builtin b acc'))
          else Error (Step_fail "builtin: over-applied"))
      | VConst _ | VValue _ | VBlsG1 _ | VBlsG2 _ | VBlsMl _ ->
          Error (Step_fail "applied non-function (constant)")
      | VDelay _ -> Error (Step_fail "applied non-function (delay)")
      | VConstr _ -> Error (Step_fail "applied non-function (constr)")
    in
    match term with
    | Uplc_ast.TLocated (_, term) -> eval obs steps env term
    | Uplc_ast.Constant c ->
        note_step obs KConst;
        Ok (VConst c)
    | Uplc_ast.Lambda (n, body) ->
        note_step obs KLam;
        Ok (VClosure (env, n, body))
    | Uplc_ast.Var n -> (
        note_step obs KVar;
        match lookup env n with
        | Ok v -> Ok v
        | Error msg -> Error (Step_fail msg))
    | Uplc_ast.Builtin b ->
        note_step obs KBuiltin;
        Ok (VBuiltin (b, [], 0))
    | Uplc_ast.Apply (f, x) -> (
        note_step obs KApply;
        match eval obs steps env f with
        | Error e -> Error e
        | Ok ((VClosure _ as fv) | (VBuiltin _ as fv)) -> (
            (* Instrumented mode only: the fixed evaluator never visits
               [ifThenElse] branch arguments, so carry them as delays
               instead of evaluating them. Legacy mode ([None]) keeps the
               historical strict walk. The machine application itself is
               [apply_value]. *)
            let is_lazy_branch =
              match fv with
              | VBuiltin (b, acc, _) -> (
                  match obs with
                  | None -> false
                  | Some _ ->
                      b = Uplc_ast.IfThenElse && List.length acc >= 1)
              | _ -> false
            in
            match
              ( if is_lazy_branch then Ok (VDelay (env, x))
                else eval obs steps env x )
            with
            | Error e -> Error e
            | Ok xv -> apply_value fv xv)
        | Ok (VConst _ | VValue _ | VBlsG1 _ | VBlsG2 _ | VBlsMl _) ->
            Error (Step_fail "applied non-function (constant)")
        | Ok (VConstr _) ->
            Error (Step_fail "applied non-function (constr)")
        | Ok (VDelay _) ->
            Error (Step_fail "applied non-function (delay)"))
    | Uplc_ast.Error ->
        note_step obs KError;
        Error (Step_fail "error term")
    | Uplc_ast.Delay body ->
        note_step obs KDelay;
        Ok (VDelay (env, body))
    | Uplc_ast.Force t -> (
        note_step obs KForce;
        match eval obs steps env t with
        | Error e -> Error e
        | Ok (VDelay (env', body)) -> eval obs steps env' body
        | Ok (VBuiltin (b, acc, f)) -> (
            (* CORRECTNESS-5: forcing a builtin instantiates one type
               variable — legal only while the count stays within the
               builtin's ∀-binders ([Codegen_textual.builtin_force_count],
               probed against pluc 0.2.0). A monomorphic builtin, or one
               forced past its count, fails with pluc's message. *)
            let max = Codegen_textual.builtin_force_count b in
            if f + 1 <= max then Ok (VBuiltin (b, acc, f + 1))
            else if max = 0 then
              Error
                (Step_fail
                   (Printf.sprintf
                      "Cannot force non-polymorphic builtin %s"
                      (Uplc_ast.string_of_builtin b)))
            else
              Error
                (Step_fail
                   (Printf.sprintf
                      "Too many forces on polymorphic builtin (max %d)" max)))
        | Ok (VConst _ | VValue _ | VBlsG1 _ | VBlsG2 _ | VBlsMl _) ->
            Error (Step_fail "Cannot force constant value")
        | Ok (VConstr _) ->
            Error (Step_fail "Cannot force constr value")
        | Ok (VClosure _) ->
            Error (Step_fail "Cannot force lambda value"))
    (* PV11 UPLC 1.1.0 case ("casing constants", probed against pluc
       0.2.0 — see the PV11b probe matrix; only the chosen branch is
       ever evaluated):
       - Bool: [False] accepts one or two branches and takes branch 0;
         [True] needs two branches and takes branch 1; anything else
         fails.
       - Integer: the value is a branch index (bounds-checked;
         negative or huge indices fail); the selected branch is taken
         as-is, never applied.
       - Unit: exactly one branch, taken as-is.
       - Pair: exactly one branch, applied to both components
         ([((branch fst) snd)], evaluated like an explicit
         application — a constant branch fails exactly as applying a
         constant does).
       - List: one or two branches. A nonempty list applies the first
         branch to head and tail; an empty list takes the second branch
         as-is and fails when there is only one branch. Zero or more
         than two branches fail.
       Any other scrutinee (String, ByteString, Data, closures,
       builtins, delays) fails explicitly here — never a silent branch
       pick. *)
    | Uplc_ast.Constr (tag, fields) -> (
        note_step obs KConstr;
        if tag < 0 then
          Error
            (Step_fail
               (Printf.sprintf "constr: negative tag %d" tag))
        else
          (* Strict left-to-right field evaluation, like CEK. *)
          let rec eval_fields acc = function
            | [] -> Ok (VConstr (tag, List.rev acc))
            | f :: rest -> (
                match eval obs steps env f with
                | Error e -> Error e
                | Ok v -> eval_fields (v :: acc) rest)
          in
          eval_fields [] fields)
    | Uplc_ast.Case (scrutinee, branches) -> (
        note_step obs KCase;
        let n = List.length branches in
        let nth i = eval obs steps env (List.nth branches i) in
        (* Apply a case branch to two component values with exactly
           pluc's accounting (probed on case-vs-explicit micro
           programs: a case application costs neither): the branch is
           evaluated once, each closure body is evaluated once, and
           the already-evaluated components go through [apply_value],
           so no synthetic [Apply]/[Constant] syntax is visited (no
           [KApply]/[KConst]) and no work is repeated. Bare builtins,
           closures returning builtins, and traced branches take this
           same path — as do invalid functions, which fail exactly as
           applying them does. Scopes mirror [Apply] so regions
           attribute identically. *)
        let apply2 branch c1 c2 =
          match eval obs steps env branch with
          | Error e -> Error e
          | Ok fv -> (
              match apply_value fv (VConst c1) with
              | Error e -> Error e
              | Ok fv2 -> apply_value fv2 (VConst c2))
        in
        match eval obs steps env scrutinee with
        | Error e -> Error e
        | Ok (VConst (Uplc_ast.Bool b)) -> (
            if (not b && (n = 1 || n = 2)) || (b && n = 2) then
              nth (if b then 1 else 0)
            else
              Error
                (Step_fail
                   (Printf.sprintf
                      "case: Bool %s needs %s, got %d"
                      (if b then "True" else "False")
                      (if b then "exactly 2 branches" else "1 or 2 branches")
                      n)))
        | Ok (VConst (Uplc_ast.Integer z)) -> (
            (* pluc selects by index: bounds-checked, negatives fail. *)
            if Z.sign z >= 0 && Z.fits_int z then
              let i = Z.to_int z in
              if i < n then nth i
              else
                Error
                  (Step_fail
                     (Printf.sprintf "case: Integer index %d out of %d" i n))
            else
              Error (Step_fail "case: Integer index out of bounds"))
        | Ok (VConst Uplc_ast.Unit) -> (
            match branches with
            | [ branch ] -> eval obs steps env branch
            | _ ->
                Error
                  (Step_fail
                     (Printf.sprintf "case: Unit needs exactly 1 branch, got %d"
                        n)))
        | Ok (VConst (Uplc_ast.Pair (_, _, first, second))) -> (
            match branches with
            | [ branch ] -> apply2 branch first second
            | _ ->
                Error
                  (Step_fail
                     (Printf.sprintf "case: Pair needs exactly 1 branch, got %d"
                        n)))
        | Ok (VConst (Uplc_ast.List (ty, items))) -> (
            match (items, branches) with
            | [], [ _ ] ->
                Error (Step_fail "case: empty list with 1 branch")
            | [], [ _; empty_branch ] -> eval obs steps env empty_branch
            | head :: tail, ([ cons_branch ] | [ cons_branch; _ ]) ->
                apply2 cons_branch head
                  (Uplc_ast.List (ty, tail))
            | _, _ ->
                Error
                  (Step_fail
                     (Printf.sprintf "case: List needs 1 or 2 branches, got %d"
                        n)))
        | Ok (VConstr (tag, field_values)) -> (
            if tag >= 0 && tag < n then
              (* Apply the selected branch to the field values
                 left-to-right through [apply_value] (no extra
                 [KApply] charge, mirroring Pair/List case). *)
              match eval obs steps env (List.nth branches tag) with
              | Error e -> Error e
              | Ok fv ->
                  List.fold_left
                    (fun acc xv ->
                      match acc with
                      | Error e -> Error e
                      | Ok f -> apply_value f xv)
                    (Ok fv) field_values
            else
              Error
                (Step_fail
                   (Printf.sprintf
                      "case: Constr tag %d out of %d branches" tag n)))
        | Ok _ ->
            Error
              (Step_fail
                 "case: scrutinee must be a Bool, Integer, Unit, Pair, List \
                  constant or Constr value"))

let of_step = function
  | Ok v -> Success v
  | Error (Step_fail msg) -> Failure msg
  | Error (Step_unsup msg) -> Unsupported msg
  | Error Step_limit -> Unsupported "step budget exhausted"

let run (program : Uplc_ast.program) : t =
  of_step (eval None max_steps empty_env program.term)

let run_observed (obs : observer) ?(budget : int = max_steps)
    (program : Uplc_ast.program) : t =
  of_step (eval (Some obs) budget empty_env program.term)

let run_applied (program : Uplc_ast.program) (args : Uplc_ast.constant list) :
    t =
  let term =
    List.fold_left
      (fun t c -> Uplc_ast.Apply (t, Uplc_ast.Constant c))
      program.term args
  in
  of_step (eval None max_steps empty_env term)

let run_applied_observed (obs : observer) ?(budget : int = max_steps)
    (program : Uplc_ast.program) (args : Uplc_ast.constant list) : t =
  let term =
    List.fold_left
      (fun t c -> Uplc_ast.Apply (t, Uplc_ast.Constant c))
      program.term args
  in
  of_step (eval (Some obs) budget empty_env term)

let extend_env = extend

let lookup_value env name =
  match lookup env name with Ok v -> Some v | Error _ -> None

let named_bindings env = List.map (fun (s, _, v) -> (s, v)) env.named

let stack_values env = env.stack

let saturate_builtin b args =
  match unsupported_reason b with
  | Some reason -> Unsupported reason
  | None -> (
      match reduce_builtin b args with
      | Ok v -> Success v
      | Error (Step_fail msg) -> Failure msg
      | Error (Step_unsup msg) -> Unsupported msg
      | Error Step_limit -> Unsupported "step budget exhausted")

let evaluate_artifacts (arts : Backend_artifacts.t) : t =
  run arts.uplc_program

(** C00-style validator entry: apply one dummy [Unit] argument (ScriptContext
    placeholder). Does not decode real ScriptContext Data. *)
let evaluate_validator (arts : Backend_artifacts.t) : t =
  run_applied arts.uplc_program [ Uplc_ast.Unit ]

(** S1: apply a real Plutus [Data] ScriptContext (or any Data arg) as the
    sole validator argument. Residual FE programs that ignore the arg still
    evaluate; programs that pattern-match Data need BE-009 Data builtins. *)
let evaluate_validator_with_data (arts : Backend_artifacts.t)
    (ctx : Uplc_ast.data) : t =
  run_applied arts.uplc_program [ Uplc_ast.Data ctx ]

let is_unit_success = function
  | Success (VConst Uplc_ast.Unit) -> true
  | _ -> false

let is_failure = function Failure _ -> true | _ -> false

let is_unsupported = function Unsupported _ -> true | _ -> false

let is_step_exhausted = function
  | Unsupported msg -> String.starts_with ~prefix:"step budget exhausted" msg
  | _ -> false

let pp_value ppf = function
  | VConst Uplc_ast.Unit -> Format.fprintf ppf "unit"
  | VConst (Uplc_ast.Bool b) -> Format.fprintf ppf "%b" b
  | VConst (Uplc_ast.Integer z) -> Format.fprintf ppf "%s" (Z.to_string z)
  | VConst (Uplc_ast.String s) -> Format.fprintf ppf "%S" s
  | VConst (Uplc_ast.ByteString _) -> Format.fprintf ppf "<bytes>"
  | VValue _ -> Format.fprintf ppf "<value>"
  | VConst _ -> Format.fprintf ppf "<const>"
  | VClosure _ -> Format.fprintf ppf "<closure>"
  | VBuiltin (b, args, _) ->
      Format.fprintf ppf "<builtin %s/%d>"
        (Uplc_ast.string_of_builtin b)
        (List.length args)
  | VDelay _ -> Format.fprintf ppf "<delay>"
  | VConstr (tag, fields) ->
      Format.fprintf ppf "<constr %d/%d>" tag (List.length fields)
  | VBlsG1 _ -> Format.fprintf ppf "<bls12_381_G1_element>"
  | VBlsG2 _ -> Format.fprintf ppf "<bls12_381_G2_element>"
  | VBlsMl _ -> Format.fprintf ppf "<bls12_381_MlResult>"

let pp_outcome ppf = function
  | Success v -> Format.fprintf ppf "Success(%a)" pp_value v
  | Failure msg -> Format.fprintf ppf "Failure(%S)" msg
  | Unsupported msg -> Format.fprintf ppf "Unsupported(%S)" msg

let string_of_outcome t = Format.asprintf "%a" pp_outcome t
