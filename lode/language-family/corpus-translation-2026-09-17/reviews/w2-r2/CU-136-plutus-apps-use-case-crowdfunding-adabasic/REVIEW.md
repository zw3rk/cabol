# VERDICT: ACCEPT — CU-136-plutus-apps-use-case-crowdfunding × adabasic (W2 RE-REVIEW round 2 of max 2, FINAL)

- reviewer: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review executed
  2026-09-26 (host clock). This is the second and final review round for this cell (campaign plan
  L-5: revise round 1 of ≤2 was applied; no third round exists).
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — my
  `git merge-base --is-ancestor 2c2700dcc… HEAD` → ancestor=yes; HEAD is
  `811403f2302c007aac0c33f40d6bf8dfb0af1e23` ("corpus-idiomatic: W2 revise round 1 (L-5) — 39
  artifacts corrected per Kimi reviewer dossiers, gates re-run", my `git log -1`), branch
  `integration/corpus-idiomatic-translation-20260917`.
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.abas`
  sha256 `690c0974d9db1a3ba0fd9cf4c66eaaece5527dfd0102cf2a37f58e20ef49e5e0` — **verified by my own
  `shasum -a 256` this session; equals the dispatch value.**
- round-1 reviewed bytes pinned and diffed: the artifact blob at authoring commit `908fdbacc`
  hashes (my `git show 908fdbacc:<path> | shasum -a 256`) to
  `29d660bae1ffc0f00488ea783a181586941d0855a1dfe062a2e961f40cd8ef6f` — exactly the sha the round-1
  dossier (w2-r1, my full read) recorded as reviewed. The `git diff 908fdbacc..HEAD` for this file
  is therefore the complete, authoritative record of what the revise lane changed.
- source of record:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Crowdfunding.hs`
  sha256 `1854906d9c1e4fcf56db7381d0f03e6b7eadde998ee3e9dfe475d525092f2e45` — re-verified by my own
  `shasum -a 256` this session; equals the artifact header (:6) and SOURCE.md:9. Regions re-read:
  :83-101 (Campaign record, makeLift, CampaignAction), :124-160 (collectionRange/refundRange/
  validRefund/validCollection), :170-175 (mkValidator dispatch), :222 (refund tx builder).
- verdict: **ACCEPT** — the single round-1 blocking finding (F-1, class 1: two provenance-comment
  phrases mislabeled the source's collection window closed-closed) is corrected exactly as
  prescribed in both places, the optional LIMITATIONS polish was applied, nothing else in the
  artifact was touched, and all six rubric classes re-score PASS on the revised bytes. Coverage
  recorded **accepted-pending-route** (`parse-rejected-route-prelock`, reproduced and logged — §6).
- a6_confirmed: **true** — both limbs re-verified on the revised bytes: (a) every locked-surface
  form the artifact uses is fixture/Phase-8/style-guide sanctioned (§2); the rejected form is the
  fixture's own `TARGET PlutusV3`; (b) the route failure is reproduced by me byte-identical to the
  regenerated VERIFICATION.md:14 (§6).

Bias control honored: no translator self-report was sought, received, or reconstructed;
SOURCE.md/LIMITATIONS.md/VERIFICATION.md were audited as controller-assembled claims and every
testable claim was checked against the pinned source or my own runs. Write-set law honored: my only
writes are this REVIEW.md and SHA256SUMS inside this dossier directory (created with `mkdir -p`;
it did not exist before this session). No campaign ledger, no `src/`, `test/`, `Makefile`,
`examples/` file, no migration dossier was created, modified or staged; the artifact was not
modified; no corpus code executed (read and hashed only); git read-only (`log`, `show`, `diff`,
`merge-base`); no `dune build`/`make` (the pre-existing `_build/install/default/bin/adabasic`
binary was invoked for the prescribed parse gate only, and it emitted exactly the logged
diagnostic — no stale-executable condition arose).

## 1. Round-1 correction verification (the gating question of this round)

Round-1 prescribed exactly one blocking correction, C-1 (F-1, class 1, two comment phrases), plus
one optional polish. Verified against the authoritative `git diff 908fdbacc..HEAD` (the whole of
what the revise lane changed — two comment hunks, nothing else):

| # | Prescribed (w2-r1 §8) | Applied (revised bytes) | Result |
|---|---|---|---|
| C-1a | Replace "the lower fence of the closed interval [campaignDeadline, campaignCollectionDeadline] (:124-127,158)" with "the lower fence of the half-open interval [campaignDeadline, campaignCollectionDeadline) (:124-127,158; ValidityInterval.interval is inclusive-lower / exclusive-upper — ValidityInterval.hs:57-60,68-70,106-110)" | .abas:48-51 now reads: "the lower fence of the half-open interval [campaignDeadline, campaignCollectionDeadline) (:124-127,158; ValidityInterval.interval is inclusive-lower / exclusive-upper -- ValidityInterval.hs:57-60, 68-70,106-110)" | **APPLIED, exact in substance.** The only deviation is `--` for the prescription's em-dash `—`; my byte sweep (`LC_ALL=C grep '[^ -~]'` → NONE) confirms the artifact is ASCII-only throughout (its pre-existing convention, e.g. :30-31, :55), so `--` is the artifact's own faithful rendering, not a weakening. |
| C-1b | Replace "Lower fence of the closed [deadline, collectionDeadline] window (:124-127,158)" with "Lower fence of the [deadline, collectionDeadline) window (:124-127,158; upper bound exclusive per ValidityInterval.hs:68-70,106-110)" | .abas:109-112 now reads: "Lower fence of the [deadline, collectionDeadline) window (:124-127,158; upper bound exclusive per ValidityInterval.hs:68-70,106-110); the upper fence is inexpressible (see the provenance notes)." | **APPLIED exactly** (the pre-existing trailing clause about the inexpressible upper fence correctly retained). |
| Polish (optional) | LIMITATIONS.md:9 may add "(exclusive per ValidityInterval.hs:68-70)" | LIMITATIONS.md:9 now begins "Collect upper fence inexpressible (exclusive per ValidityInterval.hs:68-70): …" | **APPLIED.** |
| Everything else stands as-is | `' reviewer: queued` retained (ABA-24(1): revise lanes never self-fill); `' date:`/`' lane:` tokens not hand-edited (O-1/O-2 controller-owned) | Header :1-12 byte-identical to round-1 bytes (diff shows no header hunk); :12 still `' reviewer: queued`; :10/:11 tokens untouched | **CONFORMING.** |

Truth of the corrected text, re-derived by me against the pinned source (not credited from round
1): ValidityInterval.hs (sha `6e95be23…` re-verified) field docs at :57-58 — "Inclusive lower bound
or negative infinity" / "**Exclusive** upper bound or positive infinity"; the `interval` doc at
:67-70 — "`interval a b` includes all values that are greater than or equal to `a` and smaller than
`b`. In math. notation: **[a,b)**"; on-chain conversion `toUpperBound (Just v) = UpperBound (Finite
v) False` (:106) consumed by `toPlutusInterval` (:109-110), which Crowdfunding.hs:158 applies to
`collectionRange` (:124-127). So the collection window is `[campaignDeadline,
campaignCollectionDeadline)` — inclusive lower, exclusive upper — exactly as the revised artifact
now states in both places. The round-1 record-vs-source contradiction is gone; the artifact's A2
traceability record now matches the pinned bytes. (Citation granularity note: the artifact's
"ValidityInterval.hs:57-60, 68-70,106-110" spans cover the field-doc lines, the `[a,b)` doc line
:68 plus the definition, and `toUpperBound`/`toPlutusInterval`; this matches the round-1
prescription verbatim and is accurate.)

## 2. Class 2 — surface legality: PASS (re-verified on revised bytes)

The diff touched comments only; I nonetheless re-checked the full form inventory of the revised
artifact (read in full, 121 lines) against the locked fixture (my read; sha re-verified
`964b9604…`, reproduced verbatim in sections/adabasic.md:37-53, sha re-verified `a7f5bde4…`) and
the style rules:

- :83/:121 `CONTRACT FamilyPlutusAppsCrowdfunding` … `END CONTRACT` — fixture:1,15; ABA-01/ABA-17.
- :84 `TARGET PlutusV3` (undotted) — fixture:2; ABA-03 DO. The pre-lock route's rejection of this
  sanctioned spelling is the A5/A6 situation (§6), not a defect.
- :85 `USES CampaignV1` (one module per line) — fixture:3; ABA-03; datum-module stand-in disclosed
  in the schema note (:74-81) per ABA-20 (no schema products resolve at base; ABA-24(3) pattern).
- :87-88 `VALIDATOR Crowdfunding` + indented `SPENDING CONTEXT Ctx` — fixture:5-6; ABA-04; only
  SPENDING is sanctioned (LD-A3); purpose preserved (A9: source is a single-purpose spending
  validator, Crowdfunding.hs:170-175 my read).
- :92 `DIM CampaignDatum AS Campaign = Ctx.Datum` — fixture:7; ABA-07.
- :94-119 `SELECT CASE REDEEMER` / `CASE Refund` / `CASE Collect` / `CASE ELSE` / `END SELECT` —
  LD-A4 supplemental form reproduced verbatim in sections/adabasic.md:190-199 (my read); ABA-12 DO;
  explicit totality — faithful to the source's two-constructor untyped redeemer decode
  (Crowdfunding.hs:99,101,137-144).
- :99, :108 `REQUIRE <field> IN Ctx.Signers` — fixture:10; ABA-15.
- :103, :113 `REQUIRE Ctx.ValidityStart >= <datum field>` — fixture:11; ABA-14.
- :104 `ACCEPT` — fixture:13; ABA-05.
- :114, :118 `REJECT "collection cannot be verified"` / `REJECT "unsupported redeemer"` — ABA-06;
  LD-A4 supplemental `REJECT "refund is unavailable"`; ABA-22's CU-017 "… cannot be verified" idiom.
- :120-121 `END VALIDATOR` / `END CONTRACT` — fixture:14-15.

Negative sweeps (my runs this session): foreign-comment-syntax grep — one hit, the `{` at :21
inside an apostrophe comment quoting the source's `Campaign {…}` record (benign, same as round 1);
no `*>`/`REM`/`(*…*)`/`%`/`//`; no tabs (`awk '/\t/'` → none); no trailing whitespace (`grep -nE '
$'` → NONE); ASCII-only (`LC_ALL=C grep '[^ -~]'` → NONE); no `WITH`/`TRANSACTION_*`/`MATCH`/`WHEN
`/`CONST `/`TYPE ` constructs (`grep -nE` → NONE); indentation measured by awk: body 4, case arms 8,
statements 12 — matches fixture layout; one statement per line. No embedded UPLC (A7); no
pseudo-imports.

## 3. Class 1 — fidelity: PASS (F-1 closed; full re-score)

F-1 is closed per §1. Re-scoring the whole class on the revised bytes with my own source re-reads:

- **Refund arm** (source `validRefund` :146-152; my read): contributor-signature leg
  (`REQUIRE CampaignDatum.Contributor IN Ctx.Signers`, .abas:99) + `Interval.from
  collectionDeadline` containment as the inclusive `>=` family on `Ctx.ValidityStart` (.abas:103)
  then `ACCEPT` — complete and decision-exact; grounded in ValidityInterval.hs:73-76 ("`from a` …
  [a,+∞]") and closed `toLowerBound (Just v) = LowerBound (Finite v) True` (:100-101), both in my
  re-read region; the disclosed 1 ms open-lower-bound band (.abas:66-72; LIMITATIONS.md:12) is the
  only divergence and is honestly recorded; the source's own refund builder emits the closed bound
  (:222 `mustValidateInTimeRange (refundRange cmp)`, my read), so the band is ledger-inert.
- **Collect arm** (source `validCollection` :154-160; my read): expressible legs kept (owner
  signature .abas:108 ← :160; lower fence .abas:113 ← the `[a,b)` window's inclusive lower bound),
  inexpressible upper fence (validity upper bound has no locked spelling — ABA-20 table "Full
  validity interval access … Gap"; LD-A3 names it without spelling) recorded at .abas:51-58,109-112
  and LIMITATIONS.md:9, arm fails closed per ABA-22 rung (b) with the correct rationale (without
  the upper fence an owner could collect inside the refund window) and a true net-relation
  statement (strictly stronger on this arm; overall neither weaker nor stronger — .abas:66-72;
  LIMITATIONS.md:12).
- **Parameter relocation** (`Campaign` lifted :93, applied as validator parameter :139-142; part of
  the script address per the source's own comment region) → decoded datum record: ABA-24(3)
  campaign default, disclosed with a correct trust-model analysis (.abas:21-35; LIMITATIONS.md:10)
  — the only accepting arm requires the declared contributor's own signature and collect fails
  closed, so the relocation cannot reach another party's funds.
- **Redeemer totality / datum decode:** `CASE ELSE → REJECT "unsupported redeemer"` matches the
  source's untyped two-constructor decode (:99,101,136-144); `DIM … = Ctx.Datum` rejects
  missing/malformed datum up front (LD-A3).
- **Off-chain legs** (contribute :203-230, scheduleCollection :235-254, theCampaign :192-197,
  traces :258-279) correctly excluded and recorded (.abas:60-64; LIMITATIONS.md:13).
- Every source line citation I re-checked (:83-93, :99, :124-127, :130-132, :137, :146-152,
  :154-160, :170-175, :222) is accurate against the sha-verified source.

No policy-bearing element is missing, altered, or inverted without a limitations entry.

## 4. Class 4 — honesty: PASS

- The two corrected phrases are now TRUE against the pinned bytes (§1 derivation); the optional
  LIMITATIONS polish is true for the same reason.
- VERIFICATION.md (regenerated 2026-09-26, sha `08569fd7…`) records exit 1 /
  `parse-rejected-route-prelock` / diagnostic at :84:1 — **reproduced by me byte-identically** (§6).
  The diagnostic moved from round-1's :82:1 to :84:1 solely because the C-1 corrections added two
  comment lines above the TARGET line; the regeneration is genuine, not fabricated.
- Net-relation claims (.abas:66-72; LIMITATIONS.md:12) restated and true per §3.
- No overstated fidelity, no missing limitation, no fake verification data. LIMITATIONS.md adabasic
  section (:9-16) remains complete: upper-fence gap (now with the exclusivity pin), relocation
  disclosure, datum flattening + module naming, 1 ms band, off-chain exclusion, route-not-run
  disclosure, and the lane-uncertainties paragraph flagging both judgment calls — consistent with
  the reviewed bytes.

## 5. Class 5 — license/provenance: PASS

Header (:1-12, unchanged from round-1 bytes per the diff): unit-id ✓, corpus-row CC-0136 ✓,
source-repo ✓, source-commit = pin ✓, source-path ✓, source-sha256 = my hash ✓, license
Apache-2.0 ✓ (corpus LICENSE head read by me: "Apache License / Version 2.0"; sha `69ce9460…`
re-verified; permissive, no A8 issue), purpose spending ✓, base-commit = pin, ancestor-verified by
me ✓, reviewer `queued` ✓ (correct per ABA-24(1) — the controller fills it at acceptance, never
the lane). Round-1's two controller-owned wave-systemic observations (O-1 date token
2026-09-24 uniform across the wave; O-2 zero-padded lane token vs the coverage.jsonl machine key)
are unchanged by the revise — as instructed by round-1 §8 — and remain controller-reconciliation
items, not scored defects (the campaign's final-accepted corpus tolerates the equivalent offsets,
e.g. CU-001, per the round-1 dossier's sweep, which I have no new evidence to contradict).

## 6. Class 6 — parse evidence: PASS; A6 both limbs → a6_confirmed = true

- VERIFICATION.md adabasic entry (:11-14, regenerated 2026-09-26): command
  `dune exec adabasic -- parse <artifact>` (executed via `_build/install/default/bin/adabasic`),
  exit 1, state `parse-rejected-route-prelock`, diagnostic `…abas:84:1: [ABAS-E2101] TARGET
  requires a dotted target name`.
- My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.abas`
  → **exit 1**, single diagnostic line:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.abas:84:1: [ABAS-E2101] TARGET requires a dotted target name`
  — byte-identical to VERIFICATION.md:14 and to the dispatch's recorded mechanical state.
- Route-register confirmation: the same binary rejects the **locked fixture itself** —
  `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` →
  exit 1, `…/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`
  (my run). The artifact's failure at :84 (its `TARGET PlutusV3` line) is the pre-lock route
  rejecting the fixture's own sanctioned spelling — evidence, not a defect (rubric §5; ABA-19;
  sections/adabasic.md:29-33). The artifact must not be weakened to satisfy the route.
- A6: (a) the rejected form is the fixture's own `TARGET PlutusV3` and every other form is
  sanctioned (§2); (b) the failure is reproduced by me and logged. → **a6_confirmed = true**.
  parse_clean_confirmed = **false** (exit is 1; coverage is accepted-pending-route, not
  parsed-clean).

## 7. Class 3 — idiomaticity: PASS

Unchanged in shape from the round-1 PASS and re-confirmed on the revised bytes: ABA-17 naming
(`CONTRACT FamilyPlutusAppsCrowdfunding`, same `FamilyPlutusApps<Phrase>` shape as the accepted
CU-154 precedent), PascalCase validator/local/fields, short `Ctx`, UPPERCASE keywords, measured
4/8/12 indentation (my awk run), one statement per line, sign-first gate order with the
acceptance-neutral note (.abas:96-98), per-condition REQUIRE with rationale comments (ABA-10),
explicit CASE ELSE totality (ABA-12/LD-A4), the "… cannot be verified" REJECT idiom (ABA-22's
CU-017 register), REQUIREs-then-REJECT on the fail-closed arm with the spelling choice honestly
flagged (LIMITATIONS.md:16). The two corrected comment blocks keep the same house register and
line discipline (apostrophe comments, ≤ ~64-column wraps, ASCII-only). No DON'T from
ABA-01..ABA-24 observed.

## 8. Verdict

All round-1 corrections are applied exactly (substance-exact for C-1a given the artifact's
ASCII-only convention; verbatim for C-1b; optional polish applied), nothing else was touched, and
all six classes pass on the revised bytes. **ACCEPT** — coverage **accepted-pending-route**
(a6_confirmed; the pre-lock route rejects the fixture's own TARGET spelling). This is the final
round; no further revise round exists for this cell.

## 9. Checks run / not run

Run this session (commands and outputs as cited above): `shasum -a 256` on the revised artifact,
SOURCE.md, LIMITATIONS.md, VERIFICATION.md, Crowdfunding.hs, ValidityInterval.hs, the corpus
LICENSE, the locked fixture, sections/adabasic.md, REVIEW-RUBRIC.md, PHASE8-DESIGN-ACTIONS.html,
and the round-1 REVIEW.md (all in SHA256SUMS); `git show 908fdbacc:<artifact> | shasum -a 256`
(round-1 bytes pinned to `29d660ba…`); `git diff 908fdbacc..HEAD -- <artifact>` (the complete
revise delta — two comment hunks); `git log --oneline -- <artifact>`; `git merge-base
--is-ancestor`; `git log -1 --format`; `_build/install/default/bin/adabasic parse` on the revised
artifact (exit 1, diagnostic quoted in §6) and on the locked fixture (exit 1, same diagnostic at
:2:1); foreign-comment-syntax grep; tab check (`awk '/\t/'`); trailing-whitespace grep; ASCII-only
check (`LC_ALL=C grep '[^ -~]'`); banned-construct grep (`WITH /TRANSACTION_/MATCH/WHEN /CONST
/TYPE `); indentation measurement (`awk` on body lines); full reads of the revised artifact (121
lines), round-1 dossier, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md,
sections/adabasic.md (413 lines), the locked fixture; region re-reads of Crowdfunding.hs (:83-101,
:124-160, :170-175, :222) and ValidityInterval.hs (:55-110); Phase 8 authority spot extraction
(SELECT CASE/ValidityStart/Signers/REJECT keyword regions of my own text extraction of
PHASE8-DESIGN-ACTIONS.html, sha re-verified `454ed2ab…`).

Not run / not checked: no `dune build`, no `make` (forbidden; the pre-existing install binary was
used and emitted exactly the logged diagnostic); no corpus code executed (read and hashed only);
the sibling `.cabol/.clog/.karda/.pascard` artifacts and their gate entries not reviewed (outside
this ask; their VERIFICATION.md sections read only as part of the unit docs); the plutus
`Interval.contains` bound ordering not re-derived from the vendored plutus repo (the closure facts
come from the pinned plutus-apps ValidityInterval.hs's own doc comments and conversion functions,
which suffice; the round-1 refund-band derivation was credited only after I re-verified its
closure premises in that file); coverage.jsonl not re-read this round (round-1's ledger reads
stand; nothing in this round's scope contradicts them); the translator's self-report never sought
(bias control).

## 10. Reviewer identity

moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max; review provider
per the user's 2026-09-24 third substitution (CLAUDE.md); session executed 2026-09-26; campaign
base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 RE-REVIEW round 2 of max 2 (campaign plan L-5,
final round). Reviewer is not the author and not the round-1 reviewer instance (independent spawn;
author lane `w2-cu-0136-adabasic` per artifact header). Dossier:
`lode/language-family/corpus-translation-2026-09-17/reviews/w2-r2/CU-136-plutus-apps-use-case-crowdfunding-adabasic/`
(this file + SHA256SUMS).
