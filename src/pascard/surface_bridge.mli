(** Strict v2 token bridge into [Surface_resolve].

    The bridge consumes Pascal-shaped v2 tokens structurally and retains
    source spans for diagnostics and set expressions. It has no legacy Wirth
    or FC05 recovery admission entry. *)

type error =
  | Parse_error of {
      filename : string;
      message : string;
    }
  | Diagnostics of Surface_ast.diagnostic list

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
