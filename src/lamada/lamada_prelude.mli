open Lamada_ast

val lovelace_max : Z.t
val scalar_ty : string -> ty option
val ty_names : string list
val is_builtin_name : string -> bool
val builtin_names : string list
val combinators : string list
val ledger_atoms : string list
val conversions : string list
val lovelace_range : Z.t * Z.t
val bps_range : Z.t * Z.t
