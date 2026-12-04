# REVIEW — CU-174-marlowe-example-escrow-with-collateral x adabasic (W6 r1)

- **Verdict: ACCEPT** (state → accepted-pending-route; a6_confirmed = true)
- **Reviewer identity:** model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  fourth-substitution direction (CLAUDE.md), after the Kimi allowance was
  exhausted. Date 2026-09-30. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6 review round 1 (campaign plan
  T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.abas`
- **Corpus source of record:** `marlowe-cli/test/inline/role-based/cli/escrow-with-collateral.yaml`
  at `marlowe-lang/marlowe-cardano@99f432d8ef9dbd1b52b7fa089254de15913b490f` (row CC-0174, Apache-2.0)

## Hash verification (run this session)

```
$ shasum -a 256 <artifact> <pinned yaml>
9fc27d9eceb0e097d399f08b38f0a2da389f47dc98d0e28a718a1385cfd6f34b  .../CU-174-...abas
4d704e58647e96ab1e0b69cc321d65aedc48df2c75fd29149f4c707809c809fe  .../escrow-with-collateral.yaml
```

Both match the ask's expected digests exactly. The artifact header's
`source-sha256` (`.abas:6`) carries the same yaml digest.

## Six scored classes

### 1. Fidelity (blocking) — PASS

The W6 subject-selection law (ask; ABA-23): the corpus source is a Marlowe
contract definition (a yaml `Initialize` block, yaml:34–149) driven by a
marlowe-cli scenario harness. The artifact selects the contract AST as the
on-chain subject and discloses the CLI choreography as dropped
(`.abas:26-28` "Wallet creation (:7-21), the balance checks (:155-326), and
AutoRun (:151-294) are marlowe-cli scenario plumbing with no on-chain
counterpart"). Subject choice is consistent with the unit's other languages
(SOURCE.md karda/cabol entries select the same Initialize AST) — ABA-23's
cross-unit consistency holds.

Every policy-bearing literal, branch, and state transition of the
`Initialize.source` contract is traceable in the artifact narration, checked
line-by-line against the yaml I read in full:

| Source element (yaml) | Artifact disclosure |
|---|---|
| Seller collateral deposit 10000000, ada `""`/`""`, into SellerRoleToken account (yaml:40-49) | `.abas:32-34` — amount, token pair, account, line refs exact |
| Buyer collateral 10000000 into BuyerRoleToken account (yaml:51-59) | `.abas:35-36` |
| Price 50000000 into SellerRoleToken account (yaml:62-70) | `.abas:36-37` |
| Buyer choice "Everything is alright" pinned 0 → close (yaml:73-81) | `.abas:38-39` |
| Buyer choice "Report problem" pinned 1 → pay 50000000 from seller **account** to buyer **account** (yaml:82-99) | `.abas:39-41` — direction and account-vs-party distinction correct |
| Seller choice "Confirm problem" pinned 1 → close (yaml:102-110) | `.abas:42-43` |
| Seller choice "Dispute problem" pinned 0 → pay 10000000 seller account → mediator **party**, then 10000000 buyer account → mediator **party** (yaml:111-138) | `.abas:43-46` — both pays, both to party, order preserved |
| Five timeout fences → close continuations (yaml:140,142,144,146,148) | `.abas:31-32` (line refs) + LIMITATIONS.md:36 (recorded gap) |

Scenario-side facts narrated with correct line refs and arithmetic:
role-token mint (:25-32), 22 ada mediator redemption = 2 ada creation lock +
both 10 ada collaterals (:304-308 — matches the yaml's own comment at :308),
buyer's 50 ada redemption (:316-318).

No silent simplification: I verified independently that the dropped policy
content is genuinely inexpressible on the locked surface — no Marlowe schema
module exists to `USES` (my greps: `grep -rli marlowe src/` exit 1,
`grep -rli marlowe test/` exit 1 — the LIMITATIONS claim "no 'Marlowe' in
test/family" reproduces and extends to src/), in-file type declarations are
pre-lock only (ABA-20 table), value predicates and full validity interval are
ABA-20 gaps, redeemer binding beyond bare constructor selection is unattested
(ABA-20). The reject-all posture is ABA-22's sanctioned rung for a
wholly-inexpressible policy, and the required net-acceptance sentence is
present in both the artifact (`.abas:97-104` "accepts nothing … strictly
stronger than the source … must not be deployed in the source's place") and
LIMITATIONS.md:34.

Non-blocking note (recorded, not a finding): the five POSIX-ms fence
*values* (1929587625000 … 2055731625000) are disclosed by yaml line
reference inside the recorded gap rather than spelled out; rubric class 1 is
satisfied because the gap entry exists and the refs are exact.

Non-blocking note 2: the INotify arm (`.abas:128-133`) is framed as
inexpressible-and-rejected, but for this contract it is decision-exact — the
contract has no Notify case, so an INotify input is always ApplyNoMatchError
(Semantics.hs:738 `applyInput _ _ _ _ = ApplyNoMatchError`, :793
`ApplyAllNoMatchError`, both verified at the pin). Under-claiming on a reject
leg contradicts nothing in the artifact's bytes.

### 2. Surface legality (blocking) — PASS

Every form in `.abas:106-141` is sanctioned: `CONTRACT Family…`/`TARGET
PlutusV3`/`VALIDATOR …` + `    SPENDING CONTEXT Ctx` (ABA-01/03/04, fixture
`test/family/locked_fc01/family_vesting_claim.abas:1-6`); apostrophe comments
only (ABA-02/18, LD-A3); `SELECT CASE REDEEMER` with bare constructor labels
and `CASE ELSE` totality (ABA-12, LD-A4 supplemental form); `REJECT "…"`
quoted messages (ABA-06); explicit termination on every path (ABA-05);
4/8/12-space indentation, no tabs, pure ASCII (checked: `grep -n "$(printf
'\t')"` exit 1; `LC_ALL=C grep -n '[^ -~]'` exit 1). Banned-form grep
(`MATCH|WHEN OTHER|WITH|FOR EACH|CONST|FUNCTION|PARAMETER|LET|GOTO|*>`)
returned nothing — no pre-lock or cross-language leakage (ABA-19). No `USES`
line — precedent-consistent with accepted CU-141/CU-146 (both verified to
have no `USES` by `grep -L '^USES'`).

Route behavior is not the legality test (ask, A6): the parse failure
reproduced below is the pre-lock route demanding the old dotted TARGET
spelling; `TARGET PlutusV3` is the locked fixture's own spelling
(`family_vesting_claim.abas:2`).

### 3. Idiomaticity (quality) — PASS

Naming `FamilyMarloweEscrowWithCollateral` / `EscrowWithCollateral` follows
ABA-17. The per-leg message ladder ("escrow deposit cannot be verified" /
"escrow choice cannot be verified" / "escrow notification cannot be
verified" / "unsupported redeemer", `.abas:118,127,133,138`) mirrors ABA-22's
DO example (CU-017 `.abas:48,57,63,65`) and the accepted W4 convention
(CU-146's "ping transition cannot be verified" / "unsupported redeemer"). The
SELECT CASE reject-ladder shape, header key style, and narration structure are
byte-pattern-identical to the accepted CU-146/CU-142/CU-145 artifacts I read.
No deviation from accepted precedent found.

### 4. Honesty (blocking) — PASS

Every testable SOURCE.md/LIMITATIONS.md claim audited:

- **All nine pinned-semantics citations verify exactly at the pin** (my reads
  of the corpus repo copy): `Types.hs:337-338` `data InputContent = IDeposit
  AccountId Party Token Integer | IChoice … | INotify`; `Types.hs:161-162`
  `ChoiceId = ChoiceId BuiltinByteString Party`; `Types.hs:121-126` `Party =
  Address … | Role TokenName`; `Types.hs:140` `type AccountId = Party`;
  `:143` `type Timeout = POSIXTime`; `Scripts/Types.hs:85` `type MarloweInput
  = [MarloweTxInput]`, `:88-90` `Input InputContent | MerkleizedTxInput
  InputContent BuiltinByteString`; `Semantics.hs:736-738` `applyInput` only on
  `When`; `:793` `ApplyNoMatchError -> ApplyAllNoMatchError`; `:619-629` the
  When gate (endTime < timeout → NotReduced; timeout <= startTime →
  continuation; strictly inside → AmbiguousTimeIntervalReductionError).
- **"no 'Marlowe' in test/family"** (LIMITATIONS:35) — reproduced:
  `grep -ril marlowe test/family/` exit 1, no output.
- **"verified 0 corpus ValidityStart-vs-literal comparisons"**
  (LIMITATIONS:36) — reproduced by my own census over all 65 adabasic corpus
  artifacts containing `ValidityStart`: every operative `REQUIRE
  Ctx.ValidityStart <op> X` compares against a datum field
  (`ClaimDatum.Deadline`, `EscrowState.ReleaseDate`, …); every literal
  mention is inside comments. Zero literal comparisons.
- **"every party/account is a role token; no PaymentKeyHash"**
  (artifact `.abas:78-80`, LIMITATIONS:38) — verified: 24 `role_token`
  occurrences in the yaml; the only `address` hit is scenario prose in a
  Comment (yaml:153); no pkh/PaymentKeyHash parties.
- **"accepted W4 state-machine posture (CU-141/142/145/146)"** (SOURCE.md:32)
  — verified in `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`: all
  four ACCEPT at w4-r1 (2026-09-28). My posture census: CU-141 0 ACCEPT/1
  REJECT, CU-142 0/3, CU-145 0/5, CU-146 1 ACCEPT/3 REJECT — three strictly
  reject-all, CU-146 reject-ladder with one exact-accept leg; the citation is
  accurate in substance.
- **In-flight siblings correctly not credited as precedent**
  (LIMITATIONS:42) — coverage.jsonl shows CU-170/171/172 authored-pending-review,
  review queued; the lane grounded itself in accepted W4 instead. Honest.
- No overstated fidelity: the artifact nowhere claims to accept anything the
  source accepts; the net relation is stated in the required weaker/stronger
  form (strictly stronger).

### 5. License/provenance (blocking) — PASS

Artifact header `.abas:1-12` carries all required fields — unit-id, corpus-row
CC-0174, source-repo, source-commit (full 40-hex pin), source-path,
source-sha256 (matches my shasum), license Apache-2.0 (row license), purpose
spending, base-commit (campaign pin), date 2026-09-30, lane
`w6-cu-0174-adabasic` (matches coverage.jsonl's lane field; ABA-24(2) unit-based
id), reviewer `queued` — correct for a first-round artifact per ABA-24(1)
(queued-plus-reviewer-id is only for artifacts already through an earlier
round; this is r1). SOURCE.md mirrors all row/pin/path/sha/license/base/date
fields. No header line wrapping (the cabol artifact's r1 wrap issue does not
affect this file — each pin is on one line).

### 6. Parse evidence (blocking) — PASS — reproduced

VERIFICATION.md:25-30 records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line
`…abas:107:1: [ABAS-E2101] T`. I reproduced the gate myself, exactly as the
ask names it, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.abas
/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.abas:107:1: [ABAS-E2101] TARGET requires a dotted target name
parse exit: 1
```

Exit and location/code match; the recorded `…E2101] T` is a truncation
prefix of my full message. The failing construct is the locked-surface
`TARGET PlutusV3` (fixture spelling) rejected by the pre-lock route — the A6
scenario, not a defect. Coverage.jsonl's CU-174 row records the same exit,
diagnostic, and artifact sha256 I verified.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
sanctioned by the locked fixture, the Phase 8 authority (LD-A3/LD-A4), and
the adabasic style guide (ABA-01..06, 12, 17-20) — verified form-by-form
above; (b) the parse failure is reproduced by me and logged in
VERIFICATION.md. Per the verdict law, ACCEPT with the route rejecting records
as **accepted-pending-route**.

## Checks run (all executed this session)

1. `shasum -a 256` on artifact and pinned yaml — both match expected digests.
2. Full reads: rubric, artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md,
   style guide `sections/adabasic.md`, locked fixture
   `test/family/locked_fc01/family_vesting_claim.abas`, pinned yaml, pinned
   `Semantics.hs`/`Semantics/Types.hs`/`Scripts/Types.hs` regions.
3. `_build/install/default/bin/adabasic parse <artifact>` from the repo root —
   exit 1, diagnostic above.
4. `grep -ril marlowe src/ test/family/` — no matches (schema-absence claim).
5. ValidityStart census across all corpus adabasic artifacts — 0 literal
   comparisons.
6. Precedent verification: review-log.jsonl verdicts for CU-017 (pilot-r2
   ACCEPT) and CU-141/142/145/146 (w4-r1 ACCEPT); posture census of those four
   artifacts; shape comparison of CU-146 body against the artifact.
7. yaml line-ref spot-check of every citation in the artifact narration
   (all 26 refs checked against the yaml I read in full).
8. Pinned-semantics citation checks (nine excerpts, listed under class 4).
9. File hygiene: tab grep, non-ASCII grep, banned-form grep, `grep -L
   '^USES'` precedent comparison.
10. coverage.jsonl row for CU-174 (sha256, lane, diagnostic, state) — matches
    my observations.

## What I did NOT check

- I did not run `dune exec adabasic -- parse` via dune itself (the ask
  directs the `_build/install/default/bin/adabasic` path, which I used; no
  builds were run, per the ask).
- I did not verify the in-flight sibling artifacts CU-169/170/171/172 beyond
  their coverage.jsonl rows; they are not precedent and were not credited.
- I did not re-derive the Marlowe V1 semantics beyond the nine cited
  excerpts; the artifact's characterization of unexercised close/refund
  accounting (e.g., "close refunds all accounts") was taken from the pinned
  semantics' close semantics only insofar as the citations I read state it —
  the narration's account/refund claims at stage 4/5 closes rest on yaml
  structure I did verify.
- The translator's self-report is not in the repo and was not requested or
  reconstructed; SOURCE.md/LIMITATIONS.md controller assemblies were audited
  claim-by-claim as required, credited as proof for nothing.
- I did not check the unit's four sibling-language artifacts (separate
  reviews).
