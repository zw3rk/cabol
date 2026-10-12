(** The small, language-owned typed IR for Karda's canonical signer vector. *)

type operation

type node =
  | Constant of Typed.checked_expr
  | Projection of string list
  | Reference of string
  | Let of string * operation
  | Membership_each of operation * operation
  | Credential_each of operation
  | Lovelace_of of operation
  | Equality_each of operation * operation
  | Equality of operation * operation
  | Mask_where of operation * operation
  | Bool_to_int_each of operation
  | Sum of operation
  | Greater_equal of operation * operation
  | Greater_than of operation * operation
      (** Strict-after; produced only from [Checked_greater_than] (a value
          view operand) and consumed only by the value-view route. *)
  | Arith of Typed.arith * operation * operation
      (** WO-M-K integer-width arithmetic ([Mul] `` * `` / [Div] `` / ``
          truncating / [Mod] `` mod ``). Lowered only by the value-view
          route inside require comparisons; the minting-array fusion
          refuses it with its own idiom diagnostic. *)
  | Value_view of Typed.resolved_view
      (** A checked TxInfo value view. Lowered only by the value-view route;
          the host IR evaluator refuses it. *)
  | Param of string
      (** KRD-29: a declared script parameter. Lowered only by the value-view
          route, as the program's LEADING entry binder (the compile-time
          sidecar application substitutes it); the host IR evaluator refuses
          it. *)
  | Boolean_and of operation * operation
  | Boolean_or of operation * operation
  | Require of string * operation

val node : operation -> node
val typ : operation -> Typed.typ
val span : operation -> Syntax.span

type plan

val lower : Typed.checked_program -> (plan, Typed.error) result
(* Lower one already-checked compositional expression without pretending it is
   a complete FC03/output-mask/FC01 plan. *)
val lower_checked_expr : Typed.checked_expr -> (operation, Typed.error) result
(* Lower the canonical four-binding output-mask program.  This validates the
   complete checked plan; it does not connect the plan to live ScriptContext
   decoding or the CPS/UPLC compiler. *)
val lower_output_mask : Typed.checked_program -> (plan, Typed.error) result
(* Lower any checked program to Array IR: bindings become Lets in order and
   the single terminal require is the root. No canonical binding-name list. *)
val lower_program : Typed.checked_program -> (plan, Typed.error) result
(* M36: refuse, before any lowering, every parsed form this IR cannot lower
   (Boolean reductions [&/, |/], [lookup]) with a precise named KARD-E2219
   diagnostic at the form's own span. Run this before {!lower_program}; the
   lowerer's own arms are only a late backstop. *)
val audit_lowerable : Typed.checked_program -> (unit, Typed.error) result
val operations : plan -> operation list
val root : plan -> operation
val operation_sequence : plan -> string list
val string_of_operation : operation -> string
val checked_program : plan -> Typed.checked_program

(** Deliberately unsafe mutation seam for adversarial IR tests only. *)
module For_testing : sig
  val make_operation : node -> Typed.typ -> Syntax.span -> operation
  val make_plan :
    root:operation ->
    operations:operation list ->
    checked:Typed.checked_program ->
    plan
end

(* Evaluate every IR node with the pure language-owned plan interpreter.
   Credential extraction maps script addresses to [None], equality therefore
   fails closed, and masking preserves order while retaining the source bound
   as an upper bound for the shorter selected payload. *)
val evaluate :
  Reference.environment ->
  plan ->
  (Reference.program_result, Reference.error) result
