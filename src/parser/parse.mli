(** Parser interface for CABOL language 
    
    This module provides a clean API for parsing CABOL source files,
    handling file I/O, lexing, parsing, and error reporting. *)

open Cabol_common

(** {1 Types} *)

(** Parse result type *)
type parse_result = 
  | Ok of Ast.program
  | Error of parse_error

and parse_error = {
  filename : string;
  line : int;
  column : int;
  message : string;
}

(** Exception raised by [_exn] functions *)
exception ParseError of parse_error

(** {1 Parsing Functions} *)

(** Parse a string containing CABOL source code.
    @param filename optional filename for error reporting (default: "<string>")
    @param source the CABOL source code
    @return Ok with parsed program or Error with parse error *)
val parse_string : ?filename:string -> string -> parse_result

(** Parse a file containing CABOL source code.
    @param filename path to the CABOL source file
    @return Ok with parsed program or Error with parse error *)
val parse_file : string -> parse_result

(** Parse a file, raising {!ParseError} on failure.
    @param filename path to the CABOL source file
    @return parsed program
    @raise ParseError if parsing fails *)
val parse_file_exn : string -> Ast.program

(** Parse a string, raising {!ParseError} on failure.
    @param filename optional filename for error reporting
    @param source the CABOL source code
    @return parsed program
    @raise ParseError if parsing fails *)
val parse_string_exn : ?filename:string -> string -> Ast.program

(** {1 Error Handling} *)

(** Format error message for display.
    @param err the parse error
    @return formatted error string like "filename:line:column: message" *)
val format_error : parse_error -> string

(** Print error to stderr.
    @param err the parse error to print *)
val print_error : parse_error -> unit

(** {1 Validation} *)

(** Validate a parsed program for basic correctness.
    Checks that contract names match and other basic requirements.
    @param program the parsed program to validate
    @return Ok with program or Error with validation error *)
val validate_program : Ast.program -> parse_result

(** Parse and validate a file.
    @param filename path to the CABOL source file
    @return Ok with validated program or Error with parse/validation error *)
val parse_and_validate_file : string -> parse_result

(** {1 Utilities} *)

(** Pretty-print a program (basic version).
    @param fmt the formatter to print to
    @param program the program to print *)
val pp_program : Format.formatter -> Ast.program -> unit

(** Get all identifiers declared in a program.
    @param program the parsed program
    @return sorted list of unique identifiers *)
val collect_identifiers : Ast.program -> string list

(** Contract metadata *)
type contract_metadata = {
  name : string;
  author : string option;
  version : string option;
  date : string option;
  contract_hash : string option;
  minting_policy : string option;
}

(** Extract metadata from a program.
    @param program the parsed program
    @return contract metadata *)
val get_metadata : Ast.program -> contract_metadata