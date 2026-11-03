# REVISE — lane 48 round 2 — reviewer: gpt-6.1-sol

Reviewed `ce3714dc3..8fb483dc9`; verdict applies to HEAD `8fb483dc9` and the requested family-parity qualification. Three BLOCKING gaps remain. These are incomplete coverage of the milestone, not demonstrated newly introduced regressions: the baseline comparisons below reproduce the inherited behavior. CardaLog’s round-1 B1/N1/N2 fixes pass the focused checks.

Repository unchanged. Production CLI probes used frozen `l48-8fb483dc9` binaries, comparisons used `main-c456346e3`, and evaluation used only the specified pluc. All probe files are in `R=T/codex/eq/clogwp-probes/r2g`; heavyweight batches ran through `T/bin/heavy.sh`. No background processes remain.

For the commands below, set `T` to the supplied takeover path:

```sh
R="$T/codex/eq/clogwp-probes/r2g"
H="$T/cost-run/l48-8fb483dc9"
P=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
eval_arg() { "$P" "$R/$1.uplc" --arg "$(cat "$R/$2.arg")"; }
```

**B1 — BLOCKING: CABOL’s accept-only spending preamble rejects the valid Nothing arm.** `src/cps/transform.ml:8758` unconditionally requires Just on the untagged linkage route, even when the program has no datum reads. Input: `SpendingScript = Constr 1 [Constr 0 [B txid32, I 0], Constr 1 []]`, with the matching input carrying `NoOutputDatum`. The program is `B0-nothing-head.cabol`: declared spending, bare ACCEPT, no datum declaration/read.

```sh
"$H/cabol.exe" compile "$R/B0-nothing-head.cabol" -o "$R/B0-nothing-head.uplc"
eval_arg B0-nothing-head B0-consistent-nothing-head
# rc 6: Evaluation error: Encountered error term
eval_arg B0-nothing-head B0-consistent-just-head
# rc 0: (program 1.1.0 (con unit ()))
```

MAIN gives the same pair (`consistent-spending.json`). This is an inherited mandatory-datum restriction, explicitly documented at `transform.ml:8737`, but it prevents signing off the requested “both Maybe arms” requirement. Resolve that requirement explicitly; do not count repeated Just inputs as Nothing coverage.

**B2 — BLOCKING: default checks still accept malformed TxInfo.** The newly added `src/backend/purpose_gate.ml:392` discards `_tx_info`. A pure menhir minting program therefore accepts `Constr 0 [I 0, I 0, Constr 0 [B policy28]]`:

```sh
"$H/pascard.exe" compile "$R/B1-menhir-head.pascard" -o "$R/B1-menhir-head.uplc"
eval_arg B1-menhir-head B1-menhir-head
# rc 0: (program 1.1.0 (con unit ()))
```

The menhir route accepts TxInfo `I 0`, wrong tag, 15 fields and 17 fields for all six purposes. Canonical non-spending accept-only programs also accept `I 0`. AdaBasic’s changed governance route omits the TxInfo projection at `src/adabasic/basic_governance_residual.ml:278`; `eval_arg B1-adabasic-head B1-adabasic-head` accepts a certifying context with TxInfo `I 0` and valid payload. Karda’s non-spending array route has the same gap at `src/karda/surface.ml:1637`. Menhir/AdaBasic baseline probes reproduce these accepts. CardaLog’s repaired envelope rejects them.

**B3 — BLOCKING: payload parity depends on the program route/body.** `src/pascard/v2_teaching_core.ml:603` adds the new payload gate only when `legs = []`. Adding a satisfied signer requirement removes checks of unrelated ScriptInfo fields.

Concrete program: `B3-minting.pascard`, canonical minting, `require Context.Tx.SignedBy("4343…43")`, ACCEPT. Its well-shaped TxInfo includes that signer; malformed ScriptInfo is `Constr 0 [I 5]`.

```sh
"$H/pascard.exe" compile "$R/B3-minting.pascard" -o "$R/B3-minting.uplc"
eval_arg B3-minting B3-minting-malformed
# rc 0: (program 1.1.0 (con unit ()))
```

The certifying/proposing equivalents accept a Bytes index (`B3-certifying-malformed`, `B3-proposing-malformed`). Karda’s public array route also accepts the original matrix’s ill-typed ScriptInfo vector for **every purpose** (`final-cases.json`); `surface.ml:1627` never applies the shared payload law. Its block is unchanged from the base commit: this is an outstanding route gap, not a new S5 regression. The original matrix covers locked Karda, so it cannot establish array-route parity.

**N1 — NONBLOCKING: rejection remains, but default malformed outer kinds fault.** `src/backend/purpose_gate.ml:229`, `:384`, `:393` unwrap Context/ScriptInfo without kind guards. AdaBasic’s outer gate does likewise at `:110`, before the newly totalized inner decoders run. With valid TxInfo and `ScriptInfo = I 0`:

```sh
eval_arg B2-menhir-head B2-menhir-head
# rc 6: Type mismatch: unConstrData() failed: empty Data
```

AdaBasic and Karda array probes produce the same fault. MAIN reproduces it for menhir/AdaBasic. This fails the requested exact error-term condition, although it does not create an accept.

The remaining checks support these conclusions:

- **Ledger encodings:** independently checked the shared constants against the indexed declarations and field types in official [V3 Contexts](https://raw.githubusercontent.com/IntersectMBO/plutus/master/plutus-ledger-api/src/PlutusLedgerApi/V3/Contexts.hs) and [V3 Tx](https://raw.githubusercontent.com/IntersectMBO/plutus/master/plutus-ledger-api/src/PlutusLedgerApi/V3/Tx.hs). ScriptInfo tags/arities, TxCert 0–10, Voter 0–2, GovernanceAction 0–6, three-field ProposalProcedure, 16-field TxInfo and byte-encoded V3 TxId agree. The corrected positive batch made 294 evaluations across CABOL, three PasCard routes, AdaBasic, CardaLog and Karda array: 292 accepts; the two rejects were CABOL Nothing cases. Contexts include multiple inputs/reference inputs/outputs, inline datum/hash, assets, withdrawals, certificates, votes, proposals and both treasury Maybe arms. This verifies Data shapes, not transaction submission/state validity. Universal variant coverage on locked Karda remains unestablished: its imported nominal subject records constrain the constructor; synthetic Parties/TimeLock “own-ok” fixtures are not ledger-positive evidence. Attempts to declare opaque-field subject records were compile refusals, not runtime evidence.
- **Malformed matrix:** independently reproduced **180 original default malformed cells**, all exact error-term rejects, plus a separately recorded 30-cell sample. The author’s three fixes reproduce: CABOL ledger-off spending/rewarding/proposing accept their authentic own contexts; menhir ill-typed fields reject; locked PasCard certifying/proposing Bytes indices reject. The additional route/TxInfo probes expose what those cells miss.
- **Check classes:** CLI/source forms agree on the sampled CABOL, locked PasCard, locked Karda and typed CardaLog routes; `--checked=all` restores checks. Fault-off retains rejection, changing it to unwrap faults where applicable; CardaLog retains its ledger-owned kind tests. CABOL purpose-off accepts a compatible proposing context under a certifying declaration. Typed CardaLog refuses purpose-off; sampled AdaBasic and PasCard teaching routes refuse unsupported opt-outs consistently in CLI/source forms. Thus blanket opt-out availability across routes is not established. No new policy-equivalence defect was found.
- **Re-pins:** exactly 89 CABOL goldens changed. Five changed goldens, eight existing vectors, 16 old/new evaluations preserve verdicts: `always_accept`, `test_simple_accept`, `minimal`, `vesting` and `array_assign_test` (`golden-spots.json`). Semantic assertions were preserved or strengthened. Literal “no assertion weakened” needs qualification: AdaBasic size/cost ceilings were raised at `test/adabasic/test_a4g_fc05_residual.ml:841` and `test/adabasic/test_a4h_fc01_live.ml:505`. O3 counts and Karda fingerprints remain exact pins. `git diff --name-only ce3714dc3..8fb483dc9 -- '*locked_fc01*' '*Midnight*' '*midnight*'` is empty.
- **Cost, NONBLOCKING:** recomputing the supplied measure files reproduces CABOL **+11.93%**, PasCard **+4.97%**, AdaBasic **+3.20%**, Karda **+1.86%**, CardaLog **+1.69%**. The CABOL survey totals **12,736,803 additional pretty-text bytes**, across 1,191 changed default/O1 compilations of 596 distinct programs; these are not deployed Flat-byte totals. Concrete redundant emission: `src/pascard/product_compile.ml:208` adds a tag/arity gate, then `:225` adds a wrapper reproving those properties; `purpose_gate.ml:373` checks Constr kind before nested handlers repeat it; `src/cps/transform_v3_helpers.ml:329` similarly repeats constructor-kind checks; credential alternatives at `purpose_gate.ml:242` splice the same continuation into both branches. These are structural duplication observations, with no claimed measured savings.

Full commands, inputs and outputs are in `commands.json`, `extended-commands.json`, `verify.json`, `final-cases.json`, `consistent-spending.json` and `golden-spots.json`, alongside their scripts/logs. Full repository suites were not rerun; this review used the frozen production binaries and focused evaluator probes.
