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

## Gate 2 — proof-tool lifecycle: FIXED SAME DAY, PASSED

The drift above was fixed in the same slice: CABOL's pinned compile template
is now the real surface
`zkir compile <official-zkir-text> <prover-key-output> <verifier-key-output>`;
templates are substituted into argv (pin-template and invocation can no
longer diverge), retired placeholders are validation errors
(`compile-command-has-retired-placeholder`), and the tool-owned `.bzkir`
(`<circuit>.bzkir` beside the promoted text) matches the pre-existing
delegated-output spec exactly.

Re-run against the real pinned binary:

- Lifecycle: `external-proof-artifacts-generated`, invoked/succeeded true.
- Trusted outputs (verified official pin):
  `direct-zkir/official/commit.bzkir`, `commit.prover`, `commit.verifier`.
- Invocation: exit 0,
  `"…/zkir" compile …/commit.zkir …/commit.prover …/commit.verifier`.
- Readiness advanced `blocked-after-official-text-candidate` →
  `blocked-before-proof-runner-configuration`.
- Determinism: the gate-generated `commit.bzkir` is byte-identical to the
  manual run — sha256
  `915bab14373d456f43ea6196618bf3a6d5220b7df76133b72569fe5b78e3ab66`
  (91 bytes); prover key 2,811,369 B, verifier key 2,119 B.

## Gate 3 — proof runner: still blocked upstream

No public `midnight-proof-runner` binary exists in this environment;
readiness reports `blocked-before-proof-artifacts`. This matches the
`public-runner-contract-evidence-unavailable` / `test-harness-only` evidence
row (`official_external_contract.ml`). Unchanged by this slice.

2026-08-26 upstream check: Midnight publishes proving capability as the
HTTP **proof server** (`midnightntwrk/proof-server` Docker image,
`/check` + `/prove` endpoints, bundled with Ledger releases ≥ 7.0.0) —
there is still no public CLI matching CABOL's pinned
`midnight-proof-runner prove-and-verify <abi> <index> <replay-in>
<proof-out> <verification-out>` command contract. Bridging would be a
dedicated adapter slice (with its own trust-boundary review); until then
the final official-direct gate stays externally blocked.

## Reproduce

```
make midnight-official-audit \
  CABOL_MIDNIGHT_OFFICIAL_ZKIR=/path/to/pinned/zkir
```

(new target + `src/midnight_audit/midnight_official_audit.ml` driver; exit 1
is expected while gates remain incomplete — fail-closed).

## Required follow-up slice (registered in MIDNIGHT_NEXT.md)

~~Update the proof-tool command contract to the real 2.1.0 surface~~ —
DONE 2026-08-26 (see revised Gate 2 above). Remaining: the proof-runner
gate, which stays externally blocked until Midnight publishes an auditable
public runner matching the pinned
`midnight-proof-runner prove-and-verify` contract; when one appears,
re-run `make midnight-official-audit` and expect readiness to advance past
`blocked-before-proof-runner-configuration`.
