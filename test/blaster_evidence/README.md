# Blaster product evidence receipts

Formal verification only. Each `*.json` is a **fingerprinted proof receipt** for a
`bank_*` / `ctf_*` regression fixture (theorem/model exercise of the Blaster
pipeline — not operational attack content).

Write receipts with:

```bash
python3 scripts/write_blaster_evidence_receipt.py <fixture-id> \
  --result Valid --log path/to.log --wall-clock-seconds 412
python3 scripts/blaster_status.py --write
```

`productClosed` in `lode/BLASTER_STATUS.json` is **derived** from these receipts
plus fidelity/lift policy — never hand-edited.
