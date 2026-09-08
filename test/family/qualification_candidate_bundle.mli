(** Private temporary output.  No partial or complete result implies acceptance. *)
exception Rejected of string
type t
val start : repo_root:string -> parent:string -> destination_leaf:string ->
  routes:L4_public_route_runner.Route.t list -> inputs:Yojson.Safe.t ->
  provenance:Yojson.Safe.t -> t
val add_inputs : t -> (string * bytes) list -> unit
val add : t -> route:L4_public_route_runner.Route.t ->
  execution:Qualification_execution.t -> Qualification_candidate_core.t -> unit
val abort : t -> unit
type durability = Confirmed | Uncertain of string
type publication = { candidate_sha256 : string; durability : durability }
(** Publication preserves owned files even when durability is uncertain.
    A caller must retain this outcome; completion.json does not assert it. *)
val finish : t -> publication
module For_test : sig
  type failure = After_candidate | After_provenance | Parent_sync
  val finish_fixture : ?failure:failure -> t -> publication
  (** Uses an explicit non-evidence schema, never synthetic route facts. *)
  val publish_fixture : ?failure:failure -> repo_root:string -> parent:string ->
    destination_leaf:string -> routes:L4_public_route_runner.Route.t list ->
    unit -> publication
end
