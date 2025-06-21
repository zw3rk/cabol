(** Pretty-printer for CPS AST *)

open Cps_ast
open Format

(** {1 Pretty-printing Functions} *)

val pp_value : formatter -> value -> unit
(** Print a value *)

val pp_primop : formatter -> primop -> unit
(** Print a primitive operation *)

val pp_pattern : formatter -> pattern -> unit
(** Print a pattern *)

val pp_term : formatter -> term -> unit
(** Print a term *)

val pp_program : formatter -> program -> unit
(** Print a program *)

(** {1 String Conversion} *)

val term_to_string : term -> string
(** Convert a term to a string *)

val program_to_string : program -> string
(** Convert a program to a string *)
