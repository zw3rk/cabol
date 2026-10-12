verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r4 P1 lane review, fresh context)

Lane R4P1A (adabasic parameter spelling, ABA-35), worktree
`/Users/angerman/Projects/zw3rk/cabol-r4p1a-res01`, branch
`family/r4p1a-res01`, diff range
`0412c7034673b1c1d9fa3e3fd0172cb743471b91..HEAD` (5 commits, HEAD
`e31e22386`). Reviewed against `work-orders/COMMON-LAWS.md`,
`work-orders/WO-R4P1A.md`, STYLE-GUIDE SUB-PARAM-1 (:2129), and the
R4-P0 seam. Every check below was executed by me in this session unless
marked "not run".

## The claimed outcome is TRUE: shipped, with applied-instance value semantics

- Lane suite rerun by me: `DUNE_CACHE=enabled direnv exec . dune exec
  test/adabasic/test_r4p1a_params.exe` → `Ran: 19 tests in: 0.51
  seconds. OK`, exit 0 — matches report §4.
- The sidecar value provably IS the instance's constant, through the
  real CLI + reference evaluator (`adabasic_main.exe eval`, temp
  sources/sidecars under /tmp/r4p1a-review):
  - sidecar A (Owner=B "owner-k1", Floor=I 1000): `owner-k1` @2000 →
    `eval: accept (Success(unit)) mode=residual`, exit 0; `intruder`
    @2000 → `reject (Failure("error term"))`, exit 2;
  - sidecar B (Owner=B "owner-k2", Floor=I 9000) REVERSES both at the
    same transactions: `owner-k1` @2000 → reject; `owner-k2` @9500 →
    accept. Not a source-text or structural smoke: the verdict flips
    with the sidecar bytes alone.
- Applied artifact shape: emitted UPLC opens
  `(program 1.1.0 (lam ctx_2 …` — one leading binder, the context;
  `params_mode = Params_applied`, `params_names = ["Owner";"Floor"]`
  asserted in suite test and stamped by the backend
  (src/backend/compile.ml:541-555, untouched by this lane).

## SUB-PARAM-1 end-to-end (all verified by me)

- **hash-after-apply**: same sidecar compiled twice → `cmp` clean
  (byte-identical .uplc); sidecar A vs B → different bytes → different
  `build_fingerprint` (= `fingerprint_of uplc_text`,
  src/backend/compile.ml:253,563); applied vs unapplied differ. Suite
  additionally asserts equal/unequal `params_digest`.
- **audit form never accepts**: compile without `--params` exits 0
  (warning-only) emitting the curried form
  `(lam Owner_0 (lam Floor_1 (lam ctx_2 …` with the exact
  `BE-PARAM-AUDIT` warning; `eval` on it → `reject
  (Success(<closure>))` exit 3 — never unit success (pre-existing eval
  exit law, src/adabasic/adabasic_main.ml:793-796).
- **DATA-only channel**: sidecar values decode exclusively through
  `Cabol_kernel.Plutus_data_cbor.decode_hex`
  (src/backend/apply_params.ml:189-200); no function channel. FAM-2
  posture intact: the parameter configures what the policy CHECKS
  (`TRANSACTION_SIGNED_BY(Owner)`), identity still arrives from the
  script context; no identity-literal surface added (register DON'T
  restates the wall).
- **binder-order law**: declared names are the leading CPS binders,
  `ctx` final (`Builder.program ~params:(parameter_names @ ["ctx"])`,
  src/adabasic/basic_context_residual.ml:630-637); the backend's
  `check_declared_binders` BE-PARAM-BINDER refusal surfaces through
  the FE route (suite: ABAS-CTX-BACKEND embedding "BE-PARAM-BINDER").
- **located BE-PARAM-\* refusals through the CLI** (my runs, all
  exit 1, locations in the sidecar file): unknown name →
  `BE-PARAM-NAME …:1:25`; out-of-order → `BE-PARAM-NAME …:1:26`;
  missing entry → `BE-PARAM-ARITY`; nothing-to-bind on a param-free
  source → `BE-PARAM-ARITY`; non-hex → `BE-PARAM-DATA …:1:26`;
  malformed JSON → `BE-PARAM-SIDECAR …:1:0`; unreadable →
  `ABAS-PARAM-SIDECAR-IO` naming the path; sidecar on a factory-route
  source → `ABAS-PARAM-SIDECAR-SCOPE` (fail-closed, never silently
  ignored; src/adabasic/adabasic_canonical_cli.ml:1569-1591,
  :1741-1752).

## Dimension A — law compliance: PASS

- Diff touches ONLY `src/adabasic/` (8 files), `test/adabasic/` (4
  files), and the report — exactly the WO ACL. No corpus ledgers, no
  register files, no USAGE.md, no fixtures (`git diff --stat` full
  range inspected).
- Fixture pins: `shasum -a 256` of all five
  `test/family/locked_fc01/family_vesting_claim.*` at HEAD ==
  base-commit blobs == report §6 values (byte-identical).
- Five locked-fixture route exits at HEAD all 0 (`_build/install/
  default/bin/{cabol,pascard,adabasic} parse`,
  `{karda,cardalog} check`).
- Pinned-test changes are disclosed capability flips, both verified:
  1. `test/adabasic/test_qr_route_landing.ml:312-355` — the pinned
     refusal of purpose-line CONTEXT+PARAMETER was superseded BY this
     wave (that exact shape is the sanctioned spelling). The flip
     replaces it with STRONGER positive assertions (count, declaration
     order [Owner; Floor], context kept) and keeps the refusal
     assertions on both still-refused shapes — pre-lock
     `CONTEXT … AS SCRIPTCONTEXT` prefix and mid-body PARAMETER —
     with the identical code ABAS-E2101 and identical message needle.
     Suite rerun: 11 tests OK.
  2. `test_adabasic_installed_api.ml` digest re-pins
     (adabasic_canonical_cli.mli → 4fb558e8…,
     basic_context_residual.mli → 4c562c4d…): I md5'd the current
     sources — both match exactly; all other pins (adabasic.mli,
     basic_check.mli, basic_check_reduction.mli,
     adabasic_contract_install.mli, syntax_parser.mli c87bcc28…)
     unchanged and matching. Additive-convention re-pin class
     (optional `?script_params*` params only), disclosed in report
     §5.2 with the inherited syntax_ast staleness explicitly left
     alone (controller-booked).
- No attribution trailers (`git log %(trailers)` empty), plain author
  identity, no push (`git for-each-ref refs/remotes` empty), worktree
  clean.

## Dimension B — outcome honesty + gates: PASS

- **Failure-set gate (the ask's command)**:
  `DUNE_CACHE=enabled direnv exec . dune test -j 1` (serialized, full
  project) → exit 1 with failing signature set extracted from the log:
  **exactly the 17 base signatures, 0 NEW, 0 missing** (sorted-set diff
  vs `base-test-failures.txt` empty; md5 of both sorted sets
  ddb934015067acaa2b38540fdf2c7b6c). Note: my run was partially served
  by dune's cache (dune never caches failures — every failing test
  re-executed); no driver-d2 / reg-c07 flake appeared in my run, so no
  A/B discrimination was needed.
- **Additive-only A/B at base** (throwaway worktree at 0412c7034,
  built, removed after): all **124** corpus `.abas` files under
  `examples/corpus-idiomatic/cardano-2026-08-29/` compile with
  **identical exit codes** base vs HEAD (all refused at both — the
  adabasic corpus rows are parse-route rows); locked-fixture compile
  refusal byte-identical after worktree-path normalization (same code
  ABAS-E2218, same 10:43 location, same message); a param-free
  datum-WITH source (claim source with PARAMETER lines stripped)
  refused identically at base and HEAD (ABAS-E2204 undefined name —
  the new bare `WITH DATUM` nest admission at
  basic_context_residual.ml:103-110 is gated on `parameters <> []`,
  so param-free shapes keep the old refusal); factory-route artifact
  byte-identical.
- **Route sweep**: `python3 scripts/test/family/route_sweep.py --langs
  adabasic` → `154 rows HOLD 154 IMPROVE 0 REGRESS 0` — matches
  report §7 and the WO's 154-row constraint.
- **Orphaned processes**: `ps -axo pid,etime,command | grep
  '[t]est_driver'` — the only live `test_driver_d3.exe` has cwd in
  the SIBLING worktree `cabol-r4p1l-res01` with a LIVE parent
  (`dune test -j 1 --force` running there now); **no orphaned
  processes from THIS lane's scratch runs**.

## Dimension C — implementation correctness: PASS

Full code diff read. Fail-closed posture holds on every new path:
- Parser: the CONTEXT/PARAMETER mutual exclusion is lifted ONLY for
  the canonical purpose-line form (`parameters_allowed` when
  `prefix_context = None && context = Some _`,
  src/adabasic/syntax_parser.ml:1391-1409); pre-lock prefix form and
  mid-body PARAMETER keep the exact old refusal.
- Checker: new located ABAS-E2307 (name in the generators' reserved
  `a4g_` space — binder-capture guard, case-insensitive prefix,
  located at the name; src/adabasic/basic_check.ml:41-48,1826-1843);
  suite asserts code + line 5.
- Lowering: one fail-closed unBData/unIData decode per parameter with
  the datum-field element law; types outside
  Integer/ByteString/PaymentKeyHash/PosixTime/Lovelace/TxId are
  located ABAS-CTX-CORE refusals at the PARAMETER line (suite: BOOLEAN
  → line 8); multi-validator contracts still hit e2401 before any
  parameter dispatch; `Backend_input.purpose = None` for parameterized
  programs verified safe — `grep` shows zero `.purpose` reads in
  src/backend/compile.ml (Purpose_gate consumers are all pascard FE
  routes), and the Spending gate rides the fragment's named-ctx
  `guard_spending_datum_constr`.
- CLI: `--params` requires a value, rejects duplicates, compile+eval
  only; the pre-lane route chain is untouched and unreachable for
  parameterized CONTEXT validators (dispatch precedes it).

## Dimension D — test quality + report honesty: PASS

- 19 value-level tests, all real semantics (reference evaluator
  verdict flips, byte/digest determinism, audit never-accept, located
  refusals with file/line asserts); no structural smoke.
- Report claims cross-checked against the diff and my reruns — every
  checked claim is true (verdict matrix, warning text, codes,
  locations, exits, sweep, gates). Disclosed limitations verified
  true and scoped: types surface-only in P1 (runtime fail-closed on
  shape mismatch — dossier open-question-2 posture); parameterized
  spelling owns exactly the datum-WITH body composition; `--params`
  not wired on `cost`/`contract` CLI (cost of a non-deployable
  artifact would mislead; `contract` yields the honest audit form);
  USAGE.md outside ACL flagged for the controller merge.
- REGISTER PROPOSAL present, drafted **ABA-35** citing SUB-PARAM-1
  with DO/DON'T. Register tails verified by me: fork 0412c7034 and
  controller HEAD affc708fe both tail ABA-34 (and CBL-40, PAS-25,
  KRD-28, CLG-27); `git grep ABA-35 affc708fe -- <register>` → free.
  No collision. (Note: the register file is
  `sections/adabasic.md`, not the `.md.md` spelling in the dispatch
  text.)

## Sibling-lane ACL excursion rulings (requested by this review's charter)

1. **R4P1C `src/common/ast.ml{i}` carrier + `src/batch_compile.ml`
   one-liner — ACCEPT.** The diff adds exactly one record field
   `script_parameters : (identifier * loc) list` (names + locations,
   never values — SUB-PARAM-1-conformant carrier; `[]` for every
   param-free program) and the forced `params_sidecar = None`
   initialization in batch (no behavior change). The WO ACL
   (src/parser/, src/cps/, …) genuinely has no carrier space for a
   program-level section; the lane's report documents the exhaustion
   and discloses both files. Additive-only holds.
2. **R4P1C `src/cabol.ml` + `src/cli_args.ml{i}` CLI trio — ACCEPT.**
   The diffs are exactly the `--params` sidecar wiring (compile-verb
   guard, `Apply_params.parse_and_bind` seam, Backend_config
   threading) — the mission's "CLI flag exposure is THIS wave's to
   wire per the P0 realignment". Sanction verified at the fork commit
   0412c7034, whose message extends the R4P1C ACL to
   `src/cabal.ml, src/cli_args.ml, src/cli_support.ml`. FINDING
   (Low, controller bookkeeping, not a worker violation): the
   WO-R4P1C.md ACL TEXT still does not name them at the fork NOR at
   controller HEAD affc708fe (the re-gate commit claiming "the WO ACL
   text now actually extended" changed only WO-R4P1L.md and the
   review workflow). Reconcile the WO text at merge so no future
   worker reads a narrower ACL than the controller granted.
3. **R4P1P `examples/pascard/ox_e10_parse_api_client.ml` one-line
   pin — ACCEPT.** The in-ACL gate test `test_ox_e10_installed_client`
   (test/pascard/dune:270) compiles this out-of-ACL example client
   against the INSTALLED API; the pin adds the
   `?params_sidecar:string * string` annotation line so the signature
   witness matches the additively extended installed surface
   (pascard.mli:801+). Same additive-convention class as digest
   re-pins; disclosed as the report's §6 item 1 excursion.
4. **R4P1L root `Makefile` + `test/golden/params/
   cardalog_min_total_25.{uplc,sidecar.json}` — ACCEPT, with a Minor.**
   The Makefile diff adds exactly the mechanical golden
   check/regenerate targets (`test-r4p1l-params-golden` /
   `update-r4p1l-params-golden`, mirroring the pre-existing R4-P0
   pair) — the COMMON-LAWS "Value-level tests" mandated class
   ("Regenerate goldens mechanically (Makefile targets), never
   hand-edit"); the goldens are NEW files (no fixture weakened, no
   compiler surface touched), and the excursion is
   controller-recorded in WO-R4P1L.md's "Disclosed excursion" section
   at affc708fe. **Discrepancy ruled on explicitly**: the report's §1
   heading (line 30) claims "all inside the ACL: src/cardalog/,
   test/cardalog/, report" while the same report's lines 24, 204-206,
   233-234, 324, and 493-494 list the Makefile and committed goldens.
   The heading overstates; the excursion is nonetheless disclosed
   repeatedly and controller-recorded, so this is a wording defect to
   fix in the merge (correct the §1 heading), not a hidden limitation.

## Findings summary

1. **[Low, controller bookkeeping]** WO-R4P1C.md ACL text never named
   the CLI trio the fork-commit message granted (verified at 0412c7034
   and affc708fe); reconcile at merge. Evidence: commit messages of
   0412c7034/affc708fe vs `git show <rev>:…/WO-R4P1C.md` ACL section.
2. **[Low, merge touch-up]** R4P1L report §1 heading (line 30)
   "all inside the ACL" contradicts its own line 324; fix the heading
   at merge. Excursion itself is properly disclosed + recorded.
3. **[Low, disclosed, controller follow-up]** USAGE.md has no
   `--params` row for adabasic compile/eval (outside this lane's
   ACL; report §5.5 flags it; CLI help text updated in-lane).
4. **[Info, disclosed]** Parameter types are surface-only in P1
   (sidecar Data shape checked fail-closed at runtime, not compile
   time); binder-capture surface narrowed by ABAS-E2307 +
   duplicate-binding law + CPS well-formedness. Acceptable and
   disclosed.
5. **[Info]** My failure-set gate run was partially cache-served
   (dune never caches failures; all 17 failing tests re-executed);
   the worker's `--force` capture and my run agree on the signature
   set.

No REJECT-grade issue found: no silent acceptance, no weakened
assertion, no identity-carrying sidecar, no hidden limitation, no
out-of-ACL write in THIS lane.

## Checks I ran (commands and outcomes)

- `git diff --stat 0412c70..HEAD` — ACL-conformant file set.
- `DUNE_CACHE=enabled direnv exec . dune build -j 1` — exit 0.
- `… dune exec test/adabasic/test_r4p1a_params.exe` — 19 tests OK.
- `… dune exec test/adabasic/test_qr_route_landing.exe` — 11 OK.
- `… dune exec test/adabasic/test_adabasic_installed_api.exe` — 34
  ran, 3 failures = inherited {0,1,8} syntax_ast stale pins only.
- `… dune test -j 1` — 17/17 base signatures, 0 NEW (set-diff empty).
- `adabasic_main.exe compile/eval` matrix — verdict flips, exit
  codes 0/2/3, audit warning, byte-identical/different artifacts.
- `shasum -a 256` fixtures HEAD vs base — identical.
- Five route exits at HEAD — all 0.
- `route_sweep.py --langs adabasic` — HOLD 154 / 0 / 0.
- Corpus A/B (124 .abas, base worktree) — exit-identical; sample
  refusals and the factory artifact byte-identical.
- Register tail greps at fork + controller HEAD — ABA-35 free.
- `ps` orphan sweeps — none from this lane.

Not run: none of the ask's named checks were skipped.
