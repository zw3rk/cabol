type digest = string
type edge = Field of string | Element of string * int
type node_path = edge list

type source_ref = { repo_path:string; git_mode:string; git_oid:string; sha256:digest; bytes:int }
type host_origin = Physical of source_ref | Virtual of { derivation:digest; payload_sha256:digest; context:digest }
type span = { start_byte:int; end_byte:int; ghost:bool }
type node_ref = { host:digest; path:node_path; constructor:string; span:span }

type namespace = Value | Module | Module_type | Type | Constructor | Record_label | Class | Class_type | Instance_variable | Method
type decl_origin = Source of { owner_node:node_ref; name_occurrences:node_ref list } | Imported_signature of { package:digest; signature_digest:digest; signature_path:node_path }
type declaration = { id:digest; namespace:namespace; name:string; origin:decl_origin; binding_group:digest; declared_type:node_ref option }
type pattern_occurrence = { id:digest; node:node_ref; name:string; namespace:namespace; role:string; logical_binding:digest }
type syntax_node = { node:node_ref; children:(edge * digest) list }
type resolution = Needs_value of { expression:node_ref; references:digest list } | Needs_context of { context_obligation:digest } | Analysis_blocker of { occurrence:node_ref; feature:string }
type argument = { position:int; label:string; expression:node_ref }
type application = { node:node_ref; callee:node_ref; arguments:argument list; environment:digest; callee_resolution:resolution }
type obligation = { id:digest; node:node_ref; kind:string; detail:string }
type host = { schema:string; source:source_ref; host_id:digest; nodes:syntax_node list; occurrences:pattern_occurrence list; declarations:declaration list; applications:application list; obligations:obligation list }

val edge_to_string : edge -> string
val path_to_string : node_path -> string
val namespace_to_string : namespace -> string
val host_to_json : host -> Yojson.Safe.t
val host_of_json : Yojson.Safe.t -> (host,string) result
val read_host : string -> (host,string) result
val write_host : string -> host -> unit
