# Consolidated post-L4 protected-change approval packet

**Prepared:** 2026-08-31

**Decision recorded:** 2026-08-31. The user approved every concrete ID in
the recommended decision set: `AB-01`--`AB-04`, `PC-01`--`PC-02`,
`CL-01`--`CL-03`, `KD-01`--`KD-05`, `EV-01`, `D1-01`--`D1-03`, `R1-01`,
`CV3-01`, and `SM-01`.

**Second decision recorded:** 2026-08-31. In response to the remaining
protected-change boundary, the user explicitly said **“Approve all!”** This
approves `AB-05` and `CV3-02`, and removes every remaining approval blocker in
this packet. `CV3-02` is narrowly conditional: it covers only the exact
generated fixture/hash delta that follows mechanically from `CV3-01`, after
that delta is appended here and passes the recorded canonical-only rejection,
identity, and generated-file checks. It does not permit a new semantic choice
or unrelated golden churn.

**Controller baseline at latest reconciliation:** `467626709`

**Scope:** only the exact test expectations, generated map candidates,
fixtures/examples, public diagnostic preflights, evaluator boundaries, D1
expectations, and canonical Plutus V3 corpus changes listed below.

Each protected change has a stable ID. Both recorded decisions now cover all
IDs in this packet. Wave 6 language expansion remains frozen.

## Recommended decision set

Approve all rows marked **Approve**. They correct stale or false expectations
to match source-owned semantics, exact compiler output, the Plutus V3 ledger
schema, or a platform-independent test boundary. `CV3-01` approves creation of
the full active FC00--FC07 canonical migration candidate, not the still-unknown
final generated hashes.

`R1-01` repairs public receipt tests that still assert the retired empty route
registry after the reviewed 40-route production enrollment. It does not add,
remove, or change an authority.

`CV3-02` is approved under the strict mechanical-delta condition recorded
above. The candidate must still be completed, recorded, and verified before
the protected generated files are committed.

## AdaBasic

### AB-01 — Public route expectations

**Recommendation:** Approve.

| Protected test | Old expectation | New expectation | Reason and executable evidence |
|---|---|---|---|
| `test/adabasic/test_a1c_eval_route.ml`, `cli_eval_fc01_requires_both_legs` | Generic `eval` of FC01 prints `eval: accept/reject`. | Use typed `contract eval --validator Vesting`; require exact `runtime=Accept/Reject` and exits. | The generic route no longer owns the family contract. Candidate gate: A1C 18/18. |
| Same file, `cli_compile_eval_agree` | Generic FC01 `Vesting` route. | Use an honest structural signer contract, with the same compile/eval agreement envelope. | Removes name-routed semantics. Candidate gate: A1C 18/18. |
| Same file, `cli_mode_filter_matrix` | FC01 source drives the generic mode filter. | Use the honest signer source; preserve exits `0/0/1`. | Tests the mode filter without borrowing FC01 semantics. Candidate gate: A1C 18/18. |
| `test/adabasic/test_a2_properties.ml`, `program-route-and-anti-template` | Derive a shared signer path at runtime. | Bind the exact shared signer sample through an explicit Dune dependency/environment value. | Makes the clean-archive dependency real. Candidate gate: A2 6/6. |
| `test/adabasic/test_a4g_fc05_cli.ml`, `explicit routes reject opposite surfaces` | Generic `PARAMETER Claim` compile succeeds. | Generic route rejects with `ABAS-E2401` and no artifact; typed contract route succeeds. | The typed route owns family contract parameters. Candidate gate: A4g 16/16. |
| Same file, `ordinary commands accept canonical contract` | ACCEPT-only compile/check/cost/eval exits `1/0/1/1`. | Exact exits `0/0/0/0`. | A valid canonical ACCEPT contract must work on ordinary commands. Candidate gate: A4g 16/16. |
| Same file, `source and legacy rejection` | Generic `PARAMETER Claim` succeeds. | Generic route returns `ABAS-E2401`; typed compile succeeds. | Preserves route ownership and a structured failure. Candidate gate: A4g 16/16. |
| `test/adabasic/test_a4m_family_fc05_fc06.ml`, Claim/Cancel cells | Raw strings `ben`, `cust`, `seller`, `buyer` drive the generic evaluator. | Use typed residual APIs with the exact 28-byte key values; preserve verdicts. | Removes host placeholder values. Candidate gate: A4m 7/7. |
| Same file, Refund | Generic compile and late eval succeed. | Generic route returns `ABAS-E2401`; typed in-process route preserves verdicts. | Refund belongs to the typed contract route. Candidate gate: A4m 7/7. |
| Same file, Cancel | Generic eval uses raw strings. | Use `contract eval --validator Cancel` and exact hex keys; preserve verdicts. | Exercises the public typed route and real key type. Candidate gate: A4m 7/7. |
| `test/adabasic/test_adabasic.ml`, W8 accept/reject | FC01 source accepts exit `0|2` with any `eval:` output, and its reject variant is name-routed. | ACCEPT source must exit `0` with exact accept; structural signer source must reject with exit `2`. | Makes the assertions body-owned. Candidate main gate: 270/270. |
| Same file, W8 compile/W5/A5 blueprint | FC01 source supplies generic compile/blueprint coverage. | Use an honest ACCEPT contract. | Removes route-name coupling. Candidate main gate: 270/270. |
| `test/adabasic/test_contract_context_fc0506.ml`, unknown action | 16 semantic cases and no explicit unknown-action case. | Add `fc06-unknown-action Reject`; 17 semantic cases, ABI count remains 6. | Unknown actions must reject. Candidate focused gate: 9/9. |
| Same file, `when_other_accept_rejected` | Outer diagnostic origin `ABAS-CHECK`; inner origin `ABAS-CTX-CORE`. | Outer origin `ABAS-LOWER`; inner remains `ABAS-CTX-CORE`, exact source `21:9`. | Parse/check succeeds; lowering owns unsupported `WHEN OTHER ACCEPT`. Candidate focused gate: 9/9. |

### AB-02 — MAX 8 cardinality precedes membership

**Recommendation:** Approve.

| Old expectation | New expectation | Reason and executable evidence |
|---|---|---|
| Nine signers, beneficiary first: Accept. | Reject. | `LIST OF PaymentKeyHash MAX 8` is a hard input bound. The focused nine-signer boundary produces Reject. |
| Nine signers, beneficiary eighth plus a ninth suffix: Accept. | Reject. | Cardinality is checked before membership. The existing beneficiary-ninth case already expects Reject. |

### AB-03 — Honest product examples and inventory

**Recommendation:** Approve with the non-shared name below.

| File/inventory | Old | New | Reason and executable evidence |
|---|---|---|---|
| `examples/adabasic/shared_paid_to.abas` | Top-level `SharedPaidTo`, but body is ACCEPT-only. | Move the historical file to `legacy/shared_paid_to.abas`; add top-level `always_accept.abas` with `CONTRACT AlwaysAccept` and the same honest ACCEPT-only body. | The earlier candidate name `shared_always_accept` was rejected because it falsely entered cross-language shared-example portfolio matching. `always_accept` is honestly named and intentionally vacuous. |
| `examples/adabasic/shared_signer.abas` | ACCEPT-only. | Declare `LIST OF PaymentKeyHash MAX 8`, bind `TxSigners`, and require the exact 28-byte beneficiary key `070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3`. | The filename now matches body semantics. Source-truth focused gates pass. |
| `examples/adabasic/shared_valid_from.abas` | ACCEPT-only. | Bind `TxValidityLower AS PosixTime`; require `VALIDITY_STARTS_AT_OR_AFTER(..., 1000)`. | The filename now matches body semantics. Source-truth focused gates pass. |
| `examples/adabasic/shared_signer_count.abas` | Top-level ACCEPT-only file that claims signer-count semantics. | Move to `legacy/shared_signer_count.abas` as check-only history. | No structural signer-count lowerer exists on this route. |
| Example README and `test_adabasic` sample set | Advertise/test `shared_paid_to`, `shared_signer`, `shared_signer_count`, or the interim `shared_always_accept`. | Advertise/test `always_accept`, `shared_signer`, and `shared_valid_from`; explain the two archived fixtures. | Makes `make examples-adabasic` truthful and avoids the vacuous/missing-peer portfolio failure. |

### AB-05 — Honest AdaBasic sample-parity census after AB-03

**Recommendation:** Approve. **Decision:** Approved by the second recorded
decision.

| Protected area | Old expectation | New expectation | Reason and executable evidence |
|---|---|---|---|
| AdaBasic `human_sources` | Includes top-level `shared_paid_to.abas` and `shared_signer_count.abas`; omits `always_accept.abas` and the archived copies. | Add `always_accept.abas` and `legacy/shared_signer_count.abas`; replace `shared_paid_to.abas` with `legacy/shared_paid_to.abas`. | AB-03 deliberately renamed the honest public sample and archived two misleading sources. The live sample-parity audit otherwise fails in all three modes with `human_sources does not equal live discovery`. |
| AdaBasic discovery classes | `recursive_count=19`, `supplemental_count=13`, `total_count=32`, `public_top_level_count=4`. | Preserve recursive 19, supplemental 13, and total 32; change public top-level 4→3; list the archived signer-count source in `expected_omitted`. | The number of retained files is unchanged, but one additional file is historical rather than public. |
| Coverage source ownership | AdaBasic frontend sources 15; showcase sources 17; every language has 15 frontend sources. | AdaBasic frontend sources 14; showcase sources 18; portfolio frontend total 60→59. Remove the false equal-per-language assertion. | File roles must describe live ownership. Restoring or misclassifying a source only to keep equal counts would make the census false. |
| Generated source facts | Pre-AB-03 paths, byte lengths, digests, source indices, and generated Markdown. | Regenerate the exact 153-row inventory. Pin AdaBasic `shared_signer.abas` at 274 bytes/SHA-256 `0ce1beaf81724fa416e7f9ebd3e3076026726ce34cb5eaebc32a11e7ea1f7835`; archived signer-count at 375 bytes/`9eba9d3262959ef8a13f610b7540a19f09f599edc0135dfb585ecf48e59c6a31`; `always_accept.abas` at 104 bytes/`e832f4efa48a69c17c6f2bb3bbce3dc898f582576d9498a2a9ec76d565ad196e`; and reindex the affected rows deterministically. | `check-family-sample-parity` and the coverage generated-file gate currently fail only because the protected records still describe the old paths and bytes. Mutation and byte-identity checks must pass after regeneration. |

This approval chooses honest unequal per-language source counts. It does not
change the 40 enrolled route authorities, the 32 family cells, or the Wave 6
freeze.

### AB-04 — Deterministic source-map size pins

**Recommendation:** Approve.

| Protected test | Old | New | Reason and executable evidence |
|---|---:|---:|---|
| A4e A4c map chars | 3083 | 3057 | Clean rejected `a6deb503e` and rebuilt candidate produce 3057; other artifact assertions pass. |
| A4e A4d map chars | 7499 | 7444 | Same baseline reproduction; no semantic artifact change. |
| A4f FC01 map chars | 2651 | 2624 | Same baseline reproduction; no semantic artifact change. |

## PasCard

### PC-01 — Duplicate type ownership

**Recommendation:** Approve.

| Protected test | Old expectation | New expectation | Reason and executable evidence |
|---|---|---|---|
| `test/pascard/test_pascard.ml`, `test_pc_id06_canonical_diagnostics`, `duplicate type name` | Both public parsers reject with a located `PASC-E*` parser error. | Both syntax parsers succeed. `Pascard.check_source` returns one `PASC-E2502`, origin `Typing`, on duplicate `Status` at line 4, columns 6--12. | OX-E10 keeps parsing syntax-only. The checker owns duplicate declarations. Focused gate 42/42 covers the equivalent duplicate-`Deadline` boundary; CLI exits 1 with the exact diagnostic. |

### PC-02 — Recovery-vault map size pin

**Recommendation:** Approve.

| Protected test | Old | New | Reason and executable evidence |
|---|---:|---:|---|
| `test/pascard/test_recovery_vault_v2.ml`, retained FC05 map chars | 40357 | 40202 | Base and head both produce 40202. Fingerprint `a1eeaf891eba4b7f5a488bfae46c07a9`, pretty chars 221841, compact chars 100935, and every other assertion are unchanged. |

## CardaLog

Cleared GPT-5.6-sol xhigh review of head `bc48a2d56` is preserved in
`CARDALOG-H11-CLEARED-REVIEW-2026-08-31.md`. It approves the implementation
and independently validates these four test-only corrections.

### CL-01 — Correct the test-local Source Map v3 signed-VLQ decoder

**Recommendation:** Approve.

| Old | New | Reason and executable evidence |
|---|---|---|
| `lnot magnitude` for a negative decoded delta. | `-magnitude`. | Source Map v3 signed VLQ uses sign-and-magnitude. Production uses `Z.neg magnitude`. The old test decoder causes nine false builtin-name failures. |

### CL-02 — Exact predicate identifier spans

**Recommendation:** Approve.

| Named site | Old expectation | New expectation | Reason and executable evidence |
|---|---|---|---|
| `fc05_cancel` | `7:4-14` | `7:1-11` | Exact 11-character predicate identifier; parser half-open span is `7:1-12`. |
| `present` | `9:4-10` | `9:1-7` | Exact 7-character identifier; parser half-open span is `9:1-8`. |
| `threshold_met` | `10:4-16` | `10:1-13` | Exact 13-character identifier; parser half-open span is `10:1-14`. |

### CL-03 — Controller public diagnostic preflight

**Recommendation:** Approve.

| Old expectation | New expectation | Reason and executable evidence |
|---|---|---|
| Synthetic `CLOG-CHECK` wrapper diagnostic. | Native `CLOG-RESIDUAL-SC`, origin `Parser`, message `residual SC surface: substantive non-residual line "@@@" is not allowed`, span `4:1-4:1`, with the closed family-diagnostic JSON schema. | CardaLog now returns the owning structured error. The wrapper must not invent a code. H11 review confirms parse/checked/planner errors are final. |

## Karda

### KD-01 — Correct FC05 Claim negative vector

**Recommendation:** Approve.

| Protected fixture/test | Old | New | Reason and executable evidence |
|---|---|---|---|
| `test/family/test_native_identity.ml`, Karda FC05 Claim negative | `claim_context amount` uses `amount` for both datum minimum and paid output; `claim_context 4` then expects Reject. | Keep datum minimum at `specialization.minimum = 5` and vary only paid output: accept is `5/5`, reject is `5/4`; retain the four-field datum in both branches. | `4 >= 4` accepts. The native-identity log is 3/4 and reports `Karda FC05 Claim reject unexpectedly accepted`. |

### KD-02 — Stable source-map sites and zero-based first mapping

**Recommendation:** Approve.

| Protected test | Old | New | Reason and executable evidence |
|---|---|---|---|
| `test/karda/test_karda.ml`, K1D FC01 stable sites | `matches, outputs-overflow, paid-paid_lovelace, paid_enough, projection-fused, require, selected, unlocked, unlocked-datum`. | `context-decode, datum, matches, matches-datum, outputs-overflow, paid-paid_lovelace, paid_enough, paid_enough-datum, projection-fused, require, selected, unlocked, unlocked-datum`. | The source-owned route emits these meaningful named sites; the focused probe fails only at this exact stale set. |
| Same file, K1E FC05 stable sites | `beneficiary_signed, cancel-action-branch, cancel-finish, claim-action-branch, claim-finish, claim-output-loop, claim-output-overflow, claim-output-projection-fused, custodian_signed, dispatch-fused, matches, paid-sum-fused, paid_enough, redeemer-projection-fused, unlocked, unlocked-datum`. | The old set plus `beneficiary_signed-datum, custodian_signed-datum, datum, paid_enough-datum`. | FC05 now decodes the shared datum envelope and the three branch-used fields explicitly; focused K1E fails only at this exact set. |
| `test/karda/test_fc03_residual.ml` source-map assertion | Raw prefix `"mappings": "yB,LAAAC`. | Decode Source Map v3 and require a valid nonempty map, exact source/content, first original coordinate source `1:1` (stored zero-based), monotone coordinates, and generated coordinates within emitted UPLC lines. | The exact current encoder prefix is `"mappings": "AAAAA,eAAA,KAAAC,K;..."`, but a structural check avoids pinning another opaque VLQ byte prefix. |
| `test/karda/test_output_mask_residual.ml` source-map assertion | Raw prefix `"mappings": "yB,LAAAC`. | Apply the same decoded structural and coordinate-coherence assertions. | A public output-mask probe emits the same corrected prefix; the durable contract is decoded correctness. |

### KD-03 — Six reviewed audit-golden map sizes

**Recommendation:** Approve.

| Artifact | Old chars | New chars | Invariants |
|---|---:|---:|---|
| FC01 JSON map | 2029 | 2018 | 369 segments; fingerprint `4214b765f9d62ef5452bf96e1fb333f7` unchanged. |
| FC01 text map | 2029 | 2018 | Same. |
| FC03 JSON map | 1585 | 1570 | 281 segments; fingerprint `4268022cebcae7885d89923cad08ac5f` unchanged. |
| FC03 text map | 1585 | 1570 | Same. |
| FC05 JSON map | 8786 | 8767 | 1949 segments; fingerprint `8bbc6ea21c9fafc6b89bbc9c75a04714` unchanged. |
| FC05 text map | 8786 | 8767 | Same. |

### KD-04 — Constr-case diagnostic ownership and spans

**Recommendation:** Approve the intended parser-owned boundary below. The
current public probe still returns the stale Typing point diagnostics; that
probe is the red evidence. Token lengths determine the exact half-open spans.

| Protected test | Old expectation | New expectation | Reason and executable evidence |
|---|---|---|---|
| Trailing text after a case colon | `KARD-E2626`, origin `Typing`, point `10:11`. | `KARD-E2626`, origin `Parser`, message `no text is allowed after \`on <ConstrName>:\``, span `on-junk.karda:10:11-10:15` over `junk`. | Invalid trailing source is parser-owned; four characters give the exact half-open end. |
| Trailing text after `other` | `KARD-E2626`, origin `Typing`, stale point `18:1`; current route now points at `17:1`. | `KARD-E2626`, origin `Parser`, message `no significant content is allowed after \`other: reject "..."\``, span `17:1-17:9` over `extra: 1`. | Parser ownership and the actual absolute line both need correction. |
| Blank/comment semantic equality | Point `pad-span.karda:14:3`. | `KARD-E2626`, origin `Typing`, message `unsupported equality conjunct in Constr arm (only sha256 preimage = datum digest is lowered)`, span `14:10-14:37`. | The span owns the equality expression, not the binding identifier. |
| Malformed arm expression | No predecessor assertion; current route returns `KARD-E2626`, `Typing`, point `11:11`. | `KARD-E2626`, origin `Parser`, message `unexpected character`, span `arm-parse.karda:11:11-11:14` over `!!!`. | Invalid tokens are parser-owned; three characters give the exact half-open end. |
| Missing `on Cancel` arm | Only assert no artifact. | Also require `KARD-E2626`, origin `Typing`, message `declared Constr \`Cancel\` has no \`on\` arm`, point `missing-arm.karda:5:1-5:1`. | Makes the refusal deterministic and located. |
| Duplicate `on Claim` arm | Only assert no artifact. | Also require `KARD-E2603`, origin `Typing`, message `duplicate \`on Claim:\` arm`, point `dup-arm.karda:19:1-19:1`. | Makes the duplicate-arm owner deterministic and located. |

### KD-05 — Controller public diagnostic preflight

**Recommendation:** Approve.

| Old expectation | Proposed expectation | Reason and executable evidence |
|---|---|---|
| Synthetic `KARD-E0000`. | Native `KARD-E2001`, origin `Parser`, message `unexpected character`, half-open point span `17:1-17:1`; no artifacts. | The exact 15-line FC00 enrolled file ends with LF. Appending the controller's literal `printf '\n@@@\n'` suffix creates blank line 16 and places `@@@` on line 17. Wave-2 `Surface.compile_located` produced these exact fields. |

## Backend evaluator host-width boundaries

### EV-01 — Integer-to-host conversions are explicit and bounded

**Recommendation:** Approve.

| Protected test | Old expectation | New expectation | Reason and executable evidence |
|---|---|---|---|
| `ConsByteString 511` | Success with `ff02` through modulo truncation. | `Failure "consByteString: byte must be in range 0..255"`. | Plutus `consByteString` takes a byte, not an arbitrary host-truncated integer. |
| `SliceByteString`, length `2^256` | Clamp and succeed with `1122`. | `Failure "sliceByteString: length outside signed 64-bit range"`. | The implementation boundary must reject impossible protocol/host conversion instead of silently clamping. |
| `ReplicateByte`, negative length | Success with empty bytes. | `Failure "replicateByte: negative count"`. | Negative lengths are invalid. The implementation must also cap `ReplicateByte` and `I2BS` output at 8192 bytes; byte arguments remain `0..255`. |

## D1 route staging

### D1-01 — Canonical artifact output order

**Recommendation:** Approve.

| Old expectation | New expectation | Reason and executable evidence |
|---|---|---|
| `Uplc, Compact_uplc, Source_map, Fingerprint, Blueprint`. | `Blueprint, Compact_uplc, Fingerprint, Source_map, Uplc`. | The route authority uses the canonical sorted output array. Focused route planner: 9/12 pass; this is one of exactly three protected failures. |

### D1-02 — Logical source separator

**Recommendation:** Approve.

| Old expectation | New expectation | Reason and executable evidence |
|---|---|---|
| `root-id/relative-path`. | `root-id:relative-path`. | `:` separates the authority root ID from the canonical relative path and cannot be confused with a filesystem path. Same 9/12 focused evidence. |

### D1-03 — Platform-independent invalid UTF-8 guard

**Recommendation:** Approve.

| Old test | New test | Reason and executable evidence |
|---|---|---|
| Create a directory whose name contains an invalid UTF-8 byte, then stage it. | Exercise the pure D1 canonical-path/UTF-8 predicate with the invalid byte sequence; do not call `Unix.mkdir`. | macOS rejects the setup itself with `Unix.EUNKNOWNERR 92`, so the old test never reaches D1. Production behavior is unchanged. |

## Receipt R1 production authority

### R1-01 — Replace retired empty-registry expectations

**Recommendation:** Approve.

The production registry intentionally contains exactly 40 immutable routes:
four languages times ten route variants. The internal R1A1 seam, R3 authority
binding, route census, and L4 runner already use that registry. The older
public R1/R1A1/D1 tests still describe the pre-enrollment empty-registry phase.

| Protected area | Old expectation | New expectation | Reason and executable evidence |
|---|---|---|---|
| `test/family/test_receipt_r1.ml`: `direct empty authority`, `whitespace, copies, and padding`, `defensive copies and 16 KiB boundary`, and `token and zero-authority matrix` | `Route_authority.count () = 0`; no receipt can authorize. | Require count `40`. Preserve `pascard.provisional.syntax-only` as absent and rejected. Add one exact enrolled-route positive for both `authorize` and `parse_accepted`. | Current `make test-receipt-r1` runs 16 cases and fails exactly these four at the first stale count assertion. Production lookup of every enrolled ID succeeds; provisional lookup remains `None`. |
| Same suite, enrolled identity mutations | No positive production authority exists, so the suite does not test a known-route identity mismatch. | Mutate each of `language_id`, `language_version`, `route_profile_id`, `cell_id`, `purpose`, `operation`, `specialization_id`, and `route_profile_sha256`. A known-route mismatch must return `Accepted_profile_mismatch` at `$`; an unknown route must return `Unknown_accepted_profile` at `$.route_profile_id`. | The original R1 architecture required the first real enrollment to add this matrix. `a01dfb013` requires 40 distinct routes; `a43ba5f27` binds R3 to exact lookup and full identity equality. |
| `test/family/test_receipt_r1a1.ml`, `public empty authority` | Count `0`. | Count `40`; provisional lookup remains `None`. | Focused suite has three cases and fails exactly this one stale count assertion. |
| `test/family_driver/test_driver_d1.ml`, `public empty registry` | Count `0`. | Count `40`; synthetic `test.compile` remains unknown, returns `unknown-accepted-profile`, creates no plan, and does not mutate the artifact directory. | This focused D1 case stops at the stale count before reaching its still-correct unknown-route assertions. |
| Test labels and `test/family/dune` comment | “empty authority”, “empty registry”, and “zero-authority”. | “production registry” and “unknown profile”. | Names must describe the boundary that the assertions now exercise. |

Use an exact public authority such as
`pascard.fc00.always-accept.compile`, including its actual profile digest. Do
not hardcode a second registry or add a public registry setter. An optional
historical empty-registry characterization may exist only behind a private
test seam; it must not replace the public integration test.

## Canonical Plutus V3 corpus

### CV3-01 — Full active FC00--FC07 canonical schema migration

**Recommendation:** Approve the schema and TDD migration boundary. Do not
approve the final generated fixture/hash delta until `CV3-02` below is filled
in, and do not describe the existing
FC05/FC06 candidate as complete: commits `83a2c6685`, `764bf2ce`, `b73f3d07`,
`68252020`, and `84419114` cover only a partial boundary.

| Schema/corpus area | Old expectation | New expectation | Reason and executable evidence |
|---|---|---|---|
| Spending `ScriptInfo` | `Constr 1 [TxOutRef; resolved TxOut]`. | `Constr 1 [TxOutRef; Maybe Datum]`. | Canonical Plutus V3 script-info shape. Kernel and ledger tests pass on the partial candidate. |
| Script-info selector | Path `+(2,1,2,2,2,0)`. | Path `+(2,1,2,0)`. | Follows the canonical spending field shape. |
| `Maybe` | Ad-hoc/default absence. | `Just = Constr 0 [x]`; `Nothing = Constr 1 []`. | Canonical ledger-data encoding. |
| `OutputDatum` | Teaching `Constr 0 [datum/default Constr 0 []]`. | `NoOutputDatum = Constr 0 []`; datum hash tag 1; inline datum tag 2. | Canonical ledger encoding. |
| Staking credential/reference script absence | Ad-hoc empty/default value. | `Nothing = Constr 1 []`. | Canonical `Maybe` encoding. |
| Validity closure | Lower and upper closure both `False = Constr 0`. | Lower closed is `True = Constr 1`; upper open remains `False = Constr 0`. | Matches the intended interval `[lower, upper)`. |
| Treasury fields 14/15 | Bare `I 0`. | `Nothing = Constr 1 []`. | These are optional values, not integers. |
| FC05 actions | Legacy/teaching tags. | `Claim = Constr 0`; `Cancel = Constr 1`. | One canonical action ABI. |
| FC06 variant/action | Split raw/old variants and action shapes. | One `htlc-hashlock` variant; Claim `Constr 0 [preimage]`; Refund `Constr 1 []`; unknown actions reject. | Removes divergent teaching ABIs. Partial candidate has 77 semantic and 54 ABI cases after adding unknown-action rejection. |
| Active policies | FC05/FC06 migrated while FC00/01/02/03/07 stay teaching-shaped. | Migrate every active FC00--FC07 row and all generated coverage/evidence tables together. | The controlling final-close work order requires one canonical V3 boundary. Partial migration would leave route evidence incomparable. |

Protected files include `test/kernel/test_kernel.ml`,
`test/test_ledger_v3.ml`,
`scripts/test/family/check_family_contract_coverage.py`,
`scripts/test/family/test_family_contract_coverage.py`,
`test/family/frozen_semantic_cases.json`,
`test/family/test_portfolio.ml`, generated `family_frozen_data.ml`,
`family_contract_coverage.json`, and `cell_evidence.json`.

Partial-candidate evidence: contract audit inventory 153, semantic 77, ABI 54;
Python gate 42/42; portfolio 27/27; kernel 71/71; ledger 9/9. The semantic
root changed
`e693eb8567fd23f3b30fec0bd3f4b359a467dc344bda27e8a186d8a8c744f81f`
→ `ef05e8fee3f67a5f8db6c38df667c886b20d0f4f29328ebf3b111f27fbda438f`
at FC05/FC06 migration, then to
`d3ce34bb124582561326bba675252371fcd47013b151c4d53a465b69fa8db93f`
after
the unknown-action case. The partial FC05/FC06 migration changes 29 semantic
and 10 ABI retained-input hashes because the Data bytes change:

| Case | Old input SHA-256 | New input SHA-256 |
|---|---|---|
| `fc05-claim-accept` | `3fd3d6fe4d92aa16542c8e3833826b2c5da148ad391a480dcd764d076acd89a4` | `22d0777f3e35d8f4803964d7f980cfc4857665049c14b110c9c28030f24d6bbc` |
| `fc05-claim-wrong-signer` | `b71112976e2e7f0350ea9f62a60f8b7f3b34627b09423803e620223114a9a1fc` | `0f6cc1b293235a068d15bb69debfd2d9abcc93ad85b7055690e11af1f1f113a6` |
| `fc05-claim-early` | `32c052098da213ea9b62eacb4a32f965d6791babf99883e08ae029c658c127c3` | `5081113b9878f550894f7ba6732d0e3ce6ec92d9b472aafb8d11a790b39e0b14` |
| `fc05-claim-underpayment` | `6eda3391ffb2cee014566ed4b78ebf95f8b5d68f117d505cf3ea53c45e814cfb` | `ca723e14c60a4607f51f50b0de30d2cca7f4c3b65b73b23b538811dfeededb79` |
| `fc05-cancel-accept` | `979378061c0120c811bc98465cc44b2bbc185d3481db15edb53f24adc29f85d4` | `f048ba827e723cfe18c6174e0519fbfac8f0c5abf66ce1f250844f403f597a4c` |
| `fc05-cancel-wrong-custodian` | `38aae1648305453942b008ceffaacc209ad0d3c07fe3c8812b43db70dab73d3c` | `48393f52cb35085d25848404747db2ec5717c917fd77f082e593237971f0b8c2` |
| `fc05-unknown` | `d69b52a83955ca258e091010df366cd82b4e0b150df1b315ceb48277f905fde0` | `300d41101a34f99aba97f0677ef319c426a4f7167015e98c6fdf7f850cc939bb` |
| `fc05-claim-wrong-arity` | `8cee8af3a699dc205373402bf34c77edd6a79703c75593a05bf4966c85be0d52` | `b6296bfe5fc3ed343a837597bece267d011a32e284ae4606b9f926b63af4d7f4` |
| `fc05-cancel-wrong-arity` | `519edd7148b69a728c1a24b37d5d8e9ac4b7b6c1e30f426f8df49d3b786d95f7` | `e3b1924c34b1fde950fec88e994d1ba9c43a731e888a016eab5144289207d1f1` |
| `fc05-claim-fee-noninterference` | `e56aae45e3e83c9c1f97adde3979999d3215d466366e8e86360597d3f25d53a1` | `0914da6b815d84d3a04268aca39f2f8c516cf543ecd4192a8f6839cbfa14c338` |
| `fc05-cancel-fee-noninterference` | `0c157e48d7434c7eea385773f5b9c9c2f7572bccfb85248c21d4d351411f67ea` | `b4924e0cc4f872b4a46e2819871c0635e1519b1c1f6d97f891c7dfa47907f687` |
| `fc05-cancel-payment-noninterference` | `7f3ea503f0acf8f4f1c278d9e7807c2ef24449e4e3326823e040c3984ab75f89` | `f546a1375686ae2dd8100cafc686d054bb3fbdca74b13494fa2e03daf6e19e01` |
| `fc05-cancel-time-noninterference` | `30955dd21dc9d2566d25e2f654f58e3e52c98f40441dc96c84e97329c2420bf0` | `7674a3e9e6d87162175e0b806769881c857192eb27adbc01fb2f4680a3865596` |
| `fc06-claim-accept` | `92e3e591242154d745492d9d7c73644028ac2178a632e9287198d04cfd0cd5e6` | `596885f35d434eea78b70616beab6635fd63eaef18b8a41dd85cf83aa160e6ff` |
| `fc06-wrong-preimage` | `cf32f2a6437dabd0fd4c7a856015b1191180c6d3c2ba567f8c5dd5d4b90be8b4` | `6e143ec5455b8f273f1a9f116e47e3d174ad593f460095707844eb83fc5f51a9` |
| `fc06-empty-preimage` | `5bc74420ae9f48f53056c1f176a55846c34be0c5fb1cd35a0aba37fc341b7e9c` | `8aeebb6847a51cc8aed4d04e72d8b51a792602631def59fcdf5a59171cba9085` |
| `fc06-wrong-hash` | `66e22410fcc99e01f5095a978389971a46fb0d1866abff3c1d5c2ce13ac05a9d` | `898fa314472c6b7abe01c2156301a6aa7cc545b114a64858239d47fd7bf47833` |
| `fc06-missing-buyer` | `e09839f7b8eb35716efbaf1a6e1d598b58c5ab69d37cf8290bec05551808ffc8` | `2e0de9ad17224ec9c19df2089668c90aa685b319a4fd8ec100ffd6f4bb572e3c` |
| `fc06-wrong-buyer` | `340218cef82e0b74bd3bf6ec8126baea449d4541a93cf24e16d9c91c1b2a68f4` | `d68f2dfb6d5e0192751ea384ba3d8b23e5fbd3742ea2152a335ab51ecdb0572e` |
| `fc06-datum-wrong-arity` | `ead830e708d3f93aa14e3b14348567f3f8110e692dd5e13cdaa5ea98fc527183` | `26996e9cccfe7b4392115af4c2f67e9f82d4ee7cdbcd1105d8c7a7081df3a012` |
| `fc06-claim-redeemer-wrong-arity` | `d4d5b94d205f7a61a28bcd6eb2f732ade567381f64384f37063e94be481fdc6c` | `3532bec5dd43c3c23acfb7cb0c11f3c99c388229c244f1201f44c682eb8eaa92` |
| `fc06-refund-accept` | `913549d96cbc219e6f13f3569ddfa6d6b634dfa81c52e08b3e89ebff93017553` | `7a46f5bcf119bdf922e3aad4e12d8115b15e95d6ca596d430f8898ab026f1341` |
| `fc06-refund-lower-equal` | `64e8f1e098d5bfbc032f4b04203ff601aeda6c808f5cf7b3e3dbb8346e63f165` | `39b6dadebaedab6b3910d55e392a555c1dbf1b0c0814da93920df4e28573f85a` |
| `fc06-refund-lower-minus-one` | `963bdba1d1de3531b7e04f0326506183cc4b8ff710937ec271d115cd0f0b44f6` | `88a3f553d75455f34652ebefc9ad3da25f6454160cc33a05250a24b58d0424b5` |
| `fc06-refund-missing-seller` | `afbd4f7b7a854e6fad255886dccb4653cdd874a544b3ed8720e70cf97cca40e8` | `2f514cf045d96c3cc717ead8dc29ac974e3e72dbc64659ca19d549fc538b291a` |
| `fc06-refund-wrong-seller` | `70ab977d863054ae8f2fb8ce3080651d26596bd1181fc32fa811ac8d87a815fd` | `e219f21fe07c17a1d0fb039d558903b8fb61f231aeb118dde570bea69374d29c` |
| `fc06-refund-buyer-noninterference` | `41268a60085111924f4fd52da29a2d3e83e89a08789664ce2d39f78a0234e9b4` | `d6109f8d9aaa4a5d13bc00a5664a67e300a708d691f570cedfbd2c255eb836f7` |
| `fc06-refund-hashlock-noninterference` | `df3a03386f77d109a1645d29adecec27296752c8ea37476867605eefac0ceeb7` | `1a0ca63c2d7177bbd3cfb9f2a5c677ee82d2e442cd6a3ce7d104f3fc0d4fc114` |
| `fc06-refund-redeemer-wrong-arity` | `f72a2d836ee64c53ee0c7616dc2d8ce79d7afc4df8566defc0617af4b62cbeb3` | `52966530cd893dc9aeb55198910aeccb3302efe6cffb4801951136097bb7759a` |
| `abi-vault-claim-cancel-wrong-known-purpose` | `6a0f49d23aa4270cb1987a24fa963d559f9659299bf4464d587ea120e4d69c97` | `fd686ba818c9380d95627769e71367049b4f0d2ff0305a6801b0a2a7133ddd8e` |
| `abi-vault-claim-cancel-unknown-scriptinfo-tag` | `fcf95dd3dc4bb2f96e5ddc260d92fbd29da711b43b055b94f4795731a09bbf92` | `5b100a1def93b0c17bcbcb0d86ec827e907b8eb49b0b708c976519ab6fc21986` |
| `abi-vault-claim-cancel-short-scriptinfo-fields` | `ced68c8b55f42a4f54428264aa63c9e0a8caec636bc8de55a7e641030f0c6054` | `48c4bde3d7e50469ae7623a6e481f0fad32df0ce2a8d0cb0aea2def617148b71` |
| `abi-vault-claim-cancel-long-scriptinfo-fields` | `c92c47d9ee7e476607c8c57208102fc87687e72e291cce2b426a450e537687b1` | `cdba7f341b99e0baecfddd7f1023f0890edfe3e1c5b2da0a6b3c713704d68a18` |
| `abi-vault-claim-cancel-malformed-consumed-txinfo-or-scriptinfo-field` | `08d0f45b33c0db30eaefe5ea8af9b8c1f66c9ceca66b3a7abb69cf6b5f317a38` | `da8b6efce03962382fbd76d2a94f0fa5af63da77f5871095075a2d707e80f88d` |
| `abi-htlc-hashlock-wrong-known-purpose` | `6ed739b971be37144354733795511de71d8f6ba90258a3382f9e9750baaaa323` | `6a650be31431fa4e14b44b8536d745d6221a5294f5cfe9d000536f00de00c577` |
| `abi-htlc-hashlock-unknown-scriptinfo-tag` | `47ef4edb90dd2602fa47bb3c8d866209b4d32844141610d5db83d8d49b323b39` | `da9d4c0227403de741b13080a81e506f6b8e44c14924681b95a94afdf95fa4af` |
| `abi-htlc-hashlock-short-scriptinfo-fields` | `8d6de2eeb38c0ba232fbc82d523729ad9be7c09e54222aa4eba26a5e4e9e4ab6` | `56aaffe13b72cff5fd1f7a2b71a8fd61f130b4641c9e28c42173d63b31a8c7f7` |
| `abi-htlc-hashlock-long-scriptinfo-fields` | `d1a976a171d195fe61c39b49ce673480052ac63a424041fc015076749861d59e` | `f192431a2c88cf552509fd88d3280c1e3436d9ccc0dd404cf122f799ad38fc0f` |
| `abi-htlc-hashlock-malformed-consumed-txinfo-or-scriptinfo-field` | `267a48f999ea6fe2e2a96422ea6c6de4fd6353ba903fa37cd46a71f64bc311f3` | `9fff1af045114d860dfbbfe7b95efa144a8a0103b72eaaa7c84a3f2e7606747b` |

### CV3-02 — Final generated full-migration delta

**Status:** Approved conditionally by the second recorded decision.

After `CV3-01` approval, create the complete FC00/01/02/03/05/06/07 candidate
without committing protected generated fixtures. Append every final semantic
and ABI input hash, final counts and roots, canonical-only rejection evidence
for legacy ScriptInfo and inverted interval closure encodings, and explicit
historical labels for the retired bytes here. Verify that the delta is only a
mechanical consequence of `CV3-01`; then the recorded approval permits the
protected generated-file commit without another user decision.

## Controller-generated source-map candidates

### SM-01 — Accept the exact 43 classified map candidates

**Recommendation:** Approve only the 43 path/hash transitions in the appendix.

These are generated `.pretty.uplc.map` candidates, not immutable `.golden`
acceptance files. Only the JSON `mappings` field differs. Pretty UPLC bytes and
source provenance are unchanged. The bounded audit command
`timeout 600 nix develop -c make audit-golden-sourcemap-candidates` passes:
43 files, 48,825 segments, 5,642 old non-monotone lines; every new generated
coordinate is monotone and within its emitted line. Approval permits one
isolated controller commit containing exactly the listed new hashes.

### SM-01 appendix — exact old/new SHA-256

| Candidate path | Old SHA-256 | New SHA-256 |
|---|---|---|
| `test/golden/sourcemaps/always_accept/always_accept.pretty.uplc.map` | `5553ce2b493cc1b02f74f54da6fb9bbf887caa3085fed4a5e74d916daed8f4a0` | `e8345a48b7421cc3e056879b62248b216b19f957703aa4ee98638d687e7d21cc` |
| `test/golden/sourcemaps/arithmetic_check/arithmetic_check.pretty.uplc.map` | `b5e47b618c80d4629b1ed3d1db1df2eed4ddc79d925c3eb55935af8d39e5bf93` | `34fc6b5475685c5f950156c0fbc995b36f5a35c561e18f558437d56616602a1e` |
| `test/golden/sourcemaps/arithmetic_proper/arithmetic_proper.pretty.uplc.map` | `3709cad50e5537a3287b6aefd02b0f44b67900411bce8b3c7edcc00aab05aa61` | `470b0469f6cbcc886568999a48bd850967230c1cc2b3186d23ef2ddad174d399` |
| `test/golden/sourcemaps/array_assign_dynamic_test/array_assign_dynamic_test.pretty.uplc.map` | `c93337b2f705346005d3c5e8b26930e97a91289beb5a4feb424520565fd858e1` | `5b4f142515484cb590adc547684fe1caf11253e464173a900fae0618d206efa4` |
| `test/golden/sourcemaps/array_assign_test/array_assign_test.pretty.uplc.map` | `9b586591952b6d9c2c3e34d6b6d434a2e75dd866feaeabb6f895e30238c34357` | `eac8fe92389961100f43a268396807bb7b944baaa16e22baf4118ab7a3a40590` |
| `test/golden/sourcemaps/array_test/array_test.pretty.uplc.map` | `a6d4b3c288d4cfa063c5abc13eb94132befd37d5a664a6a6497551929c0f647e` | `920ae620157dbc75d7701b8eebc4e7f2fe31b6f73ee02e05becdd903278dc90f` |
| `test/golden/sourcemaps/assert_test/assert_test.pretty.uplc.map` | `1ea0e1870bf473804a7f186ec6170b22af64e7d76a599dcd756e1c5b79de8093` | `21e5b5544b2e6d328615b9739389d8a06eb677651e57be3e099cb48136c574b7` |
| `test/golden/sourcemaps/bytestring_eq_test/bytestring_eq_test.pretty.uplc.map` | `98f0acb24bb3cfa1b2cda609a492f2d20b5146323f149d80361fe821f0905a0b` | `ba248e158f7f841ed75c3060fe070cfa340d73b48dd9b2c589590f39625387a7` |
| `test/golden/sourcemaps/call_test/call_test.pretty.uplc.map` | `c41e331a691fee5b11780c11f23c7624903e19d256e2e9fd6c8bbfed375a359e` | `99cf86937c080daadf6c6442115052286a27528bb7c2b0b6c077383eff2040de` |
| `test/golden/sourcemaps/evaluate_range_test/evaluate_range_test.pretty.uplc.map` | `cb0117dfc408b5b77a0b57e5114d0300027af49155113009d37a1f002369c044` | `9987d8e3674dbf0cbbc8930d4292065cff12402470a669bf9352b281d1a15195` |
| `test/golden/sourcemaps/inspect_all_test/inspect_all_test.pretty.uplc.map` | `6496f39f96fa135de9c51fde5960d10d065e76fbffbd67b406af23aef4da6536` | `9c017737eeadcda845ec93d2d437f970acbccd7c9198ae06a12856821d2d6da0` |
| `test/golden/sourcemaps/inspect_replacing_test/inspect_replacing_test.pretty.uplc.map` | `45d2de991bfc81a7dfb0a88dac96be96e0d0ffdc6949b728032239467d04b85f` | `62c0c1f3832d2b2bc5332c63b689fae27b8a7fe919a6da3a158e18b089d531e4` |
| `test/golden/sourcemaps/loop_test/loop_test.pretty.uplc.map` | `229b69cb9b2d77d0c36fec0d1c72290bd36c0b400f2f7222863d06cdbd62ce26` | `9380c5cd9ae6a8067de54653d7ab274028f9f669d9240674cc84fb7621c5425c` |
| `test/golden/sourcemaps/many_vars/many_vars.pretty.uplc.map` | `f19aa3589d560e5e8cea5bcff9ceac8264d7f43ad0a2b1b9a76a0b6bc2bbb836` | `1c2bacefb07e2af7af45d6bf252abb38110bd797bc1a0b90172119d921d7b5b8` |
| `test/golden/sourcemaps/minimal/minimal.pretty.uplc.map` | `683d8be1e4a653d6b453ed33b98ef15296bc8b6116d2a6d9c9af90358aa27c64` | `912996975f0145239a47321289712bc40f79bfc6f8a84c0a171fa39506fe86f0` |
| `test/golden/sourcemaps/minimal_test/minimal_test.pretty.uplc.map` | `b86e2f1621d0fbb669fabe2efe3cbd2a35aec9994f21fd435c52d3f04b19cc95` | `41b9c24637191d34dbec9d28d5abf5131f4e7f2d503d3d20eb41886aa929dc1c` |
| `test/golden/sourcemaps/move_corresponding_test/move_corresponding_test.pretty.uplc.map` | `6c3c49bc57a98f0d0ae96e25e7d59816371c564daa8771aba136d94903329ad8` | `5c181d908d0ab7034d47dd890a80b3cd3d7903e02d0e0ce73fc22ac0c28a1d57` |
| `test/golden/sourcemaps/multisig/multisig.pretty.uplc.map` | `e9e3760a1563a6d5a49c71ca46883df245e72b332c5a858447f9ffbc1cc76e0f` | `6bd079066b876b9caf2c121227d3f8c766e34b20851b1fefde28ea34a6049903` |
| `test/golden/sourcemaps/multisig_simple/multisig_simple.pretty.uplc.map` | `15a5f0d7ddbddfb6cf69c46e41f0d83bc6cd4974417d2ef46ac6b9e35e6340a0` | `4bd8cbab205cfe34f0587b49bc19e9e5d3995ee552bc0479312f754d2fffd841` |
| `test/golden/sourcemaps/name_clash_test/name_clash_test.pretty.uplc.map` | `7d7387be7d85e0e94d8582e5acbd0ecad140c61c9ac66aabdaa4b236babd7c5f` | `80bc0f48dabce3d6274e57f1d76146b9942bab0689d92ce98dc5c2c0c3940ccd` |
| `test/golden/sourcemaps/nft-mint/nft-mint.pretty.uplc.map` | `f96bc3b3710149168112abdd824323d62e48a44dfff2adbbc13822a96e2cb7f2` | `68afaa503241169b06c9246f58b027f0a2c0f59a1f9b4e49d2c2f16400ee6fe5` |
| `test/golden/sourcemaps/optimize_test/optimize_test.pretty.uplc.map` | `738d6a2810bc5e56fb5744fa0e16798f7a7a77cc19d53e2aa80fdec2c98dab0b` | `90a93cce13baa4f99896d3045715b2165da58c6736ecc057dc6267db63b270ae` |
| `test/golden/sourcemaps/perform_backward_test/perform_backward_test.pretty.uplc.map` | `eb6f4c55ee81febb35085bb93b81750b61651c440a7f5dbe23867fdc361847e1` | `84bdb6522524a92b08e56815d1c9cfc62366a17e44603985751a4ff5d7b336c2` |
| `test/golden/sourcemaps/perform_thru_test/perform_thru_test.pretty.uplc.map` | `536ef8062e54be0b791cb8f63e908a13e8f643079d70c18c01486f2dd2d505d8` | `2e64ce8f457067901c9bd360d5f7b8c60d695b823fe77c91fc59984c49fd3f94` |
| `test/golden/sourcemaps/perform_until_test/perform_until_test.pretty.uplc.map` | `6c197e6c161b723c0150a32898e7a6397009a1c7419f5e06458c00824cd33cec` | `3537d2c30f9c06edf757abbcb0bdf2955903fe864a002a397814c7ead8fac412` |
| `test/golden/sourcemaps/search_all_test/search_all_test.pretty.uplc.map` | `72d21e3b453c403cfd004ece4a70a519a95e4bf388fd378ba1e736b97b4e1221` | `cc566dcbce47f565cedeebd65522e785eb879502d17cd895703857a592f4b3b9` |
| `test/golden/sourcemaps/search_test/search_test.pretty.uplc.map` | `033a38faba6569f125e831df8e1f0feef351469d676b4f014ef6a77c8c46afa9` | `8212955fe885fa73ad87dce5313f7da54b2f8d73d44037d4fae8c64eef1740c0` |
| `test/golden/sourcemaps/select_script_hash/select_script_hash.pretty.uplc.map` | `75df5e70b538e904a1da80a23f51805234902f7ea2393ff409b2a3792d013761` | `45ee2a623d995df4c3771ac68e99aad2106ec4397607718f064d06ab7aab4d12` |
| `test/golden/sourcemaps/set_test/set_test.pretty.uplc.map` | `cf67116088e1686e9a41de4974e3b66f5f800b74fbdd90c09c51b1518bb3687d` | `6ec18d289f10f71e9631124138c5c2ffda58c5da3793cc62746aa690c5a5a932` |
| `test/golden/sourcemaps/simple/simple.pretty.uplc.map` | `d1e93149493523b187cbff47a03b23d2cb716beb2124297458009ff54d653774` | `feef608a9380bb07fe9b9fb3c8d954ccbcf0779271b6f50cd1b64058fa531818` |
| `test/golden/sourcemaps/simple_array/simple_array.pretty.uplc.map` | `7914971d885828813aa58553dc58d6556cd04a85fb37265b2602d7c9cece62e9` | `f73087ab766089f7536f083853a311e9aa2cd6090bae5094d84df7ce389e7a63` |
| `test/golden/sourcemaps/simple_loop/simple_loop.pretty.uplc.map` | `07bb335b5635a1e0cac1956b99f67feff2fa55c9a17a44dcd73abfab53fa66a3` | `6f0e948ebcd5fdec0468f56eb05e0930e5d14abf17a4eca2e034875e2b441d13` |
| `test/golden/sourcemaps/size_error_test/size_error_test.pretty.uplc.map` | `c77f92f27bbec0dd1e1557d236e23a8b91e1b944b48c90d5be3416c5740af4d9` | `6caf3fadb7ef6516d6799972e941d9c21a1ce66ad20935a5ed9418a90099994e` |
| `test/golden/sourcemaps/source_vars/source_vars.pretty.uplc.map` | `5acdf77d1f5c47579601e136f47205fd046f1fa78bc0b0d4b029dba22f41c254` | `efbe4a9fd730d0c6bebae54b3dc3fdb4842e5d7579d243dccd8b632ee1d566b3` |
| `test/golden/sourcemaps/string_unstring_test/string_unstring_test.pretty.uplc.map` | `cd90f94c9091e54f3ddec39d0092358fa99b9232cf6804a3a36b88c3968e3815` | `93f7568cdbbcfab8caa7283a0ae6274962827d5b138a6aa4815bf1687b4c7a14` |
| `test/golden/sourcemaps/test_copy_suppressing/test_copy_suppressing.pretty.uplc.map` | `8de28494fc4bb0bc3453c4e414425dffcc975a8084bef3decada70a5134e97ae` | `d33b819f7102f1c6e83b26ebab7e027aec9a6e1d319c4b527cdf1095b2dc8204` |
| `test/golden/sourcemaps/test_goto_def/test_goto_def.pretty.uplc.map` | `37dac6e3ed09867d4c05318da095077470eff969c1036c54c4c170d625e18f62` | `638ab083da52e53edfba928c92331b885a6ccbfb9950b5b2fadab238e20d906f` |
| `test/golden/sourcemaps/test_replace_directive/test_replace_directive.pretty.uplc.map` | `61683f188ee75e82a900c34cc0dd95a9545e4ac65d2eb41cff03cb869b8c7d2a` | `b84367107ced10fbd43346a018b5bf82bea5835c54768c921cb80311c7a54a84` |
| `test/golden/sourcemaps/test_simple_accept/test_simple_accept.pretty.uplc.map` | `ddadae3a9f642cfb64974700278becab6c0042f755c08a6481aa969c008a0e61` | `cf889f23cc2db2e2f8cf155a4702f4d159798f7155d7fb19481f11fad2594cd1` |
| `test/golden/sourcemaps/test_stake_types/test_stake_types.pretty.uplc.map` | `b6bd4111e091bd7dd410d6a7a286fa3fd7519c61240242e6294b148dbb7dc2e3` | `1a181994ebdf10deb9f3d396e88bdb2b5aa64f674935db85bb5cd73f1a761f22` |
| `test/golden/sourcemaps/time_validation_test/time_validation_test.pretty.uplc.map` | `7d9234daa971ce8ce739c936e29cccdfeeffd13cf05e903320f64157cfc19c87` | `44e29391f816af5298163e133df4a89705887a0e42c66c97ccb7a1a995c1e34c` |
| `test/golden/sourcemaps/tiny/tiny.pretty.uplc.map` | `454e143d6d4fb9ac4f66e6f6d96e2f088e609c717fd5915bfe1dff78653708ec` | `fc5cb5702e304ce6e6aadcfaffb1422a5e76f013b73d91bed7b87bcf33920af4` |
| `test/golden/sourcemaps/vesting/vesting.pretty.uplc.map` | `125f721f987eea812d79c905acce60a3b6169cb6838519d82465b5bfb4676772` | `4e9989e52e3258c8520cb68888c8c77b8f8ea774668624ac160b5ac31a457d66` |

## Executable evidence commands

Run each group from the named candidate worktree. The protected rows are the
known failures before approval and must become green after only the approved
changes are applied.

```bash
# AdaBasic r2
cd /Users/angerman/Projects/zw3rk/cabol-adabasic-source-truth-p0-r2
timeout 1200 nix develop -c bash -lc \
  'make test-adabasic; lane=$?; make test-family-portfolio; port=$?; exit $((lane || port))'

# PasCard OX-E10
cd /Users/angerman/Projects/zw3rk/cabol-pascard-ox-e10
timeout 1200 nix develop -c bash -lc \
  'make test-pascard; lane=$?; make test-family-portfolio; port=$?; exit $((lane || port))'

# CardaLog H11
cd /Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11
timeout 1200 nix develop -c bash -lc \
  'make test-cardalog; lane=$?; make test-family-portfolio; port=$?; exit $((lane || port))'

# Karda source truth
cd /Users/angerman/Projects/zw3rk/cabol-karda-source-truth-p0
timeout 1200 nix develop -c bash -lc \
  'make test-karda; lane=$?; make test-family-native-identity; native=$?; exit $((lane || native))'

# Karda Wave-2 diagnostics
cd /Users/angerman/Projects/zw3rk/cabol-karda-diag-w2
timeout 1200 nix develop -c bash -lc \
  'make test-karda; lane=$?; make test-family-portfolio; port=$?; exit $((lane || port))'

# Controller evaluator, D1, corpus, and generated maps
cd /Users/angerman/Projects/zw3rk/cabol
timeout 1800 nix develop -c bash -lc \
  'make test-receipt-r1 && make test-receipt-r1a1 && \
   make test-driver-d1 && make test-receipt-r1-api-boundary && \
   make test-backend && make test-family-l4-route-runner && \
   make test-family-l4-public-compile && make test-family-frozen-data && \
   make test-kernel && \
   dune exec test/test_ledger_v3.exe --force -- -runner sequential && \
   make test-family-contract-coverage-audit && \
   make test-family-contract-coverage-self-test && \
   make test-family-portfolio && make audit-golden-sourcemap-candidates'
```

## Approval response format

The user supplied the complete response in two decisions. The combined
approved set is:

```text
Approve AB-01, AB-02, AB-03, AB-04, AB-05,
PC-01, PC-02,
CL-01, CL-02, CL-03,
KD-01, KD-02, KD-03, KD-04, KD-05,
EV-01,
D1-01, D1-02, D1-03,
R1-01,
CV3-01, CV3-02,
SM-01.
```

After approval, each owner applies only its approved rows in an isolated
worktree. Each lane reruns focused, full lane, portfolio, installed-client,
and `git diff --check` gates before cleared review. The controller then closes
public compile routes, D1/D2/D3 execution, independent evidence review, and
honest L4 in that order.
