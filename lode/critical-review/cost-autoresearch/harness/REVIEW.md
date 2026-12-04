verdict: REVISE
# Independent review of the cost harness and correctness guard
reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: grok-4.7

## Scope

Reviewed branch `family/cost-harness`, HEAD `6c21f04cb`, against `1d59af588`. The three commits are:

```text
6c21f04cb cost: verdict guard and compare
7d3820e1f cost: measurement harness and the fee score
d846ce04e cost: script-context library and the 13 malformed vesting shapes
```

Read the entire diff, the six implementation modules, all five test modules, the USAGE addition, and the requested plan sections. Compared the context library with `src/common/plutus_v3.ml`, `test/pascard/ep_test_context.ml`, and relevant `src/kernel/sc_fixture.ml` definitions. Used the supplied bin3 compilers and PATH `pluc`; no compiler build, Dune, Lake, commit, or compiler/source edit was performed. All probe files and generated artifacts are under the requested scratch directory. This dossier is the only worktree modification.

The fixture measurements, fee arithmetic, malformed-shape counts, and negative control reproduce. Nevertheless, the harness and guard **cannot serve as the cost-loop gate unchanged**: evaluator failures can masquerade as script rejections; non-unit results can masquerade as acceptance; changed context data and disallowed rejection-kind changes can silently compare equal.

Commands below run from this worktree and use these abbreviations:

```sh
S=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P="$S/codex/cost-harness-probes"
B="$S/bin3"
export PYTHONDONTWRITEBYTECODE=1
export TMPDIR="$P/tmp"
```

Evidence: `$P/review_probes.py` and `review-probes.log`; `$P/extra_probes.py` and `extra-probes.log`; `$P/reproduce.py`, `reproduce.log`, and the shorter `reproduce-summary.log`; generated JSON documents; `digests.txt`; `unit-tests.log`; `unknown-cases.log`; and `flat-debug.log`. Scripts record full commands, exit status, stdout, and stderr for subprocess probes. They import the reviewed modules without modifying them. The negative-control source was extracted independently from `git show 287036620:test/pascard/test_qr_locked_route.ml`.

## Findings with severity and exact required changes

### R1 — Critical: failures of the experiment are stored as script rejections

Locations: `scripts/cost/evaluate.py:139`, `:151`, `:168`; `scripts/cost/guard.py:145`; `scripts/cost/measure.py:192`, `:283`.

Every unrecognized nonzero evaluator exit becomes `reject/evaluator`. An outer subprocess timeout becomes the same row, without an exit status or diagnostic. The guard also represents a compile failure as the single row `{"name":"compile","verdict":"reject","reject_kind":"evaluator"}` and exits 0 after writing it. The cost measurement route does distinguish `compile_failed`, but returns 0 even when an advertised accepting context fails.

Own probes:

```sh
python3 "$P/review_probes.py"
```

Real `pluc`, invalid argument text:

```text
exit 1
Error parsing argument 1: <term>:1:22: Parse error: Expected data constructor name
CLASSIFY argument-parse-error ('reject', 'evaluator', None, None)
```

Real `pluc`, invalid UPLC text:

```text
exit 1
.../script-parse-error.uplc:1:10: Parse error: Expected VERSION but found NAME
CLASSIFY script-parse-error ('reject', 'evaluator', None, None)
```

A controlled subprocess exceeding `evaluate_arg(..., timeout=0.05)`:

```text
OUTER TIMEOUT {'verdict': 'reject', 'reject_kind': 'evaluator', 'cpu': None, 'memory': None}
```

Two identical compile-failure documents compare with exit 0, stdout `[]`, stderr `no flips`. Missing `pluc` raises `FileNotFoundError` instead of producing a rejection; that particular path currently fails closed. Missing compiler executables likewise raise rather than become rejection rows.

**Required changes:** separate script outcomes from experiment errors. Recognized UPLC error terms, recognized runtime builtin faults, and completed non-unit results may have script rejection classifications; parse failures, timeouts, signals/crashes, missing tools, compile failures, malformed/missing evaluator output, and unknown nonzero exits must invalidate the experiment. Preserve exit status and actionable diagnostic output. Matrix generation and measurement must fail on unexpected errors, and comparison must refuse an invalid matrix. Represent the five declared manifest gaps explicitly as unsupported/excluded coverage, rather than inventing runtime rejection or acceptance evidence. Add tests for each error category and for an error on a previously rejecting row; the latter must never pass as equivalent rejection.

### R2 — Critical: substring parsing fabricates acceptance and execution costs

Locations: `scripts/cost/evaluate.py:18`, `:19`, `:141`, `:144`; `scripts/cost/measure.py:205`.

Acceptance requires only exit 0 and the substring `(con unit ())` somewhere in stdout. It does not require the evaluated result itself to be unit. The cost regex takes the first matching substring from either stream, including text inside the returned value. Missing costs still produce an accepting outcome with null CPU/memory.

Real probe:

```sh
pluc --costs-stdout "$P/partial-lambda.uplc" --arg '(con data (I 0))'
```

The input is `(program 1.1.0 (lam ctx (lam x (con unit ()))))`. Exact output:

```text
(program 1.1.0 (lam x (con unit ())))
({cpu: 64100 | mem: 500})
```

Exit 0; the harness returns `('accept', None, 64100, 500)`. This is a returned function, not unit.

An even stronger real probe, input `(program 1.1.0 (lam ctx (con string "(con unit ()) cpu: 1 | mem: 2")))`:

```sh
pluc --costs-stdout "$P/unit-cost-string.uplc" --arg '(con data (I 0))'
```

Exact output:

```text
(program 1.1.0 (con string "(con unit ()) cpu: 1 | mem: 2"))
({cpu: 64100 | mem: 500})
```

Exit 0; `classify` returns `('accept', None, 1, 2)`: both the verdict and the measured cost are wrong. A completed unit result without a cost line gives `('accept', None, None, None)`.

This affects real manifest gaps too. Each of the three AdaBasic factory programs, after only one context argument, returns a lambda containing the unexecuted checks. The guard reports six accepts per program; even `(con data (Constr 0 []))` is reported accepted at CPU 64,100 / memory 500. The note that the unapplied script “accepts every context” is inaccurate: it returns a partially applied function.

**Required changes:** parse/validate the whole evaluated result and accept only a unit result. Parse the complete evaluator cost-line grammar, independent of the result text; require one unambiguous complete cost record for successful evaluation, and invalidate missing/malformed costs. The existing strict grammar in `src/backend/pluc_process.ml:17` and its last-complete-line scan at `:82` are useful precedents. Treat unapplied factories as unsupported until a genuine fully applied validator is available. Correct the factory note and USAGE behavior description. Add real or faithful subprocess tests for a residual lambda, the string above, non-unit results, missing costs, and multiple/embedded cost-like strings.

### R3 — High: a change from an explicit check to a builtin fault is silently passed

Locations: `scripts/cost/guard.py:198`, `:201`; `scripts/test/cost/test_guard.py:52`; `USAGE.md:708`. The plan explicitly excludes “a builtin fault in place of an explicit test” at `lode/language-family/cost-autoresearch-2026-10-13/PLAN.md:180`.

A real `(error)` produces `Evaluation error: Encountered error term`, classified `reject/check`. A real `unIData` applied to bytes produces:

```text
Type mismatch: unIData((B #)) failed: expected I (integer), got major type 2 (bytestring)
```

It is classified `reject/evaluator`. This machine fault is a genuine script rejection, unlike the infrastructure errors in R1. But the comparator treats those two script outcomes as identical, reports no change, and the unit test explicitly requires this behavior.

Own planted comparison:

```sh
python3 scripts/cost/guard.py compare "$P/compare-base.json" "$P/compare-check-to-evaluator.json"
```

Exact outcome: exit 0, stdout `[]`, stderr `no flips`. Only a rejecting row's kind changed from `check` to `evaluator`. The kind remains visible in the input documents, but the comparison emits no report of its change.

**Required changes:** preserve a distinct runtime-fault classification after implementing R1; report rejection-kind changes separately and make a check-to-fault replacement fail the gate under the current plan. At minimum, kind-only changes must never silently disappear from the comparison report. Update the test that currently enshrines the silent pass and update USAGE. Do not turn actual runtime faults into infrastructure failures merely to address this finding.

### R4 — High: comparison does not establish that the same programs and contexts were tested

Locations: `scripts/cost/guard.py:158`, `:185`, `:190`, `:196`, `:233`; `scripts/cost/measure.py:75`.

Rows record names and outcomes but no digest of the evaluated context. Comparison checks only names/verdicts. Any two single-case documents are paired even if their case IDs differ. Dict construction silently discards duplicate case IDs and duplicate row names. Empty documents pass; unknown case selectors produce empty successful runs. Evaluator and parameter metadata are recorded but not checked for compatibility.

An actual changed-context probe used the same bin3 PasCard UPLC and case. Without changing any worktree file, the probe replaced the in-memory `vesting_claim` builder's lower bound 2000 with 3000, regenerated every purpose/malformed/mutation row, and compared the documents:

```sh
python3 "$P/extra_probes.py"
```

Exact output:

```text
ACTUAL CHANGED CONTEXT DOCUMENT IDENTICAL True
CHANGED CONTEXT CLI 0 '[]\n' 'no flips\n'
```

Additional own comparison probes:

| Probe | Exit | Exact report |
|---|---:|---|
| Identical matrices | 0 | stdout `[]`; stderr `no flips` |
| One accept → reject | 1 | one flip, stderr `1 flip(s)` |
| One reject → accept | 1 | one flip, stderr `1 flip(s)` |
| Context removed on one side | 1 | flip with `changed:null`; stderr `1 flip(s)` |
| Case removed on one side | 1 | `the two matrices do not name the same cases` |
| Different single case ID, same rows | 0 | `[]`, `no flips` |
| Duplicate row hides an earlier opposite verdict | 0 | `[]`, `no flips` |
| Changed parameter digest and evaluator version | 0 | `[]`, `no flips` |
| Two empty matrices | 0 | `[]`, `no flips` |

`guard.py matrix --case NOT-A-CASE ...` and `measure.py --case NOT-A-CASE ...` each exit 0. Comparing the resulting empty guard document also exits 0 with `no flips`. Evidence is in `unknown-cases.log`.

**Required changes:** include a canonical digest of each actual evaluated context and a manifest/coverage identity. Validate nonempty expected coverage, unique case IDs and context names, valid statuses, matching case sets, matching context names **and content**, matching mutation configuration, and compatible evaluator/parameter inputs before comparing verdicts. Reject unknown selectors. Remove implicit single-case substitution; give the deliberate negative control an explicit mapping or use a common case ID. Missing context names already fail rather than pass, but should be reported as a coverage error, not a semantic flip. Add tests for all these conditions and the actual changed-context probe. Compiler/UPLC digests are expected to change in an experiment and must not be required to match.

### R5 — High: reused work directories can attribute stale UPLC to a new compiler

Locations: `scripts/cost/measure.py:136`, `:152`, `:153`; `scripts/cost/guard.py:95`, `:112`, `:113`.

Neither route removes the old output before compiling. A compiler that exits 0 without writing its requested output causes the harness/guard to evaluate the previous file and associate it with the current compiler digest. A repeated stable-work run is the documented deterministic path, so this is directly relevant to the proposed loop.

Own probe seeded `$P/stale-work/stale.uplc` with an always-unit validator, then called `measure_case` with a compiler executable whose entire behavior is `exit 0`. Exact result:

```text
STALE SUCCESS [('accept', 64100, '306c6ca7407560340797866e077e053627ad409277d1b9da58106fce4cf717cb', '12365701cbc83028e7044db470991689d62bff4825842af04b16246d03883404')]
```

The first digest is the no-output compiler and the second is the pre-existing script. No artifact was emitted in this compilation.

**Required changes:** remove expected outputs before invocation or compile into a fresh isolated directory, and require fresh successful artifact production before measuring or building a matrix. Apply this to ordinary and CardaLog profile outputs. Add a reused-directory regression where exit 0 without output is an experiment error, never a stale successful row.

### R6 — High: two of the six “well-formed” purpose seeds have incomplete V3 payloads

Locations: `scripts/cost/contexts.py:339`, `:348`, `:360`, `:366`, `:391`; inherited examples at `test/pascard/ep_test_context.ml:84`, `:88`.

The outer ScriptInfo tags/arity match the supplied OCaml constants, but those constants do not define nested certificate/proposal payloads. Copying the helper's dummy payloads does not make them valid V3 data:

- Certifying uses `Constr 0 [Credential]` for the certificate. V3 `TxCertRegStaking` at tag 0 needs **Credential and Maybe Lovelace**.
- Proposing uses `Constr 0 [deposit, Credential]`. V3 `ProposalProcedure` needs a third **GovernanceAction** field.

The primary [Plutus V3 type definitions and Data constructor indices](https://raw.githubusercontent.com/IntersectMBO/plutus/master/plutus-ledger-api/src/PlutusLedgerApi/V3/Contexts.hs) establish these payloads. Own schema probe output:

```text
PURPOSE SCHEMA certifying ['TxCertRegStaking needs Credential and Maybe Lovelace; actual arity 1']
PURPOSE SCHEMA proposing ['ProposalProcedure needs deposit, return credential, GovernanceAction; actual arity 2']
```

There is also a distinction between decodable Data shape and ledger-valid hash values: the default spending reference and every standard vesting reference contain the five-byte `c01tx`, while [V3 TxId is a 32-byte transaction hash](https://raw.githubusercontent.com/IntersectMBO/plutus/master/plutus-ledger-api/src/PlutusLedgerApi/V3/Tx.hs). Several purpose credentials and family literal keys are short synthetic strings. This does not invalidate the reproduced historical measurements, but they are not full ledger-valid context seeds.

**Required changes:** supply complete V3 certificate and proposal payloads in the six-purpose library and verify nested payloads against the V3 schema, beyond outer tag/field-count tests. Use ledger-sized hashes for contexts advertised as well-formed; retain explicitly labeled legacy/synthetic contexts where needed to reproduce historical measurements or literal-contract behavior. Do not silently rewrite the user-selected contract sources. Rebaseline the guard's context identity after this correction; copied invalid dummies must not be the only certifying/proposing seeds.

### R7 — Medium: the default PATH route records the wrong compiler digest

Locations: `scripts/cost/measure.py:114`, `:147`; `scripts/cost/guard.py:111`, `:136`; `scripts/cost/evaluate.py:22`.

Without `--bindir`, execution resolves a command through PATH, but hashing checks a relative `Path(case.compiler)` in the current directory. With bin3 first on PATH, the CABOL run succeeds using bin3, yet records the worktree's unrelated 180-byte `cabol` wrapper:

```text
PATH DIGEST [('accept', 'cabol', 'edca7dbcbfb048dfbcb25d4b9ba1cd6bc32427567bbe4ed1b8d7cb7771137ccf'), ...]
```

The independently hashed bin3 CABOL binary is:

```text
3270ba6387d4985c6f744ddf135b772af8341d6b13bd53fb514bd099f0ddb234
```

For languages with no same-named local file, the digest is null. Explicit `--bindir` runs correctly record the supplied binary digests.

**Required changes:** resolve the executed compiler via PATH before invocation, use that resolved path in the command and metadata, and hash that executable. Fail if it cannot be resolved. Test PATH resolution with a different same-named file in the working directory and with no local same-named file.

## Your reproduction runs

### Integrated measurement, determinism, and the five fixtures

Ran the full manifest twice with the same output/work paths:

```sh
python3 scripts/cost/measure.py --bindir "$B" --out "$P/measure.json"
```

Both exits were 0. Exact independent summary:

```text
MEASURE BYTE IDENTICAL True
MEASURE COUNTS cases 66 measured 61 rows 186 verdicts {'reject': 102, 'accept': 79, 'compile_failed': 2, 'no_accepting_context': 3}
AUTHOR METRICS DIFFER []
```

The comparison with the author's `baseline.json` checked CPU, memory, all three sizes, verdict/kind, UPLC/compiler/parameter digests, and both scores for every row. All agreed. There are 79 accepting-context rows across 61 measured programs, rather than just 61 rows.

| Language | CPU | Memory | Text bytes | Encoder flat bytes | Double-CBOR witness bytes |
|---|---:|---:|---:|---:|---:|
| CABOL | 25,030,723 | 89,504 | 50,147 | 763 | 769 |
| AdaBasic | 30,938,223 | 117,689 | 74,127 | 1,068 | 1,074 |
| Karda | 31,118,398 | 114,552 | 63,184 | 956 | 962 |
| CardaLog | 40,776,743 | 151,170 | 95,994 | 1,276 | 1,282 |
| PasCard | 55,800,042 | 222,339 | 177,547 | 2,027 | 2,033 |

This confirms the user's Karda size of 63,184; the plan's older 63,183 is historical. Each explicit bindir compiler digest and UPLC text digest is present and independently agrees with the file. Full hashes are in `$P/digests.txt` and `reproduce.log`.

The actual PATH evaluator is `/nix/store/2wj6ag35y9zwl0ci9kw7lnadlhmpg09b-pluc-0.1.0/bin/pluc`, SHA-256 `3e9abb12f8c881f26a7b81e861958710078a6a01118fc8c18dbbc7b7a04d968f`. Despite the store name, `pluc --version` says `pluc version 0.2.0`; the rows correctly record that string. The harness does not record an evaluator executable digest or identify its cost-model revision separately.

`script_sizes` counts raw `pluc --echo --output-format flat` bytes separately from UPLC text, then adds two CBOR byte-string headers. All five flat lengths are between 256 and 65,535, so each wrapper adds three bytes: witness = flat + 6. This agrees with `src/common/cip57.ml:119`, `:140`. Double wrapping is appropriate for the serialized script item in a witness: the Plutus serializer wraps Flat bytes, and the ledger encodes the serialized script as a bytestring. Primary sources: [serialiseUPLC](https://raw.githubusercontent.com/IntersectMBO/plutus/master/plutus-ledger-api/src/PlutusLedgerApi/Common/SerialisedScript.hs), [PlutusBinary CBOR encoding](https://raw.githubusercontent.com/IntersectMBO/cardano-ledger/master/libs/cardano-ledger-core/src/Cardano/Ledger/Plutus/Language.hs).

**Size-validation limit:** all five exported Flat files failed a same-evaluator read-back:

```sh
pluc --input-format flat --parse-only "$P/locked-fc01-cabol.flat"
```

Exit 1, stderr exactly `Parse error: Extra data after program`. The same happened for the other four and a six-byte small program. Debug output for that small program reads its bytes `01 01 00 22 49 81`, then reports version `1.1.1` and byte position 0 repeatedly; it does not establish a bad encoder output. No cause is assigned to the harness from this observation. Counting and wrapping the encoder output are verified; independent Plutus-compatible decoding/deployability of those bytes is unverified. Do not describe this review as an on-chain serialization qualification.

### Fee recomputation with exact rational arithmetic

Read the pinned parameter file independently using decimal strings and `fractions.Fraction`, without calling `fee_lovelace` for the expected answers. Parameters: `txFeePerByte=44`, `priceMemory=0.0577`, `priceSteps=0.0000721`, `minFeeRefScriptCostPerByte=15`. Its raw-file SHA-256 is `66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`, present on every measurement row and the matrix document.

| Language | Witness × 44 | Memory × 0.0577 | CPU × 0.0000721 | Sum, lovelace | Defined reference-price sum |
|---|---:|---:|---:|---:|---:|
| CABOL | 33,836 | 5,164.3808 | 1,804.7151283 | 40,805.0959283 | 18,504.0959283 |
| AdaBasic | 47,256 | 6,790.6553 | 2,230.6458783 | 56,277.3011783 | 25,131.3011783 |
| Karda | 42,328 | 6,609.6504 | 2,243.6364958 | 51,181.2868958 | 23,283.2868958 |
| CardaLog | 56,408 | 8,722.509 | 2,940.0031703 | 68,070.5121703 | 30,892.5121703 |
| PasCard | 89,452 | 12,828.9603 | 4,023.1830282 | 106,304.1433282 | 47,347.1433282 |

All five author scores and reference-price sums match exactly. `fee.py:108` parses JSON fractional numbers as Decimal; `:143` performs the sum; `:123` strips insignificant trailing zeros only. No float conversion, integer rounding, or `txFeeFixed` occurs. The default Decimal precision of 28 is ample for these quantities and pinned prices; this is not a claim about arbitrarily large user-supplied numbers.

The reference variant is verified **as its documented score**, substituting 15 for 44 on the same witness size. It is not a full ledger reference-script fee calculation: the ledger charges original script bytes and a tiered aggregate reference fee, rather than this simple witness-price substitution. Primary sources: [reference byte counting](https://raw.githubusercontent.com/IntersectMBO/cardano-ledger/master/eras/conway/impl/src/Cardano/Ledger/Conway/UTxO.hs), [tierRefScriptFee](https://raw.githubusercontent.com/IntersectMBO/cardano-ledger/master/eras/conway/impl/src/Cardano/Ledger/Conway/Tx.hs). The primary fee score likewise intentionally omits other transaction bytes and the fixed transaction fee, as requested by the plan.

### Field-by-field context check and mutations

`ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]`, `TxInfo` tag 0/arity 16, all six outer purpose tags and arities, `Just = Constr 0 [datum]`, `Nothing = Constr 1 []`, and `TxOutRef = Constr 0 [bytes, integer]` agree with the supplied local definitions. The incomplete nested purpose payloads and synthetic hash lengths are R6.

| TxInfo index | Field | Default representation checked |
|---:|---|---|
| 0 | inputs | List of TxInInfo |
| 1 | reference_inputs | List |
| 2 | outputs | List of TxOut |
| 3 | fee | Integer, correct for V3 Lovelace |
| 4 | mint | Map; nonempty builders use Bytes policy → Map(Bytes token → Integer) |
| 5 | tx_certs | List |
| 6 | wdrl | Map |
| 7 | valid_range | Constr 0 [lower bound, upper bound] |
| 8 | signatories | List of Bytes |
| 9 | redeemers | Map |
| 10 | datums | Map |
| 11 | tx_id | Bytes; standard TxInfo ID is 32 bytes |
| 12 | votes | Map |
| 13 | proposal_procedures | List |
| 14 | current_treasury_amount | Nothing |
| 15 | treasury_donation | Nothing |

Local field-order evidence: `src/common/plutus_v3.ml:19` and `scripts/cost/contexts.py:292`. The standard vesting validity interval is a closed finite lower bound at 2000 and a closed positive-infinity upper bound. Bounds are `Constr 0 [Extended, Bool]`, finite is `Constr 1 [Integer]`, positive infinity is `Constr 2 []`, and closures use False tag 0 / True tag 1. `interval_half_open` has an open finite upper bound. These tags agree with `src/common/plutus_v3.ml:109` and `test/pascard/ep_test_context.ml`'s interval helpers. ADA Value uses an empty policy and empty token name, each Bytes, in nested Maps. TxOut's address, Value, NoOutputDatum, and Nothing reference script agree with `src/kernel/sc_fixture.ml:121`, `:204`.

All 13 named variants match their names. Each preserves the TxInfo and redeemer and changes one **subtree location** in ScriptInfo: the Maybe wrapper, its datum, or the reference. `maybe_nothing` is valid Maybe data but absence is unacceptable to this fixture; the suite name “malformed” is shorthand for the fixture's invalid inputs. Replacing Just by Nothing changes wrapper tag and arity at one location; `maybe_nothing_extra` also replaces its payload while changing the wrapper. Thus “one place” is true at subtree-replacement level, not “one primitive attribute changes” for every variant. No unrelated field is changed.

Independent traversal enumerated every Constr child, List element, and Map key/value directly, without using `node_paths` or `_child_slots` as the oracle. For all 22 distinct manifest accepting builders, every node at depth ≤8 has a mutation; the deepest actual builder node is depth 7. Names, order, and rendered mutants are deterministic. No generated mutant is Data-equal to its seed, and no duplicate rendered mutant occurred for these builders. Standard vesting has 35 visited nodes and 96 mutants. The integrated locked matrix has 118 rows: 6 purposes + 1 accepting + 2 rejecting + 13 named shapes + 96 mutants.

A mutant need not be malformed or semantically different. The generic generator can change an open positive-infinity closure (False tag 0) to closed (True tag 1) through `wrong_tag`. Both are well-formed and denote the same unbounded interval. Own real PasCard probe accepted both at CPU 55,800,042 / memory 222,339. Standard seed mutations also include valid fee increments and deadline increments that preserve the contract's accepting path. These are legitimate baseline outcomes; an accepted mutant alone does not prove a dropped check. Conversely, the standard seed's True tag 1 → tag 2 upper-closure mutant is malformed and is accepted by PasCard because that path does not inspect the upper closure. The guard preserves observed behavior; it does not certify complete V3 validity checking.

### Full guard matrix and malformed-shape reproduction

```sh
python3 scripts/cost/guard.py matrix --bindir "$B" --out "$P/matrix.json"
```

Exit 0. Own exact summary:

```text
MATRIX COUNTS 66 8519 {'check': 1614, 'evaluator': 1391}
AUTHOR MATRICES ROWS IDENTICAL True
```

The 1,391 `evaluator` rows include the two compile placeholders. This category cannot currently establish how many were script runtime faults versus experiment errors because the diagnostics are discarded.

| Language | Named shapes rejected / 13 | Named shapes accepted |
|---|---:|---|
| CABOL | 11 | `datum_extra_field`, `reference_extra_field` |
| AdaBasic | 10 | `reference_tag_1`, `reference_extra_field`, `reference_integer` |
| Karda | 10 | `reference_tag_1`, `reference_extra_field`, `reference_integer` |
| CardaLog | 10 | `reference_tag_1`, `reference_extra_field`, `reference_integer` |
| PasCard | 13 | none |

All match the user's and author's reports. These are **pre-equalization diagnostic matrices**. The rulings require all five to reject all 13 before taking the loop baseline (`PLAN.md:225`); this review does not approve these unequal matrices as that baseline. Equalization is a separate compiler work package, not implemented by these commits.

### Negative control

```sh
python3 scripts/cost/guard.py matrix \
  --source "$P/locked_declared_record.pascard" \
  --binary "$S/../del-pascard/pascard-pre.exe" \
  --compiler pascard --language pascard --id deleted-pascard \
  --accepting vesting_claim --rejecting vesting_unsigned \
  --rejecting vesting_early --vesting-fixture --out "$P/neg-old.json"
python3 scripts/cost/guard.py matrix --bindir "$B" \
  --case locked-fc01-pascard --out "$P/neg-bin3.json"
python3 scripts/cost/guard.py compare "$P/neg-old.json" "$P/neg-bin3.json" \
  --out "$P/neg-compare.json"
```

Generation exits: 0 and 0. Comparison exit: 1; stderr exactly `21 flip(s)`. The old compiler accepted 7 of 13 named shapes: `datum_extra_field`, `datum_tag_1`, `maybe_just_extra`, `maybe_tag_2`, `reference_extra_field`, `reference_integer`, and `reference_tag_1`. Bin3 accepted none. The comparison reports those seven flips and 14 mutation flips, all accept → reject. This validates the requested negative control; it does not exercise the R1–R4 failure paths.

### Manifest spot checks and five declared gaps

Manifest counts: 66 cases = CABOL 9, AdaBasic 14, Karda 14, CardaLog 16, PasCard 13. Exactly five have no accepting assignment. The following five spot checks use different languages and FC numbers, read the actual contract source, and re-evaluate its fresh compiled output through real `pluc`:

| Program and source evidence | Accepting-path evidence | Discriminating rejection |
|---|---|---|
| FC02 PasCard, `examples/family/contracts/FC02-hello-owner/pascard/port.pascard:5` | `hello_ok`: exact `Hello, World!` redeemer and the source's owner signer; accept, CPU 13,944,614 / memory 54,416 | `hello_bad_message` keeps signer and changes message to Goodbye; reject/check. `hello_unsigned` also reject/check. |
| FC03 AdaBasic, `examples/family/contracts/FC03-multisig-threshold/adabasic/port.abas:7` | `multisig_two`: source signer A and B satisfy the two-of-three formula; accept, CPU 19,224,871 / memory 76,981 | `multisig_one` leaves A only, so no conjunction holds; reject/check. |
| FC04 Karda, `examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda:13` | `mint_one`: one input with `11` repeated 32 bytes, index 0, one NFT quantity 1 under current policy; accept, CPU 17,288,576 / memory 68,712 | `mint_no_input` removes authority input; reject/check. `mint_zero` keeps input but sets quantity 0; reject/check. |
| FC05 CardaLog, `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:22` | `vault_family_claim`: Claim tag 0, beneficiary signer, 40 lovelace to beneficiary, lower bound/deadline 1000; accept, CPU 73,639,903 / memory 279,875. Cancel also genuinely accepts. | `vault_family_underpaid` changes payment 40 →39 only; reject/check. Early and wrong-signer variants also reject/check. |
| FC06 CABOL, `examples/family/contracts/FC06-htlc-hashlock/cabol/ref.cabol:45` | `htlc_cabol_claim`: CLAIM, correct SHA-256 preimage and buyer signer; accept, CPU 18,582,549 / memory 63,524. REFUND with seller after deadline also accepts. | `htlc_cabol_bad` changes preimage to guess, preserving datum and buyer; reject/check. Wrong signer and refund exactly at deadline also reject/check. |

All listed rejecting probes exit 1 with `Evaluation error: Encountered error term`; output contains no cost. The source conditions and the one-condition negative probes together distinguish actual policy execution from always-accept artifacts. This source-and-runtime spot review covers five programs; it is not a semantic audit of all 61.

The full run independently confirms CardaLog FC04 and FC06 port compile failures, respectively:

```text
CLOG-E2001: .../FC04-nft-mint-one-shot/cardalog/port.clog:3:1-3:16: predicate `authority_spent` is not declared
CLOG-E2001: .../FC06-htlc-hashlock/cardalog/port.clog:2:1-2:19: predicate `tx_redeemer_sha256` is not declared
```

AdaBasic FC05 claim/cancel and FC06 refund compile without parameters but have no authentic accepting context assigned. Independent valid CBOR Data sidecars supplied via `--params` each fail with exit 1:

```text
error: [ABAS-PARAM-SIDECAR-SCOPE] adabasic compile: --params binds the canonical CONTEXT PARAMETER section; this validator declares PARAMETER bindings for the factory routes, which bind values from the contract policy flags, so the sidecar would be silently unapplied — refusing instead (SUB-PARAM-1: the applied instance is the only deployable artifact)
```

This matches `src/adabasic/adabasic_canonical_cli.ml:218`. Their raw one-argument results are residual lambdas, not fully evaluated accepting validators (R2). I confirmed the documented sidecar limitation; I did not prove that no other factory application mechanism could supply a useful case in future.

### Unit tests

```sh
python3 -m unittest discover -s scripts/test/cost -v
```

Exit 0; exact result:

```text
Ran 21 tests in 0.778s

OK
```

A later captured run also passes; `unit-tests.log` retains its output. The tests meaningfully exercise decimal arithmetic, CBOR header boundaries, stable mutation order, both flip directions, CLI flip exit status, and deterministic rows using fake tools. They do **not** cover parse errors, timeouts, crashes, missing tools/costs, partial result functions, embedded result/cost strings, stale output, PATH hashing, changed context contents, coverage mismatch/duplicates/empty selection, or nested certificate/proposal schemas. The mutation traversal oracle shares the production traversal helpers. The kind-only comparison test actively asserts the incorrect silent pass. Passing these tests does not qualify the gate; required regressions are specified in R1–R7.

## What you did not check

- No Dune, Lake, compiler build, full language behavior suites, optimization sweep, strictness equalization, or cost-loop experiment. Those were outside this review or explicitly prohibited.
- No independent evaluator/cost-model conformance qualification against the pinned protocol's full V3 cost model. The real PATH evaluator produced repeatable matching CPU/memory, but this review does not establish live-chain execution prices beyond the requested fixed fee formula.
- No live-chain transaction, submission, serialization/deployability qualification, or independent Flat decoder. The attempted same-`pluc` Flat read-back fails as recorded above; exported size counts must not be represented as completed on-chain conformance evidence.
- No whole-corpus accepting-context discovery. The reviewed manifest is core-only, and the five explicit gaps remain gaps. The guard cannot detect a removed check for an unrepresented shape; same-cost repeated acceptance of a semantic no-op mutant is not evidence of a defect.
- No semantic review of every accepting assignment beyond the five specified spot checks and the locked fixtures. Running all rows reproduces their outcomes, not a proof of every contract's intended semantics.
- No fix was made. R1–R7, their regressions, and a fresh compatible baseline require author revision before this harness/guard can be accepted as the gate. The separate equalization ruling still applies before the loop starts.
