# Language-family surface retirement policy

**Status:** **APPROVED** (product owner, 2026-08-27)

**Supersedes:** defer-and-keep-legacy recommendations in the Approval ledger rows
D-P, D-A, D-C, and D-K as they stood before this date.

## Decision

The four family frontends **standardize on the newer surfaces**. Legacy grammars,
CLI defaults, and compatibility shims are **retired completely** — not kept as
silent no-flag fallbacks. Anything that remains visible is either migrated to the
new surface or moved under an explicit `legacy/` historical archive with **no**
public compile route.

Historical evidence (ox-alpha compatibility packets, byte-identical v1 baselines)
remains in `lode/critical-review/` for audit. It does **not** authorize continued
product use of retired surfaces.

## Approved target per language

| ID | Language | **New product surface** (only supported path) | **Retire completely** |
|----|----------|-----------------------------------------------|------------------------|
| D-P | **PasCard** | Locked **`ep_*` surface** (user decision 2026-11-13, FAM-1 lane l88): `uses PlutusV3;`, `plutus v3;`, `params ctx: PlutusV3.ScriptContext;` with checked `as` casts; `SignedBy` / `StartsAtOrAfter` policy calls; `PaymentKeyHash('hex')` keys. Legacy line DSL refuses located (`PASC-CLI-LEGACY-RETIRE`) with no artifact. | v1 line DSL (`require-tx-signed-by`, `accept` lines), Wirth/teaching Pascal corpus, residual line-DSL `MODE` routes, RD-parser fallback as product path, implicit v1 default. **Menhir v2 / canonical v2** (`params Context`, `require Context.Tx.*`, script-record typing, `set of` thresholds, redeemer `case` dispatch): retirement DISARMED (Fable review r9 BL-1, lane 88 r10) — older routes compile again as twin references until every capability has a locked twin with preserved verdicts; no tracked source retires today. |
| D-A | **AdaBasic** | Canonical **`CONTRACT` … `END CONTRACT`** grammar with typed validators, `TARGET Cardano.PlutusV3`, and the full `adabasic contract {compile,check,eval,cost,format,explain,parse}` namespace. `END IF` required on all structured conditionals. | Legacy `PROGRAM` line surface, terse IF without `END IF`, `adabasic compile` without contract routing, host-fold teaching paths as the default story, dead installed teaching wedges (`Basic_signer_runtime` and related). |
| D-C | **CardaLog** | Typed Horn/Datalog (`pred` / `:-` / aggregates) with **no-flag default = native `bounded-auth` tooling surface** for compile/check/format/plan/explain/eval/cost/map; **family FC01/FC03/FC05** use the **flagship canonical** retained sources (`fc01_live.clog`, etc.) without legacy line sugar. | Legacy line `.clog` (`FACT`, `THRESHOLD`, `:- residual_sc`, bare `payment(5).` sugar), no-flag legacy compile/explain, legacy `--source-map` partial-write path, flagship/legacy selector ambiguity. |
| D-K | **Karda** | Canonical **array** syntax (family FC ports: immutable bindings, `&/` reductions, typed legs) as the only public compile surface; **fixture-backed** eval/cost where ScriptContext is required; public API narrowed to the documented facade + `Compatibility` metadata. | Retired tabular dialect (already rejected — keep dead), vector-leg-only teaching shortcuts where canonical array is the FC authority, dummy-unit eval as the silent default, undocumented direct module exports beyond the facade. |

## Non-negotiable rules

1. **No silent dual defaults.** After migration, `pascard compile`, `adabasic compile`,
   `cardalog compile`, and `karda compile` each enter exactly one parser/lowering
   pipeline. Opt-out flags for retired surfaces are **not** productized (no permanent
   `--legacy` shim unless needed briefly during a single release transition — remove
   before close).

2. **Examples, family cells, and tests migrate or archive.** Every
   `examples/{pascard,adabasic,cardalog,karda}/` file and every
   `examples/family/contracts/*` port must compile through the new surface or move to
   `examples/*/legacy/` with a README stating **non-build, historical only**.

3. **Controller implements substrate only.** Retirement execution is **lane work**
   (`m9/WO-SURFACE-RETIREMENT-*.md` in isolated worktrees). Controller merges,
   updates `LANGUAGE-READINESS.md`, and runs family gates.

4. **Breaking change is intentional.** Size/cost deltas vs old surfaces (e.g. PasCard
   v2 larger UPLC) are accepted product facts, not blockers.

5. **L4 publication follows migration.** `l4_facts` work (OX-A07) targets the
   post-retirement public routes only.

## Execution order

1. **AdaBasic + PasCard** — clearest grammar split; unblock family CONTRACT/FC ports.
2. **CardaLog** — rewrite family `.clog` ports to flagship/native typed sources.
3. **Karda** — align family array ports; narrow CLI/API.
4. **Family census** — re-derive all cell evidence; expect temporary L0 until
   independent re-review.

## Work orders

| Lane | WO |
|------|-----|
| Programme (controller) | [`m9/WO-SURFACE-RETIREMENT-PROGRAMME.md`](./m9/WO-SURFACE-RETIREMENT-PROGRAMME.md) |
| PasCard | [`m9/WO-SURFACE-RETIREMENT-PASCARD.md`](./m9/WO-SURFACE-RETIREMENT-PASCARD.md) |
| AdaBasic | [`m9/WO-SURFACE-RETIREMENT-ADABASIC.md`](./m9/WO-SURFACE-RETIREMENT-ADABASIC.md) |
| CardaLog | [`m9/WO-SURFACE-RETIREMENT-CARDALOG.md`](./m9/WO-SURFACE-RETIREMENT-CARDALOG.md) |
| Karda | [`m9/WO-SURFACE-RETIREMENT-KARDA.md`](./m9/WO-SURFACE-RETIREMENT-KARDA.md) |

## Approval record

| ID | Approved action | Owner sign-off |
|----|-----------------|----------------|
| D-P | v2 default; remove v1 product paths | 2026-08-27 |
| D-A | canonical default; mandatory `END IF`; remove legacy `PROGRAM` | 2026-08-27 |
| D-C | typed Datalog default; remove legacy line `.clog` | 2026-08-27 |
| D-K | canonical array + narrowed API; remove legacy CLI semantics | 2026-08-27 |
