# T-31 controller-fix confirmation — CU-112-opshin-example-vesting (karda)

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max
  — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md).
- **Date:** 2026-09-30
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Fix commit reviewed:** 85d2f79d9da6a7ca3d51a8515fabbf13e1cc8172 (HEAD)
- **Task:** T-31 post-acceptance controller-fix confirmation, CU-130-karda W4 precedent.
- **Verdict:** **ACCEPT** — fix verified correct and complete (two minor wording/process
  findings recorded below; neither is a defect in the corrected record's substance).

## Scope of the fix under review

The T-31 final-review sample-pilot leg (`reviews/t31-final/sample-pilot/REVIEW.md`,
Class 1 F1) found the deadline-guard "verdict-equivalent" claim OVERSTATED: the
`tx[`validity;`from]` checked view diverges from opshin
`contains(make_from(deadline), valid_range)` in exactly two corners — an open lower
bound at exactly `deadline−1` (one-tick fail-open) and a degenerate `+∞` lower bound
(view rejects, `contains()` returns True). The described correction: restate the
mapping comment (`.karda` ~27-31) and replace the LIMITATIONS.md karda equivalence
bullet with the precise net relation; the spelled guard itself is UNCHANGED (KRD-16
pinned DO spelling; the reviewer explicitly forbade changing it); sha re-stamped in
`coverage.jsonl` with a `controller_fix` field.

## 1. Fix present exactly as described, and only where described

- `git diff HEAD~1 HEAD --stat` for this unit: exactly two files — the `.karda` artifact
  (3 insertions / 1 deletion, one hunk at @@ -26,7 +26,9 @@, comment lines only) and
  the unit `LIMITATIONS.md` (1 line replaced in the karda section, now :45). The same
  commit's other paths belong to other units (CU-103/CU-214) and campaign
  ledgers/dossiers — outside this unit, not evaluated here.
- Artifact diff: old ` / bounds reject), which is verdict-equivalent to that containment. The`
  → new ` / bounds reject): exact for closed finite lower bounds and open bounds /
  with limit >= deadline; one tick permissive at an open lower bound of /
  exactly deadline-1 (T-31 review, recorded in LIMITATIONS). The` (`.karda:27-31`).
  No other hunk in the file.
- LIMITATIONS.md diff: the karda "Lane uncertainties … 2) The deadline-guard
  equivalence claim … verdict-equivalent …" sentence replaced by the
  "Deadline-guard net relation (T-31 corrected; …)" bullet at `LIMITATIONS.md:45`,
  which states the checked-view mapping, EXACT for closed finite lower bounds and
  open bounds with limit ≥ deadline, ACCEPTS-at-open-deadline−1 (one-tick fail-open,
  `interval.py:67-83` cited), REJECTS on degenerate +∞ where `contains()` returns
  True, plus the KRD-17 net-relation sentence. The sibling disclosures the reviewer
  cited are all present in the same file (adabasic :10, cardalog :33, pascard :53).
- `coverage.jsonl` line 39: `artifact_sha256` updated to
  `a18ee478b19d100704c54853a97ca97ba1325a0f299abbbfe41cdc62009becbd` and a
  `controller_fix` field added describing exactly this correction (overstated claim,
  two corners, mapping comment + LIMITATIONS bullet, guard UNCHANGED, comment-only).
  All other row fields (review, reviewer, state, gate_verdict, diagnostic, parse_exit)
  unchanged. No CU-112 references in the commit's STATUS.md/dispositions.jsonl hunks.

## 2. Correction correct against the pinned corpus sources (hand-derived)

Read-only, from the pinned corpus at OpShin/opshin `870817746fec` (matches the
artifact header's `source-commit`; `source-sha256` of `vesting.py` reproduced:
`9bff7695…a2885`):

- `vesting.py:15-20`: `is_after(d, r)` = `contains(make_from(d), r)` — the helper the
  comment describes. `interval.py:99-104`: `make_from(d)` = lower bound `Finite(d)`
  **closed**, upper bound `PosInf` closed.
- `interval.py:79-83`: `contains(a, b)` = `a.lower ≤ b.lower ∧ a.upper ≥ b.upper`.
  `make_from`'s `PosInf` upper dominates every `r.upper` (`compare_extended` PosInf
  arm, `interval.py:32-44`), so **only the lower-bound comparison decides**.
- `interval.py:67-76`: `compare_lower_bound` is dominated by the **limit** comparison
  (`interval.py:32-44`); closedness only tie-breaks at equal limits. Derivation, with
  `d = deadline` and `r.lower.limit = t`:
  - finite `t`, any closedness: `contains` accepts iff `t ≥ d` (at `t = d` both
    closedness arms accept since `make_from`'s lower is closed; at `t = d−1` the limit
    comparison already returns −1 → reject).
  - `NegInf` lower: `contains` rejects.
  - `PosInf` lower (degenerate): `compare_extended(Finite(d), PosInf) = 1` → `contains`
    returns **True**.
- Checked view authority, read myself: `PHASE8-DESIGN-ACTIONS.html:978-982` —
  `tx[`validity;`from]` "returns the effective finite lower bound: closed `t` becomes
  `t`, open `t` becomes `t + 1` millisecond, and an infinite or malformed bound rejects
  when accessed."
- Corners, hand-derived against the guard `tx[`validity;`from] >= datum`deadline`
  (`.karda:41`):
  - **(a) open lower bound at exactly `deadline−1`:** view `F = (d−1)+1 = d`, `F ≥ d`
    ACCEPTS; `contains` rejects (`limit d−1 < d`). One-tick fail-open — the comment
    clause and the LIMITATIONS bullet are correct.
  - **(b) degenerate `+∞` lower bound:** view rejects on access; `contains` returns
    True. The LIMITATIONS clause is correct.
  - Closed finite `t`: view `F = t` accepts iff `t ≥ d` — **exact**, as stated. Open
    finite `t ≥ d`: `F = t+1 ≥ d` accepts, `contains` accepts — **exact**, as stated.
    (`t ≤ d−2` open: both reject; not claimed, safely unstated.)
- KRD-16 (STYLE-GUIDE:1528-1532) pins the opshin `contains(make_from(d), r)` helper to
  the `>=` family and names CU-112's own guard as the DO example — the guard is the
  pinned spelling, correctly left untouched.

## 3. No new defect, no policy change

- Non-comment bytes byte-identical pre/post edit:
  `diff <(git show HEAD~1:…karda | grep -v '^ /') <(grep -v '^ /' …karda)` → empty;
  md5 of the `require`/`vestingLogic`/`compiledValidator`/`exportValidator` lines
  identical old vs new (`3536ba1d…`). The guard moved `:39 → :41` only because two
  comment lines were added. Policy content unchanged.
- The reviewer's prohibition respected: guard spelling character-identical to the
  KRD-16 DO example. Comment-only change, line 1 untouched, so the pre-lock diagnostic
  cannot have changed (see §4).
- Hash trail: pre-fix artifact `a6dd6fec…92c16` = old coverage row's sha
  (`git show HEAD~1:…`), post-fix on-disk `a18ee478…becbd` = HEAD coverage row's
  `artifact_sha256` (`shasum -a 256`). Ledger and bytes agree at both ends.

## 4. Mechanical gate reproduced

- `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.karda`
  → `karda syntax line 1, column 1-line 1, column 1: unexpected character`, **EXIT=1**
  — exactly the coverage row's recorded diagnostic and `parse_exit: 1`
  (parse-rejected-route-prelock). Expected pre-lock state.
- Locked fixture fails identically (A6): same command on
  `test/family/locked_fc01/family_vesting_claim.karda` → the same diagnostic, **EXIT=1**.
  Sibling accepted locked-form corpus artifacts also fail identically (CU-111, CU-005
  both exit 1 with the same 1:1 diagnostic). Note for precision: the old-style
  `%`-comment canonical `examples/family/contracts/FC01-vesting/karda/claim.karda`
  parses clean (exit 0) — the identical failure is a property of the locked
  slash-comment form, which is the A6-relevant comparison.
- `shasum -a 256` of the artifact = `a18ee478b19d100704c54853a97ca97ba1325a0f299abbbfe41cdc62009becbd`
  = coverage.jsonl line 39 `artifact_sha256`. ✓

## Findings (minor, non-blocking)

1. **KRD-17 sentence compression (wording only).** `LIMITATIONS.md:45` final sentence:
   "strictly stronger on closed-bound windows". On closed *finite* windows the relation
   is exact (the same bullet says so verbatim two sentences earlier); the only
   strict-strength source is the degenerate `+∞` lower bound (an infinite, not closed,
   bound). Read as class-level acceptance-set inclusion over non-open lower bounds
   (view accepts `contains`'s set minus the `+∞` corner), the sentence is true; read
   naively as "strictly stronger on closed finite windows" it overstates strength —
   the conservative direction, and directly contradicted within the same bullet, so no
   reader can be misled about the actual verdicts. Recommend tightening to "at least as
   strong on closed-bound windows — strictly stronger only on the degenerate +∞ lower
   bound" at the next record touch. No policy impact; the artifact comment (`.karda:27-31`)
   contains no such compression.
2. **Uncertainties-line replacement was broader than the ordered bullet.** The T-31
   order was to replace uncertainty bullet 2; the applied edit replaced the whole karda
   "Lane uncertainties for the reviewer" sentence, dropping adjudicated items 1
   (apostrophe in the require message) and 3 (bytes→PubKeyHash decode strictness).
   Both were review-facing flags already adjudicated by completed reviews (pilot-r1
   ACCEPT; the T-31 sample-pilot review read the artifact in full and raised only F1),
   and no gap/deviation disclosure was lost (the karda bullet list, LIMITATIONS:39-43,
   is untouched) — but the CU-103 sibling fix in the same commit preserved its
   uncertainties line. Process observation, not a record-accuracy defect.

## Not run / out of scope

- No dune/make builds (ask forbids); the pre-built `_build/install/default/bin/karda`
  binary was used for the gate only. Corpus code never executed — `interval.py` was
  read, and the corner semantics derived by hand from its bytes.
- Other units touched by commit 85d2f79d9 (CU-103, CU-214, ledgers, T-31 dossiers)
  outside this unit's scope; CU-103 has its own confirmation dossier.
