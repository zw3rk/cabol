(** Pretty-printer for UPLC AST *)

open Uplc_ast

val hex_of_bytes : bytes -> string
(** Encode a byte buffer as a lowercase hex string for use after a [#]
    prefix in UPLC textual byte literals. *)

val string_literal_uplcrane : string -> string
(** [\u00XX] escapes for all control characters (uplcrane textual). *)

val string_literal : string -> string
(** Encode a string for use between double quotes in a UPLC textual
    string literal (DEF-A-09). Only grammar-defined escapes (backslash,
    double quote, newline, carriage return, tab) are emitted; other
    control characters raise [Failure] instead of escaping to the
    [ddd] decimal forms the pluc parser rejects. *)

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
(** Pretty-print a term. Fails closed (FFI-E4001) on uplcrane builtins. *)

val pp_term_gated :
  ?allow_uplcrane_v2:bool ->
  allow_uplcrane_ffi:bool -> allow_uplcrane_ext:bool ->
  Format.formatter -> term -> unit
(** Pretty-print admitting uplcrane builtins per the gate flags. *)

val pp_program : Format.formatter -> program -> unit
(** Pretty-print a program *)

val pp_program_gated :
  ?allow_uplcrane_v2:bool ->
  allow_uplcrane_ffi:bool -> allow_uplcrane_ext:bool ->
  Format.formatter -> program -> unit

val string_of_term : term -> string
(** Convert term to string *)

val string_of_term_gated :
  ?allow_uplcrane_v2:bool ->
  allow_uplcrane_ffi:bool -> allow_uplcrane_ext:bool -> term -> string

val string_of_program_gated :
  ?allow_uplcrane_v2:bool ->
  allow_uplcrane_ffi:bool -> allow_uplcrane_ext:bool -> program -> string

val string_of_program_compact_gated :
  ?allow_uplcrane_v2:bool ->
  allow_uplcrane_ffi:bool -> allow_uplcrane_ext:bool -> program -> string

val string_of_program : program -> string
(** Convert program to string at the default 80-column wrap. *)

val string_of_program_compact : program -> string
(** Convert program to a compact one-line term form. Output has the
    shape [(program N.N.N\n<flat term>)] — same machinery as
    {!string_of_program} but with an effectively-infinite margin so
    the [@[<hv 2>] boxes never break onto multiple lines. *)
