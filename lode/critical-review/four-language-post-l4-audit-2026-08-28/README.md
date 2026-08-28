# Four-language post-L4 audit (2026-08-28)

**Baseline:** `70fb4c89` (`master`)
**Trigger:** the census reported `EXPECTED-COMPLETE: L4=36`; controller asked
for a careful review of remaining defects, language problems, and
cross-language discrepancies across PasCard, AdaBasic, Karda, and CardaLog.
**Publication status:** no external product release has occurred. Commit
`70fb4c89` did promote the internal census to L4, but the critical re-review
below finds that the emitted L4 facts do not yet prove real route execution or
independent reproducibility. Breaking API and artifact changes remain in scope.

## Documents in this dossier

| File | Role |
|------|------|
| [`WRITEUP.md`](./WRITEUP.md) | Full review writeup: findings, evidence, cross-language matrix, recommended programme |
| [`CHECKLIST.md`](./CHECKLIST.md) | Actionable remediation checklist (owner, severity, acceptance, verification) |
| [`CURSOR-REMEDIATION-PROMPT.md`](./CURSOR-REMEDIATION-PROMPT.md) | Bounded execution order for the sibling Cursor controller |
| [`CLEARED-REVIEW.md`](./CLEARED-REVIEW.md) | Verbatim cleared read-only review by Herschel; 10,477 bytes; SHA-256 `6867dda02ff19afa5eb28f85f84afd6581a7ae189cf0521ef82a02a1e724e8ba` |

## One-line verdict

Portfolio outcomes agree across all four languages on the current generic
12-vector suite. The census reports **L4-complete**, but both L3 and L4 are
false-green against the authoritative goal. Karda FC00 is a forbidden threshold
surrogate, FC05 lacks common action dispatch, and FC06 lacks the refund path.
The L4 emitter also fabricates retained payloads and outcomes instead of
executing the enrolled routes twice. Repeated emission has produced duplicate
JSON keys. Product-equivalence and cost claims remain unproved.

## Gate snapshot after Step 1 (Wave -1 demotion)

| Gate | Result |
|------|--------|
| `check_family_contract_coverage.py --completeness` | `EXPECTED-INCOMPLETE: L2=9,L3=27,L4=0` |
| `check_family_contract_coverage.py --audit` | PASS |
| `check_family_contract_coverage.py --self-test` | PASS |
| `make test-family-portfolio` | 27/27 OK |
| `test_receipt_r3` / `test_receipt_r5` | 13/13 and 6/6 OK (sequential) |
| `emit_l4_facts` | blocked (`exit 2`) until exact public-route rebuild |
| `cell_review.json` | 40 entries, zero `l4_facts`; strict JSON clean |
| `l4_facts_overlay.json` | `{}` (44-row synthetic overlay retired) |
| Frozen-policy qualification | **still open**: FC00 Karda; FC05; FC06 (Step 2+) |
| `check_language_sample_parity.py` | ERROR (PasCard manifest drift; Wave 0) |
| `--check-generated` | not re-run (Wave 0) |

## Gate snapshot at baseline (pre-remediation)

| Gate | Result |
|------|--------|
| `check_family_contract_coverage.py --completeness` | `EXPECTED-COMPLETE: L4=36` |
| `make test-family-portfolio` | 27/27 OK |
| `test_receipt_r3` / `test_receipt_r5` | 13/13 and 6/6 OK |
| Shared 12-vector outcomes across languages | no accept/reject disagreements |
| Frozen-policy qualification | **FAIL**: FC00 Karda surrogate; FC05 split routes omit action dispatch; FC06 claim-only |
| L4 evidence trust audit | **FAIL**: synthetic R2/R3 inputs, no D1–D3 route execution, duplicated in-memory R5 run |
| `cell_review.json` key audit | **FAIL**: 20 entries have six `l4_facts` keys; 140 keys for 40 entries |
| Ledger / overlay identity | **FAIL**: five decoded AdaBasic facts differ; overlay has 44 facts for 36 authorities |
| `check_language_sample_parity.py` | ERROR; PasCard manifest 44 recursive / 43 top-level vs live 48 / 7 |
| `--check-generated` | ERROR: `GENERATED-MANUAL` |

## How to use the checklist

1. Read `WRITEUP.md` for context and priority rationale.
2. Work `CHECKLIST.md` in its stated dependency order: demote and canonicalize,
   repair frozen semantics, fix route identity/topology/diagnostics, rebuild
   real L4 evidence, obtain cleared review, refresh docs, then measure.
3. Mark items `[x]` only with current-tree evidence (commit, gate, or measured
   artifact sizes). Deliberate non-goals need an explicit STATUS note plus a
   test that prevents accidental claim inflation.
4. Do not start cost-driven lowering. The governing coverage goal freezes
   optimization until the corrected public boundary is accepted, unless the
   user accepts a separate reviewed exception packet.
