# Real official-tool audit — first execution evidence (S2, partial)

**Date:** 2026-08-26
**Slice:** S2 of `lode/MIDNIGHT_NEXT.md` (MZK-F/I/J row 1).
**Result:** serializer gate **executed against the real pinned tool and
passed**; proof-tool gate **failed on contract drift** (precisely diagnosed);
runner gate remains blocked upstream. Overall compile stays fail-closed
(`officialZkir:false`) — correctly.

## Tool provenance

- Binary: `zkir`, `midnight-zkir 2.1.0`
  (`--version` output: `midnight-zkir 2.1.0`).
- Built via the `feature/midnight-zkir-field-vector-index` flake derivation
  `midnight-zkir-cli-local-test` from
  `pkgs.fetchFromGitHub { owner = "midnightntwrk"; repo = "midnight-ledger";
    rev = "b3551952593f44e82308ca4802bfb849453ea199"; }` — exactly the rev
  pinned in CABOL's selected external contracts.
- Store path:
  `/nix/store/rsr39j4apdr0hrg73vafdr2yd8mksl8f-midnight-zkir-cli-local-test-2.1.0/bin/zkir`
- binary sha256: `ed34bba18a5f11f4683e611ec5c92614da296572324c7d9be121a2c6fb109e89`

## Gate 1 — serializer validation + promotion: PASSED (first real execution)

Fixture: `test/golden/midnight/pure_hash_commitment/pure_hash_commitment.cabol`
(PURE-HASH-COMMITMENT, verified serializer pin JSON as in
`test_midnight.ml:verified_official_serializer_pin`).

- Pin intake: `serializerPinValidation/status = valid-official-pin`.
- External validation (`zkir mock-compile <candidate>`): exit 0,
  stdout `Mock compiling circuit ".../commit.zkir" (k=13, rows=2024)`.
- Promotion produced `direct-zkir/official/commit.zkir` +
  `commit.zkir.map.json`; candidate and promoted text are byte-identical
  (sha256 `d7f8d21a38f4533bfc3a0305730d9efd4bedbba770af8e188561d3ea51deedf6`).

This is the first audited execution of CABOL's IrSource v2.1 writer against
the real upstream serializer at HEAD: the emitted candidate is accepted.

## Gate 2 — proof-tool lifecycle: FAILED on template drift (the finding)

CABOL's pinned compile template
(`src/midnight/backend.ml:2565-2617`,
`official_external_contract.ml` evidence rows):

```
zkir compile <official-zkir-text> <official-zkir-source-map>
             <contract.midnight-abi.json> <binary-zkir-output>
             <prover-key-output> <verifier-key-output>
```

Real upstream CLI at 2.1.0:

```
zkir compile [OPTIONS] <IR_FILE> <PROVER_KEY> <VERIFIER_KEY>
```

- No source-map input, no ABI input, no explicit `.bzkir` output argument.
- The tool writes `<IR basename>.zkir → .bzkir` beside the IR file itself.
- Lifecycle status recorded honestly as
  `external-proof-tool-lifecycle-failed`;
  readiness `blocked-after-official-text-candidate`.

Manual execution of the real 3-arg form against the promoted candidate
succeeded and proves the toolchain itself works end-to-end:

```
zkir compile out/direct-zkir/official/commit.zkir keys/prover.key keys/verifier.key
→ exit 0; "Compiling circuit ... (k=13, rows=2024)"
```

| Artifact | Size | sha256 |
|---|---|---|
| `keys/prover.key` | 2,811,369 B | `45695a20d2bb7d85843329cb9050e198b7f4670ac537ae573338f340fc71951d` |
| `keys/verifier.key` | 2,119 B | `873cd0a65dc702459417a9fee908b4267d18f14725fd7a078e3b91cdda6be1e5` |
| `out/direct-zkir/official/commit.bzkir` | 91 B | `915bab14373d456f43ea6196618bf3a6d5220b7df76133b72569fe5b78e3ab66` |

`commit.bzkir` carries the real binary magic `midnight:ir-source[v2-generic]:`.

## Gate 3 — proof runner: still blocked upstream

No public `midnight-proof-runner` binary exists in this environment;
readiness reports `blocked-before-proof-artifacts`. This matches the
`public-runner-contract-evidence-unavailable` / `test-harness-only` evidence
row (`official_external_contract.ml`). Unchanged by this slice.

## Reproduce

```
make midnight-official-audit \
  CABOL_MIDNIGHT_OFFICIAL_ZKIR=/path/to/pinned/zkir
```

(new target + `src/midnight_audit/midnight_official_audit.ml` driver; exit 1
is expected while gates remain incomplete — fail-closed).

## Required follow-up slice (registered in MIDNIGHT_NEXT.md)

Update the proof-tool command contract to the real 2.1.0 surface:
3-placeholder template `<official-zkir-text> <prover-key-output>
<verifier-key-output>`, drop map/ABI placeholders from the *invocation*
(keep them as validated inputs elsewhere if still required), derive the
`.bzkir` path from the IR path (`<circuit>.bzkir` next to the promoted text),
update placeholder validation, evidence rows, tests asserting the old
template string, and the design-doc contract tables. Only then can a single
compile flip `officialDirectBackendReadiness` past
`blocked-after-official-text-candidate`.
