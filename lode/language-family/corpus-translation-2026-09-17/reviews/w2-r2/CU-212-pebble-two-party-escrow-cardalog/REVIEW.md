# Senior re-review (W2 round 2, FINAL) — CU-212-pebble-two-party-escrow × CardaLog

**VERDICT: ACCEPT** — coverage to be recorded **accepted-pending-route**
(**a6_confirmed: true**, **parse_clean_confirmed: false**). All three round-1
corrections (F-1, F-2, F-3) are applied; all six rubric classes pass on the
revised artifact. The route's exit 1 falls on the locked `module/2` export-list
bracket at 162:42 — the same sanctioned form class on which it rejects the
byte-locked fixture itself (HARNESS.md:74: exit 1, `1:33 invalid character '['`)
— reproduced and logged below; that rejection is A6 evidence, not a defect.

This is the final round for this artifact (campaign plan L-5: revise round 1 of
≤2 completed). No further revise round exists.

- **Revised artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.clog` — 288 lines (`wc -l`; round 1 was 275, +13 header-comment lines), sha256 `ac62d1e7f31f98ab7ea52f1d91b123272d22dfdee0ae0d341b5d8e0d33592a2e` (my `shasum -a 256`, §6 check 1) = **the hash the ask names**. `git status --short -- <unit dir>` empty (working-tree bytes == committed bytes; the only untracked path under `reviews/` is this dossier).
- **Round-1 dossier:** `…/reviews/w2-r1/CU-212-pebble-two-party-escrow-cardalog/REVIEW.md` (sha256 `af1e3807…`) + `SHA256SUMS` — **read in full**; its pinned round-1 artifact hash `2801c959…` matches commit `908fdbacc`'s bytes, so the `git diff 908fdbacc..HEAD` in §1 is exactly the revise delta against the as-then-reviewed artifact.
- **Corpus source of record:** `…/repositories/HarmonicLabs/pebble/9f1ee2edb7d8/examples/two-party-escrow/src/index.pebble` — sha256 `01a193dfab103dc5a3f11e7a5e1a56fcd000136a0abc71ddb83ec99fada99dff` recomputed this session (§6 check 4) = artifact:6 = SOURCE.md:9; the load-bearing lines (:61-64 find, :80-81 raw boundary) re-read this session.
- **Companions audited as claims, none credited as proof:** SOURCE.md (unchanged since round 1, hash `0bf78d03…` identical to the round-1 pin), LIMITATIONS.md (revised, hash `64491fef…`), VERIFICATION.md (regenerated 2026-09-26, hash `3aca9b95…`). All read in full.
- **Style authorities this session:** `sections/cardalog.md` CLG-19 (read directly, §6 check 8), `REVIEW-RUBRIC.md` (in full), `HARNESS.md:70-76` (route baseline re-read), locked exemplar `test/family/locked_fc01/family_vesting_claim.clog` (hash-matched to the round-1 pin), FC05 `dispatch.clog` (:11,:22 tx_output attestation re-grepped), CU-117 `.clog:175` (fee-leg idiom re-read). The round-1 reviewer's full surface census (its §2, §6 check 8) stands unchallenged: the revised body is byte-identical to what it censused.

## Reviewer identity

- Model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), reasoning **max**, **fresh context**; review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review date 2026-09-26. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified: `git cat-file -t` → `commit`, §6 check 7). **W2 RE-REVIEW round 2** (campaign plan L-5) — final round; reviewer is not the author lane and not the round-1 reviewer instance.
- Repo HEAD at review time `811403f2302c007aac0c33f40d6bf8dfb0af1e23` ("corpus-idiomatic: W2 revise round 1 (L-5) — 39 artifacts corrected per Kimi reviewer dossiers, gates re-run"), branch `integration/corpus-idiomatic-translation-20260917` (**not switched**). `git log -- <unit dir>`: `811403f23` (revise) on top of `908fdbacc` (authoring) — the revise delta is exactly one commit.
- **Bias control:** the translator's self-report is not in the repo and was **not requested or reconstructed**. Companions were audited as claims against the pinned sources, the authorities, and my own command runs.
- **Writes:** only this dossier directory (`…/reviews/w2-r2/CU-212-pebble-two-party-escrow-cardalog/`: `REVIEW.md`, `SHA256SUMS`), created with `mkdir -p`. No campaign ledger touched; no `src/`, `test/`, `examples/`, `Makefile`, or `locked-surface-migration-2026-09-14/` file modified; **the artifact and companions are unmodified by this review**. Corpus read and hashed only, never executed: `find <corpus-root> -newermt '2026-09-26 00:00' -type f` → **0** files (§6 check 6). **No `dune build`, no `make`** — the parse route ran via the pre-built `_build/install/default/bin/cardalog`.

---

## 1. Round-1 corrections — verification against the revise delta (ALL APPLIED)

Method: `git diff 908fdbacc..HEAD -- <artifact>` (§6 check 2) shows the complete
revise delta — **header comments only**; every directive, tag fact, dispatch
clause and leg clause below the comment header is byte-identical to the
round-1-reviewed bytes. Each prescribed correction is checked against that diff
and the companions' diff.

### F-1 (fidelity) — first-match vs existential payment check — **APPLIED (3/3 parts)**

| Prescribed correction (round-1 dossier, "Exact corrections (F-1)") | Revised bytes | Verdict |
|---|---|---|
| 1. LIMITATIONS.md cardalog section: entry recording first-match selection (`find`, index.pebble:61) has no surface spelling; existential `tx_output/2` admits split payments whose first seller output is short of `price`; accept weaker on this fourth class | New entry at LIMITATIONS.md:39: "accept: the source checks only the FIRST seller-paying output (find, index.pebble:61); first-match selection has no surface spelling, so the existential tx_output/2 reading (:232-233) admits split payments whose first seller output is short of price - accept is weaker on this fourth class." | ✓ applied (substance exact; the `(:232-233)` locator is the prescription's own round-1 line numbers — see observation O-1) |
| 2. Header :69-72: replace "exactly the source's any-single-output semantics" with a disclosure of the first-match → existential divergence | Header :68-76 rewritten: "The seller payment is a fourth recorded divergence: the source checks only the FIRST seller-paying output (Array.prototype.find, source lines 61-64) and first-match selection has no surface spelling, so the artifact uses the existential per-output spelling tx_output(Seller, Paid), Paid >= Price … a split payment the source rejects (first seller output short of price) passes here when any seller output pays at least price (the pascard sibling's recorded fourth class)." The wrong sentence is gone. | ✓ applied |
| 3. Header :89-91 and net statement :128-131: extend "exactly these three dimensions" to four | Accept section now closes (:91-96): "…and the first-match selection gap above admits split payments whose first seller output is short of price - accept is weaker than the source on exactly these four dimensions." Net statement (:140-148) now enumerates "after-deadline landings, bundled sibling escrow inputs, untagged payments, and split payments whose first seller output is short of price". "Three checks are inexpressible" → "Three further checks are inexpressible" (:76-77). | ✓ applied, both sites |

Ground re-verified this session: `index.pebble:61-64` is
`tx.outputs.find(o => o.address.payment == Credential.PubKey{hash: sellerPkh})`
+ `assert payOut.value.lovelaces() >= this.price` (§6 check 4) — first-match
semantics confirmed; the artifact's existential reading sits at :245-246
(`tx_output(Seller, Paid),` / `Paid >= Price.`). The pascard sibling's record of
the same divergence stands at LIMITATIONS.md:70 (pascard section bullet 5).

### F-2 (license/provenance) — lane id zero-padding — **APPLIED**

Header :11 was `% lane: w2-cu-0212-cardalog`; now `% lane: w2-cu-212-cardalog`
(diff hunk 1). Matches coverage.jsonl's CU-212 cardalog row — re-grepped this
session: `"lane": "w2-cu-212-cardalog"` (§6 check 5). CLG-19.2 satisfied
("Lane ids are unit-based, `wave-<unit-slug>-cardalog`, matching
coverage.jsonl" — read directly from `sections/cardalog.md` CLG-19, §6 check 8).

### F-3 (fidelity/honesty accuracy) — refund-slack justification — **APPLIED**

Prescribed: replace "Pebble's boundary type exposes no closed/open distinction
in the pinned sources" / "cannot be pinned to a direction" with the determined
direction (one tick weaker on open lower bounds at exactly the deadline), citing
`preludeTypesSrc.ts:226-230` and the pascard sibling's one-tick entry.

- Header :104-117 rewritten: "Pebble's boundary type does expose a closed/open
  distinction - IntervalBoundary { boundary: ExtendedInteger, isInclusive:
  boolean } (preludeTypesSrc.ts:226-230) - but the source reads only .boundary
  and ignores isInclusive, comparing the raw n (source lines 80-81), so the
  1 ms open-bound slack … has a determinable direction: on an open lower bound
  at exactly the deadline the source rejects (raw deadline > deadline fails)
  and the surface's effective bound accepts (deadline + 1 > deadline) - the
  artifact is one tick weaker on exactly that class (the pascard sibling's
  recorded one-tick fail-open entry, LIMITATIONS.md pascard bullet 6)."
- LIMITATIONS.md:45 rewritten to the same determined direction; the lane-
  uncertainties paragraph (:47) corrected identically ("does expose …
  determinable: one tick fail-open …"), replacing round 1's "exposes no
  closed/open distinction … disclosed but unresolved".

Ground re-verified this session (§6 check 4): `preludeTypesSrc.ts:226-230` =
`export struct IntervalBoundary { boundary: ExtendedInteger, isInclusive:
boolean }` — the distinction exists; `index.pebble:80-81` destructures
`Finite{ n: txEarliest } = tx.validityInterval.from.boundary` and asserts
`txEarliest > deadline` on the raw boundary — `isInclusive` unread. The
direction reasoning is sound: raw `n = deadline` fails the source's strict `>`;
the surface's effective bound `n+1` passes it. Pascard bullet 6 (LIMITATIONS.md:71)
records the same one-tick fail-open class.

## 2. Re-score of the six rubric classes on the revised artifact

### Class 1 — Fidelity (blocking): PASS

The round-1 trace (its §1) covered every policy-bearing source line; the revise
changed no clause, so every traced clause mapping stands. The one fidelity break
(F-1) is repaired exactly as prescribed — the fourth accept-leg divergence is
now recorded in both the header (:68-76, :91-96) and LIMITATIONS.md:39, and the
net statement enumerates all four weaker classes (:140-148). The refund leg's
weakening direction is now correctly determined (F-3 repair). No new
fidelity-relevant content was introduced: the diff touches only disclosure text,
and every new sentence was audited against the pinned sources in §1.

### Class 2 — Surface legality (blocking): PASS

The body (:162-289) is byte-identical to the round-1-censused bytes (diff shows
comment-only hunks). Round-1 §2's form-by-form sanction census stands: locked
directive skeleton (CLG-02), nested `spending_script` heads (CLG-03/04), named
ignores (CLG-05), imported checked relations not re-declared (CLG-06),
comparisons after grounding (CLG-07), FC05 tag idiom (CLG-08/09), `tx_output/2`
pending-route with the CLG-11 caveat disclosed, LD-D3 directives with the
CLG-12 note (LIMITATIONS.md:44), clauseless deployment relations per CLG-19.3
with no fabricated literals, percent comments only (CLG-01), no
`->`/`;`/`!`/`once/1`/`findall/3`, no embedded host code (A7), one module per
file. The `escrow_v1` schema-module import remains a disclosed A6 pending-route
gap (header :50-54, LIMITATIONS.md:47).

### Class 3 — Idiomaticity (quality): PASS

Unchanged body; round-1 §3's assessment stands (canonical-example shape, FC05
idiom verbatim, snake_case policy names, uppercase meaning-carrying variables,
`name/arity` indicators, per-leg comment headers). The revised header prose
keeps the wave's documented disclosure style.

### Class 4 — Honesty (blocking): PASS

Both round-1 wrong sentences are corrected (F-1's "exactly the source's
any-single-output semantics"; F-3's "exposes no closed/open distinction /
cannot be pinned"). Every claim load-bearing for the corrections was re-audited
this session against reality and verified (§1: find at source :61-64, raw
boundary at :80-81, `IntervalBoundary` at preludeTypesSrc.ts:226-230, lane id in
coverage.jsonl, pascard records at LIMITATIONS.md:70-71). Unchanged claims
spot-re-verified this session: absent-datum backend error
(`src/cardalog/residual_sc_narrowing.ml:461-466`, verbatim, §6 check 5), CU-117
fee-leg idiom (`.clog:175`, §6 check 9), FC05 `tx_output` pre-lock attestation
(`dispatch.clog:11,22`, §6 check 9), HARNESS.md route baseline (:74, §6 check 5).
No overstated fidelity, no missing limitations, no fake verification data —
VERIFICATION.md's cardalog data is true byte-for-byte (§3). No class-4 REJECT
trigger exists.

### Class 5 — License/provenance (blocking): PASS

Header block (:1-12) vs A1: unit id ✓, corpus row CC-0212 ✓, repo + pin ✓,
source path ✓, source sha256 ✓ (recomputed §6 check 4), license Apache-2.0 ✓
(A8: no GPL/AGPL), base commit ✓ (`git cat-file -t` → commit, §6 check 7),
purpose spending ✓, reviewer `queued` ✓ correct per CLG-19.1 (lanes write
`queued`; only the controller fills it after ACCEPT — read directly from
`sections/cardalog.md` CLG-19.1, §6 check 8). **F-2 repaired:** lane id :11 now
`w2-cu-212-cardalog` = coverage.jsonl (§6 check 5). Header date 2026-09-24 vs
SOURCE.md translation date 2026-09-26 — round 1 noted this as lane-authoring vs
controller-assembly dating, not scored; unchanged.

### Class 6 — Parse evidence (blocking): PASS — A6 confirmed

VERIFICATION.md (regenerated 2026-09-26, :23-28) records: command `dune exec
cardalog -- check <artifact>` (executed via `_build/install/default/bin/cardalog`),
exit **1**, mechanical state `parse-rejected-route-prelock`, diagnostic
`cardalog check: CLOG-LC2-E-PARSE: …/CU-212-pebble-two-party-escrow.clog:162:42-162:42:
invalid character '['`.

**Reproduced this session** (§6 check 3): from `/Users/angerman/Projects/zw3rk/cabol`,
`_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.clog; echo "EXIT=$?"`
→ exit **1**, single diagnostic line **byte-identical** to VERIFICATION.md:28 and
to the ask's recorded first diagnostic line. Line 162 is
`:- module(cu212_pebble_two_party_escrow, [escrow_spend/1]).` and column 42 is
the `[` of the export list (verified by `awk`, §6 check 3) — the locked
`module/2` form (CLG-02; fixture:1 spelling), the same form class on which the
route rejects the byte-locked fixture itself (HARNESS.md:74: exit 1, `1:33
invalid character '['`; re-read §6 check 5). The round-1 diagnostic was
149:42; the shift to 162:42 is exactly the +13 header-comment growth —
consistent, and the rejected form class is unchanged.

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the
artifact uses is authority-sanctioned (class-2 census; body unchanged from the
round-1 census). (b) The parse failure is reproduced and logged (VERIFICATION.md
+ this dossier). The rejection stems from the sanctioned locked module form, not
from any unsanctioned construct. Per the ask's verdict law: coverage
**accepted-pending-route**.

## 3. Non-blocking observations (weighed; no verdict impact)

- **O-1 — stale locator in LIMITATIONS.md:39.** The new fourth-class entry cites
  the existential reading as `(:232-233)`; in the revised artifact the reading is
  at :245-246 (header grew 13 lines). The round-1 prescription itself pinned
  `:232-233` (the as-then-reviewed numbers), so the entry was applied verbatim
  as prescribed; `tx_output` occurs exactly once in the body (:245, §6 check 10),
  so the reference is unambiguous. The entry's substance is exact. Weighed:
  not a class-4 issue (no behavioral misstatement; locator drift inherent in the
  prescription), not worth the artifact's last revise round. Recorded for the
  controller's integration-hygiene pass.
- **O-2 — `recover_tag/0` at header :63** is a comment-level arity slip for
  `recover_tag(0)` (the predicate is `recover_tag/1`: directive :189, fact :214;
  the header's own recover note at :135-137 writes `recover_tag(0)` correctly).
  Pre-existing in the round-1 bytes (untouched by the revise; the round-1
  reviewer read this region, cited it as the disclosure at :60-64, and passed
  it). Zero policy impact; the substantive disclosure (tag kept, no selecting
  clause, fail-closed) is verified true. Recorded for hygiene; not a finding.

## 4. What I did NOT check

- Non-cardalog sections of LIMITATIONS.md/VERIFICATION.md were read; their
  per-language claims (including the revise's cabol recover-corner rewording and
  the pascard reserved-word bullet, both visible in the companions' diff) were
  **not audited** — other lanes' reviews cover them.
- The Phase 8 authority HTML was not re-read; LD-D1/D3/D4 and CLG-19 were taken
  from `sections/cardalog.md` (the campaign's distilled authority), CLG-19 read
  directly this session.
- No execution of compiled UPLC, no `pluc` run (out of scope); no corpus code
  executed (hard law).
- The pascard/adabasic/cabol/karda sibling artifacts were not reviewed;
  cross-language parameter-story reconciliation (CLG-18) remains the
  controller's task — this review verified only that this artifact's disclosure
  of the divergence is honest (header :45-48, LIMITATIONS.md:43).

## 5. Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 <artifact>` → `ac62d1e7f31f98ab7ea52f1d91b123272d22dfdee0ae0d341b5d8e0d33592a2e` = the ask's pin ✓; `wc -l` → 288; `git status --short -- <unit dir>` → empty; `git rev-parse HEAD` → `811403f2302c007aac0c33f40d6bf8dfb0af1e23`; `git log --oneline -3 -- <unit dir>` → `811403f23` (revise) + `908fdbacc` (authoring) ✓
2. `git diff 908fdbacc72c54f25a4438a6d71754546eabaf98 HEAD -- <artifact>` → exactly the F-1/F-2/F-3 header corrections, comment-only ✓; same diff over `LIMITATIONS.md SOURCE.md` → cardalog fourth-class entry added (:39), refund entry + lane uncertainties corrected (:45,:47); SOURCE.md unchanged (hash identical to the round-1 pin) ✓
3. `_build/install/default/bin/cardalog check <artifact>; echo "EXIT=$?"` → exit 1, diagnostic byte-identical to VERIFICATION.md:28 and the ask's recorded line ✓; `sed -n '162p'` + `awk 'NR==162{print index($0,"[")}'` → line 162 = `:- module(cu212_pebble_two_party_escrow, [escrow_spend/1]).`, `[` at column 42 ✓
4. `shasum -a 256 <corpus index.pebble>` → `01a193df…` ✓; `sed -n '61,64p'` → `tx.outputs.find(...)` + `assert ... >= this.price` ✓; `sed -n '80,81p'` → `Finite{n: txEarliest} = ...from.boundary; assert txEarliest > deadline` ✓; `sed -n '226,230p' <preludeTypesSrc.ts>` → `IntervalBoundary { boundary: ExtendedInteger, isInclusive: boolean }` ✓
5. `grep` coverage.jsonl → `"lane": "w2-cu-212-cardalog"` ✓; `sed -n '461,466p' src/cardalog/residual_sc_narrowing.ml` → absent-datum error verbatim ✓; `sed -n '70,76p' HARNESS.md` → cardalog baseline exit 1 `1:33 invalid character '['` ✓
6. `find <corpus root> -newermt '2026-09-26 00:00' -type f` → 0 files (corpus untouched this session) ✓
7. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit` ✓
8. `grep -n "CLG-19" sections/cardalog.md` + `sed` → CLG-19.1 (reviewer `queued`, controller fills after ACCEPT) and CLG-19.2 (lane ids match coverage.jsonl) read directly ✓
9. `sed -n '175p' CU-117 .clog` → `tx_output(FeeAddress, Paid),` (fee-leg idiom) ✓; `grep -n tx_output FC05 dispatch.clog` → :11 (pred decl), :22 (use) ✓
10. `grep -n tx_output <artifact>` → single body occurrence at :245 (O-1 uniqueness ground) ✓
11. Round-1 dossier `REVIEW.md` + `SHA256SUMS` read in full; its pinned artifact hash `2801c959…` corresponds to commit `908fdbacc`'s bytes (the diff base in check 2) ✓

## 6. Verdict record

- **unit_id:** CU-212-pebble-two-party-escrow — **language:** cardalog
- **verdict:** **ACCEPT** (final round) — coverage: **accepted-pending-route**
- **a6_confirmed:** true — **parse_clean_confirmed:** false
- Blocking findings: none. Round-1 corrections F-1 (3/3 parts), F-2, F-3 verified applied (§1). Six classes re-scored: all PASS (§2). Non-blocking observations O-1/O-2 recorded for controller hygiene (§3).
