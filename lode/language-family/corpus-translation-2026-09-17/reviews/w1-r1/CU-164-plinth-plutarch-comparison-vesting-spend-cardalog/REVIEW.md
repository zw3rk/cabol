# Senior review — CU-164-plinth-plutarch-comparison-vesting-spend × CardaLog (W1 round 1, T-14/T-21)

**VERDICT: REVISE** — **a6_confirmed: true**. The artifact's policy translation is
faithful, its locked-surface forms are all authority-sanctioned, its honesty record
survives full audit, and I reproduced its parse rejection byte-identically; on
correction of the five findings below (all mechanical, one pass, §8) it should be
recorded **`accepted-pending-route`** (rubric §5; plan A6). REVISE is forced by
class-2 and class-5 findings (rubric §2: ACCEPT requires zero findings in all six
classes): the header misattributes the pinned source's DSL ("Plinth" — it is the
**Plutarch** validator; the Plinth twin is a different file), the header lane id and
date contradict the campaign ledger and the unit's own controller records, the
CLG-12 directive-form note is missing from LIMITATIONS.md, and the selection-mandated
Plinth-twin variant record is absent. No class-4 (honesty) trigger: nothing is
fabricated, overstated, or concealed — the errors run against the artifact's own
interest and every substantive claim I could test checked out.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.clog` — 133 lines (`wc -l`), sha256 `33701712f052df9669c5ff64ee91cdebd79e02fc4e17c7a1945af501aa270821` (my own `shasum -a 256` run, §9 check 1) = the hash the review ask names = the hash in `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`.
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` in the same directory, all read in full; every testable claim re-verified against primary evidence (§5, §9).
- **Corpus source of record:** row CC-0164, `seungheonoh/plinth-plutarch-comparison` @ `e21532661107f5d4feb380f9b1dcdf3ddb3b023f`, `src/Vesting/Contracts/Vesting.hs` (251 lines, read in full), sha256 `ed3a77b01cdc1d070c19835a06b3c4b2c4b024f0f4e36b9048bc0a524df038f5` — **verified by my own `shasum -a 256` run** (§9 check 1), equal to the ask's expected value, `units.jsonl`, `catalogue-map.jsonl`, the artifact header, and `SOURCE.md`. Sibling type file `src/Vesting/Types/VestingState.hs` (79 lines, read in full; sha256 `9d1a79aad655becb80876f45f77982226974267664a8ef50a60c16752d15ec59`, my run — matches the "9d1a79aa…" the cabol LIMITATIONS section cites). Corpus read and hashed only, never executed.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context. Ask-given review date: 2026-09-22; workstation clock at review time: 2026-09-23 20:24 +0900 (`date` run, §9) — both disclosed as given/observed.
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (matches artifact `base-commit:` header line 9 and `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json:campaign_base_commit`, my read).
- W1 review round 1 (campaign plan T-14/T-21). Reviewer is not the author (plan I-6/L-5). The translator's self-report was not requested, not reconstructed, and not seen (plan §9 bias control); `SOURCE.md`/`LIMITATIONS.md` were treated as controller-assembled claims under audit, credited only where independently re-verified.
- Writes confined to this dossier directory (`REVIEW.md`, `SHA256SUMS`). No campaign ledger, `src/`, `test/`, `examples/`, `Makefile`, migration dossier, or corpus file was modified. No build was run (`dune build`/`make` untouched); the only executable invoked was the pre-existing `_build/install/default/bin/cardalog` route binary named by the ask.

## 1. Authorities used (all read/extracted this session)

| Authority | Verification |
|---|---|
| Locked fixture `test/family/locked_fc01/family_vesting_claim.clog` | read in full (20 lines); sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` recomputed by me = `manifest.json` cardalog entry = `campaign.lock.json:locked_fixture_digests/family_vesting_claim.clog` = the style guide's cited digest |
| Style guide `lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md` (CLG-01…CLG-19) | read in full |
| Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` (my run) = `manifest.json:authority_sha256`; read via text extraction: LD-D1 (schema-checked head; "Head mismatch is ordinary clause failure"; "a solution accepts; no solution rejects"; named-ignore semantics "None of these forms bypasses validation of its enclosing schema"), LD-D2 (traversal bounds; "Unknown, duplicate, unused, or contradictory bounds are located errors"), LD-D3 (Prolog-shaped directives; `tx_info`/`payment_key_hash` type atoms; `det/semidet/multi/nondet`; exported entry needs no local repetition), LD-D4 (typed `pkh/1`), the CardaLog LOCKED fixture commentary, FC01 typed-boundary table |
| FC00–FC07 canonical `.clog` examples | arithmetic/form census run across all of `examples/family/contracts/FC0*/cardalog/*.clog` (§9 check 6); FC01 `claim.clog:8`, FC03 `port.clog:13`, FC05 `claim.clog:2-5`, FC05 `dispatch.clog`, FC06 `refund.clog` forms read via the style guide's quoted lines and direct greps |
| Route evidence `lode/language-family/corpus-translation-2026-09-17/HARNESS.md` | read: cardalog route = `check` (`dune exec cardalog -- check <file>`, table line 25); "Baseline route evidence (2026-09-22, base commit)": cardalog `check` exit 1, `CLOG-LC2-E-PARSE ... 1:33 invalid character '['` on the locked fixture (lines 64-77) |
| Rubric `REVIEW-RUBRIC.md` (six classes, verdict rules, §5 A6 caveat) | read in full |
| `WORK-ORDER-TEMPLATE.md` §7 (header contract: twelve keys, exact order, consecutive; "The lane always writes the literal `reviewer: queued`"), §8 non-goal 1 (no parsers/builds in lane) | read |
| Ledgers/records (read-only): `units.jsonl`, `catalogue-map.jsonl`, `coverage.jsonl`, `campaign.lock.json`, `STATUS.md` item 2, `waves/W1-selection.md` row 12, `reviews/pilot-t17/REVIEW.md` §8 (S-7/S-9) | CU-164/CC-0164 rows read; W1 cardalog lane/date/reviewer census run (§9 checks 8-10) |
| Sibling artifacts cited by the header/LIMITATIONS: CU-041, CU-112, CU-017, CU-154, CU-204, CU-039 `.clog`/LIMITATIONS | read at the cited lines (§5 audit table) |

## 2. Class 1 — Fidelity (blocking): **PASS**

Full source→artifact trace (source lines from my own read of the pinned `Vesting.hs`;
artifact lines from my own read of the `.clog`; every header citation checked):

| Source construct (Vesting.hs / VestingState.hs) | Artifact counterpart | Status |
|---|---|---|
| Purpose: `PSpendingScript ownRef mDatum` + `PDJust datumRaw` (:168-177); `PDNothing -> perror` (:250); non-Spending `-> perror` (:251) | head `spending_script(_TxOutRef, just(vesting_datum(...)))` (.clog:128-130); mismatch = ordinary clause failure (header :40-44; CLG-03, LD-D1) | expressed ✓ |
| `PVestingDatum` 4 fields, source order beneficiary/startTimestamp/duration/amount (VestingState.hs:26-31, 51-56) | `vesting_datum(Beneficiary, _StartTimestamp, _Duration, _Amount)` (.clog:129-130), positions schema-checked even where ignored (header :88-90; LD-D1) | expressed ✓ (field order verified against VestingState.hs) |
| Redeemer `PRelease Integer` (VestingState.hs:42; decode :175-177, 209-210) | `_Redeemer` named ignore (.clog:127); decode gap recorded (LIMITATIONS cardalog bullet 2; CLG-09/CLG-15: no redeemer-pattern head attested) | recorded gap ✓ |
| Beneficiary signature `pmustBeSignedBy signatories beneficiary` (:198-199, helper :115-121) | `tx_signer(TxInfo, Beneficiary)` (.clog:132; CLG-06) + `traversal_bound(tx_signer/2, signatories_of(1))` (.clog:107, fixture-identical, bound used → no LD-D2 unused-bound error) | expressed ✓ |
| Own-input resolve + lovelace read `contractAmount` (:203-208, helpers :36-44, :52-64) | unexpressible; recorded (LIMITATIONS bullet 3: input resolution/value extraction unattested; `tx_output/2` outputs-only pre-lock — matches FC05 `claim.clog:5` Mercury-era spelling I saw) | recorded gap ✓ |
| `released = totalAmount - contractAmount` (:213); `releaseAmount = plinearVesting(...) - released` (:214-220) | unexpressible (subtract/multiply/divide unattested); recorded (LIMITATIONS bullet 4) | recorded gap ✓ |
| `plinearVesting` clamp/divide schedule (:143-153) | header :33-36 describes it exactly (0 before start; full after start+duration; truncating `div(amount*(t-start), duration)` between — matches :146-152 including strict `#<`/`#>` edges); not rendered; recorded | recorded gap ✓ |
| Ada identity `beneAdaOut == declaredAmount + beneAdaIn - fee` (:221-222, :241-246; folds :67-99; credential test :46-50; fee :212) | unexpressible; recorded (LIMITATIONS bullets 5-6) | recorded gaps ✓ |
| `checkContractOutput`: full release `declaredAmount == contractAmount` OR exactly one output at own address with datum `== datum` (:223-238, helpers :101-113, :131-137) | unexpressible; recorded (LIMITATIONS bullet 7); header :29-33 restates the branch correctly | recorded gap ✓ |
| `txEarliestTime = pgetEarliestTime validRange`, `_ -> 0` on non-finite bound (:123-129, :211) | no `tx_validity_start` goal added — correct: the source's only consumer of `txEarliestTime` is the gapped arithmetic (verified: :211 → :214-220 only); decision disclosed with both rejection-direction consequences (header :71-75, :83-86; LIMITATIONS bullets 8-9) | disclosed decision ✓ |
| Infra: `pfix` recursion, `plistLength`, `punsafeCoerce` casts (:28-30, :128, :136, :174, :177) | host plumbing, not policy; recorded (LIMITATIONS bullet 12; A7 — no host-language code in the artifact, verified) | recorded ✓ |
| Purpose never swapped (A9) | `purpose: spending` header :8 = source `PSpendingScript` (:169); catalogue row "Script purpose: Spending" | ✓ |

**Posture (CLG-17):** rung (b) fail-closed via `release_schedule_honoured/1` declared
with no defining clauses (.clog:113-115, 133). Justified per CLG-17's own trigger —
rung (a) (signature-only) would accept arbitrary beneficiary-signed drains of unvested
funds, precisely the "unverified state transition" the schedule legs exist to prevent
(header :66-70). The mechanism is sanctioned: LD-D1 "no solution rejects"; the
CU-017 reject-all model ("tag fact kept, no clause selects it", verified at
CU-017 `.clog:36-38,52,59,72`) and the CU-154 fail-closed carrier (verified at CU-154
`.clog:83-87,133-134,147-148`) are the same family pattern. **Net acceptance relation
stated in both places** as required by CLG-17: header :77-79 "stronger than the source
— every context is rejected, including every context the source accepts"; LIMITATIONS
bullet 1 "stronger than the source (every source-accepted spend rejected)". I verified
the relation is accurate: the empty carrier makes the sole clause unsatisfiable
(reject-all), and the source accepts a non-empty set (e.g. full-release signed spends;
pre-start zero-release continuations, which the header :79-86 honestly records as
source-accepted-but-rejected, along with the non-finite-bound class).
Subsumed-deviation classes recorded (LIMITATIONS bullets 9-10). No silent
simplification found; no policy-bearing literal, branch, operator, or transition
unaccounted for.

## 3. Class 2 — Surface legality (blocking): **PASS with one finding (F-4)**

Form-by-form against the locked fixture / Phase 8 / style guide (A3 judged by
sanction, not route behavior, per the ask):

| Form (.clog line) | Sanction |
|---|---|
| `%` percent comments only, provenance block first (:1-98) | CLG-01 ✓ (no `/* */`, `#`, or q-style comments anywhere — verified by read) |
| 12 header keys, exact order, consecutive (:1-12), `%` separator (:13) | WORK-ORDER-TEMPLATE §7 ✓; structure identical to accepted CU-041 `.clog:1-14` |
| `:- module(<unit-snake-id>, [vesting_release/1]).` wrapped over :100-101 | CLG-02 ✓; module name = unit slug snake_case, matching sibling convention (`cu041_…`, `cu154_…`, `cu204_vesting`, `cu112_…` — my grep); multi-line term is ordinary Prolog form; the `[` that the pre-lock route rejects is the fixture's own export-list spelling (fixture:1, same diagnostic class at 1:33 per HARNESS) |
| `:- use_module(cardano_plutus_v3).` / `:- use_module(vesting_datum_v1).` (:102-103) | fixture:2-3 verbatim ✓; unresolvable-at-base status recorded (LIMITATIONS bullet 11; CLG-15 table row) |
| `:- plutus(v3).`, `:- export_validator(vesting_release/1).`, `:- traversal_bound(tx_signer/2, signatories_of(1)).` (:105-107) | fixture:5-7 verbatim, order per CLG-02 ✓; bound is used (.clog:132) → no LD-D2 error |
| Nested schema head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(vesting_datum/4)))` (:124-131) | CLG-03/CLG-04, fixture:10-17 ✓; `vesting_datum/4` arity = the contract's 4-field datum in source order — per-contract-module convention verified in accepted CU-041 (`vesting_datum/3`, CU-041 `.clog:47-54,76`) and CU-204 (`vesting_datum/3`, CU-204 `.clog:57-61,110`); key-hash field typed as payment key hash by the datum schema — CU-041 `.clog:49-50` and CU-112 `.clog:32-34` carry the identical statement |
| Named ignores `_Redeemer`, `_TxOutRef`, `_StartTimestamp`, `_Duration`, `_Amount`; no name reused; policy-bearing `Beneficiary`/`TxInfo` bound | CLG-05, LD-D1 ✓ |
| Body: `tx_signer(TxInfo, Beneficiary), release_schedule_honoured(TxInfo).` (:132-133) | CLG-06 imported relation ✓; comma conjunction + final period ✓; no `->`, `;`, `!`, `once/1`, `findall/3`, `forall/2`, negation, or any CLG-15-excluded form (verified by full read) |
| `:- predicate/1`, `:- argument/4` (`tx_info`, `in`), `:- determinism/2` (`semidet`) (:113-115) | LD-D3-sanctioned supplemental forms; type atoms and shapes match LD-D3's examples exactly; `semidet` is within the LD-D4/LD-D3 vocabulary {det,semidet,multi,nondet} and is consistent with a zero-solution relation (artifact comment :111-112 discloses the reasoning). **Finding F-4:** CLG-12 conditions this use on a LIMITATIONS.md note ("authority-sanctioned supplemental forms, not fixture-attested") — absent here, while accepted CU-017 (LIMITATIONS :40), CU-019 (:55) and W1 CU-154 (:43) all carry it |
| No datum/redeemer inline schema declarations, no dossier-draft forms, no foreign-language spellings, no embedded UPLC/host code (A7) | verified by full read ✓ |

No invented syntax; no cross-language leakage. The route rejection stems from the
locked fixture's own `[`-export-list surface, not from any unsanctioned construct
(rubric §5 "never credit … unsanctioned construct" does not apply).

## 4. Class 3 — Idiomaticity (quality): **PASS, no findings**

Reads as the locked fixture extended by the accepted sibling idiom: fixture-verbatim
directive skeleton; one clause; policy-descriptive names (`vesting_release/1`,
`release_schedule_honoured/1` — CLG-14: names carry no semantics, entry via
`export_validator/1` only); uppercase meaningful variables; mapping-note header prose
in the CU-112/CU-154/CU-204 house style (source-line citations, posture paragraph,
net-relation paragraph); percent-only comments; no teaching atoms (CLG-10 n/a — the
policy has no deployment constants). Nothing requires a rewrite suggestion.

## 5. Class 4 — Honesty (blocking): **PASS, no REJECT trigger**

Audit of every testable claim in the header, SOURCE.md (cardalog-relevant parts), and
LIMITATIONS.md cardalog section — none credited as proof, each re-derived:

| Claim | My verification | Result |
|---|---|---|
| All ~20 source line citations (header :14-98; LIMITATIONS bullets) | checked one-by-one against my full read of `Vesting.hs`/`VestingState.hs` (§2 table) | all accurate |
| "the only arithmetic in any canonical or accepted cardalog artifact is CU-039's single infix +, CU-039 .clog:178" | own census: `find examples/family/contracts examples/corpus-idiomatic test/family -name '*.clog'` → strip `%`-comments → grep infix `[-+*/]` → exactly one hit: CU-039 `.clog:178 From > WaitTime + LockTime.` | substance **true**; wording nit: CU-039 is a *queued W1 sibling* (coverage.jsonl: "queued (W1 round 1)"), neither canonical nor accepted — see §7 O-1 |
| "CU-041/CU-204 sibling convention" for `vesting_datum_v1`/per-contract arity; "CU-041/CU-112/CU-204 type their key-hash bytes" as payment key hashes | CU-041 `.clog:47-54,76` (3-field `vesting_datum`, payment-key-hash typing statement :49-50), CU-204 `.clog:57-61,110`, CU-112 `.clog:32-34` | accurate (CU-204's excerpt states the module-name convention; the typing statement is explicit in CU-041/CU-112) |
| "CU-154 precedent" (rung (b), mapping-note), "CU-154 mapping-note precedent" (no added time gate) | CU-154 `.clog:63-77` (mapping note), `:83-87` (rung (b) fail-closed), `:133-134,147-148` (clauseless carrier) | substance accurate; CU-154 itself is queued W1 (§7 O-1) |
| "CU-017 precedent" reject-all posture | CU-017 `.clog:36-38,52,59,72`; CLG-17 cites the same cell | accurate |
| "tx_output/2 is outputs-only and pre-lock" | FC05 `claim.clog:5` `pred tx_output(payment_key_hash::out, integer::out) is nondet.` (Mercury pre-lock spelling) | accurate |
| "style guide read-first item 1, HARNESS.md baseline 2026-09-22" | style guide read-first item 1 (route rejects locked fixture; A6); HARNESS.md :4, :64-77 (baseline 2026-09-22, cardalog check exit 1 `invalid character '['`) | accurate |
| "per the work order this lane ran no builds, parsers, or compilers — the controller verifies" | WORK-ORDER-TEMPLATE §8 non-goal 1; HARNESS.md :5 ("lanes do not run builds, L-4"); VERIFICATION.md records controller-run gates | consistent |
| "datum schema modules are not yet resolvable products at the base commit" | CLG-15 table (product schema modules row); Phase 8 definition-of-done quoted therein | accurate |
| VERIFICATION.md cardalog block (command, exit 1, `parse-rejected-route-prelock`, diagnostic `...clog:101:11-101:11: invalid character '['`) | **reproduced byte-identically** (§6; §9 check 5); line 101 col 11 is the `[` of `[vesting_release/1]` — position consistent with the file | **not fake** |
| SOURCE.md cardalog section (artifact path, purpose spending, provenance verified by lane) | path/purpose verified; sha-chain verified (§2 header block) | accurate |
| LIMITATIONS completeness | every unexpressible leg of §2 has a bullet; both deviation classes recorded; net relation stated | no missing limitation found |

The false statements I did find (header "Plinth" label §6 F-5; header date §6 F-2) are
errors of provenance description that *understate* nothing and inflate nothing — they
are not fidelity overstatements, not fake verification data, and not concealed gaps.
Reviewer token not self-filled (CLG-19.1 honored in substance). Class 4 passes; the
errors are scored where they belong (class 5).

## 6. Class 5 — License/provenance (blocking): **FOUR FINDINGS (F-1, F-2, F-3, F-5)**

Verified correct: `corpus-row: CC-0164` ✓ (catalogue row read: "Plinth–Plutarch
comparison — Vesting / spending", category Vesting/timelock, purpose Spending);
`source-repo`/`source-commit`/`source-path`/`source-sha256` ✓ (all match the local
snapshot and my own hash run); `license: BSD-3-Clause` ✓ — pinned `plinth-plutarch-paper-code.cabal`
declares `license: BSD-3-Clause` (my grep; snapshot has no LICENSE file,
`.corpus-provenance.json:license_files: []`), and the §4 license-gate failure was
**promoted by recorded explicit user decision 2026-09-23** (`units.jsonl`/`catalogue-map.jsonl`
CC-0164 `reason` field: "PROMOTED 2026-09-23: explicit user license decision
(directive 'all' ...)") — A8 satisfied, no GPL/AGPL issue; `base-commit` ✓ =
campaign.lock.json; `purpose: spending` ✓ never swapped (A9); `unit-id` ✓ =
units.jsonl; reviewer field correctly *not* filled with a reviewer id (round 1 → `queued`
is correct per the ask and CLG-19.1).

**F-1 (lane field contradicts the ledger; CLG-19.2).** Artifact `.clog:11`
`% lane: w1-cc-0164-cardalog` vs `coverage.jsonl` CU-164/cardalog row
`"lane": "w1-cu-164-cardalog"` (my read). CLG-19.2: lane ids are unit-based,
matching coverage.jsonl; CC-row-based header ids are retired (pilot S-9). The W1
census shows the deviation is systematic (CU-154 `w1-cc-0154-cardalog`, CU-039
`w1-cc-0039-cardalog`; all five CU-164 language artifacts `w1-cc-0164-<lang>` — my
greps), i.e. template-drift origin, and `STATUS.md` item 2 already queues a batch
lane-id reconciliation "once at the wave integration gate". Per-artifact law still
scores the header as written: wrong lane id. Correction: `.clog:11` →
`% lane: w1-cu-164-cardalog` (or the controller's batch reconciliation, recorded
against this review).

**F-2 (date field contradicts every other record of the same event).** Artifact
`.clog:10` `% date: 2026-09-22` vs SOURCE.md :12 "Translation date: 2026-09-23",
VERIFICATION.md :3 "date: 2026-09-23 (W1 authoring gate)", coverage.jsonl
`"date": "2026-09-23"`, and the git timeline (my `git log`): license promotion
`e7d9a30f7` 2026-09-23 09:12 +0900 (unblocked this row), W1 selection `d22c4a3d6`
09:36 +0900, W1 authoring `6697c680e` 13:03 +0900 — the unit did not exist on
2026-09-22 on the workstation clock (+0900), and pilot cells' `2026-09-22` headers
were correct for the pilot authoring commit `be17e1b92` 2026-09-22 23:17 +0900,
which is where the value evidently drifted from. (Disclosure: my own ask-given
identity date is likewise 2026-09-22 while the clock reads 2026-09-23 — the
script-side date is itself lagging; the artifact header should match the unit's
translation record.) Correction: `.clog:10` → `% date: 2026-09-23`.

**F-3 (reviewer field not the template literal; minor, wave-wide).** Artifact
`.clog:12` `% reviewer: queued (a senior review is pending; you never self-accept)`
vs WORK-ORDER-TEMPLATE §7: "The lane always writes the literal `reviewer: queued`."
Substance preserved — no reviewer id self-filled, field begins `queued` (CLG-19.1,
A11/A12 honored). Same annotation appears in CU-117/CU-204/CU-207/CU-211 headers;
CU-039/CU-089/CU-144/CU-154 carry the bare literal (my census). Correction:
`.clog:12` → `% reviewer: queued` (batchable with the other W1 cells).

**F-5 (header misattributes the source DSL; selection-mandated variant record
absent).** Artifact `.clog:14` "% Plinth linear vesting, spend leg (source
Vesting.hs)" — the pinned `src/Vesting/Contracts/Vesting.hs` is the **Plutarch**
implementation: it imports `Plutarch.LedgerApi.V3`, `Plutarch.Prelude`,
`Plutarch.Unsafe` (:15-17) and is written in `Term s`/`plam`/`phoistAcyclic`/`pfix`/
`pelimList` over `PScriptContext` (:159-167). The Plinth twin is a different file,
`src/Vesting/Contracts/VestingPlinth.hs` (`-fplugin Plinth.Plugin`, PlutusTx,
exports `plinthVestingScript` — my read of :1-40), and `VestingState.hs` itself
labels the two sides ("Plinth: VestingDatum" :21, "Plutarch: PVestingDatum" :48).
The row is the Plinth–Plutarch comparison row, so the distinction is the row's
subject: W1-selection row 12 directs "pick the **Plutarch** main source, record the
**Plinth twin as variant**." The artifact did pick the Plutarch file (path + sha256
correct; every line citation verifies against it), but (a) the header prose calls it
"Plinth", and (b) neither the artifact, nor LIMITATIONS.md (cardalog), nor SOURCE.md
records the Plinth twin as the un-translated variant (units.jsonl's selection note
"Plutarch+Plinth vesting pair (Vesting.hs 10KB / VestingPlinth.hs 9KB)" is the only
record, made pre-translation). I read the Plinth twin's validator body (:160-200+):
same `linearVesting` formula, same conjuncts — the policy is identical in both
variants, so no policy content turned on the choice; the defect is provenance
description, not fidelity. Related controller-side instance (flagged, outside this
artifact's correction list): SOURCE.md :38 (karda section) "the pinned source is the
Plinth mkVestingValidator under PSpendingScript" — self-contradictory
(`PSpendingScript` is a Plutarch constructor). Corrections: (a) `.clog:14` →
"% Plutarch linear vesting, spend leg (source Vesting.hs)"; (b) add to LIMITATIONS.md
cardalog: "Row is a paired implementation (W1-selection: pick the Plutarch main
source, record the Plinth twin as variant): the Plinth twin
`src/Vesting/Contracts/VestingPlinth.hs` (same policy — identical `linearVesting`
formula and conjuncts) is recorded as the un-translated variant."

## 7. Class 6 — Parse evidence (blocking): **PASS**; advisory notes

VERIFICATION.md records the mechanical gate completely: command
(`dune exec cardalog -- check <artifact>`, executed via
`_build/install/default/bin/cardalog`), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic line — and states the lane ran no
parser itself (controller-run gate, per work-order law). I reproduced it (§9 check 5):
identical exit, byte-identical diagnostic. Binary freshness: symlink dated Sep 13
23:07, and `find src/cardalog -name '*.ml' -newer _build/install/default/bin/cardalog`
returned nothing → not stale; no build run (law respected).

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact
uses is sanctioned by the locked fixture / Phase 8 authority / style guide (§3
form-by-form table; the single `[` the route chokes on at 101:11 is the fixture's own
export-list spelling, fixture:1, same diagnostic class as the fixture baseline at
1:33); (b) the parse failure is reproduced by me and logged in VERIFICATION.md.
The rejection stems from the pre-lock route speaking the old surface, not from any
unsanctioned construct (rubric §5).

Advisory (non-blocking) notes:
- **O-1** Status wording: the header's "canonical or **accepted** cardalog artifact"
  (CU-039), "per CU-211's census", and "(CU-154 precedent)" cite **queued W1
  siblings** (coverage.jsonl: all "queued (W1 round 1)") — CU-041/CU-112/CU-017, also
  cited, *are* accepted (pilot). Every cited substance verified true (§5); suggest the
  revise lane swap "accepted" → "same-wave" for CU-039 while it is in the file.
- **O-2** The `%` separator line 13 and the two-line `module/2` wrap match accepted
  sibling structure (CU-041 `.clog:13`); no action.
- **O-3** Controller-side: SOURCE.md :38 karda-section Plinth/Plutarch confusion
  (§6 F-5) and the wave-wide lane-id/date/reviewer template drift (F-1/F-2/F-3
  censuses) merit one batch pass at the wave integration gate alongside STATUS item 2.

## 8. Exact corrections for the revise lane (fresh lane, notes attached, ≤2 rounds law)

1. `.clog:10` — `% date: 2026-09-22` → `% date: 2026-09-23` (F-2).
2. `.clog:11` — `% lane: w1-cc-0164-cardalog` → `% lane: w1-cu-164-cardalog` (F-1; or controller batch per STATUS item 2, recorded against this review).
3. `.clog:12` — `% reviewer: queued (a senior review is pending; you never self-accept)` → `% reviewer: queued` (F-3).
4. `.clog:14` — `% Plinth linear vesting, spend leg (source Vesting.hs):` → `% Plutarch linear vesting, spend leg (source Vesting.hs):` (F-5a).
5. LIMITATIONS.md cardalog section — add the CLG-12 note: "LD-D3 directive forms (`:- predicate/1`, `:- argument/4`, `:- determinism/2`, artifact:113-115) are authority-sanctioned supplemental forms, not fixture-attested (CLG-12); pending-route with the whole artifact." (F-4).
6. LIMITATIONS.md cardalog section — add the Plinth-twin variant record quoted in §6 F-5(b) (F-5b).
7. Optional wording (O-1): header :60-61 "canonical or accepted cardalog artifact" → "canonical or same-wave cardalog artifact".

No other change is warranted: do **not** touch the clause, directives, posture, or
gap records; do **not** weaken anything to satisfy the pre-lock route (rubric §5).
After the header edits the artifact sha256 changes — the controller re-runs the
mechanical gate and re-records VERIFICATION.md/coverage (expected: same
`parse-rejected-route-prelock` diagnostic at the same span). On verification of
corrections 1-6 the artifact is to be recorded **accepted-pending-route**
(a6_confirmed true, route rejects locked surface).

## 9. Checks run (this session, in order)

1. `shasum -a 256` on the pinned `Vesting.hs` (→ `ed3a77b0…f038f5`, matches expected), on the artifact `.clog` (→ `33701712…270821`, matches ask + coverage.jsonl), on `VestingState.hs` (→ `9d1a79aa…2d15ec59`), on `test/family/locked_fc01/family_vesting_claim.clog` (→ `a806be07…22ff5`, matches manifest + campaign.lock.json), on `PHASE8-DESIGN-ACTIONS.html` (→ `454ed2ab…f9bf4`, matches manifest).
2. Full reads: artifact `.clog` (133 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, pinned `Vesting.hs` (251 lines), `VestingState.hs` (79 lines), `VestingPlinth.hs` :1-40 + validator body, style guide `sections/cardalog.md`, locked fixture, REVIEW-RUBRIC.md, WORK-ORDER-TEMPLATE.md §7-§8, HARNESS.md (grep-located baseline sections), Phase 8 HTML via text extraction (LD-D1..D4, FC01 boundary, locked-fixture commentary), W1-selection.md CU-164 row, pilot-t17 REVIEW.md §8 (S-7/S-9).
3. Ledger reads (read-only): `units.jsonl` CU-164 row, `catalogue-map.jsonl` CC-0164 row, `coverage.jsonl` CU-164 cardalog row + W1/pilot lane-id and date census (python), `campaign.lock.json` base commit + fixture digests, `STATUS.md` item 2.
4. Corpus catalogue read: `catalogue/tables/contract_catalogue.jsonl` CC-0164 row (purpose Spending, "Plutarch + Plinth"); repo `.corpus-provenance.json`; `plinth-plutarch-paper-code.cabal` license field (`BSD-3-Clause`); repo tree listing (found `Vesting.hs` + `VestingPlinth.hs` pair).
5. **Parse gate (the ask's named check):** `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.clog` from `/Users/angerman/Projects/zw3rk/cabol` → output `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.clog:101:11-101:11: invalid character '['`, `exit=1` — byte-identical to VERIFICATION.md. Binary staleness probe: `ls -la` (symlink, Sep 13 23:07) + `find src/cardalog -name '*.ml' -newer …` (empty). No build run.
6. Arithmetic census: all `.clog` under `examples/family/contracts`, `examples/corpus-idiomatic`, `test/family` — comment lines stripped, infix `[-+*/]` grep → exactly one hit (`CU-039…clog:178`), confirming the header census (second run; my first regex was malformed and returned empty — discarded).
7. Directive-form census: `grep -rl ':- predicate' examples/ test/family` → 24 corpus `.clog` files incl. accepted CU-005/017/019 and W1 CU-154/164/204; LIMITATIONS-note presence checked for CU-017 (:40), CU-019 (:55), CU-154 (:43) vs CU-164 (absent).
8. Sibling header census: `% lane:`, `% date:`, `% reviewer:` greps over CU-017/039/041/112/154 + CU-164's five language artifacts; reviewer-annotation census over W1 cardalog `.clog` set.
9. Precedent-content verification: CU-039 `.clog:178` (sed), CU-041 `.clog:45-58` (datum module + typing prose), CU-112 `.clog:30-40`, CU-204 `.clog:55-66`, CU-154 `.clog:63-77,83-87,133-134,147-148` (grep), CU-017 `.clog:31-72` (grep), FC05 `claim.clog:5` / FC01 `claim.clog:8-9` / FC03 `port.clog:3-6` via targeted greps.
10. Git timeline: `git log --format='%h %ad %s' --date=iso` for `e7d9a30f7`, `d22c4a3d6`, `6697c680e`, `be17e1b92`, and the CU-164 unit directory; `date` (2026-09-23 20:24 +0900).

## 10. What I did NOT check

- No build, no `dune`, no `make`, no tests (ask prohibition) — the route binary was used as-found; I did not verify the binary corresponds to base-commit sources beyond the mtime staleness probe (symlink Sep 13 predates the base-pin era builds; `src/cardalog` has no newer `.ml`).
- No execution of corpus code (law); the Plinth twin was read for policy comparison only, in full for its validator body region, not line-by-line for its error-message harness.
- The other four language artifacts of CU-164 (`.abas`, `.cabol`, `.karda`, `.pascard`) — outside this review's scope except where their headers/records bore on cardalog claims (lane/date census; SOURCE.md :38 flagged in §6).
- The translator's self-report — not in the repo, not requested, not reconstructed (bias control).
- `cardalog plan`/`cardalog compile` behavior on the locked surface (route speaks pre-lock; nothing further to learn without a build).
- Upstream GitHub state (no network fetch); provenance verified against the local pinned snapshot only.
- review-log.jsonl / STATUS.md updates — controller-owned (A11/A12); I wrote only inside this dossier.

## 11. Findings summary (JSON payload mirror)

- **F-1** class 5 — header lane `w1-cc-0164-cardalog` ≠ coverage.jsonl `w1-cu-164-cardalog` (CLG-19.2; STATUS item 2 batch queued; wave-wide drift).
- **F-2** class 5 — header date `2026-09-22` contradicts SOURCE.md/VERIFICATION.md/coverage (`2026-09-23`) and the git timeline (unit created 2026-09-23 +0900).
- **F-3** class 5 (minor) — reviewer field not the template literal `queued` (annotated; substance intact; 5/9 W1 cardalog cells share it).
- **F-4** class 2 — CLG-12 LIMITATIONS note for the LD-D3 directive forms missing (accepted CU-017/CU-019 and W1 CU-154 carry it).
- **F-5** class 5 — header :14 mislabels the pinned **Plutarch** source as "Plinth" (twin `VestingPlinth.hs` is the Plinth variant; W1-selection directs Plutarch-main + record-twin), and the Plinth twin is nowhere recorded as variant in the unit's translation-time docs; policy identical in both variants (verified), so fidelity unaffected.

**VERDICT: REVISE** (round 1 of ≤2) — corrections §8 items 1-6 (7 optional);
**a6_confirmed: true**; expected post-correction disposition: **accepted-pending-route**.
