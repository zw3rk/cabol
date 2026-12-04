(** Pure nominal type registry, resolution, and dependency checking. *)

type error = Syntax.error

type resolver

type constructor_resolution = {
  constructor : Basic_core.enum_constructor;
  typ : Basic_core.typ;
}

val unknown_type : string
val duplicate_type : string
val duplicate_constructor : string
val duplicate_field : string
val unknown_constructor : string
val ambiguous_constructor : string
val unknown_field : string
val invalid_collection_bound : string
val invalid_list_element : string
val invalid_recursive_type : string
val txoutput_context_only : string

val max_static_collection_bound : Z.t
val builtin_type_names : string list

val resolve_declarations :
  Syntax_ast.type_declaration list -> (resolver, error) result

val declarations : resolver -> Basic_core.type_declaration list

val resolve_type :
  resolver -> Syntax_ast.type_name -> (Basic_core.typ, error) result

val resolve_ordinary_type :
  resolver -> Syntax_ast.type_name -> (Basic_core.typ, error) result

val resolve_constructor :
  resolver ->
  ?expected:Basic_core.typ ->
  Syntax_ast.identifier ->
  (constructor_resolution, error) result

val find_record_field :
  resolver ->
  Basic_core.type_ref ->
  Syntax_ast.identifier ->
  (Basic_core.record_field, error) result

val find_record_declaration :
  resolver -> Syntax_ast.type_name -> (Basic_core.record_declaration, error) result

val find_constr_declaration :
  resolver -> Syntax_ast.type_name -> (Basic_core.constr_declaration, error) result
