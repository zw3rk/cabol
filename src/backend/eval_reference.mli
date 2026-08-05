(** In-tree UPLC reference evaluator — BE-009 minimum viable (Phase F).

    Slow, uncosted, intentionally incomplete. Sufficient for trivial C00-style
    programs:

    - [(program 1.1.0 (con unit ()))] → [Success (VConst Unit)]
    - [(program 1.1.0 (lam x (con unit ())))] applied to one arg → unit
    - [(program 1.1.0 (lam x (error)))] applied → [Failure]
    - Force/Delay/Builtin/Data/crypto/… → [Unsupported]

    Full Plutus conformance is **not** claimed. See
    [lode/language-family/m1/BE-009-CONF.md].

    Not a costing oracle. Do not use for mainnet validation decisions. *)

open Cabol_uplc

(** Runtime values of the MV fragment. Closures are opaque beyond
    construction via evaluation. *)
type value =
  | VConst of Uplc_ast.constant
  | VClosure of env * Uplc_ast.name * Uplc_ast.term

and env
(** Lexical environment (named binders + de Bruijn stack). *)

(** Evaluation report. *)
type t =
  | Success of value
  (** Fully reduced value (no residual redexes in the MV fragment). *)
  | Failure of string
  (** Script [Error] term or dynamic failure (free var, non-function apply). *)
  | Unsupported of string
  (** Term shape outside the MV fragment. *)

val empty_env : env

val run : Uplc_ast.program -> t
(** Evaluate [program.term] in [empty_env] with no argument application. *)

val run_applied : Uplc_ast.program -> Uplc_ast.constant list -> t
(** Evaluate [program.term] applied left-to-right to each constant (as
    [Constant] args), then reduce. C00 validators typically need one dummy
    argument, e.g. [[Unit]]. *)

val evaluate_artifacts : Backend_artifacts.t -> t
(** [run arts.uplc_program]. Script-context injection is not implemented. *)

val is_unit_success : t -> bool
(** [true] iff [Success (VConst Unit)]. *)

val pp_outcome : Format.formatter -> t -> unit
val string_of_outcome : t -> string
