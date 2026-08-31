(** Private detailed Menhir parse + OX-E10 Typing validation seam.

    Not installed. Callers inside [cabol_pascard] (Smoke, tests via
    library-private linkage) use this module; public [Parse] unwraps to
    [Ast.program] only.

    Public [of_string] / [menhir_of_string] are syntax-only: they format
    structured [Parse_diag] errors. They do NOT run duplicate-type-name
    checking or [Subrange_typing.validate] — Typing (including
    [PASC-E2502] duplicates) belongs to [check_*] / [compile_*] via
    [validate_detailed]. *)

type detailed
(** Program plus locked-in [Parse_type_meta.t]. Abstract even within the
    library so call sites go through accessors. *)

type parse_error = Parse_diag.t

val of_string_detailed :
  ?filename:string -> string -> (detailed, parse_error) result

val menhir_of_string_detailed :
  ?filename:string -> string -> (detailed, parse_error) result

val of_file_detailed : string -> (detailed, parse_error) result

val program_of_detailed : detailed -> Ast.program

val plutus_primary_of_detailed :
  filename:string -> detailed -> Cabol_backend.Diagnostic.loc
(** Parsed [plutus] header span when present; otherwise a one-column
    fallback at line 1 of [filename]. *)

val validate_detailed :
  ?filename:string -> detailed -> Cabol_backend.Diagnostic.t list

val diagnostic_of_parse_error :
  ?language_id:string -> parse_error -> Cabol_backend.Diagnostic.t

val string_of_parse_error : parse_error -> string

val desugar_cardano_bools : Ast.stmt -> Ast.stmt

val line_number_from_loc : string -> int option

val column_number_from_loc : string -> int option

(** Program-only entry points used by the public [Parse] facade. *)
val of_string : ?filename:string -> string -> (Ast.program, string) result
val of_file : string -> (Ast.program, string) result
val menhir_of_string : ?filename:string -> string -> (Ast.program, string) result
