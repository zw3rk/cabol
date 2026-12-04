# Real official-tool audit — rerun at HEAD (S2)

**Date:** 2026-09-29 (MUS-R12 Item 1)
**Slice:** S2 of `lode/MIDNIGHT_NEXT.md`, rerun of the 2026-08-26 audit
at HEAD (`5dd862f07`-era branch; exact HEAD in R12 REPORT).
**Result:** serializer gate **PASS**; proof-tool gate **PASS** (all
artifact digests byte-identical to 2026-08-26); runner gate
**blocked** (`proof-runner-tool-not-configured` — no
`midnight-proof-runner` binary exists). Overall exit 1 fail-closed
(`officialZkir:false`, `rawZkirEmitted:false`) — correctly, and the
expected SUCCESS condition for this item.

Prior dossier (cite):
`lode/critical-review/zkir-real-tool-audit-2026-08-26/EVIDENCE.md`.

## Tool provenance

Rebuilt from the pinned source tree via the audited recipe on branch
`feature/midnight-zkir-field-vector-index` (throwaway worktree
`/private/tmp/cabol-midnight-zkir-tools`, HEAD `2fc58162a`):

- Binary: `zkir`, `--version` → `midnight-zkir 2.1.0`.
- Source: `midnightntwrk/midnight-ledger` rev
  `b3551952593f44e82308ca4802bfb849453ea199` (ledger-8, crate
  `midnight-zkir 2.1.0`), locked build, rustc 1.95.0.
- Store path:
  `/nix/store/rsr39j4apdr0hrg73vafdr2yd8mksl8f-midnight-zkir-cli-local-test-2.1.0/bin/zkir`
  — IDENTICAL to the 2026-08-26 store path (same derivation).
- Binary sha256:
  `ad0ab522f9f513614f21544043e55f3c17d3a8c9c6de667ffad102e64b0f702a`
  — DIFFERS from 2026-08-26
  (`ed34bba18a5f11f4683e611ec5c92614da296572324c7d9be121a2c6fb109e89`).
  Cause (verified): the binary embeds 673 absolute build-dir paths
  (`/nix/var/nix/builds/nix-…`, e.g. panic locations); the build
  directory differs on every build, so same-derivation rebuilds are
  byte-distinct. Benign, deterministic cause; functional behavior
  verified identical below.
- Cargo.lock sha256:
  `c24063a5f8409c80a679ceeb330c38bfe19692098589f5510ca35c836aca240a`
  (source store path
  `/nix/store/4v9r9l2jxgh1s8x0pprix1qr25n83r12-source`).
- Provenance package:
  `/nix/store/64p33llj0j43m5f7d966sx0yi0ggpnn8-midnight-zkir-cli-local-test-provenance`
  (`manifest.json`, format `cabol-midnight-zkir-cli-provenance` v1;
  `executableSha256` field matches the binary sha above).

## Reproduce

```
make midnight-official-audit \
  CABOL_MIDNIGHT_OFFICIAL_ZKIR=/private/tmp/zkir-2.1.0-result/bin/zkir
```

(out-link `/private/tmp/zkir-2.1.0-result` → store path above).
Note: the out dir `build/midnight-official-audit` MUST be clean —
the first 2026-09-29 attempt against the leftover 2026-08-26
`direct-zkir/` tree was correctly refused with
`not-invoked-stale-artifacts-present` /
`not-run-stale-official-artifacts-present` (skip signature:
`externalValidationStatus = stale-official-artifacts-present`,
`externalProofToolLifecycleStatus = not-run`). That refusal is
evidence FOR the stale-artifact guard, not a bug: the guard
correctly refused to promote or execute against stale 2026-08-26
artifacts. The evidence below is from the clean re-run.

Controller-ordered verification (2026-09-29, post-Item-2): the out
dir was wiped again and the audit re-executed clean. Result:
serializer PASS, proof-tool PASS, runner blocked, exit 1, with
byte-identical digests to those recorded below — the dossier
stands as written.

## Gate 1 — serializer validation + promotion: PASS

- Pin intake: `serializerPinValidationStatus = valid-official-pin`
  (contract `midnight-zkir-ir-json-v2`,
  `midnight-zkir-2.1.0-ledger-8-b355195`).
- External validation:
  `'zkir' mock-compile '…/direct-zkir/official-text/commit.ir-source-v2.zkir'`
  → exit 0, stderr
  `Mock compiling circuit "…" (k=13, rows=2024)` — identical shape
  to 2026-08-26.
- `externalIrSourceValidationStatus = external-validation-succeeded`.
- Promotion produced `direct-zkir/official/commit.zkir` (1006 B) +
  `commit.zkir.map.json`, byte-identical to the validated IrSource
  text (sha256
  `d7f8d21a38f4533bfc3a0305730d9efd4bedbba770af8e188561d3ea51deedf6`)
  — the SAME digest as the 2026-08-26 promoted text.

File-shape note (not drift in validated content): HEAD additionally
emits `direct-zkir/official-text/commit.zkir.candidate` (1647 B), a
comment-headed wrapper (`cabol-official-direct-zkir-text-candidate
v1`); the validated/promoted IrSource bytes are unchanged.

## Gate 2 — proof-tool lifecycle: PASS

- Invocation:
  `'zkir' compile '…/official/commit.zkir' '…/official/commit.prover'
  '…/official/commit.verifier'` → exit 0, stderr
  `Compiling circuit "…" (k=13, rows=2024)`.
- `externalProofToolLifecycleStatus = external-proof-artifacts-generated`,
  `binaryKeyLifecycleStatus = external-proof-artifacts-generated`,
  `contractStatus = configured-proof-artifact-lifecycle-succeeded`.
- Trusted outputs, all byte-identical to 2026-08-26:

| Artifact | Size | sha256 |
|---|---|---|
| `commit.bzkir` | 91 B | `915bab14373d456f43ea6196618bf3a6d5220b7df76133b72569fe5b78e3ab66` |
| `commit.prover` | 2,811,369 B | `45695a20d2bb7d85843329cb9050e198b7f4670ac537ae573338f340fc71951d` |
| `commit.verifier` | 2,119 B | `873cd0a65dc702459417a9fee908b4267d18f14725fd7a078e3b91cdda6be1e5` |

- `lifecycleStatus = official-proof-artifacts-generated-proof-runner-not-configured`.

## Gate 3 — proof runner: BLOCKED (exact statement)

No `midnight-proof-runner` binary exists upstream (zero hits in the
pinned tree; re-verified by controller 2026-09-29); the audit ran
with `CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER` unset.

- `officialDirectProofRunner/status = proof-runner-tool-not-configured`.
- Runner evidence row unchanged:
  `evidenceSourceStatus = public-runner-contract-evidence-unavailable`,
  `currentHarnessStatus = test-harness-only`,
  `publicExecutionEvidenceStatus = pending-audited-real-tool-contract`.
- Compile stays fail-closed: `officialZkir:false`,
  `rawZkirEmitted:false`; `diagnostics.json` carries
  `MIDNIGHT-BACKEND-MODE-UNAVAILABLE`, which is the STANDING
  expected posture of official-direct-zkir (backend.ml policy
  message — present in every audit run including the passing
  2026-08-26 one), not a failure signal and not a gate-skip
  cause; audit exit 1.

Unblock path: MUS-R12 Item 4 (proof-server adapter) or an upstream
published runner matching the pinned
`midnight-proof-runner prove-and-verify` contract.

## Drift vs 2026-08-26

1. Binary bytes differ (embedded build paths; benign, cause
   verified). Store path identical. All tool BEHAVIOR verified
   identical: same k/rows, same artifact digests.
2. New wrapper artifact `commit.zkir.candidate` (comment-headed);
   validated/promoted bytes unchanged.
3. Stale-output refusal observed live on the first attempt
   (fail-closed staleness detection); clean re-run is the evidence
   run.
