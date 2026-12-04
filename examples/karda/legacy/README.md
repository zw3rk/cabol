# Karda legacy examples (locked translations, lane 90 r2 item 4)

These samples are locked-module translations of the historical
**vector-leg sugar** programs (`ASSERT`, `VALID-LOWER`, `PAID-TO` one
line per leg). The retired vector sources are kept in git history; each
file's header quotes the original legs verbatim, so the teaching
content (what each leg means) survives in prose. The files are **not**
built by `make examples-karda`.

| File | Retired legs | Locked form |
|------|--------------|-------------|
| `array_showcase.karda` | ASSERT ben IN SIGNERS, VALID-LOWER >= 1000, PAID-TO ben >= 40 | signer count + validity fence + paid_to |
| `vault_fixture_residual.karda` | PAID-TO ben >= 40 | paid_to |
| `vault_s3_residual_sc.karda` | ASSERT ben IN SIGNERS, VALID-LOWER >= 1000, PAID-TO ben >= 40 | signer count + validity fence + paid_to |
| `vector_paid_to.karda` | PAID-TO ben >= 40 | paid_to |

Verdict twins (base vector artifact vs locked rewrite, default and
-O1) agree on every ledger-shaped context; contexts with short
teaching signatories are refused by the named KRD-10 key-shape check
(the retired bytewise accepts there were holes, now closed). Evidence
is recorded in the lane report.
