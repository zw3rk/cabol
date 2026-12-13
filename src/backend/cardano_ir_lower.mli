(** Wave 1 Phase 1A — lowering [Cardano_ir] to CPS.

    Single lowering path: [Cardano_ir.program] → [Cps_ast.program] →
    [Compile.compile_from_cps] under [Backend_input.No_fields].
    [compile] below is the caller-facing entry (OCaml forbids cyclic
    compilation units, so it lives here rather than in [Cardano_ir]). *)

(** Physical shapes declared by CABOL LINKAGE. A missing child check
    still occupies its position in a tagged record. *)
type data_shape =
  | Scalar of Cardano_ir.ty
  | Record of int * data_shape option list
  | Optional of data_shape
  | Items of int option * data_shape
  | Time_range

type cabol_layout = {
  entry : Cardano_ir.span;
  tx_fields : (int * data_shape) list;
  redeemer_shape : data_shape option;
  info_fields : (int * data_shape) list;
}

(** Lower a validated program to CPS. Returns validation diagnostics
    ([Error]) without invoking the backend. Post-validation internal
    failures are returned as [CIR-E-LOWER] diagnostics, never raised.

    Hygiene: every user binder is alpha-renamed to a fresh [cir_<name>_<n>]
    CPS variable. Multi-use sites jump to [cirjoin_k_<n>] joins (emitted
    once by codegen) instead of copying the caller continuation.

    [?canonical_txout_values] (default [false]) opts into PV11
    [unValueData] and [lookupCoin] for output and resolved-input asset
    projections. Use only for a canonical Value ABI. It rejects zero
    quantities, missing inner entries, out-of-order or duplicate keys
    and out-of-range keys or quantities, even outside the requested
    policy. It does not change mint or arbitrary map lookups.

    [?debug_labels] (default [false]) makes every error term first
    [trace "<message> @<file>:<line>"], so a reject can be attributed to
    the check that fired. It is for the test battery only: it changes the
    artifact and is never a deployable build. Labels are exact at [-O1];
    [-O3] hoists the (total) [trace] calls out of their branches. *)
val lower_program :
  ?canonical_txout_values:bool ->
  ?debug_labels:bool ->
  ?cabol_checks:Cabol_common.Check_policy.t ->
  ?cabol_layout:cabol_layout ->
  ?context_free:bool ->
  Cardano_ir.program ->
  (Cabol_cps.Cps_ast.program, Diagnostic.t list) result

(** TxInfo field indices (Plutus V3 positions) read anywhere in the program,
    sorted. Evidence for the decode-once preamble: every index here is
    projected exactly once at validator entry. *)
val needed_txinfo_fields : Cardano_ir.program -> int list

(** Compile a program end to end (validate → lower → backend).

    [?params] supplies valued leading [script_params] (applied pre-opt;
    hash-after-apply deployable). Unvalued parameters keep the curried
    audit form with a [BE-PARAM-AUDIT] warning. Unknown [?params] names
    are a hard [CIR-E-PARAM] error. [?requested_optimization] selects the
    CPS/UPLC level for this call. Source Map v3 emission is always on.
    [?debug_labels] and [?canonical_txout_values] are as for [lower_program]. *)
val compile :
  ?canonical_txout_values:bool ->
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?params:(string * Cabol_uplc.Uplc_ast.data) list ->
  ?debug_labels:bool ->
  ?cabol_checks:Cabol_common.Check_policy.t ->
  ?cabol_layout:cabol_layout ->
  ?context_free:bool ->
  Backend_config.t ->
  Cardano_ir.program ->
  (Compile.compile_outcome, Diagnostic.t list)
    result
