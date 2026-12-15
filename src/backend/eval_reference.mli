(** In-tree UPLC reference evaluator — BE-009 residual fragment.

    Uncosted. Supports C00 accept/reject and residual integer comparison /
    ifThenElse paths used by PasCard [PEq] lowerings. Full Plutus
    conformance is **not** claimed. See
    [lode/language-family/m1/BE-009-CONF.md]. *)

open Cabol_uplc

type value =
  | VConst of Uplc_ast.constant
  | VValue of (bytes * (bytes * Z.t) list) list
  | VClosure of env * Uplc_ast.name * Uplc_ast.term
  | VBuiltin of Uplc_ast.default_fun * value list * int
  | VDelay of env * Uplc_ast.term
  | VConstr of int * value list
      (** CIP-85 constructor value: tag and strict field values,
          evaluated left-to-right. *)
  | VBlsG1 of Bls12_381.G1.t
      (** Opaque BLS12-381 G1 element from a BLS builtin. *)
  | VBlsG2 of Bls12_381.G2.t
  | VBlsMl of Bls12_381.Fq12.t
      (** Miller-loop result ([MlResult]) from [bls12_381_millerLoop]
          / [bls12_381_mulMlResult]. *)

and env

type t =
  | Success of value
  | Failure of string
  | Unsupported of string

val empty_env : env

(** CEK step budget (recursive residual bound, DEF-010). *)
val max_steps : int

(** CEK step kinds for the cost-attribution instrument. *)
type step_kind =
  | KVar
  | KLam
  | KApply
  | KForce
  | KDelay
  | KConst
  | KBuiltin
  | KCase
  | KError
  | KConstr

(** Default-off observer. [None] in [eval] preserves legacy behavior. *)
type observer = {
  on_step : step_kind -> unit;
  on_push : string option -> unit;
  on_pop : unit -> unit;
  on_saturate : Uplc_ast.default_fun -> value list -> unit;
}

val step_name : step_kind -> string

val run : Uplc_ast.program -> t

val run_observed : observer -> ?budget:int -> Uplc_ast.program -> t

val run_applied : Uplc_ast.program -> Uplc_ast.constant list -> t

val run_applied_observed :
  observer -> ?budget:int -> Uplc_ast.program -> Uplc_ast.constant list -> t

val evaluate_artifacts : Backend_artifacts.t -> t

val evaluate_validator : Backend_artifacts.t -> t
(** Apply one dummy [Unit] as ScriptContext stand-in (C00-style entry). *)

val evaluate_validator_with_data : Backend_artifacts.t -> Uplc_ast.data -> t
(** Apply a Plutus [Data] argument (S1 shared ScriptContext fixture blob). *)

val is_unit_success : t -> bool
val is_failure : t -> bool
val is_unsupported : t -> bool

val pp_outcome : Format.formatter -> t -> unit
val string_of_outcome : t -> string
