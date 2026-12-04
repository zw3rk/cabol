# Adversarial deep source review — CABOL family (2026-08-21, HEAD `44348396`)

Method: six independent adversarial review agents (PasCard, AdaBasic, Karda,
CardaLog, substrate, cross-cutting architecture), every load-bearing finding
re-verified by the controller in code; the four reproduced-on-CLI items below
were re-reproduced by the controller against `_build` binaries. Baseline hard
evidence: full `dune build` green; `dune runtest` green for
`test/{pascard,adabasic,karda,cardalog,kernel,backend}`.

## Verdict

One real substrate (kernel → CPS → `compile_from_cps` → UPLC, clean, fail-closed,
all four FEs genuinely flow through it) wearing four frontend coats that are
each an archaeology of demo generations rather than a compiler for a language.
The dominant systemic fact: **the "product" flagship routes are exact-shape
recognizers with fixture data baked into the compiler**, and the residual
library they lower through decodes a **teaching ScriptContext ABI that real
Cardano chain data cannot satisfy**. Green suites do not contradict this,
because the in-tree fixtures use the same teaching ABI.

---

## Systemic findings (cross-FE)

### S1 [CRITICAL] FE residuals decode a *teaching* ScriptContext — incompatible with real Plutus V3 data
`src/backend/residual_sc_fragment.ml:4046-4079` (TxOut walk): Address decoded
via `PUnBData`, Value via `PUnConstrData … PSndPair … PHeadList … PUnIData`.
Real V3 `Address = Constr 0 [Credential, Maybe StakingCredential]` and
`Value = Map …` — both decodes throw on real chain data. The file's own
comments concede it for valid_range (:3691 "deliberately narrow teaching
schema, not arbitrary Data") and inputs (:1608-1610 "teaching … not the
ledger's [TxInInfo] … rather than a real ScriptContext"); fixtures come from
`src/kernel/sc_fixture.ml` in the same shapes. Meanwhile the CABOL path
(`src/cps/transform_v3_helpers.ml`) decodes the real shapes — two parallel
ScriptContext decoders with incompatible assumptions (plus a third host copy
in `src/kernel/sc_predicates.ml`). Consequence: any FE "live" validator
touching outputs/values/time/inputs errors on real Cardano; only
datum/redeemer/signatories/mint are ledger-shaped.
`LANGUAGE-READINESS.md` calls this the "teaching ScriptContext ABI" — a claim
boundary note, not a fix.

### S2 [CRITICAL] PasCard fixture route silently drops a signer requirement (reproduced)
`require-tx-signed-by ben` + `require-mints-one` with a `# mode: fixture`
comment compiles **successfully**; "ben" occurs **0 times** in the emitted
UPLC (27,719 bytes) — the signer check is silently discarded
(`residual_sc_surface.ml` `compile_mint` builds only mint fragments; the
`mixed_with` guard at :668-683 covers only `Signer_count`). The identical
program without the comment gets the correct rejection ("minting predicates
compose with each other only", `lower.ml:959-967`). Related: combinations like
`require-always-accept` + `require-tx-signed-by` under the same comment crash
with raw `Fatal error: exception Invalid_argument` (reproduced; `fail =
invalid_arg` at :766/:908-913, no handler anywhere on the route).

### S3 [CRITICAL/HIGH] The flagship "compilers" are recognizers + baked constants, per FE
- PasCard: `smoke.ml:729-753` dispatches on literal fixture *values*
  (`signers = ["ben"]; deadline = Some 1000; paid = Some ("ben", 40)`),
  fixture routes tried *before* the general compiler (:924-933);
  `surface_bridge.ml:542-653` pins complete token streams; `canonical_v2.ml`,
  `recovery_vault.ml`, `vesting_portfolio.ml` are single-contract modules in
  the product library (~2,000 lines).
- AdaBasic: `basic_fc01_residual.ml:210-262` requires the source be
  byte-shape-identical to fixture FC01 ("FC01 body must be exactly signer
  REQUIRE, validity REQUIRE, ACCEPT"); FC03 pins DNF order ("must be ordered
  AB OR AC OR BC"); FC05 pins one loop shape. Policy values come from CLI
  flags, not the source: the source's `Deadline`/`Beneficiary` are checked
  for existence then ignored (`basic_fc01_residual.ml:302-310`).
- Karda: `fc01.ml:46-63`/`fc01_live.ml:121-131`/`fc05_live.ml:361-373` match
  fixed operation tuples by binding *name*; "live" FC01/FC05 residuals bake
  `plan.specialization.{deadline,minimum,beneficiary}` where the source reads
  the datum (`fc01_live.ml:305-318`, `fc05_live.ml:471-520`) — a wrong CLI
  `--deadline` compiles a confidently wrong `Residual`-stamped artifact.
- CardaLog: `fc0*_plan.ml` embed the fixture programs as string constants
  (e.g. `fc03_live_plan.ml:61-72`, signers alice/bob/carol); lowering is
  pinned to fixture rows (`fc05_cancel_cps.ml:90` `fixture_index = Z.one &&
  predicate = "custodian"`).

### S4 [HIGH] Semantics selected by comment-substring sniffing (3 of 4 FEs)
`contains_ci` over the whole source incl. comments picks residual mode
(PasCard `residual_sc_surface.ml:953-956`, AdaBasic :3598-3601, Karda
`surface.ml:1211-1216` — "fixture-residual"/"mode: fixture") and even
host-decided accept/reject (CardaLog `surface.ml:1446-1452`
"mode: host-fold"). In AdaBasic the sniffed stamp then drives
`--mode=residual` *rejection* (`adabasic_main.ml:109-115`) — a copied
comment flips artifact class with no source-level marker. This is the
trigger of S2.

### S5 [HIGH] Copy-paste forks of the same modules across FEs
`residual_sc_surface.ml` ×3 (byte-identical `decode_hex` verified in all
three; ~24% of pascard's lines verbatim in each fork), `flagship_envelope.ml`
pascard↔karda (fully diverged, 1258-line diff), `smoke.ml` ×4 (karda ≡
cardalog modulo names; pascard's is a 163KB product compiler misnamed
"smoke"), pluc subprocess+cost-parsing harness ×2 inside AdaBasic alone
(`basic_signer_envelope.ml` vs `basic_pluc_measurement.ml`, already diverging
on timeout spelling) plus pascard's `Flagship_process`. Token-reservation
rules visibly diverged per fork (pascard `reserved_tokens` vs adabasic
`is_reserved_authorized_token` vs cardalog `is_reserved_signer_token`).
All four FEs already depend on `cabol.backend` — the shared home exists.

### S6 [HIGH] Errors travel as exceptions; several become CLI crashes (all reproduced)
- Karda: `Failure("int_of_string")` on a legal canonical hashlock with
  non-hex digest (`surface.ml:1107-1114`; odd length is caught, even-length
  non-hex is not; zero sha256 tests exist). `Sys_error` on missing input
  file on every command (`karda_main.ml:58-66`).
- PasCard: public `compile_program` API raises on bad hex
  (`smoke.ml:479-486`); `surface_resolve.ml:566-571` collapses every
  exception into a contentless E999.
- CardaLog: `compile_with_context` crashes `Option.get` on a THRESHOLD-less
  rule program (`surface.ml:1567`) where `compile` produces a located error.
- AdaBasic: `invalid_arg`-based failures escape `try_compile` unwrapped
  (`residual_sc_surface.ml:3341-3469`).

### S7 [MEDIUM] Exit codes and honesty signals lie to CI
- `cabol batch` exits 0 when every file fails (`batch_compile.ml:284-309`
  prints "Failed files:" and returns; only no-files-found exits 1).
- `karda eval` exits 0 when evaluation is `Unsupported`
  (`karda_main.ml:283-287`).
- pluc-dependent cost tests `skip_if` rather than fail — on a pluc-less CI
  all cost evidence self-disables while suites stay green (guarded skips,
  e.g. `test_pascard.ml:6445`, not unconditional).
- PasCard's pluc timeout "fix" is dead code: `measurement_tools.ml:9`
  raised the default to 20.0s on 2026-08-17, but `flagship_process.ml:16-29`
  hard-clamps every timeout to 5.0s (verified contradiction).

### S8 [MEDIUM] Docs contradict HEAD where they claim authority
`LANGUAGE-READINESS.md:33-47` says Karda is "blocked … removal is not
implemented at controller HEAD" — but `d184243a` (the R5 tabular removal) is
an ancestor of HEAD (verified). `lode/STATE.md` is 10,069 lines; `DEBT.md`
AUDIT-M2 marks its trimming to ~218 as RESOLVED. `ARCHITECTURE.md`'s module
inventory omits `cabol.kernel`, `cabol.backend`, and all four FE packages
(~70% of current src). STATE.md cites product receipts living in untracked
`SCRATCH/` (18GB, not gitignored).

---

## Per-FE highlights (verified)

**PasCard** (`src/pascard/`): S2/S3/S4 above; parse errors are *replaced* by
the line-scanner's opinion (`smoke.ml:944-963` — a real grammar error at
line 6 is reported as a misleading scanner complaint at line 2; the accepted
language is the intersection of four parsers: Menhir, `parse_rd.ml`,
residual scanner, `surface_bridge` token-walkers, with demonstrated
divergences like signed integers being RD-only); 16 untracked Menhir
conflicts, no `%expect`, committed `parser.conflicts` documents 2 stale
entries; every V1 compile re-parses/re-lowers the source 2-3× behind a
global mutex (`smoke.ml:918-939`, `lower.ml:1270` calls back into Parse);
host_eval ignores the (currently unpopulated) multi-asset fields of
`require-value-leq` (`host_eval.ml:164-166`) — latent host/chain fork;
~30 dead `pascard.mli` exports. Sound: no kernel duplication, located
PASC-E diagnostics, definite-assignment analysis, real behavioral tests.

**AdaBasic** (`src/adabasic/`): `adabasic eval` is broken for every policy
source the compiler itself accepts — `adabasic_main.ml:488` routes eval
through the host fold whose `Require_cardano` case errors
(`basic_ir.ml:489-495`), so `eval` prints "reject"/exit 2 on files
`compile` handles; source-route keyhashes are raw ASCII, never hex-decoded
(`residual_sc_surface.ml:347` → `residual_sc_pred.ml:364
VByteString (Bytes.of_string pkh)`) — a real 56-hex keyhash in source
compiles to a never-true comparison with no diagnostic (CLI route enforces
56-hex at `adabasic_contract_cli.ml:106-109`); ~2,100 product-dead lines
(signer/vesting/envelope wedges) kept alive by tests; `explain` silently
reports ACCEPT for residual output-walk programs (`basic_ir.ml:681-684`
treats the fold as residual-only and continues); `Z.div` (floor) vs UPLC
truncate-toward-zero latent drift (`basic_eval.ml:438`). Sound: the
located parser stack, `basic_check.ml` (real definite-assignment/unreachable
analysis), FC05 test vectors are genuinely semantic.

**Karda** (`src/karda/`): both crashes under S6; `narrowing.from_field`
picks the interval bound by declaration order while its comment claims it
reads `Ledger_v3` indices (`narrowing.ml:212-226`) — a record reorder
silently compares deadlines against the upper bound; the reference evaluator
cannot evaluate `&/`, `|/`, `sha256'` that the type checker accepts
(`reference.ml:945-947` catch-all); "signatories = TxInfo field 8" is
derived three different ways (hard-coded `tails_n ~n:8` in the oldest
backend module vs index-derived vs shape-derived); trailing `%` comments
legal in canonical syntax but rejected in vector legs (reproduced);
`table.ml` is dead by construction (absent from dune `modules` — clean
removal). Sound: retirement gate genuinely enforced at every public route,
fixture residuals honestly stamped, strict graph validators.

**CardaLog** (`src/cardalog/`): no general Datalog lowering exists — CLI
routes only canonical fixtures and one bounded-auth shape
(`cardalog_main.ml:352-370`); the flagship route *refuses* any source bytes
differing from the embedded canonical string (`cardalog_tooling.ml:1152-1154`);
reference model of `tx_output` is Set-deduplicated
(`cardano_relations.ml:514-527`) while the on-chain residual sums every
output — two identical UTxOs to the beneficiary diverge (reference 2,
chain 4; fail-open relative to the verified model); four grammars routed by
fall-through produce misleading diagnostics (a typed Datalog source dies in
the line grammar with "expected ':-' neck"); minting/deadline policy
accepted by one residual view, rejected by its "equivalent". Sound:
Tarjan SCC stratification + runtime stratum re-checks, fail-closed NAF,
bounded saturation, honest aggregate semantics, provenance-carrying tests.

---

## Substrate (beyond S1)

- `eval_reference.ml`: ~27 of ~80+ builtins; no signature/crypto/BLS/keccak/
  division builtins (`builtin_arity ... | _ -> -1`, :90); flat 50k step
  budget, no cost model — the AGENTS-advertised ed25519/BLS primitives can
  never be observably tested in-tree. Z.t throughout, so no 63-bit
  truncation bug exists here (checked all `Z.to_int` sites).
- Interval **closure booleans are never read anywhere** (grep: no uses) —
  `strictFrom`-style bounds are treated as their finite value on every
  path; kernel `before` is inclusive vs Plutus exclusive-upper
  (`interval.ml:19-21`); ±∞ ranges error at runtime by design
  (`transform_v3_helpers.ml:2095-2099`).
- Codegen splices a copy of a continuation body at *every* use
  (`codegen_textual.ml:218-245`) and hardwires all binder uniques to 0;
  `named_debruijn.mli` exists with **no implementation** — the unfinished
  fix; no arity/capture validator behind the discipline.
- `Backend_input.purpose` is declared, set by every FE, and read by nothing
  in the backend; `residual_c01.ml` ships an ungated ScriptContext reader;
  `purpose_gate.ml:139` has an unreachable-today ungated fallback.
- Source maps: FE path drops all spans (`cps_builder.ml:20-22` "discard
  until Cps_ast carries locations"); two live modules named `Source_map_v3`
  (generator in `uplc/`, decoder in `backend/`) plus two dead map systems in
  `common/`; AdaBasic/PasCard residual routes fabricate filenames/lines.
- `cabol batch` exit bug (S7); `CABOL_LEGACY_COMPILE=1` resurrects a
  parallel pipeline that skips backend diagnostics; residual-mode silently
  forces O3+ when no source map is requested (`compile.ml:288-294`).

---

## What is genuinely good (calibration)

The shared substrate pipeline is real and clean: one lowering path
(`compile_from_cps` with structural/semantic validation), fail-closed
diagnostics, honest artifact stamping, deterministic builds. The kernel is
small and genuinely shared by all four FEs. No FE reimplements ScriptContext
decoding locally (all delegate to fragments — the problem is the fragments'
teaching ABI, not duplication). CardaLog's planner/executor (stratification,
NAF, bounded saturation, provenance) and AdaBasic's `basic_check.ml` are
real engineering. Tests are largely semantic, not golden-only; skips are
availability guards, not rot. The fixture-residual modules are honest in
their headers about being fixture-baked; the *live* routes are where the
honesty breaks (S1, Karda/AdaBasic live baking).

## Prioritized actions

1. **Decide the ABI question** (S1): move `residual_sc_fragment.ml` field
   walks to ledger-shaped decodes (the CABOL path already knows them), or
   fence every teaching-ABI artifact as explicitly non-deployable in gates
   and readiness docs. This is the difference between "compiles" and "runs
   on Cardano".
2. **Kill semantics-by-comment** (S4/S2): replace `contains_ci` sniffing
   with explicit directives/flags; make the PasCard fixture scanner refuse
   (not drop or crash on) combinations the structured lower refuses.
3. **Fix the reproduced crashes** (S6): hex validation in Karda
   `surface.ml:1107`, `read_file` Sys_error handler, CardaLog `Option.get`,
   wrap PasCard/AdaBasic `invalid_arg` routes into diagnostics.
4. **Exit codes** (S7): `cabol batch` exit 1 on failures; `karda eval`
   nonzero on Unsupported (or a distinct exit with documentation).
5. **Route consistency audits**: `adabasic eval` vs `compile`; AdaBasic
   keyhash decode parity between source and CLI routes; CardaLog
   Set-vs-bag `tx_output` multiplicity.
6. **De-duplicate the forks** (S5) into `cabol.backend` (residual line-DSL,
   flagship envelope, pluc harness) — the dependency already exists.
7. **Docs**: refresh LANGUAGE-READINESS (Karda row is stale and inverted),
  re-trim STATE.md, add kernel/backend/FEs to ARCHITECTURE.md, gitignore or
  commit the receipts SCRATCH/ claims depend on.
8. **Cheap latent-bug fixes**: Karda `from_field` use `Ledger_v3` indices as
   commented; PasCard timeout clamp vs 20s default; read interval closure
   booleans or document their ignorance; implement or delete
   `named_debruijn.mli`.
