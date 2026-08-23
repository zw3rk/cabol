type disposition = Driver_d1.exit_disposition =
  | Success
  | Controlled_reject
  | Evidence_error

type process_status = Exited of int | Signaled of int

type error

module Output : sig
  type t
  val kind : t -> Driver_d1.artifact_kind
  val path : t -> string
end

module Observation : sig
  type t
  val entry : t -> Driver_d1.Entry.t
  val status : t -> process_status
  val disposition : t -> disposition
  val stdout : t -> bytes
  val stderr : t -> bytes
  val outputs : t -> Output.t array
end

module Run : sig
  type t
  val observations : t -> Observation.t list

  (* Remove only the accepted typed output files and the private D2 layout.
     Release fails closed if any accepted identity or directory content changed.
     Destructive operations are anchored to verified directory descriptors.
     As with D1 revalidation, this detects sequential and accidental races; it
     does not claim safety against a hostile same-UID process that continuously
     replaces entries between a kernel identity check and [unlinkat]. *)
  val release : t -> (unit, error) result
end

(** Execute each accepted D1 argv directly with [/dev/null] as stdin and the
    captured D1 invocation directory as cwd. [jobs] is in [1, 8]. Each route
    has a 600-second wall limit, a 2,000,000-byte combined stdout/stderr limit,
    and a two-second TERM grace period before KILL. Results stay in manifest
    order. Exit classification comes only from the accepted D1 route profile;
    stdout and stderr never change it.

    SIGHUP, SIGINT, and SIGTERM stop the full batch, remove only verified D2
    artifacts, and return a typed error with normalized exit 129, 130, or 143. *)
val execute : ?jobs:int -> Driver_d1.Plan.t -> (Run.t, error) result

val error_code : error -> string
val error_location : error -> string
val error_message : error -> string
val normalized_exit : error -> int option

(** D2 owns only descendants that remain in the session/process group created
    for the accepted command. A program that deliberately creates a new
    session before observation is outside this containment boundary. *)
