# Blaster product evidence receipts

Formal verification only. Each `*.json` is a proof receipt for a `bank_*` /
`ctf_*` regression fixture (theorem/model exercise of the Blaster pipeline —
not operational attack content).

New receipts use `schemaVersion: 2` and `evidenceFormat: proof-run-v2`. A
proof-bearing manifest run writes exactly one `CABOL_BLASTER_PROVENANCE_V1` JSON
stamp to the log after generation and dependency resolution, before the proof
build. The stamp seals the current CABOL source, generated UPLC and single-CBOR,
generated `Theorems.lean`, PREP_CEK patch state, dependency revisions, and Lake
lock digest. The receipt writer parses that same log and verifies every retained
file before it writes the sealed provenance.

Write receipts with:

```bash
python3 scripts/write_blaster_evidence_receipt.py <fixture-id> \
  --result Valid --log path/to.log --wall-clock-seconds 412
python3 scripts/blaster_status.py --write
```

`productClosed` in `lode/BLASTER_STATUS.json` is **derived** from these receipts
plus fidelity/lift policy — never hand-edited. Receipts without `schemaVersion`
are legacy, unsealed historical records. They cannot become current evidence by
editing their top-level `cabolHash`; only a fresh stamped proof run can create a
current v2 receipt.
