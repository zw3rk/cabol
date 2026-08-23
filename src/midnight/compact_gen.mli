(** Compact source generation for the installed Midnight backend.

    This explicit interface preserves the complete former inferred surface;
    it does not make the mutable rendering environment abstract. *)

val language_version_requirement : string
val language_pragma_requirement : string
val language_pragma : string
val indent : int -> string
val line : int -> string -> string

val find_decl_by_compact :
  Midnight_ir.t -> String.t -> Midnight_ir.declaration option

val is_ledger_target : Midnight_ir.t -> Midnight_ir.expression -> bool
val bytes_width : string -> string option
val quoted_string_payload : string -> string option
val figurative_low_values_identifier : string -> bool
val zero_bytes_for_type : string -> string option

val rhs_for_target :
  Midnight_ir.t -> Midnight_ir.expression -> Midnight_ir.expression -> string

val compact_value_for_decl :
  Midnight_ir.t -> Midnight_ir.declaration -> string option

val compact_default_value_for_decl :
  Midnight_ir.declaration -> string option

val working_constants : Midnight_ir.t -> Midnight_ir.declaration list
val ledger_declarations : Midnight_ir.t -> Midnight_ir.declaration list
val unique_by : ('a -> 'b) -> 'a list -> 'a list

val witness_calls_of_statement :
  Midnight_ir.statement ->
  (string * Midnight_ir.expression list * string list *
   Midnight_ir.expression option)
  list

val type_of_expression : Midnight_ir.t -> Midnight_ir.expression -> string
val witness_declarations : Midnight_ir.t -> (string * string list * string) list
val render_ledger_declaration : Midnight_ir.declaration -> string
val render_witness_declaration : string * string list * string -> string
val render_constructor : Midnight_ir.t -> string
val render_local_constants : Midnight_ir.t -> string
val render_reject_message : string -> string option -> string

type render_env = {
  assigned : (string, unit) Hashtbl.t;
  aliases : (string, string) Hashtbl.t;
  counters : (string, int) Hashtbl.t;
}

val create_render_env : unit -> render_env
val copy_render_env : render_env -> render_env
val bind_existing : render_env -> string -> unit
val fresh_binding : render_env -> string -> string
val rewrite_aliases : render_env -> string -> string
val identifiers_in_compact : string -> string list

val names_for_storage :
  Midnight_ir.storage_class -> Midnight_ir.t -> (string, unit) Hashtbl.t

val expression_references_names :
  (string, 'a) Hashtbl.t -> Midnight_ir.expression -> bool

val expression_is_pure :
  (string, 'a) Hashtbl.t ->
  (string, 'b) Hashtbl.t ->
  Midnight_ir.expression ->
  bool

val statement_is_pure :
  (string, 'a) Hashtbl.t ->
  (string, 'b) Hashtbl.t ->
  Midnight_ir.statement ->
  bool

val circuit_is_pure : Midnight_ir.t -> Midnight_ir.circuit -> bool
val type_annotation : Midnight_ir.t -> String.t -> string

val ensure_default_bindings :
  Midnight_ir.t -> render_env -> int -> string -> string

val render_local_binding :
  Midnight_ir.t -> render_env -> int -> String.t -> string -> string

val render_statements :
  Midnight_ir.t -> render_env -> int -> Midnight_ir.statement list -> string

val render_statement :
  Midnight_ir.t -> render_env -> int -> Midnight_ir.statement -> string

val render_circuit : Midnight_ir.t -> Midnight_ir.circuit -> string
val render : Midnight_ir.t -> string
