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

(** BE-009 observational: compile then [Eval_reference.evaluate_validator].

    Accept → unit success; reject → [Failure]. [reject_message] threads into
    the CPS error term so a [Residual_sum] IR node can carry its own message. *)
val evaluate :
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
