FAIL — do not integrate `40abfa63c`. R1-A remains Deferred.

Review boundary:

- Original base: `3243e1710c0b9a37b496d25848a13d4bd9ffb9a2`
- Prior reviewed tip: `2678fbcd0bc61a3122f983d8cd3d90b8902863e6`
- New candidate: `40abfa63c0941e5167eccd2682245c8a9fc9bd46`
- Repair-2 changes three authorized paths only.
- Tracked tree clean; `.luna-wo/` remains untracked; no trailers or push.

First blocker: `undeclared_slot_mutation` replaces the valid source argv reference with `Typed_slot "undeclared"`. The profile still declares `source_slot`, but argv no longer references it. The probe therefore contains both an undeclared slot and a missing occurrence of the declared source slot. `Undeclared_slot` wins only because it precedes occurrence validation. This violates the requirement that all other declarations and argv tokens remain coherent.

Second blocker: the duplicate-slot-ID probe renames the artifact slot to `source` and puts `source` twice in argv. This combines duplicate declared slot IDs with duplicate template occurrences. `Duplicate_slot_id` again wins only by precedence.

The remaining prior blockers are closed:

- length framing and argv-order sensitivity pass;
- case and capability sets are canonical, with distinct reorder, duplicate, omission, and duplicate-free same-cardinality substitution probes;
- all internal nominals, digest syntax, and route provenance are validated;
- authorization uses registry validation and deterministic lookup;
- `Accepted` exposes only typed identity and approved digest accessors;
- all six sealed profiles contain fixed literal 64-hex digest oracles;
- `..`, missing output, wrong direction, wrong role, zero cardinality, coherent map-only, and wrong atomic publication have exact failure controls;
- no ignored `domain_controls` remain;
- raw receipt goldens, six sealed profiles, 48 identity mutations, empty production registry, installed package/API boundary, root-only CMI, and parity byte identity remain valid;
- claim boundary remains `0 example / 16 test-only / 0 absent`.

Independent focused receipt, API, SHA-256, install, findlib, parity self/audit/generated, shell syntax, and diff checks passed. Completeness exited 2 as required. The broad backend suite had passed at the immediately preceding manager-reviewed tip and was not repeated by this reviewer.

Green gates do not override the two non-discriminating mutations. No files were edited or saved by the reviewer.
