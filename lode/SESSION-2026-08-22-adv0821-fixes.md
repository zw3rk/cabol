# Session 2026-08-22 — adversarial-review fix campaign (S1–S8)

Objective: fix all items in
`lode/critical-review/adversarial-deep-review-2026-08-21.md`, every fix
cross-validated by an independent agent. Branch: `fix/adv0821` (base
`44348396`). Process: per-lane git worktrees + fixer/validator subagent
pairs (user-authorized; see
`lode/critical-review/adv0821-fix-session-exception.md`).

## Item-by-item outcome

- **S1 (CRITICAL, teaching ScriptContext ABI)** — FIXED (real migration,
  not fencing): `residual_sc_fragment.ml` walks decode real Plutus V3
  shapes (Address/Credential Constr, Value nested Map with Ada entry,
  TxInInfo/TxOutRef, real Interval/Bound/Extended with closure booleans
  honored per kernel effective-endpoint semantics; ±∞ fail closed);
  `sc_fixture.ml` emits ledger-shaped fixtures; signatories via canonical
  `Plutus_v3.TxInfo` indices everywhere (raw `~n:8/7/2` replaced);
  CardaLog `tx_output` Set-vs-bag parity landed (residual dedups
  identical outputs; limitation now `supported` in plan JSON).
- **S2 (CRITICAL, PasCard silent signer drop)** — FIXED + CLI-proven:
  signer+mint under any mode marker (comment, directive, neither) is
  refused with a located error naming both requirements; no artifact, no
  dropped requirement; the `Invalid_argument` crash on
  always-accept+signer is now a located diagnostic.
- **S3 (recognizers + baked constants)** — honesty pass per FE: PasCard
  general compiler gets FIRST refusal (fixture-value dispatch deleted,
  ~270 lines; vault route only after refusal; parity hunt over 43
  examples + 19 fixtures found zero verdict diffs, 9 artifacts
  byte-identical); Karda live FC01/FC05 read deadlines from the datum
  (baked legs loudly warned + cross-validated); AdaBasic FC01 sources
  state Beneficiary/Deadline which must agree with CLI (mismatch =
  located refusal); CardaLog canonical refusal located + explanatory;
  contract-specific modules fenced with honest headers.
- **S4 (semantics by comment)** — FIXED everywhere: parsed MODE
  directives (per-dialect syntax) + explicit CLI flags via shared
  `src/backend/residual_line_dsl.ml`; comments are inert on every FE
  (routing AND stamping); pin tests per FE.
- **S5 (copy-paste forks)** — line-DSL core deduplicated into
  `cabol.backend` (3 forks → thin wrappers; byte-identity verified on
  unchanged routes); AdaBasic pluc harness deduped in-FE (765→584
  lines). Deferred with migration sketches: `flagship_envelope`
  pascard↔karda (DEBT-SURF1), cross-FE pluc harness (DEBT-SURF2),
  AdaBasic dead teaching wedges ~2,072 lines, publicly re-exported —
  deletion is a breaking change left to the user (DEBT-ABAS-1).
- **S6 (exception crashes)** — all reproduced crashes fixed and
  CLI-reproduced post-fix: Karda non-hex digest (located KARD-E2215) +
  missing-file Sys_error; PasCard compile_program hex raise (PC-LOWER
  diagnostic) + E999 collapse (E998/E999 split, E999 now "resolver
  bug"); CardaLog Option.get (located, same quality as compile) + int
  overflow + legacy missing-file; AdaBasic invalid_arg routes wrapped
  (guarding_route).
- **S7 (exit codes / honesty signals)** — `cabol batch` exits 1 on any
  failure; `karda eval` exit 3 on Unsupported (documented; branch
  defensive); PasCard 5.0s timeout clamp retired (20s default flows);
  `CABOL_REQUIRE_PLUC=1` on pascard+adabasic cost tests turns pluc
  skips into failures (CI-enforceable); residual O3 forcing disclosed
  (BE-OPT-FORCE info + `effective_optimization` artifact stamp).
- **S8 (docs)** — LANGUAGE-READINESS Karda row corrected (R5 removal is
  at HEAD; table.ml deleted) + all teaching-ABI claim boundaries updated
  + signer+mint per-FE policy note; STATE.md re-trimmed 10,069→340
  lines (AUDIT-M2 relapse recorded); ARCHITECTURE.md inventory now
  covers kernel/backend/FES (~70% previously missing); GAPS.md S1–S8
  resolution section; SCRATCH/ gitignored (18GB receipts).

Per-FE extras landed: PasCard parse-error priority (grammar primary,
scanner note — now visible via `Diagnostic.to_string` notes), Menhir
conflicts pinned with a drift-failing test, host_eval multi-asset
Value-leq parity, parse-once happy path; AdaBasic eval routes through
the compiled artifact (was broken for every accepted policy), explain
honest (cannot-determine), keyhashes hex-decode on every route
(incl. the quoted-"alice" never-true compare), recognizer near-misses
name canonical boundaries; Karda `from_field` Ledger_v3 indices,
reference `&/ |, |/ sha256'`, signatories unified, trailing `%` in
vector legs; CardaLog typed-grammar routing diagnostics, mint-mix
order-independence.

Substrate extras: Plutus-correct intervals end-to-end (validator caught
inverted+ill-typed closure arithmetic — both fixed, 24 semantic e2e
cases); eval_reference full arity table, division family with Haskell
div/mod chain semantics (DivideInteger floor, ModInteger sign-of-divisor
— review's `Z.div` premise was wrong in both directions), bitwise/bytes/
hash builtins, named unsupported-crypto errors; purpose gating
load-bearing + fail-closed; CABOL_LEGACY_COMPILE removed; source-map
modules renamed; named_debruijn.mli deleted (discipline gap → DEBT-SUB1);
cps_builder span discard → DEBT-SUB2.

## Validation summary

Every lane cross-validated by an independent agent (or controller when
the validator model's quota died): Karda PASS, CardaLog PASS (2 rounds),
Substrate PASS (2 rounds), Shared-surface PASS, S1 ABI self-validated by
controller (completeness audit + fail-closed/Set pins), PasCard PASS
10/10, AdaBasic PASS 11/11, docs reviewed. Full tree: `dune build` green;
`dune runtest --force` = 116 suites OK; only failures are the 2
pre-existing `test/equivalence` nft_minting cases (verified failing at
base `44348396`, pluc-vs-fixture drift, untouched). CLI re-reproductions
of all review-reproduced items confirm fixes (S2 both variants, Karda
hex + missing file, AdaBasic eval alice/bob, CardaLog in-suite).

## Known-remaining (deliberate, tracked)

- DEBT-SURF1/SURF2 (flagship envelope + cross-FE pluc extraction),
  DEBT-ABAS-1 (dead wedges, user decision), DEBT-SUB1 (binder uniques),
  DEBT-SUB2 (CPS spans), DEBT-SUB3 (unsupported crypto in evaluator),
  DEBT-SUB6 (FE source-map alias migration).
- `test/equivalence` nft_minting (pre-existing), A4g artifact-size
  ceiling not re-measured (docs note), adabasic CONTRACT-route guard
  exits 2 not 1 (pre-existing, minor), karda/adabasic Unsupported exit-3
  branches defensive-only.
