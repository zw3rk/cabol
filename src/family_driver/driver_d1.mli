type artifact_kind = Cabol_family_evidence.Route_profile_d1.artifact_kind =
  | Uplc
  | Compact_uplc
  | Source_map
  | Fingerprint
  | Blueprint
  | Flat
  | Double_cbor

type exit_disposition = Cabol_family_evidence.Route_profile_d1.exit_disposition =
  | Success
  | Controlled_reject
  | Evidence_error

module Entry : sig
  type t

  val route_id : t -> string
  val case_id : t -> string
  val case_class : t -> [ `Positive | `Negative | `Invalid ]
  val route_profile_id : t -> Cabol_family_evidence.Route_profile_id.t
  val route_profile_sha256 : t -> Cabol_family_evidence.Sha256_hex.t
  val argv : t -> string array

  (** Absolute accepted process directory; caller cwd for no-output routes. *)
  val cwd : t -> string
  (* Returns a defensive copy of the complete accepted argv. The executable
     token is the absolute path resolved from the captured invocation context. *)
  val logical_source : t -> string
  (* The accepted absolute case-source path. *)
  val source_path : t -> string
  (* The private directory reserved by D1 for this route. *)
  val artifact_directory : t -> string
  (* Returns a defensive copy of the accepted typed output destinations. *)
  val outputs : t -> (artifact_kind * string) array
  (* Applies only the accepted R1 exit policy. It does not parse output. *)
  val classify_exit : t -> int -> exit_disposition
end

type error

module Plan : sig
  type t

  val entries : t -> Entry.t list
  val artifact_root : t -> string
  (* The absolute initial invocation directory captured by [prepare]. *)
  val invocation_directory : t -> string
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
