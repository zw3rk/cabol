# R4-P1 / karda — parameter surface spelling: LANE REPORT

lane: R4P1K (karda parameter spelling, RESIDUAL-CLOSURE 2026-10-05 stage
R4-P1)
worktree: `/Users/angerman/Projects/zw3rk/cabol-r4p1k-res01`, branch
`family/r4p1k-res01`, base `0412c7034` (controller HEAD at dispatch), lane
commits `6cbfb5a98` (spelling + seam), `19c9aac9f` (value-level tests),
`bcc694b74` + `a8f912bdd` (installed-API pins follow the disclosed
capability flip).
binding design: `R4-parameterization-design/DESIGN-REVIEW.md` §3(iv) karda
bullet + §4 items 3-4; shared law `SUB-PARAM-1`
(corpus-translation-2026-09-17/STYLE-GUIDE.md:2129); WO
`work-orders/WO-R4P1K.md`; common laws `work-orders/COMMON-LAWS.md`.

---

## 1. Summary

Karda's sanctioned parameter spelling landed on the canonical array
surface, wired end-to-end through the R4-P0 substrate
(`Backend_config.script_params` + `Apply_params` + `Compile` steps
3b/3c/6b). The spelling:

```
purpose: spending
params:`minimum
paid: tx[`outputs;`lovelace_at("aaa…56-hex…")]
require["too little"] paid >= minimum
```

- **Declare**: `params:`name`name…` — one block, backtick symbol vector,
  names in declaration order. The backtick form is the locked surface's
  own name-vector idiom (`imports:`PlutusV3`VestingDatumV1;`,
  family_vesting_claim.karda:2); this is the one purely-additive spelling,
  because `params:[a; b]` has ALWAYS parsed as an ordinary binding of the
  name `params` to an array literal (proven at base:
  `params: [1; 2]` + a view require compiles today; the bracket form keeps
  parsing identically — test `params: [1; 2] still parses as an ordinary
  binding`).
- **Value**: only from the deployment sidecar at compile time
  (`karda compile FILE --params sidecar.json`) through
  `Apply_params.parse_and_bind` — the P0 BE-PARAM-* located codes are the
  refusals; a bound sidecar emits the APPLIED instance (one binder `ctx`
  remains, hash-after-apply). With no sidecar the declared-unvalued
  parameter keeps the curried AUDIT form plus the backend's
  `BE-PARAM-AUDIT` warning that it is not deployable (SUB-PARAM-1's
  declared-unvalued posture — never a silent plain compile).
- **Consume**: a declared name is a unit-free integer bound (the GEN-3
  `is_unit_literal` law extended to `Checked_param`), read through
  `unIData` at the comparison — a sidecar value that is not integer Data
  fails the read fail-closed at the CEK (the transaction rejects; it never
  guesses). DATA ONLY + FAM-2 unchanged: the channel carries values only;
  nothing derives identity from a parameter (values ride
  `Backend_config`, never source text — the same wall the P0 substrate
  enforces, src/backend/apply_params.mli).

Commits: `6cbfb5a98` (spelling, route law, CLI), `19c9aac9f` (tests),
`bcc694b74` + `a8f912bdd` (installed-API pins follow the capability flip,
§7). No coverage rows are owned this wave (dispositions N/A per the WO).

## 2. What landed, file by file

- `src/karda/syntax.ml{i}` — the `Params of string located list`
  statement; `parse_params_line` (shape law at the parser: the block must
  declare at least one name; trailing text refused); the
  `starts_with_params_block` dispatch guard — a line is the BLOCK only
  when a backtick follows `params:`, so every existing `params: …`
  binding keeps its exact historical parse (verified: `params: [1; 2]`
  compiles as a binding, test `test_bracket_form_is_still_a_binding`);
  `declared_params` / `declared_params_exn` (the duplicate-block law
  hard-enforced for routes that skip the checker); serialize support
  (`params:`fee`minimum` round-trips through `format_source`).
- `src/karda/typed.ml{i}` — `Checked_param of string` (typed `Scalar
  Integer`; the untyped declaration's Data is consumed as an integer) and
  `Checked_params`; the KARD-E2007 name law in `check_program` (at most
  one block; unique names; reserved `ctx` — the applied instance always
  ends with `[ctx]`; no collision with binding names — each refusal
  located at the offending name's own span); `resolve_raw` resolves a
  declared parameter as an Integer leaf recorded in `state.values`;
  `infer`'s Name case propagates the `Checked_param` form (ordinary
  bindings keep `Checked_name`, so no existing lowering changes);
  `is_unit_literal` accepts `Checked_param` (GEN-3: a parameter carries no
  unit — it is deployment Data read as an arbitrary-precision integer —
  so `paid >= minimum` types exactly like `paid >= 100`).
- `src/karda/array_ir.ml{i}` — the `Param of string` IR node (lowered
  only by the value-view route; the host IR evaluator refuses it with
  KARD-E2213, mirroring `Value_view`).
- `src/karda/value_view.ml{i}` — the `AParam of string * S.span` arith
  form (a RUNTIME value: never folded, no host-domain narrowing,
  view-free); CPS emission is `H.bind_primop C.PUnIData [C.TVar name] v
  (k v)` — the parameter IS the leading entry binder and the comparison
  reads the applied Data through unIData; `compile ?params_sidecar`
  builds the CPS program with `params:(declared @ ["ctx"])` (leading
  binders, SUB-PARAM-1 binder-order law) and threads
  `config.script_params`: sidecar given → `Apply_params.parse_and_bind`
  (errors surface as a no-artifact outcome carrying the P0 BE-PARAM
  diagnostics with their sidecar locations); no sidecar → declared-unvalued
  audit posture. The no-block path is byte-identical to the pre-KRD-29
  route (`script_params = []` is the substrate's plain-compile identity).
- `src/karda/surface.ml{i}` — KRD-29 route-ownership law in
  `canonical_route_raw` / `canonical_route_unguarded` / `compile_fallback`
  / the Auto coarse-hint arm / the Expected flagship arms: a parameter
  block claims the value-view route; the family recogniser declines it and
  the flagship plans refuse it (`KARD-E2400 route-miss`) — no route that
  cannot carry the declaration may own it silently (the FL-W2
  "silently ignored" defect class). `?params_sidecar` threads
  compile_auto → compile_body → compile_without_header{_impl,
  _located} → compile_located_common. `source_declares_params` is the
  honesty gate for the verbs that cannot value parameters.
- `src/karda/karda_main.ml` — `--params SIDECAR` on the legacy compile
  grammar (duplicate / missing-value / flag-value guards like `--mode`;
  the file is read once and its TEXT rides `params_sidecar` — the path is
  never inlined into source); explicit `--params` refusal on the
  fc05-flagship path; `eval` / `cost` refuse parameter-declaring sources
  (exit 3 — no sidecar input, and the unapplied audit form establishes no
  business decision); the public compile profile refuses them (exit 2 —
  it accepts no sidecar and must not publish a non-deployable audit form);
  `karda check` prints warnings after `ok:` so the not-deployable warning
  reaches the user (stdout byte-output unchanged; the five route exits
  re-verified below).

## 3. Semantics table (the new form)

| surface | typing | lowering | refusal law |
|---|---|---|---|
| `params:`n1`n2` | one block max; unique names; `ctx` reserved; no binding collision — KARD-E2007 at the offending name | `params := [n1; n2; ctx]` leading entry binders | empty block KARD-E2000 (parser); second block / dup / ctx / collision KARD-E2007 (checker, located) |
| bare `n` in a comparison | `Checked_param n`, typed `Scalar Integer`, unit-free (GEN-3) | `PUnIData` on the binder's var, then the comparison | undeclared name keeps KARD-E2001 |
| sidecar `--params f.json` | entries in declaration order, exact names | applied instance pre-optimize; `script_params_info = {applied; names; digest}`; deployment hash = instance `build_fingerprint` | `BE-PARAM-NAME/-ARITY/-DATA/-SIDECAR` located in the sidecar file; `BE-PARAM-BINDER` defence at the seam |
| no sidecar | declared-unvalued | curried audit form + `BE-PARAM-AUDIT` warning (not deployable); `params_mode = audit` | — (the warning IS the law's voice) |

DATA ONLY: a non-integer sidecar value (e.g. CBOR bytes `4101`) compiles
(the channel is raw Data) but the read fails at the CEK — the applied
instance rejects fail-closed. FAM-2: no identity derivation anywhere on
the path; values come from the CLI-referenced file only.

## 4. Value-level evidence (real runs this session)

`test/karda/test_params_spelling.ml` — **21 OUnit tests, all green**
(`Ran: 21 tests … OK`), registered in `test/karda/dune`; the whole
`dune test -j 1 test/karda` package exits 0. Every assertion runs through
`Surface.compile_auto` (the public route the CLI drives) or the real
`karda_main.exe`, with concrete-case evaluation through the in-tree
reference evaluator (`Eval_reference.evaluate_validator_with_data`) on
hand-built Plutus V3 `ScriptContext` Data:

- **The sidecar value changes the verdict** (the WO's core evidence):
  source `params:`minimum` … require["too little"] paid >= minimum` with
  one 150-lovelace output at the party — sidecar `minimum=100` (CBOR
  `1864`) **accepts**; the SAME source with `minimum=200` (`18c8`)
  **rejects**.
- **Left-to-right leading application**: two parameters
  (`params:`minimum`ceiling`, one require conjoining `paid >= minimum &
  kept >= ceiling`, paid=150, kept=90) — sidecar `[100; 90]` accepts;
  raising EITHER entry's value past its fixture rejects exactly that leg
  (`[200; 90]`, `[100; 156]`). The second value (90) reaches the second
  declared binder: with the first value (100) in the ceiling leg the kept
  leg would fail (`kept >= 100` on kept=90).
- **Fail-closed non-integer Data**: sidecar value `4101` (CBOR bytes)
  compiles (raw-Data channel) and the applied instance REJECTS at
  `unIData` — `Success(unit)` is asserted absent.
- **Determinism / hash-after-apply**: same program + same sidecar twice →
  byte-identical `uplc_text`, equal `build_fingerprint`, equal
  `params_digest`; a different value → BOTH hashes differ. The applied
  instance keeps exactly `ctx` (`(lam ctx_1 …`, no `minimum_` binder) and
  the value as `(con data (i 100))` — read verbatim from the artifact.
- **Audit posture**: no sidecar → artifacts present, exactly ONE
  `BE-PARAM-AUDIT` warning naming `minimum` and stating "not deployable",
  `params_mode = Params_audit`, the curried `minimum_` binder retained.
- **Additive-only**: `params: [1; 2]` still compiles as an ordinary
  binding with `script_params_info = None`; a program without a block
  records no params info.
- **Located refusals**: empty block (parser, "expected a parameter name"),
  duplicate name (KARD-E2007 at the second occurrence's own span),
  reserved `ctx`, second block, binding collision (all KARD-E2007);
  sidecar unknown name (`BE-PARAM-NAME`, `primary.filename =
  deploy-unknown.sidecar.json`, line 1), arity mismatch
  (`BE-PARAM-ARITY`), malformed JSON (`BE-PARAM-SIDECAR`, located in the
  sidecar), non-Data hex (`BE-PARAM-DATA`, located at the entry).
- **CLI (real exe, spawn-tested)**: `compile --params` exits 0 and
  publishes the applied instance; `compile` without the flag exits 0 with
  the audit warning on stderr; `eval` refuses a parameter source with
  exit 3 and names the law; a violated sidecar law exits 1 with the
  `BE-PARAM-NAME` code and the sidecar filename. The fc05 path refuses
  `--params` outright: "karda compile: --params is not accepted with
  --flagship fc05; the flagship overlay route cannot carry a deployment
  sidecar" (run this session).

Golden evidence from the manual smoke (also this session):

```
$ karda compile vest.karda --params vest.sidecar.json -o applied.uplc
stamp=[RESIDUAL-SC] ok
(program 1.1.0 (lam ctx_1 … [(lam vv_param_int_109_2193 …
  [(builtin lessThanEqualsInteger) vv_param_int_109_2193 vv_amount_108_2192])
  [(builtin unIData) (con data (i 100))]) …
$ karda compile vest.karda            # no sidecar
warning: [BE-PARAM-AUDIT] declared-unvalued script parameter(s) minimum:
  emitting the curried audit form, which is not deployable — apply all
  parameters from the deployment sidecar; the applied instance is the only
  deployable artifact
(program 1.1.0 (lam minimum_0 (lam ctx_1 …
```

## 5. Fixture pin check (before AND after — unchanged)

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— `/tmp/r4p1k-pins-before.txt` = `/tmp/r4p1k-pins-after.txt` (diff empty):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Five route exits — all 0 before AND after (`/tmp/r4p1k-routes-before.txt`
= `/tmp/r4p1k-routes-after.txt`): `cabol parse`, `pascard parse`,
`adabasic parse` (exit 0 each), `karda check`, `cardalog check` (exit 0
each) on the locked fixtures, via `DUNE_CACHE=enabled direnv exec . dune
exec <tool> -- …`.

## 6. Route sweep control

`python3 scripts/test/family/route_sweep.py --langs karda --out
/tmp/r4p1k-sweep-karda.jsonl`:

```
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
  karda     HOLD 154  IMPROVE   0  REGRESS   0
```

0 REGRESS — the additive-only law holds across the locked 154-row corpus.

## 7. Full-suite failure-set gate (--force)

`DUNE_CACHE=enabled direnv exec . dune build -j 1` exit 0 at lane HEAD;
`DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` twice (run 1
`/tmp/r4p1k-fulltest-run1.log`, run 2 `/tmp/r4p1k-fulltest-run2.log`,
post-fix; signatures extracted with
`grep -E "^Error: [A-Za-z0-9 _-]+:[0-9]+"`).

**Run 2 failure set = EXACTLY the 17 base signatures, 0 NEW deterministic**
(`/tmp/r4p1k-sigs-run2.txt`): `a4g-fc05-residual:12`;
`adabasic-installed-api:{0,1,8}`; `constant provenance:{6,7}`;
`CPS producer seams:{0,1,10,11,12,13}`; `flagship-envelope:5`;
`lsp_compile_helper:5`; `pascard-pc03-installed-api:0`;
`test_blaster_theorem_keywords:2`; `threshold-v2:15` — plus the recorded
family-driver timing class: `driver-d2:{4,36}` and `driver-d3:24`,
discriminated as follows:

- Every driver failure body is `route-timeout: r000: route exceeded
  1.000 seconds (reaped=false …)` — a 1-second wall-clock under the
  serialized full gate, the exact recorded class (R4P0 report §7: "the
  family-driver process-wait class; identities VARY under load").
- Identities VARY run to run: run 1 carried `driver-d2:{10,36}`, run 2
  `driver-d2:{4,36}` + `driver-d3:24`, isolated reruns carried
  `driver-d2:33` (an R4P0-recorded identity) and then PASS
  (`test_driver_d3.exe` 27/27 OK in isolation; d2's failing identity
  changes again). `driver-d2:36` appeared in both full gates but is
  ABSENT from both isolated reruns — contention-shaped, not
  content-shaped.
- Precedent: R4P0 proved driver-d2 fails at its BASE commit under the
  same contention (`family/r4p0-res01` report §7), and the class is on
  record from K1/XA.

**Run-1 findings and the disclosed capability flip.** Run 1 carried
`fl-w2-installed-client:{0,1,8}` — NEW, lane-introduced, and honest: the
karda installed-API compat clients
(`test/karda/clients/ox_fl_w2_api_compat_client.ml`,
`ox_fl_w2_compile_located_client.ml`) pin the EXACT public types of
`Surface.compile_auto` / `Surface.compile_without_header`, and KRD-29
adds the optional `?params_sidecar:string * string` label to both; the
`public API delta` test also checks md5 digests of the installed `.mli`
set against `test/karda/installed_api_baseline.json`, five of which the
capability extends. This is the WO's "pinned-test changes only as
disclosed capability flips" case: the API GREW, and the pins follow it —
commit `bcc694b74` (the two exact-type pins, exception contract and all
behavioral assertions unchanged) and `a8f912bdd` (the five refreshed
digests plus `source_declares_params` joining
`allowed_additive_vals` beside the `compile_located` precedent; no
removed vals, no type removals). Run 2 confirms: ZERO
`fl-w2-installed-client` hits.

Also in run 1's capture: one printed
`GENERATED-PROPERTY-FAILED property=generated-model-invalid-renderers
seed=51888 … officialIrSourceJsonCandidateCircuits expected [], got
[lookup_balance]` line from `test/property/test_generated_properties.exe`
— which records NO failing OUnit case and exits 0. Proven PRE-EXISTING:
the same suite at the dispatch base `0412c7034` (throwaway worktree
`/tmp/r4p1k-base-proof`, shared dune cache, `dune build -j 1` +
`dune exec -- test/property/test_generated_properties.exe`) reproduces
the identical line at the identical seed. Not a lane signature (it is
absent from both signature extractions).

## 8. Findings, uncertainties, disclosed limitations

1. **Untyped names only this wave; the constrType-typed variant is NOT
   sanctioned** (dossier §6.6 asked this lane to confirm the default).
   Confirmation: untyped IS the sanctioned default. The constrType-typed
   spelling is deliberately absent, and the reason is exact: the value-view
   route consumes a parameter as an integer bound (unIData); karda has no
   datum-destructuring expression over a parameter, so a constrType
   annotation would have NO consuming form — it would be
   documentation-only surface, which is precisely the posture this lane
   exists to close (KRD-19(3)'s "documentation-only contract parameters").
   The exact missing form, for the record: a parameter datum-destructuring
   expression (reading a constr-typed parameter's fields in a require
   predicate). When that lands, the typed annotation becomes a real
   fail-closed deployment check and KRD-29 can be amended.
2. **`<=` does not exist on the canonical surface** (found while writing
   the two-parameter test: `paid <= ceiling` is a parse error at the `<`).
   The ceiling leg spells its bound on the left inside a view comparison's
   existing law. No language change was made for this — recording it so
   P2 re-expression lanes do not rediscover it per cell.
3. **A parameter-block program lowers through ONE terminal require** (the
   canonical Array-IR layout law, `Typed.validate_checked_program_layout`,
   KARD-E2204) — the same law as every canonical program. Multi-leg
   policies conjoin inside the one predicate (`(a) & (b)`), which is the
   attested canonical shape (test_value_views.ml `composed_source`).
4. **eval/cost/public-profile refusals are honest posture, not gaps**: the
   teaching-fixture evaluator has no sidecar input, and the unapplied
   audit form must never be deployed or presented as establishing a
   business decision (SUB-PARAM-1). `check` compiles the audit form and
   now prints its warning — the check exit stays 0 (compile health), the
   warning is the honesty surface.
5. **`--params` on the legacy compile grammar only** (the fc05-flagship
   overlay path refuses it explicitly; the public five-artifact profile
   refuses parameter sources). The overlay is probe-only (GEN-8) and the
   public profile is the installed family contract — neither can carry a
   deployment sidecar, and both say so rather than ignoring the file.
6. **Sibling test files** (`test_fc03_residual`, `test_fc05_residual`,
   `test_k1a_serializer_core`, `test_k1b_semantic_specialization`,
   `test_karda`, `test_ox_single_route_internal`) gained only the new
   match arms for exhaustiveness (the `Params`/`Checked_params`
   constructors); no assertion changed.
7. **Host-load note**: both full gates ran serialized (`-j 1`,
   DUNE_CACHE) per the standing law; the driver-d2/d3 timing identities
   are discriminated in §7 (varying identities, 1.000 s wall-clock
   bodies, isolation reruns, R4P0 base precedent).
8. **USAGE.md / status files are controller-owned this wave** (the ACL
   is `src/karda/`, `test/karda/`, this report): the `--params SIDECAR`
   flag has no stale USAGE row to update (USAGE.md carries no karda
   compile-flag rows — verified), but the controller may want a USAGE
   line and a `lode/STATE.md` row at merge; this report is the evidence
   source.

## 9. Dispositions

N/A per the WO — this lane owns no coverage rows (the five-language
parameter spellings ship capability; corpus re-expression is R4-P2).

## REGISTER PROPOSAL

(You propose, controller applies. Number `KRD-29` — verified free at this
lane's fork: the karda register's tail is KRD-28 per
`LANGUAGE-READINESS.md` header cited by the dossier §0.5; same-stage
siblings may race, controller owns the final number. The proposal cites
SUB-PARAM-1, STYLE-GUIDE.md:2129.)

**KRD-29 — Script parameters (deployment sidecar; applied instance).**

> **KRD-29 — A karda script parameter is declared in a `params:` block
> (`params:`fee`minimum`) and valued ONLY from the deployment sidecar at
> compile time (SUB-PARAM-1: `karda compile file.karda --params
> deployment.json`); the applied instance is the only deployable
> artifact.** The block is a backtick symbol vector of names in
> declaration order — the locked surface's own name-vector idiom
> (`imports:`PlutusV3`VestingDatumV1;`); ``params:[a; b]`` is an ordinary
> binding and stays one. Declared names are LEADING entry binders: the
> compiler substitutes the sidecar's raw-Plutus-Data values before
> optimization and emits the instance whose only remaining binder is
> `ctx`; its own hash (hash-after-apply) is the deployment hash — never
> hash the curried form. A declared-but-unvalued block compiles as the
> curried AUDIT form with the `BE-PARAM-AUDIT` warning: not deployable.
> A declared name consumes as a unit-free integer bound (read through
> `unIData`; any other Data rejects fail-closed) — the parameter channel
> is DATA ONLY: it must not carry functions (CC-0238 posture) and must
> never derive identity — policy ids, key hashes, script hashes still
> arrive only from the script context (FAM-2 unchanged); identity
> literals remain unsanctioned in source AND sidecars (KRD-12). A
> constrType-typed parameter spelling is NOT sanctioned until a
> parameter-consuming expression form exists (parameter datum
> destructuring); an annotation without a consumer is documentation-only
> surface (the KRD-19(3) gap class).

DO (a deployment-parameterized threshold; `dune exec karda -- compile
claim.karda --params claim.sidecar.json`):

```karda
purpose: spending
params:`minimum
paid: tx[`outputs;`lovelace_at("aaaa…56-hex…")]
require["too little"] paid >= minimum
```

```json
{"params": [{"name": "minimum", "data": "1864"}]}
```

→ applied instance `λctx. … (unIData (con data (i 100))) …`, deployed BY
ITS OWN HASH; the same source with `"data":"18c8"` is a different
instance that rejects what the first accepts.

DON'T: inline a parameter value into source or a comment (that is the
FAM-2 placeholder-mutation failure; KRD-19(3) relocation stays the
default where a parameter would change the policy); deploy or hash the
curried audit form; spell the block `params:[a; b]` (an array-literal
binding, not the block); name a parameter `ctx` (the entry binder) or
collide it with a binding; apply out of declaration order (binder-order
law); or use a sidecar value as a policy id / key hash / script hash — a
sidecar configures what the policy checks, never what the script IS.

---

*Evidence files this session: `/tmp/r4p1k-fulltest-run{1,2}.log` (full
gate captures), `/tmp/r4p1k-sigs-run{1,2}.txt` (signature extractions),
`/tmp/r4p1k-d2-iso.log` (isolated driver rerun),
`/tmp/r4p1k-pins-{before,after}.txt`,
`/tmp/r4p1k-routes-{before,after}.txt`,
`/tmp/r4p1k-sweep-karda.jsonl`. All committed evidence is on branch
`family/r4p1k-res01` at `a8f912bdd`.*
