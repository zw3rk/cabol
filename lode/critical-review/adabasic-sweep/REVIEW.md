Reviewer: codex gpt-6-astra, lane 83 review r1 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-13

Verdict: **REVISE**

Reviewed `669fbce928b4b6dbc954875ed81a4c2f71e46e61` → `a5b4b9e3dee74bac151934508a5f5ff0f3852c15`, including the order, common rules, reviewer rules, author's report, changed code/tests/docs, and relevant lowering and check-policy callers. Four blocking findings follow. No product code, tests, or tracked documentation was changed. The existing BASE build was reused read-only. Review programs, artifacts, and results are confined to this directory; the requested Dune builds updated only build outputs.

## Answers to the review questions

1. **The rejected set is not preserved.** Once a checked membership call executes, the new walk does validate elements after a match. However, skipping the call now skips element validation altogether (B1). Conversely, ledger-context/txinfo-arity suppression no longer preserves BASE's validation behavior (B2). Both defects reproduce at default, `--no-optimize`, and `-O 1`.
2. **Positions are correct; refusal semantics changed.** CLI-only suppression is located at `1:1`; an indented source directive is correctly located at `3:5`. Both command spellings work. Source-only suppression now refuses programs BASE compiled (B4).
3. **The narrow manifest claim reproduces; the general no-rise claim fails.** The 12 manifest artifacts have 11 identical outputs at each level; the locked singleton saves 1328.9711725 at default and 219.7616054 at O1. Other successful inputs/programs rise (B3).
4. The four findings below block acceptance. There is also a changed rejection kind when malformed signers precede another malformed decoded field, described with B1.

## B1 — BLOCKING: conditional membership loses checked element validation

Location: `src/adabasic/basic_ctx_decode.ml:774` (removed eager validation); related caller `src/adabasic/basic_general_cps.ml:375` and membership implementation `src/adabasic/basic_pure_cps.ml:194`.

Minimal reproducer: [branch.abas](branch.abas).

```basic
CONTRACT Review
TARGET PlutusV3
USES VestingDatumV1
VALIDATOR Probe
 SPENDING CONTEXT Ctx
 DIM D AS VestingDatum = Ctx.Datum
 IF Ctx.ValidityStart >= D.Deadline THEN
  ACCEPT
 ELSE
  REQUIRE D.Beneficiary IN Ctx.Signers
  ACCEPT
 END IF
END VALIDATOR
END CONTRACT
```

Use the otherwise well-formed Spending context in [matrix-int-after.arg](matrix-int-after.arg): datum beneficiary `0x62` repeated 28 times, deadline 1000, validity start 2000, signatories `[B beneficiary, I 7]`.

| Level | BASE | HEAD |
|---|---|---|
| default | reject, evaluator fault | **accept, unit** |
| `--no-optimize` | reject, named check/error term | **accept, unit** |
| `-O 1` | reject, named check/error term | **accept, unit** |

`needs.signers` is collected syntactically across the body. BASE consequently validated the list before executing either branch. HEAD only unwraps the list at that point; its element validation lives inside a membership call in the untaken branch. “Every bound use is a membership search” does not prove that such a search executes on every accepting path.

The same change occurs with `REQUIRE (Ctx.ValidityStart >= D.Deadline) OR (D.Beneficiary IN Ctx.Signers)` ([or.abas](or.abas)). I tested malformed bytes of lengths 0, 27, and 29 and all four non-bytes Data kinds before, after, and between matching elements. Checked BASE rejects those inputs; HEAD accepts when the other branch/OR operand wins. Taking the membership branch instead retains rejection. Non-list signatories still reject because `unListData` remains eager.

This reproduces through positional `compile`, source-named `contract compile`, and `compile-contract`. The independent [any-branch.abas](any-branch.abas) also reproduces it under all six valid ScriptInfo purposes through `ANY CONTEXT`, at all three levels and all three CLI spellings. This violates the review's explicit prohibition on new acceptance of inputs rejected as malformed by BASE; it is not merely a faster equivalent walk.

Moving validation also changes rejection precedence: locked vesting with a 29-byte signer after a match and an integer in TxInfo.valid_range ([two-faults.arg](two-faults.arg)) changes at default from BASE's explicit key-hash rejection to HEAD's evaluator fault while decoding validity. O0/O1 still reject by check. See [extras.json](extras.json), `program=two-faults`.

Evidence: [matrix.jsonl](matrix.jsonl), [extras.json](extras.json), and raw evaluator output in [raw-confirmations.json](raw-confirmations.json).

## B2 — BLOCKING: unchecked policies acquire checks and lose BASE successes

Location: `src/adabasic/basic_pure_cps.ml:223`, `:262–285`; compare the still-present alternate branch in `src/adabasic/basic_ctx_decode.ml:742–747`.

Minimal reproducer: [once.abas](once.abas).

```basic
CONTRACT Review
TARGET PlutusV3
USES VestingDatumV1
VALIDATOR Probe
 SPENDING CONTEXT Ctx
 DIM D AS VestingDatum = Ctx.Datum
 REQUIRE D.Beneficiary IN Ctx.Signers
 ACCEPT
END VALIDATOR
END CONTRACT
```

Compile with either `--unchecked=ledger-context` or `--unchecked=txinfo-arity`. Use the same valid Spending envelope and datum as B1, modifying only signatories:

| Signatories | BASE, all three levels | HEAD default | HEAD O0/O1, these single-class flags |
|---|---|---|---|
| `[B(29 bytes), B beneficiary]` | **accept** | reject/check | reject/check |
| `[B beneficiary, B(29 bytes)]` | **accept** | reject/check | reject/check |
| `[B beneficiary, I 7]` | **accept** | reject/evaluator | reject/check |

Under either policy, BASE's `with_signers` alternate path unwrapped the list without the whole-list validator. BASE membership decoded only the visited prefix, did not check key-hash length, and returned at the first match. HEAD's membership always checks length and walks the entire suffix. Its kind guard additionally ignores the ledger-context/txinfo-arity condition that previously bypassed the validator. This changes acceptance and, for some already-rejected inputs at O0/O1, changes evaluator faults to named rejection.

These are reproducible BASE-success → HEAD-rejection regressions even though the malformed data is in a class the caller elected to leave unchecked. The order specifically requires preserving those policies, not silently strengthening them.

The unchanged locked fixture reproduces the same issue through its public positional route. I compiled it under **all 512 subsets of the nine named unchecked classes at each of the three levels**, including the empty subset. The 22-policy extended matrix additionally covers each class alone, every combination of ledger-context/txinfo-arity/fault-guards/field-kinds, and all classes together on the general programs. No setup failure is counted as a rejection.

Evidence: [matrix-bytes29-before.arg](matrix-bytes29-before.arg), [matrix-int-after.arg](matrix-int-after.arg), [matrix.jsonl](matrix.jsonl), and [raw-confirmations.json](raw-confirmations.json).

## B3 — BLOCKING: accepting inputs have higher fees

Location: `src/adabasic/basic_pure_cps.ml:257–298`, particularly the unconditional tail recursion after a match at `:267–283`. Repeated calls also repeat validation that BASE performed once.

Minimal program for the repeated-membership case: [twice.abas](twice.abas), which is `once.abas` above with a second identical `REQUIRE D.Beneficiary IN Ctx.Signers` immediately before `ACCEPT`. The other examples below use the unchanged locked fixture `test/family/locked_fc01/family_vesting_claim.abas` or `once.abas` with the stated flag.

Every row below **accepts as unit on both BASE and HEAD**, with all other transaction fields well formed. Signatories are distinct, sorted 28-byte hashes, with the beneficiary first. Fees use the review rule exactly: `flat_bytes*44 + memory*0.0577 + cpu*0.0000721`.

| Program / context | Level / policy | HEAD minus BASE (lovelace) |
|---|---|---:|
| Locked, 14 signatories, match first | default, checked | **+49.1141790** |
| Locked, 3 signatories, match first | O1, checked | **+58.7219914** |
| Locked, 1 signatory | `--no-optimize`, checked | **+0.2383946** |
| Two membership checks, 1 signatory | default, checked | **+673.5326684** |
| Two membership checks, 1 signatory | O1, checked | **+456.5079717** |
| One membership check, 1 signatory | default, ledger-context off | **+1323.7398409** |

For a more visible scaling witness, the checked locked program with 32 distinct signatories and a first match rises **1957.2323580** at default and **4096.7341450** at O1. The general route has no runtime signatory-count limit in either version; these do not depend on exceeding a newly introduced bound.

The 12-case manifest does pass its original cells. Fresh compilation and evaluation produced 37 contexts (16 accepts) per level, zero verdict/kind differences, zero fee rises on those cells, and only locked-fc01 differing in bytes. Its singleton result is:

| Level | BASE flat bytes / CPU / memory | HEAD flat bytes / CPU / memory | Fee change |
|---|---|---|---:|
| default | 614 / 11331193 / 53722 | 585 / 11073468 / 53126 | -1328.9711725 |
| O1 | 1972 / 54478670 / 219512 | 1974 / 53568896 / 215315 | -219.7616054 |

Thus the reported improvement is real but insufficient to establish the required no-rise property. The author's match-last scale probes miss the first-match regression; one-membership examples miss repeated validation.

Evidence: [fee-confirmations.json](fee-confirmations.json) contains exact decimal calculations, raw CPU/memory/size measurements, evaluator argv/stdout/stderr, and both accepting results. Inputs are [fee-signers-1.arg](fee-signers-1.arg), [fee-signers-3.arg](fee-signers-3.arg), [fee-signers-14.arg](fee-signers-14.arg), and [fee-signers-32.arg](fee-signers-32.arg). [manifest.json](manifest.json) records the independently rerun original manifest.

## B4 — BLOCKING: the diagnostic-only change broadens compile refusal

Location: `src/adabasic/adabasic_contract_cli.ml:1475–1484` and `:1523–1533`, commit `327b6b49e`.

Minimal reproducer: insert `PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK` after `TARGET` in `once.abas`; the complete input is [diagnostic-general-ledger-context.abas](diagnostic-general-ledger-context.abas). Invoke:

```sh
adabasic contract compile diagnostic-general-ledger-context.abas --validator Probe -o out.uplc
```

No CLI unchecked option is needed.

- **BASE:** exit 0, emits UPLC, warns about the source suppression.
- **HEAD:** exit 1, no artifact, `FILE:3:5: error: [ABAS-LOWER] [ABAS-CHECK-ROUTE] route contract refuses unchecked check classes: ledger-context (FILE:3:5)`.

The directive is indented four spaces in the saved input, so `3:5` is correct. The same compile-success → refusal change occurs for source `FAULT_GUARD_CHECK` and `PURPOSE_CHECK`, at all three optimization levels, with both command spellings. It also occurs on the existing Vesting factory surface: BASE compiled the directive-bearing factory source; HEAD refuses it. [diagnostic-factory-ledger-context.abas](diagnostic-factory-ledger-context.abas) is that complete reproducer, with its exact factory flags saved in [diagnostics.json](diagnostics.json).

Previously the outer contract gate saw the CLI-only policy. The new `gate_policy` merges source directives into that gate, which is a behavioral change, not just diagnostic positioning. The claim at `:1489–1490` that the refused set and exit status are unchanged is false. This blocks under the requested “same refusal semantics” contract; intentionally broadening refusal requires an explicit decision and revised claims.

The parts that do work: all nine CLI-only classes are still refused with status 1 and the required `FILE:1:1` primary location. All three source directives get their actual position. `--checked=all`/the matching checked class avoids the new outer-gate refusal. The diagnostic matrix contains 312 BASE/HEAD comparisons and 36 compile-success → refusal changes; exact argv, stderr, status, and artifact presence are saved.

## Verification and limits

- Built HEAD successfully with `timeout 300 env DUNE_CACHE=disabled direnv exec . dune build -j 1 @install`.
- Built only the two focused test executables with `timeout 180 env DUNE_CACHE=disabled direnv exec . dune build -j 1 test/adabasic/test_a4i_contract_cli.exe test/adabasic/test_ep_m2_general.exe`.
- Ran those executables sequentially, each bounded to 180 seconds, with test scratch under this directory and the pinned pluc directory first on PATH: **20/20** CLI tests and **13/13** general tests passed. See [run_tests.py](run_tests.py) and [focused-tests.json](focused-tests.json). The passing suites do not cover the blocking cases above.
- Independent main matrix: **30,660 differential cells**, covering the locked fixture and four general programs at default/O0/O1, positional and contract routes, 35 signatory shapes in the extended matrix, and all 512 unchecked subsets on locked at each level. It found **9,153 verdict changes**, **306 additional reject-kind changes**, and **zero evaluator/setup errors**. These are repeated manifestations across policies/routes, not thousands of distinct bugs. [summary.json](summary.json) gives the breakdown.
- Membership-shape coverage includes empty, absent, first/middle/last matches, duplicates, valid elements between matches, bytes lengths 0/27/29 and each wrong Data kind before/after/between matches, non-list signatories of every other Data kind, and longer lists. In the checked, always-executed membership case, all tested malformed elements still reject, including a match followed by malformed data; valid/empty/missing-member outcomes agree. The failures require the control-flow or policy distinctions explained above.
- The matrix executed **10,840 distinct artifact/input evaluations**. It reuses an evaluation only when both the UPLC SHA-256 and complete argument text are identical; every compiler invocation itself was run. Additional direct raw confirmations and distinct-signatory fee witnesses were evaluated separately.
- [extras.json](extras.json): 432 R2/ANY cells over all six purposes, three levels, three routes, two programs, and four signatory shapes, plus three combined-fault probes. No experiment errors; 54 branch-skipping acceptance changes.
- [manifest.json](manifest.json): fresh compilations with BASE and HEAD of all 12 AdaBasic manifest cases at default and O1, 148 individual context results, all 11 unchanged artifacts byte-identical per level.
- [identity.json](identity.json) records full commits and SHA-256 hashes of both compiler binaries and the exact evaluator. Both tracked worktrees were clean when checked. `git diff --check 669fbce92 a5b4b9e3d` passed.
- No full Dune suite, Lean job, other-language build sweep, push, or code fix was performed. This review does not independently requalify the author's historical r17 drift explanation or the unchanged installed-API color fix.

The only evaluator used was `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. All compiler/evaluator subprocesses had timeouts. Runner commands, from the worktree, are `timeout 900 python3 -B REVIEW_DIR/matrix.py`, `timeout 300 python3 -B REVIEW_DIR/diagnostics.py`, `timeout 300 python3 -B REVIEW_DIR/manifest_check.py`, and `timeout 240 python3 -B REVIEW_DIR/extras.py`; `REVIEW_DIR` denotes this directory. Each compile's exact command and diagnostics are also saved as `*.compile.json`. [probe.py](probe.py) provides the shared compiler/context helpers; [confirm.py](confirm.py) and [fee_confirm.py](fee_confirm.py) reproduce the raw witnesses.

For a single B1 reproduction, let `B` and `H` be the absolute binaries in `identity.json`, `R` this directory, and `P` the pinned pluc path above:

```sh
"$B" compile "$R/branch.abas" -o "$R/reproduce-base.uplc"
"$H" compile "$R/branch.abas" -o "$R/reproduce-head.uplc"
"$P" --costs-stdout "$R/reproduce-base.uplc" --arg "$(cat "$R/matrix-int-after.arg")"
"$P" --costs-stdout "$R/reproduce-head.uplc" --arg "$(cat "$R/matrix-int-after.arg")"
```

The first evaluator invocation rejects; the second returns unit. Add `--no-optimize` or `-O 1` to both compile commands to reproduce the other levels.

## Nonblocking measurement note

The author's absolute fees use `scripts/cost/measure.py`'s **double-CBOR witness size**, whereas the supplied review rule says **flat bytes**. The locked witness is six bytes larger on both sides, adding 264 lovelace to each absolute score. That explains the reported `31196.7384153 → 29867.7672428` and `103625.7545070 → 103405.9929016`; their deltas are exactly reproduced under either size basis. This accounting distinction does not explain away any B3 increase. The original manifest witness-score totals also reproduce: `425195.6655526 → 423866.6943801` at default and `1002958.8701293 → 1002739.1085239` at O1.

**Final verdict: REVISE.**
