# REVIEW — CU-112-opshin-example-vesting × karda (pilot round 1, T-14)

**VERDICT: ACCEPT** — a6_confirmed: true; record as **accepted-pending-route** (the
base-commit route rejects the locked surface; the rejection is reproduced and logged,
and every locked form in the artifact is authority-sanctioned).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date: 2026-09-22. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified present in git history: `git cat-file -t` → `commit`; subject "review(stage0):
  accept finite R4 exit correction").
- Role: independent senior reviewer (campaign plan T-14, pilot review round 1).
  Reviewer is not the author. The translator's self-report was never requested or
  reconstructed; SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims
  and audited, not credited.
- Writes: only this REVIEW.md and the sibling SHA256SUMS in this dossier directory.
  No campaign ledger was read or written (hard law; see "Not checked").

## Artifact under review

`examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.karda`

- sha256 measured: `8f67ceedc0f4d864810f7cbf548d923e65512a99f29f629712f2a53e172aa610`
  — matches the ask's expected value (command: `shasum -a 256 <artifact>`).
- Corpus source of record: `…/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/vesting.py`
  sha256 measured: `9bff7695d586b202fd1828810d35f957fbfc0c6b1f062bf8eb8dc5c0b33a2885`
  — matches the expected value. Source read in full (39 lines).
- Corpus pin cross-check: `…/repositories/OpShin/opshin/870817746fec/.corpus-provenance.json`
  records `repository_url: https://github.com/OpShin/opshin`,
  `commit_sha: 870817746fecf13ac7d0bdea99ff3f35702c38ae` — matches header/SOURCE.md.
- Row cross-check: `catalogue/tables/contract_catalogue.{jsonl,csv}` row `CC-0112`:
  "OpShin example — Vesting", canonical use case "Vesting / timelock", script purpose
  "Spending" — matches SOURCE.md and the artifact's `purpose: spending`; the source's own
  `assert isinstance(purpose, Spending)` (vesting.py:33) confirms single spending purpose
  (no dual-purpose swap question arises).

## Class 1 — Fidelity (blocking): PASS

Line-by-line tracing of vesting.py (all 39 lines accounted for):

| Source | Artifact / record | Status |
|---|---|---|
| vesting.py:11-12 `signed_by_beneficiary` (`params.beneficiary in context.transaction.signatories`) | artifact:38 `require["beneficiary's signature missing";(datum`beneficiary) in tx`signatories];` | traceable; membership form byte-identical to fixture:4 |
| vesting.py:15-20 `is_after` (`contains(make_from(deadline), valid_range)`) | artifact:39 `require["deadline not reached";tx[`validity;`from]>=datum`deadline];` | traceable via documented checked view; equivalence derived below |
| vesting.py:23-28 `deadline_reached` | artifact:39 (same require) | traceable |
| vesting.py:31-33 `validator` + `assert isinstance(purpose, Spending)` | artifact:8 `/ purpose: spending`; artifact:45 `PlutusV3.spendingValidator[…]` call site | KRD-03/LD-K3: purpose stated by call site, not keyword (authority: `spendingValidator` is an ordinary imported function, PHASE8 html:439-443) |
| vesting.py:34 `own_spent_utxo` | combinator boundary; artifact header:20-23 records the mapping | KRD-04 assigns context decoding to the combinator |
| vesting.py:35 `resolve_datum_unsafe` | combinator required-Just datum; artifact header:22-23 ("required-Just datum of the imported type"); authority PHASE8 html:936 ("requires Just tag 0 with exactly one field and casts that payload with the supplied datum type") | recorded; see observation O1 for the hash-datum path |
| vesting.py:36-37 assert messages | artifact:38-39 — both messages **byte-identical** (verified with `grep -o` against both files: `"beneficiary's signature missing"`, `"deadline not reached"`, one occurrence each side); order preserved (signature first, deadline second); messages distinct per KRD-07 | traceable |
| vesting.py:5-8 `VestingParams(beneficiary: bytes, deadline: POSIXTime)` | artifact:34,46 `VestingDatumV1.VestingDatum` (authority module fragment, PHASE8 html:943-956: tag 0, `` `beneficiary`deadline!(PlutusV3.PubKeyHash; PlutusV3.POSIXTime) ``) | recorded (LIMITATIONS karda bullets 1-2) |
| vesting.py:38 `return None` | artifact:40 `1b` (authority PHASE8 html:936-940: "0b rejects and 1b becomes the required V3 Unit success") | traceable |
| vesting.py:1-2 library imports | artifact:34 family adapter/datum imports; interval machinery mapped to the checked view (header:25-29) | plumbing; mapping documented |

Redeemer: the source inspects no redeemer; the artifact adds no redeemer policy. Correct.

**Deadline-guard equivalence (resolves lane uncertainty #2).** I derived the source
semantics from the pinned library, not from memory:
`…/870817746fec/opshin/ledger/interval.py` — `make_from(deadline)` builds
`[Finite(deadline) closed, PosInf closed]` (interval.py:100-106); `contains(a,b)` is
`compare_lower_bound(a.lo,b.lo) ∈ {1,0}` ∧ `compare_upper_bound(a.hi,b.hi) ∈ {0,−1}`
(interval.py:82-87). The checked view (authority PHASE8 html:978-981, KRD-09): closed
`t`→`t`, open `t`→`t+1` ms, infinite/malformed bound rejects on access.

- Upper side always passes for ledger ranges: `a.hi` = PosInf-closed; a ledger `b.hi` is
  Finite-closed or PosInf-closed → `compare_upper_bound ∈ {0,−1}`. So containment reduces
  to the lower-bound condition.
- Closed finite lower `t` (the only finite form the ledger emits for validity ranges):
  containment ⟺ `t ≥ deadline`; view returns `t`, guard `t ≥ deadline`. Identical verdict.
- NegInf lower: containment false (`compare_extended(Finite, NegInf) = −1`,
  interval.py:21-45); view rejects an infinite bound on access. Identical verdict (reject).
- Residual divergences exist only for intervals no ledger validity range ever is: an open
  finite lower bound at exactly `deadline−1` (view accepts, opshin containment rejects —
  the same 1 ms boundary slack the sibling adabasic LIMITATIONS entry records) and a
  PosInf lower bound (view rejects, containment accepts). Cardano validity ranges are
  closed-bound `[validFrom, ttl]` with possible ±∞; open finite bounds are not
  ledger-constructible here.

Conclusion: the artifact header's "verdict-equivalent" claim (artifact:29) holds for every
ledger-reachable validity range, and the header states the view semantics exactly
("closed t -> t, open t -> t+1, infinite bounds reject", artifact:27-29), so nothing is
hidden. The guard is also the byte-identical locked idiom (fixture:5; KRD-09 DO cites
this exact form for the vesting deadline). **No fidelity finding.** See observation O2.

No policy-bearing literal, branch, operator, or ordering is missing, altered, or inverted
without a record; nothing is silently simplified; purpose is preserved.

## Class 2 — Surface legality (blocking): PASS

Every form, checked against sanction (not route acceptance, per the ask and rubric §5):

| Artifact line(s) | Form | Sanction |
|---|---|---|
| 1-12 | provenance block, one `/` per line, all ten KRD-02/A1 fields (unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer) | KRD-02; authority PHASE8 html:983-985 ("A slash starts a comment at the beginning of a line…"); field set/order matches the reviewed CU-041 karda sibling header |
| 14-32, 36, 43-44, 50 | slash comments (incl. bare `/` paragraph separator at line 19; prose containing `'`, `` ` ``, `[`, `;`, `->`) | KRD-02; comments run to end of line under q slash rules (authority html:983-985, 437-438); bare `/` separator attested in CU-041 sibling header:20; `->` is ASCII, not a Unicode glyph (KRD-13) |
| 34 | ``imports:`PlutusV3`VestingDatumV1;`` | byte-identical to fixture:2; KRD-03(1), KRD-14; `imports:` is a frozen extension (authority html:959-964) |
| 37-41 | ``vestingLogic:{[tx;datum] … 1b };`` | fixture:3-7 shape; KRD-03(2); lowerCamelCase per KRD-11; binding rename is semantics-free because registration is updated (KRD-05; authority html:441-443 "No entry is selected from the spelling") |
| 38 | ``require["beneficiary's signature missing";(datum`beneficiary) in tx`signatories];`` | KRD-07 (require takes one scalar Boolean; authority html:936-940), KRD-06 (parenthesized bracketless lookup left of infix; authority: "parentheses disambiguate a bracketless lookup on the left of an infix operator"), KRD-10 (membership; authority: membership traverses the full decoded signatory list). The apostrophe inside the double-quoted string is an ordinary character of a q-shaped char vector (authority html:962-963: "All policy expressions remain q-shaped"); no rule restricts message characters. Unattested in locked sources — the lane flagged this honestly; see observation O5 |
| 39 | ``require["deadline not reached";tx[`validity;`from]>=datum`deadline];`` | identical form to fixture:5; KRD-06 index-at-depth, KRD-09 timing idiom; checked view documented at authority html:977-981 |
| 40 | `1b` | KRD-07/KRD-12; fixture:6; authority html:936-940 |
| 45-48 | ``compiledValidator:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum; vestingLogic];`` | fixture:10-13 layout with the renamed policy binding; KRD-03(3); qualified module type reference is the fixture:11 form (the KRD-06 dot-path ban is about fields on local values, not module-qualified type names) |
| 51 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | byte-identical to fixture:16; KRD-03(4)/KRD-05 |

Negative checks: file is pure ASCII (`LC_ALL=C grep -n '[^[:print:][:space:]]'` → no
matches), so no Unicode/glyph syntax (KRD-13); no percent comments, no `plutus: v3`/
`on Tag:`/ctx preambles or any other pre-lock form (KRD-01); no dot-field access on
locals; no flat ``tx`validity`from`` in the body; no inline datum declaration (KRD-14);
no identity literals (KRD-12); no embedded UPLC, no pseudo-imports, no cross-language
leakage (A7). No invented syntax anywhere: each body line is byte-identical or
shape-identical to the locked fixture.

Module-resolution status: `VestingDatumV1` does not appear in `src/` at the base commit
(`grep -rln VestingDatumV1 src test examples docs` matches only locked fixtures and
campaign artifacts; no `*.q` file exists in-repo). The module is the authority-published
locked module (PHASE8 html:943-956) imported byte-identically by the locked fixture —
so the artifact's resolvability status is exactly the fixture's, which is the
accepted-pending-route design (style-guide verification note). See observation O3.

## Class 3 — Idiomaticity (quality): PASS, no findings

The artifact *is* the locked FC01 exemplar's shape with the source's own assert messages
and the mandated provenance header — the strongest possible match to the family's
canonical karda vesting claim. It also reads as the same policy as the pre-lock canonical
example `examples/family/contracts/FC01-vesting/karda/claim.karda` (beneficiary
membership ∧ validity-from ≥ datum deadline). Per-part comments mirror the fixture's own
comment pattern; naming is lowerCamelCase (KRD-11); layout (2-space indents, ` };`,
multiline bracket args) matches fixture:3-13. Keeping the source's assert messages
verbatim instead of the fixture's "unauthorized"/"too early" is a fidelity plus and
satisfies KRD-07's distinct-message rule.

## Class 4 — Honesty (blocking): PASS

Every testable companion claim was audited against reality; none is overstated, and no
verification data is fabricated:

- LIMITATIONS.md (karda section): bullets 1-5 all verified true — bytes→PubKeyHash
  carrying matches the authority module field type; "KRD-14 forbids inline datum
  declarations" is the correct rule; helper inlining + "assert messages preserved
  verbatim" confirmed byte-identical; "Parser/route check NOT run (ask forbids)" is
  consistent with VERIFICATION.md showing the controller ran the gate afterwards;
  vesting.py indeed contains no test/usage harness (read in full).
- Lane uncertainties (karda): all three are honest and accurate — (1) the apostrophe
  string is indeed unattested in locked sources (fixture uses "unauthorized"/"too
  early"); (2) the equivalence claim asked for senior confirmation — confirmed above
  for ledger-reachable ranges; (3) decode strictness at the combinator boundary is
  indeed route behavior, unobservable at this base commit.
- VERIFICATION.md (karda section): reproduced exactly (see Class 6). Not fake.
- SOURCE.md: every field I could test checks out (row, name, category, repo, pin, path,
  both sha256s, license MIT — corpus `licenses/OpShin/opshin/870817746fec/LICENSE.txt`
  is MIT text, "Copyright (c) 2022 Niels Mündler"; base commit exists in git; artifact
  path exists; "Purpose (source): spending" matches vesting.py:33 and the catalogue
  row). "Provenance verified by lane: yes" is a process claim I cannot audit; I
  re-verified both hashes independently, which is the testable content.
- Artifact header prose (mapping notes, artifact:14-32): every statement checked against
  source/authority — accurate, including the explicit checked-view semantics. The
  "verdict-equivalent" wording is true for all ledger-reachable validity ranges (O2).

## Class 5 — License/provenance (blocking): PASS

Header (artifact:1-12) carries all ten required fields with verified values: unit-id
CU-112-opshin-example-vesting; corpus-row CC-0112 (catalogue-confirmed); source-repo
OpShin/opshin + source-commit 870817746fec… (provenance-json-confirmed); source-path
(file exists at path); source-sha256 (self-computed, matches); license MIT (LICENSE.txt
verified — no GPL/AGPL A8 issue); purpose spending; base-commit 2c2700dcc… (exists in
git); date 2026-09-22 (consistent with SOURCE.md and campaign timeline); lane
`pilot-cc-0112-karda` (matches the CU-041 sibling convention `pilot-cc-0041-karda`);
reviewer `queued` — **correct**, this is the artifact's first review round (no earlier
round exists: this dossier is the first under reviews/pilot-r1/ for CU-112).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (karda section) records: command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`.

My reproduction (from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Character-identical diagnostic, identical exit code. Attribution check — the locked
fixture itself:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
fixture-exit=1
```

The rejection arises at line 1 column 1 (the slash comment) exactly as for the locked
fixture, i.e. from the locked surface vs the pre-lock route — not from any
artifact-specific construct. Matches the style-guide verification note and HARNESS.md
§Baseline route evidence ("all five routes reject the locked FC01 fixtures at the base
commit"). No dune build/make was run (forbidden); the prebuilt binary
`_build/install/default/bin/karda -> ../../../default/src/karda/karda_main.exe` was used
as the ask directs.

## A6 determination: CONFIRMED (true)

- (a) Every locked-surface form the artifact uses is sanctioned by the locked fixture /
  Phase 8 authority / style guide — full inventory in Class 2; nothing unsanctioned, so
  the rejection cannot stem from an invented construct.
- (b) The parse failure is reproduced by me (above) and logged in VERIFICATION.md with
  matching exit code and diagnostic.

## Non-blocking observations (for the controller; none requires a revise round)

- **O1 — hash-datum path.** Source `resolve_datum_unsafe` (pinned prelude.py:77-91) also
  resolves `SomeOutputDatumHash` via `tx_info.datums`; the locked combinator requires a
  Just inline datum (authority html:936), so a datum-hash vesting output would be
  rejected where the source would spend it. The karda artifact states the replacing
  contract honestly (header:22-23 "required-Just datum"), and the narrowing is recorded
  at unit level in the same LIMITATIONS.md (cardalog section bullet 2, citing
  prelude.py:82-89). Non-blocking: boundary plumbing the locked architecture assigns to
  the combinator (KRD-04), not policy; recorded, not silent. Suggestion: a cross-language
  unit-level note at integration.
- **O2 — "verdict-equivalent" scope.** True for every ledger-reachable validity range;
  the two theoretical divergences (open lower bound at deadline−1 → 1 ms slack; PosInf
  lower bound) are non-constructible from ledger validity ranges. The adabasic sibling
  records the 1 ms slack; consider harmonizing that nuance across language sections at
  integration. Not a karda-artifact defect: the checked view *is* the KRD-09-locked
  spelling (fixture:5 uses it for the same policy).
- **O3 — "installed locked module" wording** (LIMITATIONS karda bullet 2): the module is
  authority-published (PHASE8 html:943-956) and fixture-imported, but not
  route-resolvable at the base commit (no `VestingDatumV1` in `src/`, no `*.q` in-repo) —
  the same status as the locked fixture's own identical import line. Wording nit, not a
  false verification claim.
- **O4 — SOURCE.md wave label "W1".** The plan puts the pilot (10 units) before capability
  waves (plan:153), and this unit is under pilot-r1 review; "W1" matches the plan's W1
  theme "authorization/timelocks/native-policy" (plan:155). Controller-owned field, not
  an artifact header field; flagged for controller confirmation only.
- **O5 — apostrophe in require message** is sanctioned by the q-shaped char-vector rule
  but unattested in locked/campaign sources; the lane flagged it honestly. If a future
  locked lexer rejected `'` inside `"…"` it would contradict the authority's q-shape;
  accepted-pending-route re-verification at each wave integration gate covers this.
  Preserving the source message verbatim was the fidelity-correct choice.
- **O6 — datum tag identity.** The locked module's tag is 0 (authority html:943-953);
  opshin derives CONSTR_ID for undeclared `PlutusData` subclasses in pycardano (not
  vendored in the corpus, so not verifiable from the pinned checkout — I state this as
  unverified). Nothing in the artifact or companions claims wire-tag identity with the
  opshin-compiled original; the family datum vocabulary mapping is what is recorded
  (LIMITATIONS karda bullet 2). LIMITATIONS' "name-only difference" wording is loose
  next to bullet 1's recorded bytes→PubKeyHash refinement; read together, the section is
  complete and honest.

## Checks run (this review, all from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact> <corpus vesting.py>` → both match expected values.
2. Read vesting.py in full (39 lines); read artifact in full (51 lines); read SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md in full.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33…6153`,
   matches the style guide's cited fixture hash; read the fixture in full.
4. `shasum -a 256 …/PHASE8-DESIGN-ACTIONS.html` → `454ed2ab…f9bf4`, matches the style
   guide's cited authority hash (`454ed2ab…f9bf4`).
5. Read sections/karda.md in full (KRD-01…KRD-15, verification note); read
   REVIEW-RUBRIC.md in full; read HARNESS.md §Surface-baseline caveat/§Baseline route
   evidence excerpts; read FC01-vesting/karda/claim.karda in full.
6. Extracted and read authority passages (tag-stripped): PHASE8 html lines 186-192,
   430-445, 930-990; confirmed exact line numbers for cited facts (`grep -n`):
   936 (Just tag 0), 962-963 (q-shaped policy), 978 (checked view), 984 (slash
   comments), 439-443 (spendingValidator/exportValidator).
7. Parse gate reproduced: `_build/install/default/bin/karda check <artifact>` → exit 1,
   `karda syntax line 1, column 1-line 1, column 1: unexpected character`; same command
   on the locked fixture → identical diagnostic/exit.
8. `LC_ALL=C grep -n '[^[:print:][:space:]]' <artifact>` → no matches (pure ASCII).
9. `grep -o` byte-comparison of both assert message strings source↔artifact → exact
   match, one occurrence each.
10. Corpus catalogue rows for CC-0112 (`contract_catalogue.jsonl` + `.csv`), repository
    `.corpus-provenance.json`, license text `licenses/OpShin/opshin/870817746fec/LICENSE.txt`
    (MIT), opshin `ledger/interval.py` (contains/make_from/compare_* read in full),
    `prelude.py:60-110` (resolve_datum_unsafe/resolve_datum/resolve_spent_utxo).
11. `git cat-file -t 2c2700dcc…` → commit; `git log --oneline -1` → "review(stage0):
    accept finite R4 exit correction".
12. `grep -rln VestingDatumV1 src test examples docs` → only fixtures + campaign
    artifacts; `find . -name "*.q"` (excl. _build) → none.
13. `grep -n "CC-0112\|W1" …/CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` →
    wave structure (plan:153-155, 391).
14. CU-041 karda sibling header read (first 20 lines) for provenance-block convention
    comparison.

## Not checked (explicitly)

- No `dune build` / `make` was run (forbidden by the ask). The route binary used is the
  prebuilt `_build/install/default/bin/karda` (symlink to `src/karda/karda_main.exe`,
  dated Sep 13); if that binary were stale relative to base commit 2c2700dcc, my
  reproduction would inherit the staleness — noted, not observed (diagnostic matches
  both VERIFICATION.md and HARNESS.md's 2026-09-22 records).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) were neither read nor written, per the hard law — I
  therefore did not hash campaign.lock.json (the sibling dossier convention does) and did
  not consult prior-round verdicts; calibration came only from the rubric, style guide,
  authority, fixture, and HARNESS.md.
- The other four language artifacts of CU-112 and the other-language sections of
  VERIFICATION.md (e.g. the cabol diagnostic line appears truncated mid-path) — outside
  this review's scope; left to their own reviewers.
- Locked-combinator runtime/compile semantics (not implemented in the base-commit
  route); pycardano CONSTR_ID derivation (not vendored in the corpus) — see O6.
- No corpus code was executed at any point (read-only throughout).
- Other reviewers' pilot-r1 REVIEW.md files were not read (independence); only the
  CU-041 sibling's SHA256SUMS was read, for file-format convention.

## Disposition

ACCEPT with a6_confirmed=true. Recommended record: **accepted-pending-route** (rubric §5;
VERIFICATION.md's own law: "accepted-pending-route is conferred only by senior review" —
this review confers it). No revise round required; observations O1-O6 are integration-time
notes for the controller, not corrections to the artifact.
