(** Private checked provenance, bound at the live generation owner. *)
type generation
val seal_generation :
  member:Cabol_family_evidence.Publication_input_d3.Accepted.t ->
  publication:Cabol_family_driver.Driver_d3.Publication.t ->
  snapshot:Cabol_family_driver.Driver_d2.Snapshot.t -> directory:string ->
  compiler_path:string -> compiler_before:string -> jobs:int ->
  (generation, string) result
val generation_directory : generation -> string
type t
val capture :
  route:L4_public_route_runner.Route.t ->
  reproducible:Cabol_family_evidence.Reproducibility_r5.Reproducible.t ->
  generation_a:generation -> generation_b:generation ->
  publication_a:Cabol_family_driver.Driver_d3.Publication.t ->
  publication_b:Cabol_family_driver.Driver_d3.Publication.t ->
  compiler_sha256:string -> (t, string) result
val json : t -> Yojson.Safe.t
val files : t -> (string * bytes) list
