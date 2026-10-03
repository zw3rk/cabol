# WORK ORDER — Lane I-L (cardalog own-script identity + credential equality)

Stage W2 (P1). Worktree `/Users/angerman/Projects/zw3rk/cabol-il-gap01`,
branch `family/il-gap01`; branch point: the controller HEAD at W2 dispatch (the controller records it in the dispatch notice).
Common laws: `work-orders/COMMON-LAWS.md` (binding — read it first).

## Mission

Close the cardalog half of the **credential/identity/equality** gap class (gap-closure census `../census-stage0.json`: 391 hits across the family, GAP-ANALYSIS §2 cross-cutting gap 3 'self-identity'): no language can state 'my own script hash/credential' — the root cause of the census-approximation corners and the placeholder class.

## Design constraints (controller-set)

1. **Style**: checked imported relations with modes/determinism directives (CLG-06/CLG-12), bounds where enumerating (CLG-13). Identity comes from the transaction context only —
   never a literal, never a label hash (FAM-2 family law: the compiler never
   hashes a label to invent an identity).
2. **Minimum surface** (semantics fixed; spellings to fit the register):
   - read the running script's own credential/hash as a typed value;
   - equality of a context-derived credential against a datum-declared
     credential (role-token / "is this output at MY script" policies);
   - party-keyed forms of any predicate that already exists pubkey-keyed
     (e.g. outputs-at-own-script variants of the V-lane value probes).
3. **Semantics**: own identity is the Plutus V3 script credential of the
   running validator (the ScriptContext's script info; grep how spending_script/2 binds today); malformed credential shapes reject
   fail-closed; equality is bytewise on the credential payload.
4. **Additive-only** per COMMON-LAWS; locked-fixture route behavior
   unchanged.

## ACL (write only)

- `src/cardalog/`
- `test/cardalog/`
- `lode/language-family/gap-closure-2026-10-03/lanes/IL-REPORT.md`

## Exemplars to study first

- `grep -rn "signer" src/cardalog/*.ml | head -20` — the existing machinery
  nearest your surface; follow its parse/check/lower structure.
- `test/cardalog/` tests for the forms your lane extends.
- `lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md` —
  the register you are flipping (and its style rules).

## Definition of done

Per COMMON-LAWS plus: each new identity form has (a) a positive semantic test on a concrete case, (b) a located diagnostic test, (c) a report semantics-table line. REGISTER PROPOSAL amends the CLG-15 register rows you close. Do NOT edit
register files yourself.
