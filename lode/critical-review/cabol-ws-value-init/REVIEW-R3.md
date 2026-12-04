# REVISE — HEAD d140319f5 — reviewer: gpt-6.1-sol (Codex)

Focused round-3 compiler-correctness review of `1d4f15e13..42124392a` and merge `d140319f5`. Read the prior R2 review, Claude Fable’s R1 ACCEPT, orders, and author reports. D1 is excluded; VALUE SPACES stays the CBL-30(3) placeholder.

`T` denotes the supplied takeover directory; `P=T/codex/eq/wsinit-probes/r3g`. All runtime observations below use the specified frozen executables and fixed pluc, at both `-O 1` and default.

## BLOCKING

**B6 — CBL-79 newly refuses valid numeric INSPECT list searches.** `src/cps/transform_validate.ml:1544–1547`; related wording: `USAGE.md:426` and `sections/cabol.md:2215`.

The new unconditional search-operand guard treats INSPECT TALLYING as a character operation. CABOL’s existing list-counting extension instead compares Data values: the ALL path lifts the numeric needle with `PIData` at `transform_validate.ml:1945` and uses `PEqualsData`; the plain FOR path also supports numeric needles. These operands must remain legal.

Concrete input from `P/BINARY-list-all.cabol` (complete contract/context in that file):

```cobol
       01 N PIC 9(3) USAGE BINARY VALUE 42.
       01 ITEMS PIC 9(3) OCCURS 2 TIMES VALUE 42.
       01 L PIC 9(5) VALUE 0.
           MOVE 42 TO N.
           INSPECT ITEMS TALLYING L FOR ALL N.
           GOBACK RETURNING L.
```

Reproduction:

```sh
TMPDIR="$P" "$T/bin/heavy.sh" l45-r3g-custom python3 -u "$P/custom.py"
```

`custom-results.json` / `custom.log`, at both levels:

- HEAD: compiler exit **1**, `BINARY-list-all.cabol:26:12: error: [CBL-79] INSPECT search operand N is a USAGE BINARY integer (PIC 9(3)); it holds an integer, not character data; use a DISPLAY item.`
- R3 `l45-26d4cd30c` and MAIN `main-c211ab6e1`: compile/evaluate exit **0**, `(program 1.1.0 (con integer 2))`.
- `DATA-list-all`, `BINARY-list-plain` and `DATA-list-plain` reproduce the same regression. The plain variants use `FOR N`.

Restrict refusals to actual character roles, preserve numeric list matching, and add these positive cases. Adjust the docs’ blanket TALLYING-search statement accordingly.

## Prior B1–B5

**The original reproducers are closed**, with the INSPECT overreach above remaining blocking. Adapted `probes.py`, `extra.py`, and `after.py` rerun all 138 prior inputs on HEAD at both levels (276 observations). Their JSON files retain results, including unsuccessful syntax experiments; those experiments are not correctness evidence.

| Prior finding | HEAD result |
|---|---|
| B1: BINARY/DATA STRING source | Located CBL-79 naming N and STRING source; signed source retains CBL-69. |
| B2: LENGTH OF | Located CBL-79 naming N and unsupported binary storage width. |
| B3: after TALLYING | STRING/LENGTH OF: CBL-79; LENGTH-BYTES: CBL-74; byte comparison: CBL-67. No type fault. |
| B4: INSPECT target/search/replacement | Original valid-syntax fault reproducers now get located CBL-79 naming N and role. Corrected TALLYING-target probes are in `discriminants-results.json`. |
| B5: VALUE fit | PIC 9(1) VALUE 42 and negative unsigned VALUE get CBL-80 at the literal. Fitting 99 and signed -9 remain integers. |

No runtime type mismatch occurs in the rerun set. Invalid POINTER positions still deliberately reject with the script error term; this is distinct from a type fault. BINARY/DATA UNSTRING counters return 6/7; BINARY arithmetic after a tally returns 16.

Positive probes (`custom-results.json`, `discriminants-results.json`): BINARY ADD/SUBTRACT returns 43, COMPUTE returns 85, numeric IF returns 1, PERFORM VARYING sums to 6, and numeric MOVE in both directions returns 10. Numeric DISPLAY still contributes `042---`, LENGTH OF returns 3, and arithmetic returns 43, matching MAIN. DATA counters and MOVE work; DATA arithmetic/COMPUTE remain refused with TYPE003 on HEAD and R3, also on MAIN. This existing limitation is not evidence that DATA arithmetic works.

## Compatibility, tests, and docs

Independent seed-4504 spot check: **15 tracked files × two levels** against the requested `main-c211ab6e1`; no new refusal. Thirteen successful files emit byte-identical UPLC; one file has an identical refusal. CU-059 compiles on both but differs in output; its runtime equivalence was not qualified. File list and exact statuses/hashes: `spot.json` / `spot.log`. This sample does not negate B6 or independently establish the full 765-file claim.

Reviewed the entire requested test diff: three parity value pins and the negative-unsigned length cell change to the new refusals; **17 new parity cells** cover the stated repairs. The new arithmetic cell retains an exact integer assertion. No unrelated expected outcome was weakened; the invariant exceptions are explicitly scoped.

Existing focused executables, sequential OUnit with output/cache files disabled: CBL45 **18/18**, CBL63 **51/51**, parity **3/3**, length **98/98**, all exit **0** (`suites.log`). Frozen CLI probes establish B6 despite these green suites.

CBL-79/80 appear in USAGE and the CABOL register with unique numbers. `python3 scripts/test/family/check_register_numbers.py` exits **0**. CBL-79’s list-search wording needs the B6 correction. The merge changes no CABOL CPS/parser/backend files relative to 42124392a. Protected paths are unchanged in both the requested patch and the integrated lane diff against d15e64766; worktree remains clean.

## NONBLOCKING evidence flaw

`T/wsinit/r4/survey.sh:14–15` captures `PIPESTATUS` after a command-substitution assignment whose pipeline ends in `head -1`. It does not capture the compiler’s exit status. The same construct with `false` reports status **0**:

```sh
x=$(false | head -1)
s=${PIPESTATUS[0]}
echo "$s"  # 0
```

Thus `TOTAL_CHECKS=1530 NEW_REFUSALS=0` is not reliable refusal evidence. Capture compiler status directly before trimming output and rerun the survey; the independent sample above uses `subprocess.run(...).returncode`.

## Evidence commands and limits

```sh
TMPDIR="$P" "$T/bin/heavy.sh" l45-r3g-old-probes python3 -u "$P/probes.py"
TMPDIR="$P" "$T/bin/heavy.sh" l45-r3g-old-extra-after python3 -u "$P/run_old.py"
TMPDIR="$P" "$T/bin/heavy.sh" l45-r3g-discriminants python3 -u "$P/discriminants.py"
TMPDIR="$P" "$T/bin/heavy.sh" l45-r3g-spot python3 -u "$P/spot.py"
TMPDIR="$P" "$T/bin/heavy.sh" l45-r3g-suites python3 -u "$P/suites.py"
```

HEAD MD5 `256c1a54405ed35a0607800d97d5d0d1`; R3 `4b5a291ab22be826a1e82ab11a70e04f`; sampled MAIN `5c17d023d0c443ea47d5d5962969f3e9`. Evaluator: `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` only. No builds, repository writes, or background processes left running.
