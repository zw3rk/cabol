open Lamada_ast

val max_nodes : int
val max_expansions : int
val max_depth : int
val max_eval_steps : int

(** Expand all macro applications in [decls]. [macro_made] marks the ids
    of top-level forms produced by a macro (entry-point protection). *)
val expand_decls : sx list -> sx list

val expand_source_decls : sx list -> sx list
