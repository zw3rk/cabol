verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Independent narrow round-2 review of muse's fixes to the kept
`cardalog-decode-reuse` experiment. No outstanding findings in the requested
scope. Round-1 F1 and F2 are resolved.

**Findings**

- **F1 closed.** Each of `fc01-cardalog-claim`, `fc01-cardalog-port`,
  `fc06-cardalog-dispatch` and `fc07-cardalog-port` emits exactly one explicit
  `equalsInteger` comparison of the shared Maybe tag with integer **1**,
  whose true branch is `(delay (error))`. The same bound tag is also tested
  against Just (**0**); its binding is `fstPair` of the envelope's Maybe pair.
  There is one Maybe-pair binding and one shared datum-field-list binding per
  program. All datum projections use that list. The retained Nothing test
  dominates every field projection; it replaces the baseline's repeated tests.
  FC06 still projects buyer/hashlock only in Claim and seller/deadline only in
  Refund, in their original order. Wrong kinds in Claim's unread fields 0/3
  and Refund's unread fields 1/2 still accept on both baseline and candidate.
  No new leaf-kind checks were added for unread fields.
- The no-bound-field case at `src/cardalog/residual_sc_narrowing.ml:1757`
  explicitly retains `guard_spending_datum_constr` around `body []`, with
  the same arity, shape site and rejection message. It does not call the
  checked projecting wrapper. This case was checked in source. The unchanged
  public parser rejects an all-anonymous datum record on both builds
  (`CLOG-SC-NARROW`, `parse_shape` at line 554), so the attempted all-anonymous
  source is not claimed as a runtime test of this defensive lowering branch.
- **F2 closed.** `src/cardalog/fc06_dispatch_family.ml:551` calls
  `with_spending_datum_checked_in_context`: purpose gate -> one Maybe/datum
  envelope -> context/TxInfo decode -> dispatch -> selected field reads.
  The emitted UPLC has that nesting. Trace observations of **46** early
  envelope-rejection rows across the two FC06 seeds show **zero attempted
  TxInfo decodes**, including malformed datum/TxInfo combinations.
  FC01/FC07 retain context decoding outside the envelope
  (`src/cardalog/residual_sc_narrowing.ml:1779`). Their dual-invalid kinds
  remain those of baseline. All eight FC06 round-1 kind differences are gone.

The shared Nothing test is now in the dominating envelope prefix, as requested
for this round. The backend helpers imported from `79ffbf847` were treated as
an already-reviewed dependency; this review does not reopen their internals.

**What I checked**

Scope and provenance:

- Reviewed exactly `git diff 79ffbf847 ad161b4e1 -- src/cardalog test/cardalog`:
  `fc06_dispatch_family.ml`, `residual_sc_narrowing.ml`,
  `test_fc06_datum_envelope.ml` and `test/cardalog/dune`.
- Checkout: `family/cost-exp/cardalog-decode-reuse`,
  `ad161b4e1d4cd3265579325e513d18f6ce4b0dc7`; initially clean.
  Read the round-1 dossier and muse's fix report, then produced independent
  evidence using the supplied current build. No dune, lake or build command
  ran. No commit was made. Only this dossier and round-2 probe files were written.
- Every evaluation used
  `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
  The existing native test resolves its hard-coded `pluc` name through a probe
  shim that immediately `exec`s that full path. No other evaluator or cost
  tracer was used.

Evidence directory, abbreviated **P** below:

`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-cardalog-r2-probes/`

1. **Fresh production-route compilation and the complete round-1 table.**
   `python3 -B P/review_runner.py` invokes the built CardaLog CLI at the
   default optimization level, using the manifest's public profile for
   FC01/FC07 and `compile SOURCE -o OUTPUT` for FC06. `compiles.json`
   records exact argv and emitted SHA-256 hashes. Re-ran **419 paired rows,
   838 fixed-pluc executions: 0 verdict flips, 0 rejection-kind differences,
   0 tool/setup errors**. Every row ID and argument hash equals round 1;
   every freshly rerun baseline outcome and cost also equals round 1.
   See `results.json`, `probe_summary.json`, `round1-table-identity.json`,
   `probes.log`, and the individual arguments/stdout/stderr files.

   The four dual-invalid mutations have these baseline/candidate kinds on
   each applicable accepting seed (FC01 includes both programs and both seeds):

   | Mutation | FC06 Claim and Refund | FC01 / FC07 |
   |---|---|---|
   | datum `I 0`, TxInfo tag 99 | evaluator / evaluator | check / check |
   | datum `I 0`, TxInfo has 17 fields | evaluator / evaluator | check / check |
   | datum tag 99, TxInfo `I 0` | check / check | evaluator / evaluator |
   | Maybe Nothing, TxInfo `I 0` | check / check | evaluator / evaluator |

   `check` means an explicit error term; `evaluator` means a builtin type fault.

2. **Retained predicate, shared provenance, and runtime ordering.**
   `python3 -B P/check_predicates.py` parses the freshly emitted UPLC, checks
   the Nothing equality and explicit error branch, and adds trace-only
   observations at that equality, datum-field unwraps and TxInfo-decode inputs.
   Marking the input observes even an attempted decode that would fault.
   Ran all **419** candidate arguments on these instrumented copies with the
   fixed evaluator. Their verdicts/kinds equal the uninstrumented executions;
   every reached field projection follows exactly one Nothing observation.
   Accepting FC06 traces begin with Nothing before TxInfo; accepting FC01/FC07
   traces decode TxInfo before Nothing. The 46 early FC06 envelope rejections
   have no TxInfo marker. Source/UPLC inspection additionally confirms the
   purpose gate and single envelope dominate dispatch.
   See `predicate-census.json`, `envelope-projections.json`, `observations.json`,
   `early-envelope-observations.json`, `predicates.log`, the decoded UPLC
   copies and `observed/`. Instrumented costs were not used for cost comparisons.

3. **On-chain cost comparisons, original uninstrumented bytes.**
   All seven changed accepting manifest rows improve in both CPU and memory
   against run-1 baseline `b8c0dec22`; all seven also improve against batch-1
   baseline `42376adaa`. The values below reproduce the author report:

   | Program / accepting context | Baseline CPU | Candidate CPU | Baseline memory | Candidate memory |
   |---|---:|---:|---:|---:|
   | FC01 claim / vesting_claim | 33,620,342 | 29,734,652 | 94,162 | 86,000 |
   | FC01 claim / vesting_at_deadline | 33,620,342 | 29,734,652 | 94,162 | 86,000 |
   | FC01 port / vesting_claim | 33,620,342 | 29,734,652 | 94,162 | 86,000 |
   | FC01 port / vesting_at_deadline | 33,620,342 | 29,734,652 | 94,162 | 86,000 |
   | FC06 dispatch / htlc_family_claim | 25,366,668 | 21,480,978 | 69,705 | 61,543 |
   | FC06 dispatch / htlc_family_refund | 35,624,168 | 31,738,478 | 100,423 | 92,261 |
   | FC07 port / gift_locked | 19,427,163 | 17,692,509 | 54,642 | 51,462 |

   All **99** accepting rows in the mutation table are also no worse in either
   metric. These are fixed-pluc execution units, not compiler latency.
   See `cost-comparison.json`, `batch1-cost-comparison.json` and saved evaluator
   output. No uninstrumented cost claim is made for rejecting executions,
   on which the evaluator does not report those totals.

4. **Other-language isolation against landed integration.**
   `python3 -B P/other_languages.py` compiles manifest sources with this build
   and `/Users/angerman/Projects/zw3rk/cabol-r4ri-res01/_build/install/default/bin/`,
   whose checkout is `2d497f59fcdf22858a00210e006298ec1682d87e`.
   Used `compile SOURCE -o OUTPUT`, with no optimization override.
   **4/4 byte-identical UPLC outputs**: `fc01-cabol-ref`, `fc01-karda-port`,
   `fc06-adabasic-port`, `fc06-pascard-port`. Exact argv, byte counts and hashes
   are in `other-languages.json`; both sides' outputs are retained.

5. **New test passes and discriminates against round 1.**
   Ran the existing
   `_build/default/test/cardalog/test_fc06_datum_envelope.exe` sequentially:
   **2/2 OK**. Exact invocation, evaluator shim and logs are in
   `test-command.json`, `test.stdout`, `test.stderr`.
   Then `python3 -B P/discriminate.py` ran the new test's exact OCaml probe
   arguments, assertions and suite in the OCaml toplevel, loading existing
   compiled libraries. It substitutes only the UPLC returned by `dispatch_uplc`
   and pins the evaluator's full path; it does not rebuild the test/compiler.
   Current emitted UPLC: **2/2 pass**. Saved round-1 candidate UPLC from the
   original dossier: **2/2 fail, 0 harness errors**. F1 reports
   `found 0` shared Nothing tests; F2 reports the unexpected
   `Type mismatch: unConstrData() failed: empty Data` for
   datum-99 + TxInfo-int. This is an in-memory compiler-result substitution,
   not a claim to have rebuilt the old branch.
   See `discrimination.json`, `discrimination.ml` and both
   `discrimination-{candidate,round1}/` logs.

`P` in the commands denotes the absolute evidence directory above.
Acceptance is limited to the six requested checks on this CardaLog net change;
it is not a new review of the backend helpers or whole compiler family.
