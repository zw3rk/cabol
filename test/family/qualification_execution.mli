(** Private checked provenance for the same accepted A/B inputs. *)
type retained
val freeze : string -> (retained, string) result
type t
val capture :
  route:L4_public_route_runner.Route.t ->
  reproducible:Cabol_family_evidence.Reproducibility_r5.Reproducible.t ->
  snapshot_a:Cabol_family_driver.Driver_d2.Snapshot.t ->
  snapshot_b:Cabol_family_driver.Driver_d2.Snapshot.t ->
  retained_a:retained -> retained_b:retained ->
  compiler_path:string -> compiler_sha256:string ->
  compiler_before_a:string -> compiler_before_b:string ->
  jobs_a:int -> jobs_b:int -> (t, string) result
val json : t -> Yojson.Safe.t
val files : t -> (string * bytes) list
