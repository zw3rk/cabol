verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 2, narrow. Author of the fixes: muse. Reviewed the executable/test
net change in `git diff 42376adaa cbb2ce463`, on
`family/cost-exp/pascard-decode-reuse`, HEAD
`cbb2ce463ee0f9f1075575ac0b7132c002130675`. The checkout began clean.
The historical round-1 dossier in that diff is reference evidence.

Findings:

**F3 (P2) — The new adoption API does not establish envelope dominance;
it can silently capture a different envelope's field binding.**

Location: `src/backend/residual_sc_fragment.ml:2890`, exported at
`src/backend/residual_sc_fragment.mli:358`.
`adopt_spending_datum_for_context` compares only the scope's stable name
and `context_var`, then unconditionally replaces `datum.owner`. Neither
check establishes that this particular datum envelope dominates the supplied
context. The fresh physical owner that distinguished independent envelopes
is discarded. This fails requested check 5's "only for a dominating"
condition, although the concrete PasCard caller at
`src/pascard/family_fc_residual.ml:223` does nest the scopes correctly.

This is an executed backend counterexample, not just a missing assertion:

1. Construct checked envelope A with scope `r2-adoption`, context `ctx`,
   site `envelope`, datum tag 99 and arity 1. Capture its opaque datum
   handle in its callback, project byte field 0, and discard the completed
   fragment. Its owner and validation code belong to A alone.
2. Independently construct envelope B with the same scope/context/site,
   but tag 0 and arity 4. Inside B's context decoder, project using A's
   captured handle. Without adoption this returns `A4G-E-OWNERSHIP`.
3. Adopt A's handle for B's context and repeat the projection. All fragment
   construction, finalization, CPS well-formedness and backend compilation
   now succeed. A never dominates B's context and its checks are absent.
   Because `raw_fields` names are deterministic in scope/site, A's field
   reference silently resolves to B's binder. The resulting CPS is exactly
   equal to the control that correctly adopts B's own datum handle.
4. Execute both emitted programs on `htlc_family_claim`. Original A rejects
   by an explicit check; the stale-handle program accepts, at CPU
   12,324,112 / memory 35,893, exactly the legitimate-B control's result.

The complete reproducer is `P/adoption_probe.ml`, interpreted against the
already-built backend libraries. `P/adoption_probe.log` records the ownership
control and successful compilation; `P/adoption_eval.json` records full-path
fixed-pluc executions and output. There is no `Obj` cast, private record
access, reconstructed UPLC, or injected field binder. Capturing callback
values follows the existing ownership tests' method in
`test/backend/test_residual_sc_fragment.ml:2964`.

The ordinary no-envelope version does fail later with `BE-CPS-WF` for a free
field-list variable; that backstop does **not** protect the demonstrated
same-name capture. Different scope and different context variable correctly
return `A4G-E-SCOPE-MISMATCH` and `A4G-E-DATUM-CONTEXT` respectively. The
function itself emits no code, as intended.

Required revision: preserve an envelope's identity/obligation through
adoption and reject a datum handle from a non-ancestor envelope, including
the same-scope/same-context/same-site case above. An API that constructs
the nested envelope/context together and keeps the unrestricted re-stamping
private is another bounded solution. A caller-precondition comment alone
does not establish the requested ownership guarantee. Add a negative
regression for the captured foreign handle alongside the valid nested
case, retain the single-envelope output and rerun the affected compatibility
checks. This finding is about the new backend API's ownership contract;
**no acceptance defect in the current FC06 PasCard caller is claimed.**

**F1 and F2 are resolved for the emitted FC06 program.** The original
failures are not reopened. There are no additional blocking findings in
the requested scope.

What I checked:

**1. Shared Nothing rejection and selected-arm reads.**

The checked envelope retains Just==0 followed by one explicit Nothing==1
rejection on the very same bound Maybe tag, before datum projections and
dispatch. The fresh Claim and Refund traces each execute exactly one such
`equalsInteger` with operands `(0, 1)`, builtin index 27, scoped to
`fc06.datum.constr / datum_scope_maybe_tag`. The Just test is index 25;
the Nothing result branches to an explicit error, not a partial builtin.
Both arms project through `with_datum_field_in_decoded`, replacing the
baseline's two per-field Nothing tests on each arm. The envelope's Maybe
and datum objects are each decoded once on either accepting path.

No unread field-kind check was added. The four discriminating wrong-kind
probes retain baseline behavior: Claim accepts malformed seller/deadline
fields 0/3 and rejects malformed buyer/hashlock fields 1/2; Refund accepts
malformed buyer/hashlock fields 1/2 and rejects malformed seller/deadline
fields 0/3. Exact envelope arity still covers all four fields.

**2. Purpose -> one envelope -> context/TxInfo -> dispatch.**

Source composition, emitted checks, and fresh traces agree on this order.
On Claim, the purpose ScriptInfo tag comparison is builtin index 7, the
shared Nothing test 27, datum decode 34, context decode 45, TxInfo decode
57, redeemer dispatch decode 83. Field unwraps follow dispatch. There is
no `fc06.datum.reuse` envelope. Refund shares the same envelope prefix.

For `datum_tag_1`, both seeds reject explicitly after exactly six
`unConstrData` calls in baseline and candidate. The ordered decoded-object
hash lists are identical and contain no TxInfo. The candidate executes
38 builtins instead of 36 because of the retained Nothing comparison and
branch; this is not an extra decode. Early rejection is not claimed to
have identical cost. Source nesting puts every envelope rejection before
the inner context decoder, not only this sampled tag rejection.

All six round-1 dual-invalid counterexamples now have baseline kinds:

| Mutation, applied to both Claim and Refund seeds | Baseline | Candidate |
|---|---|---|
| Datum I 0 + TxInfo tag 99 | evaluator | evaluator |
| Datum I 0 + 17-field TxInfo | evaluator | evaluator |
| Datum tag 99 + TxInfo I 0 | check | check |

**3. Original probe table, freshly rerun.**

`P/probe_fc06.py` reuses the round-1 cases with only the candidate artifact
path changed. All 122 row IDs and argument hashes equal round 1 exactly.
There are 61 mutations per seed, 122 rows total, evaluated on both artifacts:
**244 fresh fixed-pluc evaluations, zero verdict differences, zero
rejection-kind differences, zero setup/tool errors.** Fresh baseline
outcomes and costs also equal the recorded round-1 baseline results.
`P/results.json` includes costs, kinds, artifact/input hashes and exit codes;
per-evaluation stdout/stderr and the complete `P/probe_table.md` are retained.

The candidate was freshly emitted by this worktree's built `pascard`
from the manifest's `fc06-pascard-port` source, at the default O3 level.
I also compiled that source with integration's supplied compiler; its UPLC
is byte-identical to the supplied pre-batch-1 behavioral baseline.

Artifact SHA256:

- Baseline / integration: `df2257e79a7804979763fb04c42c114c59ecb8cefcd27bb7b8fb62a9565bdc79`.
- Fresh candidate: `78d3f80b48e80e8bc6c0ea676c51edec1ae4f9c0bfbb580d72aa5ea9186dbab4`.

**4. Both accepting cost bounds pass.**

| Row | CPU baseline -> candidate | Memory baseline -> candidate |
|---|---:|---:|
| htlc_family_claim | 25,366,668 -> 16,321,010 | 69,705 -> 48,381 |
| htlc_family_refund | 35,624,168 -> 31,738,478 | 100,423 -> 92,261 |

These are fresh fixed-pluc costs, equal to the author's report. Independent
tracer attribution agrees exactly on all four totals with zero CPU/memory
residual. Claim has 648 -> 455 CEK steps and 21 -> 10 constructor decodes;
Refund has 939 -> 867 steps and 25 -> 17 decodes. This is execution-unit
evidence, not compiler latency. `P/trace_comparison.json`, raw traces,
attribution, reuse and predicate records preserve the measurements.

**5. Backend changes and integration output compatibility.**

Reviewed the adoption implementation/export and its ownership consumers,
the Maybe-tag binder reservation in both checked and unchecked helpers,
the additional redeemer-field helper and its single PasCard caller. The
redeemer helper preserves the existing field decode and uses the context's
already-projected raw redeemer. The reservation uses the historical role,
index and allocation position; it retains the binder/evidence order.
The adoption mismatch controls and no-code property pass; the dominating
envelope guarantee fails as F3 describes.

I compiled each program below using both supplied compiler directories,
from this worktree's manifest source, at default optimization. No compiler
or toolchain build was run. Integration's checkout is at
`42376adaa5bcfdf2b731674d3dfe72d8f7e77acb`. All five affected AdaBasic
programs, the other three language samples, and an unaffected PasCard
sample are byte-identical:

| Program | Equal UPLC SHA256 prefix |
|---|---|
| fc01-adabasic-claim | e595bda5faaf |
| fc01-adabasic-port | 0c5546dc2c20 |
| fc05-adabasic-port | fbb071e766e0 |
| fc06-adabasic-port | 597de4f8f98d |
| fc07-adabasic-port | 0ab7276a031a |
| fc06-cabol-ref | 46d3f8be42d3 |
| fc06-cardalog-dispatch | 7182d1bfec16 |
| fc06-karda-port | 8d94cc0a2969 |
| fc07-pascard-port | 172920976322 |

`P/compile_comparison.json` retains all 20 compiler argv/results and full
hashes, including the intentionally changed FC06 PasCard pair. This
qualifies these samples, not arbitrary-source identity.

**6. The new regression test is discriminating.**

Ran the existing built `test_fc06_datum_envelope.exe` sequentially:
**2/2 pass** through its real public compile route and fixed pluc.
For negative controls I interpreted a copy of the exact new test source,
changing only root discovery and `port_uplc` to read a selected saved
artifact. All assertions, arguments, evaluator calls and classification
logic were retained. Results:

- Fresh candidate: 2/2 pass.
- Round-1 artifact: 2/2 fail, for evaluator-versus-check rejection and zero
  shared-prefix Nothing predicates.
- Fix-1 artifact: F2 passes; the shared-prefix assertion fails, finding zero
  Nothing predicates on the outer envelope's shared tag.

Thus this is a real regression test for the reported F1/F2 cases. Its
textual site-name assertions alone do not prove arbitrary envelope counts
or dominance; fresh traces and the backend probe supply those separate
checks. Logs and `P/negative_controls.json` retain the results.

Commands, evidence and limits:

`P` is the absolute probe directory:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-r2-probes
```

Principal commands run from this worktree, with `P` as above:

```sh
git diff 42376adaa cbb2ce463 -- src/pascard/family_fc_residual.ml src/backend/residual_sc_fragment.ml src/backend/residual_sc_fragment.mli test/pascard/test_fc06_datum_envelope.ml test/pascard/dune
python3 -B "$P/compile_compare.py"
python3 -B "$P/probe_fc06.py"
python3 -B "$P/trace_fc06.py"
CAML_LD_LIBRARY_PATH="$PWD/_build/install/default/lib/stublibs:$CAML_LD_LIBRARY_PATH" ocaml -noinit "$P/adoption_probe.ml" "$P"
PATH="$P/bin:$PATH" TMPDIR="$P" _build/default/test/pascard/test_fc06_datum_envelope.exe -runner sequential -no-cache-filename -output-file "$P/ounit-envelope.log"
```

These commands all returned 0; the deliberately failing negative controls
returned 1 for their assertion failures. Every compiler/evaluator/tracer
subprocess was bounded; the interpreted backend probe was bounded at 90s.
`ocaml` loaded existing `.cma` libraries and ran the existing compiler API;
no OCaml objects or executables were built. Costs/verdicts use only
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, by full
path. For the existing test's hardcoded PATH lookup, `P/bin/pluc` is a
wrapper that execs that exact full path. The supplied prebuilt tracer is
`/Users/angerman/Projects/zw3rk/cabol-r4ri-res01/_build/default/src/tools/cost_trace/cost_trace_main.exe`;
its attribution is cross-checked against fixed pluc, not substituted for it.
`P/provenance.json` records tool hashes and round-1 input equality.

No dune, lake, toolchain build, full campaign, product/test edit, commit,
push or publication was performed. Writes are limited to this dossier and
the new probe directory. No production-readiness or whole-tree assurance
claim is made. Acceptance remains blocked solely on F3 within requested
check 5; the current FC06 behavior, savings and sampled compatibility pass.
