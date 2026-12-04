(** Direct compilation, native key generation, and atomic bundle publication.
    The destination is an atomic symlink to an immutable sibling generation.
    Existing physical directories and foreign links are never overwritten. *)
type error = { code : string; detail : string }
type artifact = { circuit : string; path : string; sha256 : string; size : int;
                  producer : string; tool_sha256 : string option }
type compilation = { descriptor : Yojson.Safe.t; compile_succeeded : bool;
  artifact_ready : bool; deployment_ready : bool; proof_verified : string;
  artifacts : artifact list }
val compile : ?on_diagnostic:(string -> unit) -> ir:Midnight_ir.t ->
  abi_text:string -> toolchain:Direct_toolchain.resolved -> source_digest:string ->
  output_dir:string -> unit -> (compilation, error) result
val publish_prepared : ?on_diagnostic:(string -> unit) ->
  abi_text:string -> exec_ir_text:string -> ir_sources:(string * string) list ->
  toolchain:Direct_toolchain.resolved -> source_digest:string -> output_dir:string ->
  unit -> (compilation, error) result
(** Internal lowered-artifact seam, also used by isolated lifecycle tests.
    Validates the same ABI/exec matrix and exact provable-circuit source set.
    [ir_sources] contains native serializer JSON, never prebuilt keys. *)

val with_publication_signals_blocked : (unit -> 'a) -> 'a
(** Internal publication critical section, exposed for deterministic signal
    regression tests. Restores the caller's mask on success and exception. *)
