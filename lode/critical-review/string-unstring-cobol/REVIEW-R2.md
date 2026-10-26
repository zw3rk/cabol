**ACCEPT. No blocking findings. All five round-1 findings are addressed.**

Reviewed `b928779b6..1e76126f0` read-only. Probes and comparison harnesses are in [r2](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/string-cobol-probes/r2).

1. **UNSTRING runtime length — fixed**, [transform.ml:3139](/Users/angerman/Projects/zw3rk/cabol-string-cobol/src/cps/transform.ml:3139). At O1/O3, fixed pluc and the reference evaluator agree: short source/P=4 reaches the error term; long source/P=4 returns `"DEF"`. Boundary probes accept `P=length` and reject `P=length+1`, including a PIC-less source.

2. **Known-integer rule — fixed**, [transform.ml:2585](/Users/angerman/Projects/zw3rk/cabol-string-cobol/src/cps/transform.ml:2585). Runtime binding probes confirm:
   - BINARY holds empty bytes, with or without integer VALUE: refused.
   - COMP-5/DISPLAY accept integer VALUE; without VALUE they hold bytes and refuse.
   - Plain integer VALUE and a subordinate item work; quoted VALUE, missing VALUE, LOW-VALUES and SPACES refuse with located CBL-64/65.
   - Negative VALUE binds an integer; TRUE/FALSE currently bind integer zero. `+3` and `3.5` already fail parsing.
   - REDEFINES remains explicitly refused.

   No source-reachable typing mismatch found.

3. **Chunked gaps — fixed**, [transform.ml:2900](/Users/angerman/Projects/zw3rk/cabol-string-cobol/src/cps/transform.ml:2900). **30/30** probes verify exact bytes and pointers in both evaluators at O1/O3: widths 8191, 8192, 8193, 16384 and 16385, with zero and maximum gaps. Maximum bytestring literal: **one byte**. The original 9000/8500 case produces `"A"` + 8,498 spaces + `"B"`, P=8501. All **12** tested SIZE-gap scripts at widths 8191/8192 are byte-identical to the round-1 lowering.

4. **Cost fix — verified**, [transform.ml:2697](/Users/angerman/Projects/zw3rk/cabol-string-cobol/src/cps/transform.ml:2697).

   | O3 probe | Dynamic length calls | CPU / memory |
   |---|---:|---:|
   | STRING, 64 bytes | 196 → **3** | 81,015,248 / 350,538 → **73,504,658 / 328,607** |
   | UNSTRING, three receivers, one delimiter | **2** | 32,477,749 / 144,333 |

   O1 STRING64 retains three calls but rises from 126,048,174 / 543,145 to 131,862,835 / 580,243—the documented argument-passing tradeoff.

   **NONBLOCKING, existing debt:** the attribution to [optimize.ml:397](/Users/angerman/Projects/zw3rk/cabol-string-cobol/src/uplc/optimize.ml:397) is correct. Running `beta_probe` demonstrates:

   ```text
   [(lam n [fix (lam self (lam p [self p n]))])
     [(builtin lengthOfByteString) src]]
   →
   [fix (lam self (lam p
     [self p [(builtin lengthOfByteString) src]]))]
   ```

   The computation moves into the repeated lambda body. The two-use example also duplicates it: weight 3 satisfies `5 > 4`. The lane mitigates this without changing the optimizer.

5. **Documentation and re-pins — verified.** The register now states verbatim MOVE representation. Only the nine STRING/UNSTRING artifacts were re-pinned; the O1 range fixture is untouched. `arithmetic_check` and `bytestring_eq_test` are byte-identical against base at O1/O3.

Evidence commands used, with `WT` the reviewed worktree and `R` the linked probe directory:

```sh
direnv exec "$WT" env TMPDIR="$R" python3 "$R/recheck.py" \
  u_short_source u_long_source p_picless t_picless_used s_large_gap \
  cost_string_16 cost_string_64 move_long u_longfield_value
direnv exec "$WT" env TMPDIR="$R" python3 "$R/r2check.py"
direnv exec "$WT" env TMPDIR="$R" python3 "$R/compare.py"
```

The existing focused executable, with sequential OUnit and fixed pluc, reports **47 tests, OK**. Repository status remains clean.