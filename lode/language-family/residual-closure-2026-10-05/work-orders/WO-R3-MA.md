# WORK ORDER — Lane R3-M/adabasic (minting purpose wave)

Stage R3 wave 1 (goal §0.3). Worktree `/Users/angerman/Projects/zw3rk/cabol-ma-res01`,
branch `family/ma-res01`; branched from the controller HEAD at dispatch (>= the R2-exit 5fde2b05d; includes this work order). Common
laws: `work-orders/COMMON-LAWS.md` (binding — read first).

## Mission

Close adabasic's MINTING purpose to a terminal state. ABA-20's DON'T
explicitly refused `MINTING CONTEXT Ctx` by analogy (ABAS-E2280) pending
this wave — the lane sanctions it for real:

1. `MINTING CONTEXT Ctx` as the purpose-constrained context line
   (mirroring `SPENDING CONTEXT`): the context exposes the mint-view
   fields (asset name, quantity; presence/count probes where the value
   views extend naturally per the ABA-47 arithmetic/COMPUTE forms).
2. The minting policy leg: a policy over the minted value; identity
   from context only (FAM-2); wrong ScriptInfo shape rejects located
   (a SPENDING program under a MINTING context line, and vice versa).
3. Coordinate with R2-AD's machinery: the DIM datum-module pass binds
   Ctx.Datum under SPENDING — minting has no datum; the lane records
   whether a minting-context DIM is refused located (expected: yes,
   datum is a spending concept) or sanctioned (only if the register
   names it).

## Ground truth

`sections/adabasic.md` (ABA-20 purpose rows, ABA-27 amended + ABA-30 —
the R2 tails; the ABA-12 SELECT CASE forms); `src/adabasic/` purpose
machinery (the ABAS-E2280 refusal site); the substrate ScriptInfo
MintingScript = Constr 0 [PolicyId].

## Design constraints

Additive-only (154 rows hold vs sweep-r2-final.jsonl); fail-closed
wrong-purpose; FAM-2 unchanged.

## ACL (write only)

`src/adabasic/`, `test/adabasic/`, your report
`lode/language-family/residual-closure-2026-10-05/lanes/MA-REPORT.md`.

## Definition of done

Per COMMON-LAWS (no coverage rows owned — dispositions file N/A) plus: value-level accept/reject on concrete V3 fixtures
(minting + spending, wrong-purpose rejects located); located diagnostics
(E22xx classes for malformed minting shapes); failure-set gate (17, 0
NEW, --force); sweep 0 REGRESS; REGISTER PROPOSAL (amend ABA-20).
