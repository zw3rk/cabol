(** Pretty-printer for CPS AST *)

open Cps_ast
open Format

(** {1 Pretty-printing Functions} *)

(** Print a value *)
val pp_value : formatter -> value -> unit

(** Print a primitive operation *)
val pp_primop : formatter -> primop -> unit

(** Print a pattern *)
val pp_pattern : formatter -> pattern -> unit

(** Print a term *)
val pp_term : formatter -> term -> unit

(** Print a program *)
val pp_program : formatter -> program -> unit

(** {1 String Conversion} *)

(** Convert a term to a string *)
val term_to_string : term -> string

(** Convert a program to a string *)
val program_to_string : program -> string