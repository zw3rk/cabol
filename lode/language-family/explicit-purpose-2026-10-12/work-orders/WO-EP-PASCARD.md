# WORK ORDER — EP-PASCARD (explicit script purpose)

Decision: `../DECISION.md` (binding; read it first, including "Rules for
every lane"). Worktree `/Users/angerman/Projects/zw3rk/cabol-ep-pascard`,
branch `family/ep-pascard`.

## Mission

PasCard infers its purpose. Remove the spending default and infer instead.
The user decided against a mandatory `purpose` line.

1. **No default.** Remove `None, None -> Spending` at
   `src/pascard/canonical_v2.ml:1722-1729`, and any other assumed purpose on
   a public route.
2. **Inference.** The purpose is the one the program requires:
   - a cast `ctx.ScriptInfo as PlutusV3.SpendingScript`, or a datum read
     (`Datum.x`, `Context.Datum.x`, `of <DatumType>`): spending;
   - a mint view (`MintsExactlyOne`, `AuthoritySpent`, the mint-asset
     predicates): minting;
   - the reward-credential family: rewarding.
   The compiled script gates on the inferred purpose, as today.
3. **Any purpose (R2).** A program that takes the context and requires no
   purpose runs in any role. It has no purpose gate. This covers bodies that
   read only the transaction or the redeemer.
4. **No purpose (R1).** A program with no `params` clause has no context.
   Any `Context.*` or `ctx.*` read is a located error. The compiled script
   ignores its argument.
5. **The `purpose` line stays optional.** Where a program writes one, it must
   agree with the inferred purpose. A mismatch is a located error. This keeps
   the wave-1 fix: a mint view under `purpose spending` is refused
   (`PASC-E2330`, `src/pascard/parser.mly:1784-1802`).

Both compile routes follow the same rules. A program that requires two
different purposes is refused with a located error.

## Behaviour change approved by the user

52 files have no purpose line and compile as spending today. Under inference:
25 read the datum and stay spending; 19 read only the transaction or redeemer
and become any-role; 8 read nothing. Produce the exact three lists.

Tests that pin a wrong-purpose rejection for those 19 and 8 sources change
with this decision. Example: `test/pascard/test_fc00_public_abi.ml:91-110`
expects the always-accept port to reject a wrong purpose. Update each such
assertion to the new behaviour, and list every one in the report.

## Where the code is

- Default and purpose admission: `src/pascard/canonical_v2.ml:1722-1751`.
- Enrolled purposes: `src/pascard/route_capability.ml:37-61`.
- Route selection: `src/pascard/product_compile.ml:575-618`.
- Mint-view gate: `src/pascard/parser.mly:1784-1802`.

## Tests

- Each inference source (cast, datum read, mint view, reward family) yields
  its purpose; the script accepts under it and rejects each other purpose.
- A transaction-only body accepts under all six purposes.
- A program without `params` compiles; a context read in it is refused.
- `purpose` line against inference: agree, disagree.
- Two purposes required in one program: refused.

## Write list

`src/pascard/`, `test/pascard/`, `../lanes/EP-PASCARD-REPORT.md`. No source
file under `examples/` needs an edit.

## Done when

No PasCard source compiles with an assumed purpose, the rules above hold on
both routes, and the report lists the three file lists, every changed test
assertion, and the register amendment proposed for the purpose rules.
