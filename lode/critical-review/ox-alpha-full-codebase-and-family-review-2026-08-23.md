# CABOL full codebase + language-family review — ox-alpha, 2026-08-23

**Author:** ox-alpha (independent review agent; no implementation role in this
codebase). **Baseline reviewed:** `master` @ `5155b712` (2026-08-22).
**Method:** static reading (substrate + all four FE packages + `lode/`
authority docs), parallel exploration agents over per-area inventories,
git/worktree forensics. No code was modified during the review.

---

## Part I — What CABOL Is

CABOL (**Cardano Business Oriented Language**) is an OCaml-implemented DSL
family for Cardano smart contracts. The flagship language is COBOL-spirited
and compiles to **Untyped Plutus Core (UPLC)** via a staged pipeline:

```
source → preprocessor (COPY/REPLACE) → ocamllex/Menhir parser → AST
      → validation → CPS transformation (+ O0–O3 optimization)
      → backend compile_from_cps → UPLC + Source Map v3 (.uplc.map)
```

Two things make this codebase unusual and notably more mature than a typical
compiler hobby project:

1. **A second compilation target** — `COMPILER-TARGET. MIDNIGHT-ZKIR-V1`
   emits Midnight zero-knowledge artifacts (65k LOC in `src/midnight`,
   in-progress), alongside the default `CARDANO-UPLC-V3`.
2. **A formal verification layer ("Blaster")** — `src/blaster_gen.ml`
   (15.7k LOC) generates Lean 4 projects that symbolically execute the
   compiled UPLC on a CEK machine and prove bidirectional obligations
   (`SCRIPT ACCEPTS THEN <predicate>` / converse) from CABOL
   `VERIFICATION DIVISION`s. **24/24 corpus fixtures are "product-closed"**
   under a machine-derived registry (`lode/BLASTER_STATUS.json`) with
   anti-fake-close rules.

The governing engineering culture is *honesty-first*: coded diagnostics
(115 stable codes: `BE-*`, `SMAP-E*`, `PASC-*`, `ABAS-*`, `KARD-*`,
`CLOG-*`), "anti-theater" tests (same program, different inputs → opposite
verdicts), fail-closed walks everywhere, and claim boundaries that explicitly
separate historical evidence from current status.

---

## Part II — Codebase Catalogue

### Layout & size

| Area | Contents | Size |
|---|---|---|
| `src/parser`, `src/common` | Menhir grammar (2.2k lines `.mly`), lexer, AST (820 L), CIP-57/CIP-171, Plutus V3 model | ~7k LOC |
| `src/cps` | CPS AST (~90 primops covering all Cardano builtins incl. BLS12-381), transform (5.7k + 4.8k V3 helpers), optimizer, WF validator | ~18.4k LOC |
| `src/uplc` | Codegen, textual printer, structural validator (run pre- AND post-opt), CSE, sourcemap writer (VLQ) | ~4.5k LOC |
| `src/backend` | **Single lowering path** `compile_from_cps` (BE-006: artifacts=None iff any Error diagnostic), residual ScriptContext fragment machinery (5.3k), pluc cost harness, purpose gate | ~12k LOC |
| `src/kernel` | Shared ledger semantics for ALL five languages (intervals with Plutus-correct exclusive upper bounds, sparse Value algebra, credentials, fixtures). Every module has an `.mli` | ~2.9k LOC |
| `src/validation`, `src/preprocessor`, `src/lsp`, `src/tools` | Coded-error validator, COPY expander, full LSP server + VSCode extension (CABOL only), sourcemap visualizer | ~9k LOC |
| `src/midnight` | Second target (ZK IR, Compact emission, direct-wire encoder) | ~65.5k LOC |
| Four FE packages | `src/{pascard,adabasic,karda,cardalog}` | ~97k LOC total |

(Per-FE LOC at HEAD: pascard 46 files / 22,548; adabasic 67 / 25,222;
karda 58 / 23,508; cardalog 58 / 25,892.)

### Test infrastructure (impressive breadth)

- `test/contracts`: **355** CABOL sources, all compile; `test/golden`: 114
  golden UPLC + 390 sourcemap files; roundtrip (27), pluc integration (49),
  O3 correctness (49), CIP-57 blueprints (53), QCheck properties,
  **CABOL-vs-Aiken differential equivalence** via `aiken uplc eval` (15),
  LSP suites (22).
- FE suites at HEAD: PasCard **506**, AdaBasic **~547**, Karda **~530**,
  CardaLog **~520** registered cases; family portfolio + cell-evidence
  census (`make test` recomputes qualification levels from recorded
  evidence).
- `Makefile`: ~150 targets including per-bank Blaster gates and four FE lane
  gates.
- `comparison/`: reference corpora against **Aiken, Plutarch, OpShin, Pluts,
  Scalus, PlutusTx**.
- Docs: `docs/` (user docs) plus the exceptional `lode/` living-documentation
  corpus (~56 top-level docs + `language-family/` dossier of 19 numbered
  design documents).

### Quality observations

- **TODO/FIXME density ≈ zero** (2 benign matches across 452 substrate
  files).
- `.mli` discipline strong at seams (kernel 14/14, backend 16/17), weaker
  inside cps/uplc/common, absent in midnight.
- Known debt is tracked, not hidden: process-global name supplies behind a
  mutex, `blaster_gen.ml` monolith, DEBT-S1-FE-CEILINGS (PasCard flagship
  ceilings need re-pin after real-ABI migration doubled artifacts),
  DEBT-ABAS-1 (~2k dead AdaBasic teaching lines awaiting user-approved
  deletion), DEBT-SUB1/2 (binder discipline, CPS spans).
- Two pre-existing failures acknowledged in `test/equivalence` nft_minting
  (pluc-vs-fixture drift, verified failing at base commit too).

---

## Part III — Git Structure

- **History:** single local repo, **4,087 commits** on `master`, one tag
  (`family-baseline-0`). **No remote configured** — this repo has never left
  this machine.
- **Branches:**
  - `master` (HEAD `5155b712`) — integration branch.
  - `fix/adv0821` — the 2026-08-21/22 adversarial-review fix campaign;
    **fully merged** (0 commits ahead); two of its per-lane worktrees were
    still checked out (`cabol-adv0821-abas-s1`, `cabol-adv0821-s5`) and have
    since been pruned (2026-08-23).
  - `feature/midnight-zkir-{support,direct-handoff-replay,integrated-next,field-vector-index}`
    — **unmerged** Midnight work (1 / 74 / 96 / **507** commits ahead
    respectively). The 507-commit branch suggests significant un-integrated
    Midnight investment.
- **Process law encoded in AGENTS.md:** controller owns substrate/gates only;
  FE implementation belongs in isolated worktrees (`family/*-dev` branches)
  dispatched to GLM agents via WORK ORDERs. Two documented deviations exist:
  the 2026-08-06 PasCard regression (recorded as a process failure) and the
  2026-08-16 user-authorized Karda R5 exception.
- Housekeeping gaps noted: untracked build artifacts
  (`examples/**/*.uplc.map`), `implementer/` dir, stale golden file
  (`tiny.uplc.desc.golden`).

---

## Part IV — The Language Family

All five languages share one substrate: `cabol.kernel` (identical ledger
semantics) + `cabol.backend` (single CPS→UPLC lowering, shared residual
ScriptContext walkers since the S1 migration to real Plutus V3 shapes). A
shared exemplar corpus exists: **FC00–FC07** (always-accept, vesting,
hello-owner, multisig threshold, NFT mint, vault claim/cancel, HTLC hashlock,
gift) × 4 FEs = 32 cells, all compiling through their own public routes, all
agreeing on verdicts — but qualification promotion is blocked on independent
source review.

### Completeness dashboard

| | CABOL | PasCard | AdaBasic | Karda | CardaLog |
|---|---|---|---|---|---|
| Ancestor | COBOL | Wirth Pascal | QBASIC/BASIC (+Ada verbs) | APL/K/q | Datalog (+Mercury modes) |
| Role | Product flagship | **Product FE** | Prototype (teaching) | Array-language FE | Logic FE |
| Status | Mature | PASC-0…6 done | ABAS-0…2 done, 3+ narrowed | Gate-5 exact specialization; R5 landed | Gate-4 finite specialization |
| Tests | 355 contracts + goldens | 506 | ~547 | ~530 | ~520 |
| Examples | 93+355 corpus | 43 | 17 | 9 (+11 family) | 12 (+11 family) |
| LSP | ✅ full | ❌ deferred (multi-year) | ❌ | ❌ | ❌ |

---

## Part V — Per-Language Analysis

### 1. CABOL (the COBOL core)

**Features:** full COBOL division structure (IDENTIFICATION / ENVIRONMENT /
DATA / PROCEDURE), level numbers 01–49/77/88, PIC clauses (edit chars
documentation-only, honestly noted), OCCURS/REDEFINES/FIELD-INDEX,
blockchain USAGE shorthands (PKH, LOVELACE, POLICY-ID…), MOVE (incl.
CORRESPONDING), ADD/SUBTRACT/COMPUTE with ON SIZE ERROR, EVALUATE/WHEN THRU,
PERFORM (VARYING/UNTIL/THRU with bounded dynamic unrolling), SEARCH/SEARCH
ALL, STRING/UNSTRING, INSPECT (TALLYING/REPLACING), SET, CALL dispatch to
crypto builtins, VALIDATE SIGNATURE/TIME, ASSERT family, ACCEPT/REJECT/
GOBACK RETURNING, COPY/REPLACE copybooks. All six Plutus V3 purposes wired
end-to-end; Map support; Constr pattern matching; BLS12-381/ed25519/secp256k1.

**Limits:** SEARCH ALL is linear (lists have no random access — documented);
edit chars cosmetic; type checker warnings-only.

**Completeness:** the most complete member — production pipeline with
sourcemaps, blueprints, CIP-171, batch/watch/run CLI, LSP, optimizer levels,
formal Blaster layer, Aiken differential testing. Missing mostly tooling
polish (per-lane LSPs, live-chain conformance corpus).

**COBOL alignment:** very high where it counts — divisions, paragraphs,
PERFORM/EVALUATE/level-88 idioms all present; deliberately modernized where
COBOL has no analogue (blockchain types, verdict verbs).

### 2. PasCard (Pascal) — the designated product frontend

**Features:** three coexisting surface generations dual-parsed into one AST
(line-oriented legacy, Wirth block form `program…begin…end.`), additive
canonical v2 route; enum/variant/record types with schema-lock fingerprints;
`case … of` with payload binding and exhaustiveness; pure/block functions;
definite-assignment analysis; scalar `require` family; typed datum params
(`params Context: ScriptContext of VestingDatum`); m8 narrowing reborn Pascal
`with`; bounded collections with recursive Z-combinator list sum (O(1)-size
UPLC); v2 sets with `CountUnique(... bounded 8 in ...) >= N`; real pluc
double-CBOR costing.

**Limits:** v2 intentionally Spending-only (`PASC-P5-E013`); no mutable state
(`:=` desugars to immutable let); fixture-bound vault route runs only after
general-compiler refusal; signer+mint mixes refused by policy.

**Missing/open:** DEBT-S1-LEGACY-WALKS (one fenced test-only legacy Value
walk), FC01 size-ceiling re-pin, property/fuzz negative corpus, external
audit pack. All six purposes parse; audit preview narrowed.

**Ancestor alignment:** genuinely Wirthian — `begin/end`, `case of`, variant
records, `with`-narrowing, Pascal operator set, tuple-style function params.
Explicitly *not* ISO Pascal (no pointers/files/subranges/procedures-as-such),
which is a declared non-goal. Strongest alignment-to-scope ratio in the
family.

### 3. AdaBasic (BASIC/QBASIC + Ada/COBOL verbs)

**Features:** four coexisting surfaces (legacy `PROGRAM` route, shared
residual line-DSL, canonical `CONTRACT/TARGET/VALIDATOR/PARAMETER` route with
case-insensitive located parsing through `Basic_check` → typed BasicCore, and
m8 `WITH … AS SPENDING` narrowing). DIM/LET/CONST, IF/ELSE (END IF optional
in legacy), EVALUATE WHEN (COBOL/Ada CASE), SELECT CASE sugar (byte-identical
UPLC), bounded FOR…TO…UP TO…NEXT, FOR EACH over SC.OUTPUTS, membership
`pkh IN signers`, arbitrary-precision ints with chain-exact floor division
(fixed 2026-08-22), LIST OF T MAX n, all six purposes parsed. Recent S1 port
decodes **real V3 Map Values** in outputs walks (nested Z-combinator walks,
fail-closed on non-Map).

**Limits:** two honest compilation stories — host-folded teaching programs
emit trivial ~41-byte programs; residual routes emit real bounded walks
unrolled to N≤8. Canonical-default migration and mandatory END IF are
approval-gated. No imports/packages, no floats, no unbounded loops
(deliberate).

**Missing/open:** DEBT-ABAS-1 (≈2,072 product-dead teaching lines publicly
re-exported; deletion = breaking change awaiting user decision); VB-LINQ
deferred design-only; canonical-default flip deferred (FULL-COMPLETION D-A).

**Ancestor alignment:** closest to structured QBASIC (DIM/LET/REM/apostrophe
comments, SELECT CASE) fused with COBOL's EVALUATE/verdict verbs; Ada
contributes mainly the CASE shape and typing discipline; VB.NET-style LINQ
exists only as a deferred design doc. Retro pathologies (GOTO, line numbers,
ON ERROR RESUME NEXT) explicitly rejected. Honest prototype identity.

### 4. Karda (APL/K/q)

**Features (post-R5):** vector-legs surface (one conjunctive leg per line:
`ASSERT v IN SIGNERS`, `VALID-LOWER >= n`, `PAID-TO v >= n`,
`REDEEMER-SHA256`, mint legs `MINT-ONE`/`AUTHORITY`) and a canonical K-style
surface — immutable `name: expr` bindings, k backtick dict apply
``tx`outputs`value``, each-adverbs (`int'`, `credential'`, `lovelace'`,
`sha256'`), reductions `+/ &/ |/`, scan `+\`, `where` masks, membership,
`lookup[...; default:]`, `align[...; on:; missing:]`; typed Array IR with
axes (output/signer/asset/input), Option<T>, shaped/bounded arrays;
declaration headers (`plutus: v3`, `purpose:`, `datum: [field: T; …]`);
q-cast narrowing. R5 removed the accidental SQL/tabular dialect with a single
token-aware located diagnostic (`KARD-E1008`); `table.ml` deleted outright;
41 legacy tests became migration negatives.

**Limits:** canonical lowering beyond recognized FC01/FC03/FC05 shapes
unsupported (fail-closed message); apply-at-depth `.` unimplemented; KARD-2
took the documented "library exit" — bulk array algebra stays host-side (cost
miss honestly recorded); two known migration-guard false-positive classes
(bindings named `row`/`constraint`; hex PKH literals starting with a digit
rejected — ~6-in-16 of hexes); some CLI routes emit a different error than
KARD-E1008.

**Missing:** generic expression coverage outside flagship shapes,
serializer/CLI follow-ons, `[RESIDUAL-SC]` stamp split for no-decision FC00
(Karda currently has no FC00 source at all post-R5).

**Ancestor alignment:** after the R5 correction, tight on the vector side:
assignment colon, each-adverb `'`, reductions, backtick lookup vs q
dot-sugar distinction is even documented in-parser; ASCII-only (no APL
glyphs, no tacit trains) is a deliberate v1 deviation; the dossier names
"becoming a q clone" as a risk with mitigation. The tabular interlude was the
misaligned half and its removal re-anchored the identity. CardaSQL survives
as a backlog note, not code.

### 5. CardaLog (Datalog, Mercury modes)

**Features:** typed Horn surface with Mercury-style mode (`In/Out`) and
determinism (`Det/Semidet/Multi/Nondet`) declarations, Set/Bag multiplicity,
ground stratified negation (`not` over extensional atoms only, fail-closed
`CLOG-E2201` otherwise), aggregates as host folds, line-oriented surface
(FACT/RULE/FORBID/THRESHOLD/EXPLAIN directives plus bare Horn dual-parse),
three generations of ScriptContext views culminating in m8
**unification-as-narrowing**: `script(Ctx, spending(_Ref, just(D))),
datum(D, vesting_datum(Beneficiary, Deadline))` against the real V3 ledger
shape. Reserved external relations (`tx_signatory`, `tx_output`, …) are
anti-forgery-checked; `tx_output` now has pinned **Set semantics** with
byte-identical-output dedup.

**Evaluation strategy — the key architectural law:** *no on-chain relational
engine*. Bottom-up saturation (`Relcore.saturate`, capped at 64 steps)
happens host-side; the chain sees only a bounded verdict program: decision
halts, N≤8 unrolled folds, two-fold conservation joins, NAF stand-in
(allow-sum ∧ forbid-null), SC residuals, or X6 recursive fold for N>8.
Bounded BFS closure returns honest `` `Converged``/`` `HitBound``.

**Limits:** tiny typed-Horn surface lacks multi-goal bodies/recursion/
aggregates-as-syntax/out-modes (deferred there though used in fixtures);
comparisons only `>= <=`; saturate cap; L-C3D property closure attempted
twice and rejected at review gate — remains an active residual.

**Missing:** multi-stratum on-chain engine (declared non-goal), LSP (CLOG-6
partial — CLI only), independent external sign-off (CLOG-7 checklist empty).

**Ancestor alignment:** philosophically excellent — keeps Prolog/Datalog's
*declarative reading* while amputating exactly the features incompatible with
on-chain totality: cut, assert/retract, call/1, cyclic terms, unbounded DFS
are all banned in the dossier. Modes/determinism come straight from Mercury.
The family's most intellectually disciplined dialect mapping.

---

## Part VI — Cross-Cutting Verdict

**Strengths**

1. Single shared lowering path + kernel means semantic bugs fix once for all
   five languages (proven by the S1 wave migrating every FE to real V3
   shapes simultaneously).
2. Evidence-driven status culture is extraordinary: readiness matrices
   distinguish historical snapshots from current truth; qualification levels
   are *computed* from recorded evidence; overstated claims get corrected
   downward in writing (see FOUR-COMPLETE-STATUS's own 2026-08-18
   self-correction reducing "32/32 grammar acceptance" to 4/32).
3. Real-world validation hooks everywhere: pluc costing, Aiken differentials,
   Lean/Blaster proofs, adversarial-review waves with independent
   cross-validation.

**Weaknesses / risks**

1. **No remote** — 4,087 commits exist only on this disk (a backup bundle
   `cabol-full-backup-20260819.bundle` exists); the unmerged
   `feature/midnight-zkir-field-vector-index` (507 commits) is single-copy
   history.
2. **All 36 implementations sit at L0** pending independent source review —
   the entire qualification ladder is blocked on a task no amount of
   engineering can self-perform. *(Follow-up same day: the user directed
   ox-alpha to perform that independent review; see the cell_review record
   and the readiness session log for outcome.)*
3. Surface-generation sprawl: PasCard carries three generations + v2,
   AdaBasic four surfaces; legacy routes remain defaults pending
   approval-gated migrations — a growing compatibility tax.
4. Fixture-bound flagship recognizers are honest but mean several "done"
   gates cover narrower surfaces than a newcomer might assume; the docs fence
   this correctly, but it remains the biggest gap between perception and
   reality.
5. Minor hygiene: merged fix-worktrees still registered (since pruned),
   untracked artifact maps, two known-failing equivalence cases, AdaBasic
   dead wedges awaiting a user decision.

Overall: a serious, unusually well-documented compiler project whose
five-language family is essentially feature-complete *within its declared
bounded-policy scope*, with completeness claims that survive their own
audits — and a clear, short list of what would move it forward: independent
review (L0→L3), remote backup, canonical-default migrations approval, and the
live-chain conformance corpus.
