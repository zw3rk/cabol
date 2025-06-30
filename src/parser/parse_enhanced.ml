(** Enhanced parser interface with column range error reporting *)

open Cabol_common
module Preprocessor = Cabol_preprocessor.Preprocessor

(** Parse result type with enhanced errors *)
type parse_result = 
  | Ok of Ast.program 
  | Error of parse_error

and parse_error = {
  filename : string;
  line : int;
  column : int;
  column_end : int option;
  message : string;
  context : string option;  (* Optional source line context *)
}

exception ParseError of parse_error

(** Convert lexer position to line/column *)
let position_info pos =
  let line = pos.Lexing.pos_lnum in
  let column = pos.Lexing.pos_cnum - pos.Lexing.pos_bol in
  (line, column)

(** Extract column range from token *)
let token_range lexbuf =
  let start_pos = Lexing.lexeme_start_p lexbuf in
  let end_pos = Lexing.lexeme_end_p lexbuf in
  let start_col = start_pos.pos_cnum - start_pos.pos_bol in
  let end_col = end_pos.pos_cnum - end_pos.pos_bol - 1 in
  if end_col > start_col then Some end_col else None

(** Create error with enhanced information *)
let make_error filename pos ?end_col message =
  let line, column = position_info pos in
  { 
    filename; 
    line; 
    column;
    column_end = end_col;
    message;
    context = None;
  }

(** Parse a string containing CABOL source code *)
let parse_string ?(filename = "<string>") source =
  let lexbuf = Lexer.from_string filename source in
  try
    let program = Parser.program Lexer.next_token lexbuf in
    Ok program
  with
  | Lexer.LexError (msg, pos) ->
      let end_col = token_range lexbuf in
      Error (make_error filename pos ?end_col ("Lexical error: " ^ msg))
  | Parser.Error ->
      let pos = lexbuf.Lexing.lex_curr_p in
      let end_col = token_range lexbuf in
      let source_line = 
        try
          let lines = String.split_on_char '\n' source in
          List.nth lines (pos.pos_lnum - 1)
        with _ -> ""
      in
      let enhanced_msg = Syntax_helper.format_syntax_error filename pos "Syntax error" source_line in
      let err = make_error filename pos ?end_col enhanced_msg in
      Error { err with context = Some source_line }
  | Failure msg -> 
      let pos = lexbuf.Lexing.lex_curr_p in
      let end_col = token_range lexbuf in
      Error (make_error filename pos ?end_col msg)
  | e ->
      let pos = lexbuf.Lexing.lex_curr_p in
      Error (make_error filename pos ("Unexpected error: " ^ Printexc.to_string e))

(** Format error message for display using enhanced error reporting *)
let format_error (err : parse_error) : string =
  let enhanced_err = Error_report_enhanced.{
    filename = err.filename;
    line = err.line;
    column = err.column;
    column_end = err.column_end;
    message = err.message;
  } in
  Error_report_enhanced.format_error_with_context enhanced_err

(** Print error to stderr with enhanced formatting *)
let print_error (err : parse_error) : unit =
  let enhanced_err = Error_report_enhanced.{
    filename = err.filename;
    line = err.line;
    column = err.column;
    column_end = err.column_end;
    message = err.message;
  } in
  Error_report_enhanced.print_error_enhanced enhanced_err

(* Re-export other functions from Parse module *)
let parse_file = Parse.parse_file
let parse_file_raw = Parse.parse_file_raw
let parse_file_exn = Parse.parse_file_exn
let parse_string_exn = Parse.parse_string_exn
let pp_program = Parse.pp_program
let collect_identifiers = Parse.collect_identifiers
let validate_program = Parse.validate_program
let parse_and_validate_file = Parse.parse_and_validate_file
let get_metadata = Parse.get_metadata