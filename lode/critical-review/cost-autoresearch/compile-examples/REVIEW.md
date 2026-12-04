verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review, round 1, 2026-10-17. Identity assigned by the user on
2026-10-13. Implementer: muse. Branch: `family/compile-examples`.
Reviewed exactly `git diff 965e9d0d7..a3d6062b318dec78d63c5bd4c5f530214ba90329`
(the eight commits 262bc793d, c7bfee1a3, 7160e642d, 7c7f537e5,
e10bdeb26, 5aa2ba1d5, 357b716a3, a3d6062b3).

**F1 — High: the OCCURS guard can enable navigation of a different declaration.**
`src/cps/transform_v3_helpers.ml:930` guards the resolved path with an
independent search at `:896` that skips matching declarations without
OCCURS. `Field_resolver.find_field_hierarchical` stops at the first matching
name regardless of OCCURS (`src/cps/field_resolver.ml:30`, `:45`). Thus the
comment at `transform_v3_helpers.ml:887` claiming both searches identify the
same declaration is false. A later same-name OCCURS item can activate
`UnListData` on an earlier non-OCCURS item. This violates the requested
preservation of the legacy fallback for other names.

Evidence: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/compile-examples-probes/guard_collision.cabol:10` declares a one-element WS
SIGNATORY array; `:16` declares an earlier non-OCCURS LINKAGE SIGNATORY;
`:24` declares a later SIGNATORY OCCURS DYNAMIC. `LENGTH OF SIGNATORY = 1`
accepts with the supplied base binary at O0–O3 and rejects with the new
binary at every level on the same context. Renaming only the later item
(`guard_control.cabol`) restores byte-identical base/new UPLC and acceptance.
Base collision/control UPLC are also byte-identical. Independent V3-shaped
contexts with distinct nonzero input references show the new collision
program follows the input-list length: one input accepts, two reject;
the base and new renamed control accept both. These are completed evaluator
verdicts (unit/exit 0 versus error term/exit 6), not timeouts. See
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/compile-examples-probes/summary.json`, `canonical_guard_collision_*`,
`guard_collision_*_eval.*`, and the rerunnable probe scripts.

Required change: check OCCURS on the exact declaration selected by the
hierarchical result (parameter and full path), or stop at the first matching
declaration before testing its OCCURS property. Preserve the existing
FIELD-INDEX branch and legacy fallback. Add this collision/control regression
at O0–O3 alongside the successful unique positional-list case. Update the
helper comment to describe the implemented selection rule.

**F2 — Medium: CU-092's global fail-closed claim is false.**
`examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/LIMITATIONS.md:17`
repeats that the unresolved token-name placeholder reads zero and rejects all
arms; `:10` and the CABOL banner `CU-092-mesh-gift-card.cabol:65` make the
same claim. The valid literal introduced at CABOL `:126` makes the previously
rejected template executable. `VALUE SPACES` supplies the legal empty token
name, and `VALIDATE-BURN` (`:236`) intentionally bypasses the mint-authorizing
UTxO census.

Fresh O1 compilation and the fixed evaluator accept a Burn of exactly one
empty-name token under the current policy, with every placeholder unresolved,
a normal nonzero 32-byte spent-input reference, a 28-byte signer, the token in
the input, and matching ADA output plus fee. Result: unit, exit 0. A
nonempty-name Burn rejects; Mint without the authorizing input rejects.
Evidence: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/compile-examples-probes/source-contracts/cu092_burn-empty-with-normal-input.{arg,out,err}`,
`cu092_burn-nonempty.*`, `cu092_mint-empty.*`, and `source-review.md`.
The saved upstream `oneshot.ak` exactly matches the SOURCE.md SHA-256 pin;
its lines 30–44 require the UTxO only for Mint. Observed Burn behavior follows
that source with an empty-name parameter instantiation. The defective claim
is reject-all before configuration, rather than a changed Burn policy.

Required change: correct the CABOL banner and LIMITATIONS lines 10/17 to
disclose empty-name/-1 Burn acceptance, and scope the zero-reference
fail-closed statements to Mint's input census. Preserve the pinned source's
Burn policy; adding an authorization-input requirement to Burn would change
its meaning. The template cannot be described as globally fail-closed.

**F3 — Low: two measured CU-229 variants name the wrong restored level.**
`lode/DEBT.md:416` says D2 restores fold-8; `:417` says D1 restores fold-4.
The saved D3 source stubs FOLD-SPARSE-16/8/4; D2 stubs 8/4; D1 stubs only 4.
Therefore D2 restores fold-16 and D1 restores fold-8. Evidence:
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/compile-examples-probes/tooling/audit_summary.json` (`variant_changed_paragraphs`) and
`measurement_analysis.json`, compared with the saved depth variants.

Required change: label D2 `(+fold-16 live)` and D1 `(+fold-8 live)`. Retain the
measured times and sizes; this label correction requires no timing rerun.

**Exact revision list**

1. Tie the new OCCURS guard to the selected declaration; retain both legacy
   routes and add the collision/control value-level regression (F1).
2. Correct CU-092's global reject-all claims and disclose its source-consistent
   empty-name Burn behavior, without strengthening Burn's contract (F2).
3. Correct the two restored-level labels in DEBT-D9 (F3).

**What I checked**

- Read the work order, implementer report and relevant source/register material.
  The initial tree was clean. Review/probe output is the only work produced;
  no dune, lake, build, commit, or executable-source edit was made.
- Compiled all eight class-1 units with the saved new CABOL compiler at O1:
  CU-017/032/041/043/057/061/106/144, all exit 0.
- Read `test/test_contains_linkage_occurs.ml`: it compiles through
  `compile_from_cps` at O0–O3 and evaluates present/foreign/empty signatories.
  Independently reproduced the minimal source through the public compile CLI
  at all four levels. V3-shaped Data contexts with canonical TxId/Maybe slots,
  ledger-shaped inputs/outputs and 28-byte signer hashes accept present/mixed
  signers and reject foreign/empty lists at every level (16 fresh verdicts).
  Accepted results are unit; rejected results are error-term exit 6. The
  OUnit executable itself was not rebuilt or rerun under the no-build rule.
- Fresh CU-017 O1 evaluation: Complete with both signatures accepts, one
  rejects; Cancel/Initiation accepts its owner and rejects a foreign signer;
  Cancel/Active accepts either party; Deposit/Initiation accepts; Complete in
  Initiation and Deposit in Active reject. These eight verdicts establish its
  recorded signature/state subset, whose existing value/output limitations
  remain. CU-092's pinned-original Mint/Burn logic was independently checked
  as described in F2. These are local serialized-context/evaluator probes,
  not chain submissions or full upstream-contract equivalence proofs.
- Five unrelated sources produce byte-identical O1 UPLC with the supplied
  base/new binaries: `examples/aiken/hello_world.cabol`,
  `examples/plutarch/gift.cabol`, `examples/opshin/gift.cabol`,
  `test/contracts/inspect_all_test.cabol`, and
  `test/contracts/length_of_test.cabol`. They exercise ordinary, WS-list and
  FIELD-INDEX paths rather than the new positional-list path. A sixth probe,
  `examples/aiken/vesting.cabol`, differs (70,260 versus 74,557 bytes).
  The supplied bin-merged is explicitly potentially older and no executable
  proven to be exact base 965e9d0d7 was available. I therefore cannot certify
  exact-base byte parity or attribute this sixth difference to this diff.
  The exact-base saved golden comparison is reused below. Binary SHA-256
  identities and all six results are in `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/compile-examples-probes/identities.json` and
  `parity.json`. F1 also has a new-binary-only rename control, independent of
  that older baseline limitation.
- CU-043 adds the missing inner FUNCTION keyword without changing argument
  order. CU-057 replaces the undeclared WS-CLAIM-SIGNATURE with its existing
  declared/constructor-bound CLAIM-SIGNATURE. These are typo corrections.
- CU-129/131/210 keep the exact base 28-byte literals and signature consumers;
  only USAGE changes. PAYMENT-KEY-HASH expansion overwrites PIC with X(56),
  whereas BYTE-STRING keeps X(28); signature lifting still consumes raw bytes.
  Local sibling constants agree. Their original upstream files could not be
  independently retrieved (404/cache miss), so original-value provenance
  remains unverified in this review. No literal mismatch was found.
- All eight class-2/3 current sources compile at O1. Their base-version source
  copies still fail under the new compiler with the original PIC/literal or
  invalid-UTxO diagnostic. Compiler refusals were preserved. Evidence:
  `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/compile-examples-probes/source_compile_checks.json`.
- CU-029's disclosed VALUE SPACES follows CBL-30(3). Fixed-evaluator probes
  reject canonical zero/nonzero 28-byte signers, no signers, and malformed
  empty-byte signers. The four class-3 saved upstream files exactly match
  SOURCE.md SHA-256 pins and define deployment UTxO parameters, with no fixed
  original value replaced. Their all-zero txid#0 instances match their
  existing PasCard artifacts and disclosed parameter-template precedent.
  CBL-38 preserves the FC04 census; CBL-41's amendment explicitly excludes
  substitution inside SELECT literals. PAS-21(3) permits disclosed typed-zero
  parameter stand-ins. CU-134/165/203 require their UTxO census before
  acceptance; CU-092's Mint does too, with the Burn exception in F2.
  `source-contracts/source-review.md` records the exact source/hash evidence.
- Independently verified e10bdeb26 and the full-range ledger diff: exactly ten
  CABOL rows change only artifact_sha256; row order/count and all other fields
  stay unchanged. All 775 current artifact digests match. Fresh sequential
  route sweep using saved binaries: **775 HOLD, 0 IMPROVE, 0 REGRESS** (155
  per language). HOLD is route-status evidence, not runtime acceptance.
- CU-229's saved logs identify CPS transform as the full-source timeout phase:
  parse about 0.16 s; full transform exceeds 600 s. D3/D2/D1 transform times
  1.280/15.388/75.760 s give successive 12.02x/4.92x growth; D2/D3 CPS size
  ratio is 7.77x and CPS-opt time ratio is 7.88x. The unchanged implementation
  splices full PERFORM bodies transitively, supporting DEBT-D9's diagnosis.
  These are compiler latency/term-size measurements, not on-chain CPU savings.
  Heavy timing cases were inspected rather than rerun; no performance fix is
  claimed. The labels need F3's correction.
- Default-off phase timers wrap the original computations. Fresh O1
  --source-map compilation with CABOL_PHASE_TIMINGS unset, 0, true and 1
  yields identical UPLC, source map and stdout. Only exact 1 adds timer stderr
  records; ordinary diagnostics are unchanged. Evidence: `tooling/timer_*`
  and `tooling/audit_summary.json`.
- The actual extracted Makefile recipe, with only the compiler replaced by a
  bounded stub in a probe directory, attempts root/nested corpus/Midnight
  files; it reports the timed-out file and duration, counts failure, and exits
  nonzero: 2 pass, 2 fail, 1 timeout, make exit 2. Its unchanged find traverses
  every examples tree. No real dune command was invoked. The saved full
  `make compile-examples` log reports 246 pass, 7 fail: CU-229 timeout and the
  same six Midnight failures in the cited baseline. This review did not rerun
  that full target or claim it passes.
- Independently extracted names from both saved full golden logs: identical
  ordered **95-name failure lists**, matching both saved name files; each has
  115 total, 95 fail, 2 pass, 18 skip. These are implementer-saved detached-base
  and candidate comparisons, not a newly executed golden suite.
- Saved fixture base/after logs are byte-identical. Fresh fixed-evaluator
  fixture matrix: each of five languages has **118 rows, 48 accept/70 reject**;
  equality checks report **0 differing rows**, exit 0. Golden/fixture harnesses
  and assertions are unchanged in the exact diff.

**Commands and evidence**

Probe root: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/compile-examples-probes`.
Implementer evidence: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/muse/compile-examples`.
New compiler directory: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin-compile-examples-r2`.
All evaluator executions used exactly
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.

Fresh checks ran the Python scripts `review_probes.py`,
`canonical_contexts.py`, `source_compile_checks.py`,
`source-contracts/run_probes.py`, `tooling/audit.py`,
`tooling/timeout_probe.py`, and `tooling/sweep.py` under the probe root.
Compiler commands were `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin-compile-examples-r2/cabol compile -O LEVEL -o OUT SOURCE`
(60-second parent timeout), with the supplied bin-merged/cabol used only for
comparison probes. Evaluations were the fixed pluc with `--timeout 20`,
UPLC file and serialized Data argument (30-second parent timeout).
`results.json` records the exact argument arrays, exit codes and elapsed times;
`summary.json` collects the discriminating results.

The matrix used `timeout 180 python3 -B scripts/cost/guard.py matrix`
with saved-new `--bindir`, the fixed `--pluc`, `--out`, `--work` and all five
`--case locked-fc01-*` selections. It exited 0. The subsequent
`python3 -B scripts/cost/guard.py equal` used those cases and
`--reference locked-fc01-pascard`, exit 0. Full exact commands are recorded in
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/compile-examples-probes/tooling/matrix_commands.txt`;
actual compiler argument arrays and verdicts are in `tooling/matrix_new.json`,
with equality output in `tooling/matrix_equal.log`.

Additional independent tooling evidence is in `tooling/findings.md`,
`tooling/audit_summary.json`, `tooling/timeout_summary.json`, and
`tooling/sweep_summary.json`. Scope limitations are the unavailable exact-base
binary, unavailable original class-2 source retrieval, and the expressly
prohibited build/full-golden/heavy-job reruns.
