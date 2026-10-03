(** Single authoritative offline product bundle validator. Never imports JS or
    invokes a tool. A top-level symlink is resolved once; internal symlinks fail. *)
type error = { code : string; detail : string }
val check : root:string -> (Yojson.Safe.t, error) result
val public_profile : Direct_toolchain.resolved -> Yojson.Safe.t
val write_manifest : root:string -> source_digest:string ->
  toolchain:Direct_toolchain.resolved -> circuits:Direct_executor_template.circuit list ->
  (unit, error) result
(** Called only after executor, ABI, execution IR, assets and metadata exist.
    Writes deterministic immutable content bytes. No readiness/evidence fields. *)
