(** Strict post-parse bridge for the canonical FC01/FC03 Wirth scalar forms.

    [of_string] first calls [Parse.menhir_of_string].  Only a successful
    exact legacy AST is then aligned with the existing lexer and admitted to
    [Surface_resolve].  The current normal parser stores source integers in
    host [int] fields; the bridge therefore uses [Z.of_int] honestly and does
    not yet admit arbitrary-precision source literals. *)

type error =
  | Parse_error of {
      filename : string;
      message : string;
    }
  | Diagnostics of Surface_ast.diagnostic list

val of_string :
  ?filename:string -> string -> (Pascore.program, error) result

val error_to_string : error -> string

(** Explicit located P5 entry production.  This is not used by the frozen v1
    parser; it consumes the Pascal-shaped v2 tokens structurally. *)
val of_v2_string :
  ?filename:string -> string -> (Surface_ast.v2_program, error) result

(** Additive bridge result: public program plus private [set(...)] spans. *)
type v2_bridged = {
  program : Surface_ast.v2_program;
  set_expr_spans : (string * Surface_ast.span) list;
}

val of_v2_bridged :
  ?filename:string -> string -> (v2_bridged, error) result
