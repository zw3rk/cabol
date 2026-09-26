# Senior review — CU-152-plutus-apps-use-case-token-account × karda (W2 round 1)

**VERDICT: REVISE** — one repairable class-5 (license/provenance: wrong header
data) finding; zero findings in classes 1 (fidelity), 2 (surface legality),
3 (idiomaticity), 4 (honesty), 6 (parse evidence). **a6_confirmed: true** —
every locked-surface form the artifact uses is authority-sanctioned, and the
base-route parse failure was reproduced byte-identically by this reviewer and
is logged in VERIFICATION.md. Once the single citation correction below lands,
the artifact stands as **accepted-pending-route** (rubric §5 / plan A6).

- Unit: `CU-152-plutus-apps-use-case-token-account` (corpus row CC-0152, category
  Token account / custody, license Apache-2.0)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.karda`
  (sha256 `e2cefe7412b4a3e2b58384f5ab0777c5a28bc45a7644f59dbe679e260cbf8303` — verified)
- Source of record: `IntersectMBO/plutus-apps@dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`,
  `plutus-use-cases/src/Plutus/Contracts/TokenAccount.hs`
  (sha256 `36e2fd34bfd34a5a481e10390d750b3222e8ea0f14634069a85e76b47dc222c2` — verified),
  read IN FULL (232 lines) by this reviewer.
- Reviewer: model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh
  context, reasoning max — review provider per the user's 2026-09-24 third
  substitution (CLAUDE.md); reviewer never the author; translator self-report
  never consulted (bias control, plan §9). SOURCE.md/LIMITATIONS.md were
  audited against reality; no claim in them was credited as proof.
- Review date recorded for this round: 2026-09-22 (per ask header); campaign
  base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 review round 1
  (campaign plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes).

## Finding F-1 (class 5, blocking, repairable) — header mis-cites the AssetClass definition line

Artifact header, lines 25–28:

> / Account is a newtype over AssetClass (accountOwner :: AssetClass,
> / :69), itself a (CurrencySymbol, TokenName) pair (pinned
> / IntersectMBO/plutus c3077e3665ff,
> / plutus-ledger-api/src/PlutusLedgerApi/V1/Value.hs:410-411).

The cited lines `V1/Value.hs:410-411` of the pinned plutus tree are the
`assetClassValue` definition, not the `AssetClass` definition. Evidence
(commands run by this reviewer against the corpus pin
`.../repositories/IntersectMBO/plutus/c3077e3665ff/plutus-ledger-api/src/PlutusLedgerApi/V1/Value.hs`):

- `grep -n "newtype AssetClass" V1/Value.hs` →
  `207:newtype AssetClass = AssetClass {unAssetClass :: (CurrencySymbol, TokenName)}`
- `grep -n "assetClassValue ::" V1/Value.hs` → `410:assetClassValue :: AssetClass -> Integer -> Value`
  (line 411 is `assetClassValue (AssetClass (c, t)) = singleton c t`)

The *claim* is true — AssetClass is indeed a `(CurrencySymbol, TokenName)`
pair — but the citation coordinate that is supposed to prove it points at the
wrong definition. In this campaign the header's line-exact citations are the
traceability record (A2/A1); a verified-wrong coordinate is wrong header data
(class 5), repairable.

**Exact correction for the revise lane:** in the artifact header (line 28 of
`CU-152-plutus-apps-use-case-token-account.karda`), repoint the citation
supporting "itself a (CurrencySymbol, TokenName) pair" from
`plutus-ledger-api/src/PlutusLedgerApi/V1/Value.hs:410-411` to
`plutus-ledger-api/src/PlutusLedgerApi/V1/Value.hs:207`. (Optionally cite
`:410-411` where it actually belongs — the `assetClassValue` helper clause at
header lines 23–25; note LIMITATIONS.md's karda lane-uncertainty already uses
`V1/Value.hs:410-411` correctly for the gate helper, which confirms this is a
misplaced coordinate, not a fabrication.)

**Non-blocking observation (tidy, same revise pass):** LIMITATIONS.md karda
bullet 1 cites `KRD-15(5)/(6)` for the `valueSpent` / multi-asset `Value.geq`
gap. KRD-15(6) is mint/policy/redeemer inspection; the Value-relation gap sits
under KRD-15(5) (ledger traversal / value sums) or the KRD-15 preamble's
unsanctioned-residual clause. The recorded gap itself is substantively correct;
only the rule-id citation is imprecise.

## Class-by-class audit

### 1. Fidelity (blocking) — PASS

The source's on-chain subject is exactly `validate`
(TokenAccount.hs:127-129) with helper `accountToken` (:123-125), deployed via
`typedValidator` (`mkTypedValidatorParam`, :131-137) with `address` /
`validatorHash` (:138-142); datum and redeemer are both `()` (ValidatorTypes,
:76-79) and `validate` ignores both. Every policy-bearing element is traceable
or recorded:

- The one gate — `valueSpent (scriptContextTxInfo ptx) \`Value.geq\`
  accountToken account` (:129) — is quoted and its semantics read against the
  pinned dependency: `geq = checkBinRel (>=)` (verified at pinned
  V1/Value.hs:498-500; `checkBinRel` :485 "supplying 0 where a key is only
  present in one of them"); `valueSpent = F.foldMap (txOutValue .
  txInInfoResolved) . txInfoInputs` (verified at V1/Contexts.hs:267-269; the
  V2/Contexts.hs the source imports re-exports it, verified at
  V2/Contexts.hs:38; V2's own identical definition at :243-245);
  `accountToken = assetClassValue currency 1` → single-asset singleton
  (verified at V1/Value.hs:410-411).
- The gate is recorded as inexpressible on the locked surface (no input/value
  traversal, no asset-class membership, no Value relation — KRD-15(5);
  sanctioned TxInfo views per KRD-06) and the policy fails closed (`0b`) per
  KRD-17(b) with the required net-acceptance sentence: "strictly stronger —
  this artifact rejects every transaction; it accepts nothing the source
  accepts and nothing it rejects" (header lines 62-64; LIMITATIONS karda
  bullet 1). The fail-closed justification is sound: fail-open would authorize
  spending any account's outputs without its token — precisely the transition
  the validator exists to gate.
- Validator parameter `Account` (`accountOwner :: AssetClass`, :69) relocated
  into the decoded spending datum's single `accountOwner` field per KRD-19(3),
  disclosed as an instance/trust-model change (header lines 66-85; LIMITATIONS
  bullet 2) — the accepted CU-148 karda route (pilot-r1 ACCEPT). The lost
  per-account distinct-script-address deployment (:131-142) is explicitly
  recorded (LIMITATIONS bullet 3).
- Datum-shape deviation recorded: source datum `()` (:76-79), locked by
  `mustPayToTheScriptWithDatumInTx ()` (:149 — verified); the artifact requires
  a Just `AccountDatum` (LIMITATIONS bullet 4).
- Purpose never swapped: the catalogue row CC-0152 reads "Script purpose:
  Spending + minting" (`catalogue/tables/contract_catalogue.jsonl`). The
  module defines no minting policy of its own — `newAccount` mints via the
  separate Currency contract (`Currency.mintContract`, :226 — verified) — and
  the header (lines 87-97) plus LIMITATIONS (bullet 7) record this delegation
  and that minting is outside the sanctioned purposes (KRD-15(2)). The
  recording is honest and specific; judged adequate per the dual-purpose rule.
- Off-chain client machinery recorded untranslated with exact citations, all
  verified: endpoints/loop :106-121, payTx :145-149, pay :152-167, redeemTx
  :170-190, redeem :193-203, balance :207-214, newAccount :217-228, Data codec
  `makeLift`/`unstableMakeIsData` :230-231.
- No silent simplification found. The constant-`0b` body is itself the recorded
  posture, not a hidden weakening.

### 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned by the locked fixture
(`test/family/locked_fc01/family_vesting_claim.karda`, sha256
`ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` — verified,
matches style guide line 5), the Phase 8 authority, and the karda style guide:

- Slash comments throughout, all at line start or after whitespace (KRD-02).
- `imports:\`PlutusV3\`AccountDatumV1;` (line 99) — fixture:2 form, KRD-03(1) /
  KRD-14 (datum type from an imported module, `constrType` form per authority
  lines 947-953 — spot-checked). No datum-module files exist in-tree
  (`find . -name "VestingDatumV1*"` → none; the fixture's own `VestingDatumV1`
  appears only at fixture lines 2/11), so the "installed module set" resolution
  convention is exactly the fixture's own — consistent with accepted CU-148 /
  CU-019.
- `tokenAccountLogic:{[tx;datum] … 0b };` (lines 105-111) — named pure lambda
  (KRD-03(2)), Boolean atom `0b` (KRD-12); the adapter rejects non-Boolean
  policy results (authority lines 939-940 — spot-checked). Reject-all with
  export is a permitted KRD-17 posture and the exact shape of the ACCEPTED
  CU-019 karda pilot artifact (`0b` body + `imports:` + `spendingValidator` +
  `exportValidator`; pilot-r1 verdict ACCEPT, a6_confirmed true).
- `compiledValidator:PlutusV3.spendingValidator[AccountDatumV1.AccountDatum;
  tokenAccountLogic];` (lines 115-118) — fixture:10-13 form; the combinator
  states Spending purpose at the call site and owns decoding / required-Just
  datum / Boolean-to-Unit (authority lines 893-902, 934-935 — spot-checked).
- `PlutusV3.exportValidator[\`compiledValidator;compiledValidator];` (line 121)
  — fixture:16 form, explicit name-blind entry selection (KRD-05).
- No pre-lock leakage (no percent comments, no `plutus: v3` preamble, no
  `on Tag:` dispatch — KRD-01), no dossier/retired syntax (KRD-13), no invented
  glyphs, no embedded UPLC, no pseudo-imports (A7). Naming lowerCamelCase
  (KRD-11).

### 3. Idiomaticity (quality) — PASS

Layout mirrors the fixture part-for-part (provenance block → description →
`imports:` → policy lambda → combinator → export), in the register of the
accepted CU-148/CU-019 pilot artifacts and the same-wave CU-149 sibling.
Comments carry the mapping rationale and net-acceptance sentence per KRD-17.
No non-idiomatic-but-legal constructs found; no style rule violated.

### 4. Honesty (blocking) — PASS (with the class-5 citation correction above)

Every testable SOURCE.md / LIMITATIONS.md / header claim was audited against
reality: both sha256 digests re-computed and matching; ~20 line citations
against TokenAccount.hs and the pinned plutus tree re-verified (all exact
except F-1); the `geq` vacuous-true edge note (LIMITATIONS lane uncertainties)
matches the pinned source comment at V1/Value.hs:499 and its unreachability
reasoning is correct (right operand is a nonzero singleton); the V2 re-export
claim verified at V2/Contexts.hs:38. No overstated fidelity (the artifact
claims strictly-stronger acceptance, which `0b` delivers), no missing
limitations (inexpressible gate, relocation, datum-shape deviation, deployment
property, off-chain machinery, minting delegation all recorded), no fake
verification data (VERIFICATION.md reproduced byte-identically, below). The
header date 2026-09-24 (lane authoring) vs SOURCE.md translation date
2026-09-26 (controller assembly; W2 authoring commit 908fdbacc landed
2026-09-26 13:48 +0900) is consistent with the pipeline, not a discrepancy.

### 5. License/provenance (blocking) — FAIL → F-1 (repairable)

A1 header block otherwise complete and verified: unit-id, corpus-row CC-0152,
source-repo, source-commit `dbafa0ff…`, source-path, source-sha256 (verified),
license Apache-2.0 (verified: pinned repo `LICENSE` reads "Apache License
Version 2.0, January 2004"), purpose spending, base-commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`, date, lane `w2-cu-0152-karda`
(KRD-19(2) unit-based form), `reviewer: queued` — correct for a first review
round (KRD-19(1)). Sole defect: the F-1 mis-cited coordinate at header line 28.

### 6. Parse evidence (blocking) — PASS; A6 confirmed

VERIFICATION.md karda entry (lines 32-35): command `dune exec karda -- check
<artifact>` (executed via `_build/install/default/bin/karda`), exit 1,
mechanical state `parse-rejected-route-prelock`, diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`.

Reproduced by this reviewer from `/Users/angerman/Projects/zw3rk/cabol`:

- `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.karda`
  → exit 1, output `karda syntax line 1, column 1-line 1, column 1: unexpected character`
- Baseline: `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
  → exit 1, identical diagnostic (pre-lock route rejects the locked fixture, as
  the style guide's verification note records).

Every locked-surface form the artifact uses is authority-sanctioned (class 2
above) and the failure is reproduced and logged → **a6_confirmed: true**. The
rejection is route-baseline evidence, not an artifact defect.

## Checks run (all executed by this reviewer in this session)

1. `shasum -a 256 <artifact>.karda <corpus TokenAccount.hs>` →
   `e2cefe7412b4a3e2b58384f5ab0777c5a28bc45a7644f59dbe679e260cbf8303` (matches
   the ask) and `36e2fd34bfd34a5a481e10390d750b3222e8ea0f14634069a85e76b47dc222c2`
   (matches SOURCE.md:9, artifact header :6, the ask).
2. Source `TokenAccount.hs` read IN FULL (232 lines); corpus is read-only, no
   corpus code executed.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` →
   `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` (matches
   style guide line 5); fixture read in full.
4. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic as
   above (reproduces VERIFICATION.md:32-35 byte-identically).
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, identical diagnostic (route baseline).
6. Pinned plutus `c3077e3665ff` lookups (grep/sed, read-only):
   V1/Value.hs `newtype AssetClass` :207; `assetClassValue` :410-411;
   `checkBinRel` :485; `geq = checkBinRel (>=)` :498-500 (vacuous-true comment
   :499); V1/Contexts.hs `valueSpent` :267-269; V2/Contexts.hs re-export :38,
   own definition :243-245.
7. Phase 8 authority spot-checks (`sed` on
   `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`):
   lines 947-953 (locked `constrType` form), 893-902 (combinator owns purpose /
   decode / datum / Boolean-to-Unit; name-blind registration), 934-940
   (required-Just tag-0 one-field datum; adapter rejects non-Boolean policy),
   1267-1269 (frozen extension list module/imports:/constrType/cast/
   spendingValidator/exportValidator).
8. Precedent reads: CU-148 karda artifact + pilot-r1 dossier (ACCEPT —
   datum-relocation route); CU-019 karda artifact + pilot-r1 dossier (ACCEPT,
   a6_confirmed true — the `0b` reject-all-with-export + datum-module shape);
   CU-084 karda artifact + pilot-r1 dossier (ACCEPT — no-export posture);
   CU-149 karda (same-wave sibling, same shape, under review).
9. Catalogue row: `grep "CC-0152" catalogue/tables/contract_catalogue.jsonl` →
   "Script purpose": "Spending + minting" (dual-purpose recording audited).
10. License: pinned repo `LICENSE` head → "Apache License / Version 2.0,
    January 2004".
11. Sibling w2-r1 dossier (CU-152 cabol) read for dossier-format and
    identity-block convention only — reviewer output, not translator
    self-report; my verdict derives from the artifact, source, authorities and
    rubric.
12. W2 authoring commit date: `git log -1 --format="%ci %h %s" 908fdbacc` →
    2026-09-26 13:48:55 +0900 (read-only; no branch switch, no add/commit).

## What I did NOT check

- The `AccountDatumV1` module text — deferred to the controller's module
  resolution per the recorded convention; verified only that no datum-module
  files exist in-tree and that the fixture resolves `VestingDatumV1` the same
  way.
- The campaign's mechanical 120/120 A1 sweep (controller gate, recorded in
  commit 908fdbacc) — not re-run at scale by me; I reproduced the karda row's
  own parse run instead (check 4).
- The other four languages' artifacts of this unit (sibling reviewers' lanes);
  the cross-language posture divergence noted in the adabasic lane's
  uncertainties (pascard/cardalog fail-open vs adabasic/karda fail-closed) is
  per-language ladder law (KRD-17) and controller reconciliation, not scored
  here. For karda specifically, KRD-17(b) fail-closed is the sanctioned rung:
  rung (a) has no expressible subset (the single leg needs `valueSpent` +
  `Value.geq`; no signature/deadline/state leg exists), and rung (c) is
  reserved for no-op-ish source accepts, which this token gate is not.
- The translator's self-report — not in the repo; never requested, never
  reconstructed (plan §9 bias control).
- No builds run (`dune build`/`make` prohibited by the ask; the installed
  `_build/install/default/bin/karda` was present and used directly). No writes
  outside this dossier directory; no ledger files touched.
