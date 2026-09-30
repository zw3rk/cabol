# REVIEW — CU-171-marlowe-example-contract-for-difference x karda (W6 r2, FINAL)

- **Verdict: ACCEPT** (recorded accepted-pending-route per plan A6 / REVIEW-RUBRIC.md §5 —
  a6_confirmed = true and the base-commit route rejects the locked surface). Zero findings
  in all six rubric classes. The single round-1 finding (class 3, KRD-17 recording gap in
  LIMITATIONS.md §karda) is applied exactly; the .karda file is byte-identical to the
  round-1 pin, as the r1 correction prescribed.
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction after the Kimi allowance was exhausted (CLAUDE.md), 2026-09-30. W6 review
  round 2 (campaign plan T-21/L-5 — final round). Campaign base commit
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.karda
  (234 lines, 9 code lines — inventory by `grep -cvE "^\s*(/|$)"`; sha256
  3c70b3ba426e99c1ebfb3ba6f7dedf445d68f0ef52923724e473685711489a82, verified this
  session, matches the ask's pin and the r1 dossier's pin — the artifact body was not
  touched in revision, exactly as r1 prescribed).
- **Source of record:** marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f,
  marlowe-cli/test/inline/role-based/cli/contract-for-differences.yaml (336 lines, read
  in full; sha256 d0df1d1405886a01bed7b069b1689e46baad366f8f607c105bcdcf5bd36f2e1b,
  verified this session, matches the ask's pin and the artifact header line 6). W6
  model-translation row: the source is a Marlowe CLI scenario driver whose single
  on-chain subject is the contract-for-difference contract AST embedded in the Initialize
  block (yaml:41-182), applied by the generic Marlowe V1 validator — judged per the ask
  against the pinned Marlowe V1 semantics (Semantics.hs, Semantics/Types.hs,
  Analysis/Safety/Transaction.hs, all read at the row pin this session, hashes in
  SHA256SUMS) and the unit's declared KRD-18 subject selection, not against a
  direct-Plutus-port expectation.

## Round-1 corrections — verification on current bytes

Round 1 issued exactly one finding (F1, class 3) with a two-bullet exact correction; the
r1 dossier also prescribed "No change to the .karda file is required."

- **F1 — applied-exactly.** The two prescribed bullets are present verbatim in
  LIMITATIONS.md §karda, positioned after the route bullet as prescribed:
  - LIMITATIONS.md:51 = "Posture KRD-17(b) fail-closed: body is `0b`; net acceptance
    relation strictly stronger — the artifact rejects every transaction, accepting
    nothing the source accepts and nothing it rejects." (r1 bullet (1), character-for-character.)
  - LIMITATIONS.md:52 = "Off-chain CLI operations (wallet creation, CheckBalance,
    Prepare/AutoRun, Withdraw) are host machinery with no on-chain representation here;
    the role-payout validator is a second script outside this artifact." (r1 bullet (2),
    character-for-character.)
  - The route bullet is LIMITATIONS.md:50 ("Route verification not executed per ask;
    artifact is accepted-pending-route and re-verifies at the integration gate
    (HARNESS.md A6)"), so both appended bullets sit after it, mirroring the accepted
    CU-169/CU-170/CU-145 wording (all three read this session — CU-169 §karda and
    CU-145 §karda carry the identical net-relation sentence; CU-169 §karda and CU-170
    §karda carry the driver-ops bullet).
  - The .karda sha256 (3c70b3ba…) is unchanged from the r1 pin — "no change to the
    .karda file" was followed. No other deviation from the prescription exists.

## Per-class findings (scored afresh)

None. All six classes PASS with the evidence below. The round-1 verdict was not carried;
every class was re-derived from the artifact bytes, the pinned source, the authorities
and my own runs this session.

### 1. Fidelity — PASS

- **Subject selection (KRD-18) disclosed and consistent.** The artifact translates the
  embedded CFD contract as the on-chain subject (header artifact:14-41) and records every
  driver operation as untranslated with per-class reasons (artifact:189-199): wallet
  creation and balance assertions = CLI host steps (yaml:7-21, 188-334 — verified against
  my full yaml read); the role-token mint = a minting purpose with no minting combinator
  (KRD-15(2)); Prepare/AutoRun = off-chain transaction builders (yaml:210-223, 237-250,
  264-274, 288-298 — all four Prepare blocks verified at those ranges); Withdraw =
  Marlowe's separate role-payout validator (yaml:312, 325 — both Withdraw steps verified).
  SOURCE.md's karda row declares the same subject, and the header claim "the same module
  the sibling CU-169 zero-coupon-bond artifact imports" (artifact:161-162) is true —
  CU-169's .karda imports `MarloweDataV1` at its lines 160/183 (read this session).
- **Every policy-bearing element of the embedded contract traced with verified yaml
  cites.** Party margin IDeposit 20000000 ada by/into Role PartyRoleToken before timeout
  1929587625000 (artifact:84-87, 208-210; yaml:42-50, :181); counterparty margin
  30000000 ada by/into Role CounterpartyRoleToken before 1961123625000 (artifact:87-91,
  210-211; yaml:53-61, :179); two caseless Whens timing through 1645590825000 and
  1645590885000 into the choice Whens (artifact:104-106; yaml:63-65, 76-78, 64, 77, :66,
  :79); IChoice "Price in first window"/"Price in second window", owner Role
  OracleRoleToken, bounds 0..1000000000, before 2024195625000 / 2087267625000
  (artifact:91-96; yaml:66-74, 79-87, :175, :177, bounds at :68-70 and :82-83);
  settlement If — decrease pays min(p1−p2, 30000000) from the counterparty account to
  the party account (artifact:97-100; yaml:100-130), increase pays min(p2−p1, 20000000)
  from the party account to the counterparty account (artifact:100-103; yaml:143-173),
  equal prices close (yaml:174); every timeout continuation close/refund (artifact:
  106-107; yaml:176, 178, 180, 182). Every one of these line cites re-checked against my
  own full read of the 336-line yaml — all exact. The scenario-trace arithmetic
  (party 80→82→62, counterparty 60→62→32, prices 10000000/25000000, increase 15000000
  capped by the 20000000 margin, redemptions 5000000 and 45000000 yielding balances
  67/77; artifact:43-53) matches the yaml's own balance comments (yaml:194-200, 227-233,
  254-260, 302-308, 310-334). Ada-as-empty-symbol/token spelled per source (yaml:46-48,
  122-124, 165-167; Types.hs:170 `data Token = Token CurrencySymbol TokenName`,
  verified).
- **The pinned-semantics reading is accurate — every load-bearing Haskell citation
  verified exact at the row pin by me this session** (files located under
  .../99f432d8ef9d/marlowe/src/Language/Marlowe/; note Transaction.hs lives at
  Analysis/Safety/Transaction.hs, not Core/V1 — line numbers all match there):
  Semantics.hs:420-425 MarloweData "content of a contract's /Datum/" with fields
  marloweParams/marloweState/marloweContract in that order; :430 `newtype MarloweParams
  = MarloweParams {rolesCurrency :: CurrencySymbol}`; :1039 `makeIsDataIndexed
  ''MarloweData [('MarloweData, 0)]` (ToData tag 0); :623 `if endTime < timeout`;
  :627 `if timeout <= startTime`; :629-630 AmbiguousTimeIntervalReductionError;
  :684-694 applyAction IDeposit exact four-field equality (accId/party/tok/amount);
  :695-705 IChoice ChoiceId equality + inBounds; :720-733 applyCases first-match-wins
  with `[] → ApplyNoMatchError`; :736-738 applyInput only on When else
  ApplyNoMatchError; :594-597 Close→refundOne; :599-616 Pay reduction (partial pay,
  account update); :617-618 If reduction; :631-648 Let reduction with shadowing;
  :657-660 reduceContractUntilQuiescent. Types.hs:121-127 `Party = Address … | Role
  TokenName`; :162 ChoiceId; :170 Token; :207-208 UseValue/Cond; :225-226 ValueGT/
  ValueLT; :237 Bound; :298-305 Contract AST; :311-316 State record; :337-341
  IDeposit/IChoice/INotify; :494 inBounds; :1118 input ToData tags 0/1/2.
  Analysis/Safety/Transaction.hs:147-155 Role payments become role-payout outputs
  (payoutAddress, datum hash over (rolesCurrency, role)); :167-171 role tokens
  collected from inputs; :241-247 inputsRequiredRoles. **Zero mismatches** — this
  also independently validates the LIMITATIONS.md:54 lane-uncertainty claim that all
  citations were re-verified against the pinned copy.
- **Posture is the sanctioned rung and honestly netted.** The body is `0b` (artifact:
  223) — KRD-17(b) fail-closed, redeemer-blind under KRD-15(4), matching the accepted
  CU-145 family (CU-145 .karda:195-219 read side-by-side this session: comment-only
  body ending `0b`, same combinator, same export registration, lane-declared module).
  The header states the net relation (artifact:155-157: "strictly stronger — this
  artifact rejects every transaction") — the correct direction for reject-all — and the
  same sentence now also lives in LIMITATIONS.md:51 (the applied r1 correction). No
  silent simplification: every inexpressible leg (dispatch, both fence kinds,
  datum-carried timeouts, choice bounds/equality, role-token presence, let/Cond/
  observation/payout/re-lock machinery, validator parameter) is enumerated at
  artifact:124-153 and 178-187 with rule ids, and mirrored in LIMITATIONS.md:45-49.

### 2. Surface legality — PASS

- All 9 non-comment lines (201, 207, 223, 224, 228-231, 234 — listed by
  `grep -nvE "^\s*(/|$)"` this session) are exactly the locked fixture's forms:
  `imports:`PlutusV3`MarloweDataV1;` (fixture
  test/family/locked_fc01/family_vesting_claim.karda:2 — fixture sha256
  ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153 verified against
  the style-guide pin this session); named policy lambda
  `contractForDifferenceLogic:{[tx;datum] … 0b };` (fixture:3-7 shape; the comment-only
  `0b` body is the KRD-17 reject-all posture, identical to accepted CU-145); qualified
  datum type `MarloweDataV1.MarloweData` (fixture:11, KRD-14);
  `compiledValidator:PlutusV3.spendingValidator[…; contractForDifferenceLogic];`
  (fixture:10-13); `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
  (fixture:16, KRD-05).
- Phase 8 authority (lode/critical-review/controller-full-code-review-2026-09-12/
  PHASE8-DESIGN-ACTIONS.html, sha256 454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f
  287bc6e60cc370f9bf4 — matches the style-guide pin, verified this session; passages
  extracted tag-stripped) sanctions every form used: the frozen extension list
  ("Freeze module, top-level imports:, namespace resolution, constrType, cast,
  spendingValidator, and exportValidator contracts"), the Boolean-to-Unit ruling
  ("Thus 0b rejects and 1b becomes the required V3 Unit success"), and the datum-module
  form (`VestingDatumV1.q` with `constrType[0; …]`, tag 0 + ordered unique-keyed
  fields), which the artifact's described MarloweData mirror (tag 0,
  marloweParams/marloweState/marloweContract in source order) matches in shape.
- Hygiene greps run this session, all clean (count 0): no `%` comments, no tabs
  (literal-tab grep; the first attempt with `grep -P` failed on BSD grep and was redone),
  no pre-lock/retired vocabulary (`plutus:` preamble, `on Tag`, `ctx:`, `constrTag`,
  `` cast` ``, `unwrapJust`, `require_always`, `SIGNER-COUNT`, `select `, `lookup[`,
  `0v`, `Payout[`, `join`, `align`, `covers`), no dot paths (`datum.`/`tx.`), no
  cross-language leakage, no embedded UPLC. No A7 violation.
- **MarloweDataV1 module (observation, not a finding — integration-gate item O-1).**
  The module is not a file in this repo (`grep -rln MarloweDataV1` over src/ and test/
  returns nothing; `find -name "*.q"` over the repo returns nothing at all — not even
  the fixture's VestingDatumV1 exists as a repo file) and is not named in the
  authority's frozen import list — but the same holds for accepted CU-145's MSStateV1
  and for the fixture's own VestingDatumV1, and the same-wave CU-169 imports the same
  MarloweDataV1 (verified at CU-169 .karda:160/183). The campaign convention
  (fixture-and-precedent module reference, field set described in the header and
  verified against Semantics.hs:420-425/:1039, LIMITATIONS.md:49 recording the
  field-type gap) is followed; the policy reads no datum field (body is `0b`), so
  nothing policy-bearing rests on module resolution. Membership of MarloweDataV1 in the
  installed module set belongs to the wave integration gate — same disposition as the
  r1 review and the CU-169/CU-170 siblings.

### 3. Idiomaticity — PASS (the r1 finding is resolved)

- **The single r1 class-3 finding (KRD-17 recording law) is now satisfied.** KRD-17
  (sections/karda.md) requires: "Every LIMITATIONS language section must state the net
  acceptance relation against the source — weaker / stronger / 'neither weaker nor
  stronger'", and bars claiming fail-closed without that sentence. LIMITATIONS.md §karda
  now carries the sentence at line 51 (applied exactly, see above) and the driver-ops
  bullet at line 52, matching the accepted-sibling convention (CU-169/CU-170/CU-145
  §karda, all read this session). KRD-18's "slash-comment header and LIMITATIONS
  together" disclosure requirement for the subject choice is now met on both sides
  (artifact:189-199 + LIMITATIONS.md:52).
- Artifact body is fully idiomatic: five-part fixture shape (comment header / imports /
  policy lambda / combinator / export), lowerCamelCase `contractForDifferenceLogic`
  (KRD-11), anchor comments mirroring the fixture's own combinator/export comments
  (artifact:226-227, 233 vs fixture:9, 15), header structure identical to the accepted
  CU-145/CU-138/CU-135 family and the W6 siblings. Lane id `w6-cu-171-karda`
  (artifact:11) matches the operative campaign convention (CU-169's own LIMITATIONS
  records `w6-cu-169-karda`); the literal-text deviation from KRD-19(2)'s `wave-`
  prefix is the campaign-wide norm already dispositioned as not-a-finding by the prior
  reviews and identical in the siblings — not re-litigated.

### 4. Honesty — PASS (every testable claim audited; none overstated)

- **Citation audit: zero mismatches.** Every Semantics.hs / Types.hs /
  Analysis-Safety-Transaction.hs cite the artifact header makes was opened by me at the
  row pin this session (list under class 1) — all exact. Every yaml line cite was
  checked against my own full read of the source. The LIMITATIONS.md:54 claim "All
  Semantics.hs/Types.hs/Safety-Transaction.hs/yaml line citations were re-verified in
  this session against the pinned repo copy (hash-verified d0df1d14...f2e1b)" holds on
  my complete sample.
- **No overstated fidelity.** The net-relation sentence (artifact:155-157,
  LIMITATIONS.md:51) states the correct direction for a `0b` body and is stated before
  any capability discussion; the datum mirror is claimed shape-faithful only
  ("faithful in shape", artifact:166) with field-type spellings recorded as gaps
  (artifact:172-176, LIMITATIONS.md:49); the redeemer-blind soundness argument
  (artifact:117-122) matches the pinned applyAction/applyCases reading I verified.
- **No fake verification data.** VERIFICATION.md's karda row (command via the
  _build/install/default/bin/karda snapshot, exit 1, mechanical state
  parse-rejected-route-prelock, diagnostic) reproduces exactly under my own run (class
  6). SOURCE.md's karda row accurately reflects the artifact header (its yaml:41-182
  cite verified).
- **Revision honesty.** The revision changed exactly what the r1 correction prescribed
  (two LIMITATIONS.md bullets) and nothing else in the unit — the .karda, SOURCE.md and
  VERIFICATION.md contents are consistent with the r1-era state (the .karda provably,
  by identical sha256; SOURCE.md/VERIFICATION.md by content audit against my runs).

### 5. License/provenance — PASS

- Artifact header (lines 1-12) carries every A1 field, each verified this session:
  unit id CU-171-marlowe-example-contract-for-difference (:1), corpus row CC-0171 (:2,
  matches the ask), repo marlowe-lang/marlowe-cardano (:3), pin
  99f432d8ef9dbd1b52b7fa089254de15913b490f (:4, the pinned repo copy I read), path
  (:5), source sha256 d0df1d14… (:6, verified by my own shasum), license Apache-2.0
  (:7, matches the corpus row; permissive — no A8 hygiene issue), purpose spending
  (:8), base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (:9, matches the ask),
  date 2026-09-30 (:10), lane w6-cu-171-karda (:11). Reviewer field reads
  `queued (a senior review is pending; you never self-accept)` (:12) — correct for an
  artifact not yet recorded accepted (r1 was REVISE), per the ask's round rule and
  KRD-19(1) (never self-fill); the controller fills it after this ACCEPT per A11/A12.
- SOURCE.md repeats the block consistently (SOURCE.md:3-12) and its five per-language
  rows accurately summarize the five artifacts' headers.

### 6. Parse evidence — PASS (reproduced)

- VERIFICATION.md:30-35 records command `dune exec karda -- check <artifact>`
  (executed via the _build/install/default/bin/karda snapshot), exit 1, mechanical
  state parse-rejected-route-prelock, first diagnostic "karda syntax line 1, column
  1-line 1, column 1: unexpected character".
- **Reproduced this session** from /Users/angerman/Projects/zw3rk/cabol:
  `_build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/
  examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-
  difference/CU-171-marlowe-example-contract-for-difference.karda` → output exactly
  `karda syntax line 1, column 1-line 1, column 1: unexpected character`, exit 1.
  Matches VERIFICATION.md, the style guide's baseline-route note (the route rejects the
  locked fixture itself with the same diagnostic, 2026-09-22), and the artifact's
  A6 posture. Per A6 and the ask, this is evidence, not a defect: the route speaks the
  pre-lock register and rejects at line 1 column 1 (the `/` comment opener).

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned: the 9 code lines are the fixture's exact forms (class 2), `0b` is
authority-ruled ("0b rejects"), the reject-all-with-export posture is the accepted
CU-145 precedent, and the MarloweDataV1 import follows the campaign's
fixture-and-precedent module convention (module-set membership flagged as
integration-gate item O-1, not a legality defect — same disposition as r1 and the
siblings). (b) The parse failure is reproduced and logged (class 6).

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact + pinned source yaml — both match the ask's pins
   (3c70b3ba…, d0df1d14…); the artifact hash also equals the r1 pin (revision touched
   no .karda byte).
2. Full read of contract-for-differences.yaml (336 lines), the artifact (234 lines),
   LIMITATIONS.md (64), SOURCE.md (45), VERIFICATION.md (42), the r1 REVIEW.md.
3. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic reproduced
   verbatim.
4. `shasum -a 256` on locked fixture + Phase 8 authority — both match style-guide pins.
5. Code-line inventory `grep -cvE "^\s*(/|$)"` → 9 (lines listed); hygiene greps for
   percent comments, tabs, retired vocabulary, dot paths → 0 (tab grep redone with a
   literal tab after BSD grep rejected `-P`).
6. Every pinned Haskell citation the artifact makes (~30 ranges) opened via sed at the
   row pin — Semantics.hs, Semantics/Types.hs, Analysis/Safety/Transaction.hs (located
   by find after the Core/V1 path guess failed) — all exact; sha256 of all three
   recorded in SHA256SUMS (Semantics.hs 8c89b496…, Types.hs dbf7d251…, Transaction.hs
   082e74dd… — matching the r1 dossier's recorded hashes, same pinned bytes).
7. Phase 8 authority passage extraction (tag-stripped): freeze list, `0b` ruling,
   datum-module form.
8. Module-existence searches: `grep -rln MarloweDataV1` over src/ + test/ (no hits),
   `find -name "*.q"` over the repo (none).
9. Precedent reads: CU-145 §karda + .karda body (:189-:219), CU-169 §karda + .karda
   (:160/:183 MarloweDataV1 import), CU-170 §karda; w6-r2/CU-169-karda dossier found
   empty (parallel review in flight — not used as evidence).
10. r1 correction verification: LIMITATIONS.md:50-52 against the r1 prescription,
    character-for-character.

## What I did NOT check

- Did not run dune/make builds or any compiler other than the existing
  `_build/install/default/bin/karda` snapshot (per ask); the binary was present and
  reproduced the recorded diagnostic, so no staleness finding arises.
- Did not verify that MarloweDataV1 actually resolves in the installed module set — no
  `.q` module files exist in-repo (nor does the fixture's VestingDatumV1); per the
  fixture-and-precedent convention this is integration-gate item O-1, not counted as a
  finding.
- **coverage.jsonl could not be located this session** (`find lode -name coverage.jsonl`
  and a repo-root search both returned nothing), so prior-wave acceptance states
  (CU-084/CU-201/CU-145) cited as precedent were verified by directly reading those
  units' artifacts/LIMITATIONS instead of the ledger; no ledger was read or modified.
- Did not verify the four sibling languages' artifacts beyond SOURCE.md's rows and the
  subject/posture consistency noted under class 1 (each has its own review).
- Did not use the empty w6-r2/CU-169-karda dossier (parallel review in flight).
- Did not re-derive Marlowe semantics beyond the cited passages; all cites the artifact
  makes were opened and none mismatched, but no uncited semantics was audited.

## Integration-gate items (non-blocking, for the controller)

- **O-1:** membership of `MarloweDataV1` in the installed module set (same item as the
  CU-169/CU-170 siblings' reviews) — confirm resolution or add the module at the gate.
- **O-2 (disposition of the r1 O-2):** the r1 correction has been applied exactly
  (LIMITATIONS.md:51-52); with this ACCEPT the artifact records as
  accepted-pending-route and re-verifies at the wave integration gate (A6).
