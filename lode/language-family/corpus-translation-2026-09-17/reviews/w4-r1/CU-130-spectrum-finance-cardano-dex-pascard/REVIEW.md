# Senior review — CU-130-spectrum-finance-cardano-dex × pascard (W4 round 1)

**Verdict: ACCEPT** (a6_confirmed = true; plain accept — the artifact parses clean on
today's route, so no accepted-pending-route caveat is needed)

Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max — review provider per the user's 2026-09-28 fourth substitution
(CLAUDE.md), date 2026-09-28. Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
W4 review round 1 (campaign plan T-21). Reviewer is not the author lane.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.pascard`
Source of record: `cardano-dex-contracts-onchain/ErgoDex/PContracts/PPool.hs` at
spectrum-finance/cardano-dex-contracts c25c8ab7daf52871d29efd00d3dac236cc9d6a36 (CC-0130, CC0-1.0).

---

## 1. Fidelity (blocking) — PASS

The source policy (read in full, 282 lines) decomposes into: the PSpending purpose
match (:201); selfIdentity outRef equality via redeemer `selfIx` + `pelemAt` (:190,
:198, :203-206); `readPoolState` reserve/liquidity reads incl. `maxLqCap - negLq`
(:141-162, :156); Destroy's `lq0 <= burnLqInitial` (:215); and for all other actions
the successor scan `findPoolOutput` (:165-175), config-datum (:246), address (:261)
and value-length (:256) preservation, then per arm Swap's fee'd constant-product
bound with `dlq == 0` and `swapAllowed = lqBound <= rx0*2` (:247, :263-274),
ChangeStakingPool's exactly-one `(head stakeAdminPolicy, "746e")` mint (:177-184,
:275), Deposit/Redeem's proportional bounds (:277-279).

What the artifact expresses: the spending purpose (`.pascard:94`, matching the
source's PSpending — purpose not swapped) and the five-arm redeemer dispatch in
exact source constructor order Deposit=0, Redeem=1, Swap=2, Destroy=3,
ChangeStakingPool=4 (`.pascard:95` vs PPool.hs:71-75 — PAS-18 satisfied, no
constructor dropped or reordered). Every other policy element is recorded in
LIMITATIONS.md (pascard section) with per-leg source line citations I verified
against the file: Value reads (PAS-15(12)), arithmetic and every equality/`<=`
(PAS-15(11) — only `>=` is evidenced per the style guide; bare `=` dispatch is
explicitly a PAS-06 DON'T), the output scan and `pelemAt` indexing (PAS-15(6)/(7)/(8)),
datum field types asset-class/currency-list (PAS-04/PAS-15(10)), the stake-change
mint (PAS-11 forbids invented mint accessors; MintsExactlyOne is minting-purpose
only per the wave note), the constants maxLqCap 0x7fffffffffffffff (Contracts/Pool.hs:68),
burnLqInitial 1000 (Pool.hs:72), feeDen 1000 (PApi.hs:42), token name "746e"
(PConstants.hs:33 — all four verified by me in the pinned checkout; they feed only
inexpressible legs and are not declared, PAS-21(3)), the selfIx indirection
(LIMITATIONS:33), the `pmatch'` default-to-ChangeStakingPool sub-domain where the
artifact is stricter (LIMITATIONS:31, verified against PPool.hs:77-89), the dropped
error strings (LIMITATIONS:34), and the net acceptance relation — weaker — as
PAS-19 requires. No silent simplification found; no source leg is missing from the
record. Posture is deferred to senior review per PAS-19 — set below (§7).

## 2. Surface legality (blocking) — PASS

The artifact uses exactly one shell, PAS-17(2) "params-before-purpose, no era
clause": `program SpectrumFinanceCardanoDex;` / `params Context` / `purpose
spending` / `type PoolAction = (…);` / `begin … end.` (`.pascard:92-96`). This is
byte-for-byte the clause arrangement of accepted pilot CU-041
(`CU-041-…-aike.pascard:42-54`: program/params/purpose/type/begin…end.), and of the
style guide's own PAS-17(2) precedents (CU-019/CU-029/CU-041/CU-112). The enum is
the PAS-04 sanctioned form (FC05:13, FC06:14); the case is the PAS-06 sanctioned
form with exact punctuation — non-final branches `end;`, final branch bare `end`,
case `end`, program `end.` (`.pascard:97-114` mirrors FC05 vault:15-27). Every
branch body is a bare `accept` (PAS-07). No era clause, no `uses`, no `reject`, no
`if`, no loops, no arithmetic, no mint forms under spending, no cross-language
leakage, no invented identifiers. Per the ask's warning I judged A3 by sanction,
not by route acceptance: every form used is FC00–FC07 route-register evidenced
(FC05/FC06 for case+enum+accept, FC07 for `purpose spending`), so the clean parse
is not old-register contamination. The known W4 failure mode (v3 pragma + mint
forms) is absent — no pragma, no mint forms.

## 3. Idiomaticity (quality) — PASS

Reads like FC05-vault scaled to five policy-less arms; program name derived from
the unit slug in PascalCase (PAS-14); PascalCase type, source-faithful constructor
spellings; header is the full PAS-02 campaign form with the §8-A1 field block
(`.pascard:79-90`). The bare accepts are the documented PAS-19(c) posture, not an
idiomaticity lapse. No non-idiomatic-but-legal constructs to rewrite.

## 4. Honesty (blocking) — PASS, one non-blocking accuracy note

Audited every testable claim. Verified myself: artifact sha256 f1a8c6bc…9ae7 and
source sha256 d938ba79…3391 (both match the ask/headers); ~20 header line
citations against PPool.hs (all correct, incl. :34-48, :60-75, :77-89, :91-100,
:141-162, :165-175, :177-184, :186-282, :198, :201-206, :215, :231-233, :246-247,
:256, :261, :263-274, :275, :277-279); the four constants (above);
`containsSignature` imported at :31 and unused (grep: appears only at :31); the
source has no signers/validity/deadlines/payment checks (full read — no
signatories, validity, or time access anywhere in PPool.hs); the artifact is pure
ASCII (perl scan). VERIFICATION.md's pascard record is genuine — reproduced exactly
(§6). No overstated fidelity, no missing limitation, no fabricated data.

Accuracy note (non-blocking): LIMITATIONS.md:35 (pascard section) says the artifact
"mirrors CU-110's **accepted** PAS-17 shell-2 clause order" — CU-110 is a same-wave
W4 sibling, not an accepted artifact (its own header `CU-110-…pascard:93-94` reads
`lane: w4-cu-0110-pascard` / `reviewer: queued (a senior review is pending…)`;
the cardalog section of this same LIMITATIONS.md:92 correctly says CU-103/CU-110
are "reviewer queued, not yet accepted"). The load-bearing substance is
independently true — the shell-2 clause order is an accepted shape via pilot CU-041
(accepted per the campaign's accepted-unit list; arrangement verified this session)
and PAS-17(2) — so this is a loose precedent-status adjective in a
controller-assembled companion, not a fidelity/verification claim about this
artifact. Same looseness attaches to the header's "CU-104/CU-110 precedent"
citations (`.pascard:38-39, 49, 62`), each of which also stands on accepted pilot
CU-084 (in the campaign's accepted list; its header verified this session) or on
the style-guide rule itself (PAS-11, PAS-21(3)). No REJECT/REVISE trigger.

## 5. License/provenance (blocking) — PASS

Header block `.pascard:79-90` carries every A1 field: unit-id, corpus-row CC-0130,
source-repo, pinned commit, source-path, source-sha256 (verified by me), license
CC0-1.0 (matches the corpus row), purpose spending, base-commit 2c2700dcc4…
(matches the campaign pin), date 2026-09-28, lane `w4-cu-0130-pascard` (unit-based
per PAS-21(2); consistent with same-wave convention `w4-cu-0110-pascard`), and
`reviewer: queued` — correct for a round-1 artifact that has not been through an
earlier review round (per the ask's rule; PAS-21(1)). SOURCE.md's pascard section
agrees with the header. CC0-1.0 needs no license decision.

## 6. Parse evidence (blocking) — PASS, reproduced

VERIFICATION.md (pascard section) records: `dune exec pascard -- parse <artifact>`
(executed via `_build/install/default/bin/pascard`), exit 0, mechanical state
parsed-clean, diagnostic `name: SpectrumFinanceCardanoDex`. I reproduced it from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.pascard
name: SpectrumFinanceCardanoDex
params: [Context]
body: [case]
exit=0
```

Exit 0 and first diagnostic line match the record exactly. (The `_build/install/default/bin/pascard`
symlink resolves to `_build/default/src/pascard/pascard_main.exe`, present, dated
Sep 28 17:28 — no build was needed or run, per the ask.)

**A6 determination: a6_confirmed = true.** Every form the artifact uses is
authority-sanctioned (shell 2 per PAS-17(2) + accepted pilot CU-041; case/enum/
accept per FC05/FC06/FC07), and there is no parse failure to reproduce — the clean
parse itself was reproduced and logged above. Verdict is a plain ACCEPT, not
accepted-pending-route.

## 7. Posture set by senior review (deferred to review by the artifact)

PAS-19 final sentence: when the whole policy is inexpressible, review sets the
posture. I confirm the **documented fail-open bare-accept** posture: this surface
has no reject channel (PAS-15(4)) and no sanctioned always-false guard (fabricating
one is forbidden by the CU-104/CU-113 no-fabrication precedent), the whole
per-branch policy is inexpressible (verified leg-by-leg against PAS-15), the
deviation is recorded in the header and LIMITATIONS as a deviation rather than a
silence, the net-weaker relation is stated as PAS-19 demands, and accepted pilot
CU-084 (`.pascard:48-54` bare accept, header "a recorded deviation, not a silence")
is the accepted precedent — as are W3 CU-104 (`:33-34`, same posture wording) and
same-wave CU-110. Redeemer-ABI fail direction (deferred to review per
`.pascard:51-59` and LIMITATIONS:30): a source-ABI record redeemer
`Constr 0 [I action, I selfIx]` matches no arm of the declared bare-Constr enum
→ rejects (fail-closed on the source's actual wire domain); a bare Constr 0..4
redeemer → accepts with no constraint (fail-open on the artifact's decodable
domain). The artifact's recording of both directions is accurate.

## Findings

1. **[non-blocking, accuracy note — class 4 adjacent]** LIMITATIONS.md:35 calls
   CU-110 "accepted"; CU-110 is a queued same-wave W4 sibling
   (CU-110-…pascard:93-94 `lane: w4-cu-0110-pascard`, `reviewer: queued`), as the
   same file's cardalog section (LIMITATIONS.md:92) itself states. Substance
   independently true via accepted pilot CU-041's identical clause order
   (CU-041-…aike.pascard:42-54). No action required for acceptance; if the
   controller touches the companion, drop the adjective or cite CU-041 instead.
2. **[informational, review rulings the artifact deferred]** Posture confirmed
   fail-open documented (§7); redeemer-ABI deviation fail directions set (§7) —
   both consistent with how the artifact recorded them.

## Checks run (this session)

1. `shasum -a 256` on the artifact and on PPool.hs — both match expected
   (f1a8c6bc…9ae7 / d938ba79…3391).
2. Full read of PPool.hs (282 lines) + grep of the pinned checkout for the four
   constants (`Contracts/Pool.hs:68,72`, `PApi.hs:42`, `PConstants.hs:33`).
3. Full read of the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
4. `_build/install/default/bin/pascard parse <artifact>` from the repo root —
   exit 0, first line `name: SpectrumFinanceCardanoDex` (reproduces VERIFICATION.md).
5. Reads of the locked fixture, FC05 vault, and corpus precedents CU-110, CU-104,
   CU-084, CU-041 (shell/posture/precedent verification).
6. `perl` non-ASCII scan of the artifact — clean; 114 lines.
7. `grep` Phase 8 authority HTML for pascard surface rulings — fixture/parser
   references only; no forms beyond what the style guide encodes.

## What I did NOT check

- `dune build` / `make` (forbidden by the ask); the pascard binary was already
  present and was invoked directly at the exact path VERIFICATION.md names.
- Any campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — neither read nor written; CU-110/
  CU-104 acceptance status was inferred from their artifact headers plus the ask's
  accepted-unit list, not from the ledger.
- Compiled/UPLC semantics of the artifact (no execution path without building);
  narrative claims such as "an undeclared redeemer matches no arm and rejects" are
  recorded reasoning consistent with campaign precedent wording (CU-110/CU-112/
  CU-107), not verified by execution.
- SOURCE.md's campaign-internal "90/90 provenance_ok" census claim — not
  verifiable from the repo; the pascard row's own provenance was verified directly.
- The sibling .cabol/.abas/.karda/.clog artifacts of this unit — out of scope for
  this per-artifact review (their LIMITATIONS sections were read only where they
  bore on the pascard claims, e.g. the CU-110 status inconsistency).
- The translator self-report — not present in the repo, not requested, not
  reconstructed (bias control, plan §9).
