# C32 R4 architecture review

Date: 2026-08-14

Status: **RECOMMEND ONE BOUNDED CLEAN-R4 ATTEMPT, SUBJECT TO THE S0
FEASIBILITY GATE**

This dossier preserves the cleared-context, read-only Sol xhigh architecture
decision requested after the rejected C32 R1, R2, and R3 attempts. It is an
evidence-only result. It does not accept a census, change a language frontend,
change a readiness level, or authorize integration or publication.

## Controller boundary

- Repository: `/Users/angerman/Projects/zw3rk/cabol`
- Branch: `audit/2026-06-17-findings`
- Reviewed controller HEAD: `4d6e8c4f962ccd68907f3619482fa4939b796599`
- Review worktree:
  `/Users/angerman/Projects/zw3rk/cabol-c32-r4-architecture-review-20260814`
- Review branch: `audit/c32-r4-architecture-review-20260814`
- Controller integration: not performed
- Push: not performed

Unrelated tracked and untracked controller state was not modified. The R3
worktree and both Luna attempts were used as forensic evidence only. No R3
source was copied into this dossier.

## Preserved review

| File | Bytes | SHA-256 |
|---|---:|---|
| `sol-xhigh-architecture-review.md` | 40,890 | `2fd35b95f5261b9aa48786c258480f90113eea5973a67b288eea314570bbcee5` |

The review records:

- the independently reproduced R3 frontier and the additional semantic and
  evidence defects found during review;
- a materially different R4 ownership model with one canonical census JSON,
  checker-owned semantic law, and no duplicated manifest vectors;
- exact raw Plutus Data input modelling, with no shadow semantic fields;
- a corrected 76-semantic-vector plus 54-ABI-vector lock;
- the honest Karda SQL-table retirement boundary;
- a compact schema, derivation chain, attack matrix, resource caps, and
  explicit architecture stop conditions;
- a paste-ready Luna work order for a fresh clean-room attempt.

## Exact R3 frontier

The R3 manifest is not an almost-accepted census. At its current forensic tip:

- the manifest is 224,662 bytes, above the 180,000-byte hard cap;
- the checker and manifest each contain 126 vector IDs, but disagree on the
  vector bodies;
- the normal audit exits 2 with
  `AUDIT-ERROR: VECTOR: manifest vectors do not equal checker-owned vectors`;
- the self-test fails at the first unrelated mutation because the base audit
  is already invalid;
- several semantic cases mutate shadow fields rather than the raw datum,
  redeemer, ScriptContext, TxInfo, or Value that the policies consume;
- some expected outcomes and noninterference cases are wrong;
- live Aiken inventory data is computed but ignored;
- the generated report hard-codes counts; and
- the evidence attack matrix is incomplete.

The public Karda parser also still accepts
`examples/karda/table_threshold.karda`. On the reviewed controller base, the
bounded compile exited 0 and emitted a 1,163-byte UPLC file. Therefore Karda's
SQL-table syntax is not yet retired and cannot be reported as rejected.

## Recommendation

Authorize one fresh, bounded R4 implementation attempt only if its read-only S0
feasibility spike first demonstrates all of these properties:

1. one canonical census authority can express the 32 FC00--FC07 by four-language
   cells without repeated vector bodies;
2. the projected canonical manifest is at most 140,000 bytes, with 180,000
   bytes as a hard stop;
3. the checker and self-test can remain within the existing combined 1,600-line
   cap;
4. all semantic vectors materialize from typed raw Plutus Data plus normalized
   patches; and
5. the checker can recompute inventory, cells, equality, comparison references,
   declared levels, and publication claims without a second authority.

If S0 fails, stop with a decision memo. Do not resume R3, relax the caps, add a
second vector source, or manufacture L3 evidence. If R4 passes, its result is
only a complete 32-cell **L0 source census**. It does not establish equivalent
semantics, compilation, artifact identity, or evaluation evidence.

## Verification

Before this dossier commit:

- `git diff --check`: pass
- report byte count and SHA-256: independently recomputed as recorded above
- controller integration: skipped by design
- product or frontend tests: skipped because this is a read-only architecture
  decision with no product changes
