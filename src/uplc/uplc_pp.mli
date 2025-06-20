(** Pretty-printer for UPLC AST *)

open Uplc_ast

(** Pretty-print a name *)
val pp_name : Format.formatter -> name -> unit

(** Pretty-print a builtin type *)
val pp_builtin_type : Format.formatter -> builtin_type -> unit

(** Pretty-print data *)
val pp_data : Format.formatter -> data -> unit

(** Pretty-print a constant *)
val pp_constant : Format.formatter -> constant -> unit

(** Pretty-print a default function *)
val pp_default_fun : Format.formatter -> default_fun -> unit

(** Pretty-print a term *)
val pp_term : Format.formatter -> term -> unit

(** Pretty-print a program *)
val pp_program : Format.formatter -> program -> unit

(** Convert term to string *)
val string_of_term : term -> string

(** Convert program to string *)
val string_of_program : program -> string