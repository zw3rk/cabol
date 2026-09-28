# Senior review — W4 round 1 — CU-132-cardano-options-catalyst-milestone × karda

- **Verdict: ACCEPT** (accepted-pending-route per A6; a6_confirmed = true)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted.
- **Date:** 2026-09-28 (review performed 2026-09-29 session)
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W4 review round 1
  (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.karda`
  (sha256 `a25353f660fb35c8a8c3434c7c89b83774eb4840319aa32a6066be54b5b3ca74`, verified —
  matches the ask's expected hash).
- **Corpus source of record:** repo `geniusyield/cardano-options-catalyst-m2`, commit
  `5becc49909e32187a59f883ccde5e55d1fd388a5`, path `aiken/options/validators/option.ak`,
  sha256 `fd2a8709ea08b739f701849fb6f2481b5747d279778ec2f82d596f98688db25b` — verified by
  me (`shasum -a 256` on the local corpus copy, output matches), read in full (430 lines).
- This verdict covers the **karda artifact only**. SOURCE.md/LIMITATIONS.md/VERIFICATION.md
  sections for the four sibling languages were not audited beyond confirming they do not
  contradict the karda rows.

## Six scored classes

### 1. Fidelity (blocking) — PASS

The source is a dual-validator file: `option_spend` (option.ak:131-333, SPENDING,
Execute/Retrieve/CancelEarly) and `option_mint` (option.ak:351-429, MINTING). The artifact
renders the spending endpoint and carries the minting validator as recorded contract —
purpose not swapped; the expressible purpose is stated in the header
(`CU-132-...karda:8` "purpose: spending/minting (only the spending endpoint renders)") and
the dropped face is disclosed with its full policy
(`CU-132-...karda:109-128` — every option_mint leg with correct source line refs:
option_name derivation 352-354, minted_amount 357-358, burn-always 361-362, input consumed
380-382, deposit address 364-369 + find_deposit 385-386, datum checks 389-396, NFT and
deposit sufficiency 399-411, positive mint 413-414, else(_) fail 426-429) and in
LIMITATIONS.md karda :66. This is the KRD-15(2)/KRD-17 no-minting-combinator disposition.

Every policy-bearing element of `option_spend` is traceable or recorded. Line-ref
spot-checks (all against my full read of option.ak): arm ranges Execute 168-264, Retrieve
269-296, CancelEarly 301-326 ✓; find_deposit 71-76 ✓; validity helpers 55-60 / 63-68 ✓;
token burn 180-181 ✓; NFT-in-deposit 184 ✓; same_datum 187-194 ✓; deposit/ADA caps
197-212 (header's "any lovelace taken allowed only when deposit or payment is the ADA
sentinel" correctly folds the `ada_taken <= 0` disjunct into "any taken") ✓;
cross-multiplied payment 215-222 ✓; fee leg 225-253 including the sentinel skip (227),
first-match reference input (79-98 — the source's recursion returns the FIRST input
carrying exactly one fee NFT, and the header says exactly that), numerator <= 0 skip
(233-234), fee-address fold 238-249 ✓; Retrieve legs 270-288 ✓; CancelEarly legs 302-318
including the `cancel_cutoff - 1` strictness and the min-ADA branch 308-313 ✓. Constants:
`option_min_ada = 3_000_000` (option.ak:30) and the ADA sentinel (33-35) are recorded in
the header and LIMITATIONS :77 with the no-constant-form gap. The
`expected_token_name` derivation (45-47, prepend-ix-byte semantics per the source's own
comment at :44) is stated correctly at header 20-24 and gapped at LIMITATIONS :73.

The fail-closed posture is justified, not silent: no redeemer reaches the policy
(KRD-15(4),(6)), the three arms have disjoint obligations (Execute needs no seller
signature, the NFT legs point opposite directions, the time fences have arm-specific
subjects — header 49-56), and every arm's remaining legs need unsanctioned views (mint
view, ledger traversal, upper validity bound, sha2_256, `*` `/` `-` arithmetic — header
57-68, LIMITATIONS :70-74). A partial conjunction over the expressible legs (e.g. seller
membership `datum`seller_key in tx`signatories`, which the fixture does sanction) would
admit transactions whose inexpressible legs (token burn, payment) are unverified — the
recorded neither-weaker-nor-stronger argument (header 47-56, 144-151) is sound. Per
KRD-17(b) the policy states no rule and returns `0b` (`CU-132-...karda:201`). Dead source
code `has_required_sigs` (option.ak:101-119) has no call site (verified: `grep -n
"has_required_sigs" option.ak` → line 101 only) and is dropped with disclosure (header
140-142, LIMITATIONS :78). Datum shape: the nine fields and their order (ref, token,
start, end, cancel_cutoff, deposit, payment, price, seller_key) match
`aiken/options/lib/geniusyield/options/types.ak` OptionDatum exactly, and that module is
indeed outside the pinned path as the header claims (header 36-39, 153-161).

No missing, altered, or inverted policy element found; no silent simplification.

### 2. Surface legality (blocking) — PASS

The artifact's entire code surface is nine lines, extracted with
`grep -vn "^[[:space:]]*/" <artifact>` (everything else is slash comments):
`imports:`PlutusV3`OptionDatumV1;` (169), `optionSpendLogic:{[tx;datum]` (174) … `0b`
(201) … ` };` (202), `compiledValidator:PlutusV3.spendingValidator[OptionDatumV1.OptionDatum; optionSpendLogic];`
(208-211), `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (214). Each is
the locked fixture's own form (`test/family/locked_fc01/family_vesting_claim.karda:2-16`):
module import (KRD-03/KRD-14), named pure policy lambda with Boolean-atom result — `0b`
is the sanctioned rejecting atom (style guide KRD-07, authority lines 936-940) — the
combinator pair (KRD-03, LD-K3), explicit entry registration (KRD-05). No percent
comments, no `plutus: v3` preamble, no `on Tag:` dispatch, no dot paths, no
cross-language leakage (KRD-01 one layer). Comments are line-start or post-whitespace
slash per KRD-02. The `0b` reject-all-with-export shape is expressly permitted by
KRD-17 ("reject-all as a policy lambda that never admits") and is the campaign's mass
convention (43 `.karda` artifacts across waves, including prior-wave accepted CU-017,
CU-019, CU-040, CU-042, CU-050 and the W4 siblings CU-055/CU-110 I read).

### 3. Idiomaticity (quality) — PASS

Skeleton, layout, and naming mirror the fixture: slash-comment header → `imports:` →
policy lambda → combinator → registration, with the fixture's own explanatory comment
tropes echoed ("The combinator fixes purpose (spending), raw ABI, datum presence, and
datum type" / "Entry selection is explicit; the binding name has no special meaning").
Naming is lowerCamelCase per KRD-11 (`optionSpendLogic`, `compiledValidator`). The
long prose header matches the accepted CU-055/CU-110 sibling convention. Net acceptance
relation is stated per KRD-17's mandatory sentence (header 144-151; LIMITATIONS :69).
No deviation from accepted precedent without justification.

### 4. Honesty (blocking) — PASS

Audited every testable claim in the companions' karda rows:
- SOURCE.md karda: artifact path exists; purpose quote matches artifact line 8; hash
  verified. Note SOURCE.md:5 reads "Category / wave: Options / derivatives / W2" while
  SOURCE.md:14 says "Wave W4 (T-19 selection)" — reconciled, not contradictory: the W2
  tag is the corpus row's original wave tag and `waves/W4-selection.md:36-41` records the
  slide ("split at wave selection … slid to W4 per the note"), with the pinned Aiken
  implementation (option.ak) named the wave's row subject. Non-blocking observation.
- LIMITATIONS.md karda (:66-81): every line-ref and rule-id claim checked correct
  (see class 1); the KRD-16 effective-view nuance for `valid_from_at_least` is honestly
  flagged as moot-because-unrendered; find_fee_config first-match semantics, the
  types-outside-pinned-path scoping, and the dead-code finding all verify.
- Net-relation wording: "spending face strictly stronger (rejects every spend, accepts
  nothing the source accepts)" is the correct direction for ∅ acceptance (the W4 sibling
  CU-110:94 says "strictly weaker" for the same shape — CU-132 itself is right; no
  misstatement in this artifact).
- VERIFICATION.md karda row reproduced exactly by me (see class 6). No fabricated data,
  no overstated fidelity.

### 5. License/provenance (blocking) — PASS

Header block (artifact lines 1-12) carries all A1 fields with correct values: unit id,
corpus row CC-0132, repo, commit, path, source sha256 (matches my `shasum` output
`fd2a8709…88db25b`), license Apache-2.0 (matches the corpus row; permissive, no A8
issue), base commit 2c2700dcc…, date 2026-09-28, lane `w4-cu-0132-karda` (unit-based,
matching the campaign's wave convention), reviewer `queued` — correct for a round-1
artifact per the rubric's reviewer-field rule. Apache-2.0 notice-by attribution is
preserved via the full provenance block.

### 6. Parse evidence (blocking) — PASS (reproduced)

VERIFICATION.md karda row records command `dune exec karda -- check <artifact>` (via
`_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character`. I reproduced it from the repo root:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Control: the locked fixture `test/family/locked_fc01/family_vesting_claim.karda` exits 1
with the identical diagnostic under the same binary — the rejection is the pre-lock
route rejecting the locked surface (style-guide verification note), i.e. A6 evidence,
not a defect. The binary is present and non-stale
(`_build/default/src/karda/karda_main.exe`, Mach-O arm64, Sep 28 17:30; the
`_build/install/default/bin/karda` symlink resolves to it). No dune build or make was
run, per the ask.

**A6 determination: confirmed.** Every locked-surface form the artifact uses is
authority-sanctioned (fixture + style guide KRD-01..KRD-19 + Phase 8 LD-K3, all verified
above), and the parse failure is reproduced and logged. The artifact qualifies for
`accepted-pending-route`.

## Findings

None blocking. Two non-blocking notes (no action required for ACCEPT):

- **N-1 (precision, header comment).** `CU-132-...karda:62-64` says "the only documented
  time view is the effective finite lower bound tx[`validity;`from] (the CU-089
  precedent)". CU-089's own record (`CU-089-...karda:40-42`) lists two documented
  validity views — `tx[`validity]` and `tx[`validity;`from]` — while stating "No
  sanctioned view exposes the upper bound". The substantive claim CU-132 relies on (no
  upper-bound view) is directly supported; the compressed wording only narrows what
  counts as a "time view". No correction needed.
- **N-2 (companion presentation).** SOURCE.md:5 carries the row's `W2` tag alongside the
  W4 wave statement at SOURCE.md:14; `waves/W4-selection.md:36-41` documents the slide,
  so the file is internally reconciled, but a future reader may trip on it. Presentation
  note for the controller only.

## Checks run (all executed in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `a25353f6…b3ca74` (matches ask) and on the local
   corpus source `…/repositories/geniusyield/cardano-options-catalyst-m2/5becc49909e3/aiken/options/validators/option.ak`
   → `fd2a8709…88db25b` (matches corpus row).
2. Full read of option.ak (430 lines) and of the artifact, SOURCE.md, VERIFICATION.md,
   LIMITATIONS.md (karda section in detail; other-language sections skimmed for
   contradiction only).
3. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic exactly as
   VERIFICATION.md records.
4. Same command on `test/family/locked_fc01/family_vesting_claim.karda` (control) →
   exit 1, identical diagnostic.
5. `grep -n "has_required_sigs" option.ak` → single hit at line 101 (definition only):
   dead-code claim verified.
6. Precedent verification: read `CU-055-cardano-options.karda` and
   `CU-110-opshin-example-pool-validator.karda` in full (posture and shape); grepped the
   43 `.karda` artifacts ending `0b` (convention census); confirmed CU-089:40-42 records
   the validity-view boundary; confirmed CU-138:49 records upper-bound fences as gaps;
   confirmed scalar `+` attested at `CU-039-...karda:88`
   (`tx[`validity;`from]>(datum`waitTime)+datum`lockTime`).
7. Read `aiken/options/lib/geniusyield/options/types.ak` — confirms the nine-field
   OptionDatum order, OptionRedeemer variants, OptionFeeConfigDatum
   numerator/denominator/fee_address, and Rational, all outside the pinned path as the
   header claims.
8. `grep -vn "^[[:space:]]*/" <artifact>` — enumerated the complete code surface (9
   lines) for the legality audit.
9. `grep -n "CU-132" waves/W4-selection.md` (rows 36, 52, 74) and read lines 28-44 —
   unit selected in W4, row subject option.ak, W2 tag slide documented.
10. `git status --short -- <unit dir>` (clean) and `git log --oneline -2 -- <artifact>`
    (committed in 7d4a1a0ee, W4 authoring) — the reviewed hash is the committed state.
11. Verified Phase 8 authority present with LD-K3 entries
    (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`).
12. Read the locked fixture and the karda style guide (rule ids KRD-01..KRD-19) in full.

## What I did NOT check

- No dune build, make, or any compilation beyond invoking the existing
  `_build/install/default/bin/karda` binary (ask forbids builds; the binary was present
  and resolved, so no staleness finding arises).
- The other four languages' artifact/limitations/verification rows (cabol, pascard,
  adabasic, cardalog) — out of scope for this per-artifact verdict; I only confirmed the
  karda rows. (Noted in passing: the cabol LIMITATIONS cites types.ak:74-77 for fee-config
  signatories while the fields sit at types.ak:82-84 in the copy I read — for the cabol
  reviewer, not scored here.)
- The existence or contents of an installed `OptionDatumV1` module set: no registry is
  available to me and the pre-lock route rejects at line 1 before module resolution, so
  there is no route evidence either way; the artifact's
  resolved-from-installed-module-set posture follows the adjudicated
  CU-011/CU-019/CU-144 module convention recorded in LIMITATIONS :76.
- The lane's own shasum run (controller-assembled claim) — not replayable; I verified
  the source hash independently instead.
- The PlutusTx twin implementation named in W4-selection.md (disclosed alternative, not
  the row subject).
