(** Cardano-exact Plutus V3 cost model (see [.mli]).

    Coefficients are the pinned 350-int [PlutusV3] array
    ([comparison/v3-bench/protocol-parameters.json], index order
    [scripts/cost/costmodel_index.json]); formula shapes mirror
    [scripts/cost/costmodel.py] / [pluc_calculate_cost]. Argument-size
    roles were probed against [pluc --costs-stdout] with asymmetric
    sizes (the roles [costmodel.py] had not yet mapped —
    [writeBits], the verification builtins, [expModInteger] and the
    Chang-era unary hashes — are marked below). *)

module U = Cabol_uplc.Uplc_ast
module ER = Eval_reference

type cost = { cpu : Int64.t; mem : Int64.t }

let smax64 = Int64.max_int

let sat_add a b =
  if Int64.compare a 0L >= 0 && Int64.compare b 0L >= 0 then
    if Int64.compare a (Int64.sub smax64 b) > 0 then smax64
    else Int64.add a b
  else if Int64.compare a smax64 >= 0 || Int64.compare b smax64 >= 0 then
    smax64
  else Int64.add a b

let sat_mul a b =
  if Int64.compare a 0L = 0 || Int64.compare b 0L = 0 then 0L
  else if
    Int64.compare a 0L > 0 && Int64.compare b 0L > 0
    && Int64.compare b (Int64.div smax64 a) > 0
  then smax64
  else Int64.mul a b

let i64 n = Int64.of_int n
let lin intercept slope v = sat_add (i64 intercept) (sat_mul (i64 slope) v)
let imax = Int64.max
let imin = Int64.min

let sub0 a b =
  if Int64.compare a b <= 0 then 0L else Int64.sub a b

let quad c0 c1 c2 v =
  sat_add (lin c0 c1 v) (sat_mul (i64 c2) (sat_mul v v))

(* above/below-diagonal core (divideInteger/modInteger cpu and the
   x >= y branch of quotientInteger/remainderInteger/valueContains):
   linear(c00,c01,second) + c10*first + c11*first*second
   + c20*first*first + c02*second*second, with a possibly negative
   c02 subtracted (floored at 0), then clamped to [minimum]. *)
let diag_compute ~c00 ~c01 ~c02 ~c10 ~c11 ~c20 ~minimum first second =
  let base =
    sat_add
      (sat_add (lin c00 c01 second) (sat_mul (i64 c10) first))
      (sat_add
         (sat_mul (i64 c11) (sat_mul first second))
         (sat_mul (i64 c20) (sat_mul first first)))
  in
  let term02 = sat_mul (i64 (abs c02)) (sat_mul second second) in
  let cost =
    if c02 < 0 then sub0 base term02 else sat_add base term02
  in
  imax cost (i64 minimum)

(* expModInteger cpu, probed on pluc over a words grid
   (base/exp/mod limbs 1..5): with x = base words, y = exponent
   words, z = modulus words the charge is
     py(y,z) = c0 + c1*(y*z) + c2*(y*z*z)
   plus, iff x > z, a further py(y,z)/2 (integer division). The
   Python port's plain [exp_mod] shape is the x <= z case; the extra
   half is [pluc]'s size-triggered base-reduction charge and does
   not depend on how far x exceeds z. *)
let exp_mod_cpu ~c0 ~c1 ~c2 x y z =
  let yz = sat_mul y z in
  let base = sat_add (lin c0 c1 yz) (sat_mul (i64 c2) (sat_mul yz z)) in
  if Int64.compare x z > 0 then sat_add base (Int64.div base 2L) else base

(* ------------------------------------------------------------------ *)
(* CEK steps *)

type cek_step =
  | Startup
  | Var
  | Const
  | Lam
  | Delay
  | Force
  | Apply
  | Builtin
  | Constr
  | Case
  | Error

let startup_cost = { cpu = 100L; mem = 100L }

let cek_cost = function
  | Startup -> startup_cost
  | Error -> { cpu = 0L; mem = 0L }
  | Var | Const | Lam | Delay | Force | Apply | Builtin | Constr | Case ->
      { cpu = 16_000L; mem = 100L }

let step_cost_of_kind = function
  | "var" -> cek_cost Var
  | "const" -> cek_cost Const
  | "lam" -> cek_cost Lam
  | "delay" -> cek_cost Delay
  | "force" -> cek_cost Force
  | "apply" -> cek_cost Apply
  | "builtin" -> cek_cost Builtin
  | "constr" -> cek_cost Constr
  | "case" -> cek_cost Case
  | "startup" -> startup_cost
  | _ -> { cpu = 0L; mem = 0L }

(* ------------------------------------------------------------------ *)
(* Machine sizes *)

let integer_size z =
  let bits = Z.numbits (Z.abs z) in
  let limbs = (bits + 63) / 64 in
  i64 (if limbs > 1 then limbs else 1)

let bytestring_size_of_len len =
  let words = (len + 7) / 8 in
  i64 (if words > 1 then words else 1)

let bytestring_size bs = bytestring_size_of_len (Bytes.length bs)
let string_size_of_len len = i64 (len / 4)
let string_size s = string_size_of_len (String.length s)
let unit_size = 0L
let bool_size = 0L

(** Data [I] atoms size by the CBOR-style encoding magnitude
    @z >= 0 ? z : -1 - z@ (probed on [pluc]: [serialiseData] of
    @I (-2^64)@ charges 1 word, @I (-(2^64)-1)@ charges 2 — unlike
    builtin integer arguments, which size by @|z|@). *)
let data_integer_words z =
  let mag =
    if Z.sign z >= 0 then z else Z.sub (Z.neg z) (Z.of_int 1)
  in
  let bits = Z.numbits mag in
  let limbs = (bits + 63) / 64 in
  i64 (if limbs > 1 then limbs else 1)

let rec data_size : U.data -> Int64.t = function
  | U.I z -> sat_add 4L (data_integer_words z)
  | U.B bs -> sat_add 4L (bytestring_size bs)
  | U.DataList ds ->
      sat_add 4L (List.fold_left (fun acc d -> sat_add acc (data_size d)) 0L ds)
  | U.Map pairs ->
      sat_add 4L
        (List.fold_left
           (fun acc (k, v) ->
             sat_add acc (sat_add (data_size k) (data_size v)))
           0L pairs)
  | U.Constr (_, fields) ->
      sat_add 4L
        (List.fold_left (fun acc d -> sat_add acc (data_size d)) 0L fields)

let rec data_node_count : U.data -> Int64.t = function
  | U.I _ | U.B _ -> 1L
  | U.DataList ds | U.Constr (_, ds) ->
      List.fold_left (fun acc d -> sat_add acc (data_node_count d)) 1L ds
  | U.Map pairs ->
      List.fold_left
        (fun acc (k, v) ->
          sat_add acc (sat_add (data_node_count k) (data_node_count v)))
        1L pairs

let rec const_size : U.constant -> Int64.t = function
  | U.Integer z -> integer_size z
  | U.ByteString bs -> bytestring_size bs
  | U.String s -> string_size s
  | U.Unit -> unit_size
  | U.Bool _ -> bool_size
  | U.Data d -> data_size d
  | U.List (_, xs) -> list_size xs
  | U.Pair (_, _, x, y) -> sat_add (const_size x) (const_size y)

and list_size xs =
  List.fold_left (fun acc c -> sat_add acc (const_size c)) 0L xs

let bitlen n = if n <= 0 then 0 else Z.numbits (Z.of_int n)
let value_lookup_coin_size outer max_inner = i64 (bitlen outer + bitlen max_inner)
let bls_g1_size bs = bytestring_size bs
let bls_g2_size bs = bytestring_size bs
let bls_ml_result_size bs = bytestring_size bs
let closure_size = 1L

let rec value_size : ER.value -> Int64.t = function
  | ER.VConst c -> const_size c
  | ER.VValue _ as v -> value_lookup_coin_size_of_value v
  | ER.VClosure _ | ER.VDelay _ | ER.VBuiltin _ -> closure_size
  | ER.VConstr (_, fields) -> constr_value_size fields
  | ER.VBlsG1 bs -> bls_g1_size bs
  | ER.VBlsG2 bs -> bls_g2_size bs
  | ER.VBlsMl bs -> bls_ml_result_size bs

and constr_value_size fields =
  List.fold_left (fun acc v -> sat_add acc (value_size v)) 1L fields

and value_lookup_coin_size_of_value : ER.value -> Int64.t = function
  | ER.VValue policies ->
      let max_inner =
        List.fold_left (fun n (_, vs) -> max n (List.length vs)) 0 policies
      in
      value_lookup_coin_size (List.length policies) max_inner
  | _ -> 0L

(* ------------------------------------------------------------------ *)
(* Per-builtin pricing at sizes (x, y, z). Coefficients are the pinned
   PlutusV3 array values, one arm per builtin; formula helpers above
   carry all the arithmetic. CPU is capped at [Int64.max_int] by the
   caller (per-builtin, as in [pluc_calculate_cost]). *)

let table (name : string) (x : Int64.t) (y : Int64.t) (z : Int64.t) :
    Int64.t * Int64.t =
  let added i s = lin i s (sat_add x y) in
  let subbed i s minimum =
    let diff =
      if Int64.compare x y >= 0 then Int64.sub x y else Int64.sub y x
    in
    imax (lin i s diff) (i64 minimum)
  in
  let yz_lin i s1 s2 =
    sat_add (lin i s1 y) (sat_mul (i64 s2) z)
  in
  let diag ~c00 ~c01 ~c02 ~c10 ~c11 ~c20 ~minimum first second =
    diag_compute ~c00 ~c01 ~c02 ~c10 ~c11 ~c20 ~minimum first second
  in
  let above_below ~c00 ~c01 ~c02 ~c10 ~c11 ~c20 ~minimum =
    diag ~c00 ~c01 ~c02 ~c10 ~c11 ~c20 ~minimum (imax x y) (imin x y)
  in
  let const_above ~constant ~c00 ~c01 ~c02 ~c10 ~c11 ~c20 ~minimum =
    if Int64.compare x y >= 0 then
      diag ~c00 ~c01 ~c02 ~c10 ~c11 ~c20 ~minimum x y
    else i64 constant
  in
  match name with
  | "addInteger" | "subtractInteger" ->
      (lin 100788 420 (imax x y), lin 1 1 (imax x y))
  | "multiplyInteger" ->
      (lin 90434 519 (sat_mul x y), added 0 1)
  | "divideInteger" ->
      ( above_below ~c00:123203 ~c01:7305 ~c02:(-900) ~c10:1716 ~c11:960
          ~c20:57 ~minimum:85848,
        subbed 0 1 1 )
  | "quotientInteger" ->
      ( const_above ~constant:85848 ~c00:123203 ~c01:7305 ~c02:(-900) ~c10:1716
          ~c11:960 ~c20:57 ~minimum:85848,
        subbed 0 1 1 )
  | "remainderInteger" ->
      ( const_above ~constant:85848 ~c00:123203 ~c01:7305 ~c02:(-900) ~c10:1716
          ~c11:960 ~c20:57 ~minimum:85848,
        lin 0 1 y )
  | "modInteger" ->
      ( above_below ~c00:123203 ~c01:7305 ~c02:(-900) ~c10:1716 ~c11:960
          ~c20:57 ~minimum:85848,
        lin 0 1 y )
  | "equalsInteger" -> (lin 51775 558 (imin x y), 1L)
  | "lessThanInteger" -> (lin 44749 541 (imin x y), 1L)
  | "lessThanEqualsInteger" -> (lin 43285 552 (imin x y), 1L)
  | "appendByteString" -> (added 1000 173, added 0 1)
  | "consByteString" -> (lin 72010 178 y, added 0 1)
  | "sliceByteString" -> (lin 20467 1 z, lin 4 0 z)
  | "lengthOfByteString" -> (22100L, 10L)
  | "indexByteString" -> (13169L, 4L)
  | "equalsByteString" ->
      ((if Int64.compare x y = 0 then lin 28755 75 x else 30623L), 1L)
  | "lessThanByteString" | "lessThanEqualsByteString" ->
      (lin 28999 74 (imin x y), 1L)
  | "sha2_256" -> (lin 270652 22588 x, 4L)
  | "sha3_256" -> (lin 1457325 64566 x, 4L)
  | "blake2b_256" -> (lin 201305 8356 x, 4L)
  | "blake2b_224" -> (lin 207616 8310 x, 4L)
  | "keccak_256" -> (lin 2261318 64571 x, 4L)
  | "ripemd_160" -> (lin 1964219 24520 x, 3L)
  | "verifyEd25519Signature" -> (lin 53384111 14333 y, 10L)
  | "verifyEcdsaSecp256k1Signature" -> (43053543L, 10L)
  | "verifySchnorrSecp256k1Signature" -> (lin 43574283 26308 y, 10L)
  | "appendString" -> (added 1000 59957, added 4 1)
  | "equalsString" ->
      ((if Int64.compare x y = 0 then lin 1000 60594 x else 39184L), 1L)
  | "encodeUtf8" -> (lin 1000 42921 x, lin 4 2 x)
  | "decodeUtf8" -> (lin 91189 769 x, lin 4 2 x)
  | "ifThenElse" -> (76049L, 1L)
  | "chooseUnit" -> (61462L, 4L)
  | "trace" -> (59498L, 32L)
  | "fstPair" -> (141895L, 32L)
  | "sndPair" -> (141992L, 32L)
  | "chooseList" -> (132994L, 32L)
  | "mkCons" -> (72362L, 32L)
  | "headList" -> (83150L, 32L)
  | "tailList" -> (81663L, 32L)
  | "nullList" -> (74433L, 32L)
  | "dropList" -> (lin 116711 1957 x, 4L)
  | "chooseData" -> (94375L, 32L)
  | "constrData" -> (22151L, 32L)
  | "mapData" -> (68246L, 32L)
  | "listData" -> (33852L, 32L)
  | "iData" -> (15299L, 32L)
  | "bData" -> (11183L, 32L)
  | "unConstrData" -> (24588L, 32L)
  | "unMapData" -> (24623L, 32L)
  | "unListData" -> (25933L, 32L)
  | "unIData" -> (20744L, 32L)
  | "unBData" -> (20142L, 32L)
  | "equalsData" -> (lin 898148 27279 (imin x y), 1L)
  | "mkPairData" -> (11546L, 32L)
  | "mkNilData" -> (7243L, 32L)
  | "mkNilPairData" -> (7391L, 32L)
  | "serialiseData" -> (lin 955506 213312 x, lin 0 2 x)
  | "andByteString" | "orByteString" | "xorByteString" ->
      (yz_lin 100181 726 719, lin 0 1 (imax y z))
  | "complementByteString" -> (lin 107878 680 x, lin 0 1 x)
  | "shiftByteString" -> (lin 158519 8942 x, lin 0 1 x)
  | "rotateByteString" -> (lin 159378 8813 x, lin 0 1 x)
  | "readBit" -> (95336L, 1L)
  | "writeBits" -> (lin 281145 18848 y, lin 0 1 x)
  | "replicateByte" -> (lin 180194 159 x, lin 1 1 x)
  | "countSetBits" -> (lin 107490 3298 x, 1L)
  | "findFirstSetBit" -> (lin 106057 655 x, 1L)
  | "integerToByteString" ->
      (quad 1293828 28716 63 z, if Int64.compare y 0L > 0 then y else lin 0 1 z)
  | "byteStringToInteger" -> (quad 1006041 43623 251 y, lin 0 1 y)
  | "expModInteger" ->
      (exp_mod_cpu ~c0:607153 ~c1:231697 ~c2:53144 x y z, lin 0 1 z)
  | "bls12_381_G1_add" -> (962335L, 18L)
  | "bls12_381_G1_neg" -> (267929L, 18L)
  | "bls12_381_G1_scalarMul" -> (lin 76433006 8868 x, 18L)
  | "bls12_381_G1_equal" -> (442008L, 1L)
  | "bls12_381_G1_compress" -> (2780678L, 6L)
  | "bls12_381_G1_uncompress" -> (52948122L, 18L)
  | "bls12_381_G1_hashToGroup" -> (lin 52538055 3756 x, 18L)
  | "bls12_381_G1_multiScalarMul" -> (lin 321837444 25087669 x, 18L)
  | "bls12_381_G2_add" -> (1995836L, 36L)
  | "bls12_381_G2_neg" -> (284546L, 36L)
  | "bls12_381_G2_scalarMul" -> (lin 158221314 26549 x, 36L)
  | "bls12_381_G2_equal" -> (901022L, 1L)
  | "bls12_381_G2_compress" -> (3227919L, 12L)
  | "bls12_381_G2_uncompress" -> (74698472L, 36L)
  | "bls12_381_G2_hashToGroup" -> (lin 166917843 4307 x, 36L)
  | "bls12_381_G2_multiScalarMul" -> (lin 617887431 67302824 x, 36L)
  | "bls12_381_millerLoop" -> (254006273L, 72L)
  | "bls12_381_mulMlResult" -> (2174038L, 72L)
  | "bls12_381_finalVerify" -> (333849714L, 1L)
  | "lengthOfArray" -> (231883L, 10L)
  | "listToArray" -> (lin 1000 24838 x, lin 7 1 x)
  | "indexArray" -> (232010L, 32L)
  | "insertCoin" -> (lin 356924 18413 x, lin 45 21 x)
  | "lookupCoin" -> (lin 219951 9444 x, 1L)
  | "unionValue" ->
      ( sat_add
          (sat_add (lin 1000 172116 x) (sat_mul 183150L y))
          (sat_mul 6L (sat_mul x y)),
        lin 24 21 (sat_add x y) )
  | "valueContains" ->
      ( const_above ~constant:213283 ~c00:618401 ~c01:28258 ~c02:0 ~c10:1998
          ~c11:0 ~c20:0 ~minimum:0,
        1L )
  | "valueData" -> (lin 1000 38159 x, lin 2 22 x)
  | "unValueData" -> (quad 1000 95933 1 x, lin 1 11 x)
  | "scaleValue" -> (lin 1000 277577 y, lin 12 21 y)
  | name ->
      invalid_arg ("Plutus_v3_cost_model: no cost model for builtin " ^ name)

let builtin_cost_by_name name ~x ~y ~z =
  let cpu, mem = table name x y z in
  { cpu = imin cpu smax64; mem }

(** Saturating [Z.t] → [Int64.t] conversion for size roles that carry
    a raw integer value (the [dropList] count, [replicateByte] count,
    [integerToByteString] width): clamps at [Int64.max_int]. *)
let z_to_int64_sat z =
  if Z.compare z (Z.of_int64 smax64) > 0 then smax64
  else if Z.sign z < 0 then 0L
  else Z.to_int64 z

let int_value = function
  | ER.VConst (U.Integer z) -> Some z
  | _ -> None

let bs_len_value = function
  | ER.VConst (U.ByteString bs) -> Some (Bytes.length bs)
  | ER.VBlsG1 bs | ER.VBlsG2 bs | ER.VBlsMl bs -> Some (Bytes.length bs)
  | _ -> None

let string_len_value = function
  | ER.VConst (U.String s) -> Some (String.length s)
  | _ -> None

let data_value = function
  | ER.VConst (U.Data d) -> Some d
  | _ -> None

let list_len_value = function
  | ER.VConst (U.List (_, xs)) -> Some (List.length xs)
  | _ -> None

let nth_opt l n = List.nth_opt l n
let iw_at args n =
  match nth_opt args n with
  | Some v -> (match int_value v with Some z -> integer_size z | None -> 0L)
  | None -> 0L

let bw_at args n =
  match nth_opt args n with
  | Some v -> (
      match bs_len_value v with
      | Some len -> bytestring_size_of_len len
      | None -> 0L)
  | None -> 0L

let su_at args n =
  match nth_opt args n with
  | Some v -> (
      match string_len_value v with
      | Some len -> string_size_of_len len
      | None -> 0L)
  | None -> 0L

let ds_at args n =
  match nth_opt args n with
  | Some v -> (match data_value v with Some d -> data_size d | None -> 0L)
  | None -> 0L

(** Argument-size roles, probed against [pluc --costs-stdout] with
    asymmetric sizes and otherwise following [costmodel.py]'s
    verified table. Roles beyond the Python table: the Chang unary
    hashes ([countSetBits]/[findFirstSetBits]/[ripemd_160]) charge
    bytestring words of argument 0; [verifyEd25519Signature] /
    [verifySchnorrSecp256k1Signature] charge words of the message
    (argument 1, their [linear_y]); [writeBits] charges words of the
    bytestring (x, memory) and the index-list length (y, CPU);
    [expModInteger] charges (base, exponent, modulus) word counts
    with [pluc]'s base>modulus half-charge in [table];
    [dropList] charges the count's absolute value, not its limbs. *)
let builtin_sizes (b : U.default_fun) (args : ER.value list) :
    Int64.t * Int64.t * Int64.t =
  let open U in
  match b with
  | AddInteger | SubtractInteger | MultiplyInteger | DivideInteger
  | QuotientInteger | RemainderInteger | ModInteger | EqualsInteger
  | LessThanInteger | LessThanEqualsInteger ->
      (iw_at args 0, iw_at args 1, 0L)
  | AppendByteString | EqualsByteString | LessThanByteString
  | LessThanEqualsByteString ->
      (bw_at args 0, bw_at args 1, 0L)
  | ConsByteString -> (iw_at args 0, bw_at args 1, 0L)
  | SliceByteString -> (0L, 0L, bw_at args 2)
  | Sha2_256 | Sha3_256 | Blake2b_256 | Blake2b_224 | Keccak_256
  | Ripemd_160 | CountSetBits | FindFirstSetBit | ComplementByteString
  | ShiftByteString | RotateByteString | DecodeUtf8 ->
      (bw_at args 0, 0L, 0L)
  | VerifyEd25519Signature | VerifySchnorrSecp256k1Signature ->
      (0L, bw_at args 1, 0L)
  | AndByteString | OrByteString | XorByteString ->
      (0L, bw_at args 1, bw_at args 2)
  | WriteBitByteString ->
      let list_len =
        match nth_opt args 1 with
        | Some v -> (
            match list_len_value v with Some n -> i64 n | None -> 0L)
        | None -> 0L
      in
      (bw_at args 0, list_len, 0L)
  | ReplicateByte ->
      let count_words =
        match nth_opt args 0 with
        | Some v -> (
            match int_value v with
            | Some z ->
                if Z.sign z <= 0 then 0L
                else
                  z_to_int64_sat (Z.div (Z.add z (Z.of_int 7)) (Z.of_int 8))
            | None -> 0L)
        | None -> 0L
      in
      (count_words, 0L, 0L)
  | IntegerToByteString ->
      let width_y =
        match nth_opt args 1 with
        | Some v -> (
            match int_value v with
            | Some z ->
                if Z.sign z <= 0 then 0L
                else z_to_int64_sat (Z.div (Z.add z (Z.of_int 7)) (Z.of_int 8))
            | None -> 0L)
        | None -> 0L
      in
      (0L, width_y, iw_at args 2)
  | ByteStringToInteger -> (0L, bw_at args 1, 0L)
  | ExpModInteger -> (iw_at args 0, iw_at args 1, iw_at args 2)
  | AppendString | EqualsString -> (su_at args 0, su_at args 1, 0L)
  | EncodeUtf8 -> (su_at args 0, 0L, 0L)
  | Bls12_381_G1_scalarMul | Bls12_381_G2_scalarMul ->
      (iw_at args 0, 0L, 0L)
  | Bls12_381_G1_hashToGroup | Bls12_381_G2_hashToGroup ->
      (bw_at args 0, 0L, 0L)
  | DropList ->
      let count =
        match nth_opt args 0 with
        | Some v -> (
            match int_value v with
            | Some z -> z_to_int64_sat (Z.abs z)
            | None -> 0L)
        | None -> 0L
      in
      (count, 0L, 0L)
  | SerialiseData -> (ds_at args 0, 0L, 0L)
  | EqualsData -> (ds_at args 0, ds_at args 1, 0L)
  | LookupCoin ->
      let size =
        match nth_opt args 2 with
        | Some v -> value_lookup_coin_size_of_value v
        | None -> 0L
      in
      (size, 0L, 0L)
  | UnValueData ->
      let nodes =
        match nth_opt args 0 with
        | Some v -> (
            match data_value v with Some d -> data_node_count d | None -> 0L)
        | None -> 0L
      in
      (nodes, 0L, 0L)
  | _ -> (0L, 0L, 0L)

let builtin_cost (b : U.default_fun) (args : ER.value list) : cost =
  if U.is_ffi_builtin b then
    invalid_arg
      (Printf.sprintf
         "FFI-E4001: Cardano Plutus V3 cost model refuses uplcrane \
          builtin %s (no on-chain cost exists)"
         (U.string_of_builtin b));
  let x, y, z = builtin_sizes b args in
  builtin_cost_by_name (U.string_of_builtin b) ~x ~y ~z
