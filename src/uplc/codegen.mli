(** Code generator from CPS AST to UPLC AST *)

(** Field position information *)
module FieldInfo : sig
  type t = {
    datum_fields : (string * int) list;
    redeemer_fields : (string * int) list;
    context_fields : (string * int) list;
  }

  val empty : t
end

val generate : Cabol_cps.Cps_ast.term -> Uplc_ast.term
(** [generate cps_term] transforms a CPS term into a UPLC term. This function
    handles the translation from the CPS representation to the lower-level UPLC
    representation suitable for execution on the Cardano blockchain. *)

val generate_with_field_info :
  FieldInfo.t -> Cabol_cps.Cps_ast.term -> Uplc_ast.term
(** [generate_with_field_info field_info cps_term] transforms a CPS term into a
    UPLC term using field position information for proper record field access.
*)

val generate_program : Cabol_cps.Cps_ast.term -> Uplc_ast.program
(** [generate_program cps_term] generates a complete UPLC program from a CPS
    term by wrapping it with appropriate version information. *)

val generate_program_with_field_info :
  FieldInfo.t -> Cabol_cps.Cps_ast.term -> Uplc_ast.program
(** [generate_program_with_field_info field_info cps_term] generates a complete
    UPLC program with field position information. *)

val generate_validator_program :
  string list -> Cabol_cps.Cps_ast.term -> Uplc_ast.program
(** [generate_validator_program params body] generates a UPLC validator program
    with the specified parameters. If params is empty, generates a parameterless
    script. *)

val generate_validator_program_with_field_info :
  FieldInfo.t -> string list -> Cabol_cps.Cps_ast.term -> Uplc_ast.program
(** [generate_validator_program_with_field_info field_info params body]
    generates a UPLC validator program with field position information. *)
