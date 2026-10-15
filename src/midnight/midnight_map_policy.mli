(** Exact C1 and additive C2 map promotion policy.

    Exactly one ledger cell 0 [Map<Bytes<32>, Uint<64>>], initially empty,
    with scalar public key/value inputs. C1 retains one present read or one
    disclosed insert followed by a same-key present read. C2 also admits a
    present read, checked Uint64 add/subtract, disclosed same-key update,
    and final same-key read. C2 requires at least one credit/debit entry.

    Classification matches graph/operand identity only, never
    source/circuit/wire names. C1 permits only pure reference-copy [eval]
    steps. C2 permits one bound Uint64 arithmetic result and a Uint64
    literal delta. Computed keys, branches, witnesses, extra/mixed queries,
    repeated reads, multiple cells, wrong widths and raw DATA are rejected.
    Eval and read destinations are single-assignment (public, constant and
    ledger wires are never overwritten), each query origin is checked at
    its own position, and each body holds exactly one return at its end.
    Structural executor validation remains necessary but never sufficient.

    Only the exact environment value [CABOL_MIDNIGHT_MAP_READS=1] admits
    either capability. Absent, empty, ["0"] or malformed settings fail before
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
    - [Ok (circuits, Some capability)]: exact C1 or C2 bundle validated by
      structural and graph checks, with opt-in exactly
      ["1"]. [capability] is the exact [mapCapability] object:
      [{"id";"cell";"keyWidth";"valueWidth";"circuits"}] with per-circuit
      rows [{compactName; queryShape}] in execution order, where
      [queryShape] is ["present-read"], ["insert-present-read"],
      ["credit-present-read"], or ["debit-present-read"].
    - [Error]: everything else, including map shapes without the exact
      opt-in, broader audit-only shapes, and malformed scalar bundles. *)
