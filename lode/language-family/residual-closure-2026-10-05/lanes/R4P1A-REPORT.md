# R4-P1 lane A — adabasic parameter spelling (ABA-35): LANE REPORT

lane: R4P1A (RESIDUAL-CLOSURE 2026-10-05 stage R4 wave 1)
worktree: `/Users/angerman/Projects/zw3rk/cabol-r4p1a-res01`, branch
`family/r4p1a-res01`, base `0412c7034` (controller HEAD at dispatch),
lane HEAD `4d1842b6b` (5 commits, listed in §1).
binding: `work-orders/WO-R4P1A.md` + `work-orders/COMMON-LAWS.md`; the
shared law **SUB-PARAM-1** (STYLE-GUIDE.md:2129) and the design dossier
`R4-parameterization-design/DESIGN-REVIEW.md` §3(iv) adabasic + §4 items
3–4.

## 0. Verdict

**Shipped.** The sanctioned `PARAMETER` section (ABA-35 sketch) is
admitted, wired end-to-end to the R4-P0 seam, and proven at the value
level: the deployment sidecar's values ARE the applied instance's
constants — one compiled artifact accepts `owner-k1` and rejects an
intruder; a second sidecar REVERSES both verdicts at the same
transactions, with a different deployment hash (hash-after-apply). No
coverage rows are owned this wave (WO: "dispositions N/A"); nothing
flipped, nothing weakened.

## 1. What landed (5 commits)

1. `c565950d9` — spelling layer: the parser admits a LEADING
   `PARAMETER <Name> AS <Type>` section after the canonical
   `<PURPOSE> CONTEXT <name>` line (`syntax_parser.ml:1404`, the
   `parameters_allowed` lift); the pre-lock `CONTEXT … AS
   SCRIPTCONTEXT` prefix form and mid-body PARAMETER lines keep the
   exact old refusal (code ABAS-E2101, message unchanged). The checker
   lifts "CONTEXT validators cannot declare PARAMETER bindings"
   (`basic_check.ml` `check_validator`) and adds located **ABAS-E2307**
   for a parameter named in the fragment generators' reserved `a4g_`
   space (`basic_check.ml:43` — binder-capture guard). Includes the
   **disclosed pinned-test flip** (§5.1).
2. `e091bff76` — the seam: `Basic_context_residual` lowers a
   parameterized CONTEXT validator with the declared names as the CPS
   program's LEADING entry binders, `ctx` final
   (`basic_context_residual.ml:630`); each parameter gets one
   fail-closed decode let — unBData/unIData per the declared scalar
   type, the same element law the datum fields have; anything outside
   Integer/ByteString/PaymentKeyHash/PosixTime/Lovelace/TxId is a
   located ABAS-CTX-CORE refusal at the PARAMETER line
   (`parameter_decode_plan`, `basic_context_residual.ml:444`;
   `wrap_parameter_decodes:493`). `parse_nest` admits the DIRECT
   datum-WITH body for parameterized validators only
   (`basic_context_residual.ml:511`). `Adabasic_canonical_cli` threads
   `?script_params_path` through `compile_source` /
   `compile_source_for_output` / `eval_source`, dispatches a
   parameterized CONTEXT validator BEFORE the pre-lane route chain
   (`adabasic_canonical_cli.ml:1569`), and resolves the sidecar through
   `Apply_params.parse_and_bind` (`adabasic_canonical_cli.ml:240`);
   `adabasic_main.ml` adds `--params` to `compile` (:873) and `eval`
   (:746). Factory (policy-flag) routes refuse a sidecar
   (ABAS-PARAM-SIDECAR-SCOPE) instead of silently ignoring it.
3. `6549d21a1` — `test/adabasic/test_r4p1a_params.ml`: 19 value-level
   OUnit tests (§4).
4. `4d1842b6b` — installed-api digest re-pins for the two additively
   extended interfaces (§5.2).
5. (this commit) — the lane report.

The backend is untouched (R4-P0 owns it); the frontend consumes the
seam exactly where the P0 realignment left it:
`src/backend/compile.ml:323` (`declared =
config.Backend_config.script_params`), `:327`
(`Apply_params.check_declared_binders` — the binder-order law against
the CPS `program.params`), `:449` (`Apply_params.apply_leading` —
substitution POST-codegen PRE-UPLC-optimize), `:541`
(`script_params_info` — digest + names + applied/audit mode).

## 2. Semantics of the new form (ABA-35)

Spelling (dossier 08 sketch, FC05 `claim.abas:4-6` shape, sanctioned
into the canonical division structure):

```basic
CONTRACT FamilyVestingClaim
TARGET PlutusV3
TYPE VestingParam AS RECORD
  Beneficiary AS PaymentKeyHash
  Deadline AS PosixTime
END TYPE
VALIDATOR Claim
    SPENDING CONTEXT Ctx
    PARAMETER Owner AS PaymentKeyHash
    PARAMETER Floor AS PosixTime
    WITH DATUM AS VestingParam
        REQUIRE TRANSACTION_SIGNED_BY(Owner)
        REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Floor)
        ACCEPT
    END WITH
END VALIDATOR
END CONTRACT
```

| aspect | law |
|---|---|
| position | LEADING section between the purpose line and the body; declaration order = binder order; a PARAMETER line after the body starts is refused (located, unchanged message) |
| binders | declared names ARE the CPS leading binder names AND the sidecar entry names (one name everywhere); `ctx` remains the final entry binder |
| values | deployment sidecar ONLY (`--params` flag, JSON `{"params":[{"name":…,"data":"<plutus-data cbor hex>"}]}`); names unknown/missing/duplicate/out-of-order and count mismatches are hard located BE-PARAM-\* errors; never inlined into source (FAM-2 unchanged) |
| channel | DATA ONLY — values decode through `Cabol_kernel.Plutus_data_cbor` (fail-closed); the channel carries no functions (CC-0238 posture) |
| consumption | every pre-existing CONTEXT-route REQUIRE leg (signer / validity / paid / hashlock) consumes a parameter through the operand mechanism, after one fail-closed unBData/unIData decode — identical to a datum-field value |
| applied instance | all-valued sidecar → leading binders substituted pre-optimize; the instance is `λctx. …` and is the only deployable artifact; its `build_fingerprint` IS the deployment hash; `script_params_info` stamps `Params_applied` + names + digest |
| audit form | declared-unvalued (no `--params`) → the full curried form + located `BE-PARAM-AUDIT` warning, `Params_audit`; NOT deployable, and the reference evaluator never accepts it |
| FAM-2 | values configure what a policy checks, never what the script IS; identity still arrives only from the script context; the register proposal below restates the wall for this language |

Types are **surface-only in P1** (the dossier's open question 2
recommendation): the declared type selects the decode primop and is
checked against the decode surface, but the sidecar's Data SHAPE is not
type-checked at compile time — a mismatched value (integer supplied for
a PaymentKeyHash parameter) fails closed at evaluation. A compile-time
shape check is a cheap later additive.

## 3. Root cause (the refusing paths this lane lifted)

- `basic_check.ml` `check_validator` refused every
  `context <> Some` + `parameters <> []` combination ("CONTEXT
  validators cannot declare PARAMETER bindings").
- `syntax_parser.ml` `finish_canonical_validator` refused the same
  combination at parse (ABAS-E2101 "CONTEXT and PARAMETER are mutually
  exclusive in a validator"), and `reject_parameter_with_context`
  refused PARAMETER lines among the body items.
- Lowering had no route: the CONTEXT route's `parse_nest` demanded the
  pre-lock nested `WITH … SCRIPT` + `WITH DATUM` shape, and no route
  bound declared parameters as CPS entry binders.

All three are lifted exactly for the new form; every other program keeps
its parse, check, and lowering result (proofs: §5–§7).

## 4. Value-level evidence (real tails)

`DUNE_CACHE=enabled direnv exec . dune exec test/adabasic/test_r4p1a_params.exe`:

```
Ran: 19 tests in: 0.85 seconds.
OK
```

The core matrix (sidecar A = Owner `486f776e65722d6b31` = B "owner-k1",
Floor `1903e8` = I 1000; sidecar B = Owner `…6b32` = "owner-k2", Floor
`192328` = I 9000; every hex self-checked against
`Cabol_kernel.Plutus_data_cbor.decode_hex` in test setup):

- instance A accepts `owner-k1` at validity lower 2000 — CLI tail:
  `eval: accept (Success(unit)) mode=residual`;
  rejects `intruder` — `eval: reject (Failure("error term")) mode=residual`, exit 2.
- instance B REVERSES both at the same transactions: `owner-k1` →
  reject (exit 2), `owner-k2` at 9500 → accept (exit 0).
- Floor rides the sidecar, not the transaction: instance A clears
  lower 2000, instance B (Floor 9000) rejects lower 2000 and accepts
  9500.
- artifact shape: `(program 1.1.0 (lam ctx` — ONE leading binder;
  `params_mode = Params_applied`, `params_names = ["Owner"; "Floor"]`.
- determinism: same sidecar compiled twice → byte-identical
  `uplc_text` (`cmp` clean), equal `build_fingerprint`, equal
  `params_digest`.
- hash-after-apply: sidecar A vs sidecar B → different
  `build_fingerprint` and `params_digest`.
- audit form: `BE-PARAM-AUDIT` warning ("declared-unvalued script
  parameter(s) Owner, Floor: emitting the curried audit form, which is
  not deployable…"); artifact keeps `(lam Owner_0 (lam Floor_1 (lam
  ctx_2 …`; `Params_audit`; reference evaluation is NEVER an accept.
- sidecar laws through the CLI: unknown / out-of-order / duplicate
  names → `BE-PARAM-NAME` (located in the sidecar file — the test
  asserts the primary's filename IS the sidecar path); missing entry →
  `BE-PARAM-ARITY`; non-Data hex (`zznot hex`) → `BE-PARAM-DATA`;
  malformed JSON → `BE-PARAM-SIDECAR`; unreadable file →
  `ABAS-PARAM-SIDECAR-IO` naming the path; a sidecar with nothing to
  bind → `BE-PARAM-ARITY` (never a silent ignore); the backend
  binder-order law surfaces through the route as ABAS-CTX-BACKEND
  embedding `BE-PARAM-BINDER` ("declared parameter 0 (NotOwner) does
  not match the program's leading binder 0 (Owner)").
- spelling refusals: reserved `a4g_` parameter name → ABAS-E2307 at the
  name (line 5); a BOOLEAN parameter → the route's ABAS-LOWER wrapper
  carrying `[ABAS-CTX-CORE] unsupported PARAMETER type …`, located at
  the PARAMETER line (line 8).

## 5. Disclosed changes and scope notes

1. **Pinned-test capability flip (additive-only, disclosed).**
   `test/adabasic/test_qr_route_landing.ml` pinned the refusal of
   `SPENDING CONTEXT Ctx` + `PARAMETER X AS INT` (ABAS-E2101 +
   message). That exact shape IS the sanctioned spelling, so the pin
   flipped: the test now asserts the positive parse (declaration order,
   context kept) and keeps the refusal assertions on the two shapes
   that remain refused — the pre-lock `CONTEXT … AS SCRIPTCONTEXT`
   prefix form and a mid-body PARAMETER line (same code ABAS-E2101,
   same message). No other test pinned the old law (grepped `CONTEXT
   and PARAMETER` / `cannot declare PARAMETER` across `test/`).
2. **Installed-api digest re-pins** (`test_adabasic_installed_api.ml`):
   `adabasic_canonical_cli.mli` (→ `4fb558e8…`) and
   `basic_context_residual.mli` (→ `4c562c4d…`) gained the optional
   sidecar parameters — the established additive-only re-pin convention
   (the pin list carries the R3 MA/XA re-pin comments). The inherited
   `adabasic-installed-api:{0,1,8}` syntax_ast.mli staleness is
   untouched (controller-booked; `basic_check.mli` and
   `syntax_parser.mli` pins still match — my changes are `.ml`-only
   there, verified by md5).
3. **Flag scope**: `--params` is wired on `compile` and `eval`. NOT
   wired: `cost` (measures the unapplied compile — a `--params` cost
   run would measure a non-deployable artifact), the
   `--family-diagnostic` public profile (its parser refuses unknown
   flags), and the `contract` CLI (factory policy flags stay the
   factory mechanism; a `--validator` compile of a parameterized
   CONTEXT source rides the shared canonical path and therefore yields
   the AUDIT form with the BE-PARAM-AUDIT warning — honest, but
   deployment goes through `adabasic compile --params`).
4. **Empty sidecar** (`{"params":[]}`) against a declared section is a
   BE-PARAM-ARITY count mismatch (bind's law); against a section-less
   source it applies nothing and compiles byte-identically.
5. **USAGE.md is outside this lane's ACL** (WO ACL: `src/adabasic/`,
   `test/adabasic/`, this report). The controller merge should add the
   `--params` line to USAGE's adabasic compile/eval rows; the CLI's own
   `help` usage text is updated in-lane.

## 6. Fixture pins + five route exits (before AND after)

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— identical before/after (`/tmp/r4p1a-pins-before.txt` =
`/tmp/r4p1a-pins-after.txt`; diff empty):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Five route exits — all 0 before AND after (`/tmp/r4p1a-routes-before.txt`
= `/tmp/r4p1a-routes-after.txt`): `cabol parse` / `pascard parse` /
`adabasic parse` / `karda check` / `cardalog check`. The locked
fixture's adabasic COMPILE refusal is byte-identical before/after
(`10:43: error: [ABAS-E2218] unknown ScriptContext field "Signers"` —
parse is the pinned route; the compile refusal is recorded base
behavior, unchanged).

## 7. Gates

- **Build**: `DUNE_CACHE=enabled direnv exec . dune build -j 1` exit 0
  at lane HEAD.
- **Full-suite failure-set gate (--force)**:
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force`
  (`/tmp/r4p1a-fulltest-run2.log`, final tree). Signatures:
  **exactly the 17 base signatures** (`a4g-fc05-residual:12`;
  `adabasic-installed-api:{0,1,8}` — the inherited stale syntax_ast.mli
  pins, re-pins verified not to add a case; `constant provenance:{6,7}`;
  `CPS producer seams:{0,1,10,11,12,13}`; `flagship-envelope:5`;
  `lsp_compile_helper:5`; `pascard-pc03-installed-api:0`;
  `test_blaster_theorem_keywords:2`; `threshold-v2:15`) plus two
  non-base classes, both discriminated:
  - `driver-d2:{2,12,15,18,24,25,26,27,28,33}` — the recorded
    contended-timing process-spawn class (R4P0 §7 precedent,
    identities vary under load). **Proven at base**: a throwaway
    worktree at the dispatch base `0412c7034` run on the same host
    fails driver-d2 **48/50** (vs 13/50 at this lane's HEAD) — the
    class is worse at base; not lane-introduced. Worktree removed
    after the proof.
  - `reg-c07-lexer-columns:16` (CABOL parser path this lane never
    touches) — fails under full-suite contention, passes **17/17 in
    isolation** on the final tree (`dune exec
    test/reg_C07_lexer_columns.exe` → `Ran: 17 tests … OK`); flake,
    discriminated by rerun.
  **0 NEW deterministic signatures.**
- **Language route sweep**:
  `python3 scripts/test/family/route_sweep.py --langs adabasic --out
  /tmp/r4p1a-sweep-adabasic.jsonl` →
  `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`.
- **P0 additive no-op**: `script_params = []` compiles byte-identically
  (the backend's own branch at `compile.ml:323/441`); the sweep's 154
  HOLDs and the fixture compile refusal (§6) are the tree-level proof.

## 8. Uncertainties / honest limitations

1. Type-declared parameters are surface-only in P1 (dossier open
   question 2): the sidecar value's Data shape is decoded fail-closed
   at the consuming leg at RUNTIME; a wrongly-shaped value rejects
   there rather than at compile time. Disclosed, not hidden.
2. The parameter name is the CPS binder name verbatim. The checker now
   refuses `a4g_`-prefixed names (ABAS-E2307) and the context-name
   collision is refused by the existing duplicate-binding law; any
   other collision with a machine-generated name would be caught by
   CPS well-formedness as a hard refusal, never silent capture. The
   pathological-name surface is narrow but real; the guard keeps it
   fail-closed.
3. A parameterized validator composes with the DIRECT datum-WITH body
   (`WITH DATUM AS <record>` / the datum-module DIM rewrite). Other
   body shapes keep their pre-lane refusals (the Ctx route's nest law),
   so the P1 spelling owns exactly the datum-WITH composition; wider
   body support is future additive work, not recorded as shipped.
4. `Backend_input.purpose` is `None` for parameterized programs (the
   pre-existing parameterized-route convention documented in
   `Adabasic_canonical_cli.compile_parameterized_fragment`): the
   positional purpose wrapper would gate on parameter 0. The Spending
   gate is carried by the fragment itself
   (`guard_spending_datum_constr` walks the V3 spending ScriptInfo
   shape against the NAMED `ctx` var), and `compile_from_cps` does not
   consume `Backend_input.purpose` — verified by grep over
   `src/backend`.

## 9. Dispositions

N/A per the WO ("dispositions N/A" — no coverage rows owned this
wave).

## REGISTER PROPOSAL

(You propose, controller applies. `sections/adabasic.md` tails at
ABA-34 at this fork — verified; siblings may race, the controller owns
final numbers. Drafted as **ABA-35**, citing SUB-PARAM-1.)

**ABA-35 — Script parameters are a LEADING `PARAMETER` section whose
values come only from the deployment sidecar at compile time.**

> **ABA-35 — A `PARAMETER <Name> AS <Type>` line in a validator's
> leading section (after the `<PURPOSE> CONTEXT <name>` line, before
> the body) declares one script parameter; the declaration order is the
> binder order, `Ctx` stays the final binder.** Parameter values are
> deployment configuration supplied through the compile invocation's
> `--params` sidecar (`{"params":[{"name":…,"data":"<plutus-data cbor
> hex>"}]}`, names matching the declared section exactly and in
> order) — never source text, never comments, never a literal
> (SUB-PARAM-1; FAM-2 unchanged: a parameter configures what the policy
> checks, identity still arrives only from the script context). The
> declared parameter types are the decode-surface scalars
> (Integer, ByteString, PaymentKeyHash, PosixTime, Lovelace, TxId); the
> applied instance (all sidecar entries bound, `λctx. …`) is the only
> deployable artifact and its hash is the deployment hash — a
> declared-but-unvalued section keeps the curried audit form, which is
> not deployable.
>
> DO (one sidecar, two parameters, both consumed):
>
> ```basic
> VALIDATOR Claim
>     SPENDING CONTEXT Ctx
>     PARAMETER Owner AS PaymentKeyHash
>     PARAMETER Floor AS PosixTime
>     WITH DATUM AS VestingParam
>         REQUIRE TRANSACTION_SIGNED_BY(Owner)
>         REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Floor)
>         ACCEPT
>     END WITH
> END VALIDATOR
> ```
>
> ```json
> {"params":[{"name":"Owner","data":"486f776e65722d6b31"},
>            {"name":"Floor","data":"1903e8"}]}
> ```
>
> → `adabasic compile claim.abas --params claim.deployment.json` emits
> the applied instance `λctx. … (unBData (con data (b "owner-k1"))) …`,
> deployed by its own hash.
>
> DON'T: write the value into the source (a `CONST`-style identity
> literal stays unsanctioned — ABA-16; the sidecar is not a literal
> channel either: it must never carry a policy id, key hash, or script
> hash); deploy or hash the curried audit form; put a `PARAMETER` line
> inside the body or after a non-`SPENDING`-context pre-lock header
> (both stay refused); apply parameters out of declaration order; or
> name a parameter in the generated-binder space (`a4g_…`, refused
> ABAS-E2307).

---

*Evidence files this session: `/tmp/r4p1a-fulltest-run1.log`,
`/tmp/r4p1a-fulltest-run2.log` (full force captures),
`/tmp/r4p1a-pins-before.txt` / `-after.txt`,
`/tmp/r4p1a-routes-before.txt` / `-after.txt`,
`/tmp/r4p1a-sweep-adabasic.jsonl`. All committed evidence is on the
lane branch at `4d1842b6b` (report commit follows).*
