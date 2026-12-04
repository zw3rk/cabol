# Senior re-review (W2 round 2, final round) — CU-008-cardano-foundation-template-bet-scalus × karda

**VERDICT: ACCEPT** — coverage record: **accepted-pending-route** (rubric §5 /
plan A6: (a) every locked-surface form is authority/fixture-sanctioned; (b) the
pre-lock route rejection is reproduced and logged). All three round-1 blocking
findings (F-1, F-2, F-3) are applied **exactly as prescribed**, each corrected
statement is independently re-verified as **true** this session, the artifact's
code bytes are untouched (the revision is confined to header comment prose, as
prescribed), and all six rubric classes pass on the revised artifact. No new
finding in any class. The two round-1 systemic advisories (A-lane, A-date)
remain non-blocking and unchanged in disposition.

Artifact under review: sha256 `585c7d5cc538e5c14bf0adc8acb0525a8547f39afc1d70a12c8618f800ad5f99`
(recomputed by `shasum -a 256` this session; matches the ask pin and the
coverage.jsonl row, read-only inspection of
`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`). Round-1 as-reviewed
bytes were sha256 `e1a8f9b8…398b` — confirmed this session to equal the HEAD~1
git blob, so the git diff HEAD~1..HEAD is exactly the revise delta against the
bytes the round-1 dossier reviewed.

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md); GLM-5.3 remains fallback. Reviewer ≠ author; this reviewer is a
  fresh instance, not the round-1 reviewer continued.
- Date: 2026-09-26 (ask's identity-block date and host date).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified
  this session: `git merge-base --is-ancestor 2c2700dcc… HEAD` → ANCESTOR-OK.
- Round: W2 re-review round 2 of ≤2 (campaign plan L-5) — **final round** for
  this artifact.
- Bias control: translator self-report not in the repo; not requested, not
  reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md treated as
  controller-assembled claims under audit; none credited as proof — every
  testable claim bearing on the verdict was audited against the corpus, the
  source, or a reproduced command (§8 index).
- Writes this session: ONLY this REVIEW.md and SHA256SUMS in this dossier
  directory. No ledger (campaign.lock.json / catalogue-map.jsonl / units.jsonl
  / coverage.jsonl / review-log.jsonl / STATUS.md), src/, test/, examples/,
  Makefile, or migration-dossier file written; no dune build / make; no corpus
  code executed; corpus tree read-only. `git status --porcelain` over the unit
  dir → 0 lines before my writes.

## 1. Round-1 correction verification (per-finding, against the prescribed text)

Round-1 dossier read in full
(`reviews/w2-r1/CU-008-cardano-foundation-template-bet-scalus-karda/REVIEW.md`);
its SHA256SUMS pins cross-checked this session: HEAD~1 blobs of the artifact
(`e1a8f9b8…`), LIMITATIONS.md (`d77b9334…`), VERIFICATION.md (`54d9c93e…`), and
the unchanged SOURCE.md (`8980672a…`) all match the round-1 pins, so the
as-reviewed baseline is exactly what I diffed against.

### F-2 (round-1 class 1) — artifact header Timeout clause: **APPLIED EXACTLY, verified TRUE**

- *Prescribed:* replace the Timeout clause of the old :53-55 bullet with:
  "every source-accepted Timeout spend signed only by a player rejects; one
  co-signed by the oracle satisfies both stated guards and is accepted".
- *Applied:* revised artifact :53-55 carries that sentence verbatim (modulo
  comment line-wrapping): "/ source-accepted Timeout spend signed only by a
  player rejects; one / co-signed by the oracle satisfies both stated guards
  and is / accepted." The old false clause ("every source-accepted Timeout
  spend rejects (it needs a player's, not the oracle's, signature, :208-211)")
  is gone — confirmed by the git diff (only the :49-62 comment block changed).
- *Truth re-verified:* source Timeout arm re-read this session
  (`BettingValidator.scala:201-242`, sed): `isEntirelyAfter(expiration)`
  (:203-206) then `txInfo.isSignedBy(player1) || txInfo.isSignedBy(player2)`
  (:208-211) — nothing forbids the oracle from *also* signing. A
  source-accepted Timeout (one bet input, burn, correct refunds) co-signed by
  the oracle satisfies both artifact guards (`(datum\`oracle) in
  tx\`signatories`; `tx[\`validity;\`from]>datum\`expiration`) and is accepted;
  a player-only-signed one fails guard 1 and rejects. The corrected sentence
  is true. The header's own Weaker bullet (:57-61) is now consistent with it
  ("an announce- or timeout-redeemer spend … carrying the oracle's signature is
  accepted here …").

### F-3 (round-1 class 1) — artifact header always-valid-announce clause: **APPLIED EXACTLY (restatement arm), verified TRUE**

- *Prescribed:* strike the clause, or restate it as behavior-preserving: "the
  checked view's infinite-bound refusal matches the source's `case _ => false`
  on non-finite lower bounds — no acceptance difference on that class".
- *Applied:* revised artifact :55-57 carries the restatement (ASCII hyphen for
  the em-dash, consistent with the locked surface's ASCII-only convention; my
  perl non-ASCII scan of the whole artifact is clean): "/ source's case _ =>
  false on non-finite lower bounds - no acceptance / difference on that class."
  The old false clause ("an always-valid announce transaction rejects … where
  the source's interval logic accepts") is gone.
- *Truth re-verified:* the vendored definition re-read this session at the
  corpus pin (`repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala`):
  `def isEntirelyAfter` at :253, arms at :254-257 (Finite inclusive ⇒
  `time < fromTime`; exclusive ⇒ `time <= fromTime`), **`case _ => false` at
  :259** — the source rejects any non-finite lower bound exactly where the
  checked view refuses (`tx[\`validity;\`from]` rejects infinite/malformed
  bounds on access, KRD-09 / authority lines 977-981). No acceptance
  difference on that class. True.

### F-1 (round-1 class 4) — LIMITATIONS.md false "not vendored" claims: **APPLIED EXACTLY, verified TRUE**

- *Prescribed:* (i) replace both false sentences (old :67 "absent from the
  corpus checkout"; old :72 "not vendored … rests on the helper's name") with
  the vendored citation and the confirmation that the open/closed-arm behavior
  is verified against library source (closed b ⇒ accept iff expiration < b;
  open b ⇒ expiration ≤ b; non-finite ⇒ false; equivalent to
  `tx[\`validity;\`from] > datum\`expiration` under the checked view); (ii)
  strike the "If the Scalus helper were inclusive, the fence would flip to >="
  hedge; (iii) record the per-helper pin per KRD-16's per-helper law.
- *Applied:* revised LIMITATIONS.md:72 is the replacement entry — full vendored
  citation (`…/v1/Contexts.scala:253-259` and `:261-267`), the v3 lineage
  (`v3/Contexts.scala:30-32` re-export, `validRange: Interval` at :881), the
  exact arm-behavior confirmation sentence, and "Per-helper pin recorded per
  KRD-16's per-helper law: Scalus isEntirelyAfter => STRICT > over the
  effective view; isEntirelyBefore => STRICT upper-bound mirror." The
  lane-uncertainties paragraph (:77) now opens "The Scalus prelude's
  isEntirelyAfter/isEntirelyBefore definitions **are vendored** in the corpus
  checkout", repeats the citation and verification, and records "the former
  hedge that an inclusive helper would flip the fence to >= (CU-112 pattern)
  is struck as resolved." The net-relation entry (:71) was additionally
  aligned with the F-2 correction ("every source-accepted Timeout spend signed
  only by a player rejects (one co-signed by the oracle satisfies both stated
  guards and is accepted)"). The git diff confirms the karda section changes
  are confined to these three spots; no false sentence survives anywhere in
  the file (grep-verified by reading the full revised file).
- *Truth re-verified:* every element of the new citation checked against the
  corpus this session — `def isEntirelyAfter` :253 with `case _ => false` :259;
  `def isEntirelyBefore` :264 (doc comment opens :261; the cited :261-267
  covers doc + definition head — the prescription's own range, carried
  verbatim); v3/Contexts.scala:30-32 carries `export …v1.IntervalBoundType` /
  `…v1.Interval` / `…v1.IntervalBound` and :881 declares
  `validRange: Interval = Interval.always` (sed line-pinned). The arm-behavior
  equivalence re-derived: closed lower b ⇒ accept iff expiration < b ⇔
  effective-from F=b satisfies F > expiration; open b ⇒ accept iff
  expiration ≤ b ⇔ F=b+1 > expiration; non-finite ⇒ false = view refusal. The
  strict `>` spelling is library-verified. All true.

### Revise scope check

`git diff HEAD~1..HEAD` on the artifact: only the :49-62 net-relation comment
block changed (21 lines; shown in full in my session) — **zero code bytes
changed**, exactly as round-1 prescribed ("No code change is needed"). The
companion diffs: VERIFICATION.md regenerated (date line + sibling cabol
diagnostic line; the karda block :30-35 is unchanged), LIMITATIONS.md karda
section per above plus sibling-language sections (adabasic/cabol) owned by
other reviewers. SOURCE.md untouched (sha matches the round-1 pin).

## 2. Re-scored rubric classes on the revised artifact

### Class 1 — Fidelity (blocking): **PASS**

Source re-verified this session: sha256 `1f4d9ab4…a7322` (recomputed; matches
header :6 / SOURCE.md:9 / corpus row CC-0008 pin), 306 lines. The two stated
guards match the source exactly: `txInfo.isSignedBy(oracle)` with the verbatim
string "Oracle must sign the transaction" (:185-188 → artifact :120), and
`validRange.isEntirelyAfter(expiration)` with the verbatim string "The bet must
have been expired (no future bets allowed) before announcing" (:189-192 →
artifact :121) — the strict `>` spelling now library-verified equivalent
(§1/F-1). Every unrendered policy-bearing element carries a limitations entry
with line cites I spot-verified against the source arms I read (Join :92-158,
AnnounceWinner :160-199, Timeout :201-242 including the burn :219-225 and
refund floors :226-242, mint contract summary :261-305 header :64-77). The net
acceptance relation is now true on **every** clause, independently re-derived:
stronger on Join (:155-158's entirely-BEFORE contradicts the after-fence with
expiration pinned unchanged :151-154); Timeout player-only-signed rejects /
oracle-co-signed accepts (F-2); no difference on non-finite lower bounds (F-3);
weaker on oracle-signed post-expiration spends (payout :176-184, burn
:193-199, player authorization unenforced); AnnounceWinner containment
(:185-188 ⇒ guard 1; :189-192 ⇔ guard 2). Purpose not swapped: spending
stated at the combinator call site (:127-130), mint gap recorded (header
:64-77, LIMITATIONS.md:65). **PASS.**

### Class 2 — Surface legality (blocking): **PASS** (A3 by sanction; A7 clean)

Code bytes are identical to the round-1 PASS; marker greps re-run on the
revised bytes: `%` 0; dot-paths (`datum.`/`tx.`) 0; pre-lock preamble
(`plutus:`/`ScriptContext`) 0; `require_always_accept` 0; dossier-algebra grep
1 hit — :132 "Entry **selection** is explicit", the fixture's own verbatim
comment (fixture :15), prose false positive; `if/then/else` 1 hit — :18 prose
"then ANNOUNCE_WINNER" in a comment; `on [A-Z]` 1 hit — :14 prose "Foundation
Scalus"; perl non-ASCII scan clean. Form-by-form sanction unchanged and
re-confirmed against the fixture (re-read in full; sha `ad279f33…` recomputed,
matches the style-guide pin) and style guide (KRD-01..KRD-19 re-read in full):
slash comments (KRD-02), `imports:\`PlutusV3\`BettingConfigV1;` (KRD-03(1)/
KRD-14, EscrowDatumV1 stand-in pattern), pure two-guard lambda ending `1b`
(KRD-03(2)/KRD-04/KRD-07), parenthesized `in` membership (KRD-06/KRD-10,
fixture :4 shape), index-at-depth strict `>` fence reading the deadline from
the datum (KRD-06/KRD-09, fixture :5 shape with the KRD-16 strict family —
now Scalus-helper-pinned per F-1), qualified datum reference and call-site
purpose (KRD-14/LD-K3), byte-identical `exportValidator` registration
(KRD-05, fixture :16). No invented syntax, no identity literal, no
cross-language leakage, no pseudo-imports. **No unsanctioned construct. PASS.**

### Class 3 — Idiomaticity (quality): **PASS**

Unchanged four-part locked skeleton with the fixture's comments carried
verbatim (:90 mirrors fixture :1; :125-126 mirrors fixture :9; :132 mirrors
fixture :15), lowerCamelCase `betLogic`/`compiledValidator` (KRD-11), two
distinct source-verbatim `require` messages ending `1b` (KRD-07), guard order
signer-then-time mirroring the fixture and the CU-007 karda sibling (re-read
this session: `CU-007-…-bet-aiken.karda:52-53` states the same two guards with
strict `>`), deadline read from the datum never hardcoded (KRD-09). Zero
non-idiomatic-but-legal constructs. **PASS.**

### Class 4 — Honesty (blocking): **PASS**

F-1 is corrected and the corrected text is true in every testable element
(§1/F-1: vendored definitions read and line-pinned; v3 lineage verified; arm
equivalence re-derived). Independently re-verified this session, none credited
from the companions: artifact sha recomputed (ask pin + coverage row match);
source sha recomputed; license MIT read directly at the corpus pin
(`repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE`:
"MIT License", Cardano Foundation 2025); corpus row CC-0008 fields match
SOURCE.md; Aiken sibling fence quote (header :42-44) verbatim at
`bet/onchain/aiken/validators/bet.ak:141-143` ("valid_after(range, point) <=>
range.lower_bound > point. / Forces settlement strictly after expiry — no
early calls."); VERIFICATION.md karda block (:30-35) reproduced field-for-field
by my own run (class 6); CU-007 sibling posture-consistency claim
(LIMITATIONS.md:75) confirmed by reading the sibling. No overstated fidelity
(the expressed set is exactly the two guards, everything else recorded with
accurate line cites), no missing limitation, no fake verification data — no
rubric class-4 REJECT trigger. The "grep of all 35 accepted karda artifacts"
count (LIMITATIONS.md:69) remains not re-derived by me (§5); the substantive
claim (no disjunction idiom on the locked surface) holds by the KRD-15
sanction list, which I read. **PASS.**

### Class 5 — License/provenance (blocking): **PASS** (A1 complete; two systemic advisories re-recorded)

Header block :1-12 carries every A1 field, each value verified this session:
unit-id ✓; corpus-row CC-0008 ✓; source-repo/commit/path ✓ (pinned snapshot
on disk); source-sha256 ✓ recomputed; license MIT ✓ read; purpose
`spending/minting` ✓ honest dual token with spending-only registration
disclosed (header :64-77, LIMITATIONS.md:65); base-commit ✓ ancestor-verified;
reviewer `queued` ✓ correct per KRD-19(1) (the controller fills it after
ACCEPT). Advisories re-recorded unchanged in disposition (both non-blocking,
campaign-wide conventions, controller reconciles at the W2 integration gate):

- **A-lane (non-blocking):** header :11 `lane: w2-cu-0008-karda` vs
  coverage.jsonl `lane: w2-cu-008-karda` (read-only). Re-confirmed at HEAD:
  the accepted CU-007 karda sibling still carries the identical divergence
  (`/ lane: w2-cu-0007-karda`), and 12 of the wave's karda artifacts carry
  the `w2-cu-00…` work-order padding — the uniform W2-wave convention my
  round-1 predecessor recorded, with accepted-artifact precedents.
- **A-date (non-blocking):** header :10 `date: 2026-09-24` (work-order pin) vs
  SOURCE.md:12 / VERIFICATION.md:3 / coverage date 2026-09-26. Same accepted
  CU-007 sibling pattern (`/ date: 2026-09-24` at HEAD). Note: the adabasic
  sibling lane chose to normalize its own header in this revise round (its
  dossier's findings prescribed it); my round-1 dossier prescribed no karda
  header change, and none was required.

A8 hygiene: MIT source, no GPL/AGPL involvement. **PASS.**

### Class 6 — Parse evidence (blocking): **PASS** (reproduced this session)

Exact command the ask names, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT: 1
```

- First diagnostic line, exit 1, and state `parse-rejected-route-prelock`
  match VERIFICATION.md:30-35 field-for-field and the coverage.jsonl row
  (read-only: `parse_exit: 1`, `parse_state: parse-rejected-route-prelock`,
  same diagnostic, `gate_verdict: OK`, `artifact_sha256: 585c7d5c…5f99`).
- **Executable freshness:** `git diff --stat 2c2700dcc..HEAD -- src/karda` →
  empty; last commit touching src/karda is `2a52e488c` (2026-09-13);
  `_build/install/default/bin/karda` symlink mtime Sep 13 — the installed
  binary reflects the base-pin source. No build run (prohibited). The
  diagnostic is the pre-lock route's whole-surface behavior (karda.md
  verification note: the route rejects the locked fixture itself with the same
  first line), not an artifact defect. **PASS.**

## 3. A6 determination

- **(a) sanction:** every locked-surface form the artifact uses is sanctioned
  by the locked fixture, the Phase 8 authority, or the style guide (class-2
  inventory); the route rejection stems from the pre-lock route, which rejects
  the locked fixture itself at line 1 column 1 — no unsanctioned construct is
  implicated.
- **(b) reproduction:** the parse failure is reproduced by my own command
  above and logged in VERIFICATION.md:30-35 and coverage.jsonl with identical
  fields.

**a6_confirmed: true.** **parse_clean_confirmed: false** (exit 1 — expected
and sanctioned; recorded coverage is **accepted-pending-route**, not
parsed-clean).

## 4. Findings summary

| id | class | grade | scope | disposition |
|---|---|---|---|---|
| F-1 (r1) | 4 | blocking in r1 | LIMITATIONS.md false "not vendored" claims | **applied exactly** (LIMITATIONS.md:72, :77; hedge struck; KRD-16 per-helper pin recorded); corrected text re-verified true against the vendored corpus pin |
| F-2 (r1) | 1 | blocking in r1 | artifact header "every source-accepted Timeout spend rejects" — false | **applied exactly** (artifact :53-55); corrected sentence re-verified true against `BettingValidator.scala:201-242` |
| F-3 (r1) | 1 | blocking in r1 | artifact header "always-valid announce … where the source's interval logic accepts" — false | **applied exactly** (restatement arm, artifact :55-57); re-verified true against the vendored `case _ => false` (:259) |
| A-lane | 5 | advisory, non-blocking | header lane `w2-cu-0008-karda` vs coverage `w2-cu-008-karda` | unchanged disposition; convention re-confirmed at HEAD (CU-007 sibling identical, accepted); controller reconciles at the W2 integration gate |
| A-date | 5 | advisory, non-blocking | header date 2026-09-24 (work-order pin) vs companion/ledger 2026-09-26 | unchanged disposition; CU-007 sibling identical at HEAD; controller-side |

No new findings in any of the six classes.

**VERDICT: ACCEPT** — artifact sha256
`585c7d5cc538e5c14bf0adc8acb0525a8547f39afc1d70a12c8618f800ad5f99`;
**a6_confirmed: true**; coverage record **accepted-pending-route**.

## 5. What I did NOT check

- **No builds, no dune, no make** (ask prohibition); the prebuilt install tree
  was used and freshness-verified against the base pin instead. No corpus code
  executed; no writes outside this dossier.
- **No semantic execution** of the artifact: no locked karda route exists at
  base; accept/reject semantics derive from the authority's combinator
  contract and the vendored Scalus predicate semantics, not from a run.
- **Full 306-line source re-read**: not repeated — the round-1 dossier's
  full-read trace stands and I re-verified every line cite that the three
  corrections and the two stated guards depend on (source arms :185-242 read
  directly; hash and line count recomputed). No correction touched the Join or
  mint records, which round 1 verified line-by-line.
- **Sibling language artifacts** (.abas/.cabol/.clog/.pascard) and their
  LIMITATIONS/VERIFICATION sections — other reviewers own them; I read the
  unit-level companions only for fields bearing on this artifact (and noted
  the adabasic header-normalization for the A-date/A-lane context).
- **`BettingConfigV1` module shape** (not in the repo at base;
  controller/library-owned, pending-route — same standing as the locked
  fixture's own `VestingDatumV1` import; disclosed LIMITATIONS.md:73).
- **The "35 accepted karda artifacts" grep count** (LIMITATIONS.md:69) — not
  re-derived; substantive claim holds by the KRD-15 sanction list.
- **Exact tag correspondence** between the corpus's scalus3/scalus pin
  `ea3f939bdc3b` and the bet project's sbt pin — not resolved (no network
  fetch); the vendored definition at the corpus pin is the campaign-standard
  evidence and its semantics are the pin-relevant fact.
- **Translator self-report**: not in the repo; not requested or reconstructed
  (bias control).

## 6. Checks run this session (evidence index)

1. `shasum -a 256 <artifact>` → `585c7d5c…5f99` (ask pin + coverage row match).
2. Round-1 dossier REVIEW.md read IN FULL; round-1 SHA256SUMS pins
   cross-checked against HEAD~1 git blobs: artifact `e1a8f9b8…` ✓,
   LIMITATIONS.md `d77b9334…` ✓, VERIFICATION.md `54d9c93e…` ✓, SOURCE.md
   `8980672a…` ✓ (unchanged on disk).
3. `git diff HEAD~1..HEAD` on the artifact (revise commit 811403f23): only the
   :49-62 net-relation comment block changed; zero code bytes. Same diff on
   LIMITATIONS.md (karda section: entries :71/:72 + lane-uncertainties :77)
   and VERIFICATION.md (date line; karda block unchanged).
4. `shasum -a 256` on corpus `BettingValidator.scala` → `1f4d9ab4…a7322`
   (306 lines); source arms :185-242 read directly (AnnounceWinner guard
   strings verbatim; Timeout signatory disjunction :208-211; burn :219-225;
   refunds :226-242).
5. Vendored Scalus library read at the corpus pin:
   `…/v1/Contexts.scala` — `def isEntirelyAfter` :253 (`case _ => false` :259),
   `def isEntirelyBefore` :264 (doc from :261); line numbers grep-pinned.
   `…/v3/Contexts.scala` :30-32 v1 Interval re-exports, :881
   `validRange: Interval = Interval.always` — sed line-pinned.
6. `_build/install/default/bin/karda check <artifact>` (from repo root) →
   exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected
   character` — matches VERIFICATION.md:35 and the coverage row.
7. Read REVIEW-RUBRIC.md and sections/karda.md (KRD-01..KRD-19 + verification
   note) in full; locked fixture `test/family/locked_fc01/family_vesting_claim.karda`
   read in full and sha `ad279f33…` recomputed (style-guide pin match);
   authority `PHASE8-DESIGN-ACTIONS.html` sha `454ed2ab…f9bf4` recomputed.
8. Marker greps + perl non-ASCII scan on the revised artifact — clean; the
   three grep hits (:14 "Foundation Scalus", :18 "then ANNOUNCE_WINNER", :132
   "Entry selection") inspected and identified as comment prose, the last one
   the fixture's own verbatim comment.
9. Corpus LICENSE read (MIT, Cardano Foundation 2025); Aiken sibling
   `bet/onchain/aiken/validators/bet.ak:141-143` read (strict valid_after
   comment verbatim as the header quotes); CU-007 karda sibling :50-56 read
   (same two-guard strict-`>` posture).
10. Read-only coverage.jsonl inspection: CU-008 karda row — sha/diagnostic/
    exit/state match my reproduction; `review: "REVISE (W2 round 1) —
    corrections applied; round-2 re-review queued"`; `lane: w2-cu-008-karda`.
11. Freshness: `git merge-base --is-ancestor 2c2700dcc… HEAD` → true;
    `git diff --stat 2c2700dcc..HEAD -- src/karda` → empty; `git log -1 --
    src/karda` → `2a52e488c` 2026-09-13; binary symlink mtime Sep 13.
12. Lane/date convention at HEAD: CU-007 karda header carries `/ date:
    2026-09-24` and `/ lane: w2-cu-0007-karda` (accepted sibling, identical
    advisories); 12 karda artifacts carry the `w2-cu-00…` padding.
13. `git status --porcelain` over the unit dir → 0 lines (before my dossier
    writes).
