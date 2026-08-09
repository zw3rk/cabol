(** Exact source-map evidence projection shared by the residual routes. *)

type location = string * Cabol_common.Ast.loc

val project :
  source_map:string option -> use_site_names:string list ->
  loc_map:location list -> string list * location list
