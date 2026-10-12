# R4-P0 — parameterization substrate core: LANE REPORT

lane: R4-P0 (controller-substrate lane, RESIDUAL-CLOSURE 2026-10-05)
worktree: `/Users/angerman/Projects/zw3rk/cabol-r4p0-res01`, branch
`family/r4p0-res01`, base `d5562b9ba` (dispatch HEAD), lane HEAD
`f8fd322bf49b4af4ac546511e7ff319ee6525cfd`.
binding design: `lode/language-family/residual-closure-2026-10-05/R4-parameterization-design/DESIGN-REVIEW.md`
(§4 recommendation: option **i-a**, compile-time parameter application from
a deployment sidecar; §4 P0 checklist is this report's backbone).

---

## 1. What landed (one commit, `f8fd322bf`)

Pure substrate — no frontend package touched, no CLI change (per the
recorded realignment: the standalone apply-over-saved-`.uplc` verb is a
dossier §4 item 5 NON-GOAL — no UPLC reader in-tree; CLI flag exposure
lands with R4-P1's spellings):

- **`Backend_config.script_params : script_param list`**
  (`src/backend/backend_config.ml{i}`) — the ordered declaration:
  `{ sp_name : string; sp_data : Cabol_uplc.Uplc_ast.data option }`.
  `Some d` = applied value; `None` = declared-unvalued (audit). `[]` =
  plain compile, byte-identical to pre-R4-P0 routes.
- **NEW `src/backend/apply_params.ml{i}`** — the substitution pass and the
  sidecar contract: `parse_sidecar` (strict JSON + CBOR-hex values through
  `Cabol_kernel.Plutus_data_cbor.decode_hex`, fail-closed), `bind`
  (name-exact match against a declaration), `canonical_rendering` /
  `digest` (sha256 via `Cabol_common.Sha256`), `check_declared_binders`
  (binder-order law), `apply_leading` (leading-binder substitution).
- **`Compile.compile_from_cps`** (`src/backend/compile.ml` steps 3b/3c/6b
  + artifact stamp):
  - 3b binder-order law — declared names must equal the LEADING entries of
    `program.params` (`src/cps/optimize.ml:847-863` rebuilds
    `{ prog with body }`, so the pre-optimize check list is exact); any
    mismatch is a hard located `BE-PARAM-BINDER` error.
  - 3c audit honesty — a declared-unvalued parameter keeps the FULL
    curried form plus one `BE-PARAM-AUDIT` warning naming the unvalued
    parameters; the warning states the artifact is not deployable.
  - 6b application — all-valued declarations substitute the leading
    binders with `Constant (Data d)` **post-codegen, pre-UPLC-optimize**
    (design review §3: "runs before UPLC optimize so constant folding
    treats params as constants"), so the structural pre/post validators
    and the optimizer see exactly the DEPLOYED term. The applied instance
    is the only deployable artifact; arity defence (`BE-PARAM-ARITY`) at
    the seam.
- **`Backend_artifacts.t`** gains `script_params_info : params_info
  option` — `{ params_digest; params_names; params_mode }` with
  `params_mode = Params_applied | Params_audit` (`string_of_params_mode`
  → `"applied"`/`"audit"`). Present iff parameters were declared; additive
  JSON-envelope wiring is R4-P1's. `Mock.success_artifacts` stamps `None`.
- Substitution is capture-safe by construction: values are CLOSED
  constants (`Constant (Data _)`), so plain structural descent cannot
  capture; descent additionally stops at a lambda rebinding the same name
  (unreachable with per-binder fresh uniques, kept as the principled
  bound) — `src/backend/apply_params.ml` (`subst_constant`).

### Sidecar contract (dossier §4 item 2, verbatim shape)

`{"params": [ {"name": "fee", "data": "182a"}, ... ]}` — one file per
deployment; order = declaration order; names must match the artifact's
declared list exactly; unknown / missing / duplicate / out-of-order names
and count mismatches are hard errors; `data` is Plutus-Data CBOR hex
(optional `0x`, whitespace inside hex tolerated — decode is fail-closed
with byte-offset errors); the file is referenced by CLI flag, never
inlined into source (the flag itself is R4-P1's, per the realignment).
Strict shape: unknown keys (top level or per entry) are refused.

Diagnostic codes (all `origin: Backend`, message names the parameter and
index; sidecar diagnostics carry `primary` into the sidecar file — line
1-based, column 0-based):

| code | severity | form |
|---|---|---|
| `BE-PARAM-BINDER` | error | declared name ≠ leading entry binder (names index, expected, found; or "no matching entry binder") |
| `BE-PARAM-ARITY` | error | sidecar count ≠ declared count; defence-in-depth at the application seam |
| `BE-PARAM-NAME` | error | sidecar name unknown or out of declaration order (located at the entry) |
| `BE-PARAM-DATA` | error | value not decodable as Plutus Data CBOR (located at the entry, decoder's byte-offset message) |
| `BE-PARAM-SIDECAR` | error | malformed JSON / shape violation (parser position when reported) |
| `BE-PARAM-AUDIT` | warning | declared-unvalued parameters: curried audit form emitted, NOT deployable |

### FAM-2 wall (dossier §4 item 3)

The channel carries VALUES only. Nothing in the substrate derives any
identity from a parameter: no hash-of-parameter becomes an address,
policy id, or key; identity still arrives only from the script context at
runtime. Values enter exclusively through `Backend_config` (in P1: from
the CLI-referenced sidecar file), never through source text. The
`params_digest` in the envelope pins WHICH values were applied; the
deployment hash is the applied instance's own `build_fingerprint`
(hash-after-apply) — the doc comments state both laws.

## 2. DEVIATION from the dossier's carrier record — disclosed

The dossier §4 item 1 says "extend `Backend_input.t` with an ordered
`script_params`". **I did not; the fields ride `Backend_config.t` instead
(same `compile_from_cps : config -> input -> outcome` invocation, same
semantics).** Grounds, verified this session:

- `Backend_input.t` is constructed as a FULL RECORD LITERAL at 14 sites
  outside this lane's ACL (`grep -rn "Backend_input.program = " src/`):
  `src/pascard/{output_datum,value_predicates,validity_upper,gov_boundary,reward_cred}.ml`,
  `src/karda/{value_view,fc03_live_core,array_live_impl,locked_surface,fc05_live_core,fc01_live_core}.ml`,
  `src/cardalog/{constr_redeemer_head,fc06_dispatch_family,fc05_dispatch_family}.ml`,
  plus `test/test_v3_preamble.ml`. Adding a required record field would
  force edits in five frontend packages the WO forbids ("NO frontend
  packages") and would break the dossier's OWN P0 row ("No FE changes
  yet").
- `Backend_config.t` and `Backend_artifacts.t` are constructed everywhere
  via `Backend_config.default ()` + record-copy syntax (checked: no full
  literal of either record exists outside `src/backend/`), so both
  extensions are genuinely additive — the whole tree builds and every
  existing route is byte-stable (gates below).
- COMMON-LAWS: "Where they conflict, your work order governs scope" — the
  WO's mission bullet 1 states the seam (sidecar → leading-binder
  substitution pre-optimize) without naming the record; the WO's ACL is
  scope. Every other element of dossier §4 item 1 is implemented as
  written. The R4-P1 FE lanes should read the declaration from
  `Backend_config.script_params` exactly where the dossier expected
  `Backend_input`.

## 3. Dossier §4 P0 checklist, item by item

| dossier §4 P0 row | status | evidence |
|---|---|---|
| "Backend_input param fields" | **deviation disclosed above** — same fields on `Backend_config.t` (`script_params : script_param list`, ordered declaration + `Data option` values / explicit declared-unvalued audit mode) | §2; `src/backend/backend_config.mli` |
| "substitution pass" | done — NEW `Apply_params.apply_leading`, runs post-codegen pre-UPLC-optimize inside `Compile.compile_from_cps` (step 6b) | §1; golden UPLC shows `(con data (i 42))` substituted with the `fee` binder gone, `ctx` leading |
| "instance + audit-mode artifacts" | done — all-valued → applied instance; any-unvalued → full curried form + `BE-PARAM-AUDIT` warning; no partial application | test `declared-unvalued keeps the curried audit form with a warning` |
| "envelope param digest" | done — `script_params_info : { params_digest; params_names; params_mode }` next to `build_fingerprint`; digest = sha256 hex over the encoding-independent canonical rendering (so identical values digest identically regardless of sidecar whitespace/hex case/`0x`) | test `digest canonicalization is spelling-independent and pinned` (`182A` ≡ `0x18 2a` ≡ pinned `4bca4ed0…`) |
| "determinism + binder-order laws written into the WO" | laws implemented and doc-commented in `apply_params.mli`, `backend_config.mli`, `Compile` steps 3b/3c/6b (WO text itself is controller-owned) | §1 |
| "value-level tests" | done — 19 OUnit tests through the real pipeline incl. accept/reject semantics via the in-tree reference evaluator | §4 |
| "additive-only proof (locked fixtures byte-identical; full sweep HOLD)" | done | §5–§6 |
| "No FE changes yet" | held — `git diff d5562b9ba..HEAD -- src/pascard src/adabasic src/karda src/cardalog src/cabol.ml src/cabol src/cli_args.ml src/cli_support.ml src/batch_compile.ml src/lsp` is empty | §5 |

Sidecar contract (§4 item 2): implemented verbatim (shape, order law,
exact-name law, hard located errors, CLI-flag-not-inlined principle; flag
wiring itself deferred to R4-P1 per the recorded realignment).
Out-of-scope items (§4 item 5) untouched: no standalone apply verb, no
function-typed parameters, no reference-input config, no re-expression.

## 4. Value-level test evidence (real tails)

`test/backend/test_apply_params.ml` — 19 tests, all green
(`Ran: 19 tests … OK`); registered in `test/backend/dune` with the golden
files as dune deps. Programs are hand-built CPS through `Cps_builder`
(`FEE-GUARD` = `λfee. λctx. if UnIData(fee) == 42 then halt unit else
error "fee mismatch"`; `TWO-PARAM` = `λfee. λowner. λctx. halt owner`;
`VALUE-FLOW` = `λfee. λctx. halt fee`) compiled with the real
`Compile.compile_from_cps` (CPS optimize → WF → codegen → apply →
structural pre → UPLC optimize → structural post → print → artifacts):

- **Instance semantics**: instance(fee=42) ACCEPTS through
  `Eval_reference.evaluate_validator`; instance(fee=43) REJECTS.
  `VALUE-FLOW` with fee=`I 7` evaluates to `Success (VConst (Data (I 7)))`
  — the sidecar value IS the evaluated instance value.
- **Binder order**: `TWO-PARAM` applied `[I 42; I 7]` evaluates to
  `I 7` (owner, the SECOND param, got the SECOND value) — left-to-right
  leading application proven at the value level.
- **Determinism goldens (committed)**:
  `test/golden/params/fee_guard_applied.uplc` (289 bytes) +
  `fee_guard_42.sidecar.json`. Same program + same sidecar → byte-
  identical `uplc_text`, equal `build_fingerprint`, equal
  `params_digest` across runs; different value (43) → DIFFERENT
  `build_fingerprint` and `params_digest` (hash-after-apply
  distinguishes instances). The golden is the applied instance:

  ```
  (program 1.1.0
  (lam ctx_1
    [(lam u_5 ...) [(builtin unIData) (con data (i 42))]]))
  ```

  — one binder (`ctx`) remains, the sidecar value is a constant.
  Regenerate mechanically: `make update-r4p0-params-golden` /
  `make test-r4p0-params-golden` (never hand-edited).
- **Envelope contents**: `params_mode = Params_applied`, `params_names =
  ["fee"]`, `params_digest` = pinned sha256
  `4bca4ed0e35df50c89eecd7771469d6e3c3e1f7f0593a6e17e7ce8883c2fea0c`
  (independently reproduced with `printf '%s' '{"params":[{"name":"fee","data":"i(42)"}]}' | shasum -a 256`); audit mode records
  `Params_audit` + the declared-only digest
  `566dc5c9368ff60f3bb1c94453e5224ee156e72452e485a64ca4af6298e24caa`.
- **Located refusals**: wrong declared name (names `wrong` vs `fee`),
  more declared params than binders ("no matching entry binder"),
  `apply_leading` over a binder-less term, sidecar unknown name (located
  at its sidecar line), out-of-order names, count mismatch
  (`BE-PARAM-ARITY`), non-Data hex (`BE-PARAM-DATA`, located), malformed
  JSON (`BE-PARAM-SIDECAR`, located), unknown entry keys fail closed.
- **Additive-only in-test**: default config vs explicit `script_params =
  []` produce identical `uplc_text` and `script_params_info = None`.

## 5. Fixture pins + five route exits (unchanged, before AND after)

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}` — identical before and after
(`/tmp/r4p0-pins-before.txt` = `/tmp/r4p0-pins-after.txt`; `git diff` on
the fixture dir is empty — the pins are lane-protected and untouched):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Five route exits — all 0 at base AND at lane HEAD:
`cabol parse` / `pascard parse` / `adabasic parse` /
`karda check` / `cardalog check` on the locked fixtures.

## 6. Route sweep control (S-C precedent: one language)

`python3 scripts/test/family/route_sweep.py --langs cabol --out /tmp/r4p0-sweep-cabol.jsonl`:

```
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
  cabol   HOLD 154  IMPROVE 0  REGRESS 0
```

0 REGRESS — the substrate lane fails nothing.

## 7. Full-suite failure-set gate (--force)

`DUNE_CACHE=enabled direnv exec . dune build -j 1` exit 0 at lane HEAD
`f8fd322bf`; `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force`
(405 suite summaries captured, `/tmp/r4p0-fulltest-run1.log`):

**Exactly the 17 base signatures, 0 NEW deterministic signatures** —
`a4g-fc05-residual:12`; `adabasic-installed-api:{0,1,8}` (the
controller-booked stale `syntax_ast.mli` pins); `constant provenance:
{6,7}`; `CPS producer seams:{0,1,10,11,12,13}`; `flagship-envelope:5`;
`lsp_compile_helper:5`; `pascard-pc03-installed-api:0`;
`test_blaster_theorem_keywords:2`; `threshold-v2:15` — plus ONE extra in
the capture: **`driver-d2:33`, the recorded contended-timing flake
class** (K1/XA precedent), discriminated this round:

- Failure body: `timed out waiting for …/child.pid` — the family-driver
  process-wait class; identities VARY under load (reruns at HEAD carried
  `:33`, `:38`, `:18`, `:32`, `:29`, `:17`).
- **Proven at BASE**: a throwaway worktree at the dispatch base
  `d5562b9ba` (shared dune cache, `dune build -j 1
  test/family_driver/test_driver_d2.exe` exit 0) run under the SAME
  contention fails driver-d2 with **96 error lines across `:10`–`:19`+**
  — the same class, far more failures than HEAD's single `:33`. The host
  was contended by unrelated external work throughout (a Cardano node
  bench + a sibling lane's build; load average 65–77). Per the host-load
  law the timings are inconclusive; the CLASS identity is not: base
  fails it, therefore it is not a lane-introduced signature.
- No `driver-d3`, no `reg-c07-lexer-columns` in this capture.

## 8. Additive-only proof summary

- Full build green (serialized `dune build -j 1`, DUNE_CACHE).
- Full failure-set gate: 17 base signatures exact, 0 NEW deterministic
  (§7) — includes every artifact-golden/byte-stability suite in the tree
  (constant provenance, sourcemap suites, flagship envelope, family
  routes).
- Sweep control: 154 HOLD / 0 REGRESS (§6).
- Locked fixture bytes + five route exits unchanged (§5).
- In-test no-declaration byte-identity (§4).

## 9. Findings, uncertainties, disclosed limitations

1. **Carrier deviation** (§2) — reviewed-and-accepted risk this lane
   carries to merge: `Backend_config.script_params` instead of
   `Backend_input.t`. R4-P1 lanes consume `config.script_params`; if the
   controller prefers the dossier's letter, moving the two fields to
   `Backend_input.t` requires the 14 frontend construction sites in the
   same merge window.
2. **`BE-PARAM-AUDIT` warning carries `primary = None` in P0** — the
   declaration arrives through config, which has no surface location;
   the warning names the unvalued parameters explicitly. When R4-P1
   frontends declare parameters in source, they can attach the source
   span at their CLI/lowering edge (a small additive extension of
   `script_param` if wanted).
3. **Canonical digest is structural, not raw-sidecar bytes** — the
   dossier says "sha256 over the canonical sidecar"; this lane
   canonicalizes the DECODED VALUES (encoding-independent rendering
   `i(…)/b(hex)/con(tag;…)/[…]={k=v;…}` sorted), so two CBOR spellings of
   one value (definite vs indefinite length, `0x`, case, whitespace)
   digest identically. The applied instances they produce are also
   byte-identical, so `build_fingerprint` and `params_digest` agree.
   Raw-bytes hashing would have made the digest fragile to formatting;
   this is the stricter determinism reading and is documented in
   `apply_params.mli`.
4. **Duplicate sidecar names** surface as `BE-PARAM-ARITY`/
   `BE-PARAM-NAME` (order/count) rather than a dedicated "duplicate"
   wording — the entry is still refused; only the message class differs.
5. **The trailing-binder shape is not enforced** — "the instance ends
   with exactly `[ctx]`" is a FRONTEND admission convention (dossier §2:
   "the single-context shape is a frontend admission convention, not a
   backend limit"); the substrate enforces the LEADING-prefix law and
   applies exactly the declared prefix. R4-P1 frontends keep `params :=
   [ctx]` admission.
6. **Determinism scope** — same (config, input) in-process across calls
   is byte-identical (per-call counter reset, tested); the committed
   golden pins cross-run bytes. A cross-PROCESS determinism test (fresh
   executable run) is implicitly covered by `make test-r4p0-params-
   golden` re-running the exe against committed bytes.
7. **No CLI/USAGE change** (recorded realignment — flags land with
   R4-P1), so USAGE.md needs no update from this lane. `lode/STATE.md`
   rows are not touched from a lane (controller applies at merge).
8. Host contention during the gate window (external Cardano bench +
   sibling-lane build) made suite timings inconclusive per the host-load
   law; all correctness gates above are timing-independent.

## 10. Dispositions

N/A per the WO ("dispositions N/A") — this lane owns no corpus rows; the
S-C substrate precedent applies (report only).

## REGISTER PROPOSAL

(You propose, controller applies. Substrate-side law only — the five
per-language surface spellings are R4-P1's, centrally drafted next.
Numbering: this is shared-substrate text; the controller owns its home
and number — suggested placement as a shared compile-model rule that the
five language entries will cite.)

**Proposal — new shared rule (working id SUB-PARAM-1): compile-time
script parameters are deployment-sidecar configuration; the applied
instance is the only deployable artifact and its hash is the deployment
hash.**

> **SUB-PARAM-1 — A script parameter is a LEADING binder whose value is
> supplied at compile time from a deployment sidecar, never from source
> text.** The sidecar is JSON, one file per deployment:
> `{"params":[{"name":"…","data":"<plutus-data cbor hex>"}]}`, entries in
> declaration order, names matching the declared list exactly; unknown,
> missing, duplicate, or out-of-order names and count mismatches are hard
> errors. The compiler substitutes the leading binders before
> optimization and emits the APPLIED INSTANCE, which is the only
> deployable artifact — its hash (hash-after-apply) is the deployment
> hash; the unapplied curried form is an audit artifact and must never be
> deployed or hashed for deployment. A declared-but-unvalued parameter
> keeps the curried audit form, which is not deployable. Parameter
> values are DATA ONLY: the channel must not carry functions (CC-0238
> posture) and must never derive identity — policy ids, key hashes,
> script hashes still arrive only from the script context (FAM-2
> unchanged); identity literals remain unsanctioned in source AND in
> sidecars.
>
> DO (substrate shape; per-language spellings arrive with R4-P1):
>
> ```json
> {"params": [{"name": "fee", "data": "182a"}]}
> ```
>
> → compiled instance `λctx. … (con data (i 42)) …`, deployed BY ITS OWN
> HASH, `params_digest = sha256("…i(42)…")` recorded in the envelope.
>
> DON'T: inline the value into source or comments (that is the FAM-2
> placeholder-mutation failure); deploy the curried audit form; re-hash
> the unapplied form as a deployment hash (hash-after-apply or nothing);
> apply parameters in non-declaration order (binder-order law: leading
> binders, declaration order, remaining entry binders follow); or let a
> parameter stand in for owning-policy identity — a sidecar can configure
> what a policy checks, never what the script IS.

---

*Evidence files this session: `/tmp/r4p0-fulltest-run1.log` (full
capture), `/tmp/r4p0-sigs-run1-norm.txt` (signature set),
`/tmp/r4p0-d2-{rerun,base,head-quiet}-*.log` (flake discrimination),
`/tmp/r4p0-pins-{before,after}.txt`, `/tmp/r4p0-sweep-cabol.jsonl`.
All committed evidence is in the worktree at `f8fd322bf`.*
