# Senior review — CU-170-marlowe-example-escrow x karda (W6 round 1)

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true and the base-commit
route rejects the locked surface — reproduced below)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-30. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
  Wave: W6 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.karda`
  (sha256 `fadf9275ee8430898bcc6f3d85b28a988c83635ef5ee8dd8d08bb24b90e76bb2`, verified).
- Corpus source of record: `marlowe-cli/test/inline/role-based/cli/escrow.yaml` at
  marlowe-lang/marlowe-cardano 99f432d8ef9dbd1b52b7fa089254de15913b490f
  (sha256 `5efa64317554370e4d55758ca2d91406f2fa074d123978d5fa42541067cfdcfc`,
  verified against the local pinned copy, read in full — 233 lines).
- Bias control: the translator's self-report was never requested or reconstructed;
  SOURCE.md / LIMITATIONS.md claims were audited against reality and credited as
  proof only where independently verified below.

## A6 determination

a6_confirmed = **true**.

(a) Every locked-surface form in the artifact is authority-sanctioned:
- `imports:`PlutusV3`MarloweDataV1;` — the fixture's import shape
  (`test/family/locked_fc01/family_vesting_claim.karda:2`, KRD-03(1)/KRD-14), with a
  datum module named for the source's own datum type; referenced qualified as
  `MarloweDataV1.MarloweData` (artifact:223) exactly as the fixture references
  `VestingDatumV1.VestingDatum` (fixture:11, KRD-14).
- `escrowLogic:{[tx;datum] … 0b };` — named pure policy lambda ending in a Boolean
  atom (artifact:203-218 vs fixture:3-7, KRD-03(2), KRD-07). The constant-`0b` body
  is the KRD-17(b) reject-all posture, explicitly permitted ("reject-all as a policy
  lambda that never admits"); KRD-15(8)'s "confirm with review" for a constant
  Boolean result is confirmed here for the reject-all case.
- `compiledValidator:PlutusV3.spendingValidator[MarloweDataV1.MarloweData; escrowLogic];`
  (artifact:222-225 vs fixture:10-13, KRD-03(3), LD-K3).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
  (artifact:229 vs fixture:16, KRD-05).
- Slash comments only, one `/` per line, at line start (KRD-02); no percent
  comments, no `plutus: v3`/`ctx:` preambles, no `on Tag:` dispatch, no dossier
  algebra, no SIGNER-COUNT, no non-ASCII glyph anywhere (sweeps below). One layer
  per artifact (KRD-01).
- The policy body reads no datum field, no tx view — purity intact (KRD-04).

(b) Parse failure reproduced and logged (VERIFICATION.md records it; I reproduced
it — commands and outputs under "Checks run"). Control: the locked fixture fails
byte-identically, proving the rejection is the route's pre-lock state, not an
artifact defect (karda.md §Verification note; HARNESS.md §Surface-baseline caveat).

## Class 1 — Fidelity (blocking): PASS

The row's on-chain subject is the Marlowe escrow contract AST embedded in
Initialize (yaml:41-136), applied by the pinned V1 semantics — the unit's declared
KRD-18 subject selection, consistent across all five sibling languages (SOURCE.md
karda section; adabasic section: "purpose: spending grounded in the
contract-UTxO apply boundary"). Judged against the pinned semantics, not against
a Plutus-port shape, per the W6 review law.

Every policy-bearing literal, branch, operator and state transition of the source
contract is traceable in the artifact's mapping narration, and every inexpressible
leg carries a LIMITATIONS entry — no silent simplification:

- Opening deposit: IDeposit 50000000 ada (empty-symbol ada token, yaml:46-48) by
  Role BuyerRoleToken (yaml:43-44) into the SellerRoleToken account (yaml:49-50),
  timeout 1929587625000 (yaml:135) — artifact:66-70, 204-206. All yaml line cites
  verified against the pinned file.
- Buyer "Everything is alright" [0,0] → close (yaml:53-61) — artifact:71-73.
- Buyer "Report problem" [1,1] → pay 50000000 ada Seller→Buyer account
  (yaml:62-80, pay at 71-79) then seller when — artifact:74-78.
- Seller "Confirm problem" [1,1] → close (yaml:82-90) — artifact:78-80.
- Seller "Dispute problem" [0,0] → mediator when, no payment (yaml:91-99) —
  artifact:81-83 ("a pure state transition with no payment").
- Mediator "Dismiss claim" [0,0] → pay 50000000 ada from Buyer account to Party
  (Role SellerRoleToken) (yaml:101-119, pay at 110-119) → close — artifact:84-87.
- Mediator "Confirm problem" [1,1] → close (yaml:120-128) — artifact:87-89.
- Four timeout closes with all four literals 1929587625000 / 1961123625000 /
  1992659625000 / 2024195625000 at yaml:135-136/133-134/131-132/129-130 —
  artifact:90-94. Verified exact.
- The two distinct "Confirm problem" choices (owner-distinct ChoiceId) —
  artifact:89-91, grounded at Safety/Transaction.hs:246 (verified: line 246 is
  `findRole (IChoice (ChoiceId _ (Role role)) _) = pure role`).
- Interpreter semantics claims verified at the pin: deposit exact-match on
  account/party/token/amount (applyAction, Semantics.hs:683-694 — verified);
  first-match-wins (applyCases, Semantics.hs:720-733 — verified, incl.
  ApplyNoMatchError at 733); only When accepts inputs (applyInput,
  Semantics.hs:737-738 — verified); choosability while endTime < timeout
  (Semantics.hs:623, cited 624) and timeout-close at timeout <= startTime
  (Semantics.hs:627 — verified); ambiguity error (629-630 — verified); Close
  refund loop (Semantics.hs:595-598 + the SCP-5126 note 586-594 — verified);
  role-token authorization via tx value/mint (Analysis/Safety/Transaction.hs:167-171
  and inputsRequiredRoles 241-247 — verified); role-payout outputs (147-155 —
  verified); Party = Address | Role TokenName (Core/V1/Semantics/Types.hs:122-126 —
  verified); InputContent IDeposit/IChoice/INotify (Types.hs:337-340) and ToData
  tags (Types.hs:1118 — verified exact).
- Datum mirror: MarloweData is a single-constructor record with ToData tag 0
  (`makeIsDataIndexed ''MarloweData [('MarloweData, 0)]`, Semantics.hs:1039 —
  verified exact) and fields marloweParams/marloweState/marloweContract in source
  order (Semantics.hs:421-423 — verified; the artifact cites 422-424, see
  observation O-1).
- Driver operations (CreateWallet/CheckBalance/Prepare/AutoRun/Withdraw, the
  role-token mint, minLovelace) recorded as off-chain/host machinery with no
  on-chain counterpart (artifact:183-195; LIMITATIONS karda bullets) — the
  KRD-15(2) mint gap and the separate role-payout validator both recorded.
- Purpose never swapped: spending, fixed by the `spendingValidator` call site
  (LD-K3, KRD-03). Net acceptance relation stated in both header (artifact:145-147)
  and LIMITATIONS ("strictly stronger — the artifact rejects every transaction") —
  correct for a constant-`0b` body, and KRD-17's required sentence is present.

## Class 2 — Surface legality (blocking): PASS

Every form sanctioned (detailed under A6 above). No invented syntax, no
cross-language leakage, no pre-lock vocabulary (sweep clean). The
`MarloweDataV1` datum module is not a file in this repo — but neither is the
fixture's own `VestingDatumV1` (no on-disk file; the Phase 8 authority presents it
as part of the public implementation contract, LD-K3, authority "Vesting datum
module" block): datum modules are library-supplied, and module resolution is
unreachable at the base commit (the route rejects line 1 before resolution). The
artifact neither declares datum shapes inline (KRD-14 respected) nor embeds a
fabricated identity literal (KRD-12/KRD-19(3) respected — the roles-currency
validator parameter is recorded as a gap, not invented, artifact:170-181).
Route behavior was not used as the legality test, per the review law.

## Class 3 — Idiomaticity (quality): PASS

The artifact mirrors the locked fixture's skeleton part-for-part (import /
policy lambda / combinator comment / combinator / export comment / export),
lowerCamelCase naming (`escrowLogic`, `compiledValidator` — KRD-11), fixture-echo
comments at the same positions. Lane id `w6-cu-170-karda` matches the accepted
W1–W5 convention (`w1-cu-0001-karda` … `w5-cu-0027-karda`, surveyed) and the W6
siblings (`w6-cu-169-karda` etc.); the KRD-19(2) literal template
(`wave-<unit-slug>-karda`) has been uniformly realized as `wN-cu-NNNN-karda`
across accepted waves, so no deviation-from-precedent finding. The fail-closed
disposition follows the same-wave, same-repo, same-commit CU-169 karda sibling
(structurally identical artifact — verified) and the CU-084/CU-201 recorded-gap
postures. No rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every auditable claim in SOURCE.md/LIMITATIONS.md (karda sections) checked out:
sha256 verified; the seven Marlowe inputs (1 IDeposit + 6 IChoice) counted
correct; "no signatures exist in the source" verified (every party/owner in the
yaml is a `role_token:` — zero PKH parties; Types.hs Party has a Role arm only
for tokens, Address for network addresses, neither a signature); fence
contradiction verified at Semantics.hs:623-630; the KRD-19(3) bar correctly
applied to reject role→signature relocation (a trust-model change, and the
pascard sibling's different choice is disclosed, not hidden — LIMITATIONS karda
uncertainties); the net-relation sentence is present and true; VERIFICATION.md's
gate record reproduces byte-identically under my own run. No overstated
fidelity, no missing limitation, no fabricated data. Non-blocking observations
below are recorded for the ledger, not scored.

## Class 5 — License/provenance (blocking): PASS

Header (artifact:1-12) carries unit id, corpus row CC-0170, repo, pin, path,
source sha256, license Apache-2.0 (matches the corpus row; permissive — no
GPL/AGPL issue, A8), purpose, base commit 2c2700dcc… (matches the campaign pin),
date 2026-09-30, lane w6-cu-170-karda, reviewer `queued` — correct for a round-1
artifact not previously reviewed (the parenthetical gloss is prose, the field
value is `queued`). SOURCE.md fields match the header and the row.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the mechanical gate for karda: command
`dune exec karda -- check <artifact>` (via `_build/install/default/bin/karda`,
snapshot copy), exit 1, mechanical state parse-rejected-route-prelock, first
diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
I reproduced it exactly (below). The recorded state matches the expected
pre-lock rejection of locked-surface forms.

## Checks run (all executed 2026-09-30 from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact>` →
   `fadf9275ee8430898bcc6f3d85b28a988c83635ef5ee8dd8d08bb24b90e76bb2` (matches pin).
2. `shasum -a 256 /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-cli/test/inline/role-based/cli/escrow.yaml` →
   `5efa64317554370e4d55758ca2d91406f2fa074d123978d5fa42541067cfdcfc` (matches pin);
   file read in full (233 lines).
3. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.karda`
   → stdout `karda syntax line 1, column 1-line 1, column 1: unexpected character`,
   exit 1. (No dune build/make run, per the ask.)
4. Control: `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → identical diagnostic, exit 1. Fixture sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`
   matches the karda.md attestation.
5. Citation verification against the pinned repo (read-only sed reads):
   Semantics.hs 415-435, 585-600, 615-632, 680-696, 718-742, 1035-1042;
   Core/V1/Semantics/Types.hs 120-128, 296-315, 335-342, 1114-1120;
   Analysis/Safety/Transaction.hs 145-172, 240-248. All constructs present as
   claimed (line-level results in Class 1; drift in O-1).
6. Yaml line-citation audit: every yaml:NN range in the artifact header checked
   against the pinned escrow.yaml — all exact.
7. Pre-lock/glyph sweep: `grep -n "plutus:\|on Tag\|ctx:\|SCRIPT-CONTEXT\|^%\| %\|select \|join \|align \|covers \|SIGNER-COUNT" <artifact>` → no matches;
   non-ASCII sweep → 0 lines.
8. Precedent survey: lane ids of all non-W6/W7 karda corpus artifacts (`w1-cu-0001-karda` …
   through `w5-…`, pilot rows `pilot-cu-NNNN-karda`), reviewer fields of
   CU-041/084/112/169, and full read of the CU-169 karda sibling.
9. Datum-module existence search: `grep -rn MarloweDataV1` across src/, test/,
   examples/, campaign dirs; `find` for `VestingDatumV1*` / `*marlowe*data*` files
   → no on-disk module files for either name (see "did not check").

## Non-blocking observations (recorded, not scored — no rubric class violated)

- **O-1 (citation drift, ±1 line):** four Semantics.hs citations are off by one:
  the "content of a contract's /Datum/" doc comment sits at line 419 (cited range
  420-425 — the data declaration itself is 420-425, so the range is right for the
  type, one line late for the quote); the field list is at 421-423 (cited 422-424,
  so the cited range omits the marloweParams line); the MarloweParams newtype is
  at 429 (cited 430); the `endTime < timeout` condition is at 623 (cited 624).
  Every underlying claim is true and the constructs sit at/inside the cited
  ±1-line neighborhood; LIMITATIONS' "I cite my own verified counts" slightly
  overstates exactness. Not an honesty breach (nothing fabricated or misleading
  about the semantics), not a fidelity class item (prose metadata, not source
  policy content). A revise round for this would not change any decision.
- **O-2 (integration-gate item):** membership of `MarloweDataV1` in the installed
  module set is asserted (artifact:150-152) but unverifiable at the base commit —
  the route rejects line 1 before module resolution, and no on-disk module
  registry exists (the fixture's `VestingDatumV1` is equally library-supplied).
  The wave integration gate must confirm the module resolves (or supply it as the
  recorded implementation contract) when the locked route lands; the gap is
  honestly recorded in LIMITATIONS ("MarloweData field types … implementation-
  contract gap recorded") and in sibling records.

## What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask); the parse gate used
  the existing `_build/install/default/bin/karda`. Its behavior matches the
  HARNESS.md-documented baseline (control run), so staleness did not affect the
  gate, but I cannot certify the binary is current for other subcommands.
- I did not verify that `MarloweDataV1` actually resolves in the installed module
  set (impossible at this commit — see O-2).
- I did not review the unit's other four language artifacts (out of scope; one
  artifact per review) beyond reading their SOURCE.md/LIMITATIONS.md sections as
  context for the controller's subject-selection reconciliation.
- I did not touch or read campaign ledgers beyond what the ask supplied; I did
  not execute any corpus code (read-only sed/grep/find on the pinned repo only);
  I wrote nothing outside this dossier.
- I did not re-adjudicate prior-wave dossiers (CU-135/138/142/145/169/084/201 are
  cited as precedent per the campaign's own records; their convergence with this
  artifact was checked by reading CU-169 only).
