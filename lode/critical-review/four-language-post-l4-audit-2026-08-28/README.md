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
| [`CURSOR-REMEDIATION-PROMPT.md`](./CURSOR-REMEDIATION-PROMPT.md) | Original execution directive; superseded by the processed xhigh handoff |
| [`CLEARED-REVIEW.md`](./CLEARED-REVIEW.md) | Verbatim cleared read-only review by Herschel; 10,477 bytes; SHA-256 `6867dda02ff19afa5eb28f85f84afd6581a7ae189cf0521ef82a02a1e724e8ba` |
| [`GPT56-SOL-XHIGH-CLEARED-REVIEW.md`](./GPT56-SOL-XHIGH-CLEARED-REVIEW.md) | Verbatim cleared handoff review; 11,359 bytes; SHA-256 `d18b178ad159a93ba5236d05de3edec69676b4774fc134c2651fb76864b6d370` |
| [`HANDOFF-CODEX-GPT56-SOL-XHIGH.md`](./HANDOFF-CODEX-GPT56-SOL-XHIGH.md) | Processed GPT-5.6-sol xhigh findings, exact current boundary, and Cursor continuation |
| [`FOUR-LANGUAGE-ERGONOMICS-AUDIT.md`](./FOUR-LANGUAGE-ERGONOMICS-AUDIT.md) | Deep current-route capability audit: ancestor fit, language holes, dual-ABI finding, and bounded completeness programme |
| [`GPT56-SOL-XHIGH-FULL-LANGUAGE-SUPPORT-REVIEW-2026-08-30.md`](./GPT56-SOL-XHIGH-FULL-LANGUAGE-SUPPORT-REVIEW-2026-08-30.md) | Verbatim scored full-language-support review; 36,883 bytes; SHA-256 `4094f0f4727ea651eec85a46055176283cb70cf5cd5073f01ab3909762b01db7` |
| [`evidence/SHA256SUMS`](./evidence/SHA256SUMS) | Hashes for the two preserved raw PasCard canary log sets |

## One-line verdict

At the rejected baseline, portfolio outcomes agreed on the generic 12-vector
suite and the census reported **L4-complete**, but L3 and L4 were false-green
against the authoritative goal. Karda FC00, duplicate JSON evidence, and all
four FC03/FC04 exact FE bindings are now repaired and independently reviewed.
FC05/FC06 topology and action semantics remain incomplete. The tracked census
is deliberately stale until exact public D1/D2/D3 execution replaces the
synthetic path. Product-equivalence and cost claims remain unproved.

The follow-on language audit also finds that none of the four current public
routes generally lowers its full checked surface. It adds route truth, source
truth, bounds, and canonical V3 vector migration to the blocking programme,
then records ancestor-appropriate language completion as a separate Wave 6.

## Current status and last accepted census snapshot

| Gate | Result |
|------|--------|
| Census completeness | Last accepted pre-repair snapshot: `EXPECTED-INCOMPLETE: L0=12,L1=0,L2=28,L3=0,L4=0`. Current audit stops at `SOURCE-DIGEST`; self-test stops at `EVIDENCE-STALE` after the reviewed FE source/root changes. |
| Declared cells | Last accepted pre-repair snapshot: `L0=12,L2=20` |
| Source qualification | explicit role bindings and unique ownership; incomplete FC05/FC06 capped at L2 (`7dce4ca59`) |
| Production purpose | FC04 Minting; other frozen cells Spending (`4df8a11b2`) |
| FC03/FC04 exact bindings | Integrated and independently reviewed in all four languages. Karda FC04 now states current-policy mint cardinality through general typed Asset operations and generic Array-IR idiom fusion (`349acab49..5dfa9f09b`); its 12 semantic + 6 ABI temporary observations align. |
| Current behavioral gates | Karda full gate PASS; focused Karda Array-live 17/17; family portfolio 27/27 PASS with exact frozen fixtures; native identity 4/4 PASS. |
| L4 rebuild | not run; synthetic path remains forbidden. Rebuild starts only through exact public D1/D2/D3 execution, not the temporary lane emitter. |
| FE dispatch | stopped; no ZCode/GLM/Qwen wait; unsafe async retired (`52b9d4926`) |
| Independent review | Karda FC04 reviewed in a cleared GPT-5.6-sol xhigh Codex context; final exact-evidence review still required after D1/D2/D3 |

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
