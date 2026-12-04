Reviewer: codex gpt-6-astra, lane 76 review r8 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-12

# Verdict: REVISE

The six r7 witnesses are repaired, but rule 2 remains unsound: a performed `SEARCH ALL` changes its declared `INDEXED BY` variable without invalidating that variable's reaching representation. A minimal BASE-working program now faults; its group-store twin receives a false CBL-85. Both failures reproduce at default, O0, and budget 0. A direct-return twin proves the disputed value is native integer 1.

Reviewed branch `family/data-group-20261111`, HEAD `997f38bf3192614a11bcf69e44cb17e05f01a1a8`, round diff `a7553c3a0..997f38bf3`, against BASE `af229f683`. Reused the supplied clean `T/datagroup/r3/base-wt` compiler without modifying or rebuilding BASE. The requested HEAD build passed. Both worktrees remain clean. No source fixes, commits, pushes, or stash operations were made.

Here `T` is the takeover directory in the request; evidence paths below are relative to `T/datagroup/review-r8/`. `def` means default optimization, `O0` means `-O 0`, and `b0` means `CABOL_DEBUG_PERFORM_CALL_BUDGET=0`. Every UPLC evaluation used `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. Builds used one job; compile/evaluation subprocesses were bounded. Scratch and this review are confined to the requested review directory.

# BLOCKING finding

## B1. PERFORM/THRU misses SEARCH's actual INDEXED BY write

Locations at HEAD:

- `src/cps/transform_perform.ml:4506`: new `lane76_invalidate_perform_writes` relies on `collect_body_mutations`, with `include_search_indices:true` at line 4513.
- `src/cps/transform_perform.ml:2936`: the SEARCH ALL collector adds `table_name ^ "_IDX"`, not the declared index. The BASIC arm has the analogous incomplete selection at lines 2921–2925.
- `src/cps/transform_perform.ml:4780` and `:4791`: paragraph/THRU rest chains lower after that incomplete invalidation.
- `src/cps/transform.ml:5183`: actual SEARCH lowering obtains its bindings from `search_stepped_indices`; `:5262` records native integer positions. The caller's stale fact reaches raw-store selection at `:2683` or CBL-85 at `:2519`.

Minimal program, `adversarial/minimal/search-index-table-1.cabol`:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY IX.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO IX.
           PERFORM P.
           MOVE IX TO WT(1).
           GOBACK RETURNING WT(1).
       P.
           SEARCH ALL TAB WHEN IX = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
```

| Mode | BASE | HEAD |
|---|---|---|
| def | compile 0, pluc 0, `(program 1.1.0 (con data (I 1)))` | compile 0, pluc 6, `Type mismatch: in mkCons: element type does not match list element type` |
| O0 | same value; compile/pluc 0 | same fault; compile 0/pluc 6 |
| b0 | same value; compile/pluc 0 | same fault; compile 0/pluc 6 |

BASE costs: def/b0 CPU `6778680`, memory `29673`; O0 CPU `30170983`, memory `120595`.

`SEARCH ALL` ignores the previous index and binds native position 1. The collector instead invalidates `TAB_IDX`, leaving `IX=Data` from the initial MOVE. HEAD consequently puts native 1 directly into a list of Data rather than wrapping it with `iData`. This is a missed storage write, not an allowed Unknown fallback.

The false-refusal twin, `adversarial/minimal/search-index-group-1.cabol`, adds:

```cobol
       01 GD.
          05 GA PIC 9 VALUE 7.
```

and replaces the two statements after `PERFORM P` with:

```cobol
           MOVE IX TO GD.
           GOBACK RETURNING GA.
```

All three modes: BASE compile/pluc 0, `(program 1.1.0 (con integer 7))`; HEAD compile 1, located CBL-85 at **17:12**:

```text
[CBL-85] cannot MOVE a USAGE DATA value into the group GD; MOVE it into a USAGE DATA item or a PIC field.
```

The independent value witness, `adversarial/minimal/search-index-direct-1.cabol`, replaces the consumer with `GOBACK RETURNING IX`. BASE and HEAD both return **native integer 1**, with byte-identical UPLC at all three modes. Thus the new refusal is not authorized by the Data-to-group decision.

`adversarial/more/results.jsonl` extends the witness to a THRU range whose **middle paragraph alone** performs SEARCH ALL, and to an explicitly PIC-declared variable used as the index. The four combinations produce **12 BASE-success → HEAD-runtime-fault pairs and 12 BASE-success → false-CBL-85 pairs** across the three modes. Native-return twins establish the reaching integer. Reduced duplicates are retained separately in `adversarial/minimal/`.

Do not use the two-call b0 variant as evidence of this native-value failure: that shared path loses the index update on both versions, and its direct twin returns raw Data I7. Its group refusal is authorized. The single-call witness above fails cleanly in all three modes; the THRU witnesses independently establish transitive exposure.

Required correction: the representation effect must cover the actual storage bindings SEARCH writes, including declared indices, before lowering the caller's continuation. Adding only the example spelling would not address the collector/lowering disagreement. No fix was made in this review.

Reproduction: `python3 T/datagroup/review-r8/adversarial/minimal.py` and `.../adversarial/more.py`. Their result files retain exact compiler commands, explicit V3 input, complete diagnostics, evaluator output, and artifact hashes.

# Nonblocking notes

1. **Generator evidence is genuine but narrower than “621 independent semantic proofs.”** Its runtime expectations are literal source-family tables; they are not read from HEAD output. However, 1,588 identical-UPLC rows bypass the hand-derived expectation check and establish BASE parity instead. This is valid differential evidence, including for shared pre-existing faults. It does not prove those programs implement intended COBOL semantics. The generator mostly combines shallow families and does not cover B1's implicit SEARCH index effect.
2. **The analyzer is not an automatic gate for all earlier sets.** `r8/analyze.py:59–100` lists changes against r7 for manual review; those changes do not enter the generated-set failure count. The script also does not exit nonzero merely because that count is nonzero. The reported “66 changes” compares r7 HEAD with r8 HEAD, not BASE with r8 HEAD. Fresh replay confirms 57 former runtime faults repaired and nine former false refusals accepted. The author's description of all 66 as “BASE-fault → HEAD-success” is inaccurate.
3. **A fork after the prime compile is not a pristine process.** The suite's r8 B6 test really does compile prime and target sequentially in one process and evaluates the target against the required value. Its “fresh” fork inherits the parent's state, so the equality assertion alone would not establish isolation. The value assertion and this review's independently launched standalone-versus-sequential harness supply the discriminating evidence.
4. **Conservative joins still lose precision.** GOBACK arms remain in EVALUATE joins; MATCHING without OTHER retains the entry state although its unmatched path errors. These choices can reduce precision but do not by themselves manufacture a false representation on a continuing path. No additional blocker was established there.

# What was verified

## 1. Earlier probes, r7 B1–B6, and same-process isolation

Fresh replay of all earlier sets plus r7 branches/loops: **1,224 BASE/HEAD mode pairs**, using `replay/matrix_r8.py`. No missing sources or subprocess timeouts. Compiler exits, UPLC hashes and runtime results reproduce the author's corresponding rows. Three BASE O0 script-parameter evaluator parse-error strings differ only in the review-local output path/truncation; these are failures, not successful runtime evidence.

| BASE → HEAD classification | Rows |
|---|---:|
| success → same successful value/cost | 634 |
| refusal → refusal | 167 |
| runtime failure → success | 162 |
| success → authorized Data-to-group refusal | 143 |
| runtime failure → runtime failure | 90 |
| runtime failure → Data-to-group refusal | 28 |

All **60 BASE CBL-85 rows** remain refused with the same recorded diagnostics. There is no BASE-success → runtime-fault or successful-value change in these earlier sets. The 143 new refusals are the previously reviewed raw-Data group cases, not new r8 refusals. There are **698 byte-identical BASE/HEAD rows**. Compared with r7 HEAD, exactly 66 outcomes improve, with no new deterioration in this replay (`replay/r7-changes.json`).

The r7 branch set contributes 75 pairs: 69 equal successes and six BASE-fault → HEAD-success repairs. The r7 loop set contributes 30 equal successes. In particular, the r7 both-arm invalidations, paragraph/THRU/transitive writes, four loop-tail forms, repaired counter backedge, and whole/partial alias reads no longer reproduce their r7 failures.

Re-linked the r7 process harness against each compiler's installed libraries. Ran standalone target and successful-prime-then-target sequences in separate harness invocations at def/O0/b0: **12 executions**. HEAD's standalone and sequential UPLC are byte-identical per mode, and all six return the expected SELECT Data bytes. BASE standalone and sequential outputs are likewise identical but both hit its pre-existing integer-wrapper fault. Evidence: `process/success-sequence-results.json` and the paired `.uplc` files.

The requested same-process regression exists at `test/reg_CBL85_move_data_to_group.ml:9286`: it compiles prime, compiles target, compares to a forked compile, and evaluates the result. It passed within the 247-cell suite. The independent harness covers all three requested modes rather than default alone.

## 2. Rule-by-rule code audit

| Rule | Code and conclusion |
|---|---|
| 1: explicit Unknown and entry-aware joins | `transform_context.ml:609,640`; IF call at `transform.ml:2134`. Invalidation now records Unknown. Join enumerates entry plus both snapshots, falling back to the fork-entry value when a key is absent. Both-arm invalidations no longer resurrect Data. r7 B1 cases pass. |
| 2: transitive PERFORM effects | `transform_perform.ml:4506,4520,4770`; recursive named/range collection at `:2874–2879,3003`. Calls invalidate before their rest; wrappers recurse into the corresponding inline loop body. Simple writes, middle-range writes and nested calls pass. **Incomplete actual write collection makes B1 blocking.** |
| Shared-paragraph entry | `transform.ml:9146–9181,9415`. Guard uses program-wide may-writes, binders and alias bases as an Unknown over-approximation, and restores the snapshot afterward. Shared override parameters are invalidated too. This is conservative rather than an exact call-site join; it depends on complete write collection. Mixed pasted/shared runtime controls pass. |
| 3: loop rest state | VARYING `transform_perform.ml:3472,3590`; UNTIL `:3728,3822`; MAP `:4057,4127`; TIMES `:4362,4454`. Each saves the lowered rest-chain end state and restores it after lowering the body. The r7 erased-tail defects are repaired. Written names use Unknown as the permitted conservative fallback, not a computed fixed-point exit representation. |
| Counter joins | `transform_perform.ml:3316,3327,3433,3456`. Body-written counters become Unknown; exit Int requires native FROM and BY with no body counter write. r7 repaired-FROM/backedge cases pass. Preserving FROM for an otherwise unwritten counter does not establish a separate failure: a nonnative arithmetic backedge cannot successfully produce a later iteration through the reviewed lowering. |
| MAP key/value exemption | `transform_perform.ml:4058–4075`. Per-iteration TLets freshly bind key/value before body execution; straight-line writes subsequently overwrite the facts. Nested same-name MAP, body overwrite and CALL probes preserve BASE; six pre-existing nested-map failures are explicitly retained as failures. No blocker established for the exemption. |
| 4: REDEFINES reads/preamble | `transform_expr.ml:8140–8156`; `transform.ml:11640–11650`. Alias resolution precedes the cell lookup. Whole-window reads follow the base fact; partial numeric extraction yields Int. Alias initializers are skipped. r7 B5 and native alias-write controls pass. Raw-Data numeric-splice controls fault on BASE and cannot establish correct runtime alias writes. |
| 5: per-compilation cell | `transform.ml:8669` allocates a fresh reference rather than reusing `empty_context`'s reference. Same-process test and independent process harness both confirm B6 repair. |
| N1: exhaustive OTHER | `transform_evaluate.ml:52–88,205–239`; `transform.ml:8114–8148`. Joins seed from the actual OTHER end snapshot. Without OTHER, ordinary EVALUATE includes unchanged entry; MATCHING includes entry conservatively for its error default. TRUE/value chains and MATCHING are exhaustive among continuing executions when OTHER exists. Malformed scrutinee/field extraction can fail, but does not continue with an unrepresented value. GOBACK-arm snapshots are retained conservatively. New taken/untaken GOBACK probes pass. |
| Late fix 997f38bf3 | Entry lowers directly from preamble state at `transform.ml:9319,9525`; non-entry paragraphs remain guarded and snapshot-restored. Source inspection and one-arm/unperformed-write replay confirm the intended separation. No independent blocker found in this late fix. |

## 3. New adversarial work beyond the author's generator

Retained **214 programs / 642 mode pairs**, including reduced witnesses and deliberately failing controls. These are not 642 successful semantic checks. Complete outcomes and limitations are in the result files and `adversarial/REPORT.md`.

- **Deep nesting and THRU:** `nesting/` has 13 programs / 39 equal-success pairs covering a loop inside IF inside a performed paragraph inside a loop; TIMES/VARYING/UNTIL inner forms and tail writes; middle-only THRU writes, nested calls from a middle paragraph, and direct/TIMES/UNTIL/VARYING/IF wrappers. Values and UPLC remain BASE-identical.
- **Pasted and shared paragraphs together:** `nesting/mixed-paste-shared.cabol` passes all modes. Additional diagnostic compiles prove b0 keeps `ONCE-P` at one site and calls `TWICE-P` through a shared function at three sites, with captured `MV`. BASE/HEAD diagnostic artifacts exactly match the already evaluated b0 artifacts (`nesting/mixed-diagnostic.*.log`).
- **EVALUATE/MATCHING/GOBACK:** 24 TRUE/value-with-OTHER taken/untaken GOBACK success pairs; six MATCHING-with-OTHER/GOBACK success pairs; without OTHER, three matching successes and three expected no-match errors. No new false refusal or runtime regression.
- **SEARCH WHEN writes:** 18 successful inline/loop/paragraph controls. The implicit INDEXED BY write through PERFORM/THRU is the separate B1 counterexample above.
- **INSPECT/STRING/UNSTRING in loops and paragraphs:** successful STRING pointer cases; successful native UNSTRING target/pointer/tally controls; 18 successful numeric-table INSPECT tally pairs returning native2/Data I2/group7. Character INSPECT fixtures that fault on both sides are not counted as semantic successes. Some loop pointer/tally persistence quirks already occur on BASE and are retained, not endorsed.
- **CORRESPONDING then group-member reads:** nine numeric inline/loop/paragraph success pairs return Data I42. Correct direct qualified bytes-to-table store repairs BASE to Data B#616263 in three modes. The corresponding loop/paragraph bytes consumers still fault on both versions under conservative fallback; no runtime-success claim for those six rows.
- **REDEFINES writes then base reads:** native paragraph/loop controls preserve BASE. Seeding a numeric splice base with raw Data produces BASE faults, so those exploratory probes do not prove an additional regression.
- **Unknown binder fallback and nested MAPs:** `evidence-audit/binders/` contains 26 programs / 78 pairs: 63 equal successes, six equal faults, nine equal CBL-57 refusals. All 69 compiling pairs have identical UPLC. Covered SELECT/MATCHING/MAP names overwritten by CALL, both-arm CALL, performed CALL, native witnesses and group/table consumers. SELECT's fallback is guarded by `live_select`/no write or rebind (`transform_expr.ml:7950–7963`).
- **Arithmetic handler controls:** `nesting/` also tests ADD/COMPUTE NOT ON SIZE ERROR inside loops. Six apparent group-refusal candidates were checked with direct-return twins in `nesting/witnesses/`: both compilers actually return raw Data I42 after the loop. Those refusals are authorized, not blockers. This rejects the misleading source-level inference that a syntactic integer write necessarily reaches the consumer.

No additional blocking root was established. B1 alone violates both required safety properties.

## 4. Generator audit and fresh sample

The driver really compiles both binaries (`r8/matrix_r8.py:151–169`) and invokes the specified pluc for both artifacts (`:172–187`). It does not reconstruct BASE behavior from HEAD. There are 621 source programs / 1,863 mode rows.

`SETUP_RUN`, `ABS_RUN`, `run_of`, and `expect_of` in `r8/analyze.py` contain literal expectations tied to source families and fixed inputs. They are computationally independent of HEAD results. BASE-success rows cross-check applicable expectations. This does not establish the author's historical thought process, and the explicit identical-byte bypass and parity-only group expectations limit the semantic claim, as noted above.

Freshly reran **24 selected generator programs × three modes = 72 pairs**, spanning the families. Compile results, values and CPU/memory reproduce all sampled records; no discrepancy or new regression. Evidence: `evidence-audit/audit.py`, `sample-results.json`, `audit.log`. The complete 621-program author table was inspected; this review did not rerun all generated programs.

## 5. Sweep and FLAT-based fees

Inspected the supplied 799-source × def/b0 sweep: 1,293 SAME, 283 BOTHFAIL, 22 DIFF, zero MIXED/inconclusive after the recorded retries. This review freshly recompiled **all 22 DIFF rows / 44 artifacts**, covering 11 distinct source files. Every fresh artifact matches the author's stored artifact.

All 22 BASE/HEAD pairs have **exactly equal `pluc --echo --raw-debruijn` output and exactly equal FLAT byte sequences**, stronger than merely equal lengths. Thus these differences are alpha-renamings.

| Source, each def+b0 | Equal FLAT bytes |
|---|---:|
| `examples/complex/escrow_arbitration.cabol` | 601 |
| `examples/complex/hash_preimage.cabol` | 522 |
| `examples/complex/token_voting.cabol` | 804 |
| `examples/complex/treasury.cabol` | 710 |
| `examples/family/contracts/FC06-htlc-hashlock/cabol/ref.cabol` | 520 |
| `examples/nft-minting-example.cabol` | 444 |
| `examples/plutarch/multi_validator.cabol` | 472 |
| `examples/pluts/nft_minting.cabol` | 432 |
| `examples/plutustx/auction.cabol` | 580 |
| `examples/scalus/htlc_contract.cabol` | 520 |
| `lode/critical-review/language-idiomaticity-review-2026-09-12/contracts/cabol_demo2.cabol` | 560 |

Independently encoded 1,040 distinct stored scripts to FLAT and recomputed all **2,213 comparable matrix rows** using `44*flat_bytes + 0.0577*mem + 0.0000721*cpu`: **2,213 equal, zero rises, zero decreases**. This calculation uses actual FLAT lengths. It uses recorded evaluator CPU/memory, independently corroborated by the fresh earlier-set replay and generated sample. It is not a fresh runtime fee evaluation of all 799 tracked sources, nor does it include the newly discovered failing B1 programs as comparable successful pairs.

Evidence: `evidence-audit/sweep-results.json`, `fee-results.json`, `audit.py`, and `audit.log`.

## 6. Commands, focused checks, and limits

- `DUNE_CACHE=disabled direnv exec . dune build -j 1 @install`, bounded at 600 seconds: **exit 0**; `build.log` retained.
- `python3 T/datagroup/review-r8/replay/matrix_r8.py`: **1,224 pairs**; compile/evaluation subprocesses bounded at 180 seconds, pluc additionally bounded at 60 seconds. Only two small compiler workers; no parallel heavyweight build.
- `direnv exec . python3 T/datagroup/review-r8/process/link.py`: both harnesses link successfully, each bounded at 120 seconds. `python3 .../process/run-success.py`: 12 bounded executions as described above.
- `python3 T/datagroup/review-r8/focused/focused.py`: direct executable runs, sequential OUnit, review-local TMPDIR and exact pluc PATH, each bounded at 300 seconds. **All 488 tests pass**: CBL85 **247**, WOB OCCURS **25**, CBL58 **47**, CBL67 mixed comparison **14**, CBL67 binder/SELECT **85**, CBL67 Boolean/UTXO **25**, located CPS **45**. Logs retained under `focused/`.
- New probe commands: `nesting/probe.py`, `nesting/witness.py`; `adversarial/probe.py`, `more.py`, `minimal.py`, `inspect-list.py`, `corr-bytes.py`; `evidence-audit/binders.py`. Exact compiler/evaluator commands or drivers are retained alongside results; subprocess limits are 90 or 180 seconds, with pluc's 60-second timeout.
- `python3 T/datagroup/review-r8/evidence-audit/audit.py`: fresh generator sample, all sweep differences, and actual-FLAT fee recomputation; subprocesses bounded at 180 seconds.
- `git diff --check a7553c3a0 997f38bf3`: **exit 0**. Final HEAD and BASE `git status --short`: empty.

No full `dune test` was run. The author's full sweep and golden/source-map/register checks were read as supplied evidence; only the sweep's differing rows were freshly recompiled here. This review does not claim exhaustive soundness from finite probes, passing tests, or the absence of another counterexample. The demonstrated native-value runtime regression and false refusal require revision.
