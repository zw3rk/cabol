# WORK ORDER — Lane R3-M/karda (minting: policy leg first, then the combinator)

Stage R3 wave 1 (goal §0.3, the goal's exact shape: "MINTING including
karda's declined-with-record combinator: ship the policy leg first, then
the combinator"). Worktree `/Users/angerman/Projects/zw3rk/cabol-mk-res01`,
branch `family/mk-res01`; branched from the controller HEAD at dispatch (>= the R2-exit 5fde2b05d; includes this work order). Common
laws: `work-orders/COMMON-LAWS.md` (binding — read first).

## Mission

Karda's minting combinator was declined-with-record in the gap-closure
close (KRD-15(2) amendment: "minting, certifying, voting, proposing
combinators — stands as recorded"). This lane retires the minting half
in the goal's two-step order — NEVER both at once:

1. **Policy leg first**: minting policy views on the locked module
   surface — read the minted value (asset name + quantity) and enforce
   a policy over it; identity from context only (FAM-2; KRD-12's
   literal posture stands); wrong ScriptInfo shape rejects located.
   Ship, gate green, commit.
2. **Then the combinator**: a `mintingValidator`-class extension of the
   locked four-part module form (KRD-03/KRD-22 own the form — extend
   additively; exactly-one purpose combinator still applies). Only after
   step 1 is green and committed.
3. If a step cannot ship (substrate carrier missing, register
   conflict), record the terminal posture naming the exact missing form.

## Ground truth

`sections/karda.md` (KRD-15(2) amended, KRD-22, KRD-24/25/26 — the R2
tails; the X-R rewarding precedent KRD-23 shows the combinator idiom);
`src/karda/locked_surface.ml` (the four-part form machinery, the
purpose-combinator family at :398-405/894-895 as X-R left it); the
substrate ScriptInfo MintingScript = Constr 0 [PolicyId] (the S-02
family validations bind per purpose).

## Design constraints

Additive-only (154 rows hold vs sweep-r2-final.jsonl; K1's 17 no-export
postures stay refusal-pinned — a minting combinator must NOT make a
library module check green); fail-closed wrong-purpose; FAM-2 unchanged;
the K2 recorded-gap rows naming "absent minting combinator" are this
lane's unblocking proof — after the combinator ships, list which of them
could now re-express (do NOT rewrite their artifacts in this lane; that
is the R3 exit's controller disposition, rows owned by their R1 lanes'
records).

## ACL (write only)

`src/karda/`, `test/karda/`, your report
`lode/language-family/residual-closure-2026-10-05/lanes/MK-REPORT.md`.

## Definition of done

Per COMMON-LAWS (no coverage rows owned — dispositions file N/A) plus: value-level accept/reject on concrete V3 fixtures
(minting + spending, wrong-purpose rejects located; a no-export library
module still refuses E2832); located diagnostics; failure-set gate (17,
0 NEW, --force); sweep 0 REGRESS; REGISTER PROPOSAL (amend KRD-15(2)).
