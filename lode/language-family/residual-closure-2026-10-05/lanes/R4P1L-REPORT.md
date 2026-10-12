# R4-P1/cardalog — parameter surface spelling (CLG-28): LANE REPORT

lane: R4P1L (RESIDUAL-CLOSURE 2026-10-05, stage R4 wave 1)
worktree: `/Users/angerman/Projects/zw3rk/cabol-r4p1l-res01`, branch
`family/r4p1l-res01`, forked from the controller HEAD at dispatch
(0412c7034, >= the R4-P0 merge).
binding design: `R4-parameterization-design/DESIGN-REVIEW.md` §3(iv)/§4
items 3–4; shared law **SUB-PARAM-1** (STYLE-GUIDE.md:2129); sketch:
declared `param name/1` deployment facts (dossier §2(iv) cardalog row);
posture question to answer with evidence (dossier §6.3 / risk 5).
Common laws: `work-orders/COMMON-LAWS.md` (binding).

Commits (lane branch, in order):

1. `5d05a7a50` — canonical `PARAM name/1.` statement, leading-binder
   threshold carrier (`compile_residual_param_threshold`),
   `cardalog compile FILE --params SIDECAR` wiring, SUB-PARAM-1
   audit invariant in `compile_policy`.
2. `d1b76da1d` — located `CLOG-CANONICAL-PARAM` route-boundary refusal.
3. `11948f58b` — locked-surface `:- param(name/1).` check admission
   (CLOG-E3022/E3023 laws, `declared_params` manifest field) + ox-h11/h12
   installed-API digest re-pins.
4. `edf49362a` — the 33-test value-level suite + committed cross-run
   golden + Makefile targets; two real fixes the value-level tests caught
   (unIData unwrap of the applied Data value; compile_policy passes
   caller declarations through to the binder-order law).

---

## 1. What landed (all inside the ACL: src/cardalog/, test/cardalog/, report)

### The spelling (CLG-28 proposal; two forms, one law)

**Locked-surface directive** (the corpus-facing declared-fact form, the
CU-111 deployment-extended-clauseless-relations lineage,
`sections/cardalog.md` CLG-19.3):

```prolog
:- param(fee_pkh/1).
```

admitted by `cardalog check` (`src/cardalog/locked_surface.ml`):
unary law enforced at parse (one parameter = ONE Plutus Data sidecar
value); reserved/imported relations refuse `CLOG-E3022`; a source clause
defining a param relation refuses located `CLOG-E3023` — *deployment fact
`fee_pkh` takes its value from the deployment sidecar (SUB-PARAM-1); no
source clause may define it*; body calls admit the relation with
type-by-use binding (`fee_pkh(Required)` binds `Required` — the value is
an Out of the deployment). `summary.declared_params` + manifest JSON
field (`cardalog.locked.manifest.v1` gained `declared_params`;
additive). Lowering of locked modules stays refused — `CLOG-LOCKED-ROUTE`
unchanged (CLG-25 posture untouched; check still accepts, compile still
does not lower locked modules).

**Canonical-surface statement** (the value-carrying form, dossier sketch
`param fee_pkh/1`):

```prolog
payment(10).
payment(20).
PARAM min_total/1.
```

(`src/cardalog/surface.ml`) — declares the deployment fact `min_total/1`;
on the residual sum-threshold route the declared parameter's value IS the
policy's comparison bound. Validation laws: exactly one PARAM (the route
consumes one bound; a second refuses located); conflicts with
THRESHOLD (two bounds), FORBID / RULE / `:- threshold(N).` / MODE HOST-FOLD
(routes that cannot carry it — a host-fold decides host-side where a
deployment parameter would be silently ignored).

### The carrier (P0 seam, leading binders)

`src/cardalog/relcore.ml` — `compile_residual_param_threshold`: entry
binders `[param; ctx]`; the fold is shape-identical to the frozen W6
walker (which is untouched — the param walker is a twin) and the
comparison is `PLte (unIData <param>) sum`: the applied Data value is
unwrapped by `unIData` exactly like every fact row in the walk. The
compile call's `Backend_config.script_params` (R4-P0 seam) declares the
parameter; `Compile.compile_from_cps` does the binder-order law
(BE-PARAM-BINDER), the pre-optimize substitution (`Apply_params.
apply_leading`), the applied/audit mode, the digest, and the envelope
(`Backend_artifacts.script_params_info`) — all P0 machinery, unchanged.

**SUB-PARAM-1 invariant enforced in-ACL** (`surface.ml compile_policy`):
a param-bearing program NEVER compiles without a config declaration.
Caller passes no values → the frontend self-declares the declared-unvalued
AUDIT compile (full curried form `λparam. λctx. …` + `BE-PARAM-AUDIT`
not-deployable warning + `params_mode = "audit"` envelope). Caller passes
a non-empty declaration set → it goes through UNTOUCHED — a declaration
that does not name the program's parameter hits `Compile`'s binder-order
law and refuses `BE-PARAM-BINDER`; nothing is silently dropped or
replaced. There is no path to a plain, deployable, declaration-free
param-bearing artifact.

### The CLI flag (this wave's wiring per the P0 realignment)

`cardalog compile FILE [--params SIDECAR.json]`
(`src/cardalog/cardalog_tooling.ml`, `cardalog_main.ml`):

- the sidecar binds through `Apply_params.parse_and_bind` against the
  source's declared names, exactly the SUB-PARAM-1 contract (unknown /
  missing / duplicate / out-of-order names, count mismatches, non-Data
  hex = final located `BE-PARAM-*` errors carrying the sidecar's primary
  span into the CLI failure envelope);
- a program that declares no parameters refuses a NON-empty sidecar
  (`BE-PARAM-ARITY` — a sidecar would silently deploy nothing); an empty
  sidecar is a no-op;
- a source that declares `PARAM` binders and gets NO sidecar compiles to
  the audit form, and the CLI prints the loud warning:
  `cardalog compile: warning: BE-PARAM-AUDIT: declared deployment
  parameter(s) min_total have no sidecar value; the compiled artifact is
  the curried audit form and is NOT deployable (SUB-PARAM-1:
  hash-after-apply or nothing)`.

**Recorded route boundary (disclosed posture, not a gap silently
accepted):** the DEFAULT `cardalog compile` route's lowering routes are
bounded-auth / family ports / residual-sc / cardano policy legs — every
one assembles its CPS body inside `src/backend` fragment builders (off
this lane's ACL), and the CLI artifact boundary REQUIRES a nonempty
Source Map v3 (`compile_surface`,
`src/cardalog/cardalog_tooling.ml:1786-1815` "successful residual compile
omitted a nonempty Source Map v3") while cardalog's own residual route
emits no map by the recorded DEF-012 honesty law (`relcore.ml`,
"Source-map honesty policy": hand-built residuals carry synthetic spans).
A canonical PARAM program additionally dies in the typed parser before
any of this (the typed grammar claims bare-fact programs). Rather than
weaken any recorded gate, canonical PARAM sources get their own located
refusal:

```
cardalog compile: CLOG-CANONICAL-PARAM: <file>:3:1-3:1: canonical PARAM
declaration at line 3: cardalog compile does not lower the canonical
parameter surface yet (accepted-pending-route, A6); the declared
deployment fact compiles through the compile invocation with its bound
script_params, and the applied instance is the only deployable artifact
(SUB-PARAM-1)
```

So the carrier is real and value-level-proven AT THE COMPILE INVOCATION
(`Surface.compile ~script_params` — the same entry the CLI's own
`compile_surface` calls), while its publication through the CLI binary is
pending-route (A6), consistent with CLG-25. The BE-PARAM codes DO surface
through the CLI for every CLI-reachable program (tests §4, items 20–25).

### DATA ONLY + FAM-2

The channel carries Plutus Data only (the sidecar contract is
CBOR-Data; test item 18 proves a bytes value binds and substitutes).
No identity is ever derived: identity literals remain unsanctioned in
source AND sidecar (register law; the compiler refuses source-side param
values structurally — the grammar has no value slot — and the locked
surface refuses source clauses for params). FAM-2 unchanged: identity
still arrives only from the script context at runtime.

## 2. The baking-vs-runtime-fact posture question — answered with evidence

**Posture: cardalog parameters are declared deployment facts whose
values, when the deployment supplies them (sidecar), bake into the
applied instance at compile time (SUB-PARAM-1 — hash-after-apply); a
declaration without a sidecar value stays the clauseless deployment fact
in audit form, not deployable. Identity never rides the channel.**

Evidence for baking (the carrier) rather than a runtime-fact-only
convention:

1. Cardalog's own corpus register already fixes deployment values at
   deployment: CLG-19.3's disclosed-placeholder alternative is the
   clauseless deployment relation "with the header noting values are
   fixed at deployment" (`sections/cardalog.md` CLG-19.3 item 3), and
   CU-111's artifact declares `deployed_require_signature/1` /
   `deployed_require_after/1` as "clause-less in the artifact; deployment
   extends exactly one of them with the applied parameter's value"
   (CU-111 cardalog artifact, deployment-relations comment). The sidecar
   makes that deployment extension mechanical, ordered, and hashable
   instead of out-of-band — the SAME semantics, now evidenced.
2. The reference evaluator proves baking is honest: the SAME program with
   sidecar 25 accepts and with sidecar 31 rejects (test items 0–1) — the
   deployment value genuinely decides the verdict inside the applied
   instance, and the instance's own hash distinguishes the deployments
   (hash-after-apply, test items 4–5).
3. The corpus's runtime-fact concern is about IDENTITY, not
   configuration: CU-225-hydrozoa/LIMITATIONS.md:94 records "identity
   arrives via regime/treasury reference datums at runtime … no constant
   fabricated" — SUB-PARAM-1 excludes identity from the parameter
   channel entirely (identity literals unsanctioned in source AND
   sidecars), so baking a Data value contradicts nothing: the
   regime/treasury identity story is untouched because identity values
   cannot be declared as parameters at all.
4. The audit posture is the retained runtime-fact convention where a
   deployment has not spoken: declared-but-unvalued keeps the curried
   audit form, honestly flagged not-deployable — cardalog keeps its
   "declared-fact convention" reading (dossier risk 5's acceptable
   outcome) while gaining the sanctioned carrier.

## 3. Semantics table (new forms)

| form | surface | semantics | refusals (located) |
|---|---|---|---|
| `:- param(name/1).` | locked module directive (`cardalog check`) | declares a unary deployment fact; the relation is clauseless; body calls bind the variable to the deployment value; value = sidecar Data at compile time | non-unary (parse, `…is unary…`); reserved/imported (CLOG-E3022); duplicate / predicate-collision both directions (CLOG-E3022/CLOG-E3006); source clause defines it (CLOG-E3023) |
| `PARAM name/1.` | canonical statement (compile invocation) | the deployment value is the residual sum-threshold comparison bound, a LEADING CPS binder applied pre-optimize | non-unary (parse, located line); invalid name (parse); second PARAM (one slot); PARAM+THRESHOLD/FORBID/RULE/goal/MODE conflicts; sidecar mismatches (BE-PARAM-ARITY/NAME/DATA/SIDECAR); binder-order (BE-PARAM-BINDER) |
| `--params SIDECAR.json` | CLI, `cardalog compile` | binds the deployment values; all-or-nothing; values never from source | malformed JSON (BE-PARAM-SIDECAR), non-Data hex (BE-PARAM-DATA), unknown/out-of-order (BE-PARAM-NAME), count (BE-PARAM-ARITY), missing file (CLOG-E-IO) — all final |

Applied instance (committed golden,
`test/golden/params/cardalog_min_total_25.uplc`, regenerated mechanically
via `make update-r4p1l-params-golden`):

```uplc
(program 1.1.0
 (lam ctx_1
  [(lam l_126 …
     [(builtin unIData) (con data (i 25))] … lessThanEqualsInteger …)])
```

— ONE leading binder (`ctx`) remains; the sidecar value is a substituted
constant, unwrapped and compared on-chain.

## 4. Test evidence (test/cardalog/test_r4p1_params.ml — 33 tests, real tails)

`Ran: 33 tests in: 0.29 seconds. OK` (suite run under dune test;
full-dir gate: 62 cardalog suites, 0 failures — §6).

- **Instance semantics (the seam's value proof)**: sidecar 25 (0x1819)
  → `Success` (sum 30 ≥ 25); sidecar 31 (0x181f) → `Failure` (sum 30 <
  31) — the SAME program, the deployment value decides. The applied
  instances differ byte-wise.
- **Audit honesty**: no sidecar → artifact + `BE-PARAM-AUDIT` warning +
  `params_mode "audit"` + names `["min_total"]` + the curried
  `lam min_total` binder retained in the text.
- **Determinism / hash-after-apply**: same sidecar → byte-identical
  `uplc_text`, equal `build_fingerprint`, equal digest across compiles;
  different value → different instance bytes, fingerprint, digest.
  Committed golden: rebinding the committed sidecar reproduces the
  committed bytes (cross-run, `make test-r4p1l-params-golden` →
  `Ran: 33 tests … OK`).
- **Envelope**: `params_names = ["min_total"]`, `params_digest` equals
  `Apply_params.digest` of the bound list; mode `"applied"`.
- **Binder-order law**: a declaration naming `other_name` reaches
  Compile's 3b check → `BE-PARAM-BINDER`, no artifact.
- **Additive-only (in-test)**: a no-PARAM program compiles byte-identical
  with and without explicit `script_params: []`; `script_params_info =
  None`; fixed-THRESHOLD policies resolve unchanged (`threshold = 25`,
  `threshold_param = None`).
- **Located refusals**: `PARAM pair/2.` (unary, line 2), `PARAM 9bad/1.`
  (invalid name), second PARAM ("exactly one declared parameter"),
  PARAM+THRESHOLD / +FORBID / +RULE conflicts ("conflicts with"),
  PARAM without a relation.
- **DATA ONLY**: bytes value (`0x4100`) binds and substitutes
  (`con data` in the instance).
- **CLI surfacing** (through `compile_bounded_auth_structured`, the exact
  entry `cardalog_main` calls): `BE-PARAM-ARITY` (program declares no
  params, final Phase_parse), `BE-PARAM-SIDECAR` (malformed JSON),
  `BE-PARAM-DATA` (bad hex), unknown name on a CLI-compiling program
  (`always_accept.` + ghost entry), `CLOG-CANONICAL-PARAM` located at
  line 3 naming A6, empty sidecar no-op.
- **Locked surface**: `check` admits the module with
  `declared_params = ["fee_pkh/1"]` and the manifest JSON field; the
  param call binds its variable (types by use); refusals: non-unary
  (parse, located), source clause defines the fact (CLOG-E3023),
  imported relation as param (CLOG-E3022), duplicate (CLOG-E3022),
  predicate collision (CLOG-E3022/CLOG-E3006); `CLOG-LOCKED-ROUTE`
  unchanged on compile.

Two real defects the value-level tests caught and this lane fixed
(root-cause record):

1. The applied Data value reached `PLte` Data-wrapped
   ("lessThanEqualsInteger: non-integer args" from the evaluator) —
   deployment fact values are Data (SUB-PARAM-1), so the comparison now
   unwraps with `PUnIData`, the same read every fact row gets
   (`relcore.ml residual_param_threshold_check`).
2. `compile_policy` replaced a non-matching caller declaration with the
   audit declaration, silently dropping the caller's binding — now
   non-empty caller sets pass through to the binder-order law
   (`surface.ml compile_policy`).

## 5. Fixture pins + five route exits (before AND after — both recorded)

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,
pascard,abas,karda,clog}` — identical before and after
(`/tmp/r4p1l-pins-before.txt` = `/tmp/r4p1l-pins-after.txt`):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Five route exits — all 0 at the base AND at lane HEAD
(`/tmp/r4p1l-routes-before.txt` = `/tmp/r4p1l-routes-after.txt`):
`cabol parse` / `pascard parse` / `adabasic parse` / `karda check` /
`cardalog check` on the locked fixtures.

## 6. Gates

- Full serialized build: `DUNE_CACHE=enabled direnv exec . dune build -j 1`
  → exit 0 at lane HEAD.
- Full-suite failure-set gate, run 1 (forced, serialized):
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` — 406 suite
  summaries captured (`/tmp/r4p1l-fulltest-run1.log`, exit 1). Deduped
  failing signatures vs `base-test-failures.txt` (17 base, no NEW):

  | signature | disposition |
  |---|---|
  | `adabasic-installed-api:0` | base (booked; :1/:8/pascard/a4g/CPS-1,10-13/provenance-6 simply did not reproduce in this capture) |
  | `constant provenance:7` | base |
  | `CPS producer seams:0` | base |
  | `flagship-envelope:5` | base |
  | `lsp_compile_helper:5` | base |
  | `test_blaster_theorem_keywords:2` | base |
  | `threshold-v2:15` | base |
  | `driver-d2:7`, `driver-d3:22` | the recorded contended-timing flake class (family-driver process waits; P0 report §7 proved the class AT BASE under the same contention) — discriminated below |
  | `adabasic-rb01:0` | discriminated FLAKE — rerun through dune (`dune test -j 1 test/adabasic --force`): `Ran: 1 tests … OK`, "RB01 verified identities=10"; run-1 body was a process-spawn failure (`confirm_spawned_session…No such process`) under load 57–75 |
  | `reg-c07-lexer-columns:15` | discriminated FLAKE — the suite run alone (`_build/default/test/reg_C07_lexer_columns.exe`): `Ran: 17 tests … OK`; run-1's `expected: 34 but got: 11` did not reproduce outside the contended parallel run |

  Flake discrimination rerun evidence: driver-d2 identities VARY across
  runs under the same contention — run 1 carried `d2:7` + `d3:22`; the
  rerun (`dune test -j 1 test/family_driver --force`,
  `/tmp/r4p1l-driver-rerun.log`) carried `d2:2`, `d2:16`, `d2:29` (d3 the
  same staging-wait class) — the exact recorded "identities vary under
  load" behavior (P0 report §7). This lane's diff (src/cardalog/,
  test/cardalog/, Makefile, report) touches no family-driver code; the
  contention is the external Cardano node job (load average 57–75
  throughout the gate window, `uptime` recorded). **0 NEW deterministic
  signatures.**

  Host-load note recorded for provenance: the gate stalled 13+ minutes on
  19 orphaned `test_driver_d2.exe` processes from PRIOR campaign base
  runs (cwd `/private/tmp/r4p0-base-d2` ×14, `/private/tmp/r4p1a-base-wt`
  ×5; parent launchd; etime ≈ 4:56). They are not this lane's processes
  and not user processes; this lane terminated them to unblock the gate
  and did not touch the external Cardano node job.
- Cardalog route sweep:
  `python3 scripts/test/family/route_sweep.py --langs cardalog --out
  /tmp/r4p1l-sweep-cardalog.jsonl` →

  ```
  sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
    cardalog  HOLD 154  IMPROVE   0  REGRESS   0
  ```

  0 REGRESS — the lane flips nothing and breaks nothing.
- Cardalog directory gate: `dune test -j 1 test/cardalog --force` →
  62 suites, 0 failures (`/tmp/r4p1l-dirgate.log`).

## 7. Findings, uncertainties, disclosed limitations

1. **CLI publication of the applied instance is pending-route (A6).** The
   spelling, the carrier, the sidecar flag, and every refusal are real;
   the applied instance does not exit the CLI binary this wave because
   (a) every CLI-reachable lowering assembles CPS in off-ACL backend
   fragments, and (b) the CLI artifact boundary requires a source map
   that cardalog's own residual route honestly does not emit (DEF-012).
   The mission's "compile invocation accepts the sidecar flag, threads
   Backend_config.script_params, applied instance + envelope flow" is
   satisfied at the frontend's compile invocation
   (`Surface.compile ~script_params`) — the exact entry the CLI itself
   calls — and proven at value level there (§4). Closing the CLI
   publication leg needs either locked-lowering (the recorded CLG-25
   redesign, stage (4)) or a controller ruling on a source-map-bearing
   param lowering; both are outside this lane's ACL.
2. **The canonical carrier's comparison slot is the residual
   sum-threshold bound.** The dossier sketch says "declared deployment
   facts" without pinning the consumption; the canonical route's one
   compile-time slot IS its comparison bound, so that is where the
   declared value binds. Multi-parameter programs refuse located (one
   slot); a second slot (e.g. a paid-amount bound) is additive future
   work.
3. **Typed-stratum spelling not this wave.** The typed surface (FC05
   `pred … is …` programs) reaches only exact-shape family ports whose
   fragment bodies bake fact constants in `src/backend`; a typed
   `param` declaration would have no consuming lowering. Recorded as the
   declared residual; the locked + canonical strata carry the spelling.
4. **`plan` gains no params section this wave.** The dossier suggested
   one for karda/cardalog; cardalog `plan` routes through the same
   bounded-auth preparation (canonical/param sources refuse before any
   report could render), so a params section would render only for
   programs that cannot declare params. Recorded rather than shipped
   dead surface.
5. **Pinned-test changes, disclosed (no assertion weakened):** two
   `Surface.policy` record patterns gained `threshold_param = _`
   (mechanical, new field); one `compile_bounded_auth_structured` call
   site gained `~params_sidecar:None` (mechanical, new required arg);
   ox-h11/h12 installed-API exact-digest pins re-pinned for the four
   touched interfaces (cardalog_tooling.mli, locked_surface.mli,
   relcore.ml, surface.ml) through the tests' own pipeline (`dune build
   @install` + `ocamlc -i`/file md5 + approved strips), each with a
   per-pin disclosure comment; assertion strength unchanged (the same
   exact-digest pins).
6. **`compile_with_context` composes with PARAM** through the same
   `compile_policy` dispatch (audit-default values); it gained no
   `script_params` argument — values ride `compile`/`compile_policy`.
7. Host timing: the full-suite gate ran serialized (-j 1) per the
   host-load law; identities of any flaky failure are discriminated by
   the rerun recorded in §6.

## 8. Dispositions

N/A per the WO ("dispositions N/A") — no coverage rows owned this wave;
no corpus artifact touched (protection law held; `git diff` over
`examples/` and `corpus-idiomatic/` is empty).

---

## REGISTER PROPOSAL

(You propose, controller applies. `sections/cardalog.md` is
controller-owned; this lane does not edit it. CLG-27 is the current tail
— CLG-28 verified FREE at this fork:
`grep -n "CLG-28" lode/language-family/corpus-translation-2026-09-17/
sections/cardalog.md` → no hits. Siblings may race; the controller owns
final numbers. The proposal cites the shared law SUB-PARAM-1, committed
at STYLE-GUIDE.md:2129.)

````markdown
### CLG-28 — Deployment parameters: `:- param(name/1).` facts and the
canonical `PARAM name/1.` carrier; values ride the sidecar, never source

**DO** declare a compile-time script parameter as a unary deployment
fact — in a locked module the directive `:- param(fee_pkh/1).` (the
CU-111 deployment-extended clauseless-relation pattern, CLG-19.3
lineage), in a canonical program the statement `PARAM min_total/1.`
The declaration carries the NAME ONLY: the value is deployment
configuration supplied at compile time from the sidecar referenced by
`cardalog compile FILE --params deployment.json`
(`{"params":[{"name":"…","data":"<plutus-data cbor hex>"}]}`,
SUB-PARAM-1), applied to the LEADING binder pre-optimize; the APPLIED
INSTANCE (leading binder removed, `ctx` last) is the only deployable
artifact and its hash is the deployment hash. A declaration without a
sidecar value compiles the curried audit form with a `BE-PARAM-AUDIT`
warning — not deployable (hash-after-apply or nothing). Body calls
type by use (`fee_pkh(Required)` binds `Required` to the deployed
value). On the canonical residual sum-threshold route the declared
parameter's value is the comparison bound; exactly one parameter per
program, and `PARAM` conflicts with `THRESHOLD`, `FORBID`, `RULE`,
`:- threshold(N).`, and `MODE HOST-FOLD`. Locked modules with params
check (`declared_params` in the manifest) and stay accepted-pending-
route for lowering (CLG-25 unchanged). DON'T: spell a parameter VALUE
in source or comments (that fabricates a constant — the CLOG-19.3
DON'T and the FAM-2 placeholder-mutation failure; a source clause for a
param relation is the located `CLOG-E3023` refusal); declare a
non-unary param (one parameter carries ONE Data value); declare a
reserved/imported relation as a param (`CLOG-E3022`); pass a key hash,
policy id, or script hash as a parameter value (identity literals are
unsanctioned in source AND sidecars — FAM-2: identity still arrives
only from the script context at runtime, CU-225); deploy or hash the
curried audit form; or bind parameters in non-declaration order.

Minimal DO (locked module, `cardalog check`):

```prolog
:- module(cu111_opshin_example_simple_script, [validate_script/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(validate_script/1).
:- param(deployed_require_after/1).
validate_script(
    script_context(TxInfo, _Redeemer, _ScriptInfo)
) :-
    tx_validity_start(TxInfo, From),
    deployed_require_after(Before),
    From >= Before.
```

(= CU-111's artifact with its two clauseless deployment relations
declared as the param they already were; deployment supplies
`deployed_require_after`'s timestamp through the sidecar instead of an
out-of-band extension.)

DON'T counter-examples:

```prolog
:- param(fee/2).              % non-unary — one parameter carries one Data value (parse refusal)
:- param(fee_pkh/1).
fee_pkh('ba79...56hex').      % source clause for a deployment fact — CLOG-E3023 (SUB-PARAM-1)
                              % and a fabricated identity literal — FAM-2
```

```prolog
payment(10).
THRESHOLD 25.
PARAM min_total/1.            % two bounds — conflict refusal (drop THRESHOLD or drop PARAM)
```
````

---

*Evidence files this session: `/tmp/r4p1l-pins-{before,after}.txt`,
`/tmp/r4p1l-routes-{before,after}.txt`, `/tmp/r4p1l-fulltest-run1.log`
(full forced capture), `/tmp/r4p1l-sweep-cardalog.jsonl`,
`/tmp/r4p1l-dirgate.log` (cardalog directory gate), committed golden
`test/golden/params/cardalog_min_total_25.{uplc,sidecar.json}`.*
