**APPROVE — exact Karda R2 source/test delta only. K1 is CLOSED.**

Independent Astra review of `1178aa2af383ec39a82115a4317599da072ffb29..50c3ccbade77ab0761757920645e27247c276ad7`, in `/Users/angerman/Projects/zw3rk/cabol-karda-astra-completion-20260908`, on 2026-09-08. No additional actionable defect was found within the requested compiler occurrence-propagation and R2-local API scope. This approval permits controller consideration of this exact repair for composition. It is not full Karda qualification or approval of a later composition.

The original campaign's exact-base, same-substrate API proof remains **PENDING**. Its invalid `Unit`-placeholder CRC claim remains **RETRACTED**. R2-local evidence does not close that original proof obligation.

I read root `CLAUDE.md`, including the current Astra-only override, the complete preserved `KARDA-STAGED-ASTRA-CLEARED-REVIEW.md` REQUEST CHANGES report, and the complete final `KARDA-ASTRA-R2-REPAIR.md`. No applicable `CONTEXT.md` was found on the root, src/karda, or test/karda ancestor paths. Review was limited to this six-file delta and its immediate construction/validation callers. No nested agents, provider dispatch, repository edits, commits, pushes, project builds, installs, full test gates, or protected artifact changes were made. The giant writer log was not read. New review evidence is confined to this report and `karda-r2-independent-review/` beside it.

**Finding closure and source evidence**

K1 concerned actual checked residual operations carrying another operation's coordinate before optimization. The repair changes the constructor spans, including operand spans. It does not merely adjust a declaration table or assign locations after construction.

| K1 component | Exact repair and review evidence | Disposition |
| --- | --- | --- |
| FC01 filter and sum | `src/karda/fc01_cps.ml:133`, `:141`, `:147`: tag decoding uses `credentials`; `PAdd` and both operands use `paid`; `PEq` and both operands use `matches`. Selection control keeps `selected`. The accumulator seed at `:171` uses `paid`. | CLOSED |
| FC05 output filter and sum | `src/karda/fc01_cps.ml:257` onward applies the same split. The reduction result and receiving continuation use `paid`, including `:423`. | CLOSED |
| FC05 beneficiary/custodian siblings | `src/karda/fc01_cps.ml:286` onward separates the custodian equality, tag decoding, head/tail extraction, decision operand, Boolean updates, and seed from the beneficiary origin. The beneficiary counterparts retain their origin. | CLOSED |
| Output-mask private residual | `src/karda/output_mask_residual.ml:235` supplies operation 0/1/2/3 spans as projection/filter/selection/sum. `src/karda/array_live_impl.ml:208` accepts those private parameters and uses them on primitives and operands; `:220` gives terminal outcomes the threshold/root origin. | CLOSED |
| Terminal outcomes | `src/karda/fc01_cps.ml:23`, `:81`, `:229`: `_terminal` selects the checked require statement; halt/unit/error construction uses it. The explicit `_program` anchor remains separate. | CLOSED |

I checked the invariants behind these lookups. FC01 and FC05 validators accept the fixed canonical binding layout with one terminal require. Thus `_terminal` does not ambiguously select among multiple accepted requires. `Array_ir.lower_output_mask` constructs exactly `[credentials; matches; selected; paid]` in that order, using each checked RHS span, and sets `paid` as the root. The new private indices therefore refer to the intended operations. The output-mask threshold is a host argument; its terminal/root attribution is the checked `paid` operation, not a fabricated source require.

FC05's list-construction helper now takes its caller's span. The signer-list scaffold uses the terminal control span and no longer captures output selection. Its beneficiary/custodian operations still carry their own explicit spans. This is construction-time propagation, with no use queue, global location state, or generated-name-to-location retrofit. Existing declaration tables are separate and unchanged.

All four implementation-file changes preserve runtime primitives, values, branch structure, iteration bounds, traversal order, and fresh-name calls. The additional role lookups are valid under the checked-plan invariants. I found no changed UPLC operation or validation behavior in this delta.

**Public raw behavior and semantic controls**

`src/karda/array_core.ml:639` retains its public call shape, supplies the former common synthetic span to every new private span parameter, and strips locations. The unchanged public `Fc05_cps.program` facade also retains its call shape, supplies one synthetic span, and strips locations. `array_live_impl` and `fc01_cps` remain private modules in the unchanged `src/karda/dune` inventory.

A new small external review client compiled against the existing installed package checks the projection primitives and all their operands on the repeated FC01, FC05, and output-mask walks. It also checks FC05 custodian extraction primitives and operands against the beneficiary negative control, and FC01/FC05 terminal unit operands against the selected negative control. All pass. For the two-row fixtures, it directly compares public raw Array_core and Fc05_cps bodies with the stripped checked bodies and requires the raw bodies to contain no locations. Both comparisons pass. Source, command, output, and exit evidence are retained in `karda-r2-independent-review/supplement*`.

The preserved before/after signature clients were rerun from copied binaries. Their outputs are identical to each other and to the preserved logs. I counted 15 signature records and 39 digest comparisons: three stripped CPS bodies, then three fixtures × O0–O3 × stripped UPLC AST / pretty / compact. The SHA-256 of the 15 signature lines, with a final newline, is `bc91910d3e20454a85f236d462e7f463b6234b712b55b43aa660d499ec37e46c`, matching the writer's comparison. This is a signature-set hash; the full log also contains optimizer messages and has a different hash. These controls cover three two-row fixtures. They are not general formal semantic equivalence or published-artifact qualification.

**Tests and the original diagnostic probe**

The exact delta contains four implementation files, the new 217-line regression suite, and its additive Dune entry. Existing tests are not modified. I compared the original 22-case suite and the existing bounds and three residual suite sources with the exact R2 base. They are unchanged. `git diff --check` passes. The two commits are RED `0d0dea5669e46d120530cb7170e30d913a578b4d` and GREEN `50c3ccbade77ab0761757920645e27247c276ad7`.

The new suite has ten origin-regression cases and three located/stripped identity controls. Its primitive checks are nonvacuous, cover repeated unrolling, and assert both exact origins and rejection of the wrong selected/sibling origin. Operand checks inspect each actual operand subtree. O0–O3 checks inspect variable leaves in actual UPLC primitive applications, where this compiler carries locations. They require phase origins to survive while an unused early origin is removed after O0. They do not assert unsupported builtin-node annotations. The corrected preserved RED run reports 13 tried, 10 failures, 0 errors, 0 skips; the final suite includes the later terminal-origin refinement.

| Suite | Preserved final writer result | Independent execution in this review |
| --- | --- | --- |
| `test_residual_operation_origins` | 13/13, exit 0 | Copied binary: 13/13, exit 0 |
| `test_ox_cps_spans` | 22/22, exit 0 | Existing binary: 22/22, exit 0 |
| `test_fc01_residual` | 6/6, exit 0 | Not rerun |
| `test_fc05_residual` | 7/7, exit 0 | Not rerun |
| `test_output_mask_residual` | 6/6, exit 0 | Not rerun |
| `test_enrolled_bounds_purpose` | 13/13, exit 0 | Not rerun |
| `test_fl_w2_installed_client` | 10/10, exit 0 | Not rerun |

Thus the preserved focused result is **77 passing cases**; the independent suite replay is **35 passing cases**, plus the diagnostic/signature/supplement clients. These are not 77 newly rerun cases. The original two shared paid-phase assertions now pass unchanged on this composed candidate. This establishes their observed result on this tip; it does not re-review the shared repair's source.

The preserved bounds log retains 10 installed/direct identities; signer/output/input/policy counts 40/4/4/4; inner-policy 1; noninterference 4; 10 correct purposes; 50 wrong purposes; 10 diagnosed source mutants; 0 compiled mutants; 52 bound walks. The separate Cancel case remains in the unchanged suite. No full bounds or installed-client gate was rerun under PasCard's heavy-slot restriction.

The original review probe source is byte-identical to the R2 replay source, with SHA-256 `da913e820977db03f8e514a663894391b1f38dec434b7c53e011d9ee4c9ae1ee`. The copied replay binary exits 0 and reports:

| Operation | Correct checked and actual CPS coordinates |
| --- | --- |
| FC01 filter / sum | `2:9-2:40` / `4:6-4:17` |
| FC05 filter / sum | `2:9-2:40` / `4:6-4:17` |
| FC05 custodian / beneficiary | `7:18-7:51` / `6:20-6:55` |

The payment/time positive controls also retain their checked coordinates. The probe's closing sentence about mismatches is a stale hardcoded diagnostic summary. It is not a fresh failed assertion and is not used as evidence. The actual traces, strengthened regression assertions, and source construction establish closure.

One review setup attempt is retained: copying the original 22-case executable outside the repository caused exit 2, `Failure("could not find project root")`, before tests ran. `test_ox_cps_spans.ml:108` searches upward from `Sys.executable_name`. Running the existing executable in place, with OUnit output/cache disabled, resolved this and passed 22/22. No source or test change was needed.

**R2-local API evidence and its exact limit**

I independently parsed the unit-name/self-CRC row from all 34 raw before objinfo files and all 34 raw after files. Every self CRC is a real 32-digit hexadecimal value, matches its snapshot, and equals its counterpart. I also ran fresh `ocamlobjinfo` on all current installed public CMIs: every complete output equals the preserved after output, and every current CMI hash equals the after snapshot.

The installed public unit inventory matches. All 86 substrate CMI hashes match before/after and the current installed files. All 29 public `.mli` hashes and `src/karda/dune` match before/after and current source. No public signature, baseline, or inventory file changes occur in the Git range.

The before snapshot records HEAD `1178aa2af383ec39a82115a4317599da072ffb29`. The after snapshot records the then-current RED commit `0d0dea566...`, while repaired source was still uncommitted. It must not be described as a snapshot whose HEAD field already named the final GREEN commit. Fresh comparison to the current final-tip CMIs, source hashes, and build-source copies confirms that its after API data still describes this candidate. The baseline is preserved R2-start evidence, not an independently rebuilt baseline in this review.

Only **33/34 CMI files are byte-identical** before/after. `Cabol_karda__Fc05_cps` keeps public self CRC `641d631b29343921087a0047a2f8c267`, but its imported private `Cabol_karda__Fc01_cps` CRC changes from `319a24cd053296ab0618b66ddbdff6e8` to `3b4fbcdf1ddf873f38da62fa984eba98`. This is the sole raw objinfo delta. It supports public self-signature stability, not an assertion that all CMI bytes or imported private assumptions are unchanged. The raw import difference remains preserved.

The older `karda-astra/public-self-crc.json` still has SHA-256 `b5c4efee3f6f5c5ca00fd852970c7612b2b86f8a71db482a5ef951f05c7bd7bb`. Its `Unit` placeholders are invalid proof. The old 12-difference comparison used a substrate without TLocated and remains unsuitable for attributing an API change to the original frontend range. Neither result is upgraded. The original `d5eb11e31..fefba12d4` campaign still needs its own exact-base frontend baseline on the same substrate.

**Provenance, commands, and composition boundary**

All six reviewed source/config files match the final Git tip and the hashes in `karda-r2-final-evidence.json`. All five changed `.ml` files match their Dune build-source copies; the Dune configuration has no such copy and is treated as source evidence. Current installed Karda `.cmxa`, `.a`, and CLI hashes match the preserved probe provenance. This is source/build-copy and library attestation plus existing-binary execution, not a fresh clean rebuild.

Independent binary commands used `timeout --kill-after=5s 120s`, with exact argv, binary hashes, logs, and outcomes in `karda-r2-independent-review/runs.json`. OUnit commands added `-runner sequential -no-output-file -no-cache-filename`. The supplement used the inherited Nix OCaml tools and candidate install directory first in OCAMLPATH:

```sh
timeout --kill-after=5s 120s ocamlfind ocamlopt -package cabol.karda,ounit2 -linkpkg -o supplement.exe supplement.ml
timeout --kill-after=5s 120s ./supplement.exe
```

Both exited 0. Only this external client was compiled; no project library or dependency was built. The pre-existing duplicate-digestif findlib warning is retained. Read-only exact-range diff/status checks, raw CRC extraction, hashes, and comparisons are recorded in `karda-r2-independent-review/verification.json` and this report. All actual client executions completed promptly within their limits.

The R2 base already includes the shared paid-output phase repair. Approval closes K1 for the exact R2 delta on that base and accepts the R2-local public self-CRC evidence with the import limitation above. The original campaign baseline comparison, full install/lane gates, separate map/artifact review, and any later composition checks remain controller-owned. No L4, PREP_CEK, Wave 6, full campaign, publication, or push approval is granted. The smallest next work is the reserved same-substrate original-baseline comparison and full install/lane checks when the controller grants the heavy slot.
