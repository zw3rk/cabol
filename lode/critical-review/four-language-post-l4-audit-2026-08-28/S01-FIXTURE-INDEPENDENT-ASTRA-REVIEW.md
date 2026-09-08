# Independent S01 fixture and evaluated-Unit review

Date: 2026-09-08. Reviewer: independent `gpt-6-astra`, xhigh.

## Verdict

**PASS for the exact approved test-only source patch and the preserved 3/3 proposal proof. No blocking source defects found.**

This is a scoped review verdict, not controller integration approval or a fresh installed/package result. The relevant installed/package rerun required by `S01-FIXTURE-TEST-01` remains a controller gate. I ran no OCaml compilation, native executable, PluC evaluation, Dune build, install build, or lane gate. No resource slot was granted for those operations. I made no tracked edits, commits, pushes, provider dispatches, or network calls.

Reviewed worktree: `/Users/angerman/Projects/zw3rk/cabol-packaging-harness-20260908`.

Reviewed commit: `b6a6b11ba6e19fc0e093304002f1b967d47741e6`.

Exact parent/base: `5cf331e097e4ce3372d64cb23e2c24c09463b97e`.

Only changed path: `test/family/test_validity_arity_pluc.ml` (70 additions, 20 deletions).

All source line references below are to that worktree at the reviewed commit. Evidence paths are relative to `/private/tmp/cabol-completion-20260908/validity-arity-diagnosis` unless stated otherwise.

## Rules and approval boundary

I read the current controller `CLAUDE.md`, including the 2026-09-08 Astra-only provider override and serialized-build rule. Root `AGENTS.md` resolves to the project rules. I checked for applicable `CONTEXT.md` and nested `AGENTS.md` along the reviewed source, test, and actual sample paths; no additional context/rule files were found there. A root Makefile exists.

I read `S01-EXACT-PROPOSAL.md`, the proposed patch, and the recorded approval in controller `lode/critical-review/four-language-post-l4-audit-2026-08-28/APPROVAL-PACKET.md`, lines 1936–1953, also verified at approval commit `ea8187e886ef9cf9cadc0723efc6338ec6a91f2d`. The proposal's historical title says “unaccepted”; the later recorded approval authorizes this exact patch. That approval expressly retains independent review and relevant installed/package rerun gates. It authorizes no production source, public API, frozen vector, source contract, canonical credential, or artifact golden change.

The exact commit contains none of those excluded changes. This review does not assess unrelated repository/security work, the 40-route D123 qualification, Wave 6, or PREP_CEK.

## Exact approved-source verification

The following comparisons all passed:

1. The commit parent equals the assigned base. `git diff --name-status 5cf331e09 b6a6b11ba` lists only the approved test file.
2. The base test blob equals preserved `baseline.ml` byte for byte.
3. The committed test blob equals preserved `proposed.ml` byte for byte, and the current worktree copy equals that commit blob.
4. A Python `difflib.unified_diff` generated directly from the base and commit blobs, with the patch's `a/` and `b/` headers, equals the approved patch byte for byte. Its SHA-256 is exactly `83960583b5cbb9952033dff18d09d4f24e35f8560fd977b7e3becddda4a22106`.
5. `git diff --check 5cf331e09 b6a6b11ba` exited 0 with no diagnostics. `git status --short` was empty at both inspection points.

Base source SHA-256: `fc8ef7188b7c617175608262f155afa97f48f4cc25a522f1b011fdcc54eba814`.

Committed/proposed source SHA-256: `9cd933d5e1f9c7503cfa05805a5aee48a1509e4784df8c17ff4dd14df4c1ba09`.

## Fixture and arity controls

At test lines 213–216, `canonical_bounds` obtains the two bound values from existing `Fixture.data_teaching_valid_range ~lower:1000 ~upper:2000000 ()`. The fixture implementation in `src/kernel/sc_fixture.ml`, lines 240–256, constructs:

```text
Interval = Constr 0 [lowerBound, upperBound]
lowerBound = Constr 0 [Constr 1 [I 1000], Constr 1 []]
upperBound = Constr 0 [Constr 1 [I 2000000], Constr 0 []]
```

These are finite bounds with closed lower and strict upper closure. The shape agrees with `src/common/plutus_v3.ml`, lines 109–132. The old positive supplied bare integers in place of Bound constructors. Replacing those input values fixes the fixture ABI; it does not change compiler acceptance rules.

The existing `context_with_validity_fields` helper remains unchanged at lines 156–172. It replaces the V3 TxInfo validity-range field, using the existing constructor tags and field indices. It does not replace the program or bypass evaluation. The surrounding context still comes from `Sc_fixture.to_script_context_data`, whose Spending construction is at fixture lines 431–445.

At test lines 225–254, every route still runs the same positive and rejection requirements:

- Exactly two valid bounds must exit 0, return evaluated Unit, and report positive CPU and memory costs.
- Empty, one-field, and three-field intervals must exit nonzero and contain `Evaluation error`.
- The one-field case contains a valid lower bound. The three-field case contains both valid bounds plus an extra valid upper bound. This keeps the malformed arity as the intended defect rather than relying on malformed bound elements.
- A context with a closed lower endpoint of 999 must still reject against deadline 1000 and report `Evaluation error`.

The fixture's normal upper bound for the early control differs from the explicit positive upper bound, as it did before. Both are well above the deadline; this does not defeat the lower-endpoint rejection being tested.

The real PluC command retains `--timeout 15` at line 201. Flat conversion still requires exit 0 and nonempty output at lines 256–271. There is no new skip: `require_pluc` still fails if PluC is missing, and each of the three OUnit test cases calls it.

## All five checked-in sample routes are retained

`family_path` still resolves under `examples/family`, not a generated inline sample. The compile entry points at lines 183–189 remain unchanged. The five paths and their compiler calls are unchanged at lines 279–300:

| Sample under `examples/family/contracts/` | Compiler entry point | Beneficiary | Policy arguments before context |
| --- | --- | --- | --- |
| `FC01-vesting/adabasic/claim.abas` | `Cabol_adabasic.Surface.parse_and_compile` | Frozen 28-byte credential | None |
| `FC05-vault-claim-cancel/adabasic/claim.abas` | Same AdaBasic entry point | Frozen 28-byte credential | Bytestring credential, Integer 1000, Integer 40 |
| `FC01-vesting/pascard/claim.pascard` | `Cabol_pascard.Pascard.compile_source` | Frozen 28-byte credential | None |
| `FC05-vault-claim-cancel/pascard/claim.pascard` | Same PasCard entry point | Raw three-byte `ben` | None |
| `FC01-vesting/adabasic/port.abas` | Same AdaBasic entry point | Frozen 28-byte credential | None |

All five share Flat conversion, evaluated-Unit positive, positive-cost checks, three malformed-arity negatives, and early-validity rejection. There are 25 main evaluator calls, plus the three added control calls, and five Flat-conversion calls. The suite contains three OUnit cases; “3/3” is the case count, not the number of routes or evaluator calls.

## AdaBasic FC05 parameters and actual under-application control

The actual AdaBasic FC05 sample declares `Beneficiary`, `Deadline`, and `MinimumPaid` in that order at source lines 4–6. Its body checks signer, lower validity bound, and paid output total at lines 8–17.

`src/adabasic/surface.ml`, lines 2471–2474, sends canonical source to `Adabasic_canonical_cli.compile_source`. The canonical compiler documents and constructs leading policy parameters followed by `ctx` at `src/adabasic/adabasic_canonical_cli.ml`, lines 341–367. Its structural Claim recognizer matches those three parameter types and source uses at lines 446–482. The Claim builder applies the corresponding bound signer, deadline, and minimum variables and emits the exact parameter order at lines 608–667.

The patch's three `--arg` values at test lines 285–287 therefore match the real source/compiler contract. `run_artifact`, lines 191–205, emits the argument list in order and appends the ScriptContext last. The credential argument matches the same frozen credential decoded at lines 134–138; 1000 is the deadline and 40 is below the fixture's paid amount of 50. The same policy arguments are applied to every AdaBasic FC05 positive and negative.

At lines 220–223, `is_unit_result` compares the complete first result line with `(program 1.1.0 (con unit ()))`. It cannot accept a returned lambda merely because Unit occurs in the lambda's body. Following cost output is allowed.

The new test at lines 302–309 compiles the actual parameterized FC05 source again and deliberately supplies only context. It requires exit 0 but rejects classifying the returned value as Unit. This is paired with the fully applied positive in the retained-routes case.

The preserved diagnostic `individual/AdaBasic_FC05_under-applied.stdout` independently exposes the relevant output shape: it starts with `(program 1.1.0 (lam adabasic_parameter_1_1 (lam adabasic_parameter_2_2 (lam ctx_3 ...` and **does contain** `(con unit ())` later in the body. Its status is 0, with 64100 CPU and 500 memory in stderr. Thus the old substring matcher would mistake that actual under-applied result for acceptance; the new classifier rejects it. This raw artifact is diagnostic probe4 evidence, not a separate fresh run of the final committed source.

## PasCard FC05 raw credential and wrong-credential pair

The actual PasCard FC05 sample is an eight-line raw teaching program. It contains `Context.Tx.SignedBy(ben)`, `Context.Validity.StartsAtOrAfter(1000)`, and `Context.Tx.ValuePaidToAtLeast(ben, 40)` at source lines 4–6. The patch neither replaces that source nor re-enrolls it as a canonical credential route.

The PasCard facade includes `Product_compile`. `src/pascard/product_compile.ml`, lines 877–898, selects the current source owner; `src/pascard/canonical_v2.ml`, lines 981–993 and 1224–1229, routes this simple teaching body to `V2_teaching_core`. Its literal extraction at `src/pascard/v2_teaching_core.ml`, lines 182–203, preserves the bytes literal. The signer and paid-output fragments use `Bytes.of_string` at lines 268 and 280. Therefore raw `ben` is the three bytes `62 65 6e`, not the 28-byte frozen credential.

The patch passes raw `ben` only for this sample, explicitly documented at test lines 293–297. All other routes retain the frozen default. `context` uses the selected beneficiary consistently for signer, paid output address, and datum at lines 140–150.

The new paired test at lines 311–326 compiles the same checked-in PasCard source once, then proves raw `ben` returns Unit and substituting the frozen canonical credential yields a nonzero `Evaluation error`. The context substitution changes all beneficiary uses together; this is a credential-identity control, not a claim to isolate only one context field. The final saved run records the positive and the wrong-credential rejection, and the OUnit log confirms that both assertions passed.

## Preserved proof audit

I read `proposed-build.json`, its stdout/stderr, `proposed-run.json`, its stdout/stderr, and the final OUnit log. I recomputed size and SHA-256 for every entry in `EVIDENCE-MANIFEST.json`: **193 entries checked, zero missing files or mismatches**. The final stdout/stderr hashes also match the separate fields in `proposed-run.json`.

Recorded build command, run by the prior proposal author:

```sh
timeout --kill-after=15s 120s ocamlfind ocamlopt -package cabol.backend,cabol.kernel,cabol.adabasic,cabol.pascard,ounit2,unix -linkpkg proposed.ml -o proposed.exe
```

It exited 0 in 2.5225464166142046 seconds. Build stdout is empty; stderr contains one duplicate `digestif.cmi` findlib warning. There is no build failure hidden in these streams.

Recorded final proposal execution command:

```sh
timeout --kill-after=15s 120s /private/tmp/cabol-completion-20260908/validity-arity-diagnosis/proposed.exe -runner sequential -output-file '/private/tmp/cabol-completion-20260908/validity-arity-diagnosis/proposed-run-$(suite_name)-$(shard_id).log'
```

The JSON receipt records exit 0 and 2.6298470003530383 seconds elapsed. The test runner itself reports 1.91 seconds. These are separate enclosing-process and OUnit timings, not contradictory claims. The log at 2026-09-08T04:30:19–04:30:21Z reports:

```text
Cases: 3. Tried: 3. Errors: 0. Failures: 0.
Skip: 0. Todo: 0. Timeout: 0.
```

The stdout lists all five exact-two successes, all 15 malformed-arity rejections, all five early-validity rejections, the under-applied exit-0 result, raw credential success, and canonical-credential rejection. PluC identifies itself as version 0.2.0, supporting Core 1.0.0 and 1.1.0. Final run stderr has four `CPS optimizations: 1 substitutions` lines, with no reported failure.

Final `proposed-run.stdout` does not print each successful evaluator's result text or cost line. Those properties are asserted by the exact preserved source and its successful OUnit run. The separate `individual/` artifacts originate from diagnostic probe4 (26 evaluator captures); they are not mislabeled as the final 3/3 proposal run. I compared probe4 with proposed source: proposal removes diagnostic capture/print code, adds explanatory comments/formatting, and adds the raw/canonical credential pair. Their shared result classifier and five-route evaluator logic agree.

For extra source-level corroboration, all five diagnostic exact-two outputs contain the complete Unit line and positive CPU/memory costs. They are:

| Diagnostic route | CPU | Memory |
| --- | ---: | ---: |
| AdaBasic FC01 Claim | 38679996 | 144465 |
| AdaBasic FC05 Claim | 32063973 | 127448 |
| PasCard FC01 Claim | 33584730 | 125987 |
| PasCard FC05 Claim | 33725513 | 134780 |
| AdaBasic portfolio FC01 | 38679996 | 144465 |

These values are observed diagnostic evidence, not a new performance comparison or optimization finding.

The proposal identifies installed source commit `f7c6e047e6c42c86daef2795158a3109ce7a8f8e`. I compared its fixture, V3 ABI constants, AdaBasic compiler/entry source, PasCard teaching core, and all five sample blobs with the reviewed commit; those ten files are identical. This corroborates source relevance. It does not independently establish the full installed binary/library provenance or replace a package rerun.

## Evidence hashes

- `PROPOSED-S01-FIXTURE-AND-UNIT-CONTROLS.patch`: `83960583b5cbb9952033dff18d09d4f24e35f8560fd977b7e3becddda4a22106` (8187 bytes).
- `S01-EXACT-PROPOSAL.md`: `76c29154700141330775766491de824edd8ece5dc4432593505880bc1b00675f` (3616 bytes).
- `EVIDENCE-MANIFEST.json`: `1debaa3890b80c255cfa08d39cc382f82407781d353fccf164abe16846766c9f` (32798 bytes).
- `proposed.ml`: `9cd933d5e1f9c7503cfa05805a5aee48a1509e4784df8c17ff4dd14df4c1ba09` (13724 bytes).
- `proposed-build.json`: `9c220c6cf5cffeb1ad871d9a833db956b742b201424b7851de35053836e8cc2a` (308 bytes).
- `proposed-build.stdout`: `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` (0 bytes).
- `proposed-build.stderr`: `add66680d496bee32a7c07a2f04b4daf511c96553521114582ed94513bbf7405` (288 bytes).
- `proposed-run.json`: `7dc8afe1fc814be5b2ccc13a5cd871dce42f53659f7a29054c36a74a699e2594` (544 bytes).
- `proposed-run.stdout`: `a5645dbc4f9b7728941ed223a5262bb77bd937ebcf916a2418573176fc6fb7b6` (3326 bytes).
- `proposed-run.stderr`: `8ad52ef5b7014b7180fae0c555d6a4149b7537bfb08d00fe4e04723747e89528` (140 bytes).
- `proposed-run-validity-arity-pluc-MacBook-Air.local#00.log`: `131748ec23a1af4f7f3f620f0bda710e0d2647b6e075ef7f39422747dd61c0b0` (3932 bytes).
- `proposed.exe`: `c1911ddef1b370962f5f1c65490e76923d6953d44ddbaa3e61f38f6c301973f8` (9785232 bytes).

## Reviewed source hashes

- `test/family/test_validity_arity_pluc.ml`: `9cd933d5e1f9c7503cfa05805a5aee48a1509e4784df8c17ff4dd14df4c1ba09`.
- `src/kernel/sc_fixture.ml`: `c99b36fed1473b41b032ceacea254559a71a91075687ba9c396b01667f7853b5`.
- `src/common/plutus_v3.ml`: `06e993b0687d4a72267b024f3544dee6647c082e2d1262988829437219bc1257`.
- `src/adabasic/adabasic_canonical_cli.ml`: `b4650644a446343da58e10075fcd0d9ffa5112d9cd3599e62be0180405441fef`.
- `src/adabasic/surface.ml`: `cdbd1d7af7c21986a73e7b39e6636e37886e5fed014516e21c6d5ba04b776378`.
- `src/pascard/pascard.ml`: `a32727d94d0bba086f46794c29e4ef74c6b887f6f521990b1f4596f35cbe0622`.
- `src/pascard/product_compile.ml`: `566b8507147ead2eef964fdeea4c055259a8aa281c52536aa5d693150ed879a2`.
- `src/pascard/canonical_v2.ml`: `08aba76325a3b24d80ada2a0ce1570601daf9792d1be6b19f59eb3839c02439d`.
- `src/pascard/v2_teaching_core.ml`: `f04bd302fd80e54c3309b59aae3e9dc41d5f77cb171b271f88d43d16d2c60078`.
- `examples/family/contracts/FC01-vesting/adabasic/claim.abas`: `28dadb4db49cba01c71f8f07cfc404afc19d9770ceb62b14903977787250d8ac`.
- `examples/family/contracts/FC01-vesting/adabasic/port.abas`: `09e5ba5a6b1172c653060421053143113392f0b6d5d1e45f0ef10a85237448f2`.
- `examples/family/contracts/FC01-vesting/pascard/claim.pascard`: `65274b0bd36d548ad0778c93e4c0a0518451f335c71784cf3b62ac02497b9a3b`.
- `examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas`: `332b75c1c1b6d885e0683705e3e56f82552af226a379e5c19cbbb83fd09c5b96`.
- `examples/family/contracts/FC05-vault-claim-cancel/pascard/claim.pascard`: `68122c6bfa846ef8f8c0b8e139ecca24dc6f598fae24d3c495266cf19a8b1449`.

## Remaining gate and precise limits

No blocking finding warrants changing the approved source. The exact source is suitable to proceed to the controller-scheduled installed/package rerun. Do not weaken the existing arity, early-validity, Unit, cost, or credential assertions to make that gate pass.

The smallest next runtime check is the exact committed S01 test client against the intended installed libraries, with a bounded wall-clock wrapper and OUnit `-runner sequential`. The normal project entry point is `make test-validity-arity-pluc`; its existing recipe uses Dune without the current campaign's explicit small job/sequential flags, so the controller must apply the approved scheduling method when running it. I did not alter that recipe because this approval is an exact one-file test patch. Broader package closure must use the controller's relevant package gate after this scoped review.

This report attests to inspected source, exact patch identity, checksummed existing proof, and the stated 3/3 outcome. It does not claim a newly reproduced runtime pass, final integrated/package success, credential normalization, live-chain provenance, full language qualification, or any expanded approval scope.
