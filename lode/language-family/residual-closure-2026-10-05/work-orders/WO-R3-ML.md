# WORK ORDER — Lane R3-M/cardalog (minting purpose wave)

Stage R3 wave 1 (goal §0.3). Worktree `/Users/angerman/Projects/zw3rk/cabol-ml-res01`,
branch `family/ml-res01`; branched from the controller HEAD at dispatch (>= the R2-exit 5fde2b05d; includes this work order). Common
laws: `work-orders/COMMON-LAWS.md` (binding — read first).

## Mission

Close cardalog's MINTING purpose to a terminal state on the X-R pattern
(CLG-22's rewarding idiom is the template): a reserved relation family
for the minting purpose head —

1. Minting-head skeleton: the module declares the minting purpose and
   the check route validates it (mirroring how CLG-22's
   `rewardingValidator` landed); wrong-purpose clauses reject located.
2. The policy leg: mint views (asset name, quantity; count probes where
   the CLG-11 aggregates extend naturally — count over minted assets);
   identity from context only (FAM-2); fail-closed on malformed
   ScriptInfo shapes.
3. Compile stays CLOG-LOCKED-ROUTE (CLG-25's recorded-with-design
   posture — minting lowers only when the redesign stage ships); the
   lane's terminal state for lowering is the recorded posture, already
   banked — do not touch compile.

## Ground truth

`sections/cardalog.md` (CLG-22 rewarding precedent, CLG-24 mode law,
CLG-25 lowering posture — the R2 tails); `src/cardalog/locked_surface.ml`
(the purpose-head machinery X-R extended); the substrate ScriptInfo
MintingScript = Constr 0 [PolicyId].

## Design constraints

Additive-only (154 rows hold vs sweep-r2-final.jsonl; L1's strict-`<`
rows stay refusal-pinned); fail-closed wrong-purpose; FAM-2 unchanged.

## ACL (write only)

`src/cardalog/`, `test/cardalog/`, your report
`lode/language-family/residual-closure-2026-10-05/lanes/ML-REPORT.md`.

## Definition of done

Per COMMON-LAWS (no coverage rows owned — dispositions file N/A) plus: value-level accept/reject on concrete V3 fixtures
(minting + spending, wrong-purpose rejects located); located
diagnostics; failure-set gate (17, 0 NEW, --force); sweep 0 REGRESS;
REGISTER PROPOSAL (the minting-head row, CLG-26 if free).
