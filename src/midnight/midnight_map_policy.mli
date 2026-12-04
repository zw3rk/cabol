(** Exact additive C1–C5 map promotion policy.

    C1–C4 use one initially empty [Map<Bytes<32>, Uint<64>>] ledger cell;
    C5 uses two ordered cells of that type. C1 admits a present read or
    disclosed insert/read. C2 adds checked credit/debit, C3 binds a fixed
    witness/hash guard before adjustment, C4 checks a distinct-key transfer,
    and C5 checks a same-key transfer between the two cells.

    Classification matches graph/operand identity only, never
    source/circuit/wire names. Each additive graph pins its permitted
    operations, public inputs, query order, and old-value arithmetic lineage.
    Computed keys, unbound branches/witnesses, extra queries, wrong widths,
    and raw DATA are rejected.
    Eval and read destinations are single-assignment (public, constant and
    ledger wires are never overwritten), each query origin is checked at
    its own position, and each body holds exactly one return at its end.
    Structural executor validation remains necessary but never sufficient.

    Only the exact environment value [CABOL_MIDNIGHT_MAP_READS=1] admits
    these capabilities. Absent, empty, ["0"] or malformed settings fail before
    tooling or network work. *)

val env_var : string
(** Environment opt-in variable name. *)

val capability_id : string
(** Exact ["c1-map-bytes32-uint64-v1"] capability identifier. *)

val rmw_capability_id : string
(** Additive C2 capability for exact checked Uint64 map credit/debit. *)

val opt_in_enabled : unit -> bool
(** True only when the environment holds exactly ["1"]. *)

val validate_for_product :
  abi:Yojson.Safe.t -> exec:Yojson.Safe.t ->
  (Direct_executor_template.circuit list * Yojson.Safe.t option,
   Direct_executor_template.error) result
(** Shared admission used by every product entry path.

    - [Ok (circuits, None)]: scalar bundle validated by
      [Direct_executor_template.validate]; capability omitted.
    - [Ok (circuits, Some capability)]: exact C1–C5 bundle validated by
      structural and graph checks, with opt-in exactly
      ["1"]. [capability] is the exact [mapCapability] object:
      [{"id";"cell";"keyWidth";"valueWidth";"circuits"}] for C1–C4 and
      [{"id";"cells";"keyWidth";"valueWidth";"circuits"}] for C5, with
      [{compactName; queryShape}] rows in execution order.
    - [Error]: everything else, including map shapes without the exact
      opt-in, broader audit-only shapes, and malformed scalar bundles. *)
