(** CPS well-formedness check.

    Runs between CPS transform/optimize and UPLC codegen so that
    free-variable / free-continuation bugs surface with the
    original CABOL identifier in scope, rather than only at the
    UPLC structural-validation layer where every name has been
    sanitised and renamed. *)

(** Categories of issue this validator can report. A free variable
    carries the nearest enclosing source location of its first
    occurrence when the lowered term still has one, [None] for
    generated names with no source span. *)
type issue =
  | FreeVar of Cps_ast.var * Cabol_common.Ast.loc option
      (** Unbound TVar reference: a user program error when located
          (the read names no declaration, loop counter or binder
          that reaches it), a compiler bug otherwise. *)
  | FreeCont of Cps_ast.cont
      (** Unbound TContApp / TPrimApp continuation reference. *)
  | FfiTarget of Cps_ast.primop
      (** uplcrane primitive (tags 101..126) present while the target
          gate forbids it (BE-FFI-TARGET / FFI-E4001). *)

type result = { errors : issue list }

(** Validate a full CPS program. Top-level [params] are treated as
    bound at the program boundary. *)
val validate_program : Cps_ast.program -> result

val validate_program_gated :
  ?allow_uplcrane_v2:bool ->
  allow_uplcrane_ffi:bool -> allow_uplcrane_ext:bool ->
  Cps_ast.program -> result
(** [validate_program] plus the uplcrane target gate: FFI primops are
    errors unless [allow_uplcrane_ffi] (tags 101..110) and, for
    111..126, [allow_uplcrane_ext]. *)

(** Render an [issue] for diagnostic output. *)
val string_of_issue : issue -> string
