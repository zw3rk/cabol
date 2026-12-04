verdict: REVISE

reviewer: GLM-5.3 (residual-closure r1 lane review, fresh context)

Lane K1 (karda KARD-E2832 ×17), worktree `/Users/angerman/Projects/zw3rk/cabol-k1-res01`,
branch `family/k1-res01`, range `c28eeb4ee..HEAD` (3 commits: `1b4c878c8` test pin,
`76f9a506d` per-unit ledger sharpening, `7d1d67b09` report + dispositions).

The lane's substance is correct and honest: all 17 rows are terminal
`recorded-gap` correct refusals, verified by my own route runs, register
reads, and artifact reads; no artifact byte, no checker byte, and no
existing test was touched; the new posture-pin test strengthens the gate.
One blocking, trivially fixable integration defect in a mandatory
deliverable (the dispositions file cannot drive the controller's scripted
ledger flip for 8 of its 17 rows) holds the merge.

## Findings

1. **BLOCKING (fixable): `K1-dispositions.json` artifact spellings do not
   match the coverage ledger's keys for 8 of 17 rows — the controller's
   scripted flip aborts.**
   `lode/language-family/residual-closure-2026-10-05/apply-dispositions.py:62`
   builds `by_artifact` keyed by the ledger's literal `artifact` string and
   `apply-dispositions.py:94-97` rejects any disposition entry whose
   `artifact` is not an exact key (`ERROR: ... unknown artifact`, exit 2,
   before any write — fail-closed). The live ledger
   `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` keys 8 of the 17
   K1 rows by ABSOLUTE path (`/Users/angerman/Projects/zw3rk/cabol/examples/...`:
   CU-060, CU-083, CU-115, CU-160, CU-161, CU-167, CU-226, CU-228 — the
   same 8 rows the WO table itself spells absolutely, WO-K1.md:19-33),
   while `lanes/K1-dispositions.json` spells all 17 repo-relative
   (`examples/corpus-idiomatic/...`). Read-only replication of the script's
   validation (this review): 17 entries → 9 exact key matches, 8
   `unknown artifact`; each of the 8 has an exact absolute-keyed
   honest-residual counterpart in the ledger, so the fix is purely
   orthographic: re-spell those 8 `artifact` values in
   `lanes/K1-dispositions.json` to the ledger's exact key spelling
   (or, if the controller prefers, normalize the script — but as committed
   today the merge gate's flip fails for the whole lane). COMMON-LAWS
   §"Return contract" makes this file the input the controller flips from;
   a file the flip cannot consume is not a delivered dispositions file.

2. **MINOR (disclosed in-report; no action required for merge): stale
   pre-KRD-23 register citations inside artifact comments.** E.g.
   `examples/.../CU-052-...karda:20-21` still says the frozen list
   "sanctions only the spendingValidator combinator" (predates KRD-23's
   `rewardingValidator`, sections/karda.md:836-862). K1-REPORT.md:153-164
   discloses this honestly and records the current register state in the
   unit LIMITATIONS sections instead; I verified the staleness is
   immaterial to every posture (KRD-23 makes none of the 17 statable —
   see check 3 below), so this is recorded as context, not a defect.

## Checks run (all in this review session, in the lane worktree)

1. **Route on all 17 row artifacts** —
   `DUNE_CACHE=enabled direnv exec . dune exec karda -- check <artifact>`
   per row: all 17 exit **1** with exactly one located diagnostic
   `KARD-E2832 line 1, column 1-line 1, column 1: the locked module form
   applies a purpose combinator (KRD-03): ... — this artifact applies none`
   (grep-count `KARD-E2832` = 1 and `applies none` present per row;
   rows-with-exit≠1: 0). Terminal recorded-gap route behavior confirmed.

2. **The no-export postures are correct, not drift** — the locked surface's
   combinator family is exactly {`spendingValidator`, `rewardingValidator`}
   (`src/karda/locked_surface.ml:398-405` kind; `:894-895` parser;
   `:942` error spelling), exactly one per artifact (`:1475-1483`), and
   the module-form/export refusals fire at the module span
   (`:1468-1474`, `:1636-1643`, `code_module_form` at `:124`). Register:
   KRD-03 four locked parts (`sections/karda.md:48`), KRD-05 exactly-one
   (`:75`), KRD-17 no-export rung with CU-084 karda as the register's own
   DO (`:292-309`), KRD-22 DON'T "a KRD-17 no-export posture refuses
   KARD-E2832 — it records the gap in LIMITATIONS, it does not check
   green" (`:814-818`), KRD-23 + the KRD-15(2) amendment keeping
   minting/certifying/voting/proposing recorded (`:836-888`, esp. the
   withdrawals-view DON'T at `:884-887`). Per-row claims cross-read
   against the artifacts: purpose headers `minting` (CU-052:9),
   `certifying` (CU-166:9), `voting` (CU-167:9), `rewarding (both source
   endpoints...)` (CU-161:9, decision legs read withdrawal entries at
   CU-161:24-25), `purpose: none (library module...)` (CU-083:9),
   tri-purpose (CU-115:9, CU-226:9); CU-084's own header at :26-33
   ("A spendingValidator registration would fabricate an entry and a
   required datum the source does not have") and CU-115:42 ("as
   unfaithful, not merely unhelpful") match the report's quotes
   (K1-REPORT.md:55-62). None of the 17 is honestly re-expressible as a
   sanctioned four-part form; a combinator wired into any of them would
   be the forced flip the WO prohibits (WO-K1.md:56-57).

3. **Dispositions/report/diff consistency** —
   `lanes/K1-dispositions.json`: 17 rows, all `recorded-gap`, every entry
   carries {unit_id, artifact, disposition, note, provenance}, unit set ==
   the WO table exactly, every note has "Blocking form:" + "Unblocks at:",
   zero bare "honest residual". Report table (K1-REPORT.md:35-53) mirrors
   the notes. No row claimed accepted; no touched row omitted.

4. **ACL / protection law** — `git diff c28eeb4ee..HEAD --name-only`:
   exactly the 17 units' LIMITATIONS.md + VERIFICATION.md, `test/karda/dune`
   (+65, purely additive stanza; `(package cabol)` matches the neighboring
   `test_wo_j_remediation` stanza), `test/karda/test_k1_no_export_postures.ml`
   (new), the report and the dispositions. `git diff -- src/` = 0 lines;
   `git diff --name-only -- '*.karda'` = 0 files (artifact bytes unchanged,
   so the "before" base-route claim carries over trivially); no
   non-K1-unit md file touched; no ledger/register/fixture file touched.
   17/17 LIMITATIONS carry "karda — R1 K1 residual disposition";
   17/17 VERIFICATION carry `## R1 K1 provenance`.

5. **Fixture pin check** — `shasum -a 256
   test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
   reproduces the report's five digests exactly (e04afa5e…, 3a8ae2ce…,
   964b9604…, ad279f33…, a806be07…). All five routes exit 0
   (`cabol/pascard/adabasic parse`, `karda/cardalog check`; karda prints
   `ok: test/family/locked_fc01/family_vesting_claim.karda`). Note: a
   first scripted loop of mine reported exit=1 for all five — that was my
   own zsh word-splitting bug (the whole "lang verb path" string passed as
   one argv element); the corrected per-command runs above are the
   evidence, and they pass.

6. **Language-scoped test dir** — `DUNE_CACHE=enabled direnv exec .
   dune test -j 1 --force test/karda` → exit 0; 74 `OK` suite summaries
   including the lane's pin (`................ / Ran: 17 tests in: 0.11
   seconds. / OK`). (A first non-`--force` run also exited 0 but printed
   nothing — dune had cached the author's green runs; `--force` executes.)

7. **Full serialized suite + failure-set gate** —
   `DUNE_CACHE=enabled direnv exec . dune test -j 1` (background, whole
   repo) → exit 1 as the base record predicts; failing-signature diff
   against `base-test-failures.txt`: run 17 = base 17, **NEW: none,
   no-longer-failing: none** (a4g-fc05-residual:12; adabasic-installed-
   api:{0,1,8}; constant provenance:{6,7}; CPS producer
   seams:{0,1,10,11,12,13}; flagship-envelope:5; lsp_compile_helper:5;
   pascard-pc03-installed-api:0; test_blaster_theorem_keywords:2;
   threshold-v2:15). The report's gate claim (K1-REPORT.md:115-127) is
   true by my own run.

8. **Route sweep** — `python3 scripts/test/family/route_sweep.py --langs
   karda` → `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`, exit 0
   (matches K1-REPORT.md:109-113; HOLD-everything is the correct shape for
   a 17/17 recorded-gap lane).

9. **Flip-script integration (the source of Finding 1)** — read the
   controller's `apply-dispositions.py` (main repo,
   `lode/language-family/residual-closure-2026-10-05/apply-dispositions.py`)
   and replicated its validation read-only against the live ledger and the
   lane's file: 9/17 entries validate; 8 hit the `unknown artifact` abort
   path; `lane-merge.sh` contains no disposition handling or path
   normalization, so nothing else in the merge flow repairs this.

10. **Commit hygiene** — `git log --format=%B c28eeb4ee..HEAD` grepped for
    attribution trailers (co-authored/generated-by/assisted-by/…): none
    (grep exit 1). Branch has no upstream and no
    `origin/family/k1-res01` — never pushed. Working tree clean.

11. **Value-level test quality** — the lane shipped no compiler surface
    (`git diff -- src/` empty), so dimension C is vacuous and the
    additive-only law holds trivially. The new test
    (`test/karda/test_k1_no_export_postures.ml`) is real-behavior, not
    structural smoke: it reads each of the 17 real corpus artifacts (dune
    `%{dep:}` — reruns on any artifact change), drives
    `Surface.compile_auto` (the exact entry `karda check` drives —
    `src/karda/karda_main.ml:682,797-798`), and asserts the refusal code,
    the module-form wording, and fails loudly if a row ever compiles.
    Existing tests: additions only, no modifications anywhere in the diff.

## Verdict rationale

REVISE, not REJECT: the semantics work is right and honestly reported
(every terminal state verified by execution; the one reported uncertainty
— stale in-artifact citations — is real but immaterial and disclosed).
REVISE, not ACCEPT: a mandatory deliverable (the dispositions file) is
not consumable by the controller's scripted ledger flip as committed —
8 rows abort the flip — and the fix (re-spell 8 `artifact` values to the
ledger's exact keys) is a one-file edit inside the lane's own ACL. Fix
Finding 1 and this lane is an ACCEPT on re-review; no other change is
requested.
