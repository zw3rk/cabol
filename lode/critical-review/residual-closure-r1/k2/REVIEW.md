verdict: ACCEPT

# Lane K2 review — karda vector-empty ×14 (residual-closure R1)

reviewer: GLM-5.3 (residual-closure r1 lane review, fresh context)
worktree: cabol-k2-res01 @ 2831b088b (range c28eeb4ee..HEAD, 1 commit)

## Verdict summary

Lane K2 shipped no artifact rewrites and no compiler surface: all 14 rows end
`recorded-gap`, and the lane's actual deliverable is a mechanically-proven
correction of the class card's diagnosis. I verified the central claim myself:
every one of the 14 artifacts has ZERO significant (non-comment, non-blank)
lines, every route exits 1 with `karda vector: empty`, that message has exactly
one producer in `src/` (`src/karda/surface.ml:447`, guarded by `lines = []` at
:446), and a code-bearing list-vector probe refuses at the parse layer with a
located `KARD-E2801` — never `vector: empty`. The class card's mechanism
("membership/threshold walk never materializes entries") therefore cannot apply
to these rows; the close-HEAD sweep's first-line-only capture (empty span,
identical diagnostic — confirmed in `sweep-w3-boundary.jsonl`) is why the card
mis-classified them. The refusal is the correct register posture (KRD-17
no-export family; KRD-22 DON'T quoted accurately), and the per-row notes name
exact blocking constructs (minting combinator KRD-15(2), library-entry form,
KRD-12 identity literals) with unblocking stages (R3 purposes / queued
controller decision / R4 census class). No row could have been flipped to
`accepted` without fabricating a purpose combinator or a library entry the
register forbids. Three minor findings, none blocking.

## Findings

1. **minor (prose arithmetic slip)** — `K2-REPORT.md:61` (and the commit
   message) says "**11 minting-purpose rows**" but then enumerates 12 unit_ids
   (CU-001, CU-051, CU-053, CU-095, CU-104, CU-108, CU-113, CU-129, CU-137,
   CU-201, CU-203, CU-227); 14 − 2 library rows = 12. The binding artifact for
   the controller's flip — `K2-dispositions.json` — carries no count and is
   per-row correct, so the slip is cosmetic and does not propagate.
2. **minor (pre-existing diagnostic rendering, observation)** — the CLI renders
   the KARD-E2400 refusal as the single legacy line `karda vector: empty`
   without the code/span; the structured refuse (code `KARD-E2400` + EOF span)
   exists internally at `src/karda/surface.ml:449-451`. This predates the lane
   (pinned by `test/karda/test_fl_w2_compile_located.ml:60`, suite verified
   green this session), was not introduced or worsened by the diff, and no new
   refusal was shipped — no located-diagnostic test is due. Recorded for the
   controller's future diagnostic-rendering backlog; no action for this lane.
3. **minor (not run by reviewer)** — the full `dune test -j 1` suite was not
   rerun by me. The author recorded 17 baseline signatures + one
   `flagship-envelope:12` timing flake, discriminated by serialized rerun. I
   ran the karda language scope (green, exit 0) and independently corroborated
   the discriminator: `test_flagship_envelope.exe` on HEAD fails ONLY the
   baseline `flagship-envelope:5:native artifact and sizes` signature; `:12`
   does not reproduce, and the lane's diff (two `lode/` files only) cannot
   influence a pascard executable.

No blocking findings. No forced flips (sweep shows 0 IMPROVE / 0 REGRESS,
consistent with zero rewrites). No hidden limitations: everything material in
the diff and report cross-checked true; the report's mandatory REGISTER
PROPOSAL (KRD-24 draft) is present and verbatim-ready.

## Checks run (commands + outcomes)

1. **Lane scope / ACL** — `git diff --name-only c28eeb4ee..HEAD` → exactly
   `lanes/K2-REPORT.md` (+225) and `lanes/K2-dispositions.json` (+100);
   `git diff --name-only c28eeb4ee..HEAD -- examples/ test/ src/
   corpus-idiomatic/ flake.nix` → EMPTY (no protected path touched; 516
   accepted rows and sibling lanes' artifacts untouched; no VERIFICATION.md
   provenance due since no artifact was modified). Commit `2831b088b` has
   parent = base `c28eeb4ee` directly; `git log -1 --format='%B' | grep -i
   co-authored…` → no trailers; no git remote configured; branch has no
   upstream (no push possible from this tree); working tree clean.
2. **Comment-only claim, all 14 rows** — per-artifact
   `grep -cv '^[[:space:]]*/\|^[[:space:]]*$'` over each WO-listed `.karda`:
   significant-line count = 0 for ALL 14 (total lines
   74/121/109/108/122/82/67/100/90/89/52/94/91/153 — matches the report's
   census exactly).
3. **Routes, all 14 rows** — `./_build/default/src/karda/karda_main.exe check
   <artifact>` in the worktree: exit 1 for all 14, first stderr line
   `karda vector: empty` for all 14.
4. **Single-producer claim** — `grep -rn "karda vector: empty" src/` → only
   `src/karda/surface.ml:447`; tree-wide the other hits are test-client string
   copies (`test/karda/test_fl_w2_compile_located.ml:60`, two clients) and an
   archived lode package copy. Guard confirmed by read:
   `src/karda/surface.ml:446-451` (`if lines = [] then … KARD-E2400 …
   eof_span`). Route chain confirmed by read: `src/karda/surface.ml:3023-3067`
   (`Locked_surface.owns` → `Narrowing.split` → `Script_argument.split` →
   `compile_without_header_impl`).
5. **Class card + sweep premise** — `residuals-report.html` class card
   KARD-E-VECTOREMPTY text extracted verbatim ("List-shaped operands have no
   locked lowering: the membership/threshold walk starts but never
   materializes entries…"); the card's per-row records carry "no span" and
   `karda vector: empty`. `sweep-w3-boundary.jsonl` karda rows for
   CU-001/CU-086/CU-230: diagnostic `karda vector: empty`, span field empty —
   confirming the first-line-only capture explanation.
6. **Probe re-runs (mine, /tmp)** — probe C (list-left vector
   `(\`a\`b) in tx\`signatories` under `&/` in the four-part skeleton):
   exit 1, `KARD-E2801 line 4, column 30-line 4, column 32: expected an
   expression` (located parse-stage refusal — NOT `vector: empty`; column
   numbers differ from the report's variant only by my `&/ ` placement).
   Probe F (upper-bound fence `datum\`deadline>=tx[\`validity;\`to]`):
   exit 0, `ok:` — KRD-41's T-K view live, corroborating the CU-129/CU-227
   header-premise supersession (both headers read: CU-227:62 "no upper-bound
   view exists"; CU-129:71-73 "the range's upper end, which no documented
   locked-surface view exposes"). Probe E (code-bearing no-export): exit 1,
   `KARD-E2832 line 1, column 1-…: …registers no entry (a no-export posture
   records the gap in LIMITATIONS, it does not check green)` — KRD-22's DON'T
   quoted accurately. Probe B = the locked fixture itself (scalar membership
   in the four-part skeleton): exit 0.
7. **Register cross-check** — `sections/karda.md`: KRD-12 (:156, identity
   literals open decision), KRD-15(2) (:207-212, only spendingValidator
   locked, no minting combinators), KRD-15(3) (datum-less spending
   unattested), KRD-17 (:292, posture ladder incl. no-export), KRD-20
   (:654, validity upper-bound view), KRD-22 (:757-813, route landing; DON'T
   clause "…no-export…refuses KARD-E2832…does not check green"). Every
   register citation in the dispositions notes is real and says what the note
   claims.
8. **Dispositions ↔ report ↔ WO** — programmatic set comparison: 14
   dispositions, unit_id set == WO's 14-row set, all `recorded-gap`, all
   `provenance` = "no artifact change — correct posture", all artifact paths
   repo-relative `.karda` files under the campaign tree (the WO's two
   absolute-path rows resolve to the same repo-relative paths). No row claimed
   accepted; no touched row omitted (none touched). Header spot-checks:
   CU-086/CU-230 declare LIBRARY posture; CU-053 manager leg, CU-203
   TRI-SIGNATURE, CU-227 admin leg all present in the artifacts' prose.
9. **Fixture pins + five route exits** — `shasum -a 256
   test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
   → all five digests byte-identical to
   `residual-closure-2026-10-05/fixture-pins-stage0.txt` (cabol
   e04afa5e…, pascard 3a8ae2ce…, abas 964b9604…, karda ad279f33…, clog
   a806be07…) and to the report's recorded block. Routes: `cabol parse` exit
   0, `pascard parse` exit 0, `adabasic parse` exit 0, `karda check` exit 0,
   `cardalog check` exit 0 — all five PASS unchanged.
10. **Route sweep** — `DUNE_CACHE=enabled direnv exec . python3
    scripts/test/family/route_sweep.py --langs karda --out
    /tmp/k2-review-sweep.jsonl` → `sweep: 154 rows  HOLD 154  IMPROVE 0
    REGRESS 0`, exit 0; all 14 lane rows HOLD at `current_exit=1` with
    diagnostic `karda vector: empty`. 0 REGRESS as the WO requires; 0 IMPROVE
    consistent with zero rewrites.
11. **Karda test scope** — `DUNE_CACHE=enabled direnv exec . dune test -j 1
    test/karda` → exit 0 (dune emits no per-test summary in this mode; the
    exit is the gate). Corroborating single binary:
    `./_build/default/test/karda/test_fl_w2_compile_located.exe` → `Ran: 130
    tests in: 0.93 seconds. OK`, including the `legacy_empty =
    "karda vector: empty"` pin at `test_fl_w2_compile_located.ml:60` (read).
12. **Flake discrimination corroboration** —
    `./_build/default/test/pascard/test_flagship_envelope.exe` → `Ran: 16
    tests … Failures: 1`, the sole failure being baseline
    `flagship-envelope:5:native artifact and sizes`
    (test_flagship_envelope.ml:257-264); `flagship-envelope:12` absent;
    `base-test-failures.txt` lists only `:5`.

## Dimension verdicts

- **A. Law compliance: PASS.** Diff touches only the two ACL-sanctioned lane
  files; fixtures byte-frozen with all five route exits 0 (run myself, before
  and after are the same tree — the diff provably touches nothing else); 516
  accepted rows untouched; no trailers; no remote/no push; single commit on
  the lane branch.
- **B. Terminal-state correctness: PASS.** All 14 rows `recorded-gap` with
  route exit 1 verified per artifact; every note names the exact blocking
  form (KRD-17 comment-only posture → KARD-E2400 route-selection fail-closed
  with its single producer cited; then minting combinator / library-entry
  form / KRD-12 literals) plus the unblocking stage (R3 purposes / queued
  controller decision / R4 census class). Not diagnostic dumps, not bare
  "honest residual". The WO's "fails exactly on the list-traversal boundary"
  proof-obligation resolved NEGATIVELY with mechanical evidence — recorded
  honestly as the lane's headline rather than papered over. No forced flip:
  no sanctioned rewrite existed (any code body needs a combinator that does
  not exist for these purposes; a spendingValidator surrogate would be the
  forbidden purpose swap).
- **C. Implementation correctness: N/A / PASS.** No compiler surface shipped
  (`git diff c28eeb4ee -- src/ test/` empty); nothing was made to accept
  anything; the KARD-E2400 refusal predates the lane and is pinned by an
  existing green test.
- **D. Test quality + honesty: PASS.** Karda scope green (run); sweep 0
  REGRESS (run); flake discrimination corroborated (run); report +
  dispositions committed as mandated; REGISTER PROPOSAL present; the one
  inaccuracy found (the "11 vs 12" count) is cosmetic prose, not a hidden
  limitation — the material claims all verified true.

## Note for the controller

The lane's class-card correction deserves to propagate: when applying the
ledger flip, the KARD-E-VECTOREMPTY class's remaining membership premise
(first-diagnostic-only capture) is itself corrected by this lane's evidence,
and the proposed KRD-24 register rule encodes it. The 12-vs-11 count in the
report prose and commit message should read 12 if ever quoted.
