(** Internal, default-off elapsed instrumentation. Only the exact environment
    value [CABOL_MIDNIGHT_PHASE_TIMINGS=1] enables a context (dev/test builds
    only: release builds ignore every compiler debug variable via
    [Cabol_common.Debug_env]). No mutable global
    state is used. Disabled scopes call their body without clock or output work.

    Enabled scopes emit [midnight-phase <fixed-label>.ok|error <seconds>] to
    stderr on completion, including exceptions. Output failures are ignored.
    Values and raw exception backtraces are preserved. Labels cannot carry
    paths, contract names, input values or digests.

    Times use [Unix.gettimeofday], a portable wall clock, not a monotonic or CPU
    clock. Clock adjustments can distort elapsed time; negative deltas clamp to
    zero. Only compare runs with stable clocks and comparable host load. Scopes
    are inclusive: compile contains compile-ir; compile-ir contains its coarse
    phases; package-prepare contains exec-ir and package; package contains its
    child phases; package-assemble includes one package-executor-sha256. Do not
    sum parents with children. Proof-index-provisional includes comparison.
    Initial-writes also includes initial IR/exec-IR serialization; final-writes
    includes final IR/diagnostic/replay serialization. Package-assets includes
    the existing asset copies and their digests. Repeated labels represent
    separate invocations. Unwrapped work remains in the parent remainder.
    Legacy-summary covers summary construction, printing and flushing after
    compile returns. File-sha256-read includes opening, reading and closing;
    file-sha256-hash is its following sibling. Artifact-md5 covers Digest.file.
    These file scopes can occur inside compile phases or legacy-summary; do
    not add them to their inclusive parents. An .ok marks a returned body,
    not semantic success, proof, or readiness. A file-scope exception can be
    caught by the existing digest helper and returned as None.
    No record is guaranteed for a process killed before its scope completes. *)
type t

type phase =
  | Compile
  | Legacy_summary
  | File_sha256_read
  | File_sha256_hash
  | Artifact_md5
  | Compile_ir
  | Frontend_validation
  | Lower
  | Compact
  | Abi
  | Plan
  | Boundary
  | Draft
  | Wire_program
  | Encoder_input
  | Emitter
  | Emitter_map
  | Official_text
  | Raw_preview
  | Raw_encoder
  | Raw_text
  | Raw_artifact
  | Artifact_parse
  | Sidecars
  | Initial_writes
  | Toolchain
  | Serializer_validation
  | Serializer_promotion
  | Proof_lifecycle
  | Proof_preflight
  | Proof_replay
  | Digest_binding
  | Final_writes
  | Comparison
  | Comparison_write
  | Manifest
  | Proof_index
  | Proof_index_provisional
  | Manifest_writes
  | Package_prepare
  | Exec_ir
  | Package
  | Package_exec_sha256
  | Package_assemble
  | Package_index_write
  | Package_index_sha256
  | Package_executor_sha256
  | Package_assets
  | Package_metadata_write

val from_env : unit -> t
val with_phase : t -> phase -> (unit -> 'a) -> 'a
