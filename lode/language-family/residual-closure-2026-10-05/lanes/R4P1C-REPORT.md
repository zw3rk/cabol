# R4-P1/cabol — SCRIPT-PARAMETERS spelling (CBL-41): LANE REPORT

lane: R4P1C (RESIDUAL-CLOSURE 2026-10-05, stage R4-P1)
worktree: `/Users/angerman/Projects/zw3rk/cabol-r4p1c-res01`, branch
`family/r4p1c-res01`, base `0412c7034` (dispatch HEAD), lane HEAD
`67352d85a` (4 lane commits: b4198dccd spelling+CLI, d87c37ff5 tests,
0261b3e5c report, 67352d85a message tightening + committed leaf law;
CORRECTION at review: the branch carried 5 round-1 commits —
7025f719c, the report-HEAD record itself, sits on top of the four
enumerated here).
binding design: `…/R4-parameterization-design/DESIGN-REVIEW.md` §3(iv) +
§4 items 3–4; shared law SUB-PARAM-1 (STYLE-GUIDE.md, committed by
R4-P0); carrier seam `Backend_config.script_params` + `Apply_params`
(R4-P0, carrier deviation accepted there §2).

R1 fix round (2026-10-13, responder to the REVISE review at
`lode/critical-review/residual-closure-r4/r4p1c/REVIEW.md`, fix commit
`8fba337a2`): the review's findings 1–2 were both real and are fixed;
the round-1 text below is kept as history, with the corrections named
here.

- **§2.1's "Zero behavior change for any program without the section,
  proven by the gates in §7" was FALSE as written.** Mechanism: the
  parse-global carrier table `r4p1c_params_by_division`
  (parser.mly:164) is keyed by the `data_division` node VALUE and is
  consumed find-only, never cleared. A bare `DATA DIVISION.` lowers to
  an all-empty-fields record that the OCaml compilers statically
  allocate ONCE per process, so every such division — in this parse or
  the next — shares one physical Hashtbl key. A params-only program
  whose data division is otherwise empty therefore contaminated a
  LATER same-process parse: reproduced at round-1 HEAD through the
  public `cabol batch` route twice — a param-free program's artifact
  gained a phantom `(lam FEE_THRESHOLD_0` leading binder (differs from
  its alone-compile at char 21), and a bare-division MIDNIGHT program
  was refused with a spurious cross-file PARSE-045 pointing at the
  OTHER file's coordinates. The §7 gates are per-process and cannot see
  same-process contamination, which is why they stayed green. The same
  unsoundness would leak after a mid-parse failure (the code comment's
  own scenario); a remove-after-consume alone would not close that.
  FIXED: `r4p1c_reset_params` (Hashtbl.reset) is called from the
  `identification_division` reduction — `program` has a single
  production beginning with that nonterminal, so the reset provably
  runs before the same parse's `data_division` store and before the
  `program` rule consume, for every `Parser.program` caller, covering
  both the successful-parse and mid-parse-failure leaks. Batch
  regression tests added in test_call_cps (the CLI's own path, twice
  in-process): params-then-plain is byte-identical to its
  alone-compile with no phantom binder; params-then-Midnight parses
  clean with no inherited declarations. Both fail on the pre-fix
  sources (verified: exactly the 2 new call_cps + 3 new features tests
  fail there).
- **§3's row "writes to NAME | none — refused" and the CBL-41 draft's
  "never write it" were NOT true at round-1 HEAD.** The write guard's
  catch-all exempted INSPECT and CALL forms: `INSPECT FEE-THRESHOLD
  REPLACING …`, `INSPECT … TALLYING FEE-THRESHOLD FOR <identifier> …`
  and `CALL … RETURNING FEE-THRESHOLD` all compiled exit-0 and rebound
  the parameter binder (TLet target_var / tally_var / result). (The
  TALLYING counter IS reachable — the review's probe spelled a string
  literal in the FOR slot, which the grammar rejects as an
  identifier-only operand.) FIXED: the guard covers all three write
  targets; each refuses located at the statement, exit 1, no artifact;
  reads are unchanged. Three located-refusal tests added in
  test_features. The drafted CBL-41 law is TRUE as written at this
  fix HEAD.
- **§2.3 (batch verb) stands unchanged**: a parameterized program
  batch-compiled today still receives `script_params = []` and emits
  the curried form WITHOUT the audit warning (re-verified at the fix
  HEAD: batch artifact head `(lam FEE_THRESHOLD_0`, zero
  BE-PARAM-AUDIT warnings) — the controller one-liners are still
  wanted at merge.
- Gates re-run serialized at the fix HEAD: build exit 0;
  test_call_cps 252 OK (+2), test_features 63 OK (+3); forced
  full-suite failure-set gate = all 17 recorded base signatures, 0 NEW
  persistent (driver-d2 identities move across two reruns at load
  13–28 — the recorded process-wait flake class; the reg-c07 flake is
  A/B-identical pre/post fix, fails-fails-OK in both configurations);
  route_sweep cabol 154 HOLD / 0 IMPROVE / 0 REGRESS; the five
  locked-fixture shas byte-identical to §4; the five route exits 0;
  menhir conflict audit unchanged (10 s/r + 8 r/r states).

---

## 1. What landed (commits `b4198dccd`, `d87c37ff5`)

The sanctioned cabol parameter spelling, per the dossier sketch, as the
FIRST section of the DATA DIVISION declaring LEADING binders:

```
DATA DIVISION.
SCRIPT-PARAMETERS SECTION.
05 FEE-THRESHOLD USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT USAGE DATA TAG 0.  * ... the ctx record, unchanged
```

- **Parser** (`src/parser/parser.mly`): the section header is matched as
  IDENTIFIER + `expect_keyword "SCRIPT-PARAMETERS"` — a FRESH spelling:
  no identifier could start a data-division section before this lane, so
  every program the form accepts was previously a hard syntax error
  (additive-only by construction; the base behavior probe is in §6).
  Entries are exactly `LEVEL NAME USAGE DATA.` (the non-01 level set;
  `05` canonical per the sketch). Everything else is refused with
  located, code-carrying diagnostics: VALUE / PIC / OCCURS / REDEFINES
  / FIELD-INDEX / MAP-OF / subordinates (detected by COBOL level
  nesting, since the section's entries are flat) / 88-level entries are
  PARSE-043; duplicate names, collisions against every declared name
  (WORKING-STORAGE / LINKAGE records and fields / ledger / witness /
  condition names), and reserved names (CTX, FILLER, CURRENT-* prefix)
  are PARSE-044; an empty section is PARSE-046; the section under
  COMPILER-TARGET. MIDNIGHT-ZKIR-V1 is PARSE-045. The declarations ride
  `program.script_parameters : (string * loc) list` in declaration
  order ([] for every program without the section).
- **CPS** (`src/cps/`): the declared names become the program's LEADING
  entry binders — `params = params @ ["ctx"]` (`transform.ml`,
  final assembly) — the binder-order law: parameters lead, the script
  context the LINKAGE SECTION names stays the FINAL binder (the one
  argument the V3 ledger applies). Each name is data-bound
  (`Utils.mark_data_bound`, declared + uppercase form), so references
  resolve (case-insensitively, `transform_identifier`) to the leading
  lambda binder as RAW Plutus Data, and operand lifting passes them
  through unwrapped like every other USAGE DATA name
  (`lift_identifier_to_data`, `lift_operand_to_data` via is_data_bound,
  the INSPECT TALLYING scalar unions). `var_encodings` maps them to
  `PlutusData`. Any procedure WRITE to a parameter — MOVE / ADD /
  SUBTRACT / COMPUTE / STRING / UNSTRING / SET index or condition /
  PERFORM VARYING / VARYING-MAP / SEARCH VARYING destinations — is
  refused BEFORE lowering with a located diagnostic naming SUB-PARAM-1
  (`transform.ml`, `refuse_script_param_writes`).
- **CLI** (`src/cli_args.ml(i)`, `src/cabol.ml`): `cabol compile --params
  <sidecar.json>` reads the file and binds it against the program's
  declaration through `Apply_params.parse_and_bind` — the exact P0
  sidecar contract; BE-PARAM-* diagnostics surface located (in the
  sidecar file) and the compile exits 1. `--params` is compile-only
  (refused on run/parse/batch/… with a named error) and refused under
  the Midnight target (`BE-PARAM-TARGET`). With NO `--params` on a
  parameterized program the compile succeeds as the CURRIED AUDIT FORM:
  an UNCONDITIONAL `BE-PARAM-AUDIT` warning names the unvalued
  parameters and states the artifact is NOT deployable (audit-honesty
  law: a non-deployable artifact must never look like a plain success).
  A program without the section and no flag is the plain compile —
  `script_params = []`, byte-identical to the pre-lane route.

## 2. Disclosed deviations (read this first)

1. **AST carrier — `program.script_parameters`
   (`src/common/ast.ml{i}`), which the WO's ACL does not list.** The
   mission mandates the dossier sketch (a new preamble section, names in
   declaration order); the parser produces `Cabol_common.Ast.program`,
   so the declaration needs an AST carrier. I exhausted the in-ACL
   carrier space first (root-cause evidence):
   - `data_division.working_storage` — TLet default-init semantics
     (`transform_perf.ml:116 build_var_init_list`), a VALUE-less USAGE
     DATA item already legal today with different meaning;
   - `ledger_storage` / `witness_storage` — Midnight-owned (used by
     `src/midnight/midnight_ir.ml:627`); smuggling would collide with
     legal Midnight sections;
   - `linkage_records` — the ctx-destructuring roles
     (`linkage_role.ml:67 of_records` takes THE single non-skipped 01 as
     ctx); and an extra linkage 01 is ALREADY a hard compile refusal
     today: `01 EXTRA-RECORD.` + SCRIPT-CONTEXT compiles to
     `[LINK004] CARDANO-UPLC-V3 LINKAGE must declare one 01 for the
     ScriptContext argument` (probe run at base `0412c7034`). A
     name-magic discriminator inside LINKAGE would re-interpret a
     currently-refused shape by its name — the exact mutation dossier
     §3 forbids ("the new forms must be fresh spellings");
   - `entry_points` (Midnight entry points), `verification` (must not
     affect UPLC per its own doc), identification/environment strings —
     no honest payload;
   - a parse-global side table was still needed for the grammar→program
     hop (`r4p1c_params_by_division`, keyed by the physical
     `data_division` node, same parse-mutex discipline as the existing
     `qr_source_levels`) because the shared `data_division` ADT has no
     spare field.
   The landed carrier is ONE purely-additive record field on `program`
   (parser.mly builds the only full `program` literal in the tree; no
   other construction site exists). Zero behavior change for any
   program without the section, proven by the gates in §7.
2. **`src/batch_compile.ml` — one mechanical line** (`params_sidecar =
   None` in the batch options literal at :346). Adding the required
   `compile_options` field forces it; semantics-preserving (batch has no
   sidecar wiring — see finding 3). The dispatch extended the ACL to the
   CLI surface the mission wires (`src/cabal.ml`, `src/cli_args.ml`,
   `src/cli_support.ml`, per commit 0412c7034); `batch_compile.ml` is in
   the same P0-report no-FE-diff CLI family (R4P0-REPORT §3 last row
   lists it). Disclosed here for the reviewer.
3. **Batch/run/blueprint do not thread `--params`.** The mission wires
   the compile invocation; the other Cardano verbs are unchanged. A
   SCRIPT-PARAMETERS program batch-compiled today receives
   `script_params = []`, so `check_declared_binders` passes trivially
   and the artifact is the curried form WITHOUT the audit warning — a
   known gap, disclosed (the curried form is not deployable as a V3
   validator: the ledger applies one argument). Proposed one-liners for
   the controller's merge: refuse-or-audit parameterized programs in
   `batch_compile.compile_cardano_file`, and a `--params` refusal on
   run/blueprint (mirroring the existing `--json` command checks).
4. **Undeclared-identifier diagnostic gap (PRE-EXISTING, not this
   lane's).** A source that REFERENCES an undeclared name inside CALL
   USING (e.g. the section deleted but references left) dies at CPS WF
   with `[BE-CPS-WF] Free variable in CPS (compiler bug): FEE-THRESHOLD`
   instead of a user-facing located refusal — reproducible at base with
   any unknown identifier (the identifier-existence unions cover
   IF/INSPECT/ASSERT paths but not CALL args). Backlog item; not fixed
   here (fixing it would move diagnostics on existing refusal shapes
   beyond this lane's scope).

## 3. Semantics table (the new form)

| spelling | meaning | lowering |
|---|---|---|
| `SCRIPT-PARAMETERS SECTION.` | declares the LEADING binders, first DATA DIVISION section | refused under Midnight (PARSE-045); header word is keyword-checked IDENTIFIER |
| `05 NAME USAGE DATA.` (per entry, in order) | one compile-time parameter; declaration order = binder order | leading lambda binder `params = names @ ["ctx"]`; data-bound raw Data; `PlutusData` encoding |
| references to NAME | read the applied sidecar value (compile-time constant) | `TVar <binder>` (`transform_identifier`), case-insensitive to the declared name |
| consumption | the existing data-constr family | `CALL "data-equals"`, `CALL "data-constr-{tag,field-int,field-bytes,field-data}"`, `EVALUATE MATCHING` — all proven at value level (§5) |
| `--params <sidecar.json>` | values, sidecar-only (SUB-PARAM-1) | `Apply_params.parse_and_bind ~declared` → `Backend_config.script_params`; all-valued → APPLIED instance (deployable, hash-after-apply) |
| no `--params` | declared-unvalued audit | curried form + unconditional `BE-PARAM-AUDIT` warning; NOT deployable |
| writes to NAME | none — refused | `refuse_script_param_writes`, located at the statement |
| VALUE / PIC / OCCURS / REDEFINES / FIELD-INDEX / MAP-OF / subordinates / 88 / duplicates / collisions / CTX / FILLER / CURRENT-* / empty section | none — refused | PARSE-043 / 044 / 046, located at the offending entry |

FAM-2 wall: the spelling admits no value in source (VALUE is refused;
the carrier is names + locations only — `ast.ml{i}` doc comments state
the law). The sidecar supplies raw Data only; CBOR Plutus Data has no
function encoding, so the channel cannot carry functions (CC-0238
posture), and nothing derives identity from a parameter — identity
still arrives only from the script context (unchanged lowering;
CURRENT-* names are reserved to the context roles).

## 4. Fixture pins + five route exits (BEFORE and AFTER)

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— identical before and after (`/tmp/r4p1c-pins-before.txt` =
`/tmp/r4p1c-pins-after.txt`, diff empty):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Five route exits — all 0 at base AND at lane HEAD (recorded
`/tmp/r4p1c-routes-before.txt` and re-run after): `cabol parse` /
`pascard parse` / `adabasic parse` / `karda check` / `cardalog check`.

Byte-stable compile check (WO design constraint): the locked cabol
fixture's COMPILE is a recorded refusal — explicit-purpose
`DECISION.md` (line 42, pre-campaign): cabol locked fixture "does not
compile (`TARGET007` on `USAGE BYTE-STRING`)". Verified byte-identical
at base `0412c7034` (throwaway clone, `dune build src/cabol.exe`) and
HEAD — same exit 1, same stderr:

```
base: family_vesting_claim.cabol:36:19: error: [TARGET007] OCTET-VECTOR usage requires COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
head: family_vesting_claim.cabol:36:19: error: [TARGET007] OCTET-VECTOR usage requires COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
```

(their "param lists stay empty trailing-ctx convention": the fixture
carries `script_parameters = []` — asserted in test_features,
`test_sp_params_additive_empty_by_default`.)

## 5. Value-level test evidence (real tails)

`test/test_call_cps.ml` (+12 tests) — through the CLI's OWN path
(parse → CPS → `Apply_params.parse_and_bind` against the parsed
declaration → `Compile.compile_from_cps` → reference CEK on concrete
spending V3 fixtures):

- **The sidecar value IS the verdict**: fee-lock source (body: `CALL
  "data-equals" USING FEE-THRESHOLD 42 RETURNING FEE-OK`), sidecar
  `{"name":"FEE-THRESHOLD","data":"182a"}` (I 42) ACCEPTS;
  `"182b"` (I 43) REJECTS — same source. The reject is the policy's
  own guard: `TError "FEE PARAM MISMATCH"` asserted in the lowered CPS
  (UPLC `error` carries no payload, so the evaluator Failure text is
  generic — asserted at CPS level instead, no weakened gate).
- **Binder order**: OWNER-PKH (byte string `49 6f…68` = "owner-pkh") +
  FEE-THRESHOLD (I 42), body checks both via data-equals → ACCEPTS in
  declaration order; the SWAPPED sidecar is a hard located refusal:
  `sp.sidecar.json:… error: [BE-PARAM-NAME]` (asserted, file-located).
- **CONSTR parameter through the existing family**:
  `CALL "data-constr-field-int" USING CONFIG-RECORD 0 RETURNING
  MIN-DEPOSIT`, sidecar Constr 0 [I 100] (`d879811864`) accepts at the
  floor; [I 99] (`d879811863`) rejects below it.
- **Determinism / hash-after-apply**: same (source, sidecar) twice →
  byte-identical `uplc_text`, equal `build_fingerprint`, equal
  `params_digest`; fee 42 vs 43 → different fingerprint AND digest;
  `params_names = ["FEE-THRESHOLD"]`, mode `Params_applied`.
- **Applied instance shape**: text starts `(program 1.1.0\n(lam ctx` —
  exactly the context binder remains; no unsubstituted FEE binder.
- **Audit honesty**: no sidecar → `Params_audit` stamped, `lam
  FEE_THRESHOLD` kept curried, `BE-PARAM-AUDIT` warning present in
  diagnostics (and printed unconditionally by the CLI — real CLI tail:
  `warning: [BE-PARAM-AUDIT] declared-unvalued script parameters
  [FEE-THRESHOLD]: the emitted curried audit form is NOT deployable —`).
- **Additive at the seam**: the same source minus the section (and its
  references) → `script_params_info = None`.
- Suite tail: `Ran: 250 tests in: … OK` (was 238 pre-lane; 0 existing
  tests modified).

`test/test_features.ml` (+17 tests): the declaration carries ordered
(name, loc) pairs (entry line 8, name column asserted exactly); empty
by default; and every malformation is a code-carrying located refusal —
VALUE / PIC / OCCURS / subordinate (level-nesting leaf law) / 88-level
→ PARSE-043 at the entry's own line/column; duplicate /
WORKING-STORAGE-collision / LINKAGE-collision / CTX / CURRENT- →
PARSE-044; empty section → PARSE-046; Midnight target → PARSE-045;
header typo → PARSE-001 naming `Expected SCRIPT-PARAMETERS`; `MOVE 7 TO
FEE-THRESHOLD` → located Transform_error naming SUB-PARAM-1 and
"compile-time constant" at the statement (line 21, column 4 asserted).
Suite tail: `Ran: 60 tests in: … OK`.

Real CLI tails (compiled binaries, this session):

```
$ cabol compile fee_lock.cabol -o fee42.uplc --params fee42.json
CPS optimizations: 3 substitutions
Wrote /tmp/r4p1c-probe/fee42.uplc            # contains (con data (i 42)); fee43 contains (i 43)
$ cmp fee42.uplc fee42b.uplc                  # same sidecar, second run
DETERMINISM: byte-identical
$ cabol compile … --params wrong.json
wrong.json:1:28: error: [BE-PARAM-NAME] sidecar parameter 0 names unknown parameter WRONG; the artifact declares: FEE-THRESHOLD   (exit 1)
$ cabol compile … --params extra.json
extra.json:1:9: error: [BE-PARAM-ARITY] sidecar carries 2 parameter value(s) but the artifact declares 1: FEE-THRESHOLD          (exit 1)
$ cabol compile … --params badhex.json
badhex.json:1:36: error: [BE-PARAM-DATA] sidecar parameter 0 (FEE-THRESHOLD) is not Plutus Data CBOR: Plutus Data CBOR byte 0: invalid hexadecimal digit  (exit 1)
$ cabol parse with_value.cabol
error: [PARSE-043] …:8:10 Script parameter FEE-THRESHOLD: … VALUE has no parameter spelling — parameter values come only from the deployment sidecar at compile time, never from source text  (exit 1)
$ cabol parse typo.cabol
error: [PARSE-001] …:7:7 Expected SCRIPT-PARAMETERS, got SCRIPT-PARAMETER  (exit 1)
$ cabol compile move_param.cabol
…:34:11: Script parameter FEE-THRESHOLD is a compile-time constant (SUB-PARAM-1: …) … never write it. Compute into a WORKING-STORAGE item instead.  (exit 1)
$ cabol run … --params fee42.json
Error: --params is only valid with the compile command …  (exit 1)
```

## 6. Gates

- **Build**: `DUNE_CACHE=enabled direnv exec . dune build -j 1` — exit 0
  at lane HEAD (serialized throughout; menhir conflict count unchanged:
  10 s/r + 8 r/r states, the documented audit numbers).
- **Full-suite failure-set gate** (`DUNE_CACHE=enabled direnv exec .
  dune test -j 1 --force`, 406 suite summaries, `/tmp/r4p1c-fulltest-run1.log`):
  **exactly the 17 base signatures reproduce** (`/tmp/r4p1c-sigs-run1-norm.txt`
  ⊇ base, diff-superset below), plus contended-timing flakes the rerun
  discriminates (load average 16–24 during the window — the recorded
  flake classes):
  - `driver-d2:{3,8,9,11,12,13,15,16,17,18,28,32,36,37,47}`,
    `driver-d3:{15,19}` — the family-driver process-wait class
    (`timed out waiting for …/child.pid`; 1-second route timeouts).
    Identities VARY run-to-run (rerun gave `:49,:33,:28`; P0's reruns
    gave `:33,:38,:18,:32,:29,:17`) — the class, not the identities, is
    the signature; R4-P0 PROVED it fails at base under contention
    (R4P0-REPORT §7). `driver-d3` passes on rerun.
  - `pluc-contained:7`, `adabasic-rb01:0` — `confirm_spawned_session…
    No such process` (process-spawn flakes); PASS on rerun.
  - `tooling-cli:5` (karda determinism), `reg-c07-lexer-columns:15` —
    PASS on rerun (`Ran: 12 … OK` / `Ran: 17 … OK`).
  - **0 NEW persistent signatures.**
- **Route sweep**: `python3 scripts/test/family/route_sweep.py --langs
  cabol --out /tmp/r4p1c-sweep-cabol.jsonl` →

  ```
  sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
    cabol   HOLD 154  IMPROVE   0  REGRESS   0
  ```
- **Fixture pins + route exits**: §4 — unchanged.

## 7. Per-class verdict / dispositions

Dispositions N/A per the WO (no coverage rows owned this wave; no
artifacts rewritten; the 154 cabol rows HOLD their recorded states, and
the 516 accepted corpus rows were never touched).

The spelling itself is `shipped`: sanctioned form, wired end-to-end,
value-level proven. What the spelling does NOT yet carry (recorded, not
hidden): `numeric relational operators directly on a parameter` lower
through the generic data-bound path (no auto-unwrap) — the sanctioned
consumption is the data-constr family per the dossier, and the register
text below pins exactly that; a threshold-style `>=` on a raw integer
parameter needs an explicit `data-constr-field-int` on a Constr value or
a future sanctioned unwrap (extensible later additively).

## 8. Findings, uncertainties, disclosed limitations

1. §2 deviations 1–4 (AST carrier file, batch literal line, verb wiring
   scope, pre-existing CALL-arg identifier gap).
2. Case handling: references resolve case-insensitively to the declared
   binder, and the data-bound registry is marked for the declared and
   uppercase forms (the registry itself is exact-string, the same
   exposure as the existing WS USAGE DATA marking — mixed-case
   references to a mixed-case declaration behave like the existing WS
   equivalent; COBOL sources here are conventionally uppercase).
3. Two distinct COBOL names can sanitize to one UPLC binder
   (`A-B` vs `A_B`) — the structural validator would catch the capture;
   not special-cased (COBOL names are hyphenated by convention).
4. Host contention during the gate window (load 16–24) made suite
   timings inconclusive per the host-load law; all correctness gates
   above are timing-independent, and every flake identity was rerun.
5. USAGE.md is not in the lane's write scope; the proposed USAGE text
   for the controller merge: under `compile`, add
   `--params FILE — compile-time script parameters sidecar (SUB-PARAM-1):
   {"params":[{"name":"…","data":"<cbor hex>"}]}; values apply to the
   SCRIPT-PARAMETERS SECTION declarations; the applied instance is the
   deployable artifact`.

## REGISTER PROPOSAL

(You propose, controller applies. Numbering: **CBL-41** — verified free
at my fork: `sections/cabol.md` tail is CBL-40 (XC-cabol, merged);
`CBL-41` has zero hits in STYLE-GUIDE.md / sections/cabol.md. Siblings
may race; controller assigns finals. Cites SUB-PARAM-1.)

---

**CBL-41 — A script parameter is declared in the SCRIPT-PARAMETERS
SECTION as a leading Data binder; its value is deployment sidecar
configuration applied at compile time, never source text.**

> **CBL-41 — The SCRIPT-PARAMETERS SECTION (first section of the DATA
> DIVISION) declares one leading binder per entry, spelled `LEVEL NAME
> USAGE DATA.` (05 canonical; 02–06/77 accepted), in declaration
> order.** Parameter binders lead the compiled entry: the remaining
> final binder is the script context the LINKAGE SECTION names. A
> parameter is a compile-time constant: procedures read it as raw
> Plutus Data through the data-constr family (`data-equals`,
> `data-constr-tag`, `data-constr-field-{int,bytes,data}`, `EVALUATE
> MATCHING`) and never write it. Its value comes ONLY from the
> deployment sidecar at compile time (`cabol compile --params
> <sidecar.json>`, SUB-PARAM-1): unknown, missing, duplicate,
> out-of-order names and count mismatches are hard errors; with no
> sidecar the compile emits the curried audit form, which is NOT
> deployable — the APPLIED instance is the only deployable artifact and
> its hash (hash-after-apply) is the deployment hash. Parameter names
> must be fresh (no WORKING-STORAGE/LINKAGE/condition-name collision,
> no CTX/FILLER/CURRENT-*); VALUE, PIC, OCCURS, REDEFINES,
> FIELD-INDEX, MAP-OF, subordinates, and condition-name entries have no
> parameter spelling. Parameters are deployment configuration only:
> the channel carries Data only, never functions, and never stands in
> for owning-policy identity — policy ids, key hashes, and script
> hashes still arrive only from the script context (FAM-2 unchanged;
> identity literals remain unsanctioned in source AND sidecars).
>
> DO:
>
> ```cobol
> DATA DIVISION.
> SCRIPT-PARAMETERS SECTION.
> 05 FEE-THRESHOLD USAGE DATA.
> LINKAGE SECTION.
> 01 SCRIPT-CONTEXT USAGE DATA TAG 0.  *> …
> PROCEDURE DIVISION USING SCRIPT-CONTEXT.
> CLAIM.
>     CALL "data-equals" USING FEE-THRESHOLD 42 RETURNING FEE-OK.
>     IF FEE-OK IS EQUAL TO 1 ACCEPT ELSE REJECT END-IF.
> ```
>
> ```json
> {"params": [{"name": "FEE-THRESHOLD", "data": "182a"}]}
> ```
>
> → `cabol compile contract.cabol --params fee.json` emits the applied
> instance `λctx. … (con data (i 42)) …`, deployed BY ITS OWN HASH,
> `params_digest` recorded in the envelope.
>
> DON'T: spell a value into the declaration (`VALUE` is refused — that
> is the FAM-2 placeholder mutation); deploy or hash the curried audit
> form; MOVE/COMPUTE into a parameter (refused — it is a compile-time
> constant); name a parameter CURRENT-* / CTX or after an existing data
> name; apply the sidecar out of declaration order (BE-PARAM-NAME); or
> let a parameter configure what the script IS rather than what it
> checks.

---

*Evidence files this session: `/tmp/r4p1c-fulltest-run1.log` (full
capture), `/tmp/r4p1c-sigs-run1-norm.txt` (signature set),
`/tmp/r4p1c-d2-rerun.log`, `/tmp/r4p1c-sweep-cabol.jsonl`,
`/tmp/r4p1c-pins-{before,after}.txt`, `/tmp/r4p1c-routes-before.txt`,
`/tmp/r4p1c-{base,head}-compile.log` (fixture refusal comparison).
All committed evidence is in the worktree at lane HEAD.*
