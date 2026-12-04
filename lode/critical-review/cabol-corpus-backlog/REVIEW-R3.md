# REVISE — reviewer: gpt-6.1-sol — HEAD 2f5c5ae49

Three BLOCKING findings under this round’s explicit rules: one newly demonstrated accept-to-fault regression, disclosed moved faults, and weakened expectations. Reviewed against MAIN `859baa83d`; built the exact HEAD archive in scratch. All evaluations use only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.

`T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover`; `P=$T/codex/eq/corpback-probes/r3g`. Sources, arguments, UPLC, logs and JSON results are saved under P.

1. **BLOCKING — SELECT REFERENCE-INPUT shadows a candidate WS leaf with Data.** `src/cps/transform.ml:8297–8311` checks the WS declaration and procedure targets, but does not exclude environment/preamble bindings. The reference-input walker binds the selected name to the inline datum at `src/cps/transform.ml:9001`. Thus the claimed native-initial-value invariant is false even without a procedure write.

   `select-reference-shadow.cabol` contains:

   ```cobol
   REFERENCE-INPUT-CONTROL.
       SELECT FEED ASSIGN TO REFERENCE-INPUT
           AT SCRIPT-HASH
           "cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd".
   ...
   WORKING-STORAGE SECTION.
   01 FEED PIC 9 USAGE DATA VALUE 7.
   ...
       IF FUNCTION EQUALS-DATA(FEED, 7)
           ACCEPT ELSE REJECT END-IF.
   ```

   The saved V3 context includes a reference input at that script credential, with inline datum `I 7`. FEED’s procedure occurrence is a W4/FUNCTION read, but its runtime value is the selected Data. HEAD removes its mark and emits `iData` around that Data. MAIN’s mark correctly prevents this.

   | Compiler | Both redeemers I 0/I 1, both levels |
   | --- | --- |
   | MAIN | exit 0; `(program 1.1.0 (con unit ()))` |
   | HEAD | exit 6; `Type mismatch: Expected integer constant` |

   Reproduce: `python3 "$P/alias_probe.py"`. It invokes each compiler as `compile SOURCE -o OUTPUT [-O 1]`, then fixed pluc as `--timeout 20 OUTPUT --arg CONTEXT`. Complete source and dedicated `select-reference-shadow.context{0,1}.arg` files are saved. Resolve the actual binding before unmarking, or conservatively retain marks for names installed by environment/preamble lowering.

2. **BLOCKING — CU-129 still moves faults on non-finite upper bounds.** The unmark at `src/cps/transform.ml:8311` gets execution past the token lookup into the unchanged finite-only extraction at `src/cps/transform_validate.ml:484`.

   Concrete inputs: quantity 7 MYIELD under own policy, owner signature, redeemer `Constr 0 []`, lower bound NegInf, upper bound PosInf or NegInf. At both levels:

   | MAIN | HEAD |
   | --- | --- |
   | exit 6; `Type mismatch: Expected data constant` | exit 6; `Evaluation error: headList: empty list` |

   Reproduce: `python3 "$P/classify.py"`; rows `prior-mint/owner/posinf` and `prior-mint/owner/neginf-upper`, with corresponding saved `.arg` files. This limitation was disclosed in earlier reviews; it is not a newly discovered decoder defect. Nevertheless, this round explicitly makes a moved fault blocking. The NegInf-upper case also remains outside the source-correct exception: the documented source relation accepts it with the owner signature, while HEAD faults.

3. **BLOCKING — move-chain expectations were weakened.** `test/reg_ws_databind_flows.ml:599–603` changes HEAD’s hit expectation from acceptance to a Data-type fault, and its miss expectation from a clean error-term rejection to that fault. `git diff 1e6011501..2f5c5ae49 -- test/` shows both changes. These are newly added tests relative to MAIN, so the base-to-HEAD diff alone conceals the reduction.

   The stated reason is factually correct: the valueless MOVE destination retains MAIN’s mark; MAIN and HEAD generate byte-identical UPLC and fault on both cells. `python3 "$P/chain_cell.py"` reproduces exit 6, `Type mismatch: Expected data constant`, for both cells and levels. Direct replay with the saved round-2 compiler confirms the former hit accepts and the former miss cleanly rejects (`chain-cell-r2-results.json`). Matching MAIN explains the fallback, but does not preserve those prior assertions; this is blocking under the requested no-weakened-assertion rule.

**NONBLOCKING — previous probes.** Replayed all 61 saved r1/r2 programs with both redeemers and both levels: 416 evaluations and 36 compiler refusals. All outcomes match MAIN after normalizing compiler-specific artifact filenames. All 104 successful MAIN/HEAD UPLC pairs are byte-identical; all 18 refusal pairs match. This includes the implicit 500-link chain. Command: `python3 "$P/replay.py"`; evidence: `replay-results.json`, `replay-pairs.json`.

**NONBLOCKING — corpus spot-check.** Independently compiled 20 tracked files at both levels: all 40 MAIN/HEAD pairs are byte-identical. Selection and hashes are in `survey-files.json` and `survey-results.json`; command: `python3 "$P/survey.py"`. CU-129 and CU-131 additionally differ at both levels, consistent with the reported added wraps. The report’s saved A/B/C and S1–S4 classifications reproduce. On the previous 15 CU-129 contexts, HEAD gives five accepts, eight clean rejects and the two faults above per level; MAIN gives 13 Data-type faults and two clean rejects. CU-131’s six previous contexts still cleanly reject. An additional mint/thread/owner context reaches the constant reads: MAIN faults, HEAD cleanly rejects, so that cell is FIXED rather than EQUAL. These checks do not independently reproduce the full 793-file census.

**NONBLOCKING — build and protected paths.** `TMPDIR="$P" DUNE_CACHE=disabled "$T/bin/heavy.sh" codex-r3g-build-verify timeout 300 dune build --root "$P/head-src" -j 1 src/cabol.exe test/reg_ws_databind_flows.exe test/reg_ws_databind_lift.exe` exits 0. Sequential binaries with HEAD, MAIN and fixed pluc configured pass flows **34/34**, lift **3/3**. No pre-existing MAIN test assertion changed; finding 3 concerns reductions since the reviewed candidate. Parser, validation, backend, UPLC, kernel, Midnight, proof, scripts and Nix paths are unchanged. `git diff --check 859baa83d..2f5c5ae49` passes.

The repository remains clean and unchanged. All review jobs completed; no background review processes remain. Broader release gates were not rerun.
