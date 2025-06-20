{
(** Lexer for CABOL language *)
open Lexing

(** Token type *)
type token =
  (* Keywords - IDENTIFICATION DIVISION *)
  | IDENTIFICATION
  | DIVISION
  | CONTRACT_ID
  | AUTHOR
  | VERSION
  | DATE_WRITTEN
  | CONTRACT_HASH
  | MINTING_POLICY_OF
  
  (* Keywords - ENVIRONMENT DIVISION *)
  | ENVIRONMENT
  | CONFIGURATION
  | SECTION
  | SPECIAL_NAMES
  | DECIMAL_POINT
  | IS
  | COMMA
  | ON_CHAIN_IO
  | REFERENCE_SCRIPT_CONTROL
  | REFERENCE_INPUT_CONTROL
  | SELECT
  | ASSIGN
  | TO
  | SCRIPT_HASH
  | UTXO_REFERENCE
  
  (* Keywords - DATA DIVISION *)
  | DATA
  | WORKING_STORAGE
  | LINKAGE
  | DATUM_RECORD
  | REDEEMER_RECORD
  | SCRIPT_CONTEXT_RECORD
  | PICTURE
  | PIC
  | USAGE
  | DISPLAY
  | COMPUTATIONAL_5
  | COMP_5
  | OCCURS
  | TIMES
  | INDEXED
  | BY
  | VALUE
  | ZERO
  | ZEROS
  | ZEROES
  
  (* Keywords - PROCEDURE DIVISION *)
  | PROCEDURE
  | IF
  | ELSE
  | END_IF
  | EVALUATE
  | WHEN
  | OTHER
  | END_EVALUATE
  | PERFORM
  | VARYING
  | FROM
  | UNTIL
  | END_PERFORM
  | MOVE
  | ADD
  | SUBTRACT
  | COMPUTE
  | INSPECT
  | TALLYING
  | FOR
  | ANY
  | ASSET
  | OF
  | VALIDATE
  | SIGNATURE
  | TIME_RANGE
  | AFTER
  | BEFORE
  | ASSERT
  | OUTPUT
  | HAS_VALUE
  | HAS_DATUM
  | MATCHES
  | MINTED_VALUE
  | REJECT
  | TRANSACTION
  | BECAUSE
  | END
  | CONTRACT
  
  (* Operators and delimiters *)
  | DOT
  | PLUS
  | MINUS
  | MULTIPLY
  | DIVIDE
  | EQUAL
  | LESS_THAN
  | GREATER_THAN
  | NOT
  | LPAREN
  | RPAREN
  
  (* Level numbers *)
  | LEVEL77
  | LEVEL01
  | LEVEL05
  | LEVEL10
  | LEVEL15
  | LEVEL88
  
  (* Data *)
  | IDENTIFIER of string
  | STRING_LITERAL of string
  | INTEGER_LITERAL of int
  | PICTURE_STRING of string
  
  (* End of file *)
  | EOF

(** Exception for lexical errors *)
exception LexError of string * position

(** Update position for new line *)
let update_loc lexbuf =
  let pos = lexbuf.lex_curr_p in
  lexbuf.lex_curr_p <- { pos with
    pos_lnum = pos.pos_lnum + 1;
    pos_bol = pos.pos_cnum;
  }

(** String buffer for string literals *)
let string_buffer = Buffer.create 256

(** Reset string buffer *)
let reset_string_buffer () = Buffer.clear string_buffer

(** Add character to string buffer *)
let add_char_to_string c = Buffer.add_char string_buffer c

(** Add string to string buffer *)
let add_string_to_string s = Buffer.add_string string_buffer s

(** Get string from buffer *)
let get_string () = Buffer.contents string_buffer

(** Convert string to uppercase for keyword matching *)
let to_upper s = String.uppercase_ascii s

}

(* Regular expressions *)
let whitespace = [' ' '\t' '\r']+
let newline = '\n'
let digit = ['0'-'9']
let letter = ['A'-'Z' 'a'-'z']
let alphanumeric = letter | digit | '-' | '_'
let identifier = letter alphanumeric*
let integer = digit+

(* Picture string - handled specially after PIC/PICTURE keywords *)
let pic_digit = ['0'-'9']
let pic_char = ['S' '9' 'V' 'X' 'A' 'U']

(* Main lexing rules *)
rule token = parse
  | whitespace    { token lexbuf }
  | newline       { update_loc lexbuf; token lexbuf }
  | "*"           { comment lexbuf }
  
  (* Level numbers *)
  | "77"          { LEVEL77 }
  | "01"          { LEVEL01 }
  | "05"          { LEVEL05 }
  | "10"          { LEVEL10 }
  | "15"          { LEVEL15 }
  | "88"          { LEVEL88 }
  
  (* Operators and delimiters *)
  | '.'           { DOT }
  | '+'           { PLUS }
  | '-'           { MINUS }
  | '*'           { MULTIPLY }
  | '/'           { DIVIDE }
  | '='           { EQUAL }
  | '<'           { LESS_THAN }
  | '>'           { GREATER_THAN }
  | '('           { LPAREN }
  | ')'           { RPAREN }
  
  (* String literals *)
  | '"'           { reset_string_buffer(); string_double lexbuf }
  | '\''          { reset_string_buffer(); string_single lexbuf }
  
  (* Integer literals *)
  | integer as i  { INTEGER_LITERAL (int_of_string i) }
  
  (* Keywords and identifiers *)
  | identifier as id {
      match to_upper id with
      (* IDENTIFICATION DIVISION keywords *)
      | "IDENTIFICATION" -> IDENTIFICATION
      | "DIVISION" -> DIVISION
      | "CONTRACT-ID" -> CONTRACT_ID
      | "AUTHOR" -> AUTHOR
      | "VERSION" -> VERSION
      | "DATE-WRITTEN" -> DATE_WRITTEN
      | "CONTRACT-HASH" -> CONTRACT_HASH
      | "MINTING-POLICY-OF" -> MINTING_POLICY_OF
      
      (* ENVIRONMENT DIVISION keywords *)
      | "ENVIRONMENT" -> ENVIRONMENT
      | "CONFIGURATION" -> CONFIGURATION
      | "SECTION" -> SECTION
      | "SPECIAL-NAMES" -> SPECIAL_NAMES
      | "DECIMAL-POINT" -> DECIMAL_POINT
      | "IS" -> IS
      | "COMMA" -> COMMA
      | "ON-CHAIN-IO" -> ON_CHAIN_IO
      | "REFERENCE-SCRIPT-CONTROL" -> REFERENCE_SCRIPT_CONTROL
      | "REFERENCE-INPUT-CONTROL" -> REFERENCE_INPUT_CONTROL
      | "SELECT" -> SELECT
      | "ASSIGN" -> ASSIGN
      | "TO" -> TO
      | "SCRIPT-HASH" -> SCRIPT_HASH
      | "UTXO-REFERENCE" -> UTXO_REFERENCE
      
      (* DATA DIVISION keywords *)
      | "DATA" -> DATA
      | "WORKING-STORAGE" -> WORKING_STORAGE
      | "LINKAGE" -> LINKAGE
      | "DATUM-RECORD" -> DATUM_RECORD
      | "REDEEMER-RECORD" -> REDEEMER_RECORD
      | "SCRIPT-CONTEXT-RECORD" -> SCRIPT_CONTEXT_RECORD
      | "PICTURE" -> PICTURE
      | "PIC" -> PIC
      | "USAGE" -> USAGE
      | "DISPLAY" -> DISPLAY
      | "COMPUTATIONAL-5" -> COMPUTATIONAL_5
      | "COMP-5" -> COMP_5
      | "OCCURS" -> OCCURS
      | "TIMES" -> TIMES
      | "INDEXED" -> INDEXED
      | "BY" -> BY
      | "VALUE" -> VALUE
      | "ZERO" -> ZERO
      | "ZEROS" -> ZEROS
      | "ZEROES" -> ZEROES
      
      (* PROCEDURE DIVISION keywords *)
      | "PROCEDURE" -> PROCEDURE
      | "IF" -> IF
      | "ELSE" -> ELSE
      | "END-IF" -> END_IF
      | "EVALUATE" -> EVALUATE
      | "WHEN" -> WHEN
      | "OTHER" -> OTHER
      | "END-EVALUATE" -> END_EVALUATE
      | "PERFORM" -> PERFORM
      | "VARYING" -> VARYING
      | "FROM" -> FROM
      | "UNTIL" -> UNTIL
      | "END-PERFORM" -> END_PERFORM
      | "MOVE" -> MOVE
      | "ADD" -> ADD
      | "SUBTRACT" -> SUBTRACT
      | "COMPUTE" -> COMPUTE
      | "INSPECT" -> INSPECT
      | "TALLYING" -> TALLYING
      | "FOR" -> FOR
      | "ANY" -> ANY
      | "ASSET" -> ASSET
      | "OF" -> OF
      | "VALIDATE" -> VALIDATE
      | "SIGNATURE" -> SIGNATURE
      | "TIME-RANGE" -> TIME_RANGE
      | "AFTER" -> AFTER
      | "BEFORE" -> BEFORE
      | "ASSERT" -> ASSERT
      | "OUTPUT" -> OUTPUT
      | "HAS-VALUE" -> HAS_VALUE
      | "HAS-DATUM" -> HAS_DATUM
      | "MATCHES" -> MATCHES
      | "MINTED-VALUE" -> MINTED_VALUE
      | "REJECT" -> REJECT
      | "TRANSACTION" -> TRANSACTION
      | "BECAUSE" -> BECAUSE
      | "END" -> END
      | "CONTRACT" -> CONTRACT
      | "NOT" -> NOT
      
      (* If not a keyword, it's an identifier *)
      | _ -> IDENTIFIER id
    }
  
  (* End of file *)
  | eof           { EOF }
  
  (* Catch-all for errors *)
  | _ as c        { 
      raise (LexError (Printf.sprintf "Unexpected character: %c" c, lexbuf.lex_curr_p))
    }

(* Comment handling - COBOL style line comments starting with * *)
and comment = parse
  | newline       { update_loc lexbuf; token lexbuf }
  | _             { comment lexbuf }
  | eof           { EOF }

(* String literals with double quotes *)
and string_double = parse
  | '"'           { STRING_LITERAL (get_string()) }
  | '\\'          { escape string_double lexbuf }
  | newline       { 
      raise (LexError ("Unterminated string literal", lexbuf.lex_curr_p))
    }
  | _ as c        { add_char_to_string c; string_double lexbuf }
  | eof           {
      raise (LexError ("Unterminated string literal", lexbuf.lex_curr_p))
    }

(* String literals with single quotes *)
and string_single = parse
  | '\''          { STRING_LITERAL (get_string()) }
  | '\\'          { escape string_single lexbuf }
  | newline       {
      raise (LexError ("Unterminated string literal", lexbuf.lex_curr_p))
    }
  | _ as c        { add_char_to_string c; string_single lexbuf }
  | eof           {
      raise (LexError ("Unterminated string literal", lexbuf.lex_curr_p))
    }

(* Escape sequences in strings *)
and escape cont = parse
  | 'n'           { add_char_to_string '\n'; cont lexbuf }
  | 't'           { add_char_to_string '\t'; cont lexbuf }
  | 'r'           { add_char_to_string '\r'; cont lexbuf }
  | '\\'          { add_char_to_string '\\'; cont lexbuf }
  | '"'           { add_char_to_string '"'; cont lexbuf }
  | '\''          { add_char_to_string '\''; cont lexbuf }
  | _ as c        {
      raise (LexError (Printf.sprintf "Invalid escape sequence: \\%c" c, lexbuf.lex_curr_p))
    }

{
(** Create a lexer from a string *)
let from_string filename str =
  let lexbuf = Lexing.from_string str in
  lexbuf.lex_curr_p <- { lexbuf.lex_curr_p with pos_fname = filename };
  lexbuf

(** Create a lexer from a channel *)
let from_channel filename chan =
  let lexbuf = Lexing.from_channel chan in
  lexbuf.lex_curr_p <- { lexbuf.lex_curr_p with pos_fname = filename };
  lexbuf

(** Get the next token *)
let next_token lexbuf = token lexbuf

(** Convert token to string for debugging *)
let string_of_token = function
  | IDENTIFICATION -> "IDENTIFICATION"
  | DIVISION -> "DIVISION"
  | CONTRACT_ID -> "CONTRACT-ID"
  | AUTHOR -> "AUTHOR"
  | VERSION -> "VERSION"
  | DATE_WRITTEN -> "DATE-WRITTEN"
  | CONTRACT_HASH -> "CONTRACT-HASH"
  | MINTING_POLICY_OF -> "MINTING-POLICY-OF"
  | ENVIRONMENT -> "ENVIRONMENT"
  | CONFIGURATION -> "CONFIGURATION"
  | SECTION -> "SECTION"
  | SPECIAL_NAMES -> "SPECIAL-NAMES"
  | DECIMAL_POINT -> "DECIMAL-POINT"
  | IS -> "IS"
  | COMMA -> "COMMA"
  | ON_CHAIN_IO -> "ON-CHAIN-IO"
  | REFERENCE_SCRIPT_CONTROL -> "REFERENCE-SCRIPT-CONTROL"
  | REFERENCE_INPUT_CONTROL -> "REFERENCE-INPUT-CONTROL"
  | SELECT -> "SELECT"
  | ASSIGN -> "ASSIGN"
  | TO -> "TO"
  | SCRIPT_HASH -> "SCRIPT-HASH"
  | UTXO_REFERENCE -> "UTXO-REFERENCE"
  | DATA -> "DATA"
  | WORKING_STORAGE -> "WORKING-STORAGE"
  | LINKAGE -> "LINKAGE"
  | DATUM_RECORD -> "DATUM-RECORD"
  | REDEEMER_RECORD -> "REDEEMER-RECORD"
  | SCRIPT_CONTEXT_RECORD -> "SCRIPT-CONTEXT-RECORD"
  | PICTURE -> "PICTURE"
  | PIC -> "PIC"
  | USAGE -> "USAGE"
  | DISPLAY -> "DISPLAY"
  | COMPUTATIONAL_5 -> "COMPUTATIONAL-5"
  | COMP_5 -> "COMP-5"
  | OCCURS -> "OCCURS"
  | TIMES -> "TIMES"
  | INDEXED -> "INDEXED"
  | BY -> "BY"
  | VALUE -> "VALUE"
  | ZERO -> "ZERO"
  | ZEROS -> "ZEROS"
  | ZEROES -> "ZEROES"
  | PROCEDURE -> "PROCEDURE"
  | IF -> "IF"
  | ELSE -> "ELSE"
  | END_IF -> "END-IF"
  | EVALUATE -> "EVALUATE"
  | WHEN -> "WHEN"
  | OTHER -> "OTHER"
  | END_EVALUATE -> "END-EVALUATE"
  | PERFORM -> "PERFORM"
  | VARYING -> "VARYING"
  | FROM -> "FROM"
  | UNTIL -> "UNTIL"
  | END_PERFORM -> "END-PERFORM"
  | MOVE -> "MOVE"
  | ADD -> "ADD"
  | SUBTRACT -> "SUBTRACT"
  | COMPUTE -> "COMPUTE"
  | INSPECT -> "INSPECT"
  | TALLYING -> "TALLYING"
  | FOR -> "FOR"
  | ANY -> "ANY"
  | ASSET -> "ASSET"
  | OF -> "OF"
  | VALIDATE -> "VALIDATE"
  | SIGNATURE -> "SIGNATURE"
  | TIME_RANGE -> "TIME-RANGE"
  | AFTER -> "AFTER"
  | BEFORE -> "BEFORE"
  | ASSERT -> "ASSERT"
  | OUTPUT -> "OUTPUT"
  | HAS_VALUE -> "HAS-VALUE"
  | HAS_DATUM -> "HAS-DATUM"
  | MATCHES -> "MATCHES"
  | MINTED_VALUE -> "MINTED-VALUE"
  | REJECT -> "REJECT"
  | TRANSACTION -> "TRANSACTION"
  | BECAUSE -> "BECAUSE"
  | END -> "END"
  | CONTRACT -> "CONTRACT"
  | DOT -> "."
  | PLUS -> "+"
  | MINUS -> "-"
  | MULTIPLY -> "*"
  | DIVIDE -> "/"
  | EQUAL -> "="
  | LESS_THAN -> "<"
  | GREATER_THAN -> ">"
  | NOT -> "NOT"
  | LPAREN -> "("
  | RPAREN -> ")"
  | LEVEL77 -> "77"
  | LEVEL01 -> "01"
  | LEVEL05 -> "05"
  | LEVEL10 -> "10"
  | LEVEL15 -> "15"
  | LEVEL88 -> "88"
  | IDENTIFIER s -> Printf.sprintf "IDENTIFIER(%s)" s
  | STRING_LITERAL s -> Printf.sprintf "STRING(%S)" s
  | INTEGER_LITERAL i -> Printf.sprintf "INTEGER(%d)" i
  | PICTURE_STRING s -> Printf.sprintf "PICTURE(%s)" s
  | EOF -> "EOF"
}