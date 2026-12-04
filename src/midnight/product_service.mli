(** Shared native admission and compilation. Prepared values bind the ABI,
    execution IR and native eligibility checked together before any tools run. *)
type prepared
type diagnostic = Checked_input.diagnostic

val prepare_checked : ?ir_major:int -> Checked_input.checked -> (prepared, diagnostic list) result
(** Family route. Always uses shared typed admission's immutable result. *)

val prepare_privacy : ?ir_major:int -> Privacy_input.checked -> (prepared, diagnostic list) result
(** Family route for the typed privacy boundary. Always lowers the immutable
    checked result and records its source-only provenance in the ABI. *)

val prepare_map : ?ir_major:int -> Map_input.checked -> (prepared, diagnostic list) result
(** Typed family map route. Retains the current exact C1 opt-in policy and
    records original frontend declaration, entry and expression provenance. *)

val prepare_map_privacy : ?ir_major:int -> Map_privacy_input.checked ->
  (prepared, diagnostic list) result
(** Additive exact C3 composition: an enrolled private hash/key guard precedes
    one checked map adjustment while both remain in one proof circuit. *)

val prepare_bounded_vector : ?ir_major:int -> Bounded_vector_input.checked ->
  (prepared, diagnostic list) result
(** Fixed two-element public Uint64 vector route. Only statically selected
    element writes/returns and scalar ledger reads are represented. *)

val prepare_legacy : ?ir_major:int -> Midnight_ir.t -> (prepared, diagnostic list) result
(** Trusted compatibility route for existing checked CABOL capabilities outside
    the migrated Boolean input. Family adapters must use [prepare_checked]. *)

val ir : prepared -> Midnight_ir.t
val abi_text : prepared -> string
val circuits : prepared -> Direct_executor_template.circuit list
val map_capability : prepared -> Yojson.Safe.t option
(** Derived C1 map capability for promoted bundles; [None] for scalar
    bundles, whose manifests omit the field and stay byte-compatible. *)

val source_check_json : prepared -> Yojson.Safe.t

val compile : ?timeout_seconds:int -> ?on_diagnostic:(string -> unit) ->
  prepared -> toolchain:Direct_toolchain.resolved -> source_digest:string ->
  output_dir:string -> unit -> (Direct_lifecycle.compilation, Direct_lifecycle.error) result
(** Bounds the whole native compilation, in addition to individual tool bounds,
    and reuses native serialization, key generation and atomic publication.
    A completed compile retains proof verification [not-requested]. *)
