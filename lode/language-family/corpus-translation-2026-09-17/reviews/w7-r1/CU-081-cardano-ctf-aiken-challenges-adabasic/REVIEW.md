# REVIEW — CU-081-cardano-ctf-aiken-challenges × adabasic (W7 round 1)

- **Verdict: ACCEPT** (accepted-pending-route: a6_confirmed true and the pre-lock route rejects)
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution after the Kimi
  allowance was exhausted (CLAUDE.md); date 2026-09-30.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-081-cardano-ctf-aiken-challenges/CU-081-cardano-ctf-aiken-challenges.abas`
- **Source of record:** `repositories/Invariant-0/cardano-ctf/43de1e4186674f10563f30b29cc2bc1f743cf30d`, path `bank_10_transfer/validators/bank.ak`

## Checks run (all executed in this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the artifact → `e190ceeb34e3298c132b1bd759282f18650175a952fc83bd807f3e412eb505c0` — matches the ask's pinned value.
2. `shasum -a 256` on the corpus source `bank.ak` → `682a8305b27be887940bf44fc5f36f1623ffb4f92858f0d4af433ac0938dea76` — matches the ask's expected value; file read IN FULL (167 lines).
3. Parse reproduction: `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-081-cardano-ctf-aiken-challenges/CU-081-cardano-ctf-aiken-challenges.abas` →
   diagnostic `/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-081-cardano-ctf-aiken-challenges/CU-081-cardano-ctf-aiken-challenges.abas:80:1: [ABAS-E2101] TARGET requires a dotted target name`, **exit 1** — reproduces VERIFICATION.md:30-33 exactly (the record truncates the same first line at "dott"). Line 80 of the artifact is `TARGET PlutusV3`, the locked spelling (ABA-03 DO); the pre-lock route wants the dotted `Cardano.PlutusV3` spelling (ABA-03 DON'T) — a locked-surface rejection, A6 evidence, not a defect.
4. `shasum -a 256` on the locked fixture `test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — matches the style-guide pin; fixture read in full.
5. Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` grep: contains `REJECT "refund is unavailable"` / `REJECT "unsupported redeemer"` (LD-A4 supplemental forms) and the apostrophe/REM-comment law — REJECT-with-quoted-message and `'` comments are authority-sanctioned.
6. Read `bank_10_transfer/lib/types.ak` and `lib/utils.ak` in the pinned checkout — verified the cross-file claims (below).
7. Read `bank_10_transfer/aiken.toml` → `license = "GPL-3.0"`, `plutus = "v3"` — confirms the header's license value and "Plutus V3 era" against the pinned checkout itself.
8. Corpus catalogue grep (`catalogue/tables/contract_catalogue.jsonl:81`, `.csv:82`): row CC-0081 carries **no license value** — the W7 user-ruling-promotion case the ask describes; disclosure judged, not the settled license question.
9. Coverage row grep (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`): lane `w7-cu-0081-adabasic`, state `authored-pending-review`, review `queued (W7 r1)` — header lane matches; `reviewer: queued` is correct for a round-1 artifact.
10. Convention greps across accepted precedents (CU-017/CU-152/CU-083/CU-084/CU-005 `.abas` lane lines; FC00 `port.abas` read in full) — see classes 3/5 below.

## Class 1 — Fidelity (blocking): PASS

The source's entire on-chain policy (config reference-input lookup, exactly-one bank input/output
census, account-credential filtering, the three-flow dispatch — transfer / deposit-withdraw /
account-open — with each flow's mint, token-presence, balance and fund-difference invariants, the
>2-input guard, and the final balance ≥ 0) is inexpressible on the locked surface: ABA-08 sanctions
only `Ctx.Signers` and `Ctx.ValidityStart` as context projections; ABA-13/ABA-20 record no
iteration, no value/mint predicates, no arithmetic, no other-output/reference-input datum access.
Every leg is recorded in LIMITATIONS.md (adabasic section, lines 39-46) with source citations I
verified line-by-line against the pinned `bank.ak`: bank.ak:14 (parameter), :15-19 (ignored
`_datum: Option<Data>`, `_redeemer: Void`), :23-24 (config lookup), :29-35 (bank input/output
census), :40-58 (account filter), :63 (fund_difference), :65-66 (mint read), :72-110 (transfer:
no-mint, four quantity_of>0 legs, summed balance conservation :106, fund_difference==0 :108),
:111-133 (deposit/withdraw: balance==input+fund_difference :131), :134-153 (open: exactly one
minted pair :135-136, name=="A" :141, quantity==1 :142, fund_difference>=0 :150,
balance==fund_difference :151), :154 (>2 fail), :160 (balance>=0), :164-166 (`else(_) { fail }`).
Cross-file claims verified in the checkout: `lib/types.ak:22,25` (`account_token_name = "A"`,
`config_token_name = "CONFIG"`), `lib/utils.ak:12-26` (config reference-input scan by token
quantity == 1 + inline ConfigDatum decode). "No signer and no deadline checks" is true of the
source. Purpose preserved (A9): `spending`, pinned by the source's `else(_) { fail }` — campaign
purpose-pinning convention. The inexpressible constants are recorded, not fabricated. No silent
simplification found.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is sanctioned: `'` apostrophe comments (fixture line 9; LD-A3;
authority grep confirms CABOL-marker rejection), `CONTRACT FamilyCardanoCtfBank` (fixture:1,
ABA-01), `TARGET PlutusV3` (fixture:2, ABA-03 DO), `VALIDATOR Bank` + indented
`SPENDING CONTEXT Ctx` (fixture:5-6, ABA-04), quoted `REJECT "bank fund accounting cannot be
verified"` (ABA-06; LD-A4 supplemental `REJECT "refund is unavailable"`, confirmed in the
authority), `END VALIDATOR`/`END CONTRACT` (fixture:14-15), four-space body indent (ABA-18).
No `USES` is legal (ABA-01 skeleton marks `USES`*; the accepted CU-152 precedent ships none with
the same no-datum-to-mirror justification). No invented syntax, no pre-lock forms (`WITH`,
`MATCH`, `TRANSACTION_*`, dotted TARGET all absent), no cross-language leakage, no embedded UPLC
(A7). The route rejection sits at the locked TARGET spelling — A6 evidence, not a defect.

## Class 3 — Idiomaticity (quality): PASS

The artifact reads like the accepted whole-policy-gap precedent CU-152
(`CU-152-...token-account.abas:57-69`): provenance/policy-summary comment block, purpose-pinned
spending shell, a single fail-closed `REJECT "<policy> cannot be verified"`, net-relation
statement in header and LIMITATIONS. Naming follows the FC00/fixture idiom (`Family<CardanoCtfBank>`
PascalCase, short validator role `Bank`, `Ctx`; FC00 `port.abas:1` `FamilyAlwaysAccept`/`Port`).
A single REJECT (rather than CU-017's one-per-leg ladder) is the correct spelling here — the
source redeemer is Void and dispatch is on tx shape, so there is no CASE arm to host per-leg
REJECTs, and LIMITATIONS.md:44 discloses the per-leg citation set folded under the single REJECT.
No non-idiomatic-but-legal construct found; no rule-id rewrite required.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited and confirmed: source sha256 (check 2), all bank.ak/types.ak/utils.ak
line citations (class 1), aiken.toml license and plutus v3 (check 7), Void redeemer / ignored
datum / no-signer / no-deadline statements (source read). The net acceptance relation is stated
honestly in both header (`.abas:70-77`: "accepts nothing … strictly stronger … must not be
deployed in the source's place") and LIMITATIONS.md:39,46 — ABA-22's required sentence, correct
direction (a single-REJECT validator accepts nothing; the source accepts a nonempty set).
LIMITATIONS.md:48 discloses rather than hides the unit-level posture divergence (pascard sibling
fail-open vs this artifact fail-closed) and leaves the reconciliation to the controller — per the
ask, a reconciliation item, not a per-cell defect; for adabasic, ABA-22(b) fail-closed is the
mandated rung (accepting would authorize unverified movement of bank funds). No overstated
fidelity, no missing limitation, no fabricated verification data. The lane's "parse not run,
controller-owned" disclosure matches the W7 process (VERIFICATION.md is the controller gate).

## Class 5 — License/provenance (blocking): PASS

The 12-key header block is complete and accurate (`.abas:1-12`): row id CC-0081, repo, pin
43de1e4…, path, source sha256 (verified), license GPL-3.0, purpose spending, base commit
2c2700dcc…, date 2026-09-30, lane `w7-cu-0081-adabasic` (matches coverage.jsonl), reviewer
`queued` — correct for a round-1 artifact never through an earlier round (ABA-24(1); ask §5).
License disclosure: the catalogue row's license record is empty (check 8) — the W7 user-ruling
promotion case; the header records GPL-3.0, LIMITATIONS.md:18/48 discloses the promotion and
non-verification, and I independently confirmed the value against the pinned checkout's own
`aiken.toml` (`license = "GPL-3.0"`). Disclosure proper; the underlying license question was
settled by the user on 2026-09-30 and is out of scope per the ask. Header keys are lowercase
(`unit-id:` etc.) rather than the ABA-02 DO example's `' Unit-ID:` — this is the uniform accepted
campaign convention (CU-017 pilot r1-ACCEPT, CU-152 W2, CU-083 W7 sibling all identical) and
ABA-02 itself calls the keys "campaign metadata convention, not language syntax"; recorded as an
observation, not a finding.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (adabasic section, lines 28-33) records the command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line — all reproduced by my own run
(check 3), byte-identical prefix. The state law cited matches the rubric A5/A6 protocol.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is authority-sanctioned
(class 2 enumeration: fixture lines 1-2, 5-6, 9, 14-15 + LD-A4 REJECT + ABA-01..06/18); (b) the
parse failure is reproduced (exit 1, same diagnostic at 80:1) and logged in VERIFICATION.md. The
artifact may be recorded **accepted-pending-route**.

## What I did NOT check

- Did not build (`dune`/`make` barred); I used the existing `_build/install/default/bin/adabasic`
  binary as the ask instructs. No staleness signal arose — the binary produced the recorded
  diagnostic.
- Did not review the cabol/pascard/karda/cardalog sibling artifacts as cells (their own W7-r1
  reviews own them); I read the unit SOURCE.md/LIMITATIONS.md/VERIFICATION.md as required and
  verified only claims bearing on the adabasic cell (plus the aiken.toml license fact).
- Did not re-verify the cabol section's `src/cps/transform.ml` line-range claims (cabol cell).
- Did not verify upstream licensing at repo HEAD or the 2026-09-30 user ruling itself (settled
  and out of scope per the ask; I verified the pinned checkout's declared license only).
- Did not execute any corpus code (barred; unnecessary for this review).
- Did not run the locked-fixture drift gate (`check_locked_fc01_sources.py`); I verified the
  fixture's pinned sha256 directly instead (check 4).

## Findings

None blocking; three non-blocking observations for the controller:

1. **Unit posture divergence (reconciliation item, disclosed):** the pascard sibling is a
   documented fail-open bare accept while this adabasic artifact fails closed — each language's
   highest available rung, disclosed at LIMITATIONS.md:48 and in both artifact headers; per the
   ask this is a controller reconciliation item, not a per-cell defect.
2. **VERIFICATION.md:33 truncates the diagnostic** at "TARGET requires a dott" (full line:
   "TARGET requires a dotted target name"); the recorded prefix is unambiguous and matches my
   reproduction — cosmetic only, no action required.
3. **Header key casing** lowercase vs ABA-02's DO-example casing — uniform accepted campaign
   convention (CU-017/CU-152/CU-083 identical); convention, not a defect.
