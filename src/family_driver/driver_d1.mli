module Entry : sig
  type t

  val route_id : t -> string
  val case_id : t -> string
  val case_class : t -> [ `Positive | `Negative | `Invalid ]
  val route_profile_id : t -> Cabol_family_evidence.Route_profile_id.t
  val argv : t -> string array
  (* Returns a defensive copy of the complete accepted argv. The executable
     token is the absolute path resolved from the captured invocation context. *)
  val logical_source : t -> string
end

type error

module Plan : sig
  type t

  val entries : t -> Entry.t list
  val artifact_root : t -> string
  val revalidate : t -> (unit, error) result
  (* Rejects sequential changes to the captured manifest, inputs, source
     inventory, or private empty layout. This check does not prove freedom
     from a hostile filesystem race after it returns. *)
  val release_unstarted : t -> (unit, error) result
  (* Removes only the verified, empty directories reserved by this plan. *)
end

val prepare :
  manifest_path:string ->
  artifact_parent:string ->
  (Plan.t, error) result

val error_code : error -> string
val error_message : error -> string
