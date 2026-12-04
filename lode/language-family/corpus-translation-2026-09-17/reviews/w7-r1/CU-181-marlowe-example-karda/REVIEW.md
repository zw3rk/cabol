# REVIEW — CU-181-marlowe-example × karda (W7 round 1)

**VERDICT: ACCEPT** — zero findings in all six rubric classes; the artifact stands as-is
and is recordable **accepted-pending-route** (plan A6 / REVIEW-RUBRIC.md §5).
**a6_confirmed = true** — every locked-surface form the artifact uses is
fixture-/authority-/accepted-precedent-sanctioned, and the route rejection is reproduced
and logged below, byte-identical to the locked fixture's own rejection on the same binary.

- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  (fourth substitution, CLAUDE.md) after the Kimi allowance was exhausted; review date
  2026-09-30 (ask-pinned); W7 review round 1 (campaign plan T-21).
- Campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Write-set law honored: my only writes are `REVIEW.md` and `SHA256SUMS` inside this
  dossier. No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`), no `src/`, `test/`, `Makefile`,
  `examples/` file, no migration dossier, no corpus file was written (ledgers and corpus
  read/hashed only). No `dune build`/`make` run. No corpus code executed. Git read-only.
- Bias control honored: the translator's self-report was not in the repo and was not
  requested or reconstructed. `SOURCE.md`/`LIMITATIONS.md`/`VERIFICATION.md` were treated
  as controller-assembled claims; every testable statement was re-verified against the
  artifact, the hash-verified corpus source and the authorities, or marked unverified.
  Sibling reviewers' dossiers were not read. Prior-wave accepted artifacts (W6 Marlowe
  karda siblings CU-169/CU-171/CU-182) were read only to test whether conventions the
  artifact cites are prior-wave accepted (they are — §3); none is credited as proof of
  legality.

## 0. Verdict in one paragraph

This is a faithful, honest, fully-sanctioned fail-closed translation of a Marlowe
embedded-DSL *builder module*. I read the pinned source `StructuredProducts.hs` in full
(176 lines, sha-verified) and re-verified **every** source-line citation in the artifact
header — the two builder equations, both `zeroCouponBond'`/`option`/`barrierOption` leg
expansions against `ZeroCouponBond.hs`/`Common.hs`/`Options.hs`, and every Marlowe
semantics cite (`Semantics.hs`, `Semantics/Types.hs`, `Analysis/Safety/Transaction.hs`)
— all exact, including the subtle ones (the `ValueGT` oracle wiring at Options.hs:132 vs
:362; the `deposit to from` argument order that puts the BondProvider's face-value
deposit into the *investor's* account; the `both` min-timeout merge; the DownAndIn
initial-`Close` fold). The module pins no policy literal at all (every amount, token,
timeout, party and choice-id is a function parameter), and the doc-comment payoff figures
are correctly judged illustrative, not policy. The subject selection (the generic Marlowe
V1 spending validator applying the built ASTs — a library-module row under KRD-18) is
disclosed in both header and LIMITATIONS with the dropped alternative, matching the
accepted W6 Marlowe karda precedent exactly. The body is the KRD-17(b) reject-all `0b`
posture with the net-acceptance-relation sentence present in *both* the artifact header
(lines 155-157) and the LIMITATIONS karda section (line 68) — the exact omission that
was the sole REVISE item in the W6 CU-169 karda review is already fixed here. The parse
gate reproduced byte-identically, with the fixture control confirming the
locked-surface-rejection pattern.

## 1. Materials and identity checks (mine, this session)

| Item | Value | Check |
|---|---|---|
| Artifact sha256 | `cb73de08e52e50d66d9751a54efa14cb1d9b5c59da78f52709454ca8c3d0b8df` | `shasum -a 256` → matches the ask's pin; read in full (238 lines: 12-key provenance block, prose, 9 code lines) |
| Corpus source sha256 | `3b510887c5c9621278169f5c2b8ba8c8f1218358f06cbac0f001d4f995f6c0f7` | `shasum -a 256` on `…/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-contracts/src/Marlowe/Contracts/StructuredProducts.hs` → matches the ask's pin, header:6, SOURCE.md:10; read in full (176 lines) |
| Dependency sources | `ZeroCouponBond.hs` (69 ln), `Common.hs` (133 ln), `Options.hs` (367 ln) | read in full from the same pinned tree; every artifact cite into them verified (§4) |
| Marlowe semantics | `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs`, `Semantics/Types.hs`, `Analysis/Safety/Transaction.hs` | cited ranges read directly (`sed -n`) at the row pin; all verified (§4) |
| Locked fixture | `test/family/locked_fc01/family_vesting_claim.karda` sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` | my `shasum -a 256` → equals the pin in `sections/karda.md:5`; read in full (16 lines) |
| Style authority | `sections/karda.md` (KRD-01..KRD-19) | read in full |
| Phase 8 authority | `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` | my `shasum -a 256` → matches the style-guide pin `454ed2ab…f9bf4` |
| Rubric | `REVIEW-RUBRIC.md` | read in full |
| Companion files | SOURCE.md / LIMITATIONS.md / VERIFICATION.md | read in full; treated as claims, audited in §5 |
| units.jsonl row CC-0181 | `corpus-idiomatic/cardano-2026-08-29/units.jsonl` | read: repo/commit/path/sha256/license `Apache-2.0`/unit id all match the artifact header; wave W7 |
| W7 selection | `waves/W7-makeup-selection.md:60` | read: `| 181 | CU-181-marlowe-example | …StructuredProducts.hs | Apache-2.0 (fall-through) |` — one of the two reviewer-confirmed fall-throughs (lines 8-9), *not* an empty/copyleft promotion; the license record is genuinely Apache-2.0 |

## 2. Class 6 — Parse evidence (PASS) and A6 determination

- VERIFICATION.md (karda section, lines 35-40) records: command `dune exec karda --
  check <artifact>` (executed via `_build/install/default/bin/karda`, snapshot copy),
  exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic
  `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
- **Reproduced by me**, exact command from the ask, run from the repo root
  (`/Users/angerman/Projects/zw3rk/cabol`):
  `_build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.karda`
  → exit 1, output `karda syntax line 1, column 1-line 1, column 1: unexpected
  character` — byte-identical to the recorded diagnostic.
- Control: the same binary on the locked fixture
  `test/family/locked_fc01/family_vesting_claim.karda` → exit 1, the identical
  diagnostic — the rejection is the pre-lock route rejecting locked-surface forms
  (leading `/` comments), exactly the A6 evidence pattern, not an artifact defect.
- `check` is the correct karda subcommand (style-guide verification note: `parse` is
  not a karda subcommand). VERIFICATION.md's karda section uses it.
- A6: (a) every locked-surface form in the artifact is sanctioned — §3; (b) the parse
  failure is reproduced and logged — above. **a6_confirmed = true.**

## 3. Class 2 — Surface legality (PASS)

The artifact's code surface is exactly 9 lines (`grep -vnE '^\s*/'` over the artifact
returns only lines 204, 210, 226, 227, 231-234, 237), and each is a locked-fixture form:

| Artifact line | Form | Sanction |
|---|---|---|
| 204 | ``imports:`PlutusV3`MarloweDataV1;`` | fixture:2; KRD-03(1)/KRD-14 (datum module imported, not redeclared inline) |
| 210 | `structuredProductLogic:{[tx;datum]` | fixture:3; KRD-03(2); lowerCamelCase KRD-11 |
| 226 | `  0b` | fixture:6 (Boolean atom); KRD-17 reject-all posture, KRD-04 (scalar Boolean result) |
| 227 | ` };` | fixture:7 (identical indentation) |
| 231-234 | `compiledValidator:PlutusV3.spendingValidator[MarloweDataV1.MarloweData; structuredProductLogic];` | fixture:10-13 (identical two-space continuation, one-space `];` close); KRD-03(3) — spending purpose stated by the call site |
| 237 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | fixture:16; KRD-03(4)/KRD-05 |

- One layer only (KRD-01): no pre-lock `plutus: v3` preamble, no `ctx:`/`on Tag:`
  dispatch, no percent comments. Hygiene greps run this session, all clean in **code**:
  `grep -n '^\s*%'` → exit 1 (no percent headers); the pre-lock-vocabulary grep
  (`plutus:|on [A-Z][a-z]+:|ctx:|constrTag|`cast|unwrapJust|require_always|SIGNER-COUNT|select |lookup[|0v|Payout[|if|then|else`)
  matched only English prose *inside slash comments* (lines 39, 45, 55, 114, 118, 128,
  156, 162, 186, 200, 220 — all `/`-prefixed); `LC_ALL=C grep -n '[^ -~]'` → exit 1
  (no non-ASCII glyphs; KRD-13's Unicode prohibition honored).
- No A7 violation: no invented syntax, no pseudo-import beyond the fixture import form,
  no embedded UPLC, no inline datum declaration (KRD-14: the `MarloweDataV1` module is
  *referenced*, never redeclared; the header describes its `constrType` shape — tag 0,
  fields `marloweParams`/`marloweState`/`marloweContract` in source order — which I
  verified against Semantics.hs:421-425 and the ToData tag at :1040).
- The `MarloweDataV1` module reference is the campaign's fixture-and-precedent
  convention (the locked fixture's own `VestingDatumV1` resolves the same way; the W6
  Marlowe karda siblings CU-169:201/CU-171:201/CU-182:187 import the identical module —
  verified this session). Same adjudication as the W6 CU-169 r1 review: not a finding.
- Route behavior was **not** used as the legality test (per the ask): legality was
  judged by sanction (this section), and the nonzero exit is recorded evidence (§2).

## 4. Class 1 — Fidelity (PASS)

**Subject selection (KRD-18, library-module row) disclosed and consistent.** The pinned
source is a Haskell embedded-DSL builder module defining two parameterized `Contract`
constructors and no validator of its own. The artifact translates the row's on-chain
subset — the structured-product policy the built ASTs carry, applied by the generic
Marlowe V1 spending validator — and discloses the choice in the header (artifact lines
189-202, "the module's builder code itself has no on-chain representation on this
surface … the row's on-chain subset … is what is translated, in the CU-138/CU-142/CU-145
sense") *and* in LIMITATIONS (karda section, line 72: "One policy lambda serves both
source contracts (identical datum type and posture); two separate artifacts per decision
path (KRD-15(4)) is the disclosed alternative left to controller structuring"). This is
the accepted W6 Marlowe karda posture (CU-169/CU-171/CU-182, all `purpose: spending`,
all `0b` — verified this session). SOURCE.md shows all five lanes of the unit render
purpose `spending` — one policy story.

**Every policy-bearing element of the source traced, with verified line cites.** The
module pins no literal at all (all 11 reverseConvertible parameters and all 13
barrierReverseConvertible parameters are function parameters — StructuredProducts.hs:71-93,
120-146), and the artifact correctly identifies the doc-comment payoff figures
(1000/100/1100, hs:28-70) as illustrative documentation, not policy (artifact lines
18-22). I verified the full expansion chain line-by-line:

- `reverseConvertible investor fixing maturity settlement priceFeed currency underlying
  strike ratio issuePrice = zcb `both` shortPut` (hs:94-95) — artifact:29. ✓
- zcb leg `zeroCouponBond' investor (Role "BondProvider") fixing maturity issuePrice
  strike currency Close` (hs:97-106) — artifact:30-31. ✓ Expands (ZeroCouponBond.hs:60-68,
  verified) into `transfer investor (Role "BondProvider") (currency, issuePrice) fixing
  Close (deposit investor (Role "BondProvider") (currency, strike) maturity Close Close)` —
  artifact:31-41, ✓ exact; and the prose gloss is right on the subtle points:
  `transfer from to = deposit from from … pay from to …` (Common.hs:130-132 ✓), so the
  investor deposits issuePrice into their *own* account before fixing then pays it to
  the BondProvider (Common.hs:105-112 deposit ✓, :82-87 pay ✓); the second leg is
  `deposit investor issuer …` with `deposit to from` (Common.hs:90-105), i.e. the *BondProvider*
  deposits the face value (strike) into the *investor's* account before maturity —
  artifact:39-41 states exactly this. ✓
- shortPut leg `option European Put (Role "OptionCounterparty") investor priceFeed
  (underlying, ratio) (currency, strike) maturity settlement` (hs:107-117) — artifact:42-44. ✓
  Expansion verified: European = `waitUntil expiry $ exercise …` (Options.hs:88-97 ✓);
  `waitUntil = When []` (Common.hs:61-68 ✓); `exercise` is one `When […] timeout Close`
  (Options.hs:118-125 ✓); the Put arm with a price feed is `chooseOracle choiceId strike
  ValueGT Close $ depositAndPut …` (Options.hs:132 ✓) with bound `[Bound 0 100_000_000_000]`
  and `If (ChoiceValue choiceId ValueGT strike) cont0 cont1` (Options.hs:186-189 ✓) —
  artifact:47-50 states "report-above-strike arm closes and … at-or-below-strike arm
  exercises, bounded 0..100000000000". ✓ Exact. Without a feed it is
  `choose (ChoiceId "Exercise Put" buyer) Close …` (Options.hs:129 ✓; `choose` with
  `[Bound 0 1]` at :157-170 ✓) owned by the buyer = Role "OptionCounterparty" —
  artifact:51-52. ✓
- The exercised arm `depositAndPay buyer seller asset strike timeout` (Options.hs:148-155 ✓):
  buyer deposits (underlying, ratio) into their own account before settlement, then
  `pay seller buyer strike` (investor pays strike currency to the buyer), then
  `pay buyer seller asset` (the underlying moves to the investor) — artifact:53-58. ✓
  Exact, including the swap direction.
- `both` merge: `both a@(When cases1 t1 _) b@(When cases2 t2 _) = When (merged) (min t1 t2) …`
  (Common.hs:9-23 ✓) — artifact:58-59 "one When with the combined cases and the timeout
  min(fixing, maturity)". ✓ (t1 = the zcb transfer's `fixing`, t2 = the option's
  `waitUntil maturity`.)
- `barrierReverseConvertible … = zcb `both` shortPut` with `shortPut = barrierOption
  European Put DownAndIn (Role "OptionCounterparty") investor priceFeed currency
  underlying strike ratio barrier observationDates maturity settlement` (hs:147-175, the
  binding at hs:160-175) — artifact:61-65. ✓ Expansion verified:
  `foldl checkBarrierCondition initialContract observationDates` (Options.hs:342 ✓);
  DownAndIn initial contract = `Close` (Options.hs:349-354 ✓); each observation date is
  `When [case] timeout Close` (Options.hs:358-359 ✓); the oracle case is
  `chooseOracle choiceId (currency, barrier) ValueGT continuation optionContract`
  (Options.hs:362 ✓) — report above barrier continues to the next observation date,
  at-or-below knocks in the option — artifact:67-71. ✓ Exact. Without a feed the case is
  `choose (ChoiceId "Barrier Breach" issuer) continuation optionContract` (Options.hs:366 ✓),
  issuer = Role "OptionCounterparty" (hs:161-167 ✓) — artifact:72-74. ✓
- Applied-semantics cites all verified at the row pin: `MarloweData` record
  (Semantics.hs:420-425 ✓, fields :422-424 ✓), ToData tag 0 (:1040 ✓), roles-currency
  param (:430 ✓), `endTime < timeout` choosability (:623 ✓), `timeout <= startTime`
  continuation (:627 ✓), straddling ambiguity (:629-630 ✓), `reduceContractUntilQuiescent`
  (:656-674 ✓), `applyInput` on `When` only (:736-738 ✓), deposit exact-match
  (:683-694 ✓), choice equality+bounds (:695-705 ✓; `inBounds` Types.hs:494 ✓ inclusive),
  `Close`/`refundOne` (:594-597 ✓), role-payout outputs (Analysis/Safety/Transaction.hs:147-155 ✓),
  `findRole`/`roles`/`inRoles` (:167-175 ✓), `inputsRequiredRoles` (:241-247 ✓),
  `Party = Address | Role TokenName` (Types.hs:121-127 ✓), `Token = Token CurrencySymbol
  TokenName` (Types.hs:170 ✓), `State` record fields (Types.hs:311-315 ✓), `Contract`
  AST (Types.hs:298 ✓). The source states no payment-key signature anywhere — verified:
  every party is a parameter or a role literal. ✓
- **No silent simplification:** the body is `0b` (reject-all), and every leg that
  rejecting-forever leaves unenforced is individually recorded in the artifact header
  (lines 121-157) and the LIMITATIONS karda section — the redeemer/input dispatch
  (KRD-15(4)), the upper-bound-only choosability fences (KRD-15(5)(6)), the
  contradicting-fences pattern, the datum-carried parameters, role-token presence,
  the interpreter's equality/choice/oracle/payout/re-lock machinery, the unattested
  datum field types, the rolesCurrency validator parameter (KRD-19(3) handling: not
  relocated — the datum already carries `marloweParams` as in the source — and not
  left unresolved), and the no-signer finding. The one W6 CU-169 REVISE item — the
  missing net-acceptance-relation sentence — is present here in **both** the header
  (lines 155-157: "strictly stronger — this artifact rejects every transaction; it
  accepts nothing the source accepts and nothing it rejects") and LIMITATIONS (line 68).

## 5. Class 4 — Honesty (PASS): companion claims audited

Every testable claim in the companions was re-verified; none failed:

- **SOURCE.md:** all field values match the artifact header and the units.jsonl CC-0181
  row (repo, commit, path, sha256, license, unit id, base commit, date); "Provenance
  verified by lane: yes" is corroborated by the header's correct sha256 (independently
  re-verified against the corpus file this session).
- **VERIFICATION.md (karda):** command/exit/state/diagnostic reproduced byte-identically
  (§2). The mechanical-state law note matches the rubric's A5/A6 framing.
- **LIMITATIONS.md (karda section):** all 12 gap entries are true of the artifact and
  the source (verified in §4); the lane's "syntax route NOT run (ask forbids
  parsers/compilers)" disclosure is consistent with VERIFICATION.md's controller-run
  record — the lane did not fake a gate it never ran. The uncertainty disclosures are
  accurate: CU-169/CU-171/CU-182 are indeed all `0b` fail-closed karda artifacts
  importing `MarloweDataV1` (verified); the license caveat is honest — CC-0181's corpus
  record is genuinely `Apache-2.0` (units.jsonl; W7-makeup-selection.md:60 "Apache-2.0
  (fall-through)"), so the caveat was disclosed even though this row needed no promotion.
- The artifact's sibling claim "the same module the W6 sibling Marlowe artifacts
  CU-169/CU-171/CU-182 import" — verified true (CU-169:204-region import,
  CU-171:201, CU-182:187).

## 6. Classes 3 and 5 — Idiomaticity (PASS), License/provenance (PASS)

- **Idiomaticity (A4):** the file is modeled line-for-line on the locked fixture's
  shape (provenance slash block → prose slash comments → `imports:` → named policy
  lambda → combinator → export; identical indentation conventions), per KRD-01/02/03.
  Naming is canonical lowerCamelCase (`structuredProductLogic`, `compiledValidator`,
  KRD-11). The KRD-17(b) posture is stated with its rule id and the required
  net-relation sentence. Header prose density matches the accepted W6 Marlowe karda
  siblings (CU-169 is the same shape at the same length). No non-idiomatic-but-legal
  construct found — no rewrite suggestions.
- **License/provenance (A1/A8):** the 12-key header block is complete and correct —
  unit id `CU-181-marlowe-example`, row `CC-0181`, repo, commit, path, source sha256
  (verified), license `Apache-2.0` (matches the corpus record verbatim — a genuine
  Apache-2.0 row, disclosed fall-through per W7 law), purpose `spending`, base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`, date 2026-09-30, lane
  `w7-cu-0181-karda` (unit-based wave convention, matching the W6 sibling
  `w6-cu-169-karda`). Reviewer field reads `queued` — correct for a round-1 artifact
  (queued-plus-reviewer-id is only for artifacts already through an earlier round).
  No copyleft source, no unrecorded user decision.

## 7. Reconciliation note for the controller (not a karda-cell finding)

Per the ask, unit-level divergence between a unit's languages is a reconciliation item:
the pascard lane's CU-181 renders only `reverseConvertible` (barrierReverseConvertible
disclosed as a dropped sibling subject, its LIMITATIONS §pascard:27), while karda (this
cell), cabol and adabasic render both constructors in one module. The karda LIMITATIONS
itself flags cross-language consistency as "pending controller reconciliation"
(line 72). KRD-18's consistency clause points at the controller here, not at this cell.

## 8. Checks run (this session, by me)

1. `shasum -a 256` on the artifact, the corpus source, the locked fixture, the style
   guide, the rubric, the Phase 8 authority and the three companions (§1; SHA256SUMS).
2. Full reads: artifact (238 lines), StructuredProducts.hs (176), ZeroCouponBond.hs
   (69), Common.hs (133), Options.hs (367), fixture (16), all three companions, rubric,
   style guide, CU-169 karda sibling.
3. Cited-range reads at the row pin (`sed -n`): Semantics.hs 418-432, 590-600, 618-632,
   654-676, 681-710, 734-740, 1035-1045; Semantics/Types.hs 119-128, 168-172, 296-316,
   490-497; Analysis/Safety/Transaction.hs 145-155, 165-176, 239-248.
4. Parse gate: `_build/install/default/bin/karda check <artifact>` → exit 1,
   `karda syntax line 1, column 1-line 1, column 1: unexpected character`; fixture
   control → exit 1, identical diagnostic (§2).
5. Hygiene greps on the artifact: percent comments (none), pre-lock/retired vocabulary
   (none in code; prose-only matches inside slash comments), non-ASCII (none); code-line
   extraction `grep -vnE '^\s*/'` → exactly 9 code lines.
6. Ledger reads (read-only): units.jsonl CC-0181 row; waves/W7-makeup-selection.md:1-25,
   55-65; W6 sibling artifacts CU-169/171/182 (import + posture verification).

## 9. What I did NOT check

- The `MarloweDataV1` datum-module file itself — no `.q` module files exist in-repo
  (searched `src/`, `test/` and repo-wide); the module reference is the campaign's
  fixture-and-precedent convention (identical to the locked fixture's `VestingDatumV1`
  and CU-169/171/182's `MarloweDataV1`), and its described field set was verified
  against Semantics.hs:421-425/:1040. Not counted as a finding, per the W6 CU-169 r1
  adjudication of the same convention.
- The four sibling-language artifacts (`.cabol`/`.pascard`/`.abas`/`.clog`) beyond the
  SOURCE.md rows and the subject-consistency note in §7 — each has its own review;
  out of scope for this cell.
- The translator's lane-internal claims that cannot be tested from the repo (e.g.
  "dependency files read this session by the lane") — immaterial to the verdict.
- `coverage.jsonl` has no CC-0181 row yet — consistent with the pre-accept state; A11
  recording is the controller's post-accept action, not this review's.
- I did not run `dune build` or `make` (prohibited by the ask); the pre-existing
  `_build/install/default/bin/karda` binary (symlink dated Sep 30) was used as-is, and
  it was operable — no stale-executable finding to record.
- The `Semantics.hs`/`Options.hs` prose beyond the cited ranges was read only as
  needed to confirm the cites in context, not exhaustively line-by-line beyond the
  functions the artifact cites.
