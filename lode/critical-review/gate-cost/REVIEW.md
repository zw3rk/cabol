# REVISE — BLOCKING | Reviewer: gpt-6.1-sol

HEAD `6bf12faf7` enlarges CABOL’s success set. Reviewed the lane diff against `2a1de9037` and round 1 against `77f5ec2b5`.

**BLOCKING: minting currency kind check disappears without a faulting unwrap.** `src/cps/transform.ml:9056` still marks the currency probe `~unwraps:true`, but FIX2 removed its `unBData` and binds the payload directly at line 9061. Round 2’s `src/cps/transform_v3_helpers.ml:174` consequently drops the last check at default/O3. If the contract ignores that payload, no builtin rejects its wrong kind. Keep this probe, or force an unconditional `unBData` before continuing.

This reproduces with the unchanged shipped `test/contracts/blaster_mint_policy_asset_theorem_test.cabol`, whose executable body is `ACCEPT`. Change only ScriptInfo field 0 from `B #70707070707070707070707070707070707070707070707070707070` to `I 0`. The complete malformed argument is:

```text
(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [B #70707070707070707070707070707070707070707070707070707070, B #746f6b656e, I 1], Constr 0 [I 0]]))
```

Reproduce from the existing scratch artifacts, or rebuild them with the second command:

```sh
P="$T/codex/eq/gatecost-probes/r1g"
"$T/bin/heavy.sh" review57-shipped timeout 120 python3 -B "$P/probe.py" shipped
```

The harness records exact compile commands and both evaluator streams under `artifacts/mint-shipped/` and `mint-shipped.results.json`. It uses only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.

```text
MAIN default: exit 6; stdout empty
  main-default.uplc:145:69: Evaluation error: Encountered error term
HEAD default: exit 0
  stdout: (program 1.1.0 (con unit ()))
  stderr: ({cpu: 3254450 | mem: 14627})
MAIN O1: exit 6; Evaluation error: Encountered error term
HEAD O1: exit 6; Evaluation error: Encountered error term
```

The well-typed control returns unit on both. Replacing that same field with `Map []`, `List []`, or `Constr 0 []` also changes MAIN rejection into HEAD success. Two reduced unused-payload programs reproduce it. Equality controls that force `unBData` still reject, confirming that acceptance depends on whether the payload is forced.

The other reviewed removal sites retain faulting operations before their continuations:

| Language | Sites traced and fault rule |
| --- | --- |
| CABOL | Constructor helpers, interval/optional wrappers and groups force `unConstrData`; bytes28 forces `unBData` plus length; key-hash/fixed lists force `unListData`; short-list walks retain `headList`/`tailList`; scalar/PIC checks insert strict discarded-result `unIData`/`unBData`. Certifying/proposing indices retain `unIData`. Minting is the exception above. |
| PasCard | All 16 `ep_decode.ml` `~unwraps:true` call sites immediately emit the corresponding strict unwrap, including discarded scalar results. |
| AdaBasic | `basic_ctx_decode.ml:71` forces each matching unwrap. Signer walks retain `unListData`/`unBData`; spent-reference checks retain `unConstrData` and leaf kind checks. |
| Karda | `locked_emit.ml` constructor, interval, signer and shape paths retain matching unwraps; user integers receive a forced unwrap. Plain bytes and ledger integer probes without such an unwrap stay. |
| CardaLog | `purpose_shape_gate.ml:234,276` retains strict constructor/head/tail operations and surplus checks. Scalar probes stay. `locked_lower_common.ml:410,720` limits removal to terminal positions with immediate unwraps. |

Potentially failing unwraps remain protected from dead-binding elimination by the shared builtin-domain analysis.

Additional verification:

- **Runtime probes:** `heavy.sh review57-family timeout 600 python3 -B "$P/probe.py" family` passed. Nineteen locked-FC01, FC00, FC04 and rewarding programs across all five languages produced 3,608 paired evaluations, with no additional verdict changes. Mutations replace exactly one node’s Data kind through depth 8, including populated mint, withdrawal, redeemer and datum maps. All 24 base controls accept on both; evaluator exits were exclusively 0 or 6. Details: `family-summary.json` and per-case `mutations.json`.
- **O1:** all 15 sampled non-CABOL outputs equal MAIN byte-for-byte. CABOL samples have the permitted round-1 differences. Round-2 source branches are inert at O1; fresh protected-pair output equals the round-1/merge/HEAD pin. No additional O1 change found.
- **FIX1/FIX2:** FIX1’s three inner probes are dominated by the same-variable outer constructor proof. FIX2’s roundtrip equality cannot reject after a retained kind proof. The blocking defect is the later removal of that required proof in the minting arm.
- **Judge:** `guard.py:674` permits only default/O3 `reject/check -> reject/evaluator`; accept/reject changes and O1 remain strict. The 12 D2 tests and an independent 500-combination comparison probe passed.
- **Re-pins:** inspected rejection changes in AdaBasic, Karda, PasCard and CardaLog suites; named O1 checks remain. No reviewed accept assertion became reject. Cell-evidence semantic fields are unchanged. The protected pair has no round-2 changes: its sole lane modification is `6edc690c4`. Fresh MAIN/HEAD O1 UPLC sizes are 16,856/16,003 bytes, with zero normalized token additions; source-map segments are 1,432/1,392 with no new spans. Sixteen range fixtures accept with equal returned values.

The scratch HEAD build, `DUNE_CACHE=disabled timeout 600 dune build -j 1 @install`, completed successfully through `heavy.sh` in 497 seconds. No full suite was rerun. Runtime sampling is bounded, not exhaustive. The repository remains untouched, and all review processes have finished.
