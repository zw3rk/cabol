verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Independent review, round 2 (NARROW), 2026-10-17. Identity assigned by the
user on 2026-10-13. Implementer: muse. Branch: `family/compile-examples`.
Reviewed exactly `git diff 15ecf016d..22052bf790597a831df4eb81e5a00690464a2299`
(HEAD): 96e0205eb, 040181632, d4d3e4b5c, 5512849b7, 22052bf79.
Scope: round-1 exact revision items 1–3 and the requested controller
comparison check. Accepted round-1 points were not reopened.

**Findings**

- **F1 resolved.** `src/cps/transform_v3_helpers.ml:891` selects the record
  by `result.param_name`, then walks `result.field_path` using the first
  case-insensitive name match at each step. The guard at `:966` tests OCCURS
  on that declaration. It no longer searches for any same-name OCCURS
  declaration. The FIELD-INDEX branch and `lookup_var` fallback are intact;
  the comments describe the implemented rule.

  Fresh collision and control compilation at O0–O3 yields identical UPLC
  to each other and to the saved round-1 base outputs at each level
  (110,541 / 108,028 / 89,119 / 75,356 bytes). Both accept the original
  regression context and ledger-shaped contexts with one and two distinct
  nonzero input references: 24 unit results, exit 0. Their O1 output also
  equals both sides of the implementer's saved exact-base collision/control
  comparison. The unique positional-list program still accepts present and
  mixed signers and rejects foreign and empty signers at every level:
  16 completed evaluator verdicts, with rejection specifically the error
  term, exit 6.

  `test/test_contains_linkage_occurs.ml:325` asserts successful unit results
  for collision/control; `:340`–`:357` registers both at O0–O3 alongside
  the existing unique-list tests. All three embedded sources match the
  round-1 probe sources. The regression covers the requested cases without
  weakening the existing assertions.

- **F2 resolved.** The CU-092 CABOL banner at lines 65–85 and 116–120,
  and `LIMITATIONS.md:10`/`:17`, disclose that unresolved WS-CARD-NAME is
  the empty token name and that burning exactly one such token can accept.
  They scope the authorizing-input fail-closed claim to Mint and explicitly
  say the template is not globally fail-closed.

  The executable source lines are unchanged. Compiling both the source at
  15ecf016d and HEAD with the supplied r3 compiler produces byte-identical
  **whole-program** UPLC at O0–O3 (106,636 / 97,633 / 73,794 / 56,588 bytes),
  establishing that Burn's logic is unchanged. Fresh O1 evaluation accepts
  the saved empty-name/-1 Burn with a normal nonzero input reference
  (unit, exit 0; CPU 38,113,626, memory 135,719). The nonempty-name Burn
  and Mint without its authorizing input still reject with error terms,
  exit 6. No authorization-input condition was added to Burn.

  Parsed ledger comparison finds exactly one changed row, CU-092 CABOL at
  `coverage.jsonl:341`, and exactly one changed key, `artifact_sha256`:
  `eae7b2a647cc1801eb0195f6178ddd6649c2cd727a755e89ca7cd37993087bcd`
  to `ee99d19818d57be2ed8f9809152b0395cb92dfad6dab17c234d880443d83fd39`.
  The new digest matches the current artifact. Row status and provenance
  fields are unchanged.

- **F3 resolved.** `lode/DEBT.md:416` labels D2 `(+fold-16 live)`;
  `:417` labels D1 `(+fold-8 live)`. These are exactly the two requested
  replacements, consistent with the saved variant evidence. All measured
  times and sizes remain unchanged; no timing rerun was needed.

- **Controller item answered.** `bytecmp.csv` and `bytecmp.log` agree on
  609 sources (253 examples, 356 test/contracts), 593 SAME and 16 DIFF.
  DIFF includes unsuccessful compilations: seven class-1 units now compile
  (CU-017/032/041/061/106/144/210), CU-229 times out on both sides, and six
  Midnight plus two test files fail with matching statuses and diagnostics.
  I compared all eight saved diagnostic pairs; their error diagnostics
  agree. The CSV records no UPLC byte differences where both sides compile.

  All five requested fresh r3 O1 spot checks match the CSV hashes, byte
  counts and saved HEAD artifacts. The three unchanged files also match
  the saved exact-base artifacts byte for byte:

  | Source | Bytes | CSV result |
  |---|---:|---|
  | `examples/aiken/vesting.cabol` | 74,557 | SAME |
  | `examples/aiken/hello_world.cabol` | 57,727 | SAME |
  | `test/contracts/length_of_test.cabol` | 54,754 | SAME |
  | CU-017 CABOL | 181,235 | base exit 1; HEAD exit 0 |
  | CU-210 CABOL | 214,931 | base exit 1; HEAD exit 0 |

  The earlier 70,260-byte vesting result belongs to the older `bin-merged`
  comparison. It is not an unexplained difference against the supplied
  exact-base evidence. CU-043/CU-057 are SAME when both compilers receive
  the corrected HEAD sources, as the report explains.

No remaining revision is required within this review scope.

**What I checked**

- Read the round-1 dossier, the complete five-commit diff, relevant resolver
  and helper code, the regression, CU-092 disclosures and executable arms,
  and the implementer's report/build/comparison/diagnostic evidence.
  `git diff --check 15ecf016d..HEAD` exits 0.
- Ran the saved independent probe driver:

  ```sh
  python3 /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/compile-examples-probes/r2/review_r2.py
  ```

  Exit 0: 25 public-CLI compilations, 43 evaluator calls (33 unit accepts,
  10 error-term rejects), 102 checks passed. Supplemental source, saved
  exact-base collision/control and census checks also pass (8 checks).
  The driver invokes `cabol compile SOURCE -O LEVEL -o OUTPUT` and evaluates
  only through the fixed full-path `pluc --timeout 20 OUTPUT --arg ARG`.
  Individual commands, statuses, hashes and raw outputs are retained in
  `compile-examples-probes/r2/{review_r2.py,results.json,run.log,supplemental.json}`
  under the probe directory above.
- Compiler: supplied `bin-compile-examples-r3/cabol`, SHA-256
  `e169523389b71bda41d16c4a2d90a21f3bb917bdee52133c918a70a9c99e2acc`.
  Evaluator: `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`,
  SHA-256 `83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8`.
- The controller's complete 609-source run and exact-base build are supplied
  implementer evidence, supported by the requested fresh spot checks.
  Its base executable/worktree was removed; I did not rebuild it or rerun
  the full census. CU-229's shared timeout remains incomplete compilation
  evidence, not a successful equivalence result. I inspected the OUnit
  regression and its supplied 12/12 log; I did not rebuild or rerun that
  executable. Fresh public-CLI/value-level checks establish the behavior
  reported above.
- Initial tree was clean. No dune, lake, build, commit, or product-source
  modification was performed. Only this dossier and probe files were written.
