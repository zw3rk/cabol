(** Parser interface for CABOL language

    This module provides a clean API for parsing CABOL source files, handling
    file I/O, lexing, parsing, and error reporting. *)

open Cabol_common

(** {1 Types} *)

(** Parse result type *)
type parse_result = Ok of Ast.program | Error of parse_error

and parse_error = {
  filename : string;
  line : int;
  column : int;
  diagnostic_code : string option;
  message : string;
  source_line : string option;
  (** Snapshot of the actual parsed buffer's line for this error, when
      the entry point had the buffer ([parse_string] syntax errors).
      The single renderer prefers it to re-reading the file; [None]
      keeps the file-read behaviour with the single-line fallback. *)
}

exception ParseError of parse_error
(** Exception raised by [_exn] functions *)

(** {1 Parsing Functions} *)

val parse_string : ?filename:string -> string -> parse_result
(** Parse a string containing CABOL source code.
    Calls are Domain-safe by serialization while lexer state remains global.
    @param filename optional filename for error reporting (default: "<string>")
    @param source the CABOL source code
    @return Ok with parsed program or Error with parse error *)

val parse_file : ?copy_dirs:string list -> string -> parse_result
(** Parse a file containing CABOL source code with COPY statement support.
    @param copy_dirs optional list of directories to search for copybooks
    @param filename path to the CABOL source file
    @return Ok with parsed program or Error with parse error *)

val parse_file_raw : string -> parse_result
(** Parse a file containing CABOL source code without preprocessing.
    Calls are Domain-safe by serialization while lexer state remains global.
    @param filename path to the CABOL source file
    @return Ok with parsed program or Error with parse error *)

val parse_file_exn : string -> Ast.program
(** Parse a file, raising {!ParseError} on failure.
    @param filename path to the CABOL source file
    @return parsed program
    @raise ParseError if parsing fails *)

val parse_string_exn : ?filename:string -> string -> Ast.program
(** Parse a string, raising {!ParseError} on failure.
    @param filename optional filename for error reporting
    @param source the CABOL source code
    @return parsed program
    @raise ParseError if parsing fails *)

(** {1 Error Handling} *)

val format_error : parse_error -> string
(** Format error message for display. The single diagnostic renderer
    ([Error_report.format_error_with_context]) lays out the result: the
    first line is [filename:line:column: <message first line>] with the
    0-based column, followed — when the source line is readable — by the
    numbered source line, a caret under the reported column, any further
    message detail lines, and the contextual help text.
    @param err the parse error
    @return formatted multi-line error string *)

val print_error : parse_error -> unit
(** Print error to stderr.
    @param err the parse error to print *)

val print_errors : parse_error list -> unit
(** Print every error in the list to stderr in declaration order. *)

(** {1 Validation} *)

val validate_program_all : Ast.program -> parse_error list
(** Run all post-parse validation checks without short-circuiting.
    Returns the empty list when the program is well-formed. *)

val validate_program : Ast.program -> parse_result
(** Validate a parsed program for basic correctness. Accumulates all
    diagnostics, prints the trailing errors on stderr, and surfaces the
    first via the [parse_result] convention so existing call sites
    continue to handle a single error.
    @param program the parsed program to validate
    @return Ok with program or Error with first validation error *)

val parse_and_validate_file : ?copy_dirs:string list -> string -> parse_result
(** Parse and validate a file.
    @param copy_dirs optional list of directories to search for copybooks
    @param filename path to the CABOL source file
    @return Ok with validated program or Error with parse/validation error *)

(** {1 Utilities} *)

val pp_program : Format.formatter -> Ast.program -> unit
(** Pretty-print a program (basic version).
    @param fmt the formatter to print to
    @param program the program to print *)

val collect_identifiers : Ast.program -> string list
(** Get all identifiers declared in a program.
    @param program the parsed program
    @return sorted list of unique identifiers *)

type contract_metadata = {
  name : string;
  author : string option;
  version : string option;
  date : string option;
  contract_hash : string option;
  minting_policy : string option;
}
(** Contract metadata *)

val get_metadata : Ast.program -> contract_metadata
(** Extract metadata from a program.
    @param program the parsed program
    @return contract metadata *)
