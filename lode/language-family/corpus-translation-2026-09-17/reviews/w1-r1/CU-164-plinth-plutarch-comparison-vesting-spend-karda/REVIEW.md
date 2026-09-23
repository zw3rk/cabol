# VERDICT: REVISE — CU-164-plinth-plutarch-comparison-vesting-spend × karda (W1 review round 1; a6_confirmed = true — two exact provenance-record corrections C1–C3 below; after correction the artifact is accepted-pending-route quality)

- reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- review date (ask-pinned reviewer identity): 2026-09-22; environment clock at run showed 2026-09-23 — recorded honestly, the pinned identity governs the dossier
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — exists in this repo (`git log -1` → `2026-09-18 20:58:26 +0900`, "review(stage0): accept finite R4 exit correction")
- repo HEAD at review: `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b` ("corpus-idiomatic: W1 authoring (T-19/T-12) — 120 artifacts across 24 units…", 2026-09-23 13:03:14 +0900), branch `integration/corpus-idiomatic-translation-20260917`
- mandate: senior review of ONE W1 artifact against `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes), campaign plan T-14/T-21, round 1 (no prior round exists for this cell: it is in neither `reviews/pilot-*` nor `reviews/t17-r3`; `reviews/w1-r1/` is the first round)
- artifact under review: `examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.karda`, sha256 `b0df67a710afd42746bec5b3521dba62c29f93d09c0aa19ab66e6c311f1fcfcc` — verified by my own `shasum -a 256` this session, matches the ask's pin
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory (created with `mkdir -p`). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was read, written or staged — the ask's no-touch law; no `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md` or locked-surface-migration file was modified; the artifact and its unit directory were not modified (`git status --short` at the end of the session matches the session-start snapshot plus the pre-existing untracked `reviews/w1-r1/`). Git used read-only. No `dune build`/`make` was run. No corpus code was executed (corpus files read and hashed only).
- bias control honored: the translator's self-report was not requested, sought or reconstructed. `SOURCE.md` and `LIMITATIONS.md` were treated as controller-assembled claims; none of their statements is credited as proof below — each was independently re-verified against the artifact, the corpus source and the authorities, or marked unverifiable. Sibling reviewers' dossiers for the other four CU-164 cells (already present under `reviews/w1-r1/`) were deliberately NOT read, to keep this verdict independent.

## 0. Verdict in one paragraph

The artifact is a locked-surface, fail-closed (KRD-17(b)) rendering of the Plutarch
`mkVestingValidator` spending policy of corpus row CC-0164. Its fidelity work is excellent:
I read the pinned source in full (252 lines, sha256 `ed3a77b0…` verified) and checked every
one of the ~20 line citations in the artifact header and the karda LIMITATIONS section —
all resolve exactly; every policy-bearing leg of the source (signature gate, linear
schedule, released/fee arithmetic, beneficiary ADA balance identity, partial-claim
continuation, time-read deviations, boundary branches) is either translated or recorded
with a correct citation, and the net acceptance relation ("strictly stronger") is stated
and sound. Every form in the file is fixture/authority-sanctioned (§3): the skeleton is
byte-shaped on the locked fixture, the one rendered policy statement is fixture line 4
verbatim, and the trailing `0b` is the authority-sanctioned reject atom (authority line
941) under the KRD-17(b) posture with the CU-211 in-wave precedent. I reproduced the
mechanical gate myself — `_build/install/default/bin/karda check <artifact>` → exit 1,
`karda syntax line 1, column 1-line 1, column 1: unexpected character` — byte-identical to
the VERIFICATION.md record, and the locked fixture itself fails identically on the same
binary, so the rejection is route-register evidence, not a defect: **a6_confirmed = true**.
The verdict is nevertheless REVISE, not ACCEPT, on one tested provenance error and its
companion recording gap: the artifact header (line 15) and SOURCE.md (line 38) call the
pinned source "the **Plinth** mkVestingValidator", but the pinned, hash-verified file
`src/Vesting/Contracts/Vesting.hs` is unambiguously the **Plutarch** implementation
(imports `Plutarch.LedgerApi.V3`/`Plutarch.Prelude`/`Plutarch.Unsafe` at :15–17;
`mkVestingValidator :: Term s (PScriptContext :--> PUnit)` at :159; `PSpendingScript` at
:169 is a Plutarch constructor), while the Plinth twin is a different file
(`src/Vesting/Contracts/VestingPlinth.hs`, exports `plinthVestingScript`, uses
`Plinth.Plugin`+PlutusTx) — and that twin, which the W1 selection explicitly ordered
"record[ed] … as variant", is recorded nowhere in the unit docs; the karda LIMITATIONS
instead calls the unread half of the repo "the minting half", which this row's comparison
does not have. Nothing is fabricated (every hash, citation and diagnostic reproduces), so
this is a class-5 wrong-record finding → REVISE with three exact corrections (§8), not a
class-4 REJECT. The mislabel is unit-wide (all five sibling artifacts carry it), so the
controller must reconcile the unit's records together with this cell's revise.

## 1. Materials and identity checks

| Item | Value | Check (mine, this session) |
|---|---|---|
| Artifact sha256 | `b0df67a710afd42746bec5b3521dba62c29f93d09c0aa19ab66e6c311f1fcfcc` | `shasum -a 256` → matches the ask's pin |
| Corpus source sha256 | `ed3a77b01cdc1d070c19835a06b3c4b2c4b024f0f4e36b9048bc0a524df038f5` | `shasum -a 256` on `…/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Vesting/Contracts/Vesting.hs` → matches header:6, SOURCE.md:9 and the ask's expected pin |
| Pinned commit | `e21532661107f5d4feb380f9b1dcdf3ddb3b023f` | snapshot dir `e21532661107` matches the commit prefix; file hash matches the row pin (no network check of upstream GitHub — see §10) |
| Companion `VestingState.hs` | sha256 `9d1a79aad655becb80876f45f77982226974267664a8ef50a60c16752d15ec59` | my `shasum -a 256`; equals the "in-session sha256 9d1a79aa…" the cabol LIMITATIONS section records — read in full (79 lines) |
| Locked fixture | `test/family/locked_fc01/family_vesting_claim.karda` sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` | my `shasum -a 256` → equals the pin in `sections/karda.md:5` (fixture unmodified); read in full (16 lines) |
| Phase 8 authority | `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` | my `shasum -a 256` → equals the `454ed2ab…f9bf4` pin in `sections/karda.md:8`; cited line ranges read directly (893–902, 936–946, 947–953, 959–964, 965–985, 1205–1220, 1264–1272) |
| Style authority | `sections/karda.md` (KRD-01…KRD-19) | read in full; `STYLE-GUIDE.md` karda section proven byte-identical to it (python diff this session) |
| Corpus row | CC-0164 "Plinth–Plutarch comparison — Vesting / spending", canonical use case "Vesting / timelock", script purpose **Spending**, repo URL `github.com/seungheonoh/plinth-plutarch-comparison` | `catalogue/tables/contract_catalogue.{csv,jsonl}` row CC-0164 read (corpus snapshot, not a campaign ledger); matches the ask's row description and SOURCE.md:3–8 |
| License | BSD-3-Clause | independently verified from the pinned snapshot itself: `plinth-plutarch-paper-code.cabal:5` `license:       BSD-3-Clause`; matches header:7, SOURCE.md:10, the ask and W1-selection.md row 12. No LICENSE file at the repo root (checked); no GPL/AGPL anywhere in the claim chain (A8 clean) |
| Base commit | `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` | exists (`git log -1`, 2026-09-18); matches header:9 and HARNESS.md pin |
| Unit files | 5 artifacts + SOURCE.md + LIMITATIONS.md + VERIFICATION.md | `ls` of the unit dir; all four companions read in full |

## 2. Class 1 — Fidelity (PASS)

Source read in full this session: `Vesting.hs` (252 lines) and `VestingState.hs` (79 lines).
Element-by-element trace; "recorded" = present in the artifact header mapping comments
and/or the LIMITATIONS `## karda` section, with citations I verified line by line:

| Source element (Vesting.hs unless noted) | Disposition | Verified against |
|---|---|---|
| `pcheck` :25–26 (Bool→Unit) | combinator/adapter-owned boundary machinery | header:33–38; authority 897–898 ("final Boolean-to-Unit conversion") |
| `plistLength` :28–30 | recorded (continuation "single-output count … via … plistLength") | LIMITATIONS karda bullet 5 |
| `pfindOwnInput` :36–44 | recorded (own-input lovelace) | LIMITATIONS bullets 3, 5; header:61–62 |
| `pcredentialMatchesVkh` :46–50, `pgetLovelaceAmount` :52–64 | recorded within the "credential folds (Vesting.hs:46–99)" and "Value access" gaps | LIMITATIONS bullets 3–4; header:26–28, 63–64 |
| `pfoldAdaByVkhOutputs` :67–80, `pfoldAdaByVkhInputs` :85–99 | recorded (ADA input/output credential folds) | LIMITATIONS bullet 4; header:26–28 cites :46–99 — range correct |
| `pgetOutputsByAddress` :101–113 | recorded by name | LIMITATIONS bullet 5 |
| `pmustBeSignedBy` :115–121 + gate :198–199 (else `perror` :249) | **translated** — artifact:109 `require["unauthorized";(datum`beneficiary) in tx`signatories];` | source :199 is exactly the `pmustBeSignedBy # signatories # beneficiary` gate; require-abort ≡ the `perror` else-leg. See O-1 for the short-circuit nuance |
| `pgetEarliestTime` :123–129 (Finite→coerce :128, `_ -> 0` :129, closure flag dropped :126) | recorded as the time mapping with **both** deviations (non-finite→0 vs reject-on-access; raw finite bound vs open→t+1 ms) | header:44–53; LIMITATIONS bullet 6; semantics of the locked view confirmed at authority 977–981 |
| `pgetOutputDatum` :131–137 | recorded by name (continuation datum read-back) | LIMITATIONS bullet 5; its coerce :136 in bullet 7 |
| `plinearVesting` :143–153 | recorded with an exact formula paraphrase ("0 below startTimestamp, amount above startTimestamp + duration, else amount * (t - startTimestamp) div duration") | header:55–60 matches :147/:150/:152 clause-for-clause; LIMITATIONS bullet 2 (value-producing branching + multiply/divide/subtract outside the sanctioned set — correct per KRD-07/KRD-15 list) |
| `PSpendingScript` narrowing :169; non-Spending → `perror` :251 | boundary: combinator-owned purpose; recorded ("same rejection class, different mechanism") | LIMITATIONS bullet 7; header:35–36 |
| `PDJust` :171 / `PDNothing` → `perror` :250 | boundary: required-Just datum owned by the locked combinator (KRD-15(3)); recorded | LIMITATIONS bullet 7; header:35–36 |
| `punsafeCoerce` casts :128, :136, :174, :177 | recorded as host machinery, not translated (A7-consistent) | header:37–38; LIMITATIONS bullet 7 — all four line numbers correct |
| datum field binds :178–188 | mirrored by the comment-documented `VestingDatumV1` record: tag 0, fields `beneficiary, startTimestamp, duration, amount`, source field order | header:85–97; field order verified against :179–182 and `VestingState.hs:26–30` (`vdBeneficiary :: PubKeyHash`, three `Integer`s); single-constructor `DeriveAsDataStruct` (VestingState.hs:59) ⇒ Constr tag 0 — the artifact's tag-0 claim is standard PlutusTx encoding |
| `Release` redeemer decode :209–210 (`PRelease declaredAmountData`), `VestingState.hs:42` (`data VestingRedeemer = Release Integer`) | recorded: no redeemer reaches the locked policy (KRD-15(4)); declaredAmount equality untranslated | header:38–42; LIMITATIONS bullet 1; both source lines verified |
| TxInfo binds :189–196 (inputs, outputs, fee, validRange, signatories) | signatories **used**; validRange/fee/inputs/outputs each recorded under the bullets above | LIMITATIONS bullets 3–6 |
| own input + `contractAmount` :203–208 | recorded (own-input lovelace / Value access) | LIMITATIONS bullet 3 |
| `txEarliestTime` :211, `fee` :212, `released = totalAmount - contractAmount` :213, `releaseAmount = linearVesting(…) - released` :214–220 | recorded; header's equation paraphrase ("declaredAmount == linearVesting(startTimestamp, duration, amount, t) - released, where released is amount minus the own input's lovelace, Vesting.hs:211-220") verified exact | LIMITATIONS bullets 2–3; header:23–25 |
| `beneAdaOut`/`beneAdaIn` :221–222 and identity :243–246 (`beneAdaOut == declaredAmount + beneAdaIn - fee`) | recorded; header:26–28 restates it as "net ADA … equals declaredAmount - fee" — an algebraically equivalent rearrangement over integers, with the fold range :46–99 cited correctly | LIMITATIONS bullet 4 |
| `checkContractOutput` :223–238 (whole-balance branch :225–226; else exactly-one output at the contract address :227–231 with datum equality :232–237) | recorded; header:29–31 paraphrase verified branch-exact | LIMITATIONS bullet 5 |
| final conjunction :239–247 (three `#&&` legs) | all three legs individually recorded (bullets 1–5; header:23–31) | — |
| literals: schedule `0` :148, earliest-time fallback `0` :129, count `1` :231 | each appears in the recorded gap text (schedule paraphrase; time deviation; single-output count) | — |
| operators `#== #&& #< #> + - * pdiv pif` | the equality/membership use is translated; the arithmetic/branching uses are inside the recorded inexpressible legs (KRD-15's sanctioned set contains comparisons, membership, `+/`/`&/` reductions — no scalar `*`, `div`, `-`; no value-producing branching) | sections/karda.md KRD-07/KRD-15 |

Purpose (A9): the corpus row is Spending (catalogue) and the source is the spending
validator under `PSpendingScript`; the artifact uses the `spendingValidator` combinator
and states `purpose: spending` — preserved, never swapped. Dual-implementation aspect of
the row: the pinned Plutarch main source was translated per the W1-selection directive
("pick the Plutarch main source"), i.e. the correct side was in fact picked — but the
records mislabel it as the Plinth side and the twin is not recorded as a variant
(§6 F-1/F-2).

The header's posture argument (lines 70–75, "No regime leaves these legs vacuous…") is
sound against the source: a whole-balance spend still owes the declaredAmount equation
and the balance identity (:239–247), and a partial spend owes the equal-datum
continuation output (:227–237) — so a signature-only policy would indeed admit draining
unvested funds and abandoning the schedule. The KRD-17 ladder choice (rung b,
fail-closed) is correctly reasoned and correctly recorded: unlike the CU-211 source
(which asserts `amount > 0`, permitting the derived strict-start guard at CU-211
karda:108), this source accepts pre-start zero-release continuations (t ≤ start ⇒
vested = 0 ⇒ declaredAmount = 0 with an equal-datum continuation output satisfies
:239–247), so NO time-fence guard was derivable here — the artifact rightly renders
none and rightly says the KRD-16 helper pins do not arise (the source has no
standalone time fence; the earliest-time read only feeds the schedule arithmetic
:211–219). Net acceptance relation: artifact accepts ∅; source accepts a non-empty set
⇒ "strictly stronger" is correct, and the KRD-17-required net-relation sentence is
present in both the header (:80–83) and LIMITATIONS (karda posture bullet).

## 3. Class 2 — Surface legality (PASS)

Route behavior is not the legality test (ask §2; HARNESS.md surface-baseline caveat);
sanction is. Every form in the artifact:

| Artifact form (line) | Sanction |
|---|---|
| `/` slash comments at line start, whole file (:1–97, :101–105, :107–108, :110–115, :119–120, :126) | fixture:1,9,15; KRD-02; authority 983–985 ("A slash starts a comment at the beginning of a line or after whitespace"), 1208 ("Karda applies q slash-comment rules and does not treat percent as a comment") |
| twelve-key provenance header, exact keys, exact order, consecutive (:1–12) | WORK-ORDER-TEMPLATE §7 (template verified byte-order: unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer); KRD-02 |
| `imports:`PlutusV3`VestingDatumV1;` (:99) | fixture:2 byte-identical; KRD-03(1), KRD-14; authority 959–964 (frozen `imports:` extension) |
| named policy lambda `vestingLogic:{[tx;datum] … };` (:106–117) | fixture:3–7 shape; KRD-03(2); lowerCamelCase per KRD-11 (fixture `claimLogic` pattern) |
| `require["unauthorized";(datum`beneficiary) in tx`signatories];` (:109) | fixture:4 byte-identical; KRD-06 (bracketless symbol-key, parenthesized left of infix), KRD-07 (scalar-Boolean guard clause), KRD-10 (plain membership); authority 936–939 (require semantics), 969–971 (membership traverses the complete decoded signatory list) |
| trailing Boolean atom `0b` (:116) | authority 941 ("`0b` rejects and `1b` becomes the required V3 Unit success"), 1214 (composition gate: "`0b` rejects; `1b` returns actual UPLC Unit"); KRD-07/KRD-12 (Boolean atoms); KRD-17(b) (fail-closed = "a guard no admissible input satisfies"; reject-all "as a policy lambda that never admits"); in-wave precedent CU-211 karda:113 (identical trailing `0b`, read in full) |
| `compiledValidator:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum; vestingLogic ];` (:121–124) | fixture:10–13 identical modulo the policy name; KRD-03(3), KRD-14 (qualified datum reference); authority 893–902 (purpose stated at the call site; checker derives `[TxInfo; VestingDatum] -> Bool`), 1267–1269 (`spendingValidator` frozen) |
| `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:127) | fixture:16 byte-identical; KRD-03(4), KRD-05 (two-argument explicit registration); authority 900–902, 1267–1269 |
| indented `/` comments inside the lambda (:107–108, :110–115) | authority 983–985 (slash after whitespace is a comment); CU-211 karda:102–112 in-wave pattern |

No invented syntax; no pre-lock forms (no percent headers, no `plutus: v3`/`ctx:`
preamble, no `on Tag:` dispatch, no dot paths, no dossier algebra, no vector-leg
routes); no layer mixing — the chosen layer is cited in the header ("translated onto
the locked Karda surface", :15) per KRD-01; no cross-language leakage (the Haskell
source vocabulary appears only inside slash comments as citations); no pseudo-imports,
no embedded UPLC, no host-language code (A7). The only datum/context keys the body
touches — `datum`beneficiary`, `tx`signatories` — are exactly the fixture-attested keys
(fixture:4; authority 947–953), so the executable surface depends on no unattested key
spelling (see O-4 on the comment-documented 4-field record).

## 4. Class 3 — Idiomaticity (PASS)

The file reads as the locked fixture with the CU-211 in-wave idiom layered on: same
four-part skeleton (comment → `imports:` → policy lambda → combinator → export), same
naming shape (`vestingLogic`, `compiledValidator` — KRD-11), same comment discipline
(one `/` per line, mapping-and-gap narrative in the header, per-require rationale
comments inside the lambda), distinct message on the single require. The mapping
comments follow the wave's best practice of citing source lines per claim. I found no
non-idiomatic-but-legal construct requiring a rewrite suggestion; class-3 corrections:
none.

## 5. Class 4 — Honesty (PASS on every testable claim except the two wrong statements booked as F-1/F-2 in §6; not REJECT-grade)

Claims audited (each tested myself, none credited from the docs):

| Claim | Where | Result |
|---|---|---|
| artifact sha / source sha / base commit / license / row data | header:1–12, SOURCE.md | all reproduce exactly (§1) |
| every `Vesting.hs:NNN` and `VestingState.hs:NN` citation (~20 in header + 9 LIMITATIONS bullets) | header, LIMITATIONS karda | all resolve to exactly the described construct (§2 table) |
| "no redeemer reaches the locked policy (KRD-15(4); CU-204 karda:30, CU-207 karda:31 precedent)" | header:40–41, LIMITATIONS bullet 1 | CU-204 karda:30 reads "decoded datum -- no redeemer reaches the policy (KRD-15(4))"; CU-207 karda:31 reads "FaucetDatum values and no redeemer (KRD-15(4))" — both verified at the exact lines; KRD-15(4) and authority 897–898 confirm the policy signature carries no redeemer |
| "concrete integer field spellings are the product datum library's implementation contract (CU-207 karda:50, CU-144 karda:50 precedent)" | header:93–97 | CU-207 karda:49–52 and CU-144 karda:49–53 say exactly that at the cited lines; authority 947–953 shows the module form attests only `PubKeyHash`/`POSIXTime` field types — the artifact's "fixture module form attests only…" claim is accurate |
| "No .q datum module tree exists in the repo … VestingDatumV1 not byte-present; CU-211 convention (document the record in comments, import by name)" | LIMITATIONS uncertainty 1 | my `find … -name '*.q'` → empty; `grep -rln VestingDatumV1 src test examples/family` → only the three locked fixture artifacts; CU-211 karda:82–95 (read in full) is the same convention — claim accurate |
| "sibling pascard accepts with a derived strict-start guard … unit's languages state different net acceptance relations, flagged for controller reconciliation" | LIMITATIONS uncertainty 2 + posture bullet | the pascard LIMITATIONS section does state "Net acceptance relation: neither weaker nor stronger" with a StartsAfter guard — the cross-language divergence is real and was proactively disclosed, exactly as KRD-17's reconciliation clause wants |
| "Syntax route check not run (ask forbids running parsers) … accepted-pending-route per A6" | LIMITATIONS bullet 9 + uncertainty 3 | consistent with the process record: VERIFICATION.md is dated to the controller's "W1 authoring gate" (2026-09-23), not the lane; the gate data reproduces exactly (§7) — no fake verification data |
| "pmustBeSignedBy … equivalent to locked membership" | header:78–79 | equivalent on well-formed signatory lists; short-circuit vs full-validation nuance in O-1 (non-blocking, moot under fail-closed) |
| "the repo's minting half of the comparison is outside this row's pinned file and was not read" | LIMITATIONS uncertainty 4 | **false as stated** — see F-2. The disclosure that the repo's other side was not read is honest; the characterization of that side is wrong |
| "the Plinth mkVestingValidator" | header:15 (and SOURCE.md:38) | **false as stated** — see F-1 |

Assessment: the two false statements are mislabels of *which framework side* the pinned
bytes belong to — contradicted by the artifact's own correct citations (`PSpendingScript`,
`punsafeCoerce`, Plutarch imports all named in the same header) and by the file's own
module imports. They overstate nothing, hide nothing, and fabricate nothing: the source
of record remains unambiguous via repo+commit+path+sha256 (all verified), every policy
claim reproduces, and the parse record is exact. That places them in class 5 (wrong
provenance/record data → REVISE), not class 4 (fabricated/dishonest evidence → REJECT).

## 6. Class 5 — License/provenance (FAIL → REVISE; two findings)

Complete and correct: all twelve A1 keys present, in template order, consecutive
(header:1–12); row id CC-0164 ✓ (catalogue); repo/commit/path/source-sha256 ✓
(hash-verified §1); license BSD-3-Clause ✓ (independently verified from
`plinth-plutarch-paper-code.cabal:5`, not merely from the row record); purpose ✓
(catalogue "Spending"); base-commit ✓ (exists in git); `reviewer: queued` + annotation,
correct for a round-1 artifact with no earlier review round (per the ask's rule and
KRD-19(1); never self-filled); date/lane tokens uniform with the whole wave (O-2/O-3).

**F-1 (blocking, class 5, repairable) — the header misidentifies the pinned source's
implementation side.** Artifact:14–15: "Plinth-Plutarch comparison vesting, spending side
(the Plinth / mkVestingValidator)". SOURCE.md:38 repeats it: "the pinned source is the
Plinth mkVestingValidator under PSpendingScript (Vesting.hs:169)". Evidence the pinned
file is the **Plutarch** implementation: `Vesting.hs:15–17` imports `Plutarch.LedgerApi.V3`,
`Plutarch.Prelude`, `Plutarch.Unsafe (punsafeCoerce)`; `:159`
`mkVestingValidator :: Term s (PScriptContext :--> PUnit)` (a Plutarch Term type); `:169`
matches on `PSpendingScript` and `:171` on `PDJust` — P-prefixed Plutarch constructors
(the repo README's own jargon table: "Every P-prefixed Plutarch ledger type … has its
unprefixed Plinth counterpart"). The Plinth twin is a different file:
`src/Vesting/Contracts/VestingPlinth.hs` (module exports `plinthVestingScript`,
`{-# OPTIONS_GHC -fplugin Plinth.Plugin #-}`, imports `PlutusTx.*`; sha256
`04bbf5228ac90d2ca29cbba0b58f63b049921574fb3a69f2330e65f5cf6ecacc`), and the README
states the repo "ports 7 Cardano smart contracts to **both Plinth and Plutarch**".
SOURCE.md:38 is internally contradictory ("the **Plinth** mkVestingValidator **under
PSpendingScript**"), which corroborates mislabel rather than mis-pinning: the bytes
translated are the pinned Plutarch file (every citation in §2 resolves inside it). The
translation itself is unaffected; the *record* of which side of the comparison row was
translated is wrong. Correction C1 (§8).

**F-2 (blocking, class 5 record-completeness, repairable) — the Plinth twin is not
recorded as the row's variant, and the unread repo side is mischaracterized.**
W1-selection.md:67 (row 12 rationale, read this session): "pick the Plutarch main
source, **record the Plinth twin as variant**". My grep of the whole unit directory for
`VestingPlinth|plinth twin|Plinth variant` → no hits: no unit doc records the twin.
Instead, LIMITATIONS karda uncertainty 4 states "The repo's **minting half** of the
comparison is outside this row's pinned file and was not read for translation" — this
row's comparison has no minting half (`src/Vesting/` contains exactly `Vesting.hs`,
`VestingPlinth.hs`, `Types/VestingState.hs`; the repo's minting contracts — Settings /
SundaeSwap NFT, SmartTokens — are different contracts, different rows). The honest core
of the disclosure (the repo's other implementation of this contract was not read) stays
true; its object is misnamed and the ordered variant record is missing. Correction C2/C3
(§8). Context (not exoneration): no W1 SOURCE.md records a variant for any unit
(grep over all 24 SOURCE.md files: no "variant" hits), including CU-026 whose selection
row carries the same "record … as variant" directive — so the variant-record mechanism
is a wave-wide controller-doc gap; but the wrong "Plinth"/"minting half" labels are
specific to this unit and must be fixed here.

Unit-wide spread (evidence for controller coordination, outside this cell's write
scope): the same mislabel appears in the sibling artifacts — `.abas:15` ("(mkVestingValidator,"
under a "plinth-plutarch-comparison repo" banner) and `.abas:66` (`CONTRACT FamilyPlinthVesting`),
`.clog:14` ("Plinth linear vesting, spend leg (source Vesting.hs)"), `.pascard:4` ("the
Plinth mkVestingValidator half of the comparison"). Correction C4 routes this to the
controller so the unit's five records tell one story after the revise.

## 7. Class 6 — Parse evidence (PASS) and A6 determination

VERIFICATION.md karda entry (lines 30–35): command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1, column 1:
unexpected character`.

My reproduction (this session, from `/Users/angerman/Projects/zw3rk/cabol`, the exact
command the ask named):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

— exit code and diagnostic byte-identical to the logged record. The command reported no
missing or stale executable; no build was run (prohibited, and unnecessary — see O-5 for
the freshness check I did perform).

Corroboration that this is route-register rejection, not artifact syntax:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
FIXTURE_EXIT=1
```

The locked fixture itself fails identically (fails at line 1, column 1 — the leading `/`
comment character; the pre-lock route does not speak the locked surface at all), matching
HARNESS.md "Baseline route evidence" (karda `check` exit 1, same diagnostic) and the
`sections/karda.md` verification note. `parse` is correctly not used for karda
(HARNESS.md: `parse` is not a karda subcommand). The `parse-rejected-route-prelock`
classification is accurate.

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact
uses is authority-sanctioned — the §3 table maps each form to the locked fixture (four
of them byte-identical), the Phase 8 authority lines I read in the HTML myself, or a
KRD rule; no construct in the file is unsanctioned, so the rejection does not stem from
any artifact defect. (b) The parse failure is reproduced by me and logged in
VERIFICATION.md, byte-identical. Per rubric §5 the artifact therefore qualifies for
`accepted-pending-route` once the §8 corrections land; per HARNESS.md the row
re-verifies at the wave integration gate. (The REVISE verdict is driven solely by the
class-5 record findings F-1/F-2, not by the parse outcome.)

## 8. Corrections for the fresh revise lane (exact; rubric §2 "state exactly what to change")

- **C1 — artifact `CU-164-…-karda` header lines 14–15.** Replace
  `/ Plinth-Plutarch comparison vesting, spending side (the Plinth` +
  `/ mkVestingValidator), translated onto the locked Karda surface. One`
  with
  `/ Plinth-Plutarch comparison vesting, spending side (the Plutarch` +
  `/ mkVestingValidator), translated onto the locked Karda surface. One`
  (one word: Plinth → Plutarch). Appeal: `Vesting.hs:15–17,159,169` (Plutarch imports,
  Plutarch Term type, `PSpendingScript`); the Plinth twin is
  `src/Vesting/Contracts/VestingPlinth.hs` (exports `plinthVestingScript`). No other
  artifact byte changes; the header's remaining narrative is citation-accurate.
- **C2 — SOURCE.md:38 (controller-assembled file; routes through the controller).**
  Replace "the pinned source is the Plinth mkVestingValidator under PSpendingScript
  (Vesting.hs:169)" with "the pinned source is the **Plutarch** mkVestingValidator under
  PSpendingScript (Vesting.hs:169)", and add the variant record the selection row
  ordered (W1-selection.md:67): "Plinth twin recorded as the row's equivalent-source
  variant, not translated: `src/Vesting/Contracts/VestingPlinth.hs` @ e21532661107
  (sha256 `04bbf5228ac90d2ca29cbba0b58f63b049921574fb3a69f2330e65f5cf6ecacc`)."
- **C3 — LIMITATIONS.md `## karda` lane-uncertainty 4 (controller-assembled; routes
  through the controller).** Replace "The repo's minting half of the comparison is
  outside this row's pinned file and was not read for translation." with "The
  comparison's Plinth twin (`src/Vesting/Contracts/VestingPlinth.hs`, exporting
  `plinthVestingScript`) is outside this row's pinned file and was not read for
  translation; recorded as the row's equivalent-source variant per W1-selection (the
  repo's minting contracts are separate corpus rows, not a half of this comparison)."
- **C4 — controller coordination (not a karda-lane change).** The same mislabel appears
  in the sibling artifacts (`.abas:15`/`.abas:66` `FamilyPlinthVesting`, `.clog:14`,
  `.pascard:4`) and their cells' records; reconcile the unit so all five languages state
  the same (Plutarch) side and the same variant record, else the unit tells two
  provenance stories.

Nothing else in the artifact should change: fidelity, surface legality, idiomaticity and
parse evidence all pass as-is (§2–§4, §7), and weakening or re-spelling anything toward
the pre-lock route is prohibited (HARNESS.md; KRD-01).

## 9. Non-blocking observations (no correction required; controller awareness)

- **O-1 — membership-equivalence nuance.** Header:78–79 calls `pmustBeSignedBy`
  "equivalent to locked membership". The source fold (:115–121) short-circuits at the
  first match, so a malformed *later* signatory is never forced; locked membership
  validates every element before the result is used (authority 969–971; composition gate
  1214: "A malformed signer after an earlier match rejects"). Equivalent on well-formed
  lists; the locked reading is strictly stronger on malformed tails — the safe direction,
  and wholly moot under the trailing `0b`. Not worth a revise cycle.
- **O-2 — one-day date spread.** Artifact header `date: 2026-09-22` (uniform across all
  six W1 karda siblings I checked: CU-030/144/154/204/207/211) vs SOURCE.md "Translation
  date: 2026-09-23" and the authoring commit 2026-09-23 13:03 +0900. The header date
  token is work-order-supplied (WORK-ORDER-TEMPLATE §7); controller-level reconciliation,
  wave-wide, not an artifact defect.
- **O-3 — lane-id format.** Header:11 `lane: w1-cc-0164-karda` is CC-row-based with a
  wave prefix; KRD-19(2)'s literal spelling is unit-based `wave-<unit-slug>-karda`
  "matching coverage.jsonl". All six checked W1 karda siblings use the same
  `w1-cc-NNNN-karda` shape, i.e. the wave's work orders supplied it (lanes had no
  discretion). I could not verify the coverage.jsonl match — campaign ledgers were off
  limits to this review (§10). Controller reconciliation item, wave-wide.
- **O-4 — datum module not byte-present.** The imported `VestingDatumV1` exists nowhere
  as a module file (my find/grep: no `*.q` in the repo; the name occurs only in the three
  locked fixture artifacts; the authority publishes the module *source* inside the HTML
  at 943–953 as part of the fixture's "public implementation contract"). The artifact
  documents its CU-164-specific 4-field record in comments (header:85–97) under the same
  module name the fixture's 2-field record uses — the in-wave convention treats datum
  modules as per-contract (CU-207 `FaucetDatumV1`, CU-144 `MultiSigDatumV1`, CU-211's
  5-field `VestingDatumV1`; the cardalog LIMITATIONS states the convention explicitly).
  Honestly disclosed (uncertainty 1); the body touches only fixture-attested keys, so
  nothing executable rests on the unresolved spellings; module materialization is the
  integration gate's, per the disclosure.
- **O-5 — parse binary freshness.** `_build/default/src/karda/karda_main.exe` mtime
  Sep 14 08:45; the newest commit touching `src/karda` is `2a52e488c` (2026-09-13
  23:49:28 +0900) and nothing has touched it since (`git log --since='2026-09-14 09:00'
  HEAD -- src/karda` → empty; the W1 authoring commit touches no `src/` file). The
  binary is therefore current at both the base pin and HEAD; the route evidence — mine
  and the gate's — is valid. (Recorded because the mtime predates the base commit date
  and could otherwise look stale.)

## 10. Checks run / not run

Run this session (exact commands; all from `/Users/angerman/Projects/zw3rk/cabol` unless
shown absolute):

1. `shasum -a 256` on: the artifact (`b0df67a7…` = ask pin); corpus `Vesting.hs`
   (`ed3a77b0…` = expected pin); corpus `VestingState.hs` (`9d1a79aa…`); corpus
   `VestingPlinth.hs` (`04bbf522…`); `plinth-plutarch-paper-code.cabal` (`07857c7e…`);
   repo `README.md` (`9348d837…`); `catalogue/tables/contract_catalogue.jsonl`
   (`7bc565df…`); locked fixture (`ad279f33…` = sections/karda.md pin); PHASE8 HTML
   (`454ed2ab…f9bf4` = pin); all files listed in SHA256SUMS.
2. Full reads: artifact (128 lines); `Vesting.hs` (252 lines); `VestingState.hs` (79
   lines); locked fixture (16 lines); `sections/karda.md` (338 lines);
   `REVIEW-RUBRIC.md`; `HARNESS.md`; `WORK-ORDER-TEMPLATE.md` §7–§9; `W1-selection.md`;
   SOURCE.md / LIMITATIONS.md / VERIFICATION.md; CU-211 karda (125 lines); FC01
   `examples/family/contracts/FC01-vesting/karda/claim.karda`; PHASE8 authority lines
   893–902, 936–946, 947–953, 959–964, 965–985, 1205–1220, 1264–1272 (sed);
   `VestingPlinth.hs:1–40`; repo README:1–50; CU-204 karda:25–35, CU-207 karda:26–36 +
   45–55, CU-144 karda:45–55 (sed, cited-line verification); sibling karda headers
   (CU-030/144/154/204/207/211, grep).
3. Parse gate (the ask's exact command): `_build/install/default/bin/karda check
   examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.karda`
   → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character`
   (identical to VERIFICATION.md). Same binary on the locked fixture → exit 1, identical
   diagnostic.
4. Style-guide consistency: python diff of the assembled `STYLE-GUIDE.md` karda section
   against `sections/karda.md` → byte-identical.
5. Module-tree claims: `find /Users/angerman/Projects/zw3rk/cabol -name '*.q' -not -path
   '*/.git/*'` → empty; `grep -rln 'VestingDatumV1' src test examples/family` → only the
   three locked fixture files.
6. License: `grep -in 'license' …/plinth-plutarch-paper-code.cabal` → line 5
   `license:       BSD-3-Clause`; catalogue row CC-0164 read from
   `contract_catalogue.csv`/`.jsonl`.
7. Variant-record grep: `grep -rn -i 'VestingPlinth|plinth twin|Plinth variant'` over
   the unit dir → no hits; `grep -l 'variant' examples/corpus-idiomatic/cardano-2026-08-29/*/SOURCE.md`
   → no hits (wave-wide); `grep -n -i 'plinth|plutarch'` over all five sibling artifacts
   → unit-wide mislabel evidence (F-1/F-2, C4).
8. Git read-only: `git log -1` HEAD (`6697c680e…`, 2026-09-23 13:03:14 +0900); base
   commit `2c2700dcc…` exists (2026-09-18 20:58:26 +0900); `git log -3 2c2700dcc --
   src/karda` (newest `2a52e488c` 2026-09-13 23:49); `git log --since='2026-09-14
   09:00' HEAD -- src/karda` (empty); `git show --stat 6697c680e -- src/` (empty);
   `git status --short` (unchanged vs session start apart from pre-existing entries).
9. Binary metadata: `ls -la _build/install/default/bin/karda` (symlink →
   `karda_main.exe`), exe mtime Sep 14 08:45 (O-5).

NOT run / not verified (stated per the standard, never guessed):

- Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`): not read, not written — the ask's
  no-touch law. Consequently: the lane-id ↔ coverage.jsonl match (O-3) and the
  units.jsonl row-level pin were not re-verified from the ledgers; row facts were
  verified instead against the ask's own material, the corpus catalogue tables
  (non-ledger corpus-snapshot files), the cabal license field, and the hash-verified
  local snapshot.
- `dune build` / `make`: prohibited by the ask; not run. The parse gate used the
  prebuilt `_build` binary, which reported nothing missing or stale (freshness
  independently checked, O-5).
- Sibling artifacts (`.abas`, `.cabol`, `.clog`, `.pascard`): not reviewed (outside this
  ask's scope) — grepped only for the unit-wide mislabel evidence (C4).
- Upstream GitHub state of commit `e21532661107f5d4feb380f9b1dcdf3ddb3b023f`: no network
  verification; reliance is on the hash-verified local corpus snapshot (the ask's source
  of record), whose directory name matches the commit prefix.
- Execution semantics beyond parsing (UPLC compilation, `0b` runtime behavior): no
  post-lock karda compiler exists at the base pin; `0b`-rejects semantics are taken from
  the authority's stated contract (lines 941, 1214), not from execution.
- The dispatched W1 work-order text (not in the repo): header date/lane tokens and the
  descriptive prose could not be traced to their dispatch source; attribution of F-1's
  origin (work order vs lane) is left open — the finding stands against the record
  either way.
- Sibling reviewers' CU-164 dossiers under `reviews/w1-r1/`: deliberately unread
  (independence).

## 11. Result summary

- verdict: **REVISE** (rubric §2: a class-5 finding exists; corrections C1–C3 are exact
  and small; C4 is controller coordination). Round 1 of at most 2 (rubric §4): the
  revise goes to a fresh lane with these notes attached.
- a6_confirmed: **true** (§7: every form sanctioned; parse failure reproduced and
  logged; fixture fails identically on the same route/binary).
- On corrected records the artifact is accepted-pending-route quality: fidelity,
  surface legality, idiomaticity, honesty (post-correction) and parse evidence all
  pass; re-verify the route at the wave integration gate per HARNESS.md.
- six-class scoring: 1 fidelity PASS · 2 surface legality PASS · 3 idiomaticity PASS ·
  4 honesty PASS (F-1/F-2 booked under class 5 as wrong record data; no fabrication) ·
  5 license/provenance FAIL→REVISE (F-1, F-2) · 6 parse evidence PASS.
