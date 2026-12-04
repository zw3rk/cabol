# EVIDENCE — Compact emitter DIVIDE fail-closed (CURRENT-LIMITATIONS §8 ii)

**Date:** 2026-10-02 · **Lane:** LANE 5 of the flip+verify campaign ·
**Implementor:** mus · **Controller:** kimi · **No commits.** Small lane,
separate dossier.

**Verdict: PASS** — dynamic DIVIDE refuses loudly at emission with the
pinned reason; constant divides still fold; no `.compact` with a bare
`/` can be emitted; suite green (§4).

## 1. Idiom check (cited, empirical — the pinned tree is bare binaries)

`build/midnight-tools/compact-0.31.1/` contains only binaries
(`compactc`, `compactc.bin`, `fixup-compact`, `format-compact`,
`zkir`, `zkir-v3`) — no grammar docs or stdlib sources — so the
check is probe-based against pinned compactc 0.31.1 (language
0.23.0). Probes in `build/divide-probe/`.

- **Operator `/`: NONE.** `counter = disclose(a / b)` →
  `Exception: divop.compact line 8 char 24: parse error: found "/"
  looking for ")", "||", "&&", "==", "!=", "as", "+", "-", "*", ...`
  (exit 255). The expected-token list is itself the grammar citation:
  binary operators are `|| && == != + - * < <= >= >` — no `/`, no `%`.
- **Stdlib call: NONE.** `div`, `divide`, `quotient`, `remainder`,
  `mod`, `udiv` over `(Uint<64>, Uint<64>)` → all `unbound identifier`
  (exit 255 each). (`strings` shows `div_mod_power_of_two*` and
  `remainder*` in the binary, but those are internal codegen helpers,
  not source-callable — the probes prove it.)
- **Witness-and-constrain gadget: EXPRESSIBLE-IN-PRINCIPLE, not
  faithful.** All four primitives exist in Compact 0.23 source
  (`witness` decls, `assert`, `*`, `==`/`<`), so `witness (q, r);
  assert(b != 0); assert(a == b*q + r); assert(r < b)` is writable.
  Gaps vs the FU2/GR exact-or-abort policy: (a) CABOL DIVIDE semantics
  unpinned (truncation direction, div-zero abort shape, ON SIZE
  ERROR mapping); (b) signed division needs a different gadget;
  (c) every `/` site would need two witnesses threaded through the
  emitter — a backend architecture decision, not a render swap.
  **Proposed here for the controller; NOT implemented** (per WO
  Mission 1, propose-before-implement).

Conclusion: no available idiom → Mission 2 default fix.

## 2. Fix (3 one-line changes, `src/midnight/midnight_ir.ml`)

Division exists ONLY as `AEBinary Divide` (no `DivideStmt`), and the
only producers of `/` were three op→string sites:

- `compact_of_arithmetic_expr` (:1187, conditions/plain arithmetic),
- `dynamic_loop_arithmetic_op_to_compact` (:3888, R7 unrolled loops),
- `arithmetic_op_to_compact` (:8718, static path).

Each `Divide -> "/"` is now `Divide -> failwith
divide_not_expressible`, sharing one message (defined above the first
site with the full rationale comment):

```
MIDNIGHT-ARITH-002: DIVIDE is not expressible in Compact 0.23 (reason
compact-binary-op-uint-arithmetic-not-expressible:divide): the pinned
toolchain (compactc 0.31.1, language 0.23.0) has no `/` operator and no
division stdlib call. Rewrite the computation to avoid division.
```

Shape notes:

- Render-time `failwith` with a `MIDNIGHT-` reason mirrors the
  DEF-E-27 witness-signature-conflict precedent in `compact_gen.ml`;
  the reason string mirrors the direct route's
  `...-range-policy-not-pinned:divide` skeleton.
- The refusal fires while lowering builds compact strings (the
  renderers run during lowering), i.e. BEFORE `Compact_gen.render`
  and before any artifact write — `compile_to_directory` has no
  exception wrapper, so the compile aborts with zero `.compact`
  output (verified §3).
- Constant divides never reach the refusal: the static paths fold
  them to literals first (`COMPUTE C = 8 / 2` → `const c__1:
  Uint<64> = 4`). No working program regresses: any program reaching
  `/` rendering is unparseable-output-broken today by definition.
- Direct-route status (Mission 4): source DIVIDE now refuses at
  lowering for BOTH routes (lowering precedes either backend's
  emission); the direct route's `range-policy-not-pinned:divide`
  remains as defense-in-depth for synthetic/direct-IR inputs (its
  tests use synthetic encoder input and still pass — §4).

## 3. Behavior evidence (CLI, managed backend)

- Dynamic (`COMPUTE C = A / B`, linkage A B):
  `Error: MIDNIGHT-ARITH-002: ...` — loud, output dir contains NO
  `contract.compact`.
- Const (`COMPUTE C = 8 / 2`): compiles exit 0,
  `const c__1: Uint<64> = 4;` — folds, no refusal.
- Corpus sweep (all 14 on-disk golden families with `.cabol`,
  fresh compiles): 13 render with ZERO ` / ` occurrences;
  `map_insert_abi` fails earlier on a pre-existing TYPE004
  (MOVE numeric→alphanumeric; unrelated, no divide).

## 4. Tests + suite

4 new tests in `test_midnight.ml` (`midnight_divide_fail_closed_tests`,
registered after the FU2 group; suite now 757):

| Test | Pins |
|---|---|
| dynamic refused with reason | `Failure` carries `MIDNIGHT-ARITH-002` + the exact reason string |
| compile writes no .compact | `compile_to_directory` raises under BOTH backend modes; no `contract.compact` on disk |
| const folds to literal | `8 / 2` renders `4`, no raise, no ` / ` |
| no bare slash in corpus | every on-disk family: render ok ⇒ no ` / `; raise ⇒ only ARITH-002 |

`test_midnight.exe -runner sequential`: **757/757 OK** (1608 s;
753 prior + 4 new; both routes covered internally via the LANE 1
route-explicit pins, and the no-`.compact` test runs both backend
modes explicitly). Log: `build/divide-fix/test_midnight.log`. No
golden re-blesses. The direct-route divide tests (synthetic
encoder-input level) still pass — the lowering refusal only
pre-empts source-level DIVIDE, which the direct route refused
downstream anyway.

## 5. Docs

`lode/CURRENT-LIMITATIONS.md` §8 finding (ii) → RESOLVED
(fail-closed) with the idiom-check summary, the refusal reason, the
const-fold note, and the direct-route consistency note. Finding (i)
(lexer) and `lode/GAPS.md` left to the controller per lane
boundaries. `migration-ledger.json` untouched. No commits.
