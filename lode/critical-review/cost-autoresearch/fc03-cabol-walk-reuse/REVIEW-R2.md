verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Round 2 independent review, narrow scope. Revision author: the controller
(`claude-opus-5-5`). Reviewed exactly `git diff 8b85cb6c2..d64c77a4c`:
`4e696e201` reverts B/C and retains A; `d64c77a4c` re-pins artifacts.
Reviewed HEAD: `d64c77a4c5db9c0ad2d03e6cad8798f76a6d991d`.

Findings:

No blocking findings. The controller took the bounded resolution accepted in
round 1: keep the sound membership-walker change and remove both caches.
F1–F3 are resolved by that reversion, without changing the public projection,
evaluation-path, or rebinding contracts. All 17 changed corpus outputs have
only the expected walker transformation and its consequent helper inlining.
The fresh FC03 output preserves every round-1 probe verdict and rejection kind.

Nonblocking evidence clarification: the supplied `update-golden-uplc.log`
enumerates eight UPDATE entries, comprising multisig/treasury and six unrelated
goldens, rather than an identifiable set of 15 unrelated rewrites. I cannot
reconstruct the stated 15-file update set from that log. This does not leave an
artifact-exclusion gap: I compared the complete golden trees across the re-pin
commit. Only multisig and treasury changed; all other golden-tree blobs are
unchanged, including all 113 other top-level golden UPLC files. The six unrelated
UPDATE entries actually present in the log were all excluded, and their source
outputs are byte-identical between baseline and A-only in the supplied corpus.

What I checked:

Evidence abbreviations:

```sh
T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P="$T/codex/eq/costexp-fc03-r2-probes"
C="$T/ctl-verify-keep2/aonly"
PLUC=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
CABOL=/Users/angerman/Projects/zw3rk/cabol-costexp-fc03/_build/install/default/bin/cabol
```

1. **Source scope and identity of A.**

   `git diff b8c0dec22..4e696e201 -- src` changes only
   `src/cps/transform_expr.ml`, inside `cond_contains_walker`. The entire text
   outside that function is identical to baseline. The retained function is
   byte-identical to the function reviewed as sound in `51938e5fc` during
   round 1. `git diff 4e696e201..d64c77a4c -- src` is empty. The working-tree
   source matches the reviewed HEAD. Evidence: `P/source_scope.json`.

   The old length helper starts at zero and counts each tail using null/tail/add;
   it never examines an element. For a finite strict UPLC list, length zero is
   exactly nullList. A non-list faults at the initial null test in either
   implementation. The false empty-list result, guarded head access,
   EqualsData comparison, true short-circuit, and guarded recursive tail access
   remain unchanged. No element check or required decode is removed.

   I also compared the supplied `source_results.baseline.json` and
   `source_results.aonly.json`: all six source/context hashes, verdicts, and
   rejection kinds agree. The supplied A-only compiler hash equals the binary
   I used below. These six evaluations were supplied controller evidence;
   I did not claim a second execution of them.

2. **All 17 differing corpus programs, structurally.**

   I parsed each complete UPLC pair in `C/corpus/base` and `C/corpus/chg`,
   preserving literal values, builtin names, application structure, forces,
   delays, and branches. Bound variables were normalized by lexical de Bruijn
   index, rather than by stripping numeric name suffixes.

   The comparison matches the exact old accumulator-length loop, its zero
   initial accumulator, and the enclosing equalsInteger-zero test. Replacing
   that predicate with one nullList application to the **same list argument**
   accounts for 24 sites. In `examples/plutarch/gift.cabol` and
   `examples/plutarch/vesting.cabol`, the closed Z helper becomes single-use
   after removing the length walk. Inlining that exact closed lambda at its
   sole remaining use accounts for the two additional structural changes.
   There is no arbitrary beta reduction or general semantic normalization.
   After these precise operations and alpha normalization, all 17 complete
   program trees are equal: **zero residual differences**.

   Site counts (the CU identifiers identify directories under
   `examples/corpus-idiomatic/cardano-2026-08-29`; full paths and AST differences
   are preserved in the evidence):

   | Program | Predicate replacements | Single-use Z inline |
   |---|---:|---:|
   | examples/aiken/multisig.cabol | 1 | 0 |
   | examples/complex/treasury.cabol | 1 | 0 |
   | CU-017 escrow | 4 | 0 |
   | CU-032 simple wallet | 1 | 0 |
   | CU-041 vesting | 1 | 0 |
   | CU-061 upgradable multisig | 3 | 0 |
   | CU-106 micropayments | 2 | 0 |
   | CU-144 multisig | 1 | 0 |
   | CU-210 escrow | 2 | 0 |
   | examples/family/contracts/FC03-multisig-threshold/cabol/ref.cabol | 1 | 0 |
   | examples/opshin/multisig.cabol | 1 | 0 |
   | examples/plutarch/gift.cabol | 1 | 1 |
   | examples/plutarch/vesting.cabol | 1 | 1 |
   | examples/pluts/multisig.cabol | 1 | 0 |
   | examples/plutustx/multi_sig.cabol | 1 | 0 |
   | test/contracts/multisig.cabol | 1 | 0 |
   | test/golden/sourcemaps/multisig/multisig.cabol | 1 | 0 |
   | **Total** | **24** | **2** |

   Every affected source contains a membership form and is byte-identical to
   baseline and to the source in the controller's compilation checkout.
   Evidence: `P/review_structure.py`, `P/structural_results.json`,
   `P/structural_differences.txt`, and `P/corpus_source_identity.json`.

   The supplied 662-source inventory records 639 byte-equal pairs, 17 different
   pairs, and no exit-status flips. Of the six equal nonzero statuses, four are
   compiler exit 1 and two are wrapper timeout 124. Equal timeouts do not prove
   compilation or semantic correctness. I did not repeat the 662-source run;
   the independent structural comparison covers all 17 successful changed pairs.

3. **Re-pins and excluded unrelated goldens.**

   `git diff --name-only 4e696e201..d64c77a4c` contains exactly seven published
   example UPLC/map pairs and `test/golden/{multisig,treasury}.uplc`: 16 paths.
   The seven example sources are aiken/multisig, complex/treasury,
   opshin/multisig, plutarch/gift, plutarch/vesting, pluts/multisig, and
   plutustx/multi_sig. All are among the membership programs above. No source,
   test assertion, command, or unrelated artifact is changed by the re-pin.

   I read the supplied project-command update logs and the Makefile recipes
   for `make update-example-sourcemaps` and `make update-golden-uplc`.
   Without invoking their build steps, I reproduced their compiler invocations
   for the nine selected UPLC files using the existing binary. All nine match
   the committed UPLC **byte-for-byte**. All seven Source Map v3 JSON documents
   match after normalizing only `file`, the generated output filename, exactly
   as the project's example-map check does. Each committed map names its
   adjacent published UPLC file correctly.

   The complete golden-tree blob comparison proves the exclusion described in
   the findings. The six unrelated recorded updates are escrow_arbitration,
   hash_preimage, hello_world, negative_literal_test, token_faucet, and
   token_voting. Each remains unchanged in the reviewed tree and has unchanged
   baseline/A-only corpus output. Evidence: `P/verify_repin.py`,
   `P/repin_results.json`, and `P/excluded_recorded_updates.json`.

   The supplied post-update logs report golden UPLC 97 passed / 0 failed /
   18 skipped and example sourcemaps PASS for 83 pairs. Those are controller
   suite results, not suites rerun by this review. My independent reproduction
   above covers every artifact actually included in the re-pin commit.

4. **Round-1 FC03 table rerun on freshly emitted UPLC.**

   I compiled the current FC03 source through the existing public CLI into
   `P/current-fc03.uplc`. It is byte-identical to both the controller's A-only
   judge artifact and its changed corpus artifact. I then reused the round-1
   probe generator unchanged except for output directory and changed-artifact
   path. Every context hash matches round 1. Both sides were evaluated again,
   using only the fixed full-path pluc: **22 contexts, 44 evaluations, all
   verdicts and rejection kinds equal**. No setup error counts as rejection.

   | Probe | Baseline | Changed | Equal verdict/kind |
   |---|---|---|---|
   | accepting | accept | accept | yes |
   | datum_wrong_tag_7 | accept | accept | yes |
   | datum_short_zero | reject (evaluator) | reject (evaluator) | yes |
   | datum_short_one | reject (evaluator) | reject (evaluator) | yes |
   | datum_long_extra_integer | accept | accept | yes |
   | datum_long_extra_map | accept | accept | yes |
   | datum_not_constr | reject (evaluator) | reject (evaluator) | yes |
   | datum_authorized_not_list | reject (evaluator) | reject (evaluator) | yes |
   | datum_threshold_not_integer | reject (evaluator) | reject (evaluator) | yes |
   | signatories_empty | reject (check) | reject (check) | yes |
   | signatories_nonbytes_head | accept | accept | yes |
   | signatories_nonbytes_tail | accept | accept | yes |
   | signatories_duplicate_A_only | reject (check) | reject (check) | yes |
   | signatories_duplicate_A_and_B | accept | accept | yes |
   | signatories_missing_field | reject (check) | reject (check) | yes |
   | signatories_not_list_integer | reject (evaluator) | reject (evaluator) | yes |
   | signatories_not_list_constr | reject (evaluator) | reject (evaluator) | yes |
   | wrong_purpose_minting | reject (check) | reject (check) | yes |
   | wrong_purpose_rewarding | reject (check) | reject (check) | yes |
   | wrong_purpose_certifying | reject (check) | reject (check) | yes |
   | wrong_purpose_voting | reject (check) | reject (check) | yes |
   | wrong_purpose_proposing | reject (check) | reject (check) | yes |

   `check` denotes an explicit error term; `evaluator` denotes a builtin fault.
   The wrong-tag, surplus-field, and non-bytes acceptances remain baseline
   behavior. These probes do not claim new validation of those inputs.

   The accepting execution independently reproduces **85,789,327 → 67,453,801
   CPU**, and **281,863 → 205,101 memory**. This is the A-only saving, replacing
   the larger unsound B/C-inclusive saving reported in round 1.

   SHA256 identities:

   - Existing compiler: `b4361641e16da8b4cd90b5c4c5e3452d6f6a924b6894a5d4e1247df0d6b9fd53`.
   - Baseline FC03 UPLC: `dec7c8156113ad3a170ddf4d4e9e1eed065f2995828f4eae3c7c9bb1c65adb10`.
   - Fresh A-only FC03 UPLC: `273965fb3aca6e95f73645b12ab5947871ee1643e2afc0b86d3b9c8707b75ff7`.

   Evidence: `P/fc03_compile.json`, `P/results.json`, `P/table.md`, every saved
   `.arg`, and per-evaluation stdout/stderr. The evaluator reports version 0.2.0
   despite the fixed store path's 0.1.0 basename.

Commands executed for the independent checks:

```sh
git diff 8b85cb6c2..d64c77a4c
git diff b8c0dec22..4e696e201 -- src
git diff --check 8b85cb6c2..d64c77a4c
# Source scope confirmed; whitespace check exit 0.

python3 -B "$P/review_structure.py"
# exit 0; 17 programs, 24 predicates, two single-use Z inlines, zero residual.

python3 -B "$P/verify_repin.py"
# exit 0; nine exact UPLC matches, seven equal maps except output filename.

python3 -B "$P/rerun_fc03.py"
# exit 0; fresh CLI compilation, 44 fixed-pluc evaluations, 22 equal rows.
# Recorded compile command:
"$CABOL" compile \
  /Users/angerman/Projects/zw3rk/cabol-costexp-fc03/examples/family/contracts/FC03-multisig-threshold/cabol/ref.cabol \
  -o "$P/current-fc03.uplc"
# Each evaluation uses:
"$PLUC" --costs-stdout <baseline-or-fresh-uplc> --arg <saved-context>
```

The scope/identity, source-result comparison, complete golden-tree comparison,
and recorded-update exclusion checks also used read-only `git show`,
`git ls-tree`, and Python comparisons; their results are saved in the JSON
evidence named above. The corpus comparison and re-pin reproduction are
structural/artifact checks, not substitutes for the separately executed FC03
value-level probes.

No build, dune, lake, commit, or product-source modification was performed.
Writes were limited to this dossier and round-2 probe files. Acceptance is for
the requested A-only revision and re-pins, not a new whole-compiler or release
qualification. The earlier dossier remains unchanged as historical evidence.
