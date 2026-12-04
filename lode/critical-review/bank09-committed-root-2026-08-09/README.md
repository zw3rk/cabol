# Bank-09 Wave-11B committed-root extractor — scoped pass

**Date:** 2026-08-09

**Classification:** **PASS-SCOPED**

Wave-11B closes the second ordered Wave-9 frontier at the generic extractor
boundary. The accepted extractor canonicalizes a typed decision DAG into a
complete schema-v2 structural table and compares that exact value against the
separate committed root. Hashes are evidence metadata, not the trust boundary.

## Decisive repair

The historical `12213568` extractor required an `expectedRoot` inside the same
untrusted trace. Its tests recomputed local identities after terminal/edge
swaps but left `expectedRoot` stale. When the same field is also
recomputed, the old extractor accepts both mutations.

The accepted runner materializes that exact historical source and proves both
acceptances. The new trace schema rejects `expectedRoot`. Both exact mutants
retain transport node count/order/IDs and all boundary fields; they preserve
provenance kind/producer while updating only `artifactPath` to bind each mutant
file. They recompute every affected identity and successfully pass the actual
new canonicalizer/type checker. Their complete root bytes and SHA differ from
the positive root; only the independent commitment comparison rejects them
with `committed root mismatch`.

## Accepted structure and provenance

The canonical table uses dependency height and exact structural ordering,
preserves ordered arguments and then/else edges, and contains all-and-only the
root's transitive structure. Every input node is reachable; reachable duplicate
expressions coalesce under exact equality. A forced single hash bucket proves
different structures do not alias.

The committed root has schema version 2, root index 35, and 36 unique nodes.
Its artifact is 2,745 bytes with SHA-256
`f78d0991ebc261f4e45a7f1a23310b77f50871ad29a7875c8d4de765249dc41c`;
the canonical bytes without the newline are 2,744 bytes with SHA-256
`5bf6afd61a2d895662e58e9cb5240a862b90e88026e491a270034cff81737f17`.

The output binds and independently recomputes:

- contract SHA-256 `51d529f559b48ab0e914eab068a50b1a3042fd88b64a879c3a6af28b08d6d241`;
- pinned `ObsCongruenceProbeBase.lean` SHA-256
  `b6ac31b05a35a34569f0cec71e147c581cc74a928061768c3214cc63c8526bee`;
- accepted `DecisionDagCore.lean` SHA-256
  `1d5c50a75944028e94622b45b15bed981693beb321dabeb5668437d85ff89182`;
- committed-root path/hash; and
- raw trace path/byte count/SHA separately from canonical-root bytes/SHA.

The extractor's supported operations exactly match Wave-11A. The candidate's
extra `int-neg`, `bool-not`, `int-le`, `int-gt`, and `int-ge` are each rejected.
Terminals carry explicit `success`/`failure` verdicts and meanings.

## Bounded implementation and review

Copilot Luna was quota-blocked. The bounded Codex/Luna fallback exited 0 after
about 24 minutes and left exactly the three allowed files, but its self-report
was not accepted. Manager review added missing canonical, mutation, provenance,
path, and negative controls.

The final manager runs exited 0 in 6.87 and 6.93 seconds with peak RSS
25,067,520 and 24,985,600 bytes. A Sol-xhigh audit first rejected conflated
pinned-fixture/checker provenance. After repair, a fresh review ran the full
matrix with exit 0 in 7.64 seconds at 25,034,752 bytes and returned PASS.

Controller verification also passed the extractor matrix, the Wave-11A typed
checker runner with all 33 axiom records, the 24/24 status gate, structural
integrity, and the project axiom allowlist.

## Claim boundary and next frontier

This is an untrusted generic extractor qualification. Production mode still
rejects because there is no genuine normalized structured CEK trace producer
or artifact. There is no Lane C, bank-09 semantic certificate, H1 result,
symbolic CEK, `.prop`/`.exec` bridge, free-leaf result, or UniversalLift 7/7.

Wave-9 and H1 remain **DEFERRED, not falsified**. Frontier 3—the genuine
normalized structured CEK residual trace emitter/artifact—is next.

- `productClosed`: `24/24 unchanged`
- `universalLiftRebuild`: `6/7 unchanged`
- `bank09UniversalLift`: `trusted-digest-only`
- `freeLeaf`: `hard-deferred-by-proof`
- `newValidOrFalsifiedClaim`: `false`

No push or deployment was performed.
