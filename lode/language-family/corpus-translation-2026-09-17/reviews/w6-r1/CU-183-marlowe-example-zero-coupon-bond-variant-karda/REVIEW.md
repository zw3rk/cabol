# Senior review — CU-183-marlowe-example-zero-coupon-bond-variant x karda (W6 round 1)

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true and the base-commit
route rejects the locked surface — reproduced below)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-30. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
  Wave: W6 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.karda`
  (sha256 `05928e789fc9c28b4ef76450b4a566f3cafd5f2ce1d2ababbfaf3ee013e4c83b`,
  verified — see SHA256SUMS).
- Corpus source of record: `marlowe-cli/test/inline/role-based/cli/zero-coupon-bond-delayed-timeout.yaml`
  at marlowe-lang/marlowe-cardano 99f432d8ef9dbd1b52b7fa089254de15913b490f
  (sha256 `0c35e640030c169cdbba9276e763bc204a6cda57afdbd72b62f0c274572dec1f`,
  verified against the local pinned copy, read in full — 204 lines).
- Corpus row CC-0183, category Zero-coupon bond, license Apache-2.0 — matches
  `waves/W6-selection.md:41` and the artifact header.
- Bias control: the translator's self-report was never requested or reconstructed;
  SOURCE.md / LIMITATIONS.md claims were audited against reality and credited as
  proof only where independently verified below.

## A6 determination

a6_confirmed = **true**.

(a) Every locked-surface form in the artifact is authority-sanctioned:
- `imports:`PlutusV3`MarloweDataV1;` (artifact:204) — the fixture's import shape
  (`test/family/locked_fc01/family_vesting_claim.karda:2`, KRD-03(1)/KRD-14), a
  datum module named for the source's own datum type, referenced qualified as
  `MarloweDataV1.MarloweData` (artifact:229) exactly as the fixture references
  `VestingDatumV1.VestingDatum` (fixture:11). The custom-`V1`-module import is
  established by accepted precedent: CU-135 `AuctionStateV1`, CU-138 `EscrowDatumV1`,
  CU-142 `GameStateV1`, CU-145 `MSStateV1` (all ACCEPT), and the sibling Marlowe
  convention MarloweDataV1 (CU-170 karda, W6-r1 ACCEPT).
- `zeroCouponBondLogic:{[tx;datum] … 0b };` (artifact:210-224) — named pure policy
  lambda ending in a Boolean atom (fixture:3-7, KRD-03(2), KRD-07). The constant-`0b`
  body is the KRD-17(b) reject-all posture, explicitly permitted ("reject-all as a
  policy lambda that never admits"); KRD-15(8)'s "confirm with review" for a constant
  Boolean result is hereby confirmed by this review for the reject-all case, as the
  sibling CU-170 review confirmed it (same wave, same family).
- `compiledValidator:PlutusV3.spendingValidator[MarloweDataV1.MarloweData;
  zeroCouponBondLogic];` (artifact:228-231 vs fixture:10-13, KRD-03(3), LD-K3).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
  (artifact:234 vs fixture:16, KRD-05).
- Slash comments only, one `/` per line, at line start or after whitespace
  (KRD-02); no percent comments, no `plutus: v3` preamble, no cross-language
  leakage, no embedded UPLC, no invented glyphs — the file is pure ASCII
  (`LC_ALL=C grep -c '[^ -~]'` → 0).

(b) The parse failure is reproduced and logged (my run, this session, from
/Users/angerman/Projects/zw3rk/cabol):

```
$ _build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
exit=1
```

Identical command on the locked fixture
(`test/family/locked_fc01/family_vesting_claim.karda`) also exits 1 with the same
diagnostic — confirming the route speaks the pre-lock surface and the rejection is
baseline evidence, not a defect (style-guide Verification note; rubric §5).

## Class 1 — Fidelity (blocking): PASS

The row's declared on-chain subject (KRD-18, disclosed in the header at
artifact:22-24 and 199-202) is the Marlowe ZCB contract AST embedded in the yaml
Initialize block, applied by the pinned Marlowe V1 semantics. Every policy-bearing
literal, branch, operator and state transition of that subject is traced in the
header comments or recorded as a gap; the off-chain driver steps are each recorded
with yaml line cites (artifact:186-202). Audited against my full read of the yaml:

- Lender deposit 50000000 lovelace (ada = empty symbol/name, yaml:40-43) by Role
  LenderRoleToken into the LenderRoleToken account (yaml:38-45) — artifact:89-94,
  211-213. Verified.
- Pay 50000000 to Party (Role BorrowerRoleToken) (yaml:47-55) — artifact:93-94.
  Verified.
- Borrower repay deposit `add: 50000000 and: 3000000` = 53000000 = loan + 3 ADA
  interest (yaml:61-63), by/into Role BorrowerRoleToken (yaml:59-68) — artifact:35-36,
  95-96, 213-215. Verified.
- Pay 53000000 back to Party (Role LenderRoleToken), then Close (yaml:70-81) —
  artifact:97-98. Verified.
- The row's distinguishing feature — both when-timeouts spelled `relative: 240`
  (yaml:82-83, 85-86), both `timeout_continuation: close` — is traced with its
  resolution semantics (artifact:42-60, 98-100, 216-219). I verified the resolution
  claim in the pinned driver source: `rewriteTimeouts` rewrites each
  `{"relative": duration}` to `nominalDiffTimeToMilliseconds (n + diff)` with diff =
  duration seconds (`ceiling duration * 1_000_000` microseconds — 240 → 240000000 µs,
  ParametrizedMarloweJSON.hs:157) and a single `Now`/`getPOSIXTime` captured once per
  rewrite (ParametrizedMarloweJSON.hs:151-153, 316-325), so both fences resolve to
  the same absolute instant at initialization and travel in the datum exactly like
  the sibling CU-169's literal absolute timeouts. The artifact's "deployment-time
  configuration, not on-chain policy content" reading is sound and verified.
- The scenario's delayed-close demonstration (ShouldFail empty-input close before the
  fence yaml:164-170, Sleep 240 yaml:175, same close succeeding yaml:179-186) is
  traced (artifact:26-30, 56-60) and its fence semantics verified at the pinned
  semantics: `endTime < timeout` → NotReduced (Semantics.hs:623), `timeout <=
  startTime` → Reduced (Semantics.hs:627), straddle →
  AmbiguousTimeIntervalReductionError (Semantics.hs:630).
- The contradicting-fences inexpressibility argument (deposit arms are upper-bound
  fences, close arms inclusive lower-bound fences — whichever the policy enforced,
  the other input yields a spend the source refuses) is grounded in the verified
  Semantics.hs:623/627/630 lines and recorded (artifact:121-135; LIMITATIONS.md
  karda section). Correct per my reading of the pinned code.
- Datum mirror: MarloweData = single-constructor record marloweParams /
  marloweState / marloweContract, ToData tag 0 — verified at Semantics.hs:420-425
  and Semantics.hs:1040 (`makeIsDataIndexed ''MarloweData [('MarloweData, 0)]`);
  State record fields verified at Types.hs:311-316; Contract AST at Types.hs:298-305.
  Field types without attested locked spellings are recorded as gaps
  (artifact:169-173), the module carries them as the product datum library's
  implementation contract, and the policy reads no datum field (artifact:173) — so
  the unattested field types cannot affect the (constant) policy.
- No silent simplification found: the fail-closed `0b` body is the disclosed KRD-17(b)
  posture with the net acceptance relation stated in both the header
  (artifact:153-155: "strictly stronger — rejects every transaction") and
  LIMITATIONS.md — the honest direction (the source accepts the post-fence close and
  the two deposits; the artifact accepts nothing).
- Purpose preserved: `purpose: spending` (artifact:8); the Marlowe V1 validator is a
  spending validator and the dropped driver steps (minting purpose, role-payout
  withdrawal, CLI host steps) are each individually recorded (artifact:186-202;
  KRD-15(2) for the mint).

## Class 2 — Surface legality (blocking): PASS

See the A6 determination: every form is the fixture's own shape (fixture:1-16),
sanctioned by KRD-01..KRD-07, KRD-11, KRD-12, KRD-14, KRD-19, with the constant-`0b`
posture confirmed under KRD-15(8)/KRD-17(b) and the custom datum-module import
established by four accepted prior-wave precedents plus the fixture itself. No
invented syntax (KRD-13), no dossier algebra, no pre-layer mixing (KRD-01). The
route rejection is the expected pre-lock baseline behavior, reproduced and logged —
evidence, not a defect.

## Class 3 — Idiomaticity (quality): PASS

The file models the locked fixture's four-part skeleton in fixture order
(provenance comments → imports → policy lambda → combinator → export; KRD-01/KRD-03);
naming is lowerCamelCase `zeroCouponBondLogic` / `compiledValidator` (KRD-11); the
body carries the obligation-documenting comment exactly as accepted CU-142
`gameLogic` does; the datum reference is qualified (KRD-14); the gap record rides in
slash comments per the campaign-wide convention. No non-idiomatic-but-legal
constructs found — no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited; none overstated, none fabricated:

- sha256 of artifact and source: verified by me (SHA256SUMS).
- Pinned-repo citations re-read in the pinned copy this session, all accurate:
  Semantics.hs 420-425, 430, 527-539, 594, 623, 627, 630, 657-674, 683-694
  (conjunction at 685), 720-733, 737-738, 758+, 1040; Types.hs 122-127, 170,
  298-305, 311-316, 337-341, 1118; Safety/Transaction.hs 147-155, 167-171, 241-247;
  ParametrizedMarloweJSON.hs 151-168 (diff at :157), 315-325. (This artifact's
  fence cites 623/627/630 are line-exact — more precise than sibling CU-169's.)
- Yaml line citations spot-checked against my full read: yaml:1, 5, 9-17, 21-27,
  31-87, 36-87, 37-46, 38-39/44-45/51-52/54-55/59-60/67-68/76-77/79-80, 41-43,
  47-55, 48-50, 57-84, 58-69, 61-63, 64-66, 70-80, 73-75, 81, 82-83, 82-87, 85-86,
  89-202, 93-105, 109-124, 119-122, 128-140, 144, 148-160, 164-170, 167-170, 175,
  179-186, 190-202 — all point at the content claimed.
- VERIFICATION.md's karda entry (exit 1, parse-rejected-route-prelock, diagnostic
  `karda syntax line 1, column 1-line 1, column 1: unexpected character`) reproduces
  verbatim under my own run.
- LIMITATIONS.md karda section matches the artifact header's gap set one-for-one
  (KRD-15(4) redeemer dispatch, contradicting fences, role-token traversal, mint
  purpose, rolesCurrency literal, net relation strictly stronger, no lane route run);
  the lane's "route was NOT run" statement is consistent with VERIFICATION.md being
  the controller's mechanical gate, not a lane claim.
- SOURCE.md karda section's purpose summary and "differs from sibling CU-169 only by
  relative 240 timeouts + timeout-close scenario" claim: verified against both
  artifacts and the yaml.

One non-blocking observation (not an honesty defect — it understates nothing): the
header comment's driver range "yaml:89-202" ends one line before the file's last
content line (the final CheckBalance runs to yaml:203); the "190-202" balance-assert
cite similarly stops at the borrower's ADA line (202) rather than its role-token
line (203). Both ranges point at unambiguous blocks and no policy content is
affected.

## Class 5 — License/provenance (blocking): PASS

Header block (artifact:1-12) carries unit id, corpus row CC-0183, repo
marlowe-lang/marlowe-cardano, pin 99f432d8ef9dbd1b52b7fa089254de15913b490f, source
path, source sha256 (verified), license Apache-2.0 (matches the corpus row and
waves/W6-selection.md:41 — permissive, no GPL/AGPL hygiene issue), base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f, date 2026-09-30, lane
`w6-cu-183-karda`, purpose spending. Lane-id form matches the wave's karda siblings
(CU-169/170/172 all `w6-cu-NNN-karda`; ruled correct in the CU-170 W6-r1 review) and
the campaign's `wN-cu-NNNN-<lang>` artifact convention. Reviewer field reads
`queued (a senior review is pending…)` — correct for a round-1 artifact not yet
through an earlier review (CU-170 review precedent, same form).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records command (`dune exec karda -- check <artifact>` via
`_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line — all four elements
present, and all reproduced exactly by my own run (see A6). The mechanical-state law
preamble in VERIFICATION.md matches the campaign's A5/A6 law.

## Checks run (this session)

1. `shasum -a 256` on the artifact and the pinned yaml source — both match the ask
   and the artifact header (recorded in SHA256SUMS).
2. Full read of the yaml source (204 lines) and the artifact (234 lines).
3. `_build/install/default/bin/karda check <artifact>` from the repo root — exit 1,
   diagnostic as above (A6 reproduction).
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   — exit 1, same diagnostic (baseline premise confirmed).
5. `LC_ALL=C grep -c '[^ -~]' <artifact>` — 0 (ASCII-only, KRD-13).
6. Pinned-repo citation audit: sed reads of Semantics.hs (420-432, 525-542, 583-600,
   620-632, 655-676, 683-696, 720-740, 756-762, 1036-1044), Types.hs (120-130,
   168-172, 296-318, 335-343, 1114-1122), Safety/Transaction.hs (145-175, 239-249),
   ParametrizedMarloweJSON.hs (145-175, 310-330) in the pinned copy.
7. Precedent survey: verdict lines of w2-r1 CU-135 karda (ACCEPT), w2-r2 CU-138
   karda (ACCEPT), w4-r1 CU-142/CU-145 karda (ACCEPT); artifact tails of CU-142
   (fail-closed `0b` + custom V1 module) and CU-169/170/172 (MarloweDataV1 import);
   w6-r1 CU-170 karda REVIEW.md (A6/lane-id/`0b` confirmations); grep of
   waves/W6-selection.md:41.

## What I did NOT check

- The non-karda sections of SOURCE.md / LIMITATIONS.md / VERIFICATION.md (cabol,
  pascard, adabasic, cardalog): each cell has its own reviewer; their citations
  (e.g. Semantics.hs:471 AddValue folding, CLI Types.hs:672-679) were not audited
  here.
- No corpus code was executed and no corpus file was modified (read-only audit of
  the pinned copy); no dune/make build was run (none needed — the karda binary at
  `_build/install/default/bin/karda` existed and ran).
- The sha256 of CU-169's yaml source (used only as precedent context, not as proof
  of anything in this artifact).
- Whether the product "installed module set" physically contains a MarloweDataV1
  module file: no karda module files exist in src/ or test/ (also true of the
  fixture's VestingDatumV1 — the locked fixture itself is the authority for
  import-by-name, and four accepted prior-wave artifacts plus the accepted CU-170
  sibling rely on exactly this form).

## Findings

None blocking. One non-blocking observation recorded under Class 4 (the
yaml:89-202 / 190-202 comment ranges end one line early; no policy content
affected, nothing overstated). Verdict: **ACCEPT**, record
**accepted-pending-route** per A6.
