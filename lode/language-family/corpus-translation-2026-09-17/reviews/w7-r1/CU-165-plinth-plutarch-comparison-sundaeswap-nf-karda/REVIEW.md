# W7 r1 senior review — CU-165-plinth-plutarch-comparison-sundaeswap-nf x karda

- **Verdict: ACCEPT** (accepted-pending-route: a6_confirmed true and the base-commit route rejects)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date
  2026-09-30; W7 review round 1 (campaign plan T-21); campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.karda`
  (sha256 `751b25b0e43b63c9468586b3900474114f07805b89cacd69aed333f7cad494c0`, verified this session
  by my own `shasum -a 256` — matches the ask and coverage.jsonl).
- **Source of record:** `repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Settings/Contracts/Settings.hs`,
  read in full (423 lines); sha256 `b99020a6d45abd1c1330602d1822e06848607a8218dcfe4cc59db288d26a2e34`
  verified this session by my own `shasum -a 256`. Corpus row CC-0165 (units.jsonl row read),
  category Protocol NFT minting, license BSD-3-Clause per the corpus row; the W7 user-ruling
  promotion caveat is disclosed in LIMITATIONS and corroborated by the pinned repo's
  `plinth-plutarch-paper-code.cabal:5` `license: BSD-3-Clause` (checked this session) — I judged
  the disclosure per the ask; the license question itself was settled by the user on 2026-09-30.
- **Companions audited (none credited as proof):** unit SOURCE.md, LIMITATIONS.md, VERIFICATION.md;
  cross-file pins `src/Settings/Types/SettingsState.hs` (sha256
  `cfe2642dd2a7a85a782445c531ad16cbc35b4109b4cb63fac0e07f0d8592a3ca` — verified) and
  `src/Settings/Contracts/SettingsPlinth.hs` (sha256
  `51ddf81480f717450ee4be763dcaed0609920f468c56461afdf8ecac148400ea` — verified), both same commit.

## Rubric scoring

### 1. Fidelity — PASS (blocking)

Every policy-bearing literal, branch, operator and state transition of the source is either
rendered as one of the eleven kernels / the exported policy, or recorded as a gap with accurate
line cites. I checked the artifact's source-line citations against the pinned files I read in
full; all were accurate, including: mkSettingsValidator dispatch (:408-422; PSpendingScript
:412-418, PMintingScript :419-421, else perror :422), the spending continuation legs
(own-input :135-150, head output :174-179/:304, addresses :299-300/:305/:312,
value-minus-lovelace :160-171/:308, no-mint :181-184/:309-310, output datum :152-158/:307),
the redeemer dispatch (:316-323) and both admin-update field-hold sets (settings: multisig :218
+ 3 unchanged fields :219-225; treasury: multisig :269 + 9 unchanged fields :270-288 — 3+9+2
multisigs = the datum's twelve fields, no field silently dropped), and the mint conjuncts
(exactly-one walk :329-358 with `TokenName "settings"` :387 and quantity `1` :348, boot-UTxO
consumption :389-396, settings-output scan :360-380/:397-398).

The kernels against their sources (every comparison's operand order checked against the source):

- `keySigns` (`key in signatories`) — plistElem's head-then-tail walk (:37-42) used at :91-92 is
  membership; flattening disclosed, operands relocated by parameter (key sits inside the datum's
  MultisigScript tree).
- `allHold` (`&/subSatisfied`) — plistAll :44-50 (AllOf :93-96); source empty base True (:49)
  recorded, `&/` empty-vector behavior claimed unattested — honest.
- `anyHold` (`count:+/subSatisfied; found:count>=1`) — plistAny :52-58 (AnyOf :97-100); source
  empty base False (:57) matches count 0 → not >=1. KRD-08 threshold idiom.
- `countSatisfies` (`required<=count`) — AtLeast :101-106 keeps the source's own operand order
  (`prequired #<= plistCount…` :102-106).
- `beforeHolds` (`finiteUpper<=timeLimit`) — Before :107-116, inclusive arm `hi <= time` :114
  exact (twin SettingsPlinth.hs:92 `hi <= time` verified); exclusive :115 and non-finite-False
  :116 disclosed rather than claimed.
- `afterHolds` (`timeLimit<=finiteLower`) — After :117-126, inclusive `time <= lo` :124 exact
  (twin :96 verified).
- `credInWithdrawals` (`scriptCred in withdrawalCreds`) — ScriptWit :127-129 / ppairsHasKey
  :70-78 flattened to membership; credential rebuild at :128 attributed to boundary machinery.
- `fieldUnchanged` (`outField=inField`) — output on the left exactly as the source
  (`outStakingKeys #== psdAuthorizedStakingKeys` :219-221, :270-278).
- `entryIsSettingsToken` (`csMatches&tnMatches`, `csTn&qtyIsOne`, `entryQty=1`) — the per-entry
  decision :345-348; the exactly-one structure (:333-336, :341-344, :352, :357-358) recorded as
  the list-walking gap, `TokenName "settings"` :387 relocated by parameter with the KRD-12
  unfrozen-byte-literal gap recorded.
- `bootRefSpent` (`bootRef in inputRefs`) — spendsBootUtxo :389-396 / plistAnyInput :186-192
  flattened to membership; TxOutRef-literal unfrozen spelling recorded (KRD-15(1)).
- `outputIsSettings` (`outScriptCred=ownPolicyId`) — pfindSettingsOutput :360-380's
  credential-equality core (:367-369); the POutputDatum inspection (:370-375) recorded as
  constructor-inspection gap (KRD-15(4)).

Purpose never swapped: the dual-purpose source is translated to its expressible purpose — the
spending endpoint takes the locked `spendingValidator` entry; the mint endpoint records the gap
and registers no entry, per KRD-15(2) (no minting combinator in the frozen extension list —
verified against PHASE8-DESIGN-ACTIONS.html lines 1266-1270) and the CU-161 wording (registering
a spendingValidator for the mint leg would swap purpose and fabricate a required-Just spent
datum). The recording is thorough: header purpose token, purpose-mapping paragraph, LIMITATIONS
karda first bullet, and SOURCE.md all state it consistently. Net acceptance relations stated per
KRD-17 in both places: spending strictly stronger (0b rejects everything), mint neither weaker
nor stronger (no entry). The fail-closed posture is justified: no acceptance leg of the spending
endpoint is expressible (the signature cores' key hashes sit inside the datum's multisig tree;
unchanged-field/value/no-mint/output-datum legs have no sanctioned views) — unlike CU-164, which
had one expressible require; here a bare-`0b` policy is the correct KRD-17(b) rung and is
accepted precedent (CU-017 `.karda` — accepted karda cell — has the identical
`Logic:{[tx;datum] … 0b };` + `spendingValidator` + `exportValidator` shape; verified this
session). bootUtxo's non-relocation is argued (datum relocation circular: the datum is created by
the bootstrap tx the gapped mint endpoint gates) and recorded — KRD-19(3)'s escape clause.

### 2. Surface legality — PASS (blocking)

The code surface is: the 12-key provenance header as slash comments (KRD-02, one `/` per line,
keys complete and in canonical order); `imports:`PlutusV3`SettingsDatumV1;` (fixture:2 form; the
`<X>DatumV1` naming is the campaign's standing convention — dozens of accepted artifacts carry
bespoke datum-module imports, and CU-164's r2-accepted header uses the identical "resolved from
the installed module set" wording with the field-type gap recorded, as here); eleven q lambdas
`name:{[p;…] … };` (fixture:3-7; freeze list "lambdas", authority lines 1266-1269); `binding:expr;`
semicolon sequencing; membership `in` (fixture:4); `+/` and `&/` reductions (LD-K1 supplemental
fragment, authority lines 878-880); comparisons `<=`, `>=`, `=` (fixture:5; `<=` attested in many
accepted artifacts — e.g. CU-010/CU-011/CU-014/CU-022/CU-026/CU-162/CU-166 — identifier=identifier
equality attested in accepted CU-060/CU-085/CU-088/CU-160/CU-228/CU-229); scalar `&` conjunction
(accepted CU-166 `.karda:121` `abstain:outer&inner`); integer literal `1` and Boolean atoms
(KRD-12); the `spendingValidator[SettingsDatumV1.SettingsDatum; settingsLogic]` combinator and
`exportValidator[`compiledValidator;compiledValidator];` in the fixture's exact shapes
(fixture:10-13, :16), export as the file's last form (KRD-01). Multi-parameter lambdas (up to 5
params) are accepted precedent (CU-060 5-param, CU-088 9-param). No invented syntax, no pre-lock
vocabulary (`plutus: v3`, percent comments, `on Tag:`, dot paths), no dossier algebra, no
cross-language leakage, no fabricated literals (KRD-12/A7).

Route behavior is not the legality test (per the ask): at the base commit the route speaks the
pre-lock surface. I reproduced `_build/install/default/bin/karda check <artifact>` → exit 1,
`karda syntax line 1, column 1-line 1, column 1: unexpected character` — identical to the locked
fixture itself and to the accepted CU-164 artifact (both reproduced this session), so the
rejection is the expected locked-surface evidence, not an artifact defect. A6 both conditions
hold: (a) every locked-surface form used is authority/fixture/style-guide sanctioned (above);
(b) the parse failure is reproduced here and logged in VERIFICATION.md.

The one novel arrangement — kernel records combined with an exported entry — is disclosed
in-artifact ("Arrangement disclosure for review", artifact :150-158). I verified the disclosure's
factual claim by sweeping all 154 karda artifacts: only CU-043/045/046/118/134 (plus this one)
have both >1 lambda and an entry, and all five others are `authored-pending-review` W7 siblings —
no accepted artifact combines them, so the claim is true. Each constituent form is individually
sanctioned and the four-part fixture order is kept (imports :160, policy lambda :322-324,
combinator :332-335, export :338); the composition is the source's own dual-endpoint shape
(spending exportable + mint not statable), per KRD-18's disclosure discipline. Not a legality
violation.

### 3. Idiomaticity — PASS (quality)

Reads like the campaign's established corpus-karda register: kernel-per-source-function with
line-cited mapping comments (CU-161/CU-162 style), lowerCamelCase kernel and entry names with
short lowercase per-leg boolean bindings (`signed`, `hold`, `found`, `count`, `enough`,
`present`, `unchanged`, `spent` — KRD-11), four-part skeleton order, export last. Two
non-blocking observations for the record: (a) LIMITATIONS' karda section condenses the six
spending-envelope legs (own input, head output, addresses, value-minus-lovelace, no-mint, output
datum) into the single fail-closed bullet, where the pascard sibling itemizes them — the artifact
header itself carries the full per-leg itemization with line numbers (:64-79), so the rubric's
"traceable in the artifact or recorded in LIMITATIONS.md" standard is met; (b) the kernel block
necessarily reads denser than FC00–FC07 (eleven kernels for a 423-line dual-endpoint source) —
that is the corpus-kernel convention, not a deviation from it.

### 4. Honesty — PASS (blocking)

Every testable claim I audited held: source and both sibling-file sha256s verified by my own
shasum runs (values above); the .cabal `license: BSD-3-Clause` corroboration is real (:5);
SettingsState.hs pins (MultisigScript tags 0-6 at :37-46, Before/After at :32-33, SettingsDatum
twelve fields in order at :52-65/:181-194, redeemer tags 0/1 at :75-84) all match the file;
SettingsPlinth.hs pins (multisigSatisfied :76-99 with inclusivity arms at :92/:96,
checkSettingsAdminUpdate :131-159, checkTreasuryAdminUpdate :165-216, settingsValidator :222-252,
mintsExactlyOneToken :258-288, settingsMintValidator :302-314, plinthSettingsScript :339-341) all
match; the PHASE8 freeze-list citation (lines 1266-1270) matches the authority; "no accepted
karda artifact to date combines kernel records with an exported entry" verified true (sweep
above); the `&/`-empty-unattested and raw-bound (pre-lock `t+1ms` normalization vs source raw
destructure) caveats are stated as caveats, not claims; the parse gate's "not run by the lane"
disclosure is honest and the controller's VERIFICATION.md entry matches my own reproduction
exactly. No overstated fidelity, no missing limitation, no fabricated verification data. The
twelve-field datum record is honest about its own uncertainty (only PubKeyHash/POSIXTime
fixture-attested; CU-164/CU-207/CU-144 precedents cited).

### 5. License/provenance — PASS (blocking)

All twelve A1 header keys present and correct (unit-id, corpus-row CC-0165, repo, commit
e2153266…, path, source sha256 b99020a6… — verified, license BSD-3-Clause, base-commit 2c2700d…,
date 2026-09-30, lane w7-cu-0165-karda matching the unit-based lane convention of accepted
CU-164 `w1-…`/CU-162 `w5-…`, purpose). Reviewer field reads `queued` — correct for a first-round
artifact (this is r1; no earlier review round exists per review-log.jsonl). SOURCE.md carries the
full block plus the per-language purpose records; the W7 license caveat is disclosed in
LIMITATIONS rather than papered over. No GPL/AGPL hygiene issue (BSD-3-Clause, user-promoted row
with the promotion recorded in units.jsonl).

### 6. Parse evidence — PASS (blocking)

VERIFICATION.md karda section records the mechanical gate: command via the snapshot binary, exit
1, mechanical state `parse-rejected-route-prelock`, first diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character` — I reproduced the run
myself (`_build/install/default/bin/karda check <artifact>` from the repo root): exit 1, byte-
identical diagnostic. The binary was present and runnable; no stale/missing-executable issue was
encountered (and builds are forbidden to me, so none were attempted).

## Checks run (all this session)

1. `shasum -a 256` on the artifact, the pinned source, SettingsState.hs, SettingsPlinth.hs, the
   locked fixture, and PHASE8-DESIGN-ACTIONS.html (all match their cited values; fixture
   `ad279f33…`, authority `454ed2ab…` match the style guide's pins).
2. Read in full: Settings.hs (423 lines), SettingsState.hs (219 lines), the artifact (339 lines),
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md, the locked fixture, REVIEW-RUBRIC.md,
   sections/karda.md; targeted reads of PHASE8-DESIGN-ACTIONS.html (Karda actions §, freeze list,
   foreign-rejection table), CU-161/CU-162/CU-164 precedent artifacts, CU-017's policy body.
3. `_build/install/default/bin/karda check` on: the artifact (exit 1, diagnostic above), the
   locked fixture (exit 1, same diagnostic), CU-164's accepted artifact (exit 1, same diagnostic).
4. Precedent sweeps over examples/corpus-idiomatic/cardano-2026-08-29/*/*.karda: kernel+entry
   composition (only W7-pending siblings), `<=`/`=`/scalar-`&`/multi-param attestation in
   accepted cells; review-log.jsonl and coverage.jsonl (read-only) for CU-084/201/164/162
   acceptance and this cell's `authored-pending-review` state.
5. units.jsonl CC-0165 row read (W7 subject pin to Settings.hs per T-27; license promotion note).
6. grep of the pinned repo's .cabal for the license corroboration.

## What I did NOT check

- Did not run `dune build` or `make` (forbidden by the ask); no missing-executable situation
  arose.
- Did not verify the controller's parse-gate runs for this unit's other four languages (cabol,
  pascard, adabasic, cardalog cells) — out of scope for this karda-cell review; their VERIFICATION
  entries are recorded but unproven here.
- Did not re-adjudicate the W7 row selection / T-27 subject pinning (user settled the license
  question 2026-09-30; the subject disclosure was judged per KRD-18 and is consistent).
- Did not attempt to resolve whether a product `SettingsDatumV1` module exists beyond campaign
  convention: no product module tree exists for ANY `*DatumV1` name (including the fixture's
  `VestingDatumV1`) in src/ — the "installed module set" phrasing is the campaign's standing,
  disclosed convention (CU-164 r2-accepted with identical wording), recorded here as an
  observation, not a finding.
- Unit-level posture divergence across this unit's five languages (cabol/pascard render the mint
  leg; adabasic/karda render the spending leg fail-closed; cardalog renders neither) — per the
  ask this is a controller reconciliation item, not a per-cell defect; each cell's subject choice
  is individually disclosed in its own header/SOURCE.md.
- The translator's self-report is not in the repo and was neither requested nor reconstructed
  (plan §9 bias control); SOURCE.md/LIMITATIONS.md claims were audited against reality only.

## Verdict

ACCEPT — accepted-pending-route (a6_confirmed true: every locked-surface form sanctioned, parse
failure reproduced and logged). Zero blocking findings across the six rubric classes; the two
class-3 observations above are non-blocking and require no revise round.
