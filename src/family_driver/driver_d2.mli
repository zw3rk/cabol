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

module Snapshot : sig
  type presence = Missing | Present

  module Output : sig
    type t
    val kind : t -> Driver_d1.artifact_kind
    val path : t -> string
    val presence : t -> presence
    val bytes : t -> bytes option
    val length : t -> int option
    val sha256 : t -> Cabol_family_evidence.Sha256_hex.t option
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

  type t
  val observations : t -> Observation.t list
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

  (** Read every present typed output through verified no-follow descriptors
      and bind its exact bytes, length, SHA-256, or explicit absence. The run
      remains live, so callers can build evidence from the snapshot and later
      pass the same run to [consume] or D3. Repeated snapshots are allowed.
      The fixed limits are 16 MiB per file and 64 MiB combined. Returned byte
      arrays are defensive copies. A snapshot error leaves the run and its
      private layout available for inspection or release. *)
  val snapshot : t -> (Snapshot.t, error) result

  (** Read every present typed output through verified no-follow descriptors,
      bind exact bytes/length/SHA-256 and explicit absence, then release the
      private layout. The fixed limits are 16 MiB per file and 64 MiB combined.
      A successful consume is one-shot; [release] and another [consume] then
      fail with [run-already-released]. A snapshot failure also attempts
      release. If release succeeds, the snapshot error is returned and the run
      becomes released. If release fails, the cleanup error is returned and
      the residue stays available for inspection. As with [release], identity
      checks detect sequential and accidental changes. They do not claim a
      coherent snapshot against a hostile same-UID process that continuously
      changes a regular file in place. *)
  val consume : t -> (Snapshot.t, error) result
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
