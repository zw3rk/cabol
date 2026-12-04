verdict: ACCEPT
reviewer: GLM-5.3 (residual-closure r4 R4-P0 lane review, fresh context)
date: 2026-10-12
scope: lane R4-P0 (parameterization substrate core), worktree
`/Users/angerman/Projects/zw3rk/cabol-r4p0-res01`, branch
`family/r4p0-res01`, diff range `d5562b9ba..HEAD`
(`f8fd322bf` implementation + `c278c3ded` report), against the BINDING
design (`R4-parameterization-design/DESIGN-REVIEW.md` §3(i-a) + §4 items
1-2, item 5 non-goals), `WO-R4-P0.md` (bullet 4 realignment) and
`COMMON-LAWS.md`. The author was a GLM-5.3-Flash worker; I had no access
to its reasoning and re-derived every checkable claim from the artifacts.

---

## 1. Law compliance (dimension A) — VERIFIED

**ACL.** The two commits touch exactly: `src/backend/{apply_params.ml{i},
backend_config.ml{i}, backend_artifacts.ml{i}, compile.ml, dune, mock.ml}`
(ACL core), `test/backend/{dune, test_apply_params.ml}` +
`test/golden/params/*` (substrate tests + committed goldens), the lane
report, and the root `Makefile` (+15 lines, see F-4). `git diff
d5562b9ba..HEAD -- src/pascard src/adabasic src/karda src/cardalog
src/cabol src/cli_args.ml src/cli_support.ml src/batch_compile.ml src/lsp`
is EMPTY (0 lines) — the design's "No FE changes yet" row holds. No
register files, no corpus, no controller-owned files.

**The DEVIATION (Backend_config.t carrier, report §2) — justified, facts
verified.** `grep -rn "Backend_input.program = " src/` returns EXACTLY 14
full-record constructions, all out of ACL: `src/pascard/{output_datum,
value_predicates,validity_upper,gov_boundary,reward_cred}.ml` (5),
`src/karda/{value_view,fc03_live_core,array_live_impl,locked_surface,
fc05_live_core,fc01_live_core}.ml` (6), `src/cardalog/{constr_redeemer_head,
fc06_dispatch_family,fc05_dispatch_family}.ml` (3), plus
`test/test_v3_preamble.ml` — matching the report's list one-for-one.
Adding a required field to `Backend_input.t` is a TYPE ERROR at each site
in OCaml, so the dossier's letter could only be followed by editing five
frontend packages the WO forbids, contradicting the dossier's own P0 row.
`Backend_config.t`/`Backend_artifacts.t` are constructed via `default ()` +
record-copy everywhere (no full literals outside `src/backend/`), and the
green serialized build is the mechanical proof of additivity. The
config-carried placement is behavior-neutral for every existing caller:
`script_params = []` is the default, `compile_from_cps` short-circuits all
R4-P0 steps on the empty list (compile.ml:325, 441, 542), and byte-stability
is independently evidenced (goldens, sweep 154 HOLD, failure-set gate,
in-test byte identity).

**Fixture pins + five route exits.** I recomputed the five
`shasum -a 256` pins at HEAD AND at base (`git show d5562b9ba:...`) — all
five identical both sides and equal to the report's table. All five route
exits 0 at HEAD, run by me: `cabol/pascard/adabasic parse`,
`karda/cardalog check` on the locked fixtures.

**Commits.** Plain author identity, no `Co-authored-by`/attribution
trailers (grep clean), two well-described commits (implementation, then
report-only — verified per-commit stats), never pushed (no
`origin/family/r4p0-res01` exists).

**Failure-set gate.** The worker's `/tmp/r4p0-fulltest-run1.log` (291 KB,
405 `Ran:` suite summaries — the report's count is exact) yields a
signature set that diffs against `base-test-failures.txt` as EXACTLY the
17 base signatures (my mechanical `diff`: 17/17 match, zero NEW) plus one
extra: `driver-d2:33`, failure body `timed out waiting for
…/child.pid`. The discrimination is genuine: (i) rerun logs at HEAD carry
varying identities (`:6`–`:12`, `:16`, `:18`, `:33`, `:38` in the five
kept files); (ii) the base A/B logs (`r4p0-d2-base-{1,2,3}.log`, built at
dispatch base `d5562b9ba`) show the SAME class failing with 96 error lines
each across `:2`–`:28`+ — far worse than HEAD's single failure. Base fails
it, therefore not lane-introduced. Per the host-load law the timings are
inconclusive; the class identity is not.

## 2. Design fidelity (dimension B) — VERIFIED, deviations honest

Dossier §4 item 1/2 element by element:

- **Param fields** — deviation disclosed above; every other element as
  written.
- **Substitution pass, PRE-optimize** — `Apply_params.apply_leading` runs
  at compile step 6b, post-codegen, pre-UPLC-optimize (compile.ml:433-457),
  which is the design §3's operative constraint ("runs before UPLC
  optimize so constant folding treats params as constants"): the golden and
  my probe both show `(builtin unIData) (con data (i 42))` — the optimizer
  sees deployed constants. Substitution is capture-safe (closed constants;
  descent stops at same-name rebinding, apply_params.ml:427-447).
- **Binder-order law** — step 3b checks declared names against the LEADING
  entries of `input.program.params`; the pre-check list is exact because
  CPS optimize preserves `params` at every level (O0 identity; O1
  `optimize.ml:854`, O2 `:476-477`, O3 `:858-873` all rebuild
  `{prog with body}`). Mismatches (wrong name, more-declared-than-binders)
  are hard `BE-PARAM-BINDER` errors — probe-verified through the real
  compile.
- **Instance + audit-mode artifacts** — all-valued → applied instance (fee
  binder gone, ctx remains); ANY-unvalued → full curried form + exactly one
  `BE-PARAM-AUDIT` warning naming the unvalued parameters; no partial
  application. Probe-verified.
- **Envelope param digest** — `script_params_info {params_digest;
  params_names; params_mode}` sits next to `build_fingerprint` in
  `Backend_artifacts.t`, `Some` iff declared; mock stamps `None`. The JSON
  envelope writers live in FE files (`src/pascard/flagship_envelope.ml`,
  `pascard_main.ml`, …) outside this lane's ACL, so the JSON-field wiring
  is a FORCED deferral to R4-P1 (report discloses it).
- **Sidecar contract (item 2)** — strict JSON shape (unknown top-level and
  entry keys refused — probe-verified), `data` as Plutus-Data CBOR hex
  (optional `0x`, case/whitespace tolerant, decode fail-closed through
  `Plutus_data_cbor`), order = declaration order, exact-name law, unknown /
  missing / duplicate / out-of-order / count-mismatch all hard located
  errors (`BE-PARAM-{NAME,ARITY,DATA,SIDECAR}` with `primary` in the
  sidecar file — my probe confirmed the line numbers). The CLI flag itself
  is deferred per the WO's recorded realignment (bullet 4: the seam, not a
  standalone verb; "no P0 producer … exists to exercise end-to-end").
- **Hash-after-apply — PROVEN by probe.** `build_fingerprint =
  Digest.to_hex (Digest.string applied.uplc_text)` holds on the applied
  artifact (the fingerprint is computed over the APPLIED instance's own
  text), the applied and audit (curried) forms have different texts and
  different fingerprints, and different sidecar values (42 vs 43, 42 vs 10)
  re-hash both `build_fingerprint` and `params_digest`.
- **FAM-2 wall — HELD.** I read all of `apply_params.ml` for any
  constructor that could smuggle context identity: there is none. The
  module's only hash is the informational `params_digest` stamp, never fed
  into any address/policy-id/key computation; nothing in the diff derives
  script identity from a parameter; identity sources (context walks) are
  untouched. The register proposal (SUB-PARAM-1) pins the law: "a sidecar
  can configure what a policy checks, never what the script IS."
- **Non-goals (item 5)** — no standalone apply verb, no function-typed
  parameters, no reference-input config, no accepted-row re-expression.
  Held.

## 3. Correctness (dimension C) — VERIFIED by independent run + probe

- **19/19 worker tests pass**, run by me through BOTH committed mechanical
  routes: `make test-r4p0-params-golden` (`Ran: 19 tests … OK`) and
  `dune runtest -j 1 test/backend` (exit 0). (Note: the exe's default
  golden path is CWD-relative; the Makefile target sets the absolute dir —
  use the make targets, as the test header itself instructs.)
- **Committed golden is mechanical**: `make update-r4p0-params-golden`
  regenerates `fee_guard_applied.uplc` (289 bytes) byte-identical to the
  committed file (0-line git diff after regeneration).
- **My own probe** (scratch executable, separate programs/sidecars from
  the worker's, deleted after the run — full transcript in §5): a
  three-binder program `λp.λq.λctx. halt (UnIData(q) − UnIData(p))` applied
  `[p=10; q=42]` evaluates to **32** through the reference evaluator
  (order proof: both positions bound their own value); same-sidecar
  determinism (byte-identical `uplc_text`, fingerprint, params_info across
  fresh compiles); different value → different fingerprint AND digest;
  applied vs unapplied differ; arity mismatch refused `BE-PARAM-ARITY`
  located in the sidecar; malformed hex refused `BE-PARAM-DATA` at the
  entry's line; duplicate sidecar names refused; unknown top-level key
  refused; declared-name/binder mismatch refused through the real compile;
  audit mode stamps `Params_audit` with the warning present; the applied
  instance keeps `ctx` and evaluates with the value substituted.
- **Digest pins reproduced externally**: `printf '%s'
  '{"params":[{"name":"fee","data":"i(42)"}]}' | shasum -a 256` =
  `4bca4ed0e35d…2fea0c` (the committed pin); my probe's
  `{"params":[{"name":"p","data":"i(10)"},{"name":"q","data":"i(42)"}]}` =
  `be5d1872e369…eecb3b0` matches the envelope the probe printed; the
  unvalued-declaration pin `566dc5c9…e24caa` reproduces too.

## 4. Report honesty (dimension D) — VERIFIED

Every §3 checklist row is mechanically checkable and TRUE — I reproduced
each: the FE-diff emptiness, the deviation's 14-site fact base, the
applied-form golden (fee gone, ctx leading, constant substituted), the
audit form + warning, the envelope fields and pinned digests, the in-test
no-declaration byte identity, fixture pins, five exits, sweep
(`/tmp/r4p0-sweep-cabol.jsonl` recount: 154 HOLD / 0 IMPROVE / 0 REGRESS),
and the failure-set gate (§1 above). The findings section honestly
discloses exactly the deviations I independently confirmed: digest
canonicalization over decoded structure rather than raw sidecar bytes (the
stricter determinism reading — spelling-independence verified by test and
by my external shasum reproduction), `BE-PARAM-AUDIT` carrying
`primary = None` (impossible from a config-borne declaration; an additive
span extension is named for R4-P1), and the trailing-ctx convention being
a frontend admission matter (dossier §2 says precisely this — the
substrate enforces the leading-prefix law only). The REGISTER PROPOSAL is
correctly scoped: substrate-side law only (SUB-PARAM-1), verbatim-ready
with DO/DON'T, per the WO's "REGISTER PROPOSAL = the substrate-side law
only".

## 5. Reviewer run evidence (tails)

19-test suite (make target):

```
$ make test-r4p0-params-golden
...................
Ran: 19 tests in: 0.15 seconds.
OK
```

Probe (key lines):

```
PROBE-OK: order proof: q(42) - p(10) = 32
APPLIED TEXT:
(program 1.1.0
(lam ctx_2
  [(lam qi_9
     [(lam pi_10 [(builtin subtractInteger) qi_9 pi_10])
       [(builtin unIData) (con data (i 10))]])
    [(builtin unIData) (con data (i 42))]]))
PROBE-OK: determinism: byte-identical text/fingerprint/info across runs
PROBE-OK: re-hash: different value -> different build_fingerprint
PROBE-OK: re-hash: different value -> different params_digest
PROBE-OK: hash-after-apply: build_fingerprint = hash(applied uplc_text)
PROBE-OK: audit retains curried binder; applied substitutes it
PROBE-OK: arity refusal located: rev-arity.json:2
PROBE-OK: malformed value refused BE-PARAM-DATA at sidecar line 3
PROBE-OK: duplicate sidecar names refused (BE-PARAM-NAME)
PROBE-OK: unknown top-level key refused
PROBE-OK: binder-order refusal: declared parameter 0 (typo) does not match
          the program's leading binder 0 (p); parameter binders are leading
          and apply in declaration order
ENVELOPE: mode=applied names=[p,q]
ENVELOPE-DIGEST: be5d1872e3697c55a79326c794f21b9b5fb2b30b3177411c5717a2800eecb3b0
PROBE COMPLETE (exit 0)
```

External digest cross-checks:

```
$ printf '%s' '{"params":[{"name":"p","data":"i(10)"},{"name":"q","data":"i(42)"}]}' | shasum -a 256
be5d1872e3697c55a79326c794f21b9b5fb2b30b3177411c5717a2800eecb3b0  -
$ printf '%s' '{"params":[{"name":"fee","data":"i(42)"}]}' | shasum -a 256
4bca4ed0e35df50c89eecd7771469d6e3c3e1f7f0593a6e17e7ce8883c2fea0c  -
$ printf '%s' '{"params":[{"name":"fee"}]}' | shasum -a 256
566dc5c9368ff60f3bb1c94453e5224ee156e72452e485a64ca4af6298e24caa  -
```

Failure-set gate (mine, mechanical):

```
diff <(base 17 sorted) <(run1 sorted minus driver-d2)  →  empty: 17 EXACT
grep -c "^Ran:" /tmp/r4p0-fulltest-run1.log             →  405
grep -c "Error: driver-d2" /tmp/r4p0-d2-base-{1,2,3}.log → 96 / 96 / 96
```

Five route exits (mine): `cabol parse 0; pascard parse 0; adabasic parse
0; karda check 0; cardalog check 0`. Fixture pins recomputed at HEAD and
base — identical, equal to the report's table.

## 6. Findings (severity; all non-blocking)

- **F-1 LOW (disclosed deviation, verified justified)** — carrier is
  `Backend_config.t` not the dossier's `Backend_input.t`
  (report §2). Facts check out (14 sites + preamble test; type-error
  additivity argument; green build). Carry to merge: R4-P1 lanes consume
  `config.script_params`; if the controller wants the dossier's letter,
  the 14 FE construction sites must move in the same merge window.
- **F-2 LOW (disclosed)** — `BE-PARAM-AUDIT` warning carries
  `primary = None` where the dossier said "located warning"
  (compile.ml:336-357). A config-borne declaration has no surface span;
  the warning names the unvalued parameters. Honest deviation; R4-P1 can
  attach source spans additively.
- **F-3 LOW** — duplicate keys WITHIN one sidecar entry are not refused:
  Yojson retains duplicate assoc keys and `entry_of_json`'s `List.find_opt`
  takes the first, so `{"name":"p","name":"q","data":"01"}` silently binds
  `p` (apply_params.ml:178-179). Degenerate JSON; the value must still
  match the declaration, so no wrong-value application is possible.
  Suggest refusing duplicate keys per entry as R4-P1 hardening (one-line
  `List.assoc` vs list-length check).
- **F-4 INFO** — root `Makefile` +15 lines is outside the ACL's literal
  file list, but the additions are exactly the two golden targets that
  COMMON-LAWS itself mandates ("Regenerate goldens mechanically (Makefile
  targets), never hand-edit") — and the targets are additive-only. No
  other campaign lane has touched the Makefile; the controller may move
  the targets if it prefers a stricter ACL reading.
- **F-5 INFO** — report §7's rerun-identity enumeration (":33, :38, :18,
  :32, :29, :17") is not fully reconstructible from the five kept rerun
  logs (which show :6–:12, :16, :18, :33, :38). Imprecision in the
  evidence citation only; the kept evidence (identities vary + base fails
  the class 96-fold) fully supports the conclusion.
- **F-6 INFO** — `apply_leading`'s `TLocated (_, body)` branch drops the
  location wrapper when values remain but the wrapped term is not a Lambda
  (apply_params.ml:459). Semantically inert (annotation only) and
  unreachable for codegen's leading-lambda shape.
- **F-7 INFO (disclosed)** — JSON-envelope serialization of
  `script_params_info` deferred to R4-P1; forced, since every
  `build_fingerprint` JSON writer lives in frontend files outside this
  lane's ACL (`src/pascard/flagship_envelope.ml` et al.).

## 7. Verdict

ACCEPT. The design's option (i-a) substrate is implemented faithfully
with one well-grounded, prominently disclosed carrier deviation; every
gate claim reproduces mechanically (17/17 base signatures, 0 NEW; sweep
154 HOLD; fixtures byte-identical; five exits 0; golden mechanical); my
independent probe confirms the semantics that matter — left-to-right
leading-binder application, byte determinism, hash-after-apply over the
applied form, located refusals — and the FAM-2 wall is intact in code,
not just in prose. The findings above are hardening notes and disclosed
deviations, none blocking merge.

*Probe provenance: the reviewer probe ran as a scratch dune executable in
the worktree and was deleted before this commit; the working tree at this
commit contains only the lane's two commits plus this dossier.*
