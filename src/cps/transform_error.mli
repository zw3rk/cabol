(** CPS transformation errors *)

type t =
  | EmptyQualifierList
  | InvalidGobackStatement of string
  | InvalidEvaluateTrueValue
  | UnsupportedPattern of string
  | UnsupportedInspectTarget of string
  | FieldNotFound of string
  | UndefinedCondition of string * string
  | InvalidCallUsage of string
  | Located of Cabol_common.Ast.loc option * string
    (** Free-form message tagged with the source location of the
        statement being transformed (when known), so errors raised deep
        in lowering helpers carry a CABOL line/column. *)
  | Internal_invariant of string
    (** M59: internal-invariant refutation in the transformer (a branch
        the preceding guard has already excluded). Not reachable from
        user input; raised so a transformer bug is diagnosable at the
        CLI boundary instead of an opaque [assert false] abort. *)

exception Error of t

val to_string : t -> string

val raise : t -> 'a

(** [raise_located loc msg] raises a [Located] error. Pass
    [!Transform_utils.current_stmt_loc] for the active statement. *)
val raise_located : Cabol_common.Ast.loc option -> string -> 'a