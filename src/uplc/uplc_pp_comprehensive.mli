(** Comprehensive UPLC pretty printer with full position tracking
    
    This module tracks ALL tokens in the UPLC output for complete source mapping
*)

open Uplc_ast

(** Pretty print UPLC with comprehensive position tracking *)
val pp_term_comprehensive : 
  loc_map:(string * Cabol_common.Ast.loc) list -> 
  term -> 
  string * Position_tracker.mapping list

(** Track position of every token type *)
type token_type =
  | TokOpenParen
  | TokCloseParen
  | TokOpenBracket
  | TokCloseBracket
  | TokKeyword of string  (* lam, builtin, con, etc *)
  | TokIdentifier of string
  | TokInteger of Z.t
  | TokString of string