val sha256 : string -> string
val host_id : Wire.source_ref -> string
val node_id : host:string -> Wire.node_path -> constructor:string -> Wire.span -> string
val binding_group : string -> string
val declaration_id : host:string -> Wire.namespace -> owner:Wire.node_ref -> role:string -> name_occurrences:Wire.node_ref list -> string
val occurrence_id : host:string -> Wire.node_ref -> name:string -> role:string -> string
val obligation_id : host:string -> Wire.node_ref -> kind:string -> string
