(** Pretty-printer for UPLC AST *)

open Uplc_ast

val hex_of_bytes : bytes -> string
(** Encode a byte buffer as a lowercase hex string for use after a [#]
    prefix in UPLC textual byte literals. *)

val pp_name : Format.formatter -> name -> unit
(** Pretty-print a name *)

val pp_builtin_type : Format.formatter -> builtin_type -> unit
(** Pretty-print a builtin type *)

val pp_data : Format.formatter -> data -> unit
(** Pretty-print data *)

val pp_constant : Format.formatter -> constant -> unit
(** Pretty-print a constant *)

val pp_default_fun : Format.formatter -> default_fun -> unit
(** Pretty-print a default function *)

val pp_term : Format.formatter -> term -> unit
(** Pretty-print a term *)

val pp_program : Format.formatter -> program -> unit
(** Pretty-print a program *)

val string_of_term : term -> string
(** Convert term to string *)

val string_of_program : program -> string
(** Convert program to string *)
