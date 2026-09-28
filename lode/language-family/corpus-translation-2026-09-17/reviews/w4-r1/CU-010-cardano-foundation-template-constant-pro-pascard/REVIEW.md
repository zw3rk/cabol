# REVIEW (W4 round 1) — CU-010-cardano-foundation-template-constant-pro x pascard

**VERDICT: ACCEPT** (coverage: **accepted**; **a6_confirmed: true**) — zero findings in
all six rubric classes. The artifact is a route-register PAS-17 shell-1 translation
(`program / params Context / type record / type action enum / begin`) of the
dual-endpoint Scalus AMM validator, rendering the spending leg with the minting
endpoint dropped and recorded, all three redeemer branches as documented fail-open
bare accepts (PAS-19(c), CU-084/CU-104 precedent line), the redeemer constructor
order preserved (PAS-18), and the net acceptance relation (weaker) stated with an
accurate enumeration of what passes. The mechanical gate reproduces exactly: exit 0,
first diagnostic line `name: CardanoFoundationTemplateConstantPro`, matching
VERIFICATION.md byte-for-byte. The artifact parses clean because shell 1 is a
route-register shell (no era clause) — A3 sanction was judged by the evidence
registers, not by route acceptance, and every form used is sanctioned; this is a
plain accept, not accepted-pending-route.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-010-cardano-foundation-template-constant-pro/CU-010-cardano-foundation-template-constant-pro.pascard`
- Artifact sha256: `1e9db31f7ddf28965a4aca17856a5da5fe371dd3190298888ce26f643b5b4eeb` (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0010 — re-verified this session against `catalogue/tables/contract_catalogue.jsonl` of the corpus checkout: "Cardano Foundation template — Constant-product AMM (Scalus)", Canonical use case "AMM / DEX", Category "DeFi / exchange", Script purpose **"Spending + minting"** (the dual-purpose reading the header's compound `purpose: spending/minting` records)
- Corpus source of record: `…/cardano-templates/cbc86fc5d5a2/constant-product-amm/fullstack/scalus/AmmValidator.scala`, sha256 `9ba46ada5205af7ad6c2ccbd32b5e6974009a2b45ffce174514113d099b7320d` — re-verified this session with `shasum -a 256`, matches the header/SOURCE.md pin; read in full (212 lines)
- License: MIT — verified this session at the pinned repo (`…/cbc86fc5d5a2/LICENSE` line 1 "MIT License")
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; `git log --oneline 2c2700dcc..HEAD -- src/pascard` is empty (ran this session) — the working-tree pascard parser is the baseline parser

## Reviewer identity

Model `GLM-5.3` (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 fourth substitution after the Kimi
allowance was exhausted (CLAUDE.md); date 2026-09-28; W4 review round 1 (campaign plan
T-21). Reviewer is not the author lane; the translator's self-report was never seen or
requested (bias control, plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md were
treated as controller-assembled claims and audited against reality; none were credited
as proof.

## Class 1 — Fidelity (blocking): PASS

Source policy inventory (`AmmValidator.scala`, read in full this session) against the
artifact and the pascard section of LIMITATIONS.md — every line citation below was
checked against the source file:

| Source element (AmmValidator.scala lines) | Disposition | Evidence |
|---|---|---|
| Dual-endpoint `DataParameterizedValidator`: `spend` (:87-124) + `mint` (:66-86); "All invariant checks are performed by the spending endpoint" (:45) | spending leg rendered (the source's own invariant carrier); minting endpoint dropped and recorded — judged per the recording, not the gap | artifact :4-20; LIMITATIONS pascard :26; A9 |
| `AmmRedeemer` constructor order Deposit/Redeem/Swap (:36-39) | **preserved** — `type AmmAction = (Deposit, Redeem, Swap);` binds Constr 0/1/2 in source order, no constructor dropped, exhaustive 3-branch case | artifact :78, :80-90; PAS-18 |
| Redeemer payloads `Deposit(x0,x1)` / `Redeem(lp)` / `Swap(t0In,amountIn,minAmountOut)` (:37-39) | dropped — no constructor-payload binding (PAS-13, PAS-15(3)); positivity (:133,:164,:191) and slippage (:203) recorded as going with them | LIMITATIONS pascard :28 |
| `AmmDatum(r0,r1,lpSupply)` BigInt fields (:22-27) | **preserved as ABI** — three `Integer` record fields; honestly stated ABI-only, no branch reads any field | artifact :73-77; LIMITATIONS pascard :33 |
| `AmmParams(t0,t1,feeNumerator,feeDenominator)` (:14-20) | unconsumed — no validator-parameter form (PAS-21(3)); nothing fabricated (no const, no invented hash) | artifact (no const section); LIMITATIONS pascard :31 |
| Deposit handler: `x0>0 && x1>0` (:133); initial-mint `sqrt(x0*x1)` (:136); ratio `x0*r1 === x1*r0` (:138); `lp0/lp1` pro-rata + `min` (:139-141); `lpMinted>0` (:144) | dropped — arithmetic (PAS-15(11): only `>=` evidenced; no `+ - * div`, no sqrt/min) | LIMITATIONS pascard :27 |
| Redeem handler: `lp>0`, `lp<=lpSupply` (:164-165); `out0/out1 = lp*r{0,1}/lpSupply` (:167-168) | dropped — same PAS-15(11) family; supply-exceeding redeems named in the header's fail-open enumeration | artifact :47-49; LIMITATIONS pascard :27 |
| Swap handler: `amountIn>0` (:191); fee-adjusted out formula (:193-201); `amountOut >= minAmountOut` (:203); k-invariant `newR0*newR1 >= r0*r1` (:204) | dropped — arithmetic + only-`>=` gap; slippage and k-invariant violations named in the header | LIMITATIONS pascard :27-28; artifact :49-50 |
| Datum-transition equalities `newDatum === expectedDatum` (:151, :175, :207) | dropped — no output-datum read / no equality over records | LIMITATIONS pascard :29 |
| `findPoolOutput` unique-continuing-output lookup (:57-63); `readPoolDatum` inline-datum reads (:51-54, :74, :78, :102); `findOwnInputOrFail` (:97) | dropped — no output/input scan, no partial lookup (PAS-15(6)/(8)); recorded at family granularity | LIMITATIONS pascard :29 |
| Reserve binding `quantityOf(t0)===newDatum.r0` / `quantityOf(t1)===newDatum.r1` (:116-123), the source's own anti-drain guard (comment :113-115) | dropped — no Value operations (PAS-15(12)); the header names the source comment and calls the guard unrenderable | artifact :34-38; LIMITATIONS pascard :30 |
| Mint endpoint: pool-input scan by script credential (:68-73), LP-delta `===` minted sum (:81-85) | dropped with the endpoint — inexpressible (PAS-15(6)/(12), PAS-11) | LIMITATIONS pascard :26 |
| Error strings `ReserveT0Mismatch`/`ReserveT1Mismatch` (:210-211) | dropped — no reject channel (PAS-07) | LIMITATIONS pascard :34 |
| No signers, no time fences anywhere in the source | none added — verified against the full source read | artifact :50-51 |

Net acceptance relation: LIMITATIONS pascard :32 states **weaker** — accepts every
source-valid and every source-invalid Deposit/Redeem/Swap — and the header (:46-51)
enumerates the passing invalid classes (forged output datums, zero-amount and
supply-exceeding redeems, deposit ratio mismatches, slippage and k-invariant
violations, reserve-draining outputs). That enumeration is accurate against the
source. PAS-19's net-relation requirement is satisfied. No silent simplification
found: the only things the artifact spells (constructor order, datum ABI) are
correct, and everything else is recorded with a style-rule citation.

## Class 2 — Surface legality (blocking): PASS

The file is exactly PAS-17 **shell 1** (clauseless route register): `program N;` /
`params Context` / `type … record … end;` / `type A = (…);` / `begin … end.` — no era
clause, no `purpose` clause (the purpose lives only in the provenance header), pinned
by the accepted pilot precedents CU-005/CU-017. Structural line-for-line match with
`CU-005-…-auction-aike.pascard:37-60` (read this session): same clause order, same
record form, same action-enum form, same `case Context.Redeemer of` dispatch.

- `type AmmDatum record … end;` — PAS-04 datum record (FC05:7-12, FC06:8-13); fields typed `Integer` only ✓
- `type AmmAction = (Deposit, Redeem, Swap);` — PAS-04 action enum (FC05:13, FC06:14) ✓
- `case Context.Redeemer of` with bare constructor labels and `begin … end` branches; Deposit/Redeem close `end;`, final Swap closes bare `end`, case closes bare `end`, program `end.` — PAS-06 punctuation exact (FC05:15-26, CU-005:47-60) ✓; exhaustive over all three declared actions, no `otherwise` branch ✓
- bare `accept` per branch — PAS-07; precedented inside case branches (CU-005 Bid/Withdraw, PAS-18's CU-005:51-53) and as whole-program posture (CU-084, CU-104, both read this session) ✓
- `(** … *)` header — PAS-02 (FC05:1-3, FC06:1-4); no foreign comment forms anywhere in the file ✓
- No `plutus v3` + FC04-mint-forms composition (no mint forms at all — the known grammar trap does not apply); no `uses`, no `var`/`as` locked-register plumbing, no `reject`, no `and`/`or`, no `if`, no loops, no cross-language leakage, no invented identifiers ✓

A3 judged by sanction (fixture + FC00–FC07 + style guide + PAS-17), not by route
acceptance; every form used is in the route register.

## Class 3 — Idiomaticity (quality): PASS

- Reads like the canonical FC05/FC06 family shape and the same-repo accepted pilot CU-005 (auction, shell 1, r1 ACCEPT per PAS-16) — identical skeleton, indentation (2-space clauses, 4-space statements), and case punctuation.
- Program name `CardanoFoundationTemplateConstantPro` — PascalCase derived from the unit slug (PAS-14), matching `CardanoFoundationTemplateAuction` (CU-005:37).
- Type names PascalCase (`AmmDatum`, `AmmAction`), record fields lowercase, keywords lowercase — PAS-14 ✓.
- `lp_supply` snake_case field — **recorded as an observation, not a finding**: PAS-14's general DON'T on snake_case identifiers is in tension with the uniform accepted campaign practice of source-field-preserving snake_case record fields (CU-005:41 `highest_bidder`, r1 ACCEPT; CU-061:101 `min_signatures`; CU-123:43-45; CU-135:50-52; CU-048:108; CU-097:66-67; CU-024:64; W4 peers CU-141/CU-142 `secret_hash` — all grepped this session). Renaming to `lpsupply` would deviate from every accepted sibling; the artifact follows precedent.
- Compound `purpose: spending/minting` — CU-037:63 and CU-061:90 precedent (grepped this session); the divergence from CU-006's bare `spending` for a dual-purpose shape is disclosed in LIMITATIONS pascard :37.
- Lane id `w4-cu-0010-pascard` — matches the W3/W4 wave convention (`w3-cu-0104-pascard`, `w4-cu-0225-pascard`, … grepped this session); the pilot's retired `pilot-cu-0084-pascard` form is not used ✓ (PAS-21(2)).

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was audited:

- Both sha256 pins verified independently (`shasum -a 256`, this session): artifact `1e9db31f…4eeb`, source `9ba46ada…7320d`.
- All source line citations in the header and LIMITATIONS checked against the full source read: :14-20, :22-27, :36-39, :41-45, :45, :51-54, :57-63, :66-86, :68-73, :81-85, :113-115, :116-123, :133-144, :151, :164-175, :191-207, :203, :210-211 — all accurate.
- "The source has no signers or time fences; none is added" — verified against the full source read (no signatory/time checks exist).
- "Same-repo dual-purpose precedents CU-005/CU-006/CU-008" — verified: CU-006:17 "dual-purpose DataParameterizedValidator (spend + mint…)", CU-008:26-27 cites the same line; all three are cardano-foundation template units (SOURCE.md list).
- VERIFICATION.md pascard entry reproduced exactly (see class 6).
- LIMITATIONS states its own uncertainties (render-leg choice with the CU-104 alternative, sibling artifacts unread, CU-006 purpose-spelling divergence, parse gate not run by the lane) — disclosures, not overstatements. The "parse gate not run by the lane" claim is consistent with the controller-run VERIFICATION.md record and with my own reproduction.
- Nothing is credited from the self-report: the fail-open posture was validated against the source (all legs genuinely below the expressive subset — every leg needs arithmetic, output scans, or Value ops) and against the accepted CU-084/CU-104 precedent line, not against the lane's say-so.

## Class 5 — License/provenance (blocking): PASS

Header (:58-69) carries every A1 field: unit-id, corpus-row CC-0010, source-repo,
source-commit, source-path, source-sha256 (verified), license MIT (verified at the
pinned repo LICENSE), purpose, base-commit, date 2026-09-28, lane, reviewer. The
`reviewer: queued (a senior review is pending; you never self-accept)` field is
correct for a round-1 artifact (no earlier review round; the ask's
queued-plus-reviewer-id form applies only to artifacts already through a round) and
matches the accepted W3 peer form (CU-104). SOURCE.md's pascard section agrees with
the header (path, purpose spending/minting, provenance verified). No GPL/AGPL
hygiene issue (MIT).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the mechanical gate for pascard: exit 0, mechanical state
parsed-clean, first diagnostic line `name: CardanoFoundationTemplateConstantPro`.
Reproduced this session, exactly as the ask specifies:

```
$ cd /Users/angerman/Projects/zw3rk/cabol
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-010-cardano-foundation-template-constant-pro/CU-010-cardano-foundation-template-constant-pro.pascard
name: CardanoFoundationTemplateConstantPro
params: [Context]
body: [case]
$ echo $?
0
```

Exit 0; first diagnostic line matches VERIFICATION.md byte-for-byte. The binary was
already present at `_build/install/default/bin/pascard` (symlink to the built exe);
nothing was built. `git log --oneline 2c2700dcc..HEAD -- src/pascard` is empty, so
the parser I ran is the baseline parser at the campaign pin.

## A6 determination

**a6_confirmed: true.** (a) Every form the artifact uses is authority-sanctioned:
shell 1 (PAS-17(1), CU-005/CU-017), PAS-04 record + action enum, PAS-06 case
dispatch, PAS-07 bare accept, PAS-02 header — all route-register/fixture-sanctioned,
with no locked-register-only forms in the file. (b) There is no parse failure to
reproduce: the artifact parses clean on today's route, which is the expected outcome
for a route-register artifact per the style guide's parse-gate note. Parsed-clean is
not itself the legality test (ask's A3 caveat) — sanction was judged separately in
class 2 — so this is a plain ACCEPT, not accepted-pending-route.

## Checks run this session

1. `shasum -a 256` on the artifact and the corpus source — both match the pins (output above).
2. Full read of `AmmValidator.scala` (212 lines) — line-citation audit.
3. Full read of the artifact, SOURCE.md, VERIFICATION.md, LIMITATIONS.md.
4. `_build/install/default/bin/pascard parse <artifact>` from the repo root — exit 0, diagnostics above.
5. `git log --oneline 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f..HEAD -- src/pascard` — empty (baseline parser).
6. Read of style authorities: `sections/pascard.md` (full), locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard` (sha256 `3a8ae2ce…961`,
   matches the style-guide §5 pin), FC05 `vault.pascard`, FC06 `port.pascard`;
   PHASE8-DESIGN-ACTIONS.html confirmed present (its shell rulings are encoded in
   PAS-17, which this artifact satisfies).
7. Precedent greps across `examples/corpus-idiomatic/cardano-2026-08-29/`: lane ids
   (W3/W4 convention), compound purpose fields (CU-020/037/061/150/153), snake_case
   record fields (CU-005/061/123/135/048/097/024/141/142), and reads of
   CU-005 :37-60, CU-084 :40-60, CU-104 (full), CU-006/CU-008 header lines.
8. Catalogue row CC-0010 and pinned-repo LICENSE read from the corpus checkout
   (read-only; no corpus code executed).

## What I did NOT check

- The other four languages' artifacts in this unit (.cabol/.abas/.karda/.clog) and
  their parse gates — cross-language reconciliation is controller-owned and this
  review is the pascard cell only.
- The controller's "90/90 provenance_ok" wave claim (SOURCE.md:15) — only this
  unit's slice was verified.
- No dune build / make was run (ask forbids); the parse gate used the pre-existing
  installed binary.
- No corpus code was executed (ask forbids); corpus reads were limited to the
  source file, catalogue row, and LICENSE.
- The translator's self-report is not in the repo and was neither requested nor
  reconstructed (bias control); SOURCE.md/LIMITATIONS.md claims were audited as
  controller-assembled material and credited only where independently verified.
