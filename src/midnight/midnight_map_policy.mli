(** Narrow C1 map promotion policy for N4.

    Exactly one ledger cell 0 [Map<Bytes<32>, Uint<64>>], initially empty,
    with scalar public key/value inputs. Each admitted circuit is either one
    present read, or one disclosed insert followed by one present read of
    the same cell and key, returning the read result.

    Classification matches graph/operand identity only, never
    source/circuit/wire names. Only pure reference-copy [eval] steps are
    allowed; computed keys, branches, witnesses, extra/mixed queries,
    repeated reads, multiple cells, wrong widths and raw DATA are rejected.
    Eval and read destinations are single-assignment (public, constant and
    ledger wires are never overwritten), each query origin is checked at
    its own position, and each body holds exactly one return at its end.
    The broader [Direct_executor_template.validate_map_audit] remains a
    private helper: passing it is necessary but never sufficient.

    Only the exact environment value [CABOL_MIDNIGHT_MAP_READS=1] admits
    this capability. Absent, empty, ["0"] or malformed settings fail before
    tooling or network work. *)

val env_var : string
(** Environment opt-in variable name. *)

val capability_id : string
(** Exact ["c1-map-bytes32-uint64-v1"] capability identifier. *)

val opt_in_enabled : unit -> bool
(** True only when the environment holds exactly ["1"]. *)

val validate_for_product :
  abi:Yojson.Safe.t -> exec:Yojson.Safe.t ->
  (Direct_executor_template.circuit list * Yojson.Safe.t option,
   Direct_executor_template.error) result
(** Shared admission used by every product entry path.

    - [Ok (circuits, None)]: scalar bundle validated by
      [Direct_executor_template.validate]; capability omitted.
    - [Ok (circuits, Some capability)]: narrow C1 bundle validated by the
      audit shape plus the narrow graph checks below, with opt-in exactly
      ["1"]. [capability] is the exact [mapCapability] object:
      [{"id";"cell";"keyWidth";"valueWidth";"circuits"}] with per-circuit
      rows [{compactName; queryShape}] in execution order, where
      [queryShape] is ["present-read"] or ["insert-present-read"].
    - [Error]: everything else, including map shapes without the exact
      opt-in, broader audit-only shapes, and malformed scalar bundles. *)
