# Work order — Blaster Wave-11B committed-root extractor

## Objective and boundary

Qualify only Wave-9 frontier 2: a deterministic, content-stable, transitive
committed-root extractor for the generic bank-09-shaped decision DAG, with
exact locally recomputed terminal and branch-edge swap controls.

This is not a genuine CEK trace, bank-09 certificate, Lane C, semantic
connection, H1 result, symbolic CEK, `.prop`/`.exec` bridge, free leaf, or
UniversalLift result. Production mode must reject while the genuine normalized
CEK trace producer/artifact is absent. Do not use the rejected Wave-10R wrapper
or run Lean, Lake, generated product proofs, or CEK work.

## Frozen lane and ACL

- Base: `94e41ca4373f01eff3389c7042c57009f1dc1a7d`
- Worktree: `/Users/angerman/Projects/zw3rk/cabol-w11b-committed-root`
- Branch: `blaster/harden-w11b-committed-root`
- Forensic candidate: `12213568d990733715e3312cfbe938f32240dcd5`
- Allowed paths only:
  - `scripts/extract_blaster_bank09_certificate.py`
  - `scripts/test_extract_blaster_bank09_certificate.sh`
  - `test/blaster_bank09_deep_pin/DecisionDagCommittedRoot.json`

Preserve all controller, frontend, Midnight, generated, scratch, and sibling
worktree state. Never push or add attribution trailers.

## Historical red

Materialize the exact `12213568` extractor with `git show`. Swap both terminal
meanings or the root then/else edges while retaining node count/order/IDs,
fixture, root, scope, boundary, provenance kind/producer, and the fixed
contract/fixture/checker paths. Update only trace `artifactPath` to bind each
mutant's exact repository-relative target. Recompute every affected node
identity and the legacy trace-local `expectedRoot`. Prove the old extractor
accepts both mutants.

The green extractor must reject `expectedRoot` and every caller commitment
field. It canonicalizes each structurally valid mutation successfully, proves
its complete root bytes/SHA differ, and rejects only when comparing against a
separate frozen commitment with `INVALID CERTIFICATE: committed root mismatch`.

## Structural and schema gates

- Use a strict canonical schema-v2 commitment containing the exact root index
  and all-and-only reachable structural nodes—not a digest-only commitment.
- Assign indices bottom-up by dependency height and exact structural ordering,
  preserving operation argument and branch-edge order.
- Require prior/in-bounds child references and complete transitive closure.
- Require every input node to be reachable; reject even an unreachable alias.
- Hash-cons identical reachable structure using exact equality; force one hash
  bucket in tests to make collisions harmless.
- Pin the exact Wave-11A boundary: seven Integer observations, two Option
  Integer observations, and only `int-add`, `int-sub`, `bool-and`, `bool-or`,
  `int-eq`, `int-lt`, and binary `option-int-eq`.
- Emit explicit terminal `success`/`failure` verdicts and meanings.
- Include two distinct equal-height sibling branches and shared continuation.
- Preserve 4 MiB raw, 2,048-record, 512-node, and 128-binding ceilings.
- Reject an approximately 1,100-deep chain with the node-ceiling diagnostic
  before any recursion failure or traceback.

## Provenance and output gates

- Freeze fixture ID, scope, semantic boundary, and commitment path.
- Reject duplicate JSON keys, unknown fields, malformed/canonicality errors,
  absolute/parent/symlink escapes, source identity spoofing, and missing files.
- Bind distinct exact hashes for the CABOL contract,
  `ObsCongruenceProbeBase.lean`, `DecisionDagCore.lean`, and committed root.
- Record raw trace path/bytes/SHA separately from canonical-root bytes/SHA.
- Output remains canonical, deterministic, `untrusted-extractor-only`, and
  `genuine: false`, with no theorem or product result.
- Write atomically; a failed extraction must not replace existing output.

Positive controls cover repeated extraction, alpha-renaming, raw record
reordering, equal-height siblings, reachable duplicate coalescing, all-nine
dependency, terminal orientation, canonical commitment validation, and forced
hash collision. Negatives cover the exact swaps, payload/predicate/observation
changes, missing/decorative observations, stale identities, reachability,
topology, types, all bounds, commitment corruption, paths, duplicate JSON, and
production mode. Every negative asserts nonzero exit and its intended
diagnostic.

## Dispatch, verification, and acceptance

Use `gpt-5.6-luna` impl/high through a middle-manager, preferred Copilot then
bounded Codex fallback, at most two dispatches and 1,800 seconds each.
Dispatcher success is not acceptance. The manager independently reviews,
repairs within ACL, runs two serial final tests under 120 seconds/512 MiB, and
obtains cleared-context Sol-xhigh review.

Required checks:

```sh
bash -n scripts/test_extract_blaster_bank09_certificate.sh
python3 -m py_compile scripts/extract_blaster_bank09_certificate.py
timeout 120 /usr/bin/time -lp bash scripts/test_extract_blaster_bank09_certificate.sh
timeout 120 /usr/bin/time -lp bash scripts/test_extract_blaster_bank09_certificate.sh
git diff --check
```

PASS is `PASS-SCOPED` for frontier 2 only. Any unclosed gate is `DEFERRED at
Wave-11B`; do not weaken tests, raise caps, begin frontier 3, create Lane C, or
change status counters.
