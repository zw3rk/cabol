# REVISE — lane 45 base, HEAD 26d4cd30c — reviewer: gpt-6.1-sol (Codex)

Reviewed `3b46a4858..26d4cd30c`, the round-3 order/report, and Claude Fable's r1 ACCEPT. D1 is excluded; VALUE SPACES remains the CBL-30(3) placeholder. The D2/D3 corpus repairs survive, but HEAD still accepts invalid BINARY character operands and emits evaluation faults. Five BLOCKING findings follow.

Evidence notation: `T` is the takeover directory specified in the request; `P=T/codex/eq/wsinit-probes/r2g`; `H=T/cost-run/l45-26d4cd30c/cabol.exe`. All results below were reproduced at **both `-O 1` and default**, with the three specified frozen compilers and only the fixed pluc. Probe names identify complete `.cabol` inputs under P. Commands below reproduce the named rows, including compiler/evaluator exit codes.

## BLOCKING

1. **BINARY STRING sources are implicitly converted where COBOL requires character usage.** `src/cps/transform.ml:3078–3094`; expectations at `test/reg_CBL37_string_digits_parity.ml:717,739`.

   `01 N PIC 9(3) USAGE BINARY VALUE 42.` followed by `STRING N DELIMITED BY SIZE INTO OUT END-STRING` compiles successfully and evaluates to `(program 1.1.0 (con bytestring #3034322d2d2d))`, i.e. `042---` (`BINARY-42-ssrc`, command C1). BASE faults; MAIN contributes empty bytes. COBOL permits numeric DISPLAY sending items, treating their existing character representation as alphanumeric; it does **not** implicitly DISPLAY-convert a BINARY sending item. The new accept therefore needs a located refusal. VALUE 0 similarly produces `000---`; PIC 9(1) VALUE 7 produces `7-----`. DATA follows the same CABOL path, but USAGE DATA is a CABOL extension, not a COBOL numeric storage usage. [IBM STRING rules](https://www.ibm.com/docs/en/cobol-zos/6.4.0?topic=statements-string-statement).

2. **BINARY LENGTH OF is incorrectly treated as DISPLAY digit width.** `src/cps/transform_expr.ml:7396,7415`, feeding `lower_length_of` at `:8852`; test pin `test/reg_CBL37_string_digits_parity.ml:697`.

   `COMPUTE L = LENGTH OF N` for the same BINARY N returns integer **3**; PIC 9(1) returns **1**, and S9(3) returns **3** (`*-len`, C1). COBOL LENGTH OF measures storage bytes, not the decimal output width. For example, IBM BINARY uses two bytes for pictures with 1–4 digits. CABOL documents a digit-width convention, but this new BINARY result is not COBOL storage semantics. Under this review's required COBOL-or-refusal criterion, implement the chosen binary representation's length or issue a located unsupported-operation refusal; a DISPLAY twin does not establish correctness. [LENGTH OF](https://www.ibm.com/docs/en/cobol-zos/6.4.0?topic=registers-length), [computational storage](https://www.ibm.com/docs/en/cobol-zos/6.3.0?topic=clause-computational-items).

3. **The newly accepted tally write loses integer classification on subsequent reads.** `src/cps/transform_expr.ml:7414` explicitly returns Unknown for written BINARY storage; the DATA write join also fails these cases.

   Input `BINARY-after-tally-len.cabol`: N is PIC 9(3) BINARY VALUE 5; `UNSTRING "A,B" DELIMITED BY "," INTO OUT SECOND-OUT TALLYING IN N END-UNSTRING`, then `COMPUTE L = LENGTH OF N`. Compilation succeeds, evaluation exits **6**, `Type mismatch: Expected list constant` (C3). Replacing the final use with STRING N, LENGTH-BYTES(N), or `IF N = "007"` produces `Type mismatch: Expected bytestring constant`. DATA twins fault identically. BASE/MAIN refuse the tally statement. Directly returning N proves it became integer **7**; BINARY arithmetic afterwards also works. These newly reachable faults need correct integer propagation and role checks, not Unknown leniency.

4. **INSPECT byte operands still compile to new D2 type faults.** Changed initialization: `src/cps/transform_perf.ml:107`; missing guards in `src/cps/transform_validate.ml:1900`.

   With N PIC 9(3) BINARY VALUE 42, `INSPECT N REPLACING ALL "A" BY "B"` compiles but exits **6**, `Type mismatch: Expected bytestring constant` (`BINARY-irepl-target`, C2). Using N as the replacement in `INSPECT OUT REPLACING ALL "-" BY N` does likewise. MAIN evaluates these to empty bytes; BASE already has the new faults. Numeric search operands fault too. DATA twins agree. COBOL requires character usage for the inspected/search/replacement operands; only the integer tally counter is exempt. Refuse these operands with their item, role, and location. A DISPLAY twin also faulting does not make a MAIN-to-D2 regression pre-existing. [IBM INSPECT rules](https://www.ibm.com/docs/en/cobol-zos/6.4.0?topic=statements-inspect-statement).

5. **An oversized numeric VALUE is accepted without checking its PIC.** `src/cps/transform_perf.ml:107–108`.

   `01 N PIC 9(1) USAGE BINARY VALUE 42.` with `GOBACK RETURNING N` returns integer **42**, without a diagnostic (`BINARY-wide-return`, C2). Used in STRING, it silently contributes only `2` (`BINARY-wide-ssrc`, C1). Standard VALUE rules prohibit nonzero-digit truncation and require the value to fit the picture. IBM's explicit COMP-5/TRUNC(BIN) exceptions do not justify this unqualified BINARY declaration. Give a located declaration refusal. DATA has the same CABOL behavior. [VALUE rules and exceptions](https://www.ibm.com/docs/en/cobol-zos/6.3.0?topic=vc-format-1).

## Remaining requested checks

| Role | COBOL requirement; observed HEAD assessment |
|---|---|
| STRING delimiter | BINARY is invalid character usage; located CBL-70 is sound. Numeric DISPLAY integers can be delimiters, so “must be alphanumeric” is narrower than COBOL. |
| UNSTRING source/delimiter | Character categories/usages required, no implicit BINARY conversion; CBL-72/CBL-70 are sound located refusals. [UNSTRING rules](https://bs2manuals.ts.fujitsu.com/psCOBOL2000V16en/unstring-statement-cobol-compiler-reference-manual-2022-11-246-22036955.html). |
| STRING source / LENGTH OF / INSPECT | See blockers 1, 2, and 4. S9(3) VALUE -42 gets located CBL-69 as a STRING source, a safe refusal. |
| POINTER | An elementary integer slot may be BINARY. P=3 produces `--AB--` and P=5 afterwards; PIC 9(1) works for this six-byte target. P=0, -1, 7, 42 reject with the script error term, matching CABOL's documented overflow policy (not COBOL's resumable ON OVERFLOW model). |
| TALLYING | BINARY counters are valid integer counters. Initial 5 becomes 6 with one receiver and 7 with two; subsequent BINARY `N + 10` returns 16 in the one-receiver probe. Subsequent representation-sensitive reads remain broken (blocker 3). |
| Comparison with bytes | Mixed numeric/character comparison rules are usage-sensitive; they do not authorize arbitrary BINARY-as-bytes interpretation. CBL-67 before writes is a sound located refusal. After tally writes it faults (blocker 3). [VSI comparison rules](https://docs.vmssoftware.com/docs/vsi-cobol-for-openvms-user-guide.pdf). |
| LENGTH-BYTES | CABOL-specific byte function: CBL-74 for unwritten integer N is sound; after tally writes it faults. |

Numeric BINARY/DATA values retain integer 42 and signed -42. BYTE-STRING VALUE 42, 0, TRUE, and FALSE all receive CBL-78 at **11:46**, naming N and the literal (C1/C2). G3 works.

**Test edits:** Nine parity expectations changed in total: five bare cells plus four qualified twins. The six delimiter/UNSTRING-source refusals are supported; both STRING-source value pins reproduce the invalid conversion in blocker 1; the LENGTH fault-to-value pin reproduces blocker 2. The CBL63 refusal-to-value change has authentic evidence (`--AB--`, pointer 5) and is justified. The six-name dropped-value invariant exception is narrowly scoped and keeps exact runtime/refusal assertions; its STRING-source outcomes nevertheless need correction. No changed fault/refusal-to-success assertion lacks value evidence, but evidence of a result does not establish COBOL correctness.

**NONBLOCKING report discrepancy:** The claimed nine `14:11 -> 15:11` edits are absent from the requested diff. Those nine pins are already 15:11 in 3b46a4858. No location assertion was weakened in this change.

**Survey:** Author TSV has 765 files, 103 refusals per compiler per level (206 over both levels), zero new refusals, and precisely the four reported output differences. Independent seed-4503 spot check: 15 other tracked files at both levels, 13 compile to byte-identical HEAD/MAIN UPLC and two have identical refusals. No new refusal in that sample; this is not an independent full 765-file rerun (`spot.json`, C4).

**Corpus:** CU-129, CU-131, CU-210, and CU-213 compile to byte-identical HEAD/BASE UPLC at both levels. CU-210 independently ACCEPTs past deadline + treasury signer and REJECTs unsigned, early, and other signer; MAIN rejects all four. Reused Fable vectors reproduce the CU-129/CU-131 data-type faults on all three compilers; those vectors establish no successful runtime qualification. CU-213 preservation is byte-identity evidence (`survey_vectors.log`, C4).

**Protected paths:** `git diff --name-only 3b46a4858..26d4cd30c` contains no src/midnight*, test/golden/midnight, examples/midnight*, *.compact, test/family/locked_fc01, or protected evaluate_range_test UPLC/map path. Worktree remains clean.

## Commands and evidence

Each Python driver bounds every compile/evaluation and writes only under P. C1–C3 comprise 138 cases × three frozen compilers × two levels, including unsuccessful syntax experiments retained transparently in the logs.

```sh
# Set T and P as defined above; execute from the read-only worktree.
TMPDIR="$P" "$T/bin/heavy.sh" l45-r2g-probes python3 -u "$P/probes.py"       # C1: probes.log / results.json
TMPDIR="$P" "$T/bin/heavy.sh" l45-r2g-extra python3 -u "$P/extra.py"         # C2: extra.log / extra-results.json
TMPDIR="$P" "$T/bin/heavy.sh" l45-r2g-after python3 -u "$P/after.py"         # C3: after.log / after-results.json
TMPDIR="$P" "$T/bin/heavy.sh" l45-r2g-survey-vectors python3 -u "$P/survey_vectors.py" # C4: survey_vectors.log / spot.json
TMPDIR="$P" "$T/bin/heavy.sh" l45-r2g-suites python3 -u "$P/suites.py"
```

Supplementary existing test executables: CBL45 **18/18**, CBL63 **51/51**, parity **3/3**, all exit 0 (`suites.log` and individual logs). OUnit ran sequentially with file/JUnit/HTML/cache outputs disabled. Frozen CLI probes, not these in-process suites, establish the findings above.

Frozen executable MD5s: HEAD `4b5a291ab22be826a1e82ab11a70e04f`; BASE `fc7df053d76b47858752eba2dabf24af`; MAIN `60e1b28137c6bdf405e25921385e8ca5`. HEAD differs from the author's report fingerprint; this review uses exactly the user-specified frozen path and makes no inference about the fingerprint discrepancy.

No repository writes, builds, pushes, or background processes left running.