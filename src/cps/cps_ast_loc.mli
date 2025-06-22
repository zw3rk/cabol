(** CPS AST with source location annotations *)

open Cabol_common

(** Annotated type that carries source location *)
type 'a with_loc = {
  node: 'a;
  source: Source_map.source_info option;
}

(** Create a located node *)
val mk_loc : ?source:Source_map.source_info -> 'a -> 'a with_loc

(** Create source info from AST location *)
val source_info_of_loc : Ast.loc -> ?name:string -> ?context:string -> Source_map.source_info

(** CPS term with location *)
type term = term_desc with_loc
and term_desc = Cps_ast.term

(** Transform a CPS term to add location info *)
val add_locs_to_term : ?source:Source_map.source_info -> Cps_ast.term -> term

(** Strip locations from a term *)
val strip_locs : term -> Cps_ast.term