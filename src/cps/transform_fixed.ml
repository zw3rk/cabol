(** Fixed lookup_var function *)

(** Look up a variable in context *)
let lookup_var ctx id =
  try List.assoc id ctx.vars
  with Not_found -> id (* Use original name if not mapped *)
