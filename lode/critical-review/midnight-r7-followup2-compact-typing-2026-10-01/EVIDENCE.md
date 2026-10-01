# EVIDENCE — R7-FOLLOWUP-2: compact emitter Uint arithmetic typing

**Date:** 2026-10-01 · **Implementor:** mus · **Controller:** kimi · **No commits**
(work order: `WORK-ORDER.md` in this directory).

## 1. Verdict

**Typing strategy implemented, verified, and kept — but the WO's headline
goal (compactc acceptance of the three 512-unrolled R7 families) is
unreachable for a reason beyond typing: compactc 0.31.1 hangs on
512-deep unrolled const chains regardless of casts.** Honest negative
on M3-acceptance and the M4 ladder, with the fix kept as correct
partial progress:

| Mission | Outcome |
|---------|---------|
| M1 idiom study | DONE — upstream `as` checked-cast idiom, fully cited (§2) |
| M2 semantics | DONE — exact-or-abort, matched to both lines (§3) |
| M3 emitter fix | DONE (kept) — casts emitted, 10/10 non-loop families compactc-accept; R7-512 spins on a toolchain depth wall, not typing (§4–§5) |
| M4 ZKIR ladder | HONEST NEGATIVE — unreachable: depth wall (no layouts) AND `proof:false` for stateless circuits (no keys even if it compiled) (§6) |
| M5 suite | GREEN both configs — 731/731 default (1707 s) + 731/731 MINOR=0 (1763 s) (§7) |

The fix is kept in-tree because it is correct (proven on small-N:
until-pattern-10 in 0.3 s, varying-pattern-10 in 63 s), zero-churn
outside `.compact` (plan/exec/draft/wire/ABI/bzkir byte-identical by
construction — `.compact` IR strings untouched), and strictly improves
matters: any small/non-loop Uint arithmetic program now emits
compactc-accepted `.compact` (previously exit 255). What it cannot do
— what NO emitter-side typing strategy can do — is make the pinned
compactc compile 512-deep chains in finite time (§5).

## 2. M1: emission sites + upstream idiom study

### 2a. Emission sites (file:line, pre-fix numbering)

Ascriptions on Uint-arithmetic-bearing positions come from:

- (a) SSA const re-bindings: `render_local_binding`
  (`src/midnight/compact_gen.ml:397`) via `type_annotation` (`:369`,
  the decl's declared `compact_type`); the `+` text itself is rendered
  upstream in `midnight_ir.ml` at `compact_of_arithmetic_expr` (`:1167`,
  conditions-only — left alone), `dynamic_loop_guarded_arithmetic_expression`
  (`:3820`, loop bodies — R7's `total + idx`), `dynamic_loop_next_index`
  (`:3298`, `__perform_index_N`), `guarded_arithmetic_expression` (`:9147`,
  non-loop COMPUTE), `lower_arithmetic_update` (`:12904` + `:12936` map
  variant, ADD/SUBTRACT), `lower_dynamic_loop_arithmetic_statement`
  (`:4011`) + disclosure twin (`:4278`), and three STRING-WITH-POINTER
  builders (`:5053`, `:11959`, `:12398`).
- (b) `return` expressions: `render_statement` Return (`:491`) emits the
  value bare; the constraint is the circuit return type
  (`render_circuit` `:536`, from `circuit.return_type`).
- (c) Other: `ensure_default_bindings` (`:374`, literal defaults only —
  no arithmetic), HostCall returning (`:485`, names only), ledger/witness
  decls, constructor, signatures (types/names, no expressions).

R7 census (pre-fix bytes): varying 1028 `: Uint<64>` ascriptions,
until 514, if-defer 1027.

### 2b. Pinned upstream: compactc 0.31.1

Exact binary: `build/midnight-tools/compact-0.31.1/compactc`
(wrapper) → `compactc.bin`. Versions (verbatim):

```
--version: 0.31.1
--language-version: 0.23.0
--ledger-version: ledger-8.0.2
--runtime-version: 0.16.0
```

Full `--help` shows no force-proof / skip-typecheck flag (only
`--skip-zk`, `--no-communications-commitment`, `--sourceRoot`,
`--compact-path`, `--trace-*`). Pragma grammar accepts version
expressions only (bogus-pragma probe dies at parse).

### 2c. The idiom: `as` checked casts (upstream-cited)

Vendored upstream Compact programs
(`implementer/midnight-r4/upstream/ledger/`) use exactly one narrowing
idiom — the `as` cast, 6 sites:

- `ledger/dust.compact:130`: `seq_number: dust.seq_number + 1 as Uint<32>`
- `ledger/dust.compact:155-156,163,171`: `(gen.value * params...) as Uint<128>`
- `ledger/tests/micro-dao.compact:167`: `no.lessThan(yes + 1 as Uint<32>)`

Behavioral probes (all `build/midnight-direct/fu2/probes/p-*.compact`,
pinned compactc 0.31.1, bounded invocations):

| Probe | Shape | Result |
|-------|-------|--------|
| p-prec | `const z: U32 = y + 1 as Uint<32>` | exit 0 → **`as` binds looser than `+`** |
| p-cast-meaning | `return (x + 1) as Uint<32>` | exit 0; generated TS: `if (t1 > 4294967295n) throw new CompactError('...cast from Field or Uint value to smaller Uint value failed...')` → **checked, throws, never wraps** |
| p-subasc | `const s: U64 = a - b` | exit 0 → **`-` needs no cast**; generated TS: `assert(a_0 >= b_0, 'result of subtraction would be negative')` → underflow aborts |
| p-mulasc | `const m: U64 = a * b` | exit 255 (`Uint<0..2^128-1>`) → **`*` needs the cast** |
| p-mask / p-mod / p-div | `&`, `%`, `/` | parse errors — **absent from Compact 0.23** (valid ops per parse error: `\|\| && == != as + - * [ . ? = += -= < <= >= >`) |
| p-assertnarrow | `if (w > MAX) assert(false); return w` | exit 255 → **no flow-sensitive narrowing** |
| p-norange | `const c: Uint<0..100> = 5` | exit 0 → range types exist as ascriptions, but cannot express accumulation (each `+1` widens past any fixed bound) |
| p-mixed | `a + b` (Uint64 + Field) | infers **Field** (matches IR `arithmetic_result_kind`); Uint ascription of it rejected loudly |
| p-ledger2 | ledger write + disclose | exit 0, `"proof": true`, ZKIR + keys emitted |
| p-ledger-read | ledger read only | `"proof": true` |
| p-cast-meaning / p-nonpure / p-witness3 | stateless / impure-declared / witness+disclose, no ledger | exit 0 but **`"proof": false`, no zkir/keys** — purity is inferred from the body, and only ledger-touching circuits get proofs |

Later small-N loop-pattern probes (§5): `chain-10` (until pattern,
10 iters, casts) exit 0 in 0.3 s; `var-10` (varying pattern incl.
chained actives, index temps, accumulation) exit 0 in 63 s.

### 2d. Why a separate rendering (C1 over C3)

The first design (C3: wrap casts into the shared `.compact` IR strings)
was rejected after finding the plan deeply parses `.compact` text:
binary splitter with precedence (`direct_zkir_plan.ml:1273-1298`),
`expression_type` cascade (`:1642+`), DEF-E-21 shape policy (`:1615`).
Cast syntax would corrupt the splitter (`Uint<64>`'s `<` misread as
less-than — `looks_like_type_argument_open` requires `(` after `>`)
and perturb keys/IDs. The adopted design (C1) adds a parallel
`compact_checked` rendering used ONLY by compact_gen's `.compact`-file
emission; `.compact` strings stay byte-identical so plan/exec/draft/
wire/ABI/bzkir are byte-identical BY CONSTRUCTION.

## 3. M2: overflow semantics = exact-or-abort (decided, matched)

- **UPLC/Plutus line** (`src/cps/transform.ml:1956-1976`): unbounded
  integers; ON SIZE ERROR unreachable and DROPPED; NOT ON SIZE ERROR
  sequenced. Documented behavior: arithmetic is exact; users wanting
  fixed-width guards write manual IF + bound checks.
- **Midnight line is LOUD everywhere already:**
  `MIDNIGHT-ARITH-001` (Error) rejects SIZE ERROR handlers
  (`midnight_ir.ml:1239-1243`); `MIDNIGHT-TYPE-007` (Error) rejects
  >19-digit pictures with "MIDNIGHT-ZKIR-V1 does not silently wrap
  numeric values" (`:1960-1976`).
- **Decision:** Midnight Uint arithmetic is exact-or-abort via checked
  `as` casts. Overflow aborts the circuit (CompactError off-chain;
  ZKIR assert on-chain). No silent wrap, no silent truncation. The
  abort case (true value exceeds 2^64) is the representability
  boundary, loud by construction — the unique choice consistent with
  both the UPLC exactness and the Midnight no-silent-wrap policy.
  Per-operation placement (not binding-level) matches the upstream
  idiom (§2c) and pinpoints the overflowing op; on R7 paths values
  never exceed small bounds so casts never fire.

## 4. M3: implementation + audits

### 4a. The change (`src/midnight/`)

- `midnight_ir.ml` / `.mli`: `expression` gains `compact_checked`;
  constructor takes `?checked` (defaults to `compact`, so all existing
  call sites compile unchanged); `"as"` added to `compact_keywords`
  (user var `AS` → `as_`, else it would collide with cast text under
  alias rewriting; `Uint` is uncollidable — user names lowercase);
  `uint_widening_op` (`+`/`*`) + `maybe_wrap_checked` gate on
  `arithmetic_result_kind = KindUint` (Field-involved never wrapped).
- Cast sites: `guarded_arithmetic_expression`,
  `dynamic_loop_guarded_arithmetic_expression`,
  `dynamic_loop_next_index` (gated on the varying decl kind),
  `lower_arithmetic_update` (+ map variant),
  `lower_dynamic_loop_arithmetic_statement` (+ disclosure twin),
  three pointer builders; `~checked` propagation through
  `guarded_condition_expression`, `combine_dynamic_loop_guarded_operands`
  (+ nesting-capable call sites), `dynamic_loop_conditional_assign`.
  Skipped by evidence: `compact_of_arithmetic_expr{,_static}`
  (conditions-only callers — conditions accept wide operands),
  INSPECT `(1 + …)` literal chains (infer small; sweep-confirmed §4c),
  `-` (narrow, §2c), `/` (nonexistent — pre-existing breakage, untouched).
- `compact_gen.ml`: file-value positions emit `compact_checked`
  (Assign RHS via `rhs_for_target` incl. the temp/`None` branch,
  MapInsert key/value, If conditions, HostCall args, Return);
  `rewrite_expr_aliases` rewrites both renderings (required — SSA
  aliases live in emitted text); `ensure_default_bindings` still scans
  `.compact` (identical decl refs, no phantom idents); NAME positions
  unchanged.
- `direct_zkir_plan.ml`: 9 plan-internal `{source;compact}` literals
  gain `compact_checked = <same>` (mechanical fallout of the record
  change; plan never reads the field). `test_midnight.ml`: same for
  synthetic test expressions.

### 4b. R7 diff audit (vs R7-WO pre-fix baseline `r7/compact/`)

| Family | Changed lines | Non-cast changed lines |
|--------|---------------|------------------------|
| varying | 2048 (1024+1024) | **0** |
| until | 1024 (512+512) | **0** |
| if-defer | 2048 (1024+1024) | **0** |

Every removed line contains a bare ` + ` and every added line is its
cast wrap (`((<l> + <r>) as Uint<64>)`) — verified mechanically both
directions. 1024/512/1024 casts respectively.

### 4c. Corpus sweep (compactc 0.31.1 `--skip-zk`, every run `timeout`-bounded)

Fresh `cabol.exe compile` of all 14 golden `.cabol` sources
(13 exit 0; `map_insert_abi` exit 1 on pre-existing front-end
`[TYPE004] MOVE: numeric source to alphanumeric destination` —
untouched by this change, and the suite arbitrates):

| Family | compactc result |
|--------|-----------------|
| disclosed_scalar_ledger_write, field_public_return, ledger_group_leaf_read, ledger_read_abi, privacy_bulletin_board, pure_hash_commitment, r7_inspect_replacing, r7_inspect_tally, scalar_public_return, vector_boundary | **exit 0, ~0.25 s each (10/10)** |
| r7_dyn_varying, r7_dyn_until, r7_dyn_if_defer | **timeout 120 s, no output (3/3)** — depth wall, §5 |

No corpus family uses POINTER (the pointer-site changes affect zero
corpus files) or COMPUTE (no `*` in corpus `.compact` before this WO;
the `*` arm is covered by a new embedded-source test).

### 4d. Byte-identity audit

- `.compact` goldens (`privacy_bulletin_board`,
  `pure_hash_commitment` — the only two; neither contains `+`/`-`/`*`
  arithmetic): suite golden tests must pass unchanged — [SUITE VERDICT
  in §7].
- All other goldens (exec, plan projection, ABI, bzkir, IR): `.compact`
  IR strings are untouched by construction (every site change only
  sets `~checked`); the suite's golden comparisons prove zero churn —
  [SUITE VERDICT in §7].
- Non-golden `.compact` (other 12 families): identical unless the
  family has Uint arithmetic; only the 3 R7 loop families do (§4b).
  INSPECT-literal and conditions-only paths provably unchanged
  (skipped sites emit identical bytes).

## 5. The depth wall (decisive finding, beyond typing)

With typing fixed, compactc 0.31.1 was run (bounded — **never run
compactc unbounded on unrolled files**) against the R7 shapes:

| Input | Result |
|-------|--------|
| until-pattern, N=10, with casts (`chain-10`) | **exit 0, 0.31 s** |
| until-pattern, N=20 / N=30 / N=50, with casts | **timeout 60–300 s, no output** |
| varying-pattern, N=10, with casts (`var-10`, chained actives + index temps + accumulation) | **exit 0, 63 s** |
| R7 until full (512, with casts) | timeout 120 s (`--skip-zk`) AND timeout 150 s (full compile), empty output dirs |
| R7 until full, casts mechanically removed → `(counter - 0)` (`until-nocast`, 0 casts, type-correct) | **timeout 120 s** — wall is NOT the casts |
| R7 varying / if-defer full (512, with casts) | timeout 120 s each |

Threshold: until-pattern compiles at N=10 (0.3 s), spins at N=20 —
a ~300× cliff for 2× depth (exponential smell: naive const-inlining
is O(2^N)). The varying pattern is heavier still (63 s at N=10).
`--trace-passes` on the spinning input shows fully-expanded nested
terms (`safe-cast`, `tunsigned 2^64`, `%counter__49.101` with 100+
closing parens) — the toolchain expands const chains without sharing.

Consequences:

1. The 512-unroll SHAPE ITSELF is uncompilable by pinned compactc,
   independent of typing: the cast-free, type-correct control spins
   identically. No emitter-side typing strategy (casts, narrowed
   ranges, restructure of ascriptions) can change this — the wall is
   in the toolchain's handling of deep chains.
2. Reducing the 512 guard is NOT a semantics-preserving alternative
   (it changes when the guard fires — a product semantic), and no
   smaller-unroll surface exists (`PerformTimes` is absent from the
   AST; every dynamic loop unrolls ×512). Out of scope either way.
3. The three R7 `.compact` files' TYPE-correctness post-fix is therefore
   inferred (small-N green on both exact emitter patterns + uniform
   construction + mechanical diff audit), not directly observed —
   stated honestly.

## 6. M4: ladder status (honest negative, two independent causes)

The scripted ladder (`build/midnight-direct/r7/ladder/r7-rehearse.mjs`,
Lane P pattern: compactc → layouts → local proof-server 8.0.3
`/prove` per case) was NOT RUN — it cannot run:

1. **No layouts exist**: compactc never finishes the R7 files (§5), so
   there is nothing to point the rehearse at. (The script remains valid
   scratch for a future toolchain that clears the wall.)
2. **`proof:false` even if it compiled**: pinned compactc assigns no
   ZKIR/keys to stateless circuits (proven §2c: pure, impure-declared,
   and witness-bearing stateless circuits all `proof:false`; only
   ledger-touching circuits get `proof:true`). Proof-server proving of
   the R7 `run` circuits is architecturally inapplicable in the pinned
   toolchain — there is no "prove a pure computation" path.

No docker containers were started (nothing to prove; `docker ps`
empty). No testnet/preprod touched. R7 convergence stays exec-side
only; flip gate (a) cannot close ZKIR-side until (i) the toolchain
compiles deep unrolls AND (ii) a proving story exists for stateless
circuits (or CABOL programs gain ledger interaction) — both are
controller/upstream decisions, not emitter work.

Substitute evidence delivered instead: small-N official-tooling
acceptance (§5 table) + corpus sweep (§4c) + hermetic cast-placement
tests (§8).

## 7. M5: suite results

- Default config: **731/731 OK** in 1707.30 s, sequential runner,
  `dune -j 1` build (2026-10-01 15:47→16:15 KST; suite includes the 6
  new FU2 tests and the 43 repinned suites; R7 unroller's 725 + 6 FU2).
- `CABOL_MIDNIGHT_IR_MINOR=0` config: **731/731 OK** in 1762.88 s,
  sequential runner (2026-10-01 16:44→17:14 KST).

## 8. Committed tests + updated assertions (`test/test_midnight.ml`)

43 pre-existing inline assertions pinned the old (compactc-rejected)
`.compact` text and failed after the fix — all in loop/arithmetic/
pointer/SSA tests asserting exact `(<a> + <b>)` renderings. Every one
was verified cast-only before updating: failing haystacks were dumped
via a temporary env-gated hook (reverted afterwards), mechanically
stripped of casts with a paren-matching stripper, and confirmed to
contain the old needle (38/38 dumps + 2 individually re-captured
collisions, then 18/18 and 5/5 in rounds 2–3 — zero DIFFs). All
updated needles were taken from observed actuals; the re-run proves
each match. Total: 77 assertion strings across the 43 tests (47 + 24 + 6
over three rounds), every
delta exactly `(<a> + <b>)` → `((<a> + <b>) as Uint<64>)` (and the
same for `*`; `-`/Field assertions untouched). No golden file changed.

New group `checked Uint casts (FU2)` (6 tests, all hermetic):

1. `FU2 Uint ADD wrapped`: embedded `ADD A TO B` (linkage-dynamic)
   renders `((b + a) as Uint<64>)`.
2. `FU2 SUBTRACT unwrapped`: renders `(b - a)`, no `as Uint<64>`.
3. `FU2 Field ADD unwrapped`: `PIC 9(78) ZK-FIELD-ELEMENT` pair renders
   `(f2 + f1)`, no Uint cast.
4. `FU2 COMPUTE multiply wrapped`: `COMPUTE C = A * B` renders
   `((a * b) as Uint<64>)`. (Embedded source indents COMPUTE past
   column 20: the CABOL lexer treats any `*` before column 20 as a
   comment start (`lexer.mll:120-130`) — a pre-existing shared-substrate
   quirk that silently ate `* B` during test development; out of scope,
   noted as a follow-up candidate. Verification: same file at column 4
   pretty-prints `COMPUTE C = A`.)
5. `FU2 R7 cast coverage`: all three golden R7 `.compact` renders —
   every line containing ` + ` contains ` as Uint<64>`, and cast
   counts pin full coverage (varying 1024 / until 512 / if-defer 1024).
6. `FU2 AS keyword escaped`: `01 AS PIC 9` compacts to `as_` (the
   keyword addition that keeps user names from colliding with cast text).

## 9. Boundaries and load

- Writes: `src/midnight/midnight_ir.{ml,mli}`,
  `src/midnight/compact_gen.ml`, `src/midnight/direct_zkir_plan.ml`
  (record-literal fallout only), `test/test_midnight.ml` (6 new tests +
  record-literal fallout), this dossier, `build/midnight-direct/fu2/`
  scratch. No commits. `migration-ledger.json` and other campaigns'
  files untouched (never staged).
- No changes outside `src/midnight` (STOP not triggered). Two
  shared-substrate findings recorded but not touched: the lexer `*`
  quirk (§8.4) and Compact's missing `/` operator (emitter renders
  `Divide -> "/"`, which compactc 0.31.1 rejects at parse — pre-existing,
  no corpus witness).
- All builds/tests `dune -j 1`, sequential OUnit. Load held under 40
  throughout (suite windows + bounded compactc runs; every compactc
  invocation wrapped in `timeout` after the first 25-minute spin was
  found and killed — new house rule for unrolled files).
- No docker started or left behind.

## 10. Follow-ups (not this WO)

- **Depth wall**: closing flip gate (a) ZKIR-side needs either a
  compactc that shares const chains (upstream), a shallower unroll
  shape (product semantic change — controller decision), or ledger
  interaction in the R7 programs (changes what is proven). The
  `r7-rehearse.mjs` protocol stands ready for whichever route materializes.
- **Lexer `*` quirk**: `lexer.mll:120-130` eats inline `*` before
  column 20 as comments (silently turns `COMPUTE C = A * B` into
  `COMPUTE C = A`). Shared substrate — controller coordinates.
- **`Divide -> "/"`**: Compact 0.23 has no `/` operator; any DIVIDE
  emits unparseable Compact today. No corpus witness; needs an upstream
  idiom (or a loud refusal at lowering).
