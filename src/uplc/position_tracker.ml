(** Position/mapping types for sourcemap emission (L15: the tracker
    runtime had no consumers and was removed). *)

open Cabol_common

type position = {
  line: int;
  column: int;
}

type mapping = {
  generated_pos: position;
  source_loc: Ast.loc;
  name: string option;
}
