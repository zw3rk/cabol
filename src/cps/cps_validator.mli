(** CPS well-formedness check.

    Runs between CPS transform/optimize and UPLC codegen so that
    free-variable / free-continuation bugs surface with the
    original CABOL identifier in scope, rather than only at the
    UPLC structural-validation layer where every name has been
    sanitised and renamed. *)

(** Categories of issue this validator can report. *)
type issue =
  | FreeVar of Cps_ast.var
      (** Unbound TVar reference (compiler bug). *)
  | FreeCont of Cps_ast.cont
      (** Unbound TContApp / TPrimApp continuation reference. *)
  | LeftoverPrimop of string
      (** Reserved for future primop-desugaring checks. *)

type result = { errors : issue list }

(** Validate a full CPS program. Top-level [params] are treated as
    bound at the program boundary. *)
val validate_program : Cps_ast.program -> result

(** Render an [issue] for diagnostic output. *)
val string_of_issue : issue -> string
