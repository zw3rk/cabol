(** Bit-exact flat encoder for closed named UPLC terms (lane 43, F3).

    The lane-43 report used to claim that every share is "verified by
    re-encoding in the real flat encoder"; the code only consulted the
    {!Factor_model.factor_flat_bits} estimator plus a margin. This
    module is that encoder: it implements the Plutus flat codec
    bit-for-bit (4-bit term tags, zigzag integers, 7-bit LSB-first
    naturals with the single-group/continuation framing, 1-prefixed
    type tag lists, padded chunked bytestrings/strings, Elist-framed
    lists, concatenated pairs, CBOR-encoded data via bytestring
    chunks, Constr/Case terms, 7-bit builtin tags, trailing [0*1]
    filler), validated byte-for-byte against the project's fixed pluc
    on the tracked corpus.

    The encoder is used as the arbiter, not the ranker: the pass still
    ranks candidates with the estimator plus the noise margin (cheap),
    but a take only ships when the real encoded bytes strictly shrink
    (see [Share_post_factor]).

    Partiality: returns [None] (fail closed: the caller undoes the
    take) on free named variables (closed compiler terms have none
    after the prelude is re-wrapped), on de Bruijn names (the compile
    path produces named terms only; the pass refuses them before this
    point), and on constant types the AST cannot represent (BLS
    element/MlResult/array constants have tags but no value encoding,
    exactly like the ledger decoder, which fails on them). Constr
    tags are fail-closed exactly where pluc fails (negative or at
    least 2^63: pluc reads tags into an Int64); every tag pluc
    accepts, including 10^9 and 2^32, uses the general tag-102 form.
    Bignum integer payloads above 64 bytes use the indefinite
    64-byte-chunked form, exactly as pluc emits them. *)

open Uplc_ast

(** Bit writer: bytes completed so far plus a partial byte held as
    (bit count, value with bits filled MSB-first). *)
type writer = { buf : Buffer.t; mutable pending : int; mutable npending : int }

let make_writer () = { buf = Buffer.create 1024; pending = 0; npending = 0 }

let emit_bit w b =
  let pending = (w.pending lsl 1) lor (if b then 1 else 0) in
  let npending = w.npending + 1 in
  if npending = 8 then (
    Buffer.add_char w.buf (Char.chr pending);
    w.pending <- 0;
    w.npending <- 0)
  else (
    w.pending <- pending;
    w.npending <- npending)

(** Emit the low [n] bits of [v], most significant first. *)
let emit_bits w n v =
  for i = n - 1 downto 0 do
    emit_bit w ((v lsr i) land 1 = 1)
  done

(** Emit a fixed 7-bit value, most significant first. *)
let emit_7 w v = emit_bits w 7 (v land 0x7F)

(** Emit one full byte; the writer must be byte-aligned. *)
let emit_byte_aligned w v =
  assert (w.npending = 0);
  Buffer.add_char w.buf (Char.chr (v land 0xFF))

(** Pad with zeros then a single 1 up to a byte boundary (always adds
    at least one bit, even when already aligned). *)
let pad w =
  let k = (8 - (w.npending mod 8)) mod 8 in
  let zeros = if k = 0 then 7 else k - 1 in
  for _ = 1 to zeros do
    emit_bit w false
  done;
  emit_bit w true

(** Natural encoding: 7-bit groups least significant first; every
    non-last group is prefixed with a 1 bit and the last group with a
    0 bit (a lone group, for values below 128 including zero, is just
    the 0 bit plus the 7 content bits). *)
let emit_nat w m =
  assert (Z.sign m >= 0);
  let groups = ref [] in
  let m = ref m in
  while Z.compare !m (Z.of_int 128) >= 0 do
    groups := Z.to_int (Z.logand !m (Z.of_int 127)) :: !groups;
    m := Z.shift_right !m 7
  done;
  let last = Z.to_int !m in
  let leading = List.rev !groups in
  List.iter
    (fun g ->
      emit_bit w true;
      emit_7 w g)
    leading;
  emit_bit w false;
  emit_7 w last

(** Zigzag then natural. *)
let emit_integer w v =
  let mag = if Z.sign v >= 0 then v else Z.sub (Z.neg v) Z.one in
  let zz = if Z.sign v >= 0 then Z.shift_left mag 1 else Z.succ (Z.shift_left mag 1) in
  emit_nat w zz

(** Byte-aligned chunked blob: 255-byte blocks (1-byte length each),
    then the remainder, then the zero-length terminator. The writer
    must be byte-aligned on entry. *)
let emit_chunks w bytes =
  assert (w.npending = 0);
  let n = Bytes.length bytes in
  let rec full off len =
    if len > 255 then (
      emit_byte_aligned w 255;
      for i = 0 to 254 do
        emit_byte_aligned w (Char.code (Bytes.get bytes (off + i)))
      done;
      full (off + 255) (len - 255))
    else if len > 0 then (
      emit_byte_aligned w len;
      for i = 0 to len - 1 do
        emit_byte_aligned w (Char.code (Bytes.get bytes (off + i)))
      done)
  in
  full 0 n;
  emit_byte_aligned w 0

(** Bytestring/string payload: align, then chunks. *)
let emit_blob w bytes =
  pad w;
  emit_chunks w bytes

(** Type tag list: 1 bit plus 4-bit tag per entry, 0 bit to end. *)
let emit_typelist w tags =
  List.iter
    (fun t ->
      emit_bit w true;
      emit_bits w 4 t)
    tags;
  emit_bit w false

(** Flatten a type to tag numbers: integers are the Table 1.2 tags;
    compound types use the application operator 7. BLS/array types
    have tags but no value encoding; the caller refuses them. *)
let rec type_tags = function
  | TyInteger -> Some [ 0 ]
  | TyByteString -> Some [ 1 ]
  | TyString -> Some [ 2 ]
  | TyUnit -> Some [ 3 ]
  | TyBool -> Some [ 4 ]
  | TyList ety -> (
      match type_tags ety with Some t -> Some (7 :: 5 :: t) | None -> None)
  | TyPair (a, b) -> (
      match (type_tags a, type_tags b) with
      | Some ta, Some tb -> Some (7 :: 7 :: 6 :: (ta @ tb))
      | _ -> None)
  | TyData -> Some [ 8 ]

(** CBOR writer for data values (the [eData] encoder): definite forms
    below the chunking limits, indefinite chunked forms above,
    byte-exact against the project's fixed pluc (in particular the
    bignum payload and the general Constr form below). *)

(** Big-endian magnitude bytes of [mag] in exactly [nb] bytes. *)
let mag_bytes mag nb =
  let b = Bytes.create nb in
  for i = nb - 1 downto 0 do
    Bytes.set b (nb - 1 - i) (Char.chr (Z.to_int (Z.extract mag (8 * i) 8)))
  done;
  b

(** Indefinite-length byte string chunked at 64 bytes: full 64-byte
    chunks, then the tail in definite form, then the break byte.
    This is what pluc emits for bignum (tag 2/3) payloads above 64
    bytes — the same 64-byte rule as the data-bytestring case below
    (definite at or below 64). *)
let emit_indef_chunks w bytes =
  let n = Bytes.length bytes in
  emit_byte_aligned w 0x5F;
  let rec full off len =
    if len > 64 then (
      emit_byte_aligned w 0x58;
      emit_byte_aligned w 64;
      for i = 0 to 63 do
        emit_byte_aligned w (Char.code (Bytes.get bytes (off + i)))
      done;
      full (off + 64) (len - 64))
    else if len > 23 then (
      emit_byte_aligned w 0x58;
      emit_byte_aligned w len;
      for i = 0 to len - 1 do
        emit_byte_aligned w (Char.code (Bytes.get bytes (off + i)))
      done)
    else if len > 0 then (
      emit_byte_aligned w (0x40 + len);
      for i = 0 to len - 1 do
        emit_byte_aligned w (Char.code (Bytes.get bytes (off + i)))
      done)
  in
  full 0 n;
  emit_byte_aligned w 0xFF
let emit_cbor w d =
  let rec emit_int_bytes v nb =
    for i = nb - 1 downto 0 do
      emit_byte_aligned w (Z.to_int (Z.extract v (8 * i) 8))
    done
  and emit_uint mag =
    if Z.compare mag (Z.of_int 24) < 0 then emit_byte_aligned w (Z.to_int mag)
    else if Z.compare mag (Z.of_int 256) < 0 then (
      emit_byte_aligned w 0x18;
      emit_byte_aligned w (Z.to_int mag))
    else if Z.compare mag (Z.of_int 65536) < 0 then (
      emit_byte_aligned w 0x19;
      emit_int_bytes mag 2)
    else if Z.compare mag (Z.of_string "4294967296") < 0 then (
      emit_byte_aligned w 0x1A;
      emit_int_bytes mag 4)
    else if Z.compare mag (Z.of_string "18446744073709551616") < 0 then (
      emit_byte_aligned w 0x1B;
      emit_int_bytes mag 8)
    else
      let nb = (Z.numbits mag + 7) / 8 in
      let tag = 0xC2 in
      emit_byte_aligned w tag;
      if nb <= 64 then (
        if nb < 24 then (
          emit_byte_aligned w (0x40 + nb);
          emit_int_bytes mag nb)
        else (
          emit_byte_aligned w 0x58;
          emit_byte_aligned w nb;
          emit_int_bytes mag nb))
      else emit_indef_chunks w (mag_bytes mag nb)
  and emit_neg mag =
    if Z.compare mag (Z.of_int 24) < 0 then emit_byte_aligned w (0x20 + Z.to_int mag)
    else if Z.compare mag (Z.of_int 256) < 0 then (
      emit_byte_aligned w 0x38;
      emit_byte_aligned w (Z.to_int mag))
    else if Z.compare mag (Z.of_int 65536) < 0 then (
      emit_byte_aligned w 0x39;
      emit_int_bytes mag 2)
    else if Z.compare mag (Z.of_string "4294967296") < 0 then (
      emit_byte_aligned w 0x3A;
      emit_int_bytes mag 4)
    else if Z.compare mag (Z.of_string "18446744073709551616") < 0 then (
      emit_byte_aligned w 0x3B;
      emit_int_bytes mag 8)
    else
      let nb = (Z.numbits mag + 7) / 8 in
      emit_byte_aligned w 0xC3;
      if nb <= 64 then (
        if nb < 24 then (
          emit_byte_aligned w (0x40 + nb);
          emit_int_bytes mag nb)
        else (
          emit_byte_aligned w 0x58;
          emit_byte_aligned w nb;
          emit_int_bytes mag nb))
      else emit_indef_chunks w (mag_bytes mag nb)
  and emit_data = function
    | I v ->
        if Z.sign v >= 0 then emit_uint v
        else emit_neg (Z.sub (Z.neg v) Z.one)
    | B b ->
        let n = Bytes.length b in
        if n <= 23 then (
          emit_byte_aligned w (0x40 + n);
          for i = 0 to n - 1 do
            emit_byte_aligned w (Char.code (Bytes.get b i))
          done)
        else if n <= 64 then (
          emit_byte_aligned w 0x58;
          emit_byte_aligned w n;
          for i = 0 to n - 1 do
            emit_byte_aligned w (Char.code (Bytes.get b i))
          done)
        else (
          emit_byte_aligned w 0x5F;
          let rec chunks off len =
            if len > 64 then (
              emit_byte_aligned w 0x58;
              emit_byte_aligned w 64;
              for i = 0 to 63 do
                emit_byte_aligned w (Char.code (Bytes.get b (off + i)))
              done;
              chunks (off + 64) (len - 64))
            else if len > 0 then (
              if len <= 23 then emit_byte_aligned w (0x40 + len)
              else (
                emit_byte_aligned w 0x58;
                emit_byte_aligned w len);
              for i = 0 to len - 1 do
                emit_byte_aligned w (Char.code (Bytes.get b (off + i)))
              done)
          in
          chunks 0 n;
          emit_byte_aligned w 0xFF)
    | Map ps ->
        let n = List.length ps in
        if n < 24 then emit_byte_aligned w (0xA0 + n)
        else if n < 256 then (
          emit_byte_aligned w 0xB8;
          emit_byte_aligned w n)
        else if n < 65536 then (
          emit_byte_aligned w 0xB9;
          emit_byte_aligned w ((n lsr 8) land 0xFF);
          emit_byte_aligned w (n land 0xFF))
        else (
          emit_byte_aligned w 0xBA;
          emit_byte_aligned w ((n lsr 24) land 0xFF);
          emit_byte_aligned w ((n lsr 16) land 0xFF);
          emit_byte_aligned w ((n lsr 8) land 0xFF);
          emit_byte_aligned w (n land 0xFF));
        List.iter (fun (a, b) -> emit_data a; emit_data b) ps
    | DataList [] -> emit_byte_aligned w 0x80
    | DataList ds ->
        emit_byte_aligned w 0x9F;
        List.iter emit_data ds;
        emit_byte_aligned w 0xFF
    | Constr (t, fs) ->
        (* Tags pluc itself cannot parse (negative, or >= 2^63: its
           reader holds tags in an Int64) fail closed. Tags 0-6 use
           the one-byte tag form, 7-127 the two-byte tag form, and
           everything pluc accepts up to 2^63 - 1 uses the general
           tag-102 form, exactly as pluc encodes it. Small-tag tests
           stay in Z so Z.to_int only ever sees a value below 128. *)
        if Z.sign t < 0 || Z.compare t (Z.of_string "9223372036854775808") >= 0 then raise Exit;
        (if Z.compare t (Z.of_int 7) < 0 then (
           emit_byte_aligned w 0xD8;
           emit_byte_aligned w (121 + Z.to_int t))
         else if Z.compare t (Z.of_int 128) < 0 then
           let ct = 1280 + (Z.to_int t - 7) in
           if ct < 256 then (
             emit_byte_aligned w 0xD8;
             emit_byte_aligned w ct)
           else (
             emit_byte_aligned w 0xD9;
             emit_byte_aligned w ((ct lsr 8) land 0xFF);
             emit_byte_aligned w (ct land 0xFF))
         else (
           emit_byte_aligned w 0xD8;
           emit_byte_aligned w 0x66;
           emit_byte_aligned w 0x82;
           emit_uint t);
         match fs with
         | [] -> emit_byte_aligned w 0x80
         | _ ->
             emit_byte_aligned w 0x9F;
             List.iter emit_data fs;
             emit_byte_aligned w 0xFF)
  in
  emit_data d

(** Constant values. Lists use the 1-prefixed Elist framing with the
    element encoder; pairs concatenate the two element encodings;
    data converts to CBOR bytes first. Returns [false] when the shape
    is outside the value model (only BLS/array types, which the AST
    cannot construct). *)
let rec emit_constant w ty v =
  match (ty, v) with
  | TyInteger, Integer n -> emit_integer w n; true
  | TyByteString, ByteString b -> emit_blob w b; true
  | TyString, String s -> emit_blob w (Bytes.of_string s); true
  | TyUnit, Unit -> true
  | TyBool, Bool b -> emit_bit w b; true
  | TyList ety, List (_, cs) ->
      let ok = ref true in
      List.iter
        (fun c ->
          emit_bit w true;
          if not (emit_constant w ety c) then ok := false)
        cs;
      emit_bit w false;
      !ok
  | TyPair (t1, t2), Pair (_, _, c1, c2) ->
      emit_constant w t1 c1 && emit_constant w t2 c2
  | TyData, Data d ->
      let cw = make_writer () in
      emit_cbor cw d;
      assert (cw.npending = 0);
      let bytes = Buffer.to_bytes cw.buf in
      emit_blob w bytes;
      true
  | _ -> false

(** Builtin tags: the fixed 7-bit numbering, measured entry-by-entry
    against the project's fixed pluc (plus the two bit builtins at
    their table positions 79/80: the AST's historic
    [testBitByteString]/[writeBitByteString] names for the ledger
    [readBit]/[writeBits]). Note this pluc places each hashToGroup
    AFTER its uncompress (G1 60, G2 67), not before compress as some
    spec tables list them. *)
let builtin_tag = function
  | AddInteger -> 0
  | SubtractInteger -> 1
  | MultiplyInteger -> 2
  | DivideInteger -> 3
  | QuotientInteger -> 4
  | RemainderInteger -> 5
  | ModInteger -> 6
  | EqualsInteger -> 7
  | LessThanInteger -> 8
  | LessThanEqualsInteger -> 9
  | AppendByteString -> 10
  | ConsByteString -> 11
  | SliceByteString -> 12
  | LengthOfByteString -> 13
  | IndexByteString -> 14
  | EqualsByteString -> 15
  | LessThanByteString -> 16
  | LessThanEqualsByteString -> 17
  | Sha2_256 -> 18
  | Sha3_256 -> 19
  | Blake2b_224 -> 72
  | Blake2b_256 -> 20
  | Keccak_256 -> 71
  | VerifyEd25519Signature -> 21
  | VerifyEcdsaSecp256k1Signature -> 52
  | VerifySchnorrSecp256k1Signature -> 53
  | AppendString -> 22
  | EqualsString -> 23
  | EncodeUtf8 -> 24
  | DecodeUtf8 -> 25
  | IfThenElse -> 26
  | ChooseUnit -> 27
  | Trace -> 28
  | FstPair -> 29
  | SndPair -> 30
  | ChooseList -> 31
  | MkCons -> 32
  | HeadList -> 33
  | TailList -> 34
  | NullList -> 35
  | DropList -> 88
  | ChooseData -> 36
  | ConstrData -> 37
  | MapData -> 38
  | ListData -> 39
  | IData -> 40
  | BData -> 41
  | UnConstrData -> 42
  | UnMapData -> 43
  | UnListData -> 44
  | UnIData -> 45
  | UnBData -> 46
  | EqualsData -> 47
  | SerialiseData -> 51
  | LookupCoin -> 95
  | UnValueData -> 99
  | MkPairData -> 48
  | MkNilData -> 49
  | MkNilPairData -> 50
  | Bls12_381_G1_add -> 54
  | Bls12_381_G1_neg -> 55
  | Bls12_381_G1_scalarMul -> 56
  | Bls12_381_G1_equal -> 57
  | Bls12_381_G1_compress -> 58
  | Bls12_381_G1_uncompress -> 59
  | Bls12_381_G1_hashToGroup -> 60
  | Bls12_381_G2_add -> 61
  | Bls12_381_G2_neg -> 62
  | Bls12_381_G2_scalarMul -> 63
  | Bls12_381_G2_equal -> 64
  | Bls12_381_G2_compress -> 65
  | Bls12_381_G2_uncompress -> 66
  | Bls12_381_G2_hashToGroup -> 67
  | Bls12_381_millerLoop -> 68
  | Bls12_381_mulMlResult -> 69
  | Bls12_381_finalVerify -> 70
  | AndByteString -> 75
  | OrByteString -> 76
  | XorByteString -> 77
  | ComplementByteString -> 78
  | TestBitByteString -> 79
  | WriteBitByteString -> 80
  | ReplicateByte -> 81
  | ShiftByteString -> 82
  | RotateByteString -> 83
  | IntegerToByteString -> 73
  | ByteStringToInteger -> 74
  | CountSetBits -> 84
  | FindFirstSetBit -> 85
  | Ripemd_160 -> 86
  | ExpModInteger -> 87
  | FfiOpen -> 101
  | FfiSym -> 102
  | FfiCall -> 103
  | FfiAlloc -> 104
  | FfiFree -> 105
  | FfiRead -> 106
  | FfiWrite -> 107
  | FfiLoad32 -> 108
  | FfiStore32 -> 109
  | FfiLoadI8 -> 110
  | FfiStore8 -> 111
  | FfiLoadU8 -> 112
  | FfiLoad16 -> 113
  | FfiStore16 -> 114
  | FfiLoad64 -> 115
  | FfiStore64 -> 116
  | F32Add -> 117
  | F32Sub -> 118
  | F32Mul -> 119
  | F32Div -> 120
  | F32Lt -> 121
  | F64Add -> 122
  | F64Sub -> 123
  | F64Mul -> 124
  | F64Div -> 125
  | F64Lt -> 126
  | MemLoadI8 -> 127
  | MemLoadU8 -> 127
  | MemLoadI16 -> 127
  | MemLoadU16 -> 127
  | MemLoadI32 -> 127
  | MemLoadU32 -> 127
  | MemLoadI64 -> 127
  | MemStore8 -> 127
  | MemStore16 -> 127
  | MemStore32 -> 127
  | MemStore64 -> 127
  | MemCopy -> 127
  | MemMove -> 127
  | MemSet -> 127
  | MemCmp -> 127
  | MemInit -> 127
  | I32Add -> 127
  | I32Sub -> 127
  | I32Mul -> 127
  | I32DivS -> 127
  | I32DivU -> 127
  | I32RemS -> 127
  | I32RemU -> 127
  | I32And -> 127
  | I32Or -> 127
  | I32Xor -> 127
  | I32Shl -> 127
  | I32ShrU -> 127
  | I32Sar -> 127
  | FixedMul16 -> 127
  | FixedDiv16 -> 127

(** Terms. [env] maps each enclosing named binder to its 1-based de
    Bruijn depth (innermost is 1). Returns [false] on free names and
    de Bruijn names (outside the closed named-term model). *)
let rec index_of name env depth =
  match env with
  | [] -> None
  | binder :: rest -> if binder = name then Some depth else index_of name rest (depth + 1)

type gate = { g_upstream : bool; g_ext : bool; g_v2 : bool }

let gate_allows gate b =
  if is_uplcrane_ffi b then gate.g_upstream
  else if is_uplcrane_ext_builtin b then gate.g_ext
  else if is_uplcrane_v2_builtin b then gate.g_v2
  else true

(** Unsigned LEB128 varuint: 7 data bits per byte, low group first,
    each byte's MSB is the continuation bit. Read MSB-first in the
    flat stream this is exactly [emit_nat]'s framing (continuation
    prefix bit, then the 7-bit group, groups low-first). *)
let emit_leb128 w n = emit_nat w (Z.of_int n)

let rec emit_term gate w env term =
  match term with
  | TLocated (_, t) -> emit_term gate w env t
  | Var (Name _ as name) -> (
      match index_of name env 1 with
      | None -> false
      | Some d ->
          emit_bits w 4 0;
          emit_nat w (Z.of_int d);
          true)
  | Var (DeBruijn _) -> false
  | Delay t ->
      emit_bits w 4 1;
      emit_term gate w env t
  | Lambda (Name _ as name, body) ->
      emit_bits w 4 2;
      emit_term gate w (name :: env) body
  | Lambda (DeBruijn _, _) -> false
  | Apply (f, x) ->
      emit_bits w 4 3;
      emit_term gate w env f && emit_term gate w env x
  | Constant (List (ty, _) as c) -> (
      match type_tags (TyList ty) with
      | None -> false
      | Some tags ->
          emit_bits w 4 4;
          emit_typelist w tags;
          emit_constant w (TyList ty) c)
  | Constant (Pair (t1, t2, _, _) as c) -> (
      match type_tags (TyPair (t1, t2)) with
      | None -> false
      | Some tags ->
          emit_bits w 4 4;
          emit_typelist w tags;
          emit_constant w (TyPair (t1, t2)) c)
  | Constant c -> (
      let ty =
        match c with
        | Integer _ -> TyInteger
        | ByteString _ -> TyByteString
        | String _ -> TyString
        | Unit -> TyUnit
        | Bool _ -> TyBool
        | Data _ -> TyData
        | List _ | Pair _ -> assert false
      in
      match type_tags ty with
      | None -> false
      | Some tags ->
          emit_bits w 4 4;
          emit_typelist w tags;
          emit_constant w ty c)
  | Force t ->
      emit_bits w 4 5;
      emit_term gate w env t
  | Error ->
      emit_bits w 4 6;
      true
  | Builtin b ->
      if gate_allows gate b then (
        emit_bits w 4 7;
        emit_7 w (builtin_tag b);
        (match uplcrane_v2_ext_id b with
         | Some ext_id -> emit_leb128 w ext_id
         | None -> ());
        true)
      else false
  | Constr (tag, fields) ->
      if tag < 0 then false
      else (
        emit_bits w 4 8;
        emit_nat w (Z.of_int tag);
        let ok = ref true in
        List.iter
          (fun f ->
            emit_bit w true;
            if not (emit_term gate w env f) then ok := false)
          fields;
        emit_bit w false;
        !ok)
  | Case (scrutinee, branches) ->
      emit_bits w 4 9;
      if not (emit_term gate w env scrutinee) then false
      else
        let ok = ref true in
        List.iter
          (fun b ->
            emit_bit w true;
            if not (emit_term gate w env b) then ok := false)
          branches;
        emit_bit w false;
        !ok

(** Encode a closed term (no version header, no final pad): [None] on
    free/de Bruijn names or unrepresentable constants. Any internal
    anomaly (never on compiler-produced terms) fails closed to
    [None] rather than raising: the caller undoes the take. *)
let encode_term_gated ?(allow_uplcrane_v2 = false) ~allow_uplcrane_ffi
      ~allow_uplcrane_ext term =
  let gate =
    { g_upstream = allow_uplcrane_ffi; g_ext = allow_uplcrane_ext; g_v2 = allow_uplcrane_v2 }
  in
  try
    let w = make_writer () in
    if emit_term gate w [] term then Some (Buffer.to_bytes w.buf) else None
  with Exit | Invalid_argument _ | Z.Overflow -> None

let encode_term term =
  encode_term_gated ~allow_uplcrane_ffi:false ~allow_uplcrane_ext:false term

(** Encode a whole program: three naturals, the term, then the
    trailing filler. Byte lengths from this entry point are directly
    comparable with [pluc --output-format flat]. *)
let encode_program_gated ?(allow_uplcrane_v2 = false) ~allow_uplcrane_ffi
      ~allow_uplcrane_ext (major, minor, patch) term =
  let gate =
    { g_upstream = allow_uplcrane_ffi; g_ext = allow_uplcrane_ext; g_v2 = allow_uplcrane_v2 }
  in
  try
    let w = make_writer () in
    emit_nat w (Z.of_int major);
    emit_nat w (Z.of_int minor);
    emit_nat w (Z.of_int patch);
    if not (emit_term gate w [] term) then None
    else (
      pad w;
      assert (w.npending = 0);
      Some (Buffer.to_bytes w.buf))
  with Exit | Invalid_argument _ | Z.Overflow -> None

let encode_program version term =
  encode_program_gated ~allow_uplcrane_ffi:false ~allow_uplcrane_ext:false
    version term

let term_bits_gated ?(allow_uplcrane_v2 = false) ~allow_uplcrane_ffi
      ~allow_uplcrane_ext term =
  let gate =
    { g_upstream = allow_uplcrane_ffi; g_ext = allow_uplcrane_ext; g_v2 = allow_uplcrane_v2 }
  in
  try
    let w = make_writer () in
    if emit_term gate w [] term then Some (8 * Buffer.length w.buf + w.npending)
    else None
  with Exit | Invalid_argument _ | Z.Overflow -> None

let term_bits term =
  term_bits_gated ~allow_uplcrane_ffi:false ~allow_uplcrane_ext:false term
