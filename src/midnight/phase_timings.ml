type t = bool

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

(* Lane 86 r32 (review r30 NONBLOCKING): compiler debug variables
   route through [Cabol_common.Debug_env], which ignores them in
   release-profile builds — the release binary no longer honours
   [CABOL_MIDNIGHT_PHASE_TIMINGS]. *)
let from_env () =
  Cabol_common.Debug_env.getenv_opt "CABOL_MIDNIGHT_PHASE_TIMINGS" = Some "1"

let label = function
  | Compile -> "compile"
  | Legacy_summary -> "legacy-summary"
  | File_sha256_read -> "file-sha256-read"
  | File_sha256_hash -> "file-sha256-hash"
  | Artifact_md5 -> "artifact-md5"
  | Compile_ir -> "compile-ir"
  | Frontend_validation -> "frontend-validation"
  | Lower -> "lower"
  | Compact -> "compact"
  | Abi -> "abi"
  | Plan -> "plan"
  | Boundary -> "boundary"
  | Draft -> "draft"
  | Wire_program -> "wire-program"
  | Encoder_input -> "encoder-input"
  | Emitter -> "emitter"
  | Emitter_map -> "emitter-map"
  | Official_text -> "official-text"
  | Raw_preview -> "raw-preview"
  | Raw_encoder -> "raw-encoder"
  | Raw_text -> "raw-text"
  | Raw_artifact -> "raw-artifact"
  | Artifact_parse -> "artifact-parse"
  | Sidecars -> "sidecars"
  | Initial_writes -> "initial-writes"
  | Toolchain -> "toolchain"
  | Serializer_validation -> "serializer-validation"
  | Serializer_promotion -> "serializer-promotion"
  | Proof_lifecycle -> "proof-lifecycle"
  | Proof_preflight -> "proof-preflight"
  | Proof_replay -> "proof-replay"
  | Digest_binding -> "digest-binding"
  | Final_writes -> "final-writes"
  | Comparison -> "comparison"
  | Comparison_write -> "comparison-write"
  | Manifest -> "manifest"
  | Proof_index -> "proof-index"
  | Proof_index_provisional -> "proof-index-provisional"
  | Manifest_writes -> "manifest-writes"
  | Package_prepare -> "package-prepare"
  | Exec_ir -> "exec-ir"
  | Package -> "package"
  | Package_exec_sha256 -> "package-exec-sha256"
  | Package_assemble -> "package-assemble"
  | Package_index_write -> "package-index-write"
  | Package_index_sha256 -> "package-index-sha256"
  | Package_executor_sha256 -> "package-executor-sha256"
  | Package_assets -> "package-assets"
  | Package_metadata_write -> "package-metadata-write"

let with_phase enabled phase body =
  if not enabled then body ()
  else
    let started = try Some (Unix.gettimeofday ()) with _ -> None in
    let finish status =
      (* Instrumentation must never replace a result or the body's exception. *)
      try
        match started with
        | None -> ()
        | Some started ->
            let elapsed = max 0. (Unix.gettimeofday () -. started) in
            Printf.eprintf "midnight-phase %s.%s %.6f\n%!"
              (label phase) status elapsed
      with _ -> ()
    in
    match body () with
    | value -> finish "ok"; value
    | exception exn ->
        let backtrace = Printexc.get_raw_backtrace () in
        finish "error";
        Printexc.raise_with_backtrace exn backtrace
