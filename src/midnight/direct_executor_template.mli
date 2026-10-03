(** Installed, versioned generator and non-executing scalar execution-IR check. *)
type error = { code : string; detail : string }
type circuit = { source_name : string; compact_name : string; classification : string }
val identity : Yojson.Safe.t
val validate : abi:Yojson.Safe.t -> exec:Yojson.Safe.t -> (circuit list, error) result
val render : contract_name:string -> exec_ir_text:string -> circuits:circuit list -> string
val required_assets : circuit -> string list
val circuit_json : circuit -> Yojson.Safe.t
