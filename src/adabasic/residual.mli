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
