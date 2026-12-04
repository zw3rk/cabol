(** AdaBasic residual — bounded list-walk sum under BE-009 (W6, ABAS-3/4).

    Residual counterpart to [Basic_ir]'s host-folded FOR: emits real list
    builtins (mkNilData / iData / mkCons / headList / tailList / unIData)
    plus [PAdd]/[PLte], so the sum is reduced at UPLC runtime and BE-009
    [Eval_reference] observationally accepts/rejects on the on-chain walk. *)

(** Maximum number of list elements the residual walk unrolls. *)
val max_n : int

(** Stable default reject message (prefix [ABAS-RESIDUAL:]). *)
val default_reject_message : string

(** Bounded integer list fixture for the residual sum walk. *)
type t = {
  name : string;
  items : int list;
}

(** Build a [t] with a length check ([Error] when length > [max_n]). *)
val make : name:string -> int list -> (t, string) result

(** Build the residual list-walk-sum CPS program.

    Accept (sum ≥ [threshold]) → [THalt unit]; reject → [TError]. The sum
    is reduced at UPLC runtime via list builtins — no host fold. *)
val compile_bounded_sum_residual :
  ?reject_message:string -> threshold:int -> t -> Cabol_cps.Cps_ast.program

(** Compile a residual [t] through the pure backend ([No_fields], Spending).
    [reject_message] threads into the CPS error term. *)
val compile_outcome :
  ?reject_message:string ->
  threshold:int ->
  t -> Cabol_backend.Compile.compile_outcome

(** [compile_outcome] with an explicit optimization request for this call. *)
val compile_outcome_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?reject_message:string ->
  threshold:int ->
  t -> Cabol_backend.Compile.compile_outcome

(** BE-009 observational: compile then [Eval_reference.evaluate_validator].

    Accept → unit success; reject → [Failure]. [reject_message] threads into
    the CPS error term so a [Residual_sum] IR node can carry its own message. *)
val evaluate :
  ?reject_message:string ->
  threshold:int ->
  t -> Cabol_backend.Eval_reference.t

(** [evaluate] with an explicit optimization request for this call. *)
val evaluate_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?reject_message:string ->
  threshold:int ->
  t -> Cabol_backend.Eval_reference.t

(** Convenience single-element fixture. *)
val singleton : name:string -> x:int -> t

(* ========================================================================== *)
(* W10 — residual bounded FOR stand-in (range → residual list walk)            *)
(* ========================================================================== *)

(** Inclusive integer range [from_i..to_i] as an [int list].

    Returns [] when [from_i > to_i] (empty range). This is the residual
    integer list a [FOR i = lo TO hi] walk sums at UPLC runtime. *)
val range : int -> int -> int list

(** Build a [t] from an inclusive FOR range [from_i..to_i]. Length-checked
    against [max_n] via [make]. Returns [Error] when the range length exceeds
    [max_n]. *)
val make_for : name:string -> from_i:int -> to_i:int -> (t, string) result

(** Build the residual bounded FOR CPS program (W10).

    The residual list is the inclusive range [from_i..to_i]; the compiled CPS
    is identical to [compile_bounded_sum_residual] over that range. The sum
    reductions and threshold ([PLte]) happen at UPLC runtime, so BE-009
    [Eval_reference] must walk the range to decide accept (halt unit) vs
    reject (error term). [threshold] is the integer the summed range must
    reach to accept (sum ≥ threshold). *)
val compile_bounded_for_residual :
  ?reject_message:string -> threshold:int -> t -> Cabol_cps.Cps_ast.program

(* ========================================================================== *)
(* T12 / X6 — recursive (Z-combinator) FOR residual path (N may exceed 8)      *)
(* ========================================================================== *)

(** Stable default reject message for the X6 recursive FOR residual (prefix
    [ABAS-RESIDUAL:]). The substrate X6 walk has its own
    [CABOL-RESIDUAL-LIST-REC:] default; this FE default keeps the
    [ABAS-RESIDUAL:] prefix when an AdaBasic caller does not pass one. *)
val default_for_rec_reject_message : string

(** Compile the X6 recursive FOR residual through substrate X6.

    The {e recursive} counterpart of [compile_bounded_for_residual] (W10,
    N≤8 unroll): lowers through the substrate X6 Z-combinator walk
    ([Cabol_backend.Residual_list_rec.compile_sum]) so the emitted UPLC walks
    the inclusive range [from_i..to_i] with a single recursive
    ([VBuiltin "fix"]) loop. N may exceed the historic [max_n = 8] unroll
    bound — that is the point of X6.

    The walk body is substrate X6, whose backend [config] stamps
    [language_id = "cabol"] (see [Residual_list_rec]). This FE wrapper does
    {e not} re-stamp: re-stamping would require a backend edit, because X6
    builds its own [Backend_config.t] internally and
    [recursive_sum_program] is not exposed for FE-side re-config. The emitted
    artifacts therefore carry [language_id = "cabol"] on the walk body —
    documented honestly here rather than silently stamped [adabasic]. This
    path is {e separate} from the W10 unrolled [compile_bounded_for_residual]
    and does not touch [max_n]. [threshold] is the integer the summed range
    must reach to accept (sum ≥ threshold). *)
val compile_for_residual_rec :
  ?reject_message:string ->
  ?name:string ->
  threshold:int ->
  from_i:int ->
  to_i:int ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_for_residual_rec] with an explicit optimization request for this call. *)
val compile_for_residual_rec_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?reject_message:string ->
  ?name:string ->
  threshold:int ->
  from_i:int ->
  to_i:int ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** BE-009 observational (X6 recursive FOR residual): compile + evaluate.

    Accept (sum(range) ≥ threshold) → unit success; reject (sum < threshold)
    → [Failure]. N may exceed the W10 [max_n = 8] bound. Returns both the
    compile outcome and the CEK result. The walk body is substrate X6 (see the
    [compile_for_residual_rec] honesty note on [language_id]). *)
val eval_for_residual_rec :
  ?reject_message:string ->
  ?name:string ->
  threshold:int ->
  from_i:int ->
  to_i:int ->
  unit ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** [eval_for_residual_rec] with an explicit optimization request for this call. *)
val eval_for_residual_rec_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?reject_message:string ->
  ?name:string ->
  threshold:int ->
  from_i:int ->
  to_i:int ->
  unit ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(* ========================================================================== *)
(* W9 / NR-SC-DATA-CEK — residual lovelace axis from ScriptContext Data       *)
(* ========================================================================== *)

(** Stable default reject message for the lovelace residual (prefix
    [ABAS-RESIDUAL:]). *)
val default_lovelace_reject_message : string

(** Build the residual lovelace-from-ScriptContext CPS program (W9).

    Projects the teaching [lovelace_have] integer out of a ScriptContext
    [Data] blob (TxInfo [fee] field) and accepts iff [need ≤ have] via
    [PLte]. Every primop is reduced at UPLC runtime — nothing is host-folded
    — so two SC Data blobs with different fee fields yield opposite outcomes
    (anti-theater for field-dependent CEK).

    Teaching convention: the TxInfo [fee] field is [I lovelace_have] (see
    [Kernel.Sc_fixture] / the kernel-S1 commit), not a claim about real chain
    fee layout. Shared with PasCard W9 / sc_fixture so the residual needs no
    multi-asset Value map decode. Works for Spending and Minting fixtures
    because the walk only touches TxInfo (SC field 0). *)
val compile_lovelace_residual_cps :
  ?name:string ->
  ?reject_message:string ->
  need:int ->
  unit ->
  Cabol_cps.Cps_ast.program

(** Compile the residual lovelace program through the pure backend
    ([No_fields]). [need] is the integer the projected [lovelace_have] must
    reach to accept. The walk only touches TxInfo, so [purpose] may be
    Spending or Minting. *)
val compile_lovelace_outcome :
  ?reject_message:string ->
  need:int ->
  purpose:Cabol_kernel.Script_context.purpose ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_lovelace_outcome] with an explicit optimization request for this call. *)
val compile_lovelace_outcome_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?reject_message:string ->
  need:int ->
  purpose:Cabol_kernel.Script_context.purpose ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** BE-009 observational (NR-SC-DATA-CEK): compile the lovelace residual then
    evaluate it against a ScriptContext [Data] blob via
    [Eval_reference.evaluate_validator_with_data].

    [need] is the required lovelace amount; the fixture's [lovelace_have] is
    projected from the TxInfo fee field at UPLC runtime. Accept (need ≤ have)
    → unit success; reject (need > have) → [Failure]. Returns both the
    compile outcome and the CEK result. *)
val eval_lovelace :
  ?reject_message:string ->
  need:int ->
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** [eval_lovelace] with an explicit optimization request for this call. *)
val eval_lovelace_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?reject_message:string ->
  need:int ->
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(* ========================================================================== *)
(* W11 / NR-SC-DATA-CEK product — C01 residual: redeemer AND lovelace axes    *)
(* ========================================================================== *)

(** Stable default reject message for the C01 product residual (prefix
    [ABAS-RESIDUAL:]). Shared by the lovelace and redeemer reject paths so the
    two axes report a single stable message (the on-chain [error] term is
    message-less anyway). *)
val default_c01_reject_message : string

(** Build the residual C01 product CPS program (W11).

    This is the product counterpart of [compile_lovelace_residual_cps]: instead
    of a single lovelace axis, it projects **both** the redeemer integer (SC
    field 1) and the [lovelace_have] integer (TxInfo fee field) from the
    ScriptContext [Data] blob and accepts iff **both** hold:

    - redeemer_int = [redeemer_need] (default 0 — the C01 require-eq contract),
    - [need ≤ have] (the lovelace require-le contract).

    Both axes are reduced at UPLC runtime via the same primop fragment as the
    W9 lovelace residual ([UnConstrData]/[SndPair]/[HeadList]/[TailList]/
    [UnIData]/[lessThanEqualsInteger]) plus [equalsInteger] and a nested
    [ifThenElse]. Nothing is host-folded, so four SC Data blobs covering the
    accept×/reject quadrants (redeemer ok×lovelace ok, redeemer bad, lovelace
    bad, both bad) yield the right accept/reject on each — the anti-theater bar
    for a **product** SC-Data residual.

    Teaching convention: the redeemer is encoded as [I redeemer_int] (SC field
    1) and TxInfo [fee] as [I lovelace_have] (see [Kernel.Sc_fixture]). Works
    for Spending and Minting fixtures. [redeemer_need] defaults to [0] (the
    C01 contract); [need] is the required lovelace amount. *)
val compile_c01_residual_cps :
  ?name:string ->
  ?reject_message:string ->
  ?redeemer_need:int ->
  need:int ->
  unit ->
  Cabol_cps.Cps_ast.program

(** Compile the residual C01 product program through the pure backend
    ([No_fields]). Returns the full [Compile.compile_outcome]. On success
    [artifacts = Some _] and the UPLC text contains the projection builtins
    ([unConstrData]/[sndPair]/[headList]/[tailList]/[unIData]/
    [lessThanEqualsInteger]/[equalsInteger]). *)
val compile_c01_outcome :
  ?reject_message:string ->
  ?redeemer_need:int ->
  need:int ->
  purpose:Cabol_kernel.Script_context.purpose ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_c01_outcome] with an explicit optimization request for this call. *)
val compile_c01_outcome_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?reject_message:string ->
  ?redeemer_need:int ->
  need:int ->
  purpose:Cabol_kernel.Script_context.purpose ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** BE-009 observational (C01 product residual): compile then evaluate against
    a ScriptContext [Data] blob via [Eval_reference.evaluate_validator_with_data].

    Accepts iff the fixture's redeemer = [redeemer_need] (default 0) **and**
    [need ≤ lovelace_have], both projected at UPLC runtime. Returns both the
    compile outcome and the CEK result. This is the C01 product path:
    [c01_from_sc_fixture] is host-folded (it injects concrete ints as DIMs),
    whereas this residual reads both axes off the SC [Data] blob at UPLC
    runtime — the anti-theater upgrade for the C01 contract. *)
val eval_c01_residual_sc :
  ?reject_message:string ->
  ?redeemer_need:int ->
  need:int ->
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** [eval_c01_residual_sc] with an explicit optimization request for this call. *)
val eval_c01_residual_sc_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?reject_message:string ->
  ?redeemer_need:int ->
  need:int ->
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(* ========================================================================== *)
(* T12 / NR-SC-DATA-CEK — Tx.Outputs residual: head TxOut Value from SC Data  *)
(* ========================================================================== *)

(** Stable default reject message for the Tx.Outputs residual (prefix
    [ABAS-RESIDUAL:]). *)
val default_tx_outputs_reject_message : string

(** Build the residual Tx.Outputs CPS program (T12).

    Walks the ScriptContext [Data] blob at UPLC runtime to the TxInfo [outputs]
    field (field 2 — a [List Data] of TxOut), takes the head TxOut, decodes
    its REAL Plutus V3 Value [Map CurrencySymbol (Map TokenName Integer)] —
    summing its Ada entry (empty symbol, empty token name; S1 ABI port
    2026-08-22 replaced the teaching [Constr 0 [I lovelace]] decode) — and
    accepts iff [need ≤ projected] ([PLte]). Every primop is reduced at UPLC
    runtime — nothing is host-folded — so two SC Data blobs with
    differently-funded outputs yield opposite outcomes (the anti-theater bar
    for outputs-dependent CEK). This is the A1 residual: unlike the W15
    [DIM outs AS TX_OUTPUTS = [..]] host stand-in (which injects the host
    amounts as a literal list), this residual reads the outputs off the SC
    [Data] blob itself.

    REAL shape (see [Kernel.Sc_fixture.data_teaching_txout], which emits it
    by default): the head TxOut is [Constr 0 [Address; Value; Nothing;
    Nothing]] with Value the Map form. Reuses the W9 primop fragment plus
    [PUnListData] to unwrap TxInfo.outputs [Data (DataList …)] (BE-009
    reduces UnListData as of backend T12) and the Map-Value primops
    ([unMapData]/[fstPair]/[unBData]/[equalsByteString]) to decode the
    Value; a non-Map Value fails [unMapData] and the validator fails
    closed. Works for Spending and Minting fixtures because the walk only
    touches TxInfo (SC field 0). [need] is the integer lovelace amount the
    residual requires. *)
val compile_tx_outputs_residual_cps :
  ?name:string ->
  ?reject_message:string ->
  need:int ->
  unit ->
  Cabol_cps.Cps_ast.program

(** Compile the residual Tx.Outputs program through the pure backend
    ([No_fields]). Returns the full [Compile.compile_outcome]. On success
    [artifacts = Some _] and the UPLC text contains the projection builtins
    ([unConstrData]/[sndPair]/[headList]/[tailList]/[unListData]/
    [unIData]/[lessThanEqualsInteger], plus the S1 Map-Value builtins
    [unMapData]/[fstPair]/[unBData]/[equalsByteString]). The walk only
    touches TxInfo, so [purpose] may be Spending or Minting. *)
val compile_tx_outputs_outcome :
  ?reject_message:string ->
  need:int ->
  purpose:Cabol_kernel.Script_context.purpose ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_tx_outputs_outcome] with an explicit optimization request for this call. *)
val compile_tx_outputs_outcome_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?reject_message:string ->
  need:int ->
  purpose:Cabol_kernel.Script_context.purpose ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** BE-009 observational (T12): compile the Tx.Outputs residual then evaluate it
    against a ScriptContext [Data] blob via
    [Eval_reference.evaluate_validator_with_data].

    [need] is the required lovelace amount; the fixture's head-output lovelace
    is projected from the TxInfo outputs field at UPLC runtime. Accept
    (need ≤ projected) → unit success; reject (need > projected) → [Failure].
    Returns both the compile outcome and the CEK result. *)
val eval_tx_outputs_residual :
  ?reject_message:string ->
  need:int ->
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** [eval_tx_outputs_residual] with an explicit optimization request for this call. *)
val eval_tx_outputs_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?reject_message:string ->
  need:int ->
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(* ========================================================================== *)
(* T12 A1 — FOR EACH residual: sum all Tx.Outputs lovelace from SC Data       *)
(* ========================================================================== *)

(** Default reject for multi-output FOR EACH sum residual. *)
val default_tx_outputs_foreach_reject_message : string

(** Recursive FOR EACH over TxInfo.outputs: sum each output's REAL V3 Value
    Ada ([Map CurrencySymbol (Map TokenName Integer)] decode; S1 ABI port
    2026-08-22); accept iff sum ≥ [need]. Not head-only — walks every TxOut
    (duplicates counted; no beneficiary filter or Set-dedup, unlike the
    shared backend fragment's paid-to walk) via Z combinator. *)
val compile_tx_outputs_foreach_cps :
  ?name:string ->
  ?reject_message:string ->
  need:int ->
  unit ->
  Cabol_cps.Cps_ast.program

val compile_tx_outputs_foreach_outcome :
  ?reject_message:string ->
  need:int ->
  purpose:Cabol_kernel.Script_context.purpose ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_tx_outputs_foreach_outcome] with an explicit optimization request for this call. *)
val compile_tx_outputs_foreach_outcome_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?reject_message:string ->
  need:int ->
  purpose:Cabol_kernel.Script_context.purpose ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** Evaluate FOR EACH sum residual against raw ScriptContext [Data]
    ([evaluate_validator_with_data]). Multi-output accept/reject fixtures. *)
val eval_tx_outputs_foreach_sum :
  ?reject_message:string ->
  need:int ->
  Cabol_uplc.Uplc_ast.data ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** [eval_tx_outputs_foreach_sum] with an explicit optimization request for this call. *)
val eval_tx_outputs_foreach_sum_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?reject_message:string ->
  need:int ->
  Cabol_uplc.Uplc_ast.data ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** Fixture + optional multi-output lovelace list → FOR EACH sum residual. *)
val eval_tx_outputs_foreach_sum_fx :
  ?reject_message:string ->
  need:int ->
  ?output_lovelaces:int list ->
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** [eval_tx_outputs_foreach_sum_fx] with an explicit optimization request for this call. *)
val eval_tx_outputs_foreach_sum_fx_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?reject_message:string ->
  need:int ->
  ?output_lovelaces:int list ->
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(* ========================================================================== *)
(* W11 (optional) — pluc ledger-cost measurement on residual UPLC             *)
(* ========================================================================== *)

(** Ledger execution cost reported by [pluc] (CPU steps + memory units). These
    are the Cardano execution units CABOL performance is measured in (see the
    project [AGENTS.md] Performance Measurement). [None] fields when [pluc]
    could not report that axis. *)
type pluc_cost = {
  cpu : int option;
  mem : int option;
}

(** Is [pluc] on [PATH]? Cost measurement is only asserted when this is true;
    pluc-dependent tests skip (not fail) without pluc, mirroring the PasCard
    [pluc_on_path] convention. *)
val pluc_on_path : unit -> bool

(** Parse a [pluc] [--costs-stdout] line of the form
    [({cpu: 16100 | mem: 200})] into a [pluc_cost]. Returns
    [{cpu = None; mem = None}] when the line does not match. *)
val parse_pluc_cost : string -> pluc_cost

(** Measure the ledger cost of [uplc_text] via [pluc --costs-stdout]. Writes
    the UPLC to a temp file, runs [pluc], and parses the trailing cost line.
    Returns [Error] when [pluc] is missing, exits non-zero, or emits no cost
    line — callers must guard with [pluc_on_path]. Mirrors the PasCard
    [pluc_flat_encode] temp-file pattern (reimplemented, not imported). *)
val pluc_cost_of_uplc : string -> (pluc_cost, string) result

(** Measure the ledger cost of a residual compile outcome's UPLC via [pluc].
    [Error] when [artifacts = None] or [pluc] fails. *)
val pluc_cost_of_outcome :
  Cabol_backend.Compile.compile_outcome -> (pluc_cost, string) result
