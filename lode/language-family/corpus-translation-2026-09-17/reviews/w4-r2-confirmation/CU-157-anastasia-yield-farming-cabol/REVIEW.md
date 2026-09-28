# W4 round-2 focused confirmation — CU-157-anastasia-yield-farming × cabol (F-4' follow-up)

- verdict: **ACCEPT**
- date: 2026-09-29
- reviewer identity: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max; focused confirmation dispatched per the fourth review-provider
  substitution (CLAUDE.md 2026-09-28 entry: GLM-5.3 for the W3-r1 remainder and the
  queued defect-remediation/confirmation reviews; reviewer is not the author of the
  controller fix under review)
- scope: sole blocking finding F-4' from the W4 round-2 review — VERIFICATION.md's
  recorded first diagnostic line was truncated mid-token (class 6, parse-evidence
  record accuracy). Controller restored the record in commit `b51cc2601`
  ("W4 r2 controller fix — CU-157 cabol VERIFICATION diagnostic restored in full",
  2026-09-29, 2 files / 1 line each).

## Evidence item 1 — VERIFICATION.md cabol section carries the complete record

Read `examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/VERIFICATION.md:14`:

> `- diagnostic: ...cabol:242:36: Syntax error — " 242 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0." (locked LINKAGE form; A6 expected evidence). Post-revise location: 242:36 (was 235:36 pre-revise; exit 1 / parse-rejected-route-prelock unchanged)`

All four required elements present: location **242:36**; the source line
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (quoted with the parser's ` 242 |` gutter);
**A6** framing ("A6 expected evidence", consistent with the parse-state law at
VERIFICATION.md:5-7); and the explicit post-revise note "242:36 (was 235:36
pre-revise)". The leading `...cabol:` is a deliberate elision of the redundant
artifact-path prefix only — every substantive diagnostic token after it is complete,
unlike the pre-fix line which cut off mid-path (`...CU-157-anastasia-yield-farming.cabol:242:36: examples/corpus-idiomatic/cardano-2026-`) with the entire rejection body missing. Surrounding lines (exit: 1, line 12; mechanical state, line 13) unchanged. Confined to one line per `git show b51cc2601 -- .../VERIFICATION.md` (single `-`/`+` pair).

## Evidence item 2 — parse reproduced live, record matches observation

Command run (the one named parse command, from repo root, 2026-09-29):

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.cabol
```

Observed output (abridged only in the repeated path prefixes):

```
error: [CABOL-SYNTAX-ERROR] examples/.../CU-157-anastasia-yield-farming.cabol:242:36
examples/.../CU-157-anastasia-yield-farming.cabol:242:36: Syntax error

 242 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
```

Exit code: **1** (nonzero, recorded `EXIT=1`).

Match against the record: location 242:36 ✓; `Syntax error` ✓; quoted source line
byte-identical to the live rendering (` 242 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`,
spacing included) ✓; nonzero exit ✓; locked LINKAGE form rejected ✓ — verified the
source context: `.cabol` line 241 is `LINKAGE SECTION.` and line 242 is the rejected
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` declaration immediately beneath it. (The live
parser also prints a follow-on hint `Error: Unknown keyword '0' / Did you mean 'IF'?`;
that is not part of the first diagnostic line the record captures.)

## Evidence item 3 — coverage row matches; nothing else changed improperly

`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl:491` (CU-157 × cabol):

- `diagnostic`: `CU-157...cabol:242:36: Syntax error on 01 SCRIPT-CONTEXT USAGE DATA TAG 0. (locked LINKAGE form; post-revise location; A6 evidence)` — matching summary ✓
- `parse_exit`: `1` ✓
- `controller_fix`: `2026-09-29 r2 F-4: controller restored the full untruncated first diagnostic line in VERIFICATION.md (round-1 correction that was controller-owned and had been missed); recorded exit/state unchanged` — dated 2026-09-29, describing exactly this restoration ✓

Field-level old/new comparison via `git show b51cc2601 -- corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`:
only `diagnostic` (old: `...cabol:235:36: ... examples/corpus-idiomatic/cardano-2026-` — truncated
and stale pre-revise location) and `controller_fix` (added) changed; `parse_exit` 1,
`state` revise-needed, `parse_state` parse-rejected-route-prelock, and the raw
length-capped `parse_diag` field are byte-identical before/after (that field's
fixed-width truncation is pre-existing tooling behavior, same pattern as the adabasic
row at coverage.jsonl:493). The commit touches exactly 2 files, 1 line each — no other
unit records changed.

## Verdict

All three checks pass as run during this confirmation. F-4' is resolved: the recorded
first diagnostic line now carries the complete rejection and matches live parser
behavior. **ACCEPT**.
