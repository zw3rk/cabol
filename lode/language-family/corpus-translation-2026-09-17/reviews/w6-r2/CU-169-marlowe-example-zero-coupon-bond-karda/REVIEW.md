# REVIEW — CU-169-marlowe-example-zero-coupon-bond x karda (W6 r2, FINAL)

- **Verdict: ACCEPT** (accepted-pending-route: a6_confirmed = true and the base-commit
  route rejects the locked surface — plan A6 / REVIEW-RUBRIC.md §5). Zero findings across
  all six rubric classes. The single round-1 class-3 finding was applied exactly; the
  revision introduced no new defects.
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction after the Kimi allowance was exhausted (CLAUDE.md), 2026-09-30.
  W6 review round 2 (campaign plan T-21/L-5 — second and final revise round). Campaign
  base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.karda
  (189 lines, 9 code lines; sha256 f92f5c9738418acc68cf8c546ff987e1cffa90689461731e6f1423832c23d79a —
  verified this session, matches the ask's pin AND is byte-identical to the round-1
  artifact hash, as expected: the round-1 correction required no .karda change).
- **Source of record:** marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f,
  marlowe-cli/test/inline/role-based/cli/zero-coupon-bond.yaml (216 lines, read in full;
  sha256 f805644888afc632519762767d1f8db6135593b85ca4f26decb4e95132fa7d6a — verified this
  session, matches the ask's pin and the artifact header line 6). W6 model-translation row:
  the source is a Marlowe CLI scenario driver whose single on-chain subject is the
  zero-coupon-bond contract AST embedded in the Initialize block (yaml:34-83), applied by
  the generic Marlowe V1 validator — judged per the ask against the pinned Marlowe V1
  semantics (marlowe/src/Language/Marlowe/Core/V1/Semantics.hs and Semantics/Types.hs,
  read at the row pin this session) and the unit's declared KRD-18 subject selection, not
  against a direct-Plutus-port expectation.

## Round-1 correction verification

Round-1 verdict was REVISE with exactly ONE finding (class 3): LIMITATIONS.md §karda
omitted the KRD-17-mandatory net-acceptance-relation sentence. The exact correction was:
append after the "Off-chain CLI operations…" bullet, mirroring CU-145's accepted wording,
the sentence "Posture KRD-17(b) fail-closed: body is `0b`; net acceptance relation
strictly stronger — the artifact rejects every transaction, accepting nothing the source
accepts and nothing it rejects." No .karda change required.

- **applied-exactly.** LIMITATIONS.md:60 now reads, verbatim: "- Posture KRD-17(b)
  fail-closed: body is `0b`; net acceptance relation strictly stronger — the artifact
  rejects every transaction, accepting nothing the source accepts and nothing it
  rejects." — placed immediately after the Off-chain CLI bullet (LIMITATIONS.md:59),
  exactly where the correction specified. The wording matches the accepted CU-145
  precedent (CU-145-plutus-apps-use-case-multisig-state-mach…/LIMITATIONS.md §karda:
  "Posture KRD-17(b) fail-closed: body is 0b; net acceptance relation strictly stronger —
  the artifact rejects every transaction, accepting nothing the source accepts and
  nothing it rejects." — verified this session). The sentence's content is true against
  the artifact (body is the literal `0b` at .karda:177; Phase 8 authority: "0b rejects")
  and against the source (the scenario's AutoRun steps are accepted transactions).
- The .karda file is byte-unchanged from round 1 (sha256 f92f5c97… identical to the
  hash recorded in the round-1 dossier, re-verified this session) — consistent with the
  correction's "No change to the .karda file is required."

## Per-class findings (fresh scoring)

Zero findings in all six classes. Evidence per class:

### 1. Fidelity — PASS

- **Subject selection (KRD-18) disclosed and consistent.** The artifact translates the
  embedded two-When contract as the on-chain subject (lender role deposits 50 ADA
  principal, paid onward to the borrower role; borrower role deposits 53 ADA
  principal+interest before a second timeout, paid back to the lender role; both Whens
  fall to `close` on timeout) and records the driver operations as untranslated with
  per-class reasons (.karda:148-158, LIMITATIONS.md:53-59): wallets/balance checks =
  CLI host steps (yaml:7-15, 89-214); the role-token mint = minting purpose with no
  minting combinator (KRD-15(2)); Prepare/AutoRun = off-chain tx builders
  (yaml:105-118, 160-173); Withdraw = Marlowe's separate role-payout validator
  (yaml:140, 198). All five sibling languages in SOURCE.md render the same subject as a
  spending validator — the unit tells one policy story.
- **Every policy-bearing literal traceable, every yaml cite re-verified against the full
  source read.** Loan 50000000 lovelace (yaml:38); repayment add 50000000+3000000 =
  53000000 lovelace (yaml:59-61; folded 53000000 at yaml:164; interest 3 ADA per the
  yaml:27 comment); ada = empty currency symbol + empty token name (yaml:39-41 and
  62-64); outer When timeout 1929587625000 with `timeout_continuation: close`
  (yaml:82-83); inner When timeout 1961123625000 with close (yaml:80-81). **Timeout
  attribution verified by exact indentation this session** (`sed -n '34p;55p;80,83p' |
  cat -A`): yaml:34 `when:` at 6 spaces pairs with yaml:82-83 at 6 spaces; yaml:55
  `when:` at 14 spaces pairs with yaml:80-81 at 14 spaces — so the lender-deposit arm
  (outer case) is fenced by 1929587625000 and the borrower-repay arm (inner) by
  1961123625000, exactly as the artifact states (.karda:63-64, 67-68, 70-72). All
  parties are role tokens — LenderRoleToken/BorrowerRoleToken at yaml:36-37, 42-43,
  51-53, 57-58, 65-66, 76-78 — no payment-key party anywhere in the yaml.
- **Upstream semantics citations re-verified at the row pin this session (fresh reads,
  not carried from round 1).** Semantics.hs:420-425 (MarloweData record
  marloweParams/marloweState/marloweContract, doc comment "a content of a contract's
  /Datum/"), :430 (`newtype MarloweParams = MarloweParams {rolesCurrency ::
  CurrencySymbol}`), :586-597 (Close → refundOne loop), :620-630 (endTime < timeout →
  NotReduced; timeout <= startTime → timeout continuation; straddle →
  AmbiguousTimeIntervalReductionError — the artifact's three-fence reading at
  .karda:46-51), :657-674 (reduceContractUntilQuiescent), :683-694 (applyAction:
  IDeposit applies only on exact account ∧ party ∧ token ∧ amount equality, line 685),
  :720-733 (applyCases first match wins; [] → ApplyNoMatchError, line 733), :737-738
  (only a When accepts inputs), :758+ (applyAllInputs), :1039
  (`makeIsDataIndexed ''MarloweData [('MarloweData, 0)]` — the ToData tag 0 claim,
  exact line). Types.hs:121-127 (Party = Address … | Role TokenName), :170 (`data Token
  = Token CurrencySymbol TokenName`, exact line), :298-305 (Contract AST),
  :311-316 (State record accounts/choices/boundValues/minTime), :337-341 (InputContent =
  IDeposit | IChoice | INotify), :1118 (`makeIsDataIndexed ''InputContent
  [('IDeposit, 0), ('IChoice, 1), ('INotify, 2)]`, exact line). Analysis/Safety/
  Transaction.hs:147-155 (role-payout output at payoutAddress with datum
  (rolesCurrency, role) for Party (Role r)), :167-171 (roles collected from inputs →
  required value), :241-247 (inputsRequiredRoles). All accurate; none overstated.
  (The artifact's short cite "Safety/Transaction.hs" resolves to
  marlowe/src/Language/Marlowe/Analysis/Safety/Transaction.hs — unambiguous in this
  repo; only one Transaction.hs under a Safety path exists at the pin, confirmed by
  find this session.)
- **Fail-closed posture (KRD-17(b)) is justified, not silent simplification.**
  Independently re-derived: no redeemer reaches the locked policy (KRD-15(4) — no
  in-policy dispatch on the locked surface), so one body must serve deposit-lend,
  deposit-repay and timeout-close inputs; the deposit fences are upper-bound
  (Semantics.hs:623) while the close fences are inclusive lower bounds
  (Semantics.hs:627) — they contradict across arms over the same datum, and only the
  lower-bound view `tx[`validity;`from]` is a documented checked view (KRD-15(5),(6));
  role-token authorization reads tx value/mint (Transaction.hs:167-171) — unsanctioned
  traversal; the source states no signature anywhere (verified over the whole yaml), so
  no CU-212-style partial body exists. Same-family disposition as accepted CU-145/
  CU-138/CU-135 (CU-145's LIMITATIONS §karda re-read this session confirms the
  identical posture wording).
- **Net acceptance relation stated and true.** "Strictly stronger — this artifact
  rejects every transaction; it accepts nothing the source accepts and nothing it
  rejects" (.karda:115-117, and now LIMITATIONS.md:60). The body is the literal `0b`
  (.karda:177), which rejects per the Phase 8 authority; the source accepts real
  transactions (its own AutoRun steps).

### 2. Surface legality — PASS

- The 9 non-comment lines (inventory by `grep -nve '^\s*/' -e '^\s*$'` → lines 160,
  166, 177, 178, 182-185, 188) are exactly the locked fixture's forms:
  ``imports:`PlutusV3`MarloweDataV1;`` (fixture test/family/locked_fc01/
  family_vesting_claim.karda:2; sha256 ad279f33bf5df5fa4a8fd97e477d08b38c028fd4… —
  verified against the style-guide pin this session); named policy lambda
  ``zeroCouponBondLogic:{[tx;datum] … 0b };`` (fixture:3-7; a body ending in the `0b`
  reject atom is the KRD-17(b) fail-closed posture — the authority passage "Thus 0b
  rejects and 1b becomes the required V3 Unit success" extracted from the Phase 8 HTML
  this session); qualified datum type `MarloweDataV1.MarloweData` (fixture:11, KRD-14);
  `compiledValidator:PlutusV3.spendingValidator[…;zeroCouponBondLogic];` (fixture:10-13);
  `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (fixture:16, KRD-05).
- Phase 8 authority (lode/critical-review/controller-full-code-review-2026-09-12/
  PHASE8-DESIGN-ACTIONS.html, sha256 454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f2…
  — verified this session against the style-guide pin) sanctions the frozen extension
  list ("Freeze module, top-level imports:, namespace resolution, constrType, cast,
  spendingValidator, and exportValidator contracts" — extracted this session), the
  policy type ("It takes a statically resolved datum type and a function of type
  [TxInfo; T] -> Bool" — matching `{[tx;datum] … 0b}`), and the datum-module form
  (the authority's own `VestingDatumV1.q module VestingDatumV1; … constrType[0; …]`
  example). The artifact's MarloweDataV1 module is not declared inline — the same
  fixture-and-precedent convention as the fixture's VestingDatumV1 (also absent
  in-file) and accepted CU-145's MSStateV1; its described fields and tag 0 were
  verified against Semantics.hs:421-425/:1039. No A7 violation: no invented syntax, no
  pseudo-import beyond the fixture form, no embedded UPLC.
- Hygiene greps run this session, all clean (exit 1): no `%` comment lines; no pre-lock
  or retired vocabulary (`plutus:` preamble, `on Tag`, `ctx:`, `constrTag`,
  `unwrapJust`, `require_always`, `SIGNER-COUNT`, `select `, `lookup[`, `0v`,
  `Payout[`, `join`, `align`, `covers`); dot-path/nested-lookup grep hits are all
  inside slash comments or the sanctioned `PlutusV3.` namespace paths of lines 182/188
  (fixture:10/16 forms); no cross-language leakage in code (FC01's pre-lock percent/
  nested-lookup register — read this session at examples/family/contracts/
  FC01-vesting/karda/claim.karda — is correctly absent; KRD-01 one-layer rule).

### 3. Idiomaticity — PASS (no findings)

- Five-part fixture shape (comment header / imports / policy lambda / combinator /
  export) per KRD-01; lowerCamelCase `zeroCouponBondLogic` (KRD-11); anchor comments
  mirror the fixture's own combinator/export comments (.karda:162 ↔ fixture:1,
  .karda:180-181 ↔ fixture:9, .karda:187 ↔ fixture:15).
- The round-1 class-3 gap is closed: the KRD-17 net-acceptance-relation sentence is now
  present in LIMITATIONS.md §karda (line 60) in the CU-145 accepted wording.
- Lane id `w6-cu-169-karda` matches the operative campaign convention — verified this
  session by surveying all karda artifacts (`grep -h "^/ lane:" CU-*/*.karda`): 116 of
  127 use `wN-cu-NNNN-karda` (24×w1, 24×w2, 24×w3, 18×w4, 14×w5, 12×w6 — all twelve
  W6 cells use `w6-`), 10 are the retired `pilot-` form, 1 outlier. The literal-text
  deviation from KRD-19(2) is the campaign-wide norm, disclosed in LIMITATIONS.md:63 —
  not a finding (same disposition as round 1 and the W5 CU-027 review).

### 4. Honesty — PASS (every testable claim audited; none overstated)

- Hashes re-verified this session: artifact f92f5c9738418acc68cf8c546ff987e1cffa90689461731e6f1423832c23d79a
  (matches the ask); yaml source f805644888afc632519762767d1f8db6135593b85ca4f26decb4e95132fa7d6a
  (matches the ask, the artifact header line 6, and SOURCE.md line 9).
- Every upstream line-cite re-verified at the pin (class 1 evidence above) — including
  the exact-line claims Semantics.hs:1039, Types.hs:1118, Types.hs:170 — and every yaml
  cite re-verified against the full source read, including the indentation-sensitive
  timeout attribution. All accurate.
- LIMITATIONS §karda claims audited one by one: no-redeemer-dispatch KRD-15(4) ✓
  (style guide); upper-bound fence unspellability KRD-15(5),(6) ✓ with Semantics.hs:623
  ✓; role-token authorization Transaction.hs:167-171, 241-247 ✓; no minting combinator
  KRD-15(2) ✓; field-type gaps (only PubKeyHash/POSIXTime attested — matches the
  authority's datum-module example) ✓; rolesCurrency parameter gap Semantics.hs:430 ✓,
  already datum-carried (Semantics.hs:422) ✓ — neither relocated nor unresolved, per
  KRD-19(3) ✓; off-chain ops ✓; net relation sentence now present and true ✓;
  route-check-not-run-by-lane + controller-verifies ✓ consistent with VERIFICATION.md
  (the controller-run gate, which I reproduced — class 6).
- SOURCE.md: provenance block (lines 3-12) matches reality on every field; the
  controller-process note "each lane re-verified independently (5/5 provenance_ok)" is
  a controller claim, not credited as proof (bias control) — but it is consistent with
  my own independent verification. No overstated fidelity, no fabricated verification
  data.

### 5. License / provenance — PASS

- Complete A1 header block (.karda:1-12): unit id CU-169-marlowe-example-zero-coupon-bond,
  corpus row CC-0169, repo marlowe-lang/marlowe-cardano, pin 99f432d8ef9dbd1b52b7fa089254de15913b490f,
  path marlowe-cli/test/inline/role-based/cli/zero-coupon-bond.yaml, source sha256
  (verified), license Apache-2.0 (matches the corpus row per the ask), base commit
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (matches the campaign base), date 2026-09-30,
  lane w6-cu-169-karda, purpose spending (SOURCE.md karda row quotes the same).
- Reviewer field reads `queued (a senior review is pending; you never self-accept)`
  (.karda:12) — correct for an artifact not yet accepted at review time (KRD-19(1);
  the ask states queued-plus-prose is correct for this round; the controller fills it
  after ACCEPT).
- License hygiene: Apache-2.0, permissive — no GPL/AGPL issue (A8).

### 6. Parse evidence — PASS

- VERIFICATION.md karda section (lines 30-35) records: command `dune exec karda --
  check <artifact>` (executed via _build/install/default/bin/karda, snapshot copy),
  exit 1, mechanical state parse-rejected-route-prelock, first diagnostic `karda syntax
  line 1, column 1-line 1, column 1: unexpected character` — matching the rubric's
  expected pre-lock diagnostic shape for karda.
- **Reproduced this session** from /Users/angerman/Projects/zw3rk/cabol:
  `_build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.karda`
  → output `karda syntax line 1, column 1-line 1, column 1: unexpected character`,
  EXIT=1. Verbatim match with the recorded diagnostic.
- Route-register control: the same command on the locked fixture
  test/family/locked_fc01/family_vesting_claim.karda exits 1 with the identical
  diagnostic — the rejection is the pre-lock route rejecting every locked-surface
  file, not an artifact-specific defect (karda.md verification note; A6).

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form the artifact uses (imports line,
named lambda with `0b` body, qualified datum-type reference, spendingValidator,
exportValidator, slash comments) is sanctioned by the locked fixture (hash-verified),
the Phase 8 authority (hash-verified, passages extracted this session) and
sections/karda.md (class 2 evidence); (b) the parse failure is reproduced and logged
(class 6 evidence — my own run matches VERIFICATION.md verbatim, and the fixture
control shows the same rejection). The artifact records as accepted-pending-route.

## Checks run (all this session)

1. `shasum -a 256` on the artifact (f92f5c97…, matches ask and round-1 bytes) and the
   pinned yaml source (f8056448…, matches ask); `shasum -a 256` on the locked fixture
   (ad279f33…, matches style-guide pin) and the Phase 8 authority (454ed2ab…, matches
   style-guide pin).
2. Read in full: the artifact (189 lines), zero-coupon-bond.yaml (216 lines),
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/karda.md,
   the locked fixture, round-1 REVIEW.md, FC01-vesting/karda/claim.karda (pre-lock
   register comparison). Read at the row pin: Semantics.hs (415-434, 583-637, 655-769,
   1033-1040), Semantics/Types.hs (118-172, 295-319, 334-343, 1113-1122),
   Analysis/Safety/Transaction.hs (144-175, 238-248).
3. `_build/install/default/bin/karda check <artifact>` from the repo root — exit 1,
   diagnostic exactly as recorded; same command on the locked fixture — exit 1,
   identical diagnostic.
4. Hygiene greps on the artifact: percent comments (none), pre-lock/retired vocabulary
   (none), dot paths / nested lookups in code (none — hits are comments or sanctioned
   `PlutusV3.` namespace paths); non-comment code-line inventory (exactly 9, all
   fixture forms).
5. Indentation check `sed -n '34p;55p;80,83p' … | cat -A` — timeout-to-When
   attribution verified by exact whitespace.
6. Convention surveys: lane ids across all 127 karda artifacts (wN-cu-NNNN-karda is the
   operative norm, all 12 W6 cells use w6-); net-acceptance-relation wording in the
   accepted CU-145 precedent (exact-match to the applied correction) and presence in
   CU-157/CU-171/CU-172/CU-176/CU-182/CU-183/CU-234 karda sections.
7. Phase 8 authority passages extracted from the HTML (0b rejects; frozen extension
   list; spendingValidator published type; datum-module constrType example).

## What I did NOT check

- Did not run dune/make builds or any compiler other than the existing
  `_build/install/default/bin/karda` binary (per ask); the binary was present and
  reproduced the recorded diagnostic — no missing/stale-executable finding arose.
- Did not verify the MarloweDataV1 datum-module file itself — no `.q` module files
  exist in-repo; the module reference is the campaign's fixture-and-precedent
  convention (identical to the locked fixture's VestingDatumV1, which is likewise not
  in-file, and accepted CU-145's MSStateV1), and its described field set and tag were
  verified against Semantics.hs:421-425/:1039. Not counted as a finding, same
  disposition as round 1 and the W5 CU-027 review.
- Did not verify the four sibling languages' artifacts beyond SOURCE.md's per-language
  purpose quotes and the subject/posture consistency noted under class 1 (out of
  scope; each has its own review; the round-1 dossiers for the siblings exist under
  reviews/w6-r1/).
- Did not verify the controller-process claims ("5/5 provenance_ok") beyond my own
  independent hash verification — lane in-session actions are not reconstructible; not
  credited as proof.
- Did not execute any corpus code (forbidden); all yaml/Haskell reads were text-only.
- Did not touch any campaign ledger, the artifact, or any file under
  examples/corpus-idiomatic/ (read-only review; sole writes are REVIEW.md and
  SHA256SUMS in this dossier).
