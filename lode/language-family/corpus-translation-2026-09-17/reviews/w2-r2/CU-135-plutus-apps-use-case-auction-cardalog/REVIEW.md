# VERDICT: ACCEPT (accepted-pending-route) — CU-135-plutus-apps-use-case-auction × cardalog (W2 round 2, final)

- reviewer: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context, reasoning
  max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review
  executed 2026-09-26. This is **round 2** for this artifact (reviews/w2-r2/), the re-review of
  the round-1 REVISE (reviews/w2-r1/CU-135-plutus-apps-use-case-auction-cardalog/REVIEW.md) and
  the **final round** under L-5 (revise round 1 of ≤2 consumed).
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (artifact
  header `:9`, VERIFICATION.md:4).
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-135-plutus-apps-use-case-auction/CU-135-plutus-apps-use-case-auction.clog`
  sha256 `c2ce79c5cd6181bb51ee14829601d7491eca18fbe9b6d20cab1c8d170bc8d2e2` — **verified by my own
  `shasum -a 256` this session**, equals the dispatch value. Unit directory clean at HEAD
  (`git status --porcelain <unit dir>` → empty, my run); last touched by revise commit
  `811403f23` ("W2 revise round 1 (L-5)", 2026-09-26 18:09:58 +0900, my `git log`).
- round-1 as-reviewed bytes: sha256 `dc4eec85…d4bc` (round-1 dossier SHA256SUMS:5), authored in
  commit `908fdbacc`. My `git diff 908fdbacc 811403f23 -- <unit dir>` reproduces the revise
  exactly (§1).
- corpus source of record: Auction.hs sha256 `3fd231d26ef793170828b391f7de14c93e91ced9c4e79d974b75f0d2d3b005ae`
  — re-verified by my own `shasum -a 256`; unchanged from round 1, equals artifact header `:6`.
- verdict: **ACCEPT**. Both round-1 corrections are applied exactly (§1); all six rubric classes
  pass on the revised artifact (§2–§7). Coverage: **accepted-pending-route** — the parse route
  rejects a sanctioned locked form and the failure is reproduced + logged (a6_confirmed true, §7).
  No findings.

## 1. Round-1 corrections — verification against the revised bytes

The round-1 dossier prescribed exactly two corrections (its §7). My `git diff 908fdbacc
811403f23` over the unit shows the revise touched exactly two files: the `.clog` (three hunks)
and VERIFICATION.md (the date line). SOURCE.md (`d46686…4020`) and LIMITATIONS.md (`3b6374…22a4`)
are byte-identical to the round-1 pins (my `shasum -a 256`).

**C-1 (F-1, blocking class 2) — APPLIED EXACTLY.**

- Prescribed: `:- argument(auction_end_time/1, 1, integer, in).` → `out` (round-1 line :154;
  revised line :155). Revised artifact `:155` reads
  `:- argument(auction_end_time/1, 1, integer, out).` — diff hunk confirms the one-word change
  and nothing else in the directive block.
- Prescribed: update the header comment (round-1 :141-143) to describe the relation as a
  producer. Revised artifact `:140-142` now reads: "% auction_end_time/1 is a
  deployment-parameter relation producing the deployment-fixed end time: out and semidet
  (LD-D3; the CU-149 producer convention)." — the previous wording ("a deployment-parameter
  test consuming the time value: in and semidet") is gone; the comment now matches the
  declaration and the use.
- Consistency with the clause: `:192` `auction_end_time(EndTime),` instantiates `EndTime`;
  `:193` `From >= EndTime` consumes it ground. LD-D3 (Phase 8 authority line 821, my grep:
  "in and out describe argument instantiation") — the declared mode now describes the actual
  instantiation flow; the comparison's groundness has a declared producer on both sides
  (`tx_validity_start/2` per fixture:19 produces `From`).
- The cited CU-149 convention is accurate (my grep): CU-149 `.clog:206`
  `:- argument(auction_end_time/1, 1, integer, out).`, used as producer at `:250`
  `auction_end_time(EndTime),` — the identical clause shape the round-1 dossier named as model.

**C-2 (F-2, class 5 minor) — APPLIED EXACTLY.**

- Prescribed: reconcile the translation date (header `2026-09-24` vs SOURCE.md `2026-09-26`).
  Revised artifact header `:10` now reads `% date: 2026-09-26`, agreeing with SOURCE.md:12
  ("Translation date: 2026-09-26") and VERIFICATION.md:3 ("date: 2026-09-26 (regenerated after
  W2 revise round 1)"). Both the authoring commit (`908fdbacc`, 2026-09-26 13:48 +0900) and the
  revise commit (`811403f23`, 2026-09-26 18:09 +0900) landed 2026-09-26 — the recorded date is
  the actual translation/revise date. The unit's three records are now internally consistent.

**Scope discipline of the revise:** the diff shows no other change — the fail-closed bid
posture, the carriers (`payout_settlement_honoured/1`, clauseless `auction_end_time/1`), the
tag facts, the head, the comparison, the net-relation sentence, and every locked form are
untouched, exactly as the round-1 dossier instructed ("do NOT weaken any locked-surface form …
do not alter the fail-closed bid posture, the carriers, or the net-relation records").

## 2. Class 1 — Fidelity (blocking): PASS

Round 1 audited fidelity exhaustively against the 372-line source with zero findings (its §1).
The revise changed no policy-bearing element: my diff shows only the header date, the directive
block comment, and the single directive value `in`→`out` — no clause, head, tag fact,
comparison, or carrier moved. The net acceptance relation (header `:86-89`: stronger than the
source, every admissible context rejected) is unchanged and still accurate (both carriers remain
clauseless). The one-word mode change is behavior-inert (a clauseless relation yields no
solutions under either mode) and strengthens, not weakens, the declaration's truthfulness.
Fidelity carries over: PASS.

## 3. Class 2 — Surface legality (blocking): PASS

Every form in the revised artifact is identical to the round-1 form inventory (its §2 table),
which verified each against fixture / Phase 8 authority / style guide; I re-verified the pins
and the changed element:

- `:- module(cu135_plutus_apps_use_case_auction, [auction_spend/1]).` `:130` — fixture:1 form
  (CLG-02) ✓ (fixture hash `a806be…22ff5` re-verified).
- `:- use_module(cardano_plutus_v3).` / `(auction_state_v1).` `:131-132` — fixture:2-3; datum
  module recorded LIMITATIONS:47 (CLG-15 pending-route) ✓.
- `:- plutus(v3).` / `:- export_validator(auction_spend/1).` `:134-135` — fixture:5-6 ✓.
- `traversal_bound/2` omitted — justified (no signer goal; LD-D2 unused bound is a located
  error), LIMITATIONS:46 ✓.
- LD-D3 directive block `:145-159` — Prolog-shaped supplemental, authority-sanctioned
  (CLG-12; style guide :276-286 shows the identical directive shapes, including `out`
  instantiation at :281). The corrected `:155` value `out` is itself a sanctioned instantiation
  value; the F-1 defect was the contradiction with the call site, now removed ✓.
- Tag facts `:161-162`, `selected_payout/1` clause `:166-168` — FC05/FC06 dispatch idiom
  (CLG-08/09), hashes re-verified ✓.
- Nested head `:182-189` (`script_context/3`, `spending_script/2`, `just/1`, schema compounds,
  named ignores) — fixture:10-17 (CLG-04/05) ✓.
- `tx_validity_start(TxInfo, From)` `:191`, `From >= EndTime` `:193` — fixture:19-20 (CLG-07);
  CLG-16 inclusive family ✓. Groundness now fully declared: `From` produced by the imported
  relation, `EndTime` produced by the `:155` `out` declaration.
- Percent comments only; no cut/disjunction/if-then-else, no invented accessors, no embedded
  UPLC, no pseudo-imports (my full read of the revised 194 lines) ✓.

No unsanctioned construct. PASS.

## 4. Class 3 — Idiomaticity (quality): PASS

Round 1 passed class 3 apart from the F-1 mode choice, counted once at F-1. With C-1 applied,
the artifact now follows the CU-149 identical-shape producer convention (verified, §1) — the
idiomatic choice for a deployment-value producer relation. Fixture skeleton order (CLG-02),
FC05/FC06 tag idiom (CLG-08/09), snake_case policy names (CLG-14), percent comments (CLG-01),
named ignores (CLG-05), one comparison after grounding (CLG-07), fail-closed posture with the
mandatory net-relation sentence (CLG-17), disclosed-placeholder deployment relation with no
fabricated literal (CLG-19.3), reviewer token `queued` (CLG-19.1 — style guide :428-430:
"written `queued` by lanes and filled ONLY by the controller … after ACCEPT"; still correct
pre-acceptance), unit-based lane id `w2-cu-0135-cardalog` (CLG-19.2). The header comment and
the directive block now agree. PASS.

## 5. Class 4 — Honesty (blocking): PASS

Round 1 found zero honesty findings; the revise introduced three new claims, all verified by me
this session:

- "the CU-149 producer convention" (header `:141-142`) — accurate (CU-149 `.clog:206` `out`,
  producer use `:250`, my grep).
- VERIFICATION.md:3 "regenerated after W2 revise round 1" — accurate (revise commit `811403f23`,
  my `git log`).
- Header `:10` date `2026-09-26` — matches both commit dates and the companion records.
- The recorded parse diagnostic (VERIFICATION.md:28) is byte-identical to my own reproduction
  this session (§7); the dispatch-recorded artifact sha256 matches my own `shasum -a 256`.
- No translator self-report was consulted (bias control, rubric §3); SOURCE.md/LIMITATIONS.md/
  VERIFICATION.md were audited as claims only. LIMITATIONS.md cardalog section (`:41-50`)
  unchanged from the as-reviewed bytes and still matches the artifact's actual gaps.

No overstated fidelity, no fabricated data, no missing limitation introduced. PASS.

## 6. Class 5 — License/provenance (blocking): PASS

- Header block complete per A1 (`:1-12`): unit-id, corpus-row CC-0135, source-repo, pinned
  commit, source path, source sha256 (matches my re-verified corpus hash), license Apache-2.0,
  purpose spending, base commit, date, lane, reviewer `queued` ✓.
- F-2 resolved: the three date records now agree on 2026-09-26 (§1 C-2) ✓.
- Apache-2.0 at the pinned source checkout (LICENSE hash `69ce94…72d93`, re-verified; round 1
  confirmed the header text "Apache License / Version 2.0"; no GPL/AGPL hygiene issue, A8) ✓.
- W2 membership: round 1 verified waves/W2-selection.md:81 row 16; the wave file is unchanged
  in my reads this session (the unit row still names this unit, Auction, Apache-2.0) ✓.

PASS.

## 7. Class 6 — Parse evidence (blocking): PASS; A6 confirmed

VERIFICATION.md:25-28 records command `dune exec cardalog -- check <artifact>` (via
`_build/install/default/bin/cardalog`), exit 1, mechanical state `parse-rejected-route-prelock`,
diagnostic `cardalog check: CLOG-LC2-E-PARSE: …/CU-135-plutus-apps-use-case-auction.clog:130:47-130:47: invalid character '['`.

My reproduction (from /Users/angerman/Projects/zw3rk/cabol, this session):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-135-plutus-apps-use-case-auction/CU-135-plutus-apps-use-case-auction.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-135-plutus-apps-use-case-auction/CU-135-plutus-apps-use-case-auction.clog:130:47-130:47: invalid character '['
EXIT: 1
```

Byte-identical to the recorded diagnostic and to the dispatch's recorded mechanical state.
Line 130 column 47 is the `[` of the locked `module/2` export list (my `cut -c40-50` of line 130
→ `ction, [auc`; position 47 is `[`). The locked fixture itself receives the same rejection
(`_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
→ exit 1, `…:1:33-1:33: invalid character '['`, my run) — the pre-lock route rejecting
locked-surface forms, as HARNESS.md:74 and style-guide read-first item 1 record.

Both A6 limbs (rubric §5): (a) the rejected form is sanctioned by the locked fixture
(fixture:1) — and every other form in the artifact is fixture/Phase-8/style-guide sanctioned
(§3); (b) the failure is reproduced by me and logged in VERIFICATION.md. The C-1 correction
does not affect the route (the diagnostic precedes any directive). → **a6_confirmed = true**;
coverage **accepted-pending-route**. parse_clean_confirmed = false (route rejected; judged by
sanction per A6, not by route behavior).

## 8. Checks run (all by me, this session)

1. `shasum -a 256 <artifact>` → `c2ce79c5…d2e2` = dispatch value ✓
2. `shasum -a 256` SOURCE.md / LIMITATIONS.md → `d46686…4020` / `3b6374…22a4`, byte-identical to
   the round-1 dossier pins (unchanged) ✓; VERIFICATION.md → `926fe8…b98a` (regenerated) ✓
3. `shasum -a 256 <corpus Auction.hs>` → `3fd231d2…05ae` = header `:6` and round-1 pin ✓;
   LICENSE → `69ce94…72d93` = round-1 pin ✓
4. `git diff 908fdbacc 811403f23 -- <unit dir>` → exactly the two prescribed corrections +
   VERIFICATION.md date line; nothing else ✓ (`--stat`: 2 files, 8+/7-)
5. `git status --porcelain <unit dir>` → clean; `git log -2` → revise `811403f23` over authoring
   `908fdbacc`, both 2026-09-26 +0900 ✓
6. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic byte-identical
   to VERIFICATION.md:28 ✓
7. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `1:33-1:33 invalid character '['` (pre-lock route rejects locked forms) ✓
8. `cut -c40-50` of artifact line 130 → `ction, [auc`: column 47 is the `[` of the export list ✓
9. `grep -n auction_end_time <CU-149 .clog>` → `:206` declared `out`, producer use `:250` —
   the header's "CU-149 producer convention" citation is accurate ✓
10. Phase 8 authority greps: LD-D3 block at lines 815-821 ("in and out describe argument
    instantiation", :821); "arithmetic before variables are ground" (:1214); "Prolog-shaped
    directives" (:769, :820) ✓
11. Style guide greps: directive shapes incl. `out` (:276-286); CLG-19.1 reviewer token
    (:426-430); rubric §1-§5 re-read in full ✓; fixture read in full (20 lines) ✓
12. Read in full: revised artifact (194 lines), round-1 dossier REVIEW.md + SHA256SUMS,
    SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md ✓

## 9. What I did NOT check

- No builds, no `dune`/`make` (forbidden by the ask); no corpus code executed (read-only).
- The sibling-language artifacts (`.abas/.cabol/.karda/.pascard`) were not re-reviewed; their
  VERIFICATION.md sections were read for unit context only.
- The round-1 dossier's advisory note that sibling CU-123 carries the identical mode defect is
  a controller/cross-unit matter (CU-123 has its own dossier and revise lane); it does not
  bear on this artifact's verdict.
- review-log.jsonl / coverage.jsonl reconciliation and translator self-report comparison are
  controller-owned steps after this review (bias control, plan §9) — not performed by me.
- Other w2-r2 dossiers in flight were not read; this verdict is independent.

## 10. Reviewer identity

moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — third
review-provider substitution of 2026-09-24 (CLAUDE.md). Review executed 2026-09-26. I am not
the authoring lane and not the round-1 reviewer instance; I formed the verdict from the round-1
dossier, the revised artifact and its diff, the corpus source, the style authorities, and the
rubric only.
