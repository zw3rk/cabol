(** Private immutable inputs for the existing live full40 owner. *)
type t
val capture : repo_root:string -> closure_root:string -> commit:string -> tree:string ->
  executables:(string * string) list -> source_directory:string ->
  preview_directory:string -> frozen_directory:string -> t
val json : t -> Yojson.Safe.t
val provenance : t -> Yojson.Safe.t
val payloads : t -> (string * bytes) list
val verify : t -> unit
val bind_candidate : t -> Qualification_candidate_core.t -> unit
module For_test : sig
  val parse : bytes -> Yojson.Safe.t
  val descriptor : string -> Yojson.Safe.t -> string * bytes
  val check_same_compile : sources:Yojson.Safe.t list -> payloads:(string * bytes) list ->
    source_path:string -> source:bytes -> pretty:bytes -> unit
end
