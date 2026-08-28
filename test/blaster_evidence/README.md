# Blaster product evidence receipts

Formal verification only. Each `*.json` is a proof receipt for a `bank_*` /
`ctf_*` regression fixture (theorem/model exercise of the Blaster pipeline —
not operational attack content).

New receipts use `schemaVersion: 2` and `evidenceFormat: proof-run-v2`. A
proof-bearing manifest run writes exactly one `CABOL_BLASTER_PROVENANCE_V1` JSON
stamp after generation, dependency resolution, and all local patches. It seals
the current CABOL source; every generated artifact and Lean module referenced
by the manifest; root Lake/toolchain inputs; PREP_CEK state; the Lake lock; and
the bounded source-tree digest of every locked dependency. The runner removes
the prior Theorems object before the build. Only a successful fresh build emits
one `CABOL_BLASTER_COMPLETION_V1` terminal record. Both records are canonical,
bounded, single-line JSON.

Evidence-bearing runs accept only the exact immutable
`.#blaster-proof-tools` Nix output resolved from the current `flake.nix` and
`flake.lock`. The seal includes that output path, the resolved Lake path and
binary digest, and both flake-file digests. An arbitrary `lake` found on
`PATH`, or an arbitrary `LAKE` override, cannot emit evidence. The official
Make targets pass `BLASTER_NIX_PROOF_TOOLS` and `LAKE=$TOOLS/bin/lake` together.
For the prebuilt dependency closure, Lake's path-lock `vendor/<package>` trees
are hashed directly and bound to the sole revision authority in the generated
manifest; no synthetic second revision field is trusted.

The receipt writer parses both records from the same retained log. It derives
`Valid` from the eligible runner completion and a zero runner exit; `--result`
is only a checked expectation. A timeout, falsification, or error is stored
under `attempts/<fixture-id>/` and never replaces the canonical receipt. Before
a new Valid receipt is atomically published, the old canonical receipt is
archived by its content hash under `archive/<fixture-id>/`.

Write receipts with:

```bash
python3 scripts/write_blaster_evidence_receipt.py <fixture-id> \
  --result Valid --runner-exit 0 \
  --log path/to.log --wall-clock-seconds 412
python3 scripts/blaster_status.py --write
```

`productClosed` in `lode/BLASTER_STATUS.json` is **derived** from these receipts
plus fidelity/lift policy — never hand-edited. Receipts without `schemaVersion`
are legacy, unsealed historical records. They cannot become current evidence by
editing their top-level `cabolHash`; only a fresh stamped proof run can create a
current v2 receipt.
