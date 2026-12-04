# WORK ORDER — Lane V-C (cabol value/multi-asset CALL catalogue)

Stage W1 (P0). Worktree `/Users/angerman/Projects/zw3rk/cabol-vc-gap01`,
branch `family/vc-gap01`, branch point `15406823b` (diff base for pre-existing breakage: `28895d532`).
Common laws: `work-orders/COMMON-LAWS.md` (binding).

## Mission

Close the #1 gap class — **value/multi-asset access** (gap-closure census `../census-stage0.json`;
cabol column 91 limitation-bullet hits) — by extending cabol's documented
`CALL` builtin catalogue with per-asset value probes, per the GAP §9 P0
item: "Value/multi-asset read+fold+compare probes (all languages; cabol
CALL set is 80% designed already)". This lane is the substrate half; the
four FE lanes (V-P/V-A/V-K/V-L) build their sanctioned predicates on the
same semantic targets.

## Design constraints (controller-set)

1. **Carrier is the existing CALL syntax** (`CALL "<name>" USING <operands>
   RETURNING <PIC target>`, CBL-25/LD-C4: `CALL` invokes only documented
   builtin spellings). You extend the catalogue of accepted `<name>`s and
   their lowering — no new statement syntax. If a probe genuinely needs a
   non-CALL carrier, record it as a finding; do not invent a verb.
2. **Naming**: lowercase hyphenated, domain-prefixed like the existing set
   (`sum-input-value-at-script`, `value-of-output-asset`,
   `value-of-mint-asset`). New names must not shadow existing ones.
3. **Coverage targets** (the census's missing probes; ship as many as fit
   the design cleanly, minimum 8):
   - per-asset sums on each side: inputs, outputs, reference inputs, mint
     (e.g. `sum-input-value-of-asset`, `sum-output-value-of-asset`,
     `sum-reference-input-value-of-asset`, `sum-mint-value-of-asset`);
   - per-asset quantity of one positional input/output (e.g.
     `value-of-nth-input-asset`, `value-of-nth-output-asset`) for the
     positional-I/O gap class;
   - asset presence/enumeration: does any output at script carry (cs,tn)
     (e.g. `count-tx-outputs-at-script-with-asset`), and how many distinct
     assets a value carries (bounded);
   - lovelace quantities per side (e.g. `sum-input-lovelace`,
     `sum-output-lovelace-at-script`);
   - value-level equality of two transaction sides or an output against a
     datum-declared expectation, expressed through quantity comparisons —
     document exactly how a translation expresses "value equality" with
     your probes and where it cannot without enumeration.
4. **Lowering**: map each probe onto UPLC Value semantics (Value =
   `Map CurrencySymbol (Map TokenName Integer)`); reuse the existing
   lowering machinery in `src/cps/transform.ml`,
   `transform_context.ml`, `transform_v3_helpers.ml` — grep the existing
   `value-of-output-asset` / `count-tx-outputs-at-script` implementations
   and follow their structure (script-credential binding, iteration
   guards). Missing/malformed data fails closed (0 is NEVER silently
   returned for malformed structure — a malformed value shape rejects, per
   the existing probes' semantics).
5. **Additive-only**: the CALL catalogue grows; existing names keep their
   exact argument shape and lowering. Locked-fixture behavior unchanged
   (COMMON-LAWS).

## ACL (write only)

- `src/cps/` (any file)
- `test/test_call_cps.ml`, `test/test_call_statement.ml` (extend; also
  `test/test_v3_preamble.ml` ONLY if your lowering touches the preamble —
  then say so in the report)
- `test/dune` (**controller ratification 2026-10-03, revise round**: the
  compile-level test gate requires adding `cabol_backend` to the
  test_call_cps library list — one additive word, disclosed by the fix
  worker, alternatives rejected: dune-exec-in-dune re-entrancy,
  transform-only checking narrower than the ruling)
- `lode/language-family/gap-closure-2026-10-03/lanes/VC-REPORT.md`

## Exemplars to study first

- `src/cps/transform_v3_helpers.ml` — existing value/census CALL lowering.
- `test/test_call_cps.ml` — primop-count assertion style + the preamble
  constant-subtraction convention (read the comment at its top).
- `test/contracts/lp_token_policy.cabol`, `cdp_vault.cabol` — CALL usage
  shapes in real contracts.

## Definition of done

Per COMMON-LAWS plus: every new CALL has (a) a positive lowering test with
concrete primop assertions, (b) a located-diagnostic test for malformed
use, (c) a line in the report's semantics table. Codegen is touched → run
`make test-golden-uplc` and `make compile-examples`, add goldens if the
golden set covers CALL programs. REGISTER PROPOSAL amends CBL-25's CALL
sentence and CBL-26's register with the new sanctioned spellings.
