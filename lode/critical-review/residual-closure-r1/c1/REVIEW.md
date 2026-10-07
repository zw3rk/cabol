verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r1 lane review, fresh context)

Lane C1 (cabol CABOL-SYNTAX-ERROR ×13), worktree
`/Users/angerman/Projects/zw3rk/cabol-c1-res01`, branch `family/c1-res01`,
range `c28eeb4ee..8cd1bd2c0` (4 commits). Artifact-only lane: zero compiler
or test sources touched; every fix is a re-spelling to a register-attested,
already-implemented word-form. I verified every gate by execution in this
session. All 13 rows are terminal `accepted` with faithful semantics; I found
no forced flip, no weakened assertion, and no ACL violation.

## Findings

1. **minor (citation slip, no merge impact)** — The report's CU-230 row says
   the paragraph is "dispatched by `PERFORM VERIFY-NON-MEMBERSHIP` at line
   295" (C1-REPORT.md:37 in the "R0 note corrections" block); in the artifact
   the PERFORM dispatches sit at lines 284/286
   (examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.cabol:284,286;
   paragraph headers at :299,:320). The substance of the note (declared
   paragraph name, not an invented verb; the real blocker being the missing
   sentence periods) is correct and verified.
2. **minor (process note, gate closed by my own runs)** — COMMON-LAWS.md:96
   asks the five fixture-route exits recorded before AND after; the report
   records cabol before/after and the other four routes after-only, arguing
   no-source-change (C1-REPORT.md:152-155). I closed the gap myself: fixture
   bytes are base-identical (digests below), all five routes exit 0 at HEAD,
   and the diff touches no compiler source, so before-behavior equals base
   behavior by construction.
3. **observation, controller-side (already and honestly flagged by the lane;
   not a lane defect)** — `route_sweep.py:95` does
   `artifact = REPO_ROOT / r["artifact"]`; pathlib absolute-join semantics
   send the 43 cabol ledger rows whose `artifact` is an absolute controller
   path (including this lane's CU-134/160/165) to the controller checkout,
   not the worktree. Verified: 43 such rows in
   corpus-idiomatic/cardano-2026-08-29/coverage.jsonl; my sweep's IMPROVE set
   is exactly the lane's other ten rows. Conservative for REGRESS detection;
   the three unmeasured rows are covered by direct route runs (13/13 exit 0).
   The report proposes the one-line fix (C1-REPORT.md:176-179); the script is
   outside the lane's ACL.
4. **observation, pre-existing (outside the lane)** — the "mechanical state"
   headers at the top of the touched units' VERIFICATION.md files predate the
   lane (the diff appends only the `## R1 C1 provenance` sections) and some
   are stale relative to the current artifacts (e.g. CU-041's records
   `name: CardanoFoundationTemplateVesting` while the artifact's contract is
   `CU-041-VESTING`). Not authored by this lane; noted for the controller.

No blocking findings.

## Checks run (all in this session, in the worktree)

1. **ACL / file list** — `git diff --name-status c28eeb4ee..HEAD`: exactly the
   13 owned `.cabol` artifacts, their 13 `VERIFICATION.md` (+4 lines each,
   each under a `## R1 C1 provenance` heading), `C1-REPORT.md` (A),
   `C1-dispositions.json` (A). No `src/`, no `test/`, no ledger, no register,
   no fixture, no other lane's rows. `corpus-idiomatic/` ledger diff vs base:
   empty. Commit-message grep for attribution trailers: no match. Branch has
   no upstream (never pushed); worktree clean at HEAD `8cd1bd2c0`.
2. **Routes (terminal state, accepted rows)** — for each of the 13 rows:
   `DUNE_CACHE=enabled direnv exec . dune exec cabol -- parse <artifact>` →
   **exit 0 ×13** (e.g. CU-041/061/092/106/134/144/160/165/201/203/210/225/230
   all `exit:0`; parse summaries print `Successfully parsed` + the expected
   contract names).
3. **Base originals refuse** — `git show c28eeb4ee:<artifact>` to /tmp, then
   the same route → **exit 1 ×13**, located diagnostics matching the WO's
   close-HEAD record exactly: CU-092 `212:27`, CU-134 `167:27`, CU-160
   `305:10`, CU-225 `469:46`, CU-230 `320:28`, CU-041 `78:65` (all
   `[CABOL-SYNTAX-ERROR] <path>:<line>:<col>`). The flips are real.
4. **Semantic preservation (read every hunk in context)** —
   - Membership rows (CU-041/061/106/144/210): qualified left operand
     `SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS` → bare
     `IF SIGNATORY CONTAINS <pkh>`. `condition_term` only accepts
     `IDENTIFIER CONTAINS operand` (src/parser/parser.mly:2595), so the
     qualified spelling can never parse. All five artifacts declare
     `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` per
     CBL-09 (CU-041:43-45, CU-061:134-136, CU-106:182-184, CU-144:75-77,
     CU-210:162-164), so the bare identifier resolves to the same signatories
     list. Attestation verified by execution: CU-017 (accepted row, same
     idiom at CU-017…cabol:159,178) and FC03 canonical both parse exit 0.
     CU-041's owner-clawback disjunction, CU-106's OR-of-parties teardown
     (payout CALL legs untouched), and CU-210's all-reject cancel posture
     (every branch REJECTs with unchanged messages — read in full at
     CU-210…cabol:239-265) are structurally unchanged. Predicates, polarity,
     and reject literals are preserved everywhere; nothing was deleted.
   - INSPECT rows (CU-092/134/165/201/203): `TX-INPUT` is a reserved token
     (src/parser/lexer.mll:300 `"TX-INPUT" -> TX_INPUT`); `inspect_statement`
     requires a plain IDENTIFIER (src/parser/parser.mly:2255-2259). The
     re-spelling renames the declared field to `TX-INPUTS` with
     `FIELD-INDEX INPUTS` (CBL-11) and spells the FC04 canonical
     `INSPECT TX-INPUTS TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO.` — FC04
     reference verified
     (examples/family/contracts/FC04-nft-mint-one-shot/cabol/ref.cabol:33,50-52,
     `INSPECT SCR-INPUTS TALLYING WS-COUNT FOR MINT-AUTH-UTXO.`, parses
     exit 0). GAP-H8 is marked Resolved with the described outRef-projection
     lowering (lode/GAPS.md:7523-7530). Census operands (`SELECT
     MINT-AUTH-UTXO` CU-092:120, `WS-AUTH-COUNT` CU-092:136) pre-declared
     and untouched.
   - CU-160/CU-230: terminating periods only (one and two sites); CU-225: the
     missing `IS` added at exactly the two negated comparisons the R0 note
     prescribed (CU-225…cabol:469,473).
   - The R0-note corrections for CU-160/230 are honest and verified: the base
     diagnostics point at 305:10 / 320:28 (sentence-termination fallout), and
     CU-230's `VERIFY-NON-MEMBERSHIP` is a declared paragraph, not an
     invented verb.
5. **Dispositions/report consistency** — 13 JSON objects, all `accepted`,
   artifacts and re-spellings match the diff one-for-one; no touched row
   missing, no row claimed accepted that the diff doesn't re-express; every
   note names the exact blocking form plus its law (parser.mly:2595 /
   lexer.mll:300 / sentence law / IS-word forms). Provenance note present
   under `## R1 C1 provenance` in all 13 units.
6. **Fixture pins** — `shasum -a 256 test/family/locked_fc01/
   family_vesting_claim.{cabol,pascard,abas,karda,clog}` at HEAD equals the
   base-commit digests (via `git show c28eeb4ee:<file> | shasum`) and equals
   the report's recorded values:
   `e04afa5e…` (cabol), `3a8ae2ce…` (pascard), `964b9604…` (abas),
   `ad279f33…` (karda), `a806be07…` (clog). Routes at HEAD:
   cabol parse 0, pascard parse 0, adabasic parse 0, karda check 0,
   cardalog check 0. (A first batch of route runs exited 1 solely from dune
   build-lock contention with my own background suite — "A running dune
   instance has locked the build directory" — re-run clean after the suite
   finished; all five exit 0.)
7. **Full suite** — `DUNE_CACHE=enabled direnv exec . dune test -j 1` →
   exit 1 with exactly the 17 base failing signatures; set-diff against
   `base-test-failures.txt` empty. Extracted one-for-one: constant
   provenance:{6,7}, CPS producer seams:{0,1,10,11,12,13},
   adabasic-installed-api:{0,1,8}, threshold-v2:15, flagship-envelope:5,
   a4g-fc05-residual:12, test_blaster_theorem_keywords:2,
   lsp_compile_helper:5, pascard-pc03-installed-api:0 — no NEW signature.
   The `GENERATED-PROPERTY-FAILED … generated-model-invalid-renderers` line
   in the log belongs to `test_generated_properties`, which passes:
   `dune test -j 1 test/property` → exit 0 (tolerated diagnostic).
8. **Route sweep** — `python3 scripts/test/family/route_sweep.py --langs
   cabol --out /tmp/c1-sweep.jsonl` → `sweep: 154 rows  HOLD 144  IMPROVE 10
   REGRESS 0` (exit 0). IMPROVE set = the lane's ten relative-path rows
   (CU-041/061/092/106/144/201/203/210/225/230); the three absolute-ledger
   rows (CU-134/160/165) are covered by the direct route runs in check 2.
9. **No-new-surface test debt** — the diff adds no grammar or compiler
   surface (name-status: no src/ or test/ files), so the WO's value-level-test
   law binds nothing here; the report states this openly (C1-REPORT.md:96-97)
   and ships a REGISTER PROPOSAL (CBL-17 amendment + proposed CBL-36) rather
   than editing controller-owned register files — correct per COMMON-LAWS
   §"Style-guide register".

## Verdict rationale

The lane's core risk was the deviation from the class card's per-row
prescription (`VALIDATE SIGNATURE OF …`) toward the bare-CONTAINS idiom. I
checked the crux: a VALIDATE rewrite would change semantics (VALIDATE is a
conjunction guard that rejects on absence; CU-041 needs an owner-signature
disjunction, CU-106 an OR-of-parties, CU-210 inverted polarity), while the
bare form is the register's own aggregate exception (CBL-17), attested by the
Q-R-accepted CU-017 on the identical locked LINKAGE and implemented at
parser.mly:2595 — verified parsing exit 0 by my own runs. That is a faithful
re-expression in a sanctioned spelling, not a forced flip. Likewise the five
INSPECT rows went to accepted (rather than the card's recorded-gap default)
on the strength of GAP-H8 "Resolved" and the FC04 canonical — both verified
in-tree and by execution. Honesty is demonstrated, not just claimed: the
sweep absolute-path caveat, the two compile-path facts, and both R0 diagnosis
corrections all check out. Findings 1-2 are minor slips that do not gate the
merge; findings 3-4 are controller-side or pre-existing. ACCEPT.
