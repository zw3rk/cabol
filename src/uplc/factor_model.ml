(** Shared flat bit-cost model and fee prices for UPLC code factoring.

    Lane 43 split this out of [Optimize] so the O3 factoring pass and the
    post-factor sharing pass ([Share_post_factor]) decide on literally one
    cost model: flat bit widths ([factor_flat_bits]), the pinned fee prices
    and the measured call/binding step costs. Moved verbatim; no semantic
    change. *)

open Uplc_ast

(** 7-bit-group natural width from the flat model (one byte minimum). *)
let factor_nat_bits n =
  let bits = ref 8 in
  let m = ref n in
  while !m >= 128 do
    m := !m lsr 7;
    bits := !bits + 8
  done;
  !bits

(** Flat type-tag node count: 1 per base type, list adds 2, pair adds 3. *)
let rec factor_ty_nodes = function
  | TyInteger | TyByteString | TyString | TyUnit | TyBool | TyData -> 1
  | TyList ety -> 2 + factor_ty_nodes ety
  | TyPair (a, b) -> 3 + factor_ty_nodes a + factor_ty_nodes b

(** Flat type width in bits: 5 per node plus 1 (measured vs pluc). *)
let factor_ty_bits ty = (5 * factor_ty_nodes ty) + 1

(** Zigzag for flat integer scalars. *)
let factor_zz v = if Z.sign v >= 0 then Z.shift_left v 1 else Z.sub (Z.shift_left (Z.neg v) 1) Z.one

(** 7-bit LE group count (one byte minimum). *)
let factor_nat_groups x =
  let n = ref 1 in
  let m = ref x in
  while Z.compare !m (Z.of_int 128) >= 0 do
    m := Z.shift_right !m 7;
    incr n
  done;
  !n

(** Compact integer value bits after the form marker, by magnitude
    (mag = v if v >= 0 else -v-1): 9/17/25/33 bits at mag < 64/8192/2^20/2^27.
    Measured vs pluc (see factor-r2 model). Refuses (fails) beyond huge. *)
let factor_compact_int_bits v =
  let mag = if Z.sign v >= 0 then v else Z.sub (Z.neg v) Z.one in
  if Z.compare mag (Z.of_int 64) < 0 then 9
  else if Z.compare mag (Z.of_int 8192) < 0 then 17
  else if Z.compare mag (Z.of_int 1048576) < 0 then 25
  else if Z.compare mag (Z.of_int 134217728) < 0 then 33
  else failwith "factor_compact_int_bits: magnitude too large"

(** CBOR integer length in bytes (PlutusData deterministic encoding). *)
let factor_cbor_int_len v =
  let m = if Z.sign v >= 0 then v else Z.sub (Z.neg v) Z.one in
  if Z.compare m (Z.of_int 24) < 0 then 1
  else if Z.compare m (Z.of_int 256) < 0 then 2
  else if Z.compare m (Z.of_int 65536) < 0 then 3
  else if Z.compare m (Z.of_int 4294967296) < 0 then 5
  else if Z.compare m (Z.of_string "18446744073709551616") < 0 then 9
  else
    let nb = (Z.numbits m + 7) / 8 in
    2 + (1 + nb)

(** CBOR bytestring length in bytes (PlutusData chunked at 64). *)
let factor_cbor_bs_len n =
  if n <= 23 then 1 + n
  else if n <= 64 then 2 + n
  else
    let k = (n + 63) / 64 in
    let r = n mod 64 in
    2 + n + (2 * k) - (if 1 <= r && r <= 23 then 1 else 0)

(** CBOR length in bytes of PlutusData (definite forms with separators). *)
let rec factor_cbor_len = function
  | I v -> factor_cbor_int_len v
  | B b -> factor_cbor_bs_len (Bytes.length b)
  | Map ps ->
      let n = List.length ps in
      let h = if n < 24 then 1 else if n < 256 then 2 else if n < 65536 then 3 else 5 in
      h + List.fold_left (fun acc (a, b) -> acc + factor_cbor_len a + factor_cbor_len b) 0 ps
  | DataList xs ->
      if xs = [] then 1
      else 2 + List.fold_left (fun acc x -> acc + factor_cbor_len x) 0 xs
  | Constr (t, fs) ->
      let taglen =
        if Z.compare t (Z.of_int 7) < 0 then 2
        else if Z.compare t (Z.of_int 128) < 0 then
          let ct = 1280 + (Z.to_int (Z.sub t (Z.of_int 7))) in
          if ct < 256 then 2 else 3
        else 2 + 1 + factor_cbor_int_len t
      in
      if fs = [] then taglen + 1
      else taglen + 2 + List.fold_left (fun acc x -> acc + factor_cbor_len x) 0 fs

(** CBOR total with 0xff separators every 255 content bytes. *)
let factor_cbor_total d =
  let c = factor_cbor_len d in
  if c >= 1 then c + ((c - 1) / 255) else c

(** Flat chunked-blob width in bits for n content bytes (8-bit end mark). *)
let factor_chunks_bits n =
  if n = 0 then 8
  else
    let full, rem = n / 255, n mod 255 in
    (full * (8 + (8 * 255))) + (if rem > 0 then 8 + (8 * rem) else 0) + 8

(** Scalar bare widths (list/pair elements): int groups, bool 1, unit 0. *)
let factor_bare_bits ty v =
  match ty, v with
  | TyInteger, Integer z -> 8 * factor_nat_groups (factor_zz z)
  | TyBool, Bool _ -> 1
  | TyUnit, Unit -> 0
  | _ -> failwith "factor_bare_bits: non-scalar element"

(** Chunked-blob element width (bytestring/string/data). *)
let factor_blob_bits ty v =
  match ty, v with
  | TyData, Data d -> 8 + (8 * factor_cbor_total d) + 8
  | (TyByteString, ByteString b) -> factor_chunks_bits (Bytes.length b)
  | (TyString, String s) -> factor_chunks_bits (String.length s)
  | _ -> failwith "factor_blob_bits: shape mismatch"

(** Pair element-shape markers (measured vs pluc, see factor-r2 model).
    Returns [(m1, m2)] widths in bits for the two separators. *)
let factor_pair_markers pctx s1 s2 =
  let m1 =
    match pctx with
    | `Scalar -> (match s2 with `List -> 8 | `Pair -> 6 | _ -> 2)
    | `List -> (match s2 with `List -> 5 | `Pair -> failwith "pair marker" | _ -> 7)
    | `Nested -> 8
  in
  let m2 =
    match pctx with
    | `Scalar -> (
        match s1 with
        | `Integer | `Unit -> 2
        | `Bool -> 1
        | `List | `Pair -> 6
        | `Chunked -> 8)
    | `List -> 8
    | `Nested -> 8
  in
  (m1, m2)

(** Element shape class for marker selection. *)
let factor_eshape = function
  | TyByteString | TyString | TyData -> `Chunked
  | TyInteger -> `Integer
  | TyBool -> `Bool
  | TyUnit -> `Unit
  | TyList _ -> `List
  | TyPair _ -> `Pair

(** Flat width in bits of a list value (without con tag/ty). *)
let rec factor_list_bits ty vs top =
  match vs with
  | [] -> 0
  | _ ->
      let ety = match ty with TyList e -> e | _ -> failwith "list ty" in
      let total = ref 0 in
      List.iteri
        (fun i e ->
          let first = top && i = 0 in
          let eb =
            match factor_eshape ety with
            | `Chunked -> (if first then 3 else 7) + factor_blob_bits ety e
            | `Pair -> (
                match (ety, e) with
                | TyPair (t1, t2), Pair (_, _, c1, c2) ->
                    factor_pair_bits t1 t2 c1 c2 `List
                | _ -> failwith "pair elem")
            | `List -> (
                match e with
                | List (t, vs) -> factor_list_bits t vs false
                | _ -> failwith "list elem")
            | _ -> factor_bare_bits ety e
          in
          total := !total + 1 + eb)
        vs;
      !total + 1

(** Flat width in bits of a pair value (without con tag/ty). *)
and factor_pair_bits t1 t2 c1 c2 pctx =
  let s1 = factor_eshape t1 in
  let s2 = factor_eshape t2 in
  let m1, m2 = factor_pair_markers pctx s1 s2 in
  let b1 =
    match s1 with
    | `Chunked -> m1 + factor_blob_bits t1 c1
    | `Pair -> (
        match (t1, c1) with
        | TyPair (u1, u2), Pair (_, _, d1, d2) ->
            if pctx <> `Scalar then failwith "pair ctx";
            6 + factor_pair_bits u1 u2 d1 d2 `Nested
        | _ -> failwith "pair elem")
    | `List -> (
        match c1 with
        | List (t, vs) -> factor_list_bits t vs false
        | _ -> failwith "list elem")
    | (`Integer | `Bool | `Unit) -> factor_bare_bits t1 c1
  in
  let b2 =
    match s2 with
    | `Chunked -> m2 + factor_blob_bits t2 c2
    | `Pair -> (
        match (t2, c2) with
        | TyPair (u1, u2), Pair (_, _, d1, d2) ->
            if pctx <> `Scalar then failwith "pair ctx";
            6 + factor_pair_bits u1 u2 d1 d2 `Nested
        | _ -> failwith "pair elem")
    | `List -> (
        match c2 with
        | List (t, vs) -> factor_list_bits t vs false
        | _ -> failwith "list elem")
    | (`Integer | `Bool | `Unit) -> factor_bare_bits t2 c2
  in
  b1 + b2

(** Constant width in bits, following the measured flat model (no Marshal:
    integers use compact widths, structured constants use type-driven
    element widths with separators). Falls back to a conservative small
    size on shapes outside the model so candidates are never inflated. *)
let factor_const_bits = function
  | Integer v -> (
      try 8 + factor_compact_int_bits v
      with Failure _ -> 10 + (8 * factor_nat_groups (factor_zz v)))
  | ByteString b -> 4 + factor_ty_bits TyByteString + 6 + factor_chunks_bits (Bytes.length b)
  | String s -> 4 + factor_ty_bits TyString + 6 + factor_chunks_bits (String.length s)
  | Bool _ -> 4 + factor_ty_bits TyBool + 1
  | Unit -> 4 + factor_ty_bits TyUnit
  | Data d -> (
      try 4 + factor_ty_bits TyData + 6 + 8 + (8 * factor_cbor_total d) + 8
      with Failure _ -> 32)
  | List (ty, cs) -> (
      try 4 + factor_ty_bits (TyList ty) + factor_list_bits (TyList ty) cs true
      with Failure _ -> 32)
  | Pair (t1, t2, c1, c2) -> (
      try 4 + factor_ty_bits (TyPair (t1, t2)) + factor_pair_bits t1 t2 c1 c2 `Scalar
      with Failure _ -> 32)

(** Estimated flat width in bits of a term. Bound variables use their
    de Bruijn depth (free variables count 12 bits: tag plus one index
    byte); this is an estimator for profitability ranking, not the
    encoder. *)
let factor_flat_bits term =
  let rec go env = function
    | TLocated (_, t) -> go env t
    | Var (DeBruijn i) -> 4 + factor_nat_bits i
    | Var (Name _ as name) -> (
        match index_of name env 0 with
        | Some d -> 4 + factor_nat_bits d
        | None -> 12)
    | Lambda (name, body) -> 4 + go (name :: env) body
    | Apply (f, x) -> 4 + go env f + go env x
    | Delay t -> 4 + go env t
    | Force t -> 4 + go env t
    | Constant c -> factor_const_bits c
    | Builtin _ -> 11
    | Error -> 4
    | Constr (tag, fields) ->
        (* 4-bit tag 8 + nat tag + Elist (1 bit per field + terminator). *)
        let nat_bits =
          if tag < 0 then 8 else 8 * factor_nat_groups (Z.of_int tag)
        in
        let fields_bits = List.fold_left (fun acc f -> acc + 1 + go env f) 0 fields in
        4 + nat_bits + fields_bits + 1
    | Case (scrutinee, branches) ->
        let branch_bits =
          List.fold_left (fun acc b -> acc + go env b) 0 branches
        in
        5 + List.length branches + go env scrutinee + branch_bits
  and index_of name env depth =
    match env with
    | [] -> None
    | binder :: rest ->
        if binder = name then Some depth else index_of name rest (depth + 1)
  in
  go [] term

(** Minimum subtree width for a factoring candidate (8 bytes: the same
    floor the duplicate-byte census uses). *)
let min_factor_bits = 64

(** Fee prices from the pinned protocol parameters (see
    scripts/cost/fee.py): one script byte 44 lovelace, one CEK step
    16,000 CPU + 100 memory. *)
let factor_lovelace_per_byte = 44.0

(** Lovelace per added CEK step: 16,000 CPU at 0.0000721 plus 100
    memory at 0.0577, i.e. 6.9236 (the exact pinned figure; the
    review shorthand 6.9 would undercharge). *)
let factor_lovelace_per_cek_step =
  (16000.0 *. 0.0000721) +. (100.0 *. 0.0577)

(** Typical-transaction policy (user decision 2026-10-24): factor
    inside list walks and other re-entered code when the bytes saved
    cover the added steps for up to N = 32 iterations per loop
    level. Transactions whose walked lists stay within that size
    always pay less; much larger batches may pay slightly more.
    Documented in USAGE.md and
    lode/language-family/cost-autoresearch-2026-10-13/PLAN.md. *)
let factor_typical_loop_iterations = 32

(** R7 (R4-F4, controller ruling 2026-10-24): a level's step body is
    charged 33 contacts per evaluation of the Z site: 32 iterations
    plus the terminal contact (a 32-element list walk evaluates the
    body 33 times: once per element plus once for the empty tail).
    Nested levels multiply (33 x 33). Never redefine the batch as 31
    elements and never infer data bounds. *)
let factor_loop_contacts = 33

(** Machine steps added per call of a [k]-parameter shared
    definition, measured with the fixed pluc for k = 1..8
    (factor-r4 callsteps: cpu_delta/16000 = mem_delta/100 = 3k
    exactly, values equal): three CEK steps per parameter level
    (apply, beta, variable lookup). Closed bodies take one dummy
    unit parameter, so callers always pass at least one argument. *)
let factor_steps_per_call params = 3 * params

(** Machine steps for the shared definition's own binding: the
    definition sits just inside the prelude and evaluates once per
    script run (apply the value, beta-bind the name, look the name
    up): 3 CEK steps, measured with the fixed pluc (factor-r4
    callsteps fit: binding 3 exactly for every k = 1..8). Charged
    once, in every profitability branch including the closed-body
    dummy-parameter case. *)
let factor_defn_binding_steps _params = 3
