verdict: ACCEPT
reviewer: GLM-5.3 (residual-closure r4 P1 lane review, fresh context)
date: 2026-10-12
scope: lane R4P1P (pascard PAS-26 parameter spelling on the SUB-PARAM-1
seam), worktree `/Users/angerman/Projects/zw3rk/cabol-r4p1p-res01`, branch
`family/r4p1p-res01`, diff range `0412c7034673b1c1d9fa3e3fd0172cb743471b91..HEAD`
(5 commits: `a3e6517f2` surface, `79bd77bfb` seam+CLI, `4797c6938` value-level
tests, `cda9ef181` install-client pin, `73b012732` report), against
`WO-R4P1P.md`, `COMMON-LAWS.md`, the BINDING design
(`R4-parameterization-design/DESIGN-REVIEW.md` §2a(i)/(iv) pascard sketch +
§4 items 3-4) and the committed shared law SUB-PARAM-1
(`corpus-translation-2026-09-17/STYLE-GUIDE.md:2129ff`). The author was a
GLM-5.3-Flash worker; I had no access to its reasoning and re-derived every
checkable claim by running the real routes myself.

## Verdict summary

The claimed outcome — **PAS-26 shipped** with applied-instance value
semantics — is TRUE. Every load-bearing claim in the report reproduced under
my own runs: the lane's 22-case value-level suite is green (directly, under
dune, and inside a full `--force` gate); the sidecar value flips the verdict
through the reference evaluator; hash-after-apply, determinism, audit-form
honesty, DATA-only channel, FAM-2 posture, the binder-order law, and the
located `BE-PARAM-*`/`PASC-E23xx` refusals all verified end-to-end through
the CLI and the library seam. The failure-set gate passes with 0 NEW
signatures. The one disclosed ACL excursion (the ox-e10 install-client pin)
is a sanctioned additive-convention capability flip and is ruled ACCEPT
below, as are the sibling-lane excursions the dispatch asked me to rule on.
Findings below are LOW/INFO; none is REVISE-grade.

## Findings (numbered, severity, evidence)

1. **[LOW] The bare `Pascard.compile_program` route skips the audit warning
   for declared-but-unvalued parameters.** `product_compile.ml:459-527`
   passes `declared_params` into `compile_cardano_plan` (so the CPS program
   gets its leading binders) but never threads the declaration into
   `config.Backend_config.script_params` (unlike `compile_parsed_source`,
   which threads `declared_unvalued_params` at `product_compile.ml:535,566-
   575`). A hand-built `Ast.program` with `script_params` + a
   `Cardano_signed_by_param` leg through this library-only route therefore
   compiles to the curried form with NO `BE-PARAM-AUDIT` warning and
   `script_params_info = None` (compile.ml:325 skips the 3b binder check and
   the 3c warning when `declared = []`; compile.ml:542 stamps `None`). All
   product routes (CLI `--params`, `compile_file`, `compile_source`,
   `pascard eval`) warn correctly — I verified the warning through the CLI —
   and the bare route can never APPLY values (no sidecar channel), so no
   silent application is possible; the artifact is still structurally the
   non-deployable curried form. Not disclosed in the report (§6 items 4-5
   disclose adjacent routes). Fix suggestion for the controller: thread
   `declared_unvalued_params` in `compile_program` the same way, or document
   the bare route's posture.

2. **[LOW] Comment inaccuracy in `Datum_bound.compile_params`.**
   `datum_bound.ml:109` says the decode wrappers are "outermost-first in
   declaration order", but `datum_bound.ml:130`
   (`wrap_signer (wrap_validity legs_term)`) always puts the signer decode
   outermost regardless of declaration order. Behavior is correct either way
   (each decode reads its own binder name; the fail-order property — bytes
   refusal before int decode — is what the comment actually wants; the
   binder-order LAW itself is declaration order via
   `params:(declared @ ["ctx"])` at datum_bound.ml:127 and is checked by the
   backend at compile.ml:319-331). Cosmetic only.

3. **[INFO] The lane's suite has no source-level mixed-leg (parameter leg +
   datum-bound leg) composition-refusal case.** The report (§2 composition
   law) and the register DON'T both claim the refusal; I verified it myself:
   a locked program with `fee: PaymentKeyHash;` + an in-file-record datum leg
   refuses `PC-LOWER] PasCard lower: script-parameter requirements compose
   with each other only (…)` (lower.ml:1072-1088). Minor coverage gap, claim
   true.

4. **[INFO] Diagnostic-position drift on one still-rejected invalid shape.**
   `params ctx: PlutusV3.ScriptContext; fee: PaymentKeyHash` (typed item
   missing its trailing `;`) refused `PASC-E2001` at `2:40` at base and at
   `3:1` at HEAD — the extended grammar consumes further before failing.
   The program stays rejected on both sides (additive law intact: "a
   program that was rejected stays rejected"); no test pins that position
   (full gate green). Four other adversarial params-line shapes
   (`params ctx; fee: PaymentKeyHash;`, `params a; b;`,
   `params fee: PaymentKeyHash; ctx: PlutusV3.ScriptContext;`,
   `params ctx: M.SC; extra;`) refuse byte-identically at base and HEAD.

5. **[INFO / operational] The worker-disclosed stale-cmx shared-cache poison
   (report §5) is real and persists.** During my verification,
   `DUNE_CACHE=enabled` builds repeatedly fetched a poisoned
   `dune__exe__Pascard_main.cmx`/`cabol_pascard.cmxa` pair (inconsistent
   `Cabol_pascard__Product_compile` interface) — it hit my first build, a
   mid-`dune-test` sub-build, and a scoped stanza build. Every
   `DUNE_CACHE=disabled` build was green (full `@default`, `@install`,
   `@runtest`, and the scoped stanzas). The committed SOURCE is
   self-consistent; the poison lives in the shared dune cache from the
   worker's disclosed edit/build race. **Controller action for the merge
   gate: heal with `DUNE_CACHE=disabled direnv exec . dune build -j 1`
   (and `@install`) before the full gate, or evict the cache entries** —
   exactly the disclosure the report makes at §5.

6. **[RULING — ACCEPT] R4P1P's disclosed ACL excursion:
   `examples/pascard/ox_e10_parse_api_client.ml` one-line pin.** Grounds
   verified: the in-ACL gate test `test/pascard/test_ox_e10_installed_client.ml`
   copies this exact client (`:22-23`, `:131`) and compiles it against the
   INSTALLED facade with `ocamlfind ocamlopt -package cabol.pascard`
   (`:146`); the client's type annotation pins `Pascard.compile_source`'s
   signature, which the mission itself extends ("the frontend's compile
   invocation accepts the sidecar flag", WO-R4P1P.md:18-19; the
   `?params_sidecar:(string * string)` label at pascard.mli:804). The diff
   adds exactly the one annotation line plus a doc comment
   (ox_e10_parse_api_client.ml:113-116) — the additive-convention pin class:
   the pinned surface (the extended signature) is kept exactly, nothing
   deleted or weakened. The gate is green with a fresh `@install` (I ran it:
   `Ran: 1 tests … OK`). Disclosed in report §6 item 1 with grounds and a
   follow-up option. Within COMMON-LAWS Additive-only (the pin test was
   never modified — the client it compiles was).

7. **[RULING — ACCEPT, with a controller bookkeeping caveat] R4P1C's
   disclosed ACL excursions: `src/common/ast.ml{i}` carrier +
   `src/batch_compile.ml` one-liner + `src/cabol.ml`/`src/cli_args.ml{i}`
   CLI trio.** Content: the ast.mli carrier adds only
   `script_parameters : (identifier * loc) list` — names + locations, never
   values, SUB-PARAM-1 compliant (the CABOL program record lives outside the
   lane's ACL; in-ACL carrier space exhausted); `batch_compile.ml:342-347`
   adds `params_sidecar = None` (mechanical field default, batch unwired and
   documented in the comment); the CLI trio is mission-scoped `--params`
   wiring (read sidecar → `Apply_params.parse_and_bind` → located
   `BE-PARAM-*` refusals → declared-unvalued audit mode), which the
   R4-P0/P1 realignment assigns to this wave. All additive; no existing test
   weakened. **Caveat:** the fork commit `0412c7034`'s message claims the
   R4P1C WO ACL "extended to the CLI surface the mission wires", but the
   commit only fixed the SUB-PARM→SUB-PARAM typo in WO-R4P1C.md — the ACL
   text still does NOT name the trio, and the controller's re-gate commit
   `affc708fe` ("the WO ACL text now actually extended") likewise does not
   touch WO-R4P1C.md (its diff edits only WO-R4P1L.md and the review
   workflow). The sanction exists in controller intent (two commit messages
   + the review dispatch text) but not in the WO text. Recommend the
   controller actually extends WO-R4P1C.md's ACL at merge. (R4P1C's own
   reviewer returned REVISE on unrelated deeper findings; the excursion
   content itself stands.)

8. **[RULING — ACCEPT] R4P1L's disclosed ACL excursions: root `Makefile` +
   committed goldens `test/golden/params/cardalog_min_total_25.{uplc,
   sidecar.json}`.** The Makefile diff adds exactly two mechanical golden
   targets (`test-r4p1l-params-golden` / `update-r4p1l-params-golden`,
   mirroring the pre-existing R4-P0 golden targets directly below) — the
   COMMON-LAWS-mandated class ("Regenerate goldens mechanically (Makefile
   targets), never hand-edit"); the goldens are the committed determinism
   evidence. The controller recorded the excursion in WO-R4P1L.md
   ("Disclosed excursion (controller-recorded at review dispatch)", added at
   `affc708fe`). The lane report's line-30 heading "all inside the ACL:
   src/cardalog/, test/cardalog/, report" contradicts its own later accurate
   diff list ("src/cardalog/, test/cardalog/, Makefile, report") — an
   internal report wording blemish, explicitly flagged and ruled on by the
   assigned R4P1L reviewer (ACCEPT); the excursion is disclosed, not hidden.

9. **[INFO] Register proposal PAS-26: present, correctly drafted, number
   free.** The proposal (report §8) carries the SUB-PARAM-1 law verbatim
   with DO/DON'T examples. Verified free: the pascard register tail is
   PAS-25 (`corpus-translation-2026-09-17/sections/pascard.md:1263`), and no
   `PAS-26` exists anywhere in the register tree or STYLE-GUIDE at
   controller HEAD (`grep` → 0 hits), nor in this lane's fork. New
   diagnostic codes `PASC-E2322`/`PASC-E2323` were free at base (only
   E2320/E2321 existed in the locked surface, base parser.mly:336).

10. **[INFO] Report honesty:** all seven §6 disclosures verified true
    (ox-e10 excursion; Data-param no-consuming-leg + DCE consequence — both
    halves test-asserted; composition-only law — verified by me; eval/cost/
    family-diagnostic routes compile the audit form, never silently applied;
    scalar-route leading-binder threading — lower.ml:837-851; USAGE.md gap
    — outside ACL, correctly deferred; the three non-reproducing base
    signatures — see check 5 below). §5 gate claims (conflicts, pins,
    routes, sweep, failure-set) all reproduced. No hidden limitation found.
    Dispositions file absent per the WO's explicit waiver
    (WO-R4P1P.md:49-50, "dispositions N/A (no coverage rows owned)").

## Checks I ran (command → output tail)

1. **Lane's value-level suite** (direct, then under dune):
   `OUNIT_RUNNER=sequential ./_build/default/test/pascard/test_r4p1p_params.exe`
   → `Ran: 22 tests in: 1.02 seconds. OK`; and inside a cache-disabled
   scoped `dune test -j 1 --force test/pascard/` the suite ran three times,
   each `Ran: 22 tests … OK`.

2. **SUB-PARAM-1 end-to-end through the CLI** (my own files in /tmp, HEAD
   build):
   - applied vs audit: `compile gate.pascard -o ben1.uplc --params fee_ben.json`
     exit 0, `stamp=[RESIDUAL-SC] ok`; ben1 vs recompile → `cmp` BYTE-
     IDENTICAL; ben vs mallory → differ; applied vs audit → differ; audit
     keeps `(lam fee` (1 hit), applied keeps 0 and carries
     `(con data (b #62656e))`; mallory instance carries `(con data (b
     #6d616c6c6f7279))` — hash-after-apply + determinism at artifact level.
   - audit honesty: no `--params` → `warning: [BE-PARAM-AUDIT]
     declared-unvalued script parameter(s) fee: emitting the curried audit
     form, which is not deployable — …`; `pascard eval gate.pascard
     --tx-signer ben` → `eval: Success(<closure>)` exit 1 — the audit form
     NEVER accepts (it is a closure, not a unit-success validator).
   - located `BE-PARAM-*` refusals, all exit 1 and no output file written:
     bad JSON → `bad_json.json:1:0: error: [BE-PARAM-SIDECAR] sidecar is
     not valid JSON…`; unknown name → `wrong_name.json:1:28: error:
     [BE-PARAM-NAME] sidecar parameter 0 names unknown parameter owner; the
     artifact declares: fee`; bad hex → `bad_hex.json:1:26: error:
     [BE-PARAM-DATA] … is not Plutus Data CBOR…`; count mismatch →
     `extra.json:1:9: error: [BE-PARAM-ARITY] sidecar carries 2 parameter
     value(s) but the artifact declares 1: fee`; out-of-order (binder-order
     law at the sidecar) → `swapped.json:1:31: error: [BE-PARAM-NAME]
     sidecar parameter 0 is out of order: expected fee (declaration order),
     found deadline`; missing file → `error: [BE-PARAM-SIDECAR] pascard
     compile: --params /nonexistent/x.json: … No such file or directory`
     exit 1. Correct two-param sidecar applies both (0 param binders left).
   - DATA-only/FAM-2: the channel decodes Plutus Data CBOR only (fail-closed
     `BE-PARAM-DATA` on non-Data; no function values expressible —
     apply_params.mli:31-48); nothing derives owning-policy identity from a
     parameter (the signer/validity walks read the context at runtime;
     parameters configure what is checked — verified in code and by the
     value-level suite; no literal spelling was added anywhere).

3. **Digest pins reproduced independently:**
   `printf '%s' '{"params":[{"name":"fee","data":"b(62656e)"}]}' | shasum -a 256`
   → `300e5e6b…a7af4` (matches test_r4p1p_params.ml:112);
   `i(5000)` → `9e57e4c3…e7ccc` (matches :113); composed digest differs
   from both (matches the composed test's assertion).

4. **Additive-only byte-identity (base vs HEAD, my throwaway worktree at
   `0412c7034`):** all 19 shipped `test/pascard/fixtures/*.pascard` +
   the locked fixture + 2 hand sources: identical exit codes AND identical
   stdout/stderr on `compile`; the three that compile fully are
   byte-identical `.uplc`. Plus 5 adversarial params-line shapes (finding 4).
   Route sweep: `python3 scripts/test/family/route_sweep.py --langs pascard`
   → `sweep: 154 rows HOLD 154 IMPROVE 0 REGRESS 0` (matches report §7).

5. **Failure-set gate (full, serialized):**
   `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` → 362 suite
   summaries; failing set = 14 of the 17 base signatures
   (`a4g-fc05-residual:12`, `adabasic-installed-api:{0,1,8}`,
   `constant provenance:{6,7}`, `CPS producer seams:{0,1,10,11,12,13}`,
   `lsp_compile_helper:5`, `test_blaster_theorem_keywords:2`) — the same
   reproducing subset as the worker's runs; the 3 absent
   (`flagship-envelope:5`, `pascard-pc03-installed-api:0`,
   `threshold-v2:15`) are the recorded stale-pin class (they reappear when
   the `@install` tree is stale, as my scoped cache-disabled run showed).
   **0 NEW signatures.** No driver-d2/d3, reg-c07, or adabasic-d123 failures
   in my run. `ox-e10-installed-client` green in the gate and (after I
   rebuilt `@install`) directly: `Ran: 1 tests … OK`.

6. **Grammar additive-only:** `diff _build/default/src/pascard/parser.conflicts
   src/pascard/parser.conflicts` → identical; same against the base commit
   (16 states / 26 S/R conflicts, zero new).

7. **Law compliance:** diff touches only `src/pascard/`, `test/pascard/`,
   the report, and the one disclosed examples file (22 files, diff stat).
   Fixture pins at HEAD equal the report's recorded before/after values
   (`shasum -a 256 test/family/locked_fc01/family_vesting_claim.*` →
   e04afa5e…/3a8ae2ce…/964b9604…/ad279f33…/a806be07…). Five locked-fixture
   routes at HEAD: `cabol parse → 0, pascard parse → 0, adabasic parse → 0,
   karda check → 0, cardalog check → 0`. No corpus ledger/style-guide
   edits. No attribution trailers (`git log --format='%(trailers)'` →
   empty); never pushed (no upstream configured).

8. **Pinned-test changes audited:** every existing-test edit in the diff is
   a forced-totality update (new `script_params = []` record field; new
   `Param_bound` arm in exhaustive `plan_label` matches) — assertion
   strength preserved, nothing deleted or weakened; the sole API-pin change
   is the disclosed ox-e10 client flip (finding 6).

9. **Orphaned processes:** `ps -axo pid,etime,command | grep -E
   '[t]est_driver'` → none. (One unrelated sibling-session cabol-examples
   sweep and a sibling reviewer's full-suite run were active during my
   window — not this lane's.) My throwaway base worktree
   `/tmp/r4p1p-rev-base` was removed after use (`git worktree remove`).

## Notation on checks not run

- `make review`-related contract-review tooling: not applicable (no CR
  threads cited by this lane).
- The worker's /tmp evidence files (`/tmp/r4p1p-fulltest-run{1,2}.log` etc.)
  exist and are internally consistent with the report; I relied on my own
  reruns for every gate verdict above, not on theirs.
