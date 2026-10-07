# WORK ORDER — Lane R3-M/pascard (minting purpose wave)

Stage R3 wave 1 (goal §0.3). Worktree `/Users/angerman/Projects/zw3rk/cabol-mp-res01`,
branch `family/mp-res01`; branched from the controller HEAD at dispatch (>= the R2-exit 5fde2b05d; includes this work order). Common
laws: `work-orders/COMMON-LAWS.md` (binding — read first).

## Mission

Close pascard's MINTING purpose to a terminal state. The R1 record
(P1, PAS-11 amendment): `MintsExactlyOne()` parses+checks on the
no-era Canonical_v2 route (FC04, measured exit 0), but the era-clause
route has NO mint-view require productions at all (parser.mly:3214-3290)
and the v2 require-head lattice admits only the SignedBy/StartsAtOrAfter
twins. This lane:

1. Sanctions the mint-view require forms per the PAS-11 amendment's law:
   the era-clause route gains the mint-view productions the register
   names (MintsExactlyOne-class views; a no-operand dotted-require form
   where the register sanctions it) — additive, per-form gated.
2. Ships the minting policy leg: read the minted value (asset name,
   quantity), enforce a policy over it; identity from context only
   (FAM-2); wrong-purpose rejects located (a spending-purpose program
   using a mint view refuses; a minting program using SignedBy stays
   sanctioned per the lattice).
3. If a form cannot be sanctioned (substrate carrier missing), record
   the terminal posture naming the exact missing production + owner.

## Ground truth

`sections/pascard.md` (PAS-05 amended, PAS-11 amended, PAS-24 tail; the
FC04 canonical set); `src/pascard/surface_bridge.ml:532-861` (the v2
require lattice), `product_compile.ml:505-551` (era routing),
`v2_teaching_core.ml:770-780` (MintsExactlyOne on Minting only); the
substrate ScriptInfo MintingScript = Constr 0 [PolicyId].

## Design constraints

Additive-only (the 154 pascard rows hold vs sweep-r2-final.jsonl); the
QR-flipped rows stay banked; fail-closed wrong-purpose; FAM-2 unchanged.

## ACL (write only)

`src/pascard/`, `test/pascard/`, your report
`lode/language-family/residual-closure-2026-10-05/lanes/MP-REPORT.md`.

## Definition of done

Per COMMON-LAWS (no coverage rows owned — dispositions file N/A) plus: value-level accept/reject on concrete V3 fixtures
(minting + spending, wrong-purpose rejects located); located diagnostics;
failure-set gate (17, 0 NEW, --force); sweep 0 REGRESS; REGISTER
PROPOSAL with the terminal minting posture (amend PAS-11 as needed).
