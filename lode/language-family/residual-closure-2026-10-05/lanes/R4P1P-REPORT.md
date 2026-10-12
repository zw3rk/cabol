# R4-P1/pascard — PAS-26 parameter spelling on the SUB-PARAM-1 seam: LANE REPORT

lane: R4P1P (residual-closure 2026-10-05, stage R4-P1)
worktree: `/Users/angerman/Projects/zw3rk/cabol-r4p1p-res01`, branch
`family/r4p1p-res01`, base `0412c7034` (controller HEAD at dispatch).
binding design: `R4-parameterization-design/DESIGN-REVIEW.md` §2a(iv)
pascard sketch + §4 items 3-4; shared law SUB-PARAM-1
(STYLE-GUIDE.md, committed from R4P0-REPORT.md's REGISTER PROPOSAL).
ACL: `src/pascard/`, `test/pascard/`, this report — plus ONE disclosed
ACL excursion (§6, item 1).

---

## 1. What landed (4 commits)

- `a3e6517f2` — **PAS-26 surface**: the typed `params` header extended.
  The dossier sketch, verbatim in intent:
  `params ctx: PlutusV3.ScriptContext; fee: PaymentKeyHash;`. The locked
  context binding may now be followed by typed script-parameter items,
  each with its own trailing `;`. Types: the evidenced set —
  `PaymentKeyHash`, `Integer` (PAS-15(10)) — plus the raw `Data` type the
  dossier sanctions to serve the (c) config-carrier class past PAS-15(10).
  Types resolve case-insensitively (the PAS-25 kind-spelling convention).
  New AST: `Ast.script_param_decl` (name, type word, located span) carried
  on `program.script_params` in declaration order;
  `Cardano_signed_by_param` / `Cardano_validity_param` consuming-leg
  predicates. Diagnostics: `PASC-E2322` (unknown parameter type, at the
  item), `PASC-E2102` (duplicate parameter name, or a parameter named like
  the context binding, at the params line), `PASC-E2323` (unknown
  parameter in a leg / wrong element / raw `Data` in a leg — at the use
  site, naming the law), and the untouched `PASC-E2311` /
  `PASC-E2321` refusals for every previously-refused params-line shape.
- `79bd77bfb` — **seam + CLI**: `Lower.Param_bound { signer; validity }`
  plan; `Datum_bound.compile_params` builds the residual with the declared
  parameters as the CPS program's LEADING binders (declaration order,
  `ctx` last) and decodes each consumed parameter once at entry
  (`unBData` / `unIData`) before the SAME
  `signer_present_bound` / `validity_starts_at_or_after_bound` fragment
  walks the datum-bound route uses; S-02 Spending gate rides the fragment
  program as before. `compile_source` / `compile_file` accept
  `?params_sidecar:(path, text)`; the sidecar is bound against the
  program's declared list (`Apply_params.parse_and_bind`) into
  `Backend_config.script_params`, so the R4-P0 substrate applies the
  leading binders pre-optimize (compile.ml step 6b) and stamps
  `script_params_info` on the envelope. No sidecar + declared parameters
  → the declared list threads as declared-unvalued: full curried audit
  form, backend `BE-PARAM-AUDIT` warning, envelope `params_mode = audit`.
  CLI: `pascard compile FILE [-o OUT] --params SIDECAR.json`; an
  unreadable sidecar file is a `BE-PARAM-SIDECAR` CLI error before the
  source is read; a nonempty sidecar on a program declaring no parameters
  (canonical-v2 route included) is a `BE-PARAM-ARITY` refusal.
- `4797c6938` — **value-level tests** (`test/pascard/test_r4p1p_params.ml`,
  22 OUnit cases, dedicated sequential stanza) + mechanical
  `script_params = []` record-field updates in existing fixtures.
- `cda9ef181` — **install-client pin update** (disclosed ACL excursion,
  §6 item 1).

### Root cause being closed (the refusing code path at base)

At the dispatch base, the spelling was refused at two places in
`src/pascard/parser.mly`:

- `apply_headers`, locked-surface check (base `0412c7034:1270-1275`):
  `if List.length !params > 1 then … "PASC-E2311" … "the locked params
  line is exactly '%s: %s;' — no other params items may share it"` — the
  locked line refused any second item;
- the `param_spec` grammar (base `0412c7034:2818ff`) had no production
  for `name: Type;` — a typed item after the context binding did not
  parse (`PASC-E2001`).

Both refusals were CORRECT under the pre-PAS-26 register; PAS-26 extends
the surface additively, and every previously-refused shape still refuses
(test-pinned, §4).

---

## 2. Semantics of the new forms

| form | meaning | lowering | evidence |
|---|---|---|---|
| `params ctx: M.ScriptContext; p: T; …` | declares leading script parameters `p …` after the locked context binding; declaration order | CPS program binders = declared parameters (source order) then `ctx`; `ctx` stays the FINAL binder — the V3 single-context shape | applied instance keeps only `(lam ctx`; binder-order law checked by the backend (compile.ml 3b) |
| `fee: PaymentKeyHash;` | bytes parameter — the `SignedBy` operand | leading binder, decoded once at entry `unBData fee`, fed to `signer_present_bound` | instance(fee=b"ben") accepts a ben-signed tx, rejects others (reference evaluator) |
| `deadline: Integer;` | integer parameter — the `StartsAtOrAfter` operand | leading binder, decoded `unIData deadline`, fed to `validity_starts_at_or_after_bound` | instance(deadline=5000) accepts validity lower 5000, rejects 1000; instance(deadline=1000) accepts 1000 |
| `cfg: Data;` | raw Plutus Data — the (c) config carrier admitted by the dossier sketch; **no consuming leg on this surface yet** | applies like any parameter (sidecar value substituted pre-optimize); unused → DCE drops the constant; envelope `params_digest` records which values were applied | applied/audit envelope split proven; digest distinguishes values (§6 item 3 discloses the DCE consequence) |
| `require(SignedBy(ctx.TxInfo, fee));` | required signer = the parameter's sidecar value | `Cardano_signed_by_param` → `Param_bound` plan | §4 value-level |
| `require(StartsAtOrAfter(ctx.TxInfo.Validity, deadline));` | validity lower bound = the parameter's sidecar value | `Cardano_validity_param` → `Param_bound` plan | §4 value-level |

Composition law: parameter legs compose with EACH OTHER ONLY — mixing a
parameter leg with a datum-bound, literal, threshold, redeemer, minting,
or always-accept leg is a lower refusal naming the law (the values are
compile-time sidecar substitutions, not runtime datum reads).

SUB-PARAM-1 hold, point by point:

- **sidecar-only values** — no form takes a parameter value from source
  text; values enter only through `Backend_config.script_params` from the
  CLI-referenced sidecar file.
- **applied-instance-only deployable** — with a full sidecar the emitted
  instance has `ctx` as its only binder and `params_mode = applied`;
  without one the compile emits the full curried form, the backend warns
  `BE-PARAM-AUDIT`, and the envelope records `audit` (not deployable).
- **hash-after-apply** — the deployment hash is the applied instance's
  own `build_fingerprint`: fee=ben vs fee=mallory instances differ;
  same sidecar → byte-identical, in-process AND cross-process.
- **DATA ONLY** — the sidecar channel carries decoded Plutus Data only
  (P0's fail-closed `Apply_params`); no function values are expressible.
- **FAM-2 unchanged** — nothing derives identity from a parameter; the
  signer/validity walks still read the context at run time; identity
  literals stay unsanctioned in source AND sidecar (P0's sidecar contract
  is unchanged; this lane adds no literal spelling anywhere).

## 3. Per-row verdict

No coverage rows are owned this wave (WO: "dispositions N/A") — this is a
spelling lane. Every new form above is shipped with value-level evidence
through the real compile route; the register text is proposed (§8), not
applied. No corpus artifact was touched; no row flipped.

## 4. Value-level test evidence (real tails)

`test/pascard/test_r4p1p_params.ml` — 22 OUnit cases, all green
(`Ran: 22 tests … OK`), run with
`OUNIT_RUNNER=sequential _build/default/test/pascard/test_r4p1p_params.exe`
through the REAL production route (`Cabol_pascard.Pascard.compile_file` —
the exact function `pascard compile --params` calls):

- Applied instance (FeeGate source, sidecar `fee = CBOR 0x4362656e` = b"ben"):
  `script_params_info = { params_mode = Params_applied; params_names =
  ["fee"]; params_digest = 300e5e6b50b0ad52c3ea13619c55c9193c09b47a112cd499b9ffac3b116a7af4 }`
  — the digest independently reproduced with
  `printf '%s' '{"params":[{"name":"fee","data":"b(62656e)"}]}' | shasum -a 256`.
  The instance text contains `(con data (b #62656e))` — the sidecar value
  IS the applied constant — and keeps `(lam ctx` with no fee binder.
- Verdicts: instance(fee=ben) accepts a ben-signed tx and rejects a
  mallory-signed tx; the SAME source deployed with fee=mallory accepts
  mallory and rejects ben — the sidecar value, not the source, decides.
  Validity: instance(deadline=5000) accepts lower 5000 / rejects 1000;
  recompiling with deadline=1000 accepts at 1000. Composed instance
  (fee + deadline) enforces both legs.
- Determinism: same source + same sidecar → byte-identical `uplc_text`
  and `build_fingerprint` (twice in-process; twice across CLI processes);
  fee=ben vs fee=mallory → different fingerprints (hash-after-apply).
- Audit honesty: no sidecar → `BE-PARAM-AUDIT` Warning + envelope
  `Params_audit` + names `["fee"]` + the curried form keeps `(lam fee`.
- Raw Data parameter: applies from the sidecar; `params_info` records
  applied mode and the value's digest; unread-constant DCE disclosed
  below (§6 item 3).
- Located refusals (code + pinned position): `PASC-E2322` unknown type at
  2:37; `PASC-E2102` duplicate parameter at 2:8; `PASC-E2102` parameter
  named like the context at 2:8; `PASC-E2311` bare item before the locked
  binding at 2:15 (the pre-PAS-26 refusal, unchanged); `PASC-E2323`
  unknown parameter in a leg at 5:32; `PASC-E2323` Integer in the
  SignedBy leg at 5:32; `PASC-E2323` raw Data in a leg at 5:32 (message
  names R4-P2 config-carrier work). P0 sidecar codes surface through the
  same route: `BE-PARAM-NAME` (unknown sidecar name), `BE-PARAM-ARITY`
  (count mismatch; also sidecar-on-parameter-free-program), `BE-PARAM-DATA`
  (bad hex), `BE-PARAM-SIDECAR` (malformed JSON; also missing file via
  the CLI).
- CLI end-to-end (`pascard compile FILE -o OUT --params SIDE.json`, spawned
  process): exit 0, `stamp=[RESIDUAL-SC] ok`, instance carries
  `(con data (b #312d6b6579))`, byte-identical across processes; missing
  sidecar file exits nonzero naming `BE-PARAM-SIDECAR`; duplicate
  `--params` flag refuses at the arg parser.

## 5. Gates

- **Build** (serialized, host-load law): `DUNE_CACHE=enabled direnv exec
  . dune build -j 1` — green at lane HEAD (after healing one stale-cmx
  inconsistency from an edit/build race with `DUNE_CACHE=disabled direnv
  exec . dune build -j 1`; no code change involved).
- **Grammar additive-only**: the generated menhir conflicts file at lane
  HEAD is byte-identical to the committed baseline AND to a fresh build at
  the base commit (`diff _build/default/src/pascard/parser.conflicts
  src/pascard/parser.conflicts` — identical; same against
  `/tmp/r4p1p-base-wt` at `0412c7034`) — 16 states / 26 pre-existing
  S/R conflicts, ZERO new.
- **Fixture pin check** (before AND after;
  `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`):
  identical before (`/tmp/r4p1p-pins-before.txt`) and after
  (`/tmp/r4p1p-pins-after.txt`) — the pins equal the P0 report's §5
  values. See §7 for the recorded bytes.
- **Five route exits**: all 0 at base (`/tmp/r4p1p-routes-before.txt`, run
  in a throwaway worktree at `0412c7034`) and all 0 at lane HEAD
  (`/tmp/r4p1p-routes-after.txt`). See §7.
- **Route sweep**:
  `python3 scripts/test/family/route_sweep.py --langs pascard --out
  /tmp/r4p1p-sweep-pascard.jsonl`:
  ```
  sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
    pascard   HOLD 154  IMPROVE   0  REGRESS   0
  ```
  0 REGRESS — additive-only at the corpus scale (no artifact uses the new
  spelling yet, so IMPROVE 0 is the expected posture).
- **Full-suite failure-set gate** (`--force`, two runs, then targeted
  reruns):
  - Run 1 (`/tmp/r4p1p-fulltest-run1.log`, 362 suite summaries): 15 of the
    17 base signatures reproduce exactly (`a4g-fc05-residual:12`,
    `adabasic-installed-api:{0,1,8}`, `constant provenance:{6,7}`,
    `CPS producer seams:{0,1,10,11,12,13}`, `lsp_compile_helper:5`,
    `test_blaster_theorem_keywords:2`); three base signatures
    (`flagship-envelope:5`, `pascard-pc03-installed-api:0`,
    `threshold-v2:15`) did not fail this run — the gate is "no NEW
    signature", and none of these is a lane surface. ONE new signature:
    `ox-e10-installed-client:0` — the install-API pin refusing the
    sanctioned `?params_sidecar` label on `Pascard.compile_source`
    (facade change the WO mission wires); fixed by the one-line
    annotation update in `examples/pascard/ox_e10_parse_api_client.ml`
    (§6 item 1). ONE contended-timing candidate: `driver-d2:16`
    ("route exceeded 1.000 seconds" — the recorded process-wait flake
    class).
  - Run 2 (`/tmp/r4p1p-fulltest-run2.log`, the discriminating rerun,
    same HEAD, 362 summaries): the same 15 base signatures;
    `ox-e10-installed-client:0` GONE (green under `--force`); driver-d2
    identities `:12`, `:16`, `:18`, `:32` — VARYING across runs at the
    same HEAD, the recorded class's signature; plus two run-2-only
    candidates: `adabasic-d123-public-routes:1` (body: pluc spawn
    "No such process" — the external-tool spawn flake family) and
    `reg-c07-lexer-columns:15` (a column assertion that did not fail
    run 1).
  - Discrimination (the gate's "one rerun"):
    - `driver-d2` at the BASE commit (throwaway worktree
      `/tmp/r4p1p-base-wt` at `0412c7034`, same host): **37 errors +
      11 failures of 50** — far worse than any HEAD run (1–4) — the
      class is conclusively pre-existing and load-sensitive (P0's base
      proof, re-confirmed).
    - `adabasic-d123-public-routes` via `dune exec` (the suite's real
      environment): **OK at HEAD and OK at base** — the run-2 failure
      was the loaded pluc spawn; not a signature.
    - `reg-c07-lexer-columns`: **OK at HEAD quiet** (and at base) — the
      run-2 `:15` was load-only; not a signature.
  - Gate verdict: **the persistent signature set at lane HEAD is exactly
    the base record's reproducing subset — 0 NEW persistent signatures.**
    The one genuinely new run-1 signature was the sanctioned facade-label
    pin, fixed and green in run 2.

## 6. Findings, uncertainties, disclosed limitations

1. **ACL excursion (disclosed, reviewer's call)**: the ox-e10 gate test
   (`test/pascard/test_ox_e10_installed_client.ml`, in-ACL) compiles
   `examples/pascard/ox_e10_parse_api_client.ml` against the INSTALLED
   facade and its type annotation pins `compile_source`'s signature. The
   sanctioned sidecar label changes that signature, so the annotation was
   updated (`?params_sidecar:string * string` + doc comment) in
   `examples/pascard/` — one step outside the ACL. Grounds: the mission
   wires "the frontend's compile invocation accepts the sidecar flag";
   COMMON-LAWS allows pinned-test changes on disclosed capability flips;
   the file is the pascard install-API client (no sibling lane's surface),
   the change is one type annotation, and the alternative was either a
   red gate or contorting the public API to dodge a pin. If the controller
   prefers, the annotation can move into a lane-local client fixture in a
   follow-up.
2. **Raw `Data` parameters have no consuming leg on this surface yet** —
   per the dossier the type serves the (c) config-carrier class; PAS-26
   admits the spelling, values apply, and the envelope records them, but
   a `Data` parameter USED in a leg refuses located (`PASC-E2323`, naming
   R4-P2). A declared-but-unread `Data` parameter is substituted then
   legitimately DCE'd (nothing reads it), so the applied instance bytes
   are value-independent for it while `params_digest` still distinguishes
   the values. Consuming legs for raw Data are the R4-P2 re-expression
   work, exactly as the dossier stages it.
3. **Parameter legs compose with each other only** — mixing with
   datum-bound/literal/threshold/redeemer/minting/always-accept legs is a
   lower refusal. This keeps one residual route per plan (the same
   discipline as Datum_bound's "compose with each other only"); a program
   needing both datum and parameter operands waits for R4-P2 with an
   explicit plan extension.
4. **Public profile compile (`--family-diagnostic --source …`) does not
   carry `--params`** — the five-output publication shape is the locked
   fixture family-diagnostic surface and is untouched; a parameterized
   program through it compiles as the curried audit form (with
   `BE-PARAM-AUDIT`), never silently applied. `pascard eval` /
   `pascard cost` likewise still compile without a sidecar.
5. **Scalar-route parameter threading** — a locked program whose body
   uses no parameter leg (e.g. bare `accept`) still gets its declared
   parameters as LEADING CPS binders (lower.ml `lower_scalar_program`),
   so sidecar application and the audit split behave identically however
   the program routes. Parameter NAMES are deliberately not added to the
   scalar lower env — a bare reference stays an unbound-name refusal,
   never a literal.
6. **USAGE.md** does not document `--params` yet — outside this lane's
   ACL; flagged for the controller at merge (same posture as P0's USAGE
   note). `lode/STATE.md` rows are controller-owned.
7. Three base failure signatures (`flagship-envelope:5`,
   `pascard-pc03-installed-api:0`, `threshold-v2:15`) did not reproduce in
   either full-suite run — stale-pin classes that only fire on certain
   build states. Not lane surfaces; recorded for honesty. The gate law
   counts NEW signatures; there are none at HEAD.

## 7. Gate records (run during this ask)

Fixture pins — before (`/tmp/r4p1p-pins-before.txt`) and after
(`/tmp/r4p1p-pins-after.txt`), identical byte-for-byte:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Five route exits — before (throwaway worktree at base `0412c7034`,
`/tmp/r4p1p-routes-before.txt`) and after (lane HEAD,
`/tmp/r4p1p-routes-after.txt`), identical, all 0:

```
cabol parse -> exit 0
pascard parse -> exit 0
adabasic parse -> exit 0
karda check -> exit 0
cardalog check -> exit 0
```

Route sweep (pascard, `/tmp/r4p1p-sweep-pascard.jsonl`):

```
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
  pascard   HOLD 154  IMPROVE   0  REGRESS   0
```

Full-suite failure-set gate signature sets
(`grep -oE "Error: <suite>:<n>:…" | sort -u` over each capture):

- Run 1 (`/tmp/r4p1p-fulltest-run1.log`): `a4g-fc05-residual:12`,
  `adabasic-installed-api:{0,1,8}`, `constant provenance:{6,7}`,
  `CPS producer seams:{0,1,10,11,12,13}`, `driver-d2:16`,
  `lsp_compile_helper:5`, `ox-e10-installed-client:0`,
  `test_blaster_theorem_keywords:2`.
- Run 2 (`/tmp/r4p1p-fulltest-run2.log`): the same set minus
  `ox-e10-installed-client:0` (fixed), plus load-only candidates
  `driver-d2:{12,18,32}` (identity variation), `adabasic-d123-public-routes:1`
  (pluc spawn; OK quiet at HEAD and base), `reg-c07-lexer-columns:15`
  (OK quiet at HEAD and base).
- driver-d2 at BASE (`/tmp/r4p1p-d2-base.log`): 37 errors + 11 failures
  of 50 — the class pre-exists and is far worse off-lane.

## 8. REGISTER PROPOSAL

(You propose, controller applies. Numbering assumes same-stage siblings
may race — the controller owns finals. Verified free at this branch's
fork: no `PAS-26` anywhere in `sections/pascard.md` or STYLE-GUIDE.md;
the pascard tail is PAS-25. Cites SUB-PARAM-1 verbatim law.)

**PAS-26 — Script parameters: the typed `params` header declares LEADING
binders; values come only from the deployment sidecar (SUB-PARAM-1).**

DO — declare script parameters after the locked context binding, one
typed item per parameter, each with its own trailing `;` — the context
first (it is the script's one V3 argument, never a sidecar entry), then
the parameters in declaration order:

```pascard
program FeeGate;
params ctx: PlutusV3.ScriptContext; fee: PaymentKeyHash; deadline: Integer;
plutus v3;
begin
  require(SignedBy(ctx.TxInfo, fee));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, deadline));
  accept
end.
```

Compile with the deployment sidecar — `pascard compile FILE --params
sidecar.json`, the sidecar JSON carrying `{"params":[{"name":"fee",
"data":"<plutus-data cbor hex>"}]}` in declaration order — and deploy the
emitted APPLIED INSTANCE by its own hash (hash-after-apply): `ctx` is the
only remaining binder; the sidecar values are substituted constants.
Parameter types are `PaymentKeyHash` (bytes — the `SignedBy` operand),
`Integer` (the `StartsAtOrAfter` operand), and raw `Data` (the (c)
config carrier; values apply, consuming legs arrive with R4-P2).
Parameter legs compose with each other only. Kind/type spellings resolve
case-insensitively. Without a sidecar the program compiles as the full
curried audit form (`BE-PARAM-AUDIT`), which is NOT deployable.

DON'T — put a value in the source (parameters are sidecar-only, never
inline, never comments — FAM-2); put the context binding in the sidecar
or a parameter before the context (`params fee: PaymentKeyHash; ctx:
PlutusV3.ScriptContext;` and `params ctx: M.ScriptContext; extra;` both
refuse); invent a parameter type outside `PaymentKeyHash`/`Integer`/
`Data` (`fee: Voltage;` refuses `PASC-E2322` naming the set); duplicate a
parameter name or reuse the context's name (`PASC-E2102`); consume an
unknown parameter, an `Integer` parameter through `SignedBy`, or a raw
`Data` parameter through any leg (`PASC-E2323`, located at the use); mix
a parameter leg with a datum-bound, literal, threshold, redeemer,
minting, or always-accept leg (lower refusal — one residual route per
plan); deploy or hash the curried audit form; or let a parameter stand in
for owning-policy identity — a sidecar can configure what a policy
checks, never what the script IS (SUB-PARAM-1).

DON'T counter-example: `params ctx: PlutusV3.ScriptContext; fee:
Voltage;` refuses `PASC-E2322` at the item; `require(SignedBy(ctx.TxInfo,
owner));` with no `owner` declared on the params line refuses
`PASC-E2323` at the operand — both recorded, never written around.

---

*Evidence files this session: `/tmp/r4p1p-fulltest-run1.log`,
`/tmp/r4p1p-fulltest-run2.log`, `/tmp/r4p1p-pins-before.txt`,
`/tmp/r4p1p-pins-after.txt`, `/tmp/r4p1p-routes-before.txt`,
`/tmp/r4p1p-routes-after.txt`, `/tmp/r4p1p-sweep-pascard.jsonl`,
`/tmp/r4p1p-base-wt` (throwaway base worktree, pins + routes + generated
conflicts comparison). All committed evidence is on branch
`family/r4p1p-res01` at the lane HEAD.*
