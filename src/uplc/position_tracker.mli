(** Position/mapping types shared by the sourcemap writer, the reader,
    and the span emitters. The positional tracker runtime (L15: create/
    advance/add_mapping/...) had no consumers and was removed — mappings
    are built directly as [mapping list] values. *)

open Cabol_common

(** Position in generated code *)
type position = {
  line: int;
  column: int;
}

(** Mapping from position to source location *)
type mapping = {
  generated_pos: position;
  source_loc: Ast.loc;
  name: string option;
}
