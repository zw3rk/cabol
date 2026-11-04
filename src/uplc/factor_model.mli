(** Shared flat bit-cost model and fee prices for UPLC code factoring.

    See [Factor_model] for provenance. Exposes only what the O3 passes
    and their tests decide on; the estimator internals stay private. *)

val factor_flat_bits : Uplc_ast.term -> int
(** Estimated flat width in bits of a term. Bound variables use their
    de Bruijn depth (free variables count 12 bits); an estimator for
    profitability ranking, not the encoder. *)

val min_factor_bits : int
(** Minimum subtree width for a factoring candidate (8 bytes). *)

val factor_lovelace_per_byte : float
(** Pinned script-byte price (44 lovelace per byte). *)

val factor_lovelace_per_cek_step : float
(** Pinned CEK-step price (6.9236 lovelace per step). *)

val factor_typical_loop_iterations : int
(** Typical-transaction policy bound (user decision 2026-10-24). *)

val factor_loop_contacts : int
(** Round-7 correction (R4-F4): 33 contacts per loop level. *)

val factor_steps_per_call : int -> int
(** Measured added CEK steps per call of a [k]-parameter shared
    definition: 3k. *)

val factor_defn_binding_steps : int -> int
(** Measured added CEK steps for the shared definition's own binding:
    3, charged once. *)
