(** Located lexical foundation for the additive AdaBasic syntax path.

    This module only produces logical lines and tokens.  The existing
    [Surface.parse_program] route remains the compiler entry point.

    [REM] is a comment only as the first word of a physical segment (and
    therefore of a logical statement). A standalone end-of-code [_] continues
    to the next physical line; without one, it is a dangling continuation. *)

type position = {
  filename : string;
  line : int;
  column : int;
}

type span = {
  start : position;
  stop : position;
}

type keyword =
  | Program
  | Contract
  | Target
  | Validator
  | Parameter
  | Dim
  | Let
  | Const
  | If
  | Then
  | Else
  | End
  | Select
  | Case
  | For
  | Each
  | In
  | Transaction
  | Outputs
  | Up
  | Sum
  | Into
  | Next
  | Function
  | Return
  | Require
  | Accept
  | Reject
  | As
  | To
  | Step
  | Purpose
  | Type
  | Is
  | Enum
  | Record
  | Constr
  | List
  | Of
  | Max
  | Context
  | With
  | Match
  | When
  | True
  | False
  | And
  | Or
  | Not

type punctuation =
  | LParen
  | RParen
  | Comma
  | Colon
  | Dot
  | Semicolon

type operator =
  | Equal
  | Plus
  | Minus
  | Star
  | Slash
  | Less
  | Less_equal
  | Greater
  | Greater_equal
  | Not_equal

type token_kind =
  | Keyword of keyword
  | Identifier of string
  | Integer of string
  | String of string
  | Punctuation of punctuation
  | Operator of operator

type token = {
  kind : token_kind;
  span : span;
}

type logical_line = {
  tokens : token list;
  physical_spans : span list;
  (* EP-ADABASIC M5: the comment on a single-segment line, if any —
     the raw text from the comment marker, right-trimmed. *)
  comment : string option;
}

type error = {
  code : string;
  message : string;
  span : span;
}

val lex : filename:string -> string -> (logical_line list, error) result
val source_comments : string -> (int * string) list
val token_kind : token -> token_kind
val token_span : token -> span
val logical_tokens : logical_line -> token list
val error_to_string : error -> string
val keyword_name : keyword -> string
