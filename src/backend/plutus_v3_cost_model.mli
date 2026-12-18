(** Cardano-exact Plutus V3 (Conway/Chang + PV11) ExBudget cost model.

    Every coefficient is pinned to the 350-integer [PlutusV3] array in
    [comparison/v3-bench/protocol-parameters.json] (index order in
    [scripts/cost/costmodel_index.json]; the same derivation as
    [scripts/cost/costmodel.py], whose formulas port
    [pluc_calculate_cost]: saturating 64-bit add/mul, CPU capped at
    [Int64.max_int] per builtin, memory uncapped in [pluc] and
    saturated at [Int64.max_int] here).

    All arithmetic is [Int64.t]-based internally. That is load-bearing
    for the browser build: under [js_of_ocaml] a native [int] is
    32-bit, while Plutus CPU budgets legitimately exceed 2^31, so
    native and [.bc.js] results agree bit-for-bit with no overflow.
    Sizes are nevertheless computed from [Z.t] integers and byte
    lengths, then widened. *)

type cost = {
  cpu : Int64.t;
  mem : Int64.t;
}

(** Saturating unsigned-64-style arithmetic on non-negative [Int64.t]
    values (saturates at [Int64.max_int]). Exported for tests. *)
val sat_add : Int64.t -> Int64.t -> Int64.t

val sat_mul : Int64.t -> Int64.t -> Int64.t

(** CEK machine steps. [Error] costs @(0,0)@: the pinned table has no
    error step and [pluc] prints no cost line for a failing run (the
    same convention as [costmodel.py]'s [TRACE_STEP_TO_CEK]). *)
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

val startup_cost : cost
(** @(100, 100)@, charged once per evaluation. *)

val cek_cost : cek_step -> cost
(** Per-step CEK costs: startup 100/100; every other entered node
    16_000 CPU / 100 memory; [Error] 0/0. *)

val step_cost_of_kind : string -> cost
(** Map an [Eval_reference.step_name] to its CEK cost; unknown kinds
    cost 0. *)

(** {1 Machine sizes ([ExMemoryUsage]), probed against [pluc]} *)

val integer_size : Z.t -> Int64.t
(** 64-bit limbs of @|z|@, minimum 1. *)

val bytestring_size_of_len : int -> Int64.t
(** @max 1 ((len + 7) / 8)@. *)

val bytestring_size : bytes -> Int64.t

val string_size_of_len : int -> Int64.t
(** UTF-8 byte length @// 4@ (no minimum). *)

val string_size : string -> Int64.t

val unit_size : Int64.t
(** 0: unit values occupy no machine words. *)

val bool_size : Int64.t
(** 0: booleans occupy no machine words. *)

val data_size : Cabol_uplc.Uplc_ast.data -> Int64.t
(** @4 + content@ per node: atoms add their integer/bytestring words
    (an empty bytestring therefore costs @4 + 1@), containers add
    their children; a [Constr] tag adds 0 and a [Map] pair adds both
    children. [I] atoms size by CBOR encoding magnitude
    (@z >= 0 ? z : -1 - z@ limbs, probed on [pluc]), unlike builtin
    integer arguments which size by @|z|@. *)

val data_node_count : Cabol_uplc.Uplc_ast.data -> Int64.t
(** 1 per node (PV11 [DataNodeCount]): the size [unValueData]
    charges, independent of atom payloads. *)

val const_size : Cabol_uplc.Uplc_ast.constant -> Int64.t
(** Machine size of a constant: the atom rules above, [Data] via
    [data_size], lists/pairs by summing element sizes. *)

val list_size : Cabol_uplc.Uplc_ast.constant list -> Int64.t
(** Sum of element machine sizes. *)

val value_lookup_coin_size : int -> int -> Int64.t
(** PV11 [ValueMaxDepth]: @bitlen(outer) + bitlen(max_inner)@ where
    @bitlen(0) = 0@ and @bitlen(n) = floor(log2 n) + 1@ for @n > 0@;
    [outer] is the number of policies, [max_inner] the largest token
    count under any policy. *)

val bls_g1_size : bytes -> Int64.t
(** Machine size of a compressed G1 encoding: bytestring words of
    its byte length (48 bytes → 6). *)

val bls_g2_size : bytes -> Int64.t
(** Machine size of a compressed G2 encoding (96 bytes → 12). *)

val bls_ml_result_size : bytes -> Int64.t
(** Machine size of an [MlResult] encoding: bytestring words. *)

val closure_size : Int64.t
(** 1 for closures, delays and partial builtins. *)

val constr_value_size : Eval_reference.value list -> Int64.t
(** 1 plus the sum of field machine sizes ([value_size]). *)

val value_size : Eval_reference.value -> Int64.t
(** Machine size of an evaluator value: constants via [const_size],
    native [Value] via its [lookupCoin] size, BLS values via their
    encodings, closures/delays/builtins 1, [VConstr] via
    [constr_value_size]. Only [lookupCoin] among the priced builtins
    consumes a [Value] size, and it uses
    [value_lookup_coin_size_of_value]. *)

val value_lookup_coin_size_of_value : Eval_reference.value -> Int64.t
(** [ValueMaxDepth] of a native [VValue] argument (0 for other
    shapes, whose saturation fails in the evaluator anyway). *)

(** {1 Builtin pricing} *)

val builtin_cost_by_name :
  string -> x:Int64.t -> y:Int64.t -> z:Int64.t -> cost
(** Price a saturated builtin by its [pluc]/cost-model name at
    argument machine sizes @(x, y, z)@. Covers all 101 pinned
    builtins (including PV11 [insertCoin]/[unionValue]/[valueContains]/
    [scaleValue]/[valueData], the array builtins and the BLS
    multi-scalar multiplications, which have no [default_fun] in-tree
    yet). Unknown names raise [Invalid_argument]. For [expModInteger],
    @x@ is the base size, @y@ the exponent size and @z@ the modulus
    size (see the .ml for the probed base>m rule). *)

val builtin_sizes :
  Cabol_uplc.Uplc_ast.default_fun ->
  Eval_reference.value list ->
  Int64.t * Int64.t * Int64.t
(** The @(x, y, z)@ machine sizes a saturated call charges, mapped
    from argument values by the probed role table (see
    [scripts/cost/costmodel.py] and the .ml comments). Arguments of
    an unexpected shape contribute 0: saturation then fails in the
    evaluator and [pluc] prints no cost for failing runs. *)

val builtin_cost :
  Cabol_uplc.Uplc_ast.default_fun -> Eval_reference.value list -> cost
(** Price a saturated builtin call from its argument values. This is
    the saturation charge only; the [Builtin] term's own CEK step is
    charged separately by the machine. *)
