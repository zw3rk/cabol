# Senior review — CU-014-cardano-foundation-template-decentralize × karda (W3 round 1)

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes. The pre-lock route rejects the artifact at the campaign base
commit with the identical diagnostic it gives the locked fixture itself (both
reproduced by this reviewer, §6), so the controller-side recording is
**accepted-pending-route** per rubric §5 and the ask's verdict law.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-014-cardano-foundation-template-decentralize/CU-014-cardano-foundation-template-decentralize.karda`
- **Reviewer:** moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); W3 review round 1 (campaign plan T-21)
- **Review date:** 2026-09-27
- **Campaign base commit:** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present: `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`)
- **Corpus source of record:** `decentralized-identity/fullstack/DecentralizedIdentityValidator.scala` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, sha256 `8f13588e07f114d82fcf13b90438d33da2510f2e51e988df6dbe550292d36e57` — **re-verified by this reviewer** (`shasum -a 256` on the local pinned checkout matches the expected value exactly). Read in full (385 lines).
- **Artifact sha256:** `58889b81e58e634aa079a9869135b4935f922a86f96fa9e5a3bf1fb283f4df95` — matches the ask's expected value (`shasum -a 256`, same command line).

## 1. Fidelity (blocking) — PASS

The source (read in full) is a dual-purpose `DataParameterizedValidator`: mint
endpoint `mint` (`DecentralizedIdentityValidator.scala:84-253`) over
`MintAction` (:38-43) and spend endpoint `spend` (:257-346) over `SpendAction`
(:45-49). The artifact translates the expressible purpose (spending) and
records the mint endpoint as contract-not-code — the disposition the ask's
class-1 law explicitly permits for dual-purpose sources when honestly recorded.
The recording was audited line by line:

- Every source line citation in the artifact header was checked against the
  source and is accurate: `mint` :84-253 ✓, `MintAction` :38-43 ✓,
  `spend` :257-346 ✓, `SpendAction` :45-49 ✓, prefix scheme comment :51-61 ✓,
  token-name helpers :68-80 ✓, `IdentityDatum(ownerPkh)` :16 ✓,
  non-transferability comment :58-61 ✓ (source :59-61), CreateIdentity
  seed-TxOutRef :89-91 ✓, mint-exactly-one/only :108-116 ✓, AddDelegate
  :118-171 ✓ (owner signature :126-129 ✓, delegation output legs :136-150 ✓,
  self-delegation note :152-155 ✓, mint legs :157-171 ✓), PublishAttribute
  :173-244 ✓ (anti-forgery token-holding leg :186-196 ✓, delegate signature
  :199-202 ✓, validity window :205-206 / :208-211 ✓, attribute output legs
  :214-228 ✓, mint legs :230-244 ✓), Burn all-negative :246-251 ✓,
  TransferOwnership :271-307 ✓ (owner :280-283 ✓, new owner :285-289 ✓,
  return legs :292-307 ✓), RevokeDelegate :309-326 ✓ (burn -1 :322-326 ✓),
  RevokeAttribute :328-344 ✓ (burn -1 :340-344 ✓), `findTokenWithPrefix`
  :353-367 ✓, `findIdentityOwner` :370-384 ✓.
- The claim that only the mint endpoint reads the validator parameter is true:
  `param.to[TxOutRef]` appears only at source :89; `spend` (:257-346) never
  references `param`. The seed-parameter gap is correctly recorded as riding
  the mint endpoint (artifact :66-70; LIMITATIONS.md karda bullet 2).
- The one leg with a locked spelling — TransferOwnership's current-owner
  signature (:280-283), signatory membership per KRD-10 — is correctly
  identified, and the fail-closed reasoning is sound: alone it would accept
  owner-signed spends lacking the new-owner countersignature (:285-289), the
  script-address token return (:292-301) and the updated inline datum
  (:303-307) — unverified state transitions, the exact KRD-17(b) trigger.
- Posture and net acceptance relation: `identitySpendLogic:{[tx;datum] 0b };`
  (artifact :132-134) admits nothing; "strictly stronger — accepts nothing the
  source accepts and nothing it rejects" (artifact :106-110; LIMITATIONS.md
  karda bullet 12) is the correct direction and the KRD-17-required net
  relation sentence is present in both places.
- Datum recording: `IdentityDatum` is a single-field case class deriving
  `ToData` (source :16) → Constr 0, one field — the header's "constrType tag 0
  … wire position 0" (artifact :112-116) matches. `DelegationDatum` (:19-26)
  and `AttributeDatum` (:29-34) ByteString fields correctly recorded as having
  no attested `constrType` spelling (KRD-14's attested vocabulary is
  `PlutusV3.PubKeyHash`/`PlutusV3.POSIXTime`); the boundary-reject consequence
  (artifact :120-123) is internally consistent with the combinator fixing one
  datum type.

Informational (not findings): (i) the `policyId` derivation from the spent
input's script credential (source :264-268) is not separately enumerated in the
karda LIMITATIONS section, but its `_ => fail` arm is unreachable defensiveness
(a spending validator's own input carries the script credential by ledger
construction), the ownRef recovery is recorded as combinator-owned (artifact
:136-139), and every leg consuming `policyId` is individually recorded; (ii)
the header's "KRD-16 would keep >=" (artifact :83-85) stretches KRD-16's
helper-pinned scope slightly — the source :206 fence is a raw `>=`, not a
named helper — but the conclusion equals plain fidelity and concerns an
unmapped leg; harmless.

No silent simplification found; purpose not swapped.

## 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned by the locked fixture
(`test/family/locked_fc01/family_vesting_claim.karda`, sha256
`ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` — matches
the style guide's recorded value) and the karda style authority:

- Slash comments only, `/` at line start (KRD-02; fixture:1) — the lone `/`
  separator line (artifact :105) matches accepted pilot usage
  (`CU-201-nft-mint.karda:23`). No percent comments, no pre-lock preamble.
- `imports:`PlutusV3`IdentityDatumV1;` (artifact :125) — KRD-03(1)/KRD-14;
  fixture:2 pattern (`imports:`PlutusV3`VestingDatumV1;`). The datum-module
  stand-in is disclosed in the header (artifact :112-123), LIMITATIONS karda
  bullet 11, and lane uncertainty 1 — not a pseudo-import (A7).
- `identitySpendLogic:{[tx;datum] 0b };` (artifact :132-134) — KRD-03(2) named
  pure lambda; Boolean atom result `0b` satisfies KRD-04's Boolean-result
  contract; the reject-all constant body is the KRD-17-sanctioned posture
  ("reject-all as a policy lambda that never admits"). Accepted precedent with
  the identical shape: W2 `CU-033-…-storage-aike.karda` (policy lambda
  `{[tx;datum] 0b }` + `spendingValidator` + `exportValidator`), reviewed
  **ACCEPT, a6_confirmed true** at
  `reviews/w2-r1/CU-033-cardano-foundation-template-storage-aike-karda/REVIEW.md`.
- `compiledValidator:PlutusV3.spendingValidator[IdentityDatumV1.IdentityDatum; identitySpendLogic];`
  (artifact :140-143) — KRD-03(3); fixture:10-13.
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
  (artifact :146) — KRD-03(4)/KRD-05; fixture:16.
- No invented syntax (no dossier algebra, no glyph/Unicode, no `on Tag:`
  dispatch, no dot paths, no nested `tx`validity`from` misreading — KRD-06/13),
  no cross-language leakage (no COBOL/Pascal/Prolog/AdaBasic vocabulary), no
  embedded UPLC, no identity literals (KRD-12 open decision respected).
- W3-specific mint-form check: not applicable — the artifact uses no FC04 mint
  forms and no `plutus v3` pragma (the mint endpoint is contract-not-code).

## 3. Idiomaticity (quality) — PASS

The artifact models the locked fixture's four-part skeleton exactly (comment
header, `imports:`, named policy lambda, combinator, export — KRD-01/KRD-03)
and cites the chosen layer ("translated onto the locked Karda surface",
artifact :15-16). Bindings are lowerCamelCase (`identitySpendLogic`,
`compiledValidator`, KRD-11); entry registration is the explicit two-argument
form (KRD-05). Header/limitations conventions (fail-closed posture with net
relation sentence, contract-not-code mint recording, datum-module stand-in
disclosure) match the accepted W2 precedent (CU-033) and the unit's own
siblings. No non-idiomatic-but-legal constructs found.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was
audited against reality; none were credited as proof:

- SOURCE.md karda block: artifact path exists ✓; "Purpose (header): spending"
  matches artifact :8 ✓; provenance fields match the header ✓ (hashes
  re-verified by this reviewer, §0).
- LIMITATIONS.md karda bullets 1–13: each gap claim spot-verified against the
  source lines it cites (see §1) and against the style guide's KRD-15
  unsanctioned-view list — the redeemer-ABI, output/value, mint-field,
  reference-input, blake2b_224 and validity-upper-bound gaps are all real
  surface limitations, not invented excuses. The claim "PasCard/AdaBasic
  siblings and twin CU-013 export a spending entry typed by the identity
  datum" (lane uncertainty 2) was spot-checked: the `.abas` sibling declares
  `purpose: spending` (:8) and `VALIDATOR Identity` (:83); the `.pascard`
  sibling declares `purpose: spending` with a spending entry; CU-013 `.karda`
  exports `spendingValidator[IdentityDatumV1.IdentityDatum; …]`.
- VERIFICATION.md karda block: reproduced exactly by this reviewer (§6).
- No overstated fidelity (the artifact accepts strictly less than the source
  and says so), no missing limitation this reviewer could identify, no fake
  verification data.

## 5. License/provenance (blocking) — PASS

Artifact header (:1-12) and SOURCE.md carry: unit id `CU-014-…` ✓, corpus row
`CC-0014` ✓, repo `cardano-foundation/cardano-templates` ✓, pin
`cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓, path ✓, source sha256 ✓
(re-verified), license `MIT` ✓ (corpus row, per the ask), base commit
`2c2700dc…` ✓ (exists), date `2026-09-27` ✓, lane `w3-cu-0014-karda` ✓ —
matches the accepted unit-based convention (`w2-cu-033-karda`,
`w2-cu-006-karda`, `w3-cu-0016-karda`; KRD-19(2)). Reviewer field reads
`queued (a senior review is pending; you never self-accept)` — correct for a
first review round per the ask and KRD-19(1) (never self-filled).

## 6. Parse evidence (blocking) — PASS, reproduced

VERIFICATION.md records: command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`, snapshot copy), exit 1,
mechanical state `parse-rejected-route-prelock`, diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`.

This reviewer reproduced the gate with the ask's named command from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-014-cardano-foundation-template-decentralize/CU-014-cardano-foundation-template-decentralize.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Baseline control — the locked fixture itself fails identically at this base
commit, confirming the route speaks the pre-lock surface and the rejection is
route-register evidence, not a legality defect:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

**A6 determination: confirmed.** Every locked-surface form the artifact uses is
authority-sanctioned (§2: fixture :1-16 forms, KRD-03/04/05/07/14/17) and the
parse failure is reproduced here and logged in VERIFICATION.md. Recording:
**accepted-pending-route**.

## Checks run (this session)

1. `shasum -a 256 <artifact>` → `58889b81e58e634aa079a9869135b4935f922a86f96fa9e5a3bf1fb283f4df95` — matches ask.
2. `shasum -a 256 <corpus source scala>` → `8f13588e07f114d82fcf13b90438d33da2510f2e51e988df6dbe550292d36e57` — matches ask/SOURCE.md/header.
3. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic.
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` — matches style guide.
6. `shasum -a 256 lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` → `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` — matches style guide's recorded value.
7. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`.
8. Read in full: the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, the corpus source (385 lines), `sections/karda.md`, REVIEW-RUBRIC.md, the locked fixture, precedents CU-013/CU-033/CU-084/CU-201 `.karda`, the w2-r1 CU-033 karda review dossier, W2/W3 selection files; spot-checked sibling `.pascard`/`.abas` headers and the twin CU-013 `.karda`.

## What I did NOT check

- The translator's self-report — not in the repo; per plan §9 bias control it
  was not requested or reconstructed.
- The body of the `IdentityDatumV1` module — datum-module products do not
  resolve at the base commit; the stand-in is disclosed (artifact :112-123,
  LIMITATIONS lane uncertainty 1) and is controller integration business.
- The `dune exec karda -- check` spelling of the gate as logged in
  VERIFICATION.md — the ask names the installed-snapshot command, which is
  what I ran; no build was performed (per ask law).
- The corpus checkout's git metadata (read-only corpus; content hash verified
  instead).
- coverage.jsonl's lane row for this unit — the ledger file was not located
  under the campaign directory; the lane-id convention was instead verified
  against accepted W2/W3 artifact headers.
- The unit's other-language artifacts and companions beyond the spot checks
  recorded in §4 (they are other dossiers' subjects).

## Reviewer identity

moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning
max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md).
W3 review round 1 (campaign plan T-21). Review date 2026-09-27. This reviewer
is not the authoring lane and has not modified the artifact or any campaign
ledger; the only writes are this REVIEW.md and SHA256SUMS in this dossier
directory.
