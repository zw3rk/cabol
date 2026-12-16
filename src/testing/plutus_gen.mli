(** Plutus V3 domain generators and invariant-preserving shrinkers.

    Every generator here produces values satisfying the on-chain
    invariants by construction, and every shrink candidate keeps
    them:

    - {!value_map} is the canonical PV11 nested-map form: policies
      sorted ascending, token names sorted ascending within a
      policy, and no zero quantities anywhere. Shrinking drops
      non-ADA policies/tokens first, then shrinks quantities
      toward [1]/[0] (dropping the entry at [0]).
    - {!validity_range} finite bounds always satisfy
      [lower <= upper]; shrinking moves each bound toward the
      other (and lower toward [0]) without ever inverting them.
    - Hashes ([PubKeyHash]/[PolicyId]) keep their fixed 28-byte
      length while byte values shrink toward [0x00].
    - User [Constr] records/variants shrink field-by-field and
      variant tags downward. *)

open Cabol_uplc

(** Canonical PV11 [Value] map: [(policy, [(token, qty)])] sorted
    by policy then token, quantities non-zero. ADA is policy
    [""], token [""]. *)
type value_map = (bytes * (bytes * Z.t) list) list

val value_empty : value_map

val normalize_value : value_map -> value_map
(** Sort, merge duplicate keys, drop zero quantities and empty
    policies. *)

val is_canonical_value : value_map -> bool

val ada_of_value : value_map -> Z.t

val value_with_ada : Z.t -> value_map
(** ADA-only map (empty when the amount is zero). *)

val value_to_data : value_map -> Uplc_ast.data

val gen_value : value_map Gen.t
(** ADA quantity in [[0, 2_000_000]], up to two extra policies with
    up to two tokens each, quantities in [[0, 100]]. *)

val gen_hash28 : bytes Gen.t
(** Fixed 28-byte hash, byte values shrink toward [0x00]. *)

val gen_pkh : bytes Gen.t

val gen_policy_id : bytes Gen.t

(** One interval bound: [-inf], a finite POSIX-ms time with its
    closure flag, or [+inf]. *)
type bound = Neg_inf | Finite of Z.t * bool | Pos_inf

type validity_range = { lower : bound; upper : bound }

val validity_ok : validity_range -> bool
(** [true] when finite bounds satisfy [lower <= upper]. *)

val gen_validity_range : unit -> validity_range Gen.t
(** Finite [[l, u]] with [l] in [[0, 2000]] and [u] in [[l, l+2000]];
    shrinking preserves [lower <= upper]. *)

val gen_validity_range_with_deadline :
  deadline:Z.t -> validity_range Gen.t
(** Finite bounds straddling [deadline] ([lower] in
    [[deadline-1000, deadline+1000]], [upper] in [[lower, lower+2000]]),
    shrinking toward [deadline ± 1] while keeping [lower <= upper]. *)

type tx_out = {
  address : bytes; (** 28-byte payment key hash *)
  value : value_map;
  datum : Uplc_ast.data option;
}

val gen_tx_out : tx_out Gen.t

type script_context = {
  tx_id : bytes;
  signatories : bytes list;
  validity : validity_range;
  outputs : tx_out list;
  inputs : tx_out list;
  fee : Z.t;
  mint : value_map;
  datum : Uplc_ast.data option;
  redeemer : Uplc_ast.data;
}

val context_to_data : script_context -> Uplc_ast.data
(** Spending [ScriptContext] Data in the real PV3 layout (16-field
    TxInfo, spending ScriptInfo with [Just]/[Nothing] datum). *)

(** User-defined [Constr] generators. *)

val gen_constr : tag:int -> Uplc_ast.data Gen.t list -> Uplc_ast.data Gen.t
(** Fixed-tag constructor; fields shrink independently. *)

val gen_variant :
  (int * Uplc_ast.data Gen.t list) list -> Uplc_ast.data Gen.t
(** Variant choice; branches are tried in ascending tag order when
    shrinking (tags move downward first). The list is sorted by
    tag internally. *)

val gen_data : depth:int -> Uplc_ast.data Gen.t
(** Bounded [I]/[B]/[Constr]/[DataList]/[Map] data; [depth <= 0]
    yields only [I]/[B]. *)
