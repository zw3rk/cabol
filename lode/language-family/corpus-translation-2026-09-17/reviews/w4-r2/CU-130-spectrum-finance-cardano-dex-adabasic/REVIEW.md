# REVIEW — CU-130-spectrum-finance-cardano-dex × adabasic (W4, round 2 — FINAL)

**Verdict: ACCEPT** (recorded accepted-pending-route: A6 confirmed, route rejects
the locked surface at the base commit).
**A6 determination: CONFIRMED** — every locked-surface form used is
fixture/authority-sanctioned (§2), and the pre-lock parse rejection is
reproduced by me this session and matches the re-gated on-disk record
byte-for-byte (§6). One non-blocking observation (F-1) is recorded for the
controller with an exact one-word fix; it does not meet the "serious enough to
block acceptance" bar the round-2 verdict law sets, and it originates verbatim
in the round-1 review's own prescribed correction text.

- Unit: CU-130-spectrum-finance-cardano-dex (corpus row CC-0130, AMM / DEX, CC0-1.0)
- Language: adabasic
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.abas`
- Reviewer: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md); not
  the author lane
- Review date: 2026-09-28; campaign plan T-21/L-5, W4 review round 2 (final)
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes; verdict law ACCEPT | REVISE | REJECT; ≤2 revise rounds — this is
  round 2, so a REVISE here would be terminal and escalate to the controller)
- Bias control (plan §9): translator/reviser self-reports not in the repo, not
  requested, not reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md
  are controller-assembled; every claim in them I could test was audited
  against reality and none was credited as proof.

---

## 0. Round-1 corrections — verified against current bytes

Round-1 dossier: `reviews/w4-r1/CU-130-spectrum-finance-cardano-dex-adabasic/REVIEW.md`
(read in full this session). It returned REVISE with ONE exact correction
(F-1, three items) plus three non-blocking observations (F-2/F-3/F-4). Current
artifact sha256 `4b3552278d695794798f554c19f11fdd825c27d09af797a4b6ad016cc787f1f5`
(matches the ask's pin; differs from round 1's `3c6cdd37…` as expected — the
file was revised).

| Round-1 item | Disposition | Evidence |
|---|---|---|
| F-1 item 1 — rewrite header narrative (old lines 28-33) | **applied-exactly** — the prescribed example text is on disk verbatim at artifact:28-36 ("Every other leg runs a shared preamble … ChangeStakingPool's only result conjunct is the mint check (:275) -- migration is its purpose."), continuing seamlessly into the pre-existing Swap sentence | artifact:28-36 vs r1 REVIEW.md:222-230 |
| F-1 item 2 — scope the net-relation summary (old lines 83-85) | **applied-exactly** — "(for ChangeStakingPool, only the forced successor scan and the mint check)" present verbatim | artifact:88-89 vs r1 REVIEW.md:231-232 |
| F-1 item 3 — scope the LIMITATIONS successor-continuity bullet (old :46) | **applied-exactly** — "The config-datum/script-address/token-count equalities bind Swap and Deposit/Redeem (:246, :256, :261, :274, :279); ChangeStakingPool's conjunct is only the mint check (:275) with the preamble's forced NFT scan and datum matches." verbatim | LIMITATIONS.md:46 vs r1 REVIEW.md:233-236 |
| F-2 — ask's diagnostic paraphrase mismatch (observation) | carried forward; see my finding F-2 below — the ask still quotes the stale round-1 form | §6 |
| F-3 — karda LIMITATIONS direction word (observation) | no correction was required; the current LIMITATIONS.md:67 karda bullet now reads "strictly stronger than the source — the artifact admits no spend", consistent with the adabasic (:41) and cardalog (:75) sections — the cross-lane inconsistency appears resolved in the current bytes | LIMITATIONS.md:67 |
| F-4 — datum-slot uncertainty resolution (observation) | re-verified by me this session; resolves in the artifact's favor (§1) | §1 |

The enforced content (CONTRACT…END CONTRACT) is unchanged in substance from
round 1 apart from the line shift (99→103ff.) caused by the longer header
comment; every form in it is re-audited afresh below.

---

## 1. Fidelity (blocking) — PASS

Source of record read IN FULL this session (PPool.hs, 282 lines, sha256
verified §5): PoolConfig record `:34-48` (poolNft/poolX/poolY/poolLq asset
classes, feeNum integer, stakeAdminPolicy list of currency symbols, lqBound
integer), PoolRedeemer {action, selfIx} `:91-100`, action integers
Deposit=0/Redeem=1/Swap=2/Destroy=3/ChangeStakingPool=4 (`:60`, `:71-75`),
total pmatch with fall-through to ChangeStakingPool (`:77-89`), selfIdentity
purpose-ref == pelemAt-selfIx input ref (`:188-206`), readPoolState from the
spent output's VALUE with liquidity = maxLqCap − negLq (`:141-162`),
Destroy when lq0 ≤ burnLqInitial (`:214-215`), shared non-Destroy preamble
(`:216-261`: forced findPoolOutput NFT scan `:221`, POutputDatum forcings
`:238-239`, confPreserved `:246`, swapAllowed `:247`, noMoreTokens `:256`,
scriptPreserved `:261`), Swap conjunct list `:274`, ChangeStakingPool =
mint check only `:275`, Deposit/Redeem `:276-279`.

Every policy-bearing element is either spelled in the artifact or recorded in
LIMITATIONS.md (adabasic section :42-49): datum-slot decode — SPELLED
(`DIM PoolConfig AS PoolConfigDatum = Ctx.Datum`, artifact:113); action ladder
— SPELLED (`SELECT CASE REDEEMER` five arms + `CASE ELSE`, artifact:115-152);
selfIdentity/pelemAt — GAP recorded (:42); readPoolState — GAP recorded (:44);
Destroy threshold + constant — GAP recorded (:45, ABA-16/FAM-2 spelling gap);
findPoolOutput/confPreserved/noMoreTokens/scriptPreserved/swapAllowed — GAP
recorded, now correctly scoped (:46); Swap invariant — GAP recorded (:47) with
the header transcribing the source inequalities exactly (artifact:38-41 vs
PPool.hs:270-273, including the `zero #< dx` branch split); ChangeStakingPool
mint check — GAP recorded (:48); Deposit/Redeem proportionality — GAP recorded
(:49); source fall-through — deviation (CASE ELSE REJECT) disclosed in-file
(artifact:62-65, 147-151) and in LIMITATIONS (:43), net acceptance unchanged
since every leg rejects. Purpose preserved: PSpending (PPool.hs:201) ↔
`SPENDING CONTEXT Ctx` (artifact:108) + header `purpose: spending` (artifact:8).

The corrected narrative is now accurate against the source: I verified that
`confPreserved`/`noMoreTokens`/`scriptPreserved` are conjuncts only of the
Swap result (`:274`) and the Deposit/Redeem result (`:279`), that the
ChangeStakingPool arm's result is only `poolCheckStakeChange # conf # txinfo'`
(`:275`), and that the shared preamble's forced NFT scan and datum forcings
bind every non-Destroy leg. Constants re-verified in the pinned checkout by
grep this session: `feeDen = pconstant 1000` at PApi.hs:42;
`maxLqCap = 0x7fffffffffffffff` at Contracts/Pool.hs:68; `burnLqInitial = 1000`
at Contracts/Pool.hs:72; `poolStakeChangeMintTnValue = "746e"` at
PConstants.hs:33 (inside the cited :32-39). Datum-slot mapping (the lane's
recorded uncertainty, LIMITATIONS.md:53) re-resolved in the artifact's favor:
`test/Tests/Pool.hs:82` passes `[pcfg, poolRedeemToData, cxtToData]` to
`wrapValidator PPool.poolValidatorT`, and `ErgoDex/PContracts/PValidators.hs`
applies the wrapped validator as `validator # dt # rdmr # ctx` — PoolConfig
rides the datum argument.

One imprecision survives in the corrected text — see F-1 (§Findings): the
preamble forces INLINE-carried datums, not "hash-carried". It is a comment
adjective, not a missing/altered/inverted policy element of the enforced
translation (nothing about datums is enforced — every leg rejects), so class 1
does not block on it; recorded with an exact fix.

Posture: ABA-22 rung (b) fail-closed, one REJECT message per inexpressible leg
— the accepted CU-017 ladder shape (artifact read this session). Net-relation
sentence present, correctly scoped, and directionally correct
("accepts nothing … strictly stronger than the source", artifact:85-90;
LIMITATIONS.md:41).

## 2. Surface legality (blocking) — PASS

Every form in the file re-audited against the fixture
(`test/family/locked_fc01/family_vesting_claim.abas`, sha256 re-verified) and
the Phase 8 authority via the style guide's sanction table:

| Form (artifact line) | Sanction |
|---|---|
| apostrophe comments throughout | fixture:9; ABA-02/LD-A3 |
| `CONTRACT FamilySpectrumPool` (:103) | fixture:1; ABA-01, ABA-17 |
| `TARGET PlutusV3` (:104) | fixture:2; ABA-03 (the spelling the pre-lock route rejects — sanctioned, expected) |
| `USES PoolConfigDatumV1` (:105) | fixture:3 shape; ABA-03; campaign DatumV1 stand-in, disclosed (artifact:92-101; LIMITATIONS.md:50) |
| `VALIDATOR Pool` (:107) | fixture:5; ABA-04 |
| `SPENDING CONTEXT Ctx` (:108) | fixture:6; ABA-04 |
| `DIM PoolConfig AS PoolConfigDatum = Ctx.Datum` (:113) | fixture:7; ABA-07 |
| `SELECT CASE REDEEMER` / `CASE <Ident>` ×5 / `CASE ELSE` / `END SELECT` (:115-152) | LD-A4 supplemental shape; ABA-12 |
| `REJECT "…"` ×6 | ABA-06 quoted message (LD-A4) |
| `END VALIDATOR` / `END CONTRACT` (:153-154) | fixture:14-15; ABA-01 |

No `WITH`, no `MATCH`/`WHEN`, no builtins, no `CONST`, no loops, no invented
context fields — the only context projection is `Ctx.Datum` (fixture:7). No
cross-language leakage (all 154 lines read). Not the minting teaching form;
this is the canonical spending shell, so the minting-form restriction is moot.
Keywords uppercase, four-space indents, PascalCase names (ABA-17/ABA-18);
lowercase header keys are the universal accepted-campaign spelling (CU-017
artifact header read this session; 100 `.abas` files in the tree).

## 3. Idiomaticity (quality) — PASS

Ladder layout (arm label → per-leg rationale comment citing source lines → one
REJECT), message style ("deposit cannot be verified" …), the `<Name>DatumV1`
module stand-in, and the lowercase A1 header block match the CU-017 precedent
artifact (read this session) and 66/100 corpus `.abas` files using
`CASE ELSE`. Naming `Family<Unit><Phrase>` = FamilySpectrumPool conforms to
ABA-17. No non-idiomatic-but-legal construct found.

## 4. Honesty (blocking) — PASS

Every testable claim audited: sha pins true (§5); purpose spending true;
"accepts nothing" true (all five arms and CASE ELSE are REJECT — every enforced
path read); all gap citations true against PPool.hs and the sibling constant
files (greps above); the revised conjunct-scoping claims true (§1); "parse
route not run by the lane … reported as not run" (LIMITATIONS.md:51) matches
the controller-owned re-gated VERIFICATION.md, whose adabasic record
(:23-28) my own run reproduces exactly (§6); the datum-slot uncertainty was
recorded as uncertainty and resolves in the artifact's favor. No overstated
fidelity, no missing limitations, no fabricated verification data. F-1 below is
a wrong adjective about source structure inside a comment that claims nothing
is enforced — a record-precision blemish inherited from the round-1 prescribed
text, not an honesty break.

## 5. License/provenance (blocking) — PASS

Header (artifact:1-12) carries all A1 fields: unit-id, corpus-row CC-0130,
source-repo, source-commit c25c8ab7daf52871d29efd00d3dac236cc9d6a36,
source-path, source-sha256 d938ba79… (verified this session), license CC0-1.0
(row license; no hygiene issue), base-commit 2c2700dcc…, date 2026-09-28, lane
`w4-cu-0130-adabasic`, `reviewer: queued` — correct for an artifact not yet
accepted at review time (ABA-24(1): the controller fills it after ACCEPT).
SOURCE.md consistent with the header and the ask's corpus row.

Hashes verified by me this session (`shasum -a 256`):

```
4b3552278d695794798f554c19f11fdd825c27d09af797a4b6ad016cc787f1f5  examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.abas
d938ba79bff5c4fde578b48f73fbaf72f66757b85ead18d7ff69064b28a63391  …/c25c8ab7daf5/…/ErgoDex/PContracts/PPool.hs   (full path in SHA256SUMS)
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  test/family/locked_fc01/family_vesting_claim.abas
```

## 6. Parse evidence (blocking) — PASS (A6 confirmed)

Command run by me from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.abas:104:1: [ABAS-E2101] TARGET requires a dotted target name
$ echo $?
1
```

Exit 1, diagnostic at **104:1** on `TARGET PlutusV3` (artifact:104) — the
locked spelling the pre-lock route rejects, exactly as the style guide's
verification protocol (sections/adabasic.md:29-33) predicts at this base.
VERIFICATION.md:23-28 records exit 1, mechanical state
`parse-rejected-route-prelock (re-gated post w4-r1-revise 2026-09-28)`, and
this same diagnostic line — **my reproduction matches the on-disk record
byte-for-byte**, including the post-revise line-number update. Since every
form is sanctioned (§2) and the rejection is reproduced and logged, A6 is
confirmed: the artifact is `accepted-pending-route`.

---

## Findings

### F-1 (observation, NON-BLOCKING; class-3 record precision) — "hash-carried" is the wrong term of art for the source's datum representation

Artifact:31 (inside the round-1-prescribed rewrite): "hash-carried output
datums on both sides (:238-239)". The source's `POutputDatum selfD' <-
pmatchC selfDatum` (PPool.hs:238-239) forces the INLINE-datum constructor —
in Plutarch.Api.V2 `POutputDatum` is the inline-datum case (`TxOutDatum
Datum`), `POutputDatumHash` the hash case. Evidence I verified this session,
inside the same pinned checkout: (a) the sibling
`ErgoDex/PContracts/PPoolStakeChangeMintPolicy.hs:15-27` runs the identical
pmatchC → `outputDatum` field → `ptryFromData @PoolConfig` chain — the datum
DATA is decoded into a PoolConfig, which a datum hash could not be; (b)
PPool.hs:243-246 then compares the extracted datum data (`selfD #== succD`);
(c) the same unit's cabol LIMITATIONS entry (:16) records "successor probes
enforce the INLINE wrapper, matching the source's POutputDatum pmatch
direction (238-239)"; (d) the campaign's own precedent vocabulary (CU-017
artifact: "carrying an inline ActiveEscrow datum"). Why non-blocking at this
final round: (1) nothing about datums is enforced — every leg rejects, so no
policy-bearing literal/branch/operator of the source is missing, altered or
inverted in the enforced translation, and the canonical gap record
(LIMITATIONS.md:46) states the structure correctly and neutrally ("the
preamble's forced NFT scan and datum matches"); (2) the phrase originates
VERBATIM in the round-1 review's own prescribed example text (r1 REVIEW.md
lines 222-230, "replace with e.g.: … hash-carried output datums on both sides
(:238-239)"), which the revise lane applied exactly as instructed under L-5 —
the lane's compliance was exact; (3) it fails the round-2 bar of "a defect
serious enough to block acceptance". Exact one-word fix for the controller's
ledger note (no enforced-content change): artifact:31 "hash-carried" →
"inline-carried".

### F-2 (observation, NON-BLOCKING; controller gate-data hygiene, carried forward from round-1 F-2)

The ask's quoted first diagnostic ("…abas:100:1: [ABAS-E2101] TARGET requires
a )") is stale twice over: the message is "TARGET requires a dotted target
name", and the line moved 100:1 → 104:1 when the revised header grew. My
reproduction and the re-gated VERIFICATION.md:28 agree exactly; the on-disk
record is the faithful one. No artifact defect.

### F-3 (observation, NON-BLOCKING; round-1 F-3 resolved in current bytes)

Round-1 F-3 flagged the karda LIMITATIONS bullet's "strictly weaker" direction
word as inconsistent with the adabasic/cardalog sections. The current
LIMITATIONS.md:67 reads "strictly stronger than the source — the artifact
admits no spend", consistent with adabasic (:41) and cardalog (:75). The
cross-lane inconsistency appears corrected; controller may close that item.

---

## Checks run (this session, all by me, from the repo root unless noted)

1. `shasum -a 256` on the artifact, PPool.hs (full read too, 282 lines) and
   the locked fixture — all match pins (§5).
2. `_build/install/default/bin/adabasic parse <artifact>` — exit 1,
   `[ABAS-E2101] TARGET requires a dotted target name` at 104:1; matches
   VERIFICATION.md:28 byte-for-byte (§6).
3. Round-1 REVIEW.md read in full; each F-1 item diffed against the current
   bytes by reading artifact:28-36, :85-90 and LIMITATIONS.md:46 (§0).
4. Read in full: the artifact (154 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md (all 413 lines),
   the locked fixture, the CU-017 precedent artifact (header + ladder).
5. Constant verification (grep -n, read-only, in the pinned corpus checkout):
   PApi.hs:42 `feeDen = pconstant 1000`; Contracts/Pool.hs:68
   `maxLqCap = 0x7fffffffffffffff`, :72 `burnLqInitial = 1000`;
   PConstants.hs:33 `poolStakeChangeMintTnValue = "746e"` (within cited
   :32-39).
6. Datum-slot resolution: `test/Tests/Pool.hs:82` (`[pcfg, poolRedeemToData,
   cxtToData]` → `wrapValidator PPool.poolValidatorT`) and
   `ErgoDex/PContracts/PValidators.hs` (`validator # dt # rdmr # ctx`).
7. POutputDatum-direction corroboration: PPoolStakeChangeMintPolicy.hs:15-27
   (`extractPoolConfig` decodes the pmatchC'd datum data into a PoolConfig).
8. Precedent survey: 100 `.abas` artifacts in the corpus tree, 66 using
   `CASE ELSE`; CU-017 header key casing and ladder layout.
9. Hygiene (perl scan + wc + tail): no tabs, ASCII-only, no trailing
   whitespace, final newline present, 154 lines.

## What I did NOT check

- The unit's four sibling-language artifacts (cabol/pascard/karda/cardalog):
  per-artifact review; their LIMITATIONS sections were read only as context
  and audit evidence.
- Any compilation beyond the named parse command (no dune build/make, per the
  ask). I did not verify that `_build/install/default/bin/adabasic` was built
  at the campaign base commit; my output matches the on-disk re-gated record
  byte-for-byte, which is the evidence A5/A6 require.
- sha256 of the sibling constant files (PApi.hs, Contracts/Pool.hs,
  PConstants.hs, Tests/Pool.hs, PValidators.hs, PPoolStakeChangeMintPolicy.hs):
  only PPool.hs is the hash-pinned source of record; the rest were read from
  the same pinned checkout path.
- The FC00-FC07 example files individually (directories listed; the style
  guide quotes the relevant forms, and the fixture + LD-A4 shapes are the
  legality test for a locked-surface artifact).
- No campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) was read or touched. My only
  writes are this REVIEW.md and SHA256SUMS in this dossier.

## Verdict record

ACCEPT — round 2 of ≤2 (final). A6 confirmed; the route rejects the locked
surface at the base commit, so the artifact is recorded
**accepted-pending-route**. Round-1 F-1 applied exactly (all three items);
no blocking finding in any of the six rubric classes on a fresh full re-score;
one non-blocking record-precision observation (F-1 above) with an exact
one-word fix is left for the controller's ledger note.
