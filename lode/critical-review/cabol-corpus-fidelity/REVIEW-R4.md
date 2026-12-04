# REVISE — lane 53, round 4 (final) — reviewer: gpt-6.1-sol

HEAD `8b602aa51`; reviewed `bb44bfeee..8b602aa51` (seven commits), 2026-11-03. **One BLOCKING source-valid regression remains. No security-feeding malformed-decoding defect was found under controller ruling 3.**

`T` is the supplied takeover directory; `P=T/codex/eq/fidelity-probes/r4g`. Unit file references below mean the sole `.cabol` file and `LIMITATIONS.md` under `examples/corpus-idiomatic/cardano-2026-08-29/CU-NNN-*/`. All reported candidate results agree at default and `-O 1`.

## BLOCKING

**R4-B1 — CU-017 rejects the source's actual MValue encoding.** **CU-017 .cabol:509** applies `NULL-LIST` to `initiator_assets`; :510-564 then assumes lists of `Constr 0` pairs. Aiken `Pairs<PolicyId, Pairs<AssetName, Int>>` serializes as **nested Data maps**, not that representation. The pinned source declares MValue at `escrow/onchain/aiken/validators/escrow.ak:16-17`; the same pinned repository explicitly defines its wire schema as `Data.Map(Data.Bytes(), Data.Map(Data.Bytes(), Data.Integer()))` in `escrow/offchain/evolutionsdk/types.ts:30-33`. The local Aiken compiler source independently confirms map decoding through `unmap_data` (`aiken-lang/aiken/bd8266cdf597/crates/aiken-lang/src/gen_uplc/builder.rs:490`).

Three source-valid Initiation/Cancel contexts demonstrate the regression:

| Context in P | Initiator assets / staking | Baseline bb44bfeee | HEAD |
|---|---|---|---|
| `CU-017.map-empty.arg` | `Map []`; no staking | ACCEPT | REJECT |
| `CU-017.map-multi.arg` | ADA plus two native-asset policies, including a 32-byte name; inline script staking credential | ACCEPT | REJECT |
| `CU-017.map-pointer.arg` | One policy, two names; staking pointer `(120,4,0)` | ACCEPT | REJECT |

Each has the initiator's signature, one input at the full script address, no continuation there, a nullary CancelTrade redeemer, and matching inline/ScriptInfo datum payloads. The resolved input and payout carry 5,000,000 lovelace plus native assets. Cancellation has no asset-payment leg in this source subcase. Baseline and HEAD were independently compiled with the frozen compiler.

Reproduce, with T set to the supplied path:

```sh
P="$T/codex/eq/fidelity-probes/r4g"
"$T/bin/heavy.sh" fidelity-r4-single \
  /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc \
  --costs-stdout --timeout 25 "$P/CU-017.default.uplc" \
  --arg "$(cat "$P/CU-017.map-empty.arg")"
```

Output: **exit 6**, `Type mismatch: unListData((Map [])) failed: expected List (array), got major type 5 (map)`. Replacing `default` with `o1` gives the same result. `CU-017.baseline.default.uplc` and `.o1.uplc` return **exit 0**, `(program 1.1.0 (con unit ()))`. The two non-empty cases also fail specifically at `unListData` on the outer map.

This blocks the requested source-valid non-regression check: the restored arm now rejects genuine MValue datums. Correct the map representation, or omit validation of this unread bundle and disclose that choice under ruling 3. Correct **.cabol:503-506/:67** and **LIMITATIONS.md:25**, which currently describe the wrong encoding and claim exactness.

My previous round's `init-cancel-valid-twin` used `List []` for this field. It still accepts, but I retract its characterization as a source-valid typed-datum control. Its acceptance is not reported as a malformed-encoding defect under ruling 3.

## Requested closure and valid-context checks

- **R3-B1 closed:** CU-039 `withdraw-extra-field` rejects; `withdraw-lock99-twin` accepts.
- **R3-B2 closed:** all six requested Aiken nullary-extra vectors reject; their nullary twins accept (CU-005 BID/END, CU-017 Cancel, CU-039 Withdraw/Finalize/Cancel).
- **R3-B3 rejection vectors pass:** all four CU-017 `init-*` mutations and CU-005 `end-asset-name-integer` reject. CU-005's valid twin accepts. CU-017's fidelity closure remains blocked by R4-B1.
- Two additional multi-asset/staking variants for each of the other eleven accepting arms accept. Ten resolved hashed-input-datum variants accept where the source permits them; hashes were computed with the fixed evaluator's `serialiseData`/`blake2b_256`. CU-006 and CU-017 retain their source inline-input requirement. CU-005 BID/END and CU-006 BID also accept empty and 32-byte token names.

## Defect-class sweep and documentation

**None found** in the six units for an accepting malformed encoding that changes a security-feeding field read relative to the source. The positional/type-read sweep and nine added credential, bidder, buyer, player and lock-kind probes found no bypass; all nine reject at both levels. This is a focused finding, not an exhaustive proof over arbitrary Data.

CU-006/018/028 banners and CABOL LIMITATIONS sections now disclose Scalus positional decoding and ignored trailing fields (LIMITATIONS:43/:29/:16 respectively). Extra-redeemer and continuation-prefix probes agree with those disclosures. No ignored-field-only acceptance is counted as a defect. Other reviewed banner changes are consistent with the checked behavior; CU-017's false exactness/shape claims are included in R4-B1. No separate NONBLOCKING finding.

## Evidence, pins and limits

Independent commands completed:

- `T/bin/heavy.sh fidelity-r4-compile python3 -B P/review4.py compile`: all twelve candidate compilations succeed and match the author's final artifacts byte-for-byte.
- `T/bin/heavy.sh fidelity-r4-probes python3 -B P/probe.py` and `... fidelity-r4-extra python3 -B P/extra.py`: **115 contexts / 230 candidate evaluations**, no optimization-level disagreement; the only expected-verdict failures are the three R4-B1 contexts. All 33 round-3 context files were replayed.
- `T/bin/heavy.sh fidelity-r4-baseline python3 -B P/baseline.py`: two fresh baseline compilations succeed; all three map contexts accept at both levels.
- `python3 -B P/pins.py`: **775 coverage rows preserved; exactly six changed CABOL artifacts re-pinned**, only `artifact_sha256`, `note`, `revision` change; all artifact and six source-header hashes match. Protected-path diff and `git status --short` are empty. Frozen compiler MD5 remains `60e1b28137c6bdf405e25921385e8ca5`.

Full argv, stdout and stderr are in P's evaluation JSON files; summaries are `probe-results.json`, `extra-results.json`, `baseline-results.json`, `pins.json` and `artifact-compare.json`. Original source validators and broad repository gates were not executed in this focused round; source verdicts use pinned source checks and wire schemas, with the supplied Scalus decoder implementation. VALUE SPACES and the finite-open-lower ruling remain binding; neither is counted as a defect.

No repository files were written or commits made. All launched processes completed; no reviewer background processes remain.
