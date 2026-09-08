(** Opt-in owner of unaccepted candidate outputs. No accepted projection. *)
type t
val from_environment : repo_root:string -> closure_root:string -> commit:string -> tree:string ->
  executables:(string * string) list -> census:L4_public_route_runner.t -> t option
val add : t -> route:L4_public_route_runner.Route.t ->
  reproducible:Cabol_family_evidence.Reproducibility_r5.Reproducible.t ->
  publication_a:Cabol_family_driver.Driver_d3.Publication.t ->
  publication_b:Cabol_family_driver.Driver_d3.Publication.t ->
  generation_a:Qualification_execution.generation -> generation_b:Qualification_execution.generation -> unit
val finish : t -> unit
val abort : t -> unit
module For_test : sig
  val compiler_identity : route:L4_public_route_runner.Route.t -> (string * string) list -> string
  val abort_fixture : ?publication_failure:Qualification_candidate_bundle.For_test.failure ->
    publish:bool -> fail_report:bool -> repo_root:string -> parent:string -> destination_leaf:string ->
    routes:L4_public_route_runner.Route.t list -> unit -> unit
  (** Explicit Bundle writer fixture; never a fabricated accepted route. *)
  val publish_fixture : ?failure:Qualification_candidate_bundle.For_test.failure ->
    repo_root:string -> parent:string -> destination_leaf:string ->
    routes:L4_public_route_runner.Route.t list -> unit -> unit
end
