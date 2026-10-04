# W7 round-1 senior review — CU-235-imperator-proof-of-concept-contracts × adabasic

**Verdict: REVISE** (two exact corrections, F-1 idiomaticity and F-2 net-relation direction; a6_confirmed — every form is authority-sanctioned and the pre-lock parse rejection is reproduced and logged, so accepted-pending-route is available once the corrections land)
**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); W7 r1 per campaign plan T-21.
**Date:** 2026-09-30 (review session). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
**Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-concept-contracts.abas` (sha256 `78356134ace73d9e37b189b23c9ffe4698b7e1d3ef7eb91225a1aca2471cf050`, verified this session with `shasum -a 256`).

## Verdict header line

`CU-235-imperator-proof-of-concept-contracts adabasic r1 GLM-5.3 REVISE a6_confirmed`

## Source of record

`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/imperator/d9e7464b39f5/examples/validator/validator.pluto` — read in full (one line), sha256 verified `177b2b48945ea3649f895f96fb1c6e4f3ae7fedb7f9a7d85d2e9715da8787073` (expected per ask; match). Never executed; decoded textually by hand against the readable twin `validator.imp` (read in full, same pinned commit).

## Six scored classes

### 1. Fidelity (blocking) — one finding (F-2, direction of a recorded deviation left implicit)

The source policy, decoded from the pluto term and cross-checked line-exact against
`validator.imp`: entry `main` (pluto `0x6d61696e` = "main") is a name-dispatch shell
(`==b "main"`, else-arm `!Trace "VNI" (Error ())`) around a three-argument body whose ABI
lambda binds `p0→0x706b68`("pkh", datum slot), `p1→0x5f`("_", redeemer, never read),
`p2→0x637478`("ctx"). It reads `tx_info = fields(ctx)[0]` (imp:2), `tx_sigs =
fields(tx_info)[7]` (imp:3; V1 TxInfo signatories), initializes `valid_sigs = 0` (imp:5),
folds over `UnListData(tx_sigs)` incrementing on `sig ==d pkh` (imp:6-12), and errors with
trace "beneficiary sig missing" when `valid_sigs <i 1` (imp:13-16), else returns `()`.
Every hex name and trace string in the artifact's banner checks out against the pluto bytes
(valid_sigs/sig/pkh/ctx/tx_info/tx_sigs; "found sigs"/"checking sig"/"sig valid"/
"beneficiary sig missing"/"OOB"/"VNI"; `<i 1`, `+i 1`, `==d`).

Equivalence: `count(=d pkh) ≥ 1 ⟺ pkh occurs in the signatory list` (duplicates collapse),
so `REQUIRE SpendDatum.Beneficiary IN Ctx.Signers` (artifact:61) is the same acceptance
predicate — the exact locked membership form (ABA-15, fixture:10). Purpose `spending` is
corroborated by the pinned siblings `validator.plutus` (`"type": "PlutusScriptV1"`,
3-arg lambda chain) and `validator.addr` (`addr_test1wzk…`, a testnet script address);
both read this session. All deviations are recorded: datum relocation bare-pkh →
BeneficiaryDatum record field (header:35-39, LIMITATIONS §adabasic bullet 3), counting
loop + traces dropped (bullets 1-2, header:40-42), era V1→V3 (bullet 5, header:46-48),
entry-dispatch shell not translated (bullet 4, header:43-45), redeemer unbound (bullet 9).
Nothing policy-bearing is silently simplified.

**F-2 (class 1/4 boundary — ABA-22 net-relation direction implicit).** Header:30-33 states
"Net acceptance relation: identical - the artifact accepts exactly the spends the source
validator accepts (same key hash, same signatory list), modulo the recorded datum-format and
target-era notes below", and LIMITATIONS §adabasic bullet 1 states "net acceptance unchanged
(identical relation, stated in artifact comments)". The datum bullet (LIMITATIONS:37) records
the instance-format change but not its direction. As written, "accepts exactly the spends the
source validator accepts" is not literally true on the source's own encoding: a spend whose
datum is the source's bare key hash fails the artifact's typed `DIM` (LD-A3: a datum not
decodable as the named exported type rejects at the DIM) — the artifact is **strictly stronger
on that channel**; on the wrapped record shape the policy relation is identical. ABA-22's
DON'T is explicit: "leave a leg's direction implicit". The same unit's other language sections
spell it precisely (LIMITATIONS §cabol:16 "the encoding delta is fail-closed"; §karda:56
"identical … on the signature predicate, strictly stronger on the datum channel"; §cardalog:67
"on the source's bare encoding the artifact is strictly stronger, on the wrapped shape neither
weaker nor stronger") — the adabasic section alone does not. Not REJECT-grade: the deviation
is disclosed three times with its mechanism; only the direction word is missing.
**Exact correction:** add to LIMITATIONS §adabasic (and align the header sentence):
"On the source's bare key-hash datum encoding the artifact is strictly stronger — the spend
fails at the DIM decode; on the wrapped BeneficiaryDatum record shape the policy relation is
identical (same key hash, same signatory list)."

Non-blocking observation O-1: the adabasic section does not name the compiled at-index
helpers' "OOB" error arm (present only in the generated pluto, not in `validator.imp`);
§cabol/§karda/§cardalog name it. It is compiler-generated bounds-checking, unreachable for
well-formed contexts, and both sides fail closed on malformed input, so it is not
policy-bearing — recommended for unit-level symmetry only, not demanded.

### 2. Surface legality (blocking) — no finding

Every form in the artifact is the locked fixture's own spelling, sanctioned by
`test/family/locked_fc01/family_vesting_claim.abas` (read; sha256 re-verified this session
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` = style-guide pin),
LD-A3 (phase8-action-ledger.json, extracted this session: `TARGET PlutusV3` selects the V3
ABI; `USES` one module per line; `VALIDATOR <name>` with no ABI effect; `SPENDING CONTEXT`;
`DIM … AS … = Ctx.Datum` decode-before-policy; `Ctx.Signers` typed LIST OF PaymentKeyHash
projection; `IN` ordinary typed membership; apostrophe comments) and style rules ABA-01/03/04/
05/07/08/09/15/17/18. Forms used: `'` comments, `CONTRACT FamilyImperatorSigCheck`,
`TARGET PlutusV3`, `USES BeneficiaryDatumV1`, `VALIDATOR` + `SPENDING CONTEXT Ctx`,
`DIM SpendDatum AS BeneficiaryDatum = Ctx.Datum`, one plain `REQUIRE … IN …`, `ACCEPT`,
`END VALIDATOR`, `END CONTRACT` — nothing else. No pre-lock mixing (no `Cardano.PlutusV3`,
no `CONST`, no `TRANSACTION_*`, no `WITH` nesting — ABA-19 clean), no invented syntax, no
cross-language leakage, no embedded UPLC or pseudo-imports (A7). Route behavior judged per
the ask's A6 note, not as legality: the parse rejection at :52 is the pre-lock route
rejecting the locked `TARGET PlutusV3` spelling — proven by running the same route on the
locked fixture itself (identical `[ABAS-E2101]` at its own line 2; see checks).

### 3. Idiomaticity (quality) — one finding (F-1)

**F-1 (class 3 — validator name deviates from campaign precedent without recorded
justification; ABA-17).** `VALIDATOR Main` (artifact:55). Survey run this session over all
154 `.abas` files under `examples/corpus-idiomatic/cardano-2026-08-29/`: `VALIDATOR Main`
occurs only in this artifact; every other one uses a role/action name (Pool, Vesting,
Escrow, Marketplace, Auction, Swap, Spend, Claim, MintNft, …). Direct precedent: CU-201
(accepted) translates a helios source whose entry is literally `func main(_, ctx)`
(`nft/contracts/nft.hl:13`, read this session) as `VALIDATOR MintNft` — the campaign maps a
source `main` entry to a policy role name, not `Main`. The six W7 siblings agree
(`VerifyAccumulator`, `Spend`, `SignedSpend`, `Vesting`, `Marketplace`, `Cancel`; CU-231 —
the same beneficiary-membership policy — uses `Spend`). ABA-17's DO exemplar is a
role/action name (`Claim`); no justification for `Main` appears in the header or
LIMITATIONS. LD-A3: the name has no ABI effect — pure idiomaticity correction.
**Exact correction:** rename to `VALIDATOR SigCheck` (completing
`CONTRACT FamilyImperatorSigCheck`) or `VALIDATOR Spend` (CU-231's rendering of the
identical policy).

Otherwise idiomatic: header keys lowercase in the exact campaign order, matching CU-005/
029/041/112/148/201 byte-for-byte in convention; `SpendDatum AS BeneficiaryDatum` matches
CU-148's `SpendDatum AS PubKeyDatum`; field `Beneficiary` and the single-REQUIRE membership
body mirror the fixture and CU-029/CU-148; `BeneficiaryDatumV1` is a disclosed campaign
datum-module stand-in (LIMITATIONS:41) grounded in the CU-204 "campaign datum-module
stand-in" pattern (CU-204:50-51, read this session) and consistent with sibling CU-231;
rationale comment above the REQUIRE per fixture:9. The net-relation wording fix (F-2) also
closes the one place the prose falls below CU-029's accepted bar ("recorded fail-closed
tightening" states its direction).

### 4. Honesty (blocking) — no REJECT-grade finding; F-2 is the precision repair

Every testable claim in SOURCE.md and the adabasic sections of LIMITATIONS.md was audited
and found true: README.md:4 "A proof of concept imperative language" (read); all
validator.imp line cites exact (:2,:3,:4,:5,:6-12,:8,:13-16,:1-18); all pluto hex names,
traces, and operators decode as claimed; `.corpus-provenance.json` has `"license_files": []`
(read); `validator.plutus` PlutusScriptV1 and `validator.addr` addr_test1 (read); the lane's
hash claim "shasum -a 256 output matched 177b…87073" reproduced; the lane's "parser route
NOT run" claim is consistent with controller-owned VERIFICATION.md, whose recorded adabasic
gate (exit 1, state parse-rejected-route-prelock, diagnostic first line
`…abas:52:1: [ABAS-E2101] TARGET`) I reproduced verbatim. No overstated fidelity beyond
F-2's imprecise "identical", no missing limitation on any policy-bearing element, no
fabricated verification data. LIMITATIONS.md exists with a substantive adabasic section
(A10). F-2 is a recording-precision repair, not dishonesty.

### 5. License/provenance (blocking) — no finding

Header carries all twelve fields, all correct against independently verified reality:
unit-id / corpus-row CC-0235 (matches catalogue row
`catalogue/tables/contract_catalogue.csv`: "Imperator proof-of-concept contracts",
category "Example collection") / source-repo OpShin/imperator / pin d9e7464b… / path
examples/validator/validator.pluto / source-sha256 (verified) / license `unknown` — the
verbatim corpus record for this user-ruling W7 promotion row, corroborated by
`license_files: []`; per the ask, the disclosure is judged and is correct (never invented
or upgraded, and LIMITATIONS:45 discloses the ruling situation) / purpose spending
(corroborated) / base-commit 2c2700dc… / date 2026-09-30 / lane `w7-cu-0235-adabasic`
(ABA-24(2) shape) / reviewer `queued` — correct: round 1, artifact has not been through an
earlier review round. SOURCE.md fields agree. FAM-2 satisfied: identity comes from the
decoded datum, no literal, no fabricated key hash (LIMITATIONS:40).

### 6. Parse evidence (blocking) — no finding

VERIFICATION.md records the mechanical gate for adabasic: command, exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic first line matching the ask's expected
`…CU-235-imperator-proof-of-concept-contracts.abas:52:1: [ABAS-E2101] TARGET`. I reproduced
it myself from the campaign root: exit 1,
`…CU-235-imperator-proof-of-concept-contracts.abas:52:1: [ABAS-E2101] TARGET requires a
dotted target name` — artifact line 52 is `TARGET PlutusV3`, the fixture's own spelling.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form used is sanctioned by the locked
fixture / LD-A3 / style guide (class 2 above); the artifact uses no unsanctioned construct.
(b) The parse failure is reproduced by me and logged in VERIFICATION.md; the locked fixture
draws the identical `[ABAS-E2101]` rejection at its own `TARGET` line under the same route,
proving the rejection is the pre-lock route, not a defect in the artifact. Once F-1/F-2 are
corrected in a revise lane, this cell is eligible for accepted-pending-route.

## Checks run (exact commands, this session)

1. `shasum -a 256 <artifact> <…>/repositories/OpShin/imperator/d9e7464b39f5/examples/validator/validator.pluto`
   → `78356134…cf050` / `177b2b48…87073`, both match expectations.
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas`
   → `964b9604…49d9`, matches style-guide pin.
3. `_build/install/default/bin/adabasic parse <artifact>` (from `/Users/angerman/Projects/zw3rk/cabol`)
   → exit 1, `…abas:52:1: [ABAS-E2101] TARGET requires a dotted target name`.
   (A first run with a typo'd path of my own gave "No such file or directory"; rerun with
   the correct filename produced the result above.)
4. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   → exit 1, `family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`.
5. Full reads: validator.pluto, validator.imp, imperator README (head), .corpus-provenance.json,
   validator.plutus (head), validator.addr, the artifact, SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, sections/adabasic.md, locked fixture, FC02 port.abas, prior-wave headers
   (CU-005/029/041/112/148/201 .abas), CU-231 sibling .abas (head), CC-0235 catalogue CSV row,
   phase8-action-ledger.json LD-A3/FAM-2 entries (extracted via python3).
6. Surveys: `grep -h "^USES\|^VALIDATOR" CU-*/*.abas | sort | uniq -c` (154 files);
   `grep -l "^VALIDATOR Main"` → only CU-235; `grep -l "^USES BeneficiaryDatumV1"` → CU-231 +
   CU-235; CU-204 stand-in note grep.

## What I did NOT check

- No dune/make build was run (forbidden by the ask). The pre-instated
  `_build/install/default/bin/adabasic` binary was used as-is; whether it is bit-identical to
  the base-commit build is not verifiable without building. The identical rejection of the
  locked fixture under this binary matches the style guide's recorded baseline-route
  behavior, which is the evidence class A6 relies on.
- The controller-process claims I cannot observe ("5/5 provenance_ok", ledger writes) were
  not verified; campaign ledgers (units.jsonl, coverage.jsonl, review-log.jsonl,
  catalogue-map.jsonl, campaign.lock.json, STATUS.md) were neither read nor touched.
- No corpus code was executed (validator.pluto/validator.plutus never run; the pluto was
  decoded textually only).
- The sibling-language artifacts of this unit (.cabol/.pascard/.karda/.clog) were not
  reviewed — separate cells; their LIMITATIONS sections were read only as unit-level context
  for the disclosure-consistency comparisons in F-2.
- Plutus V1 TxInfo field 7 = signatories is accepted from the V1 constructor order and
  corroborated by the twin's own naming (`tx_sigs := fields(tx_info)[7]`, imp:3); no
  chain-side or executor verification was run.
- The translator's self-report was neither requested nor reconstructed (bias control, plan §9).

## Reviewer identity

Model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
review provider per the user's 2026-09-28 fourth substitution after the Kimi allowance was
exhausted (CLAUDE.md); W7 review round 1 (campaign plan T-21). Reviewer is not the author
lane (`w7-cu-0235-adabasic`).
