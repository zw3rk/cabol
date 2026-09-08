(** Private temporary output.  No partial or complete result implies acceptance. *)
exception Rejected of string
type t
val start : repo_root:string -> parent:string -> destination_leaf:string ->
  routes:L4_public_route_runner.Route.t list -> inputs:Yojson.Safe.t ->
  provenance:Yojson.Safe.t -> t
val add : t -> route:L4_public_route_runner.Route.t ->
  execution:Qualification_execution.t -> Qualification_candidate_core.t -> unit
val abort : t -> unit
val finish : t -> string
