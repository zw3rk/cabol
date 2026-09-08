# Consolidated post-L4 protected-change approval packet

**Prepared:** 2026-08-31

**Decision recorded:** 2026-08-31. The user approved every concrete ID in
the recommended decision set: `AB-01`--`AB-04`, `PC-01`--`PC-02`,
`CL-01`--`CL-03`, `KD-01`--`KD-05`, `EV-01`, `D1-01`--`D1-03`, `R1-01`,
`CV3-01`, and `SM-01`.

**Second decision recorded:** 2026-08-31. In response to the remaining
protected-change boundary, the user explicitly said **“Approve all!”** This
approves `AB-05` and `CV3-02`, and removed the blockers then present in
this packet. It did not preapprove later IDs. `CV3-02` is narrowly conditional: it covers only the exact
generated fixture/hash delta that follows mechanically from `CV3-01`, after
that delta is appended here and passes the recorded canonical-only rejection,
identity, and generated-file checks. It does not permit a new semantic choice
or unrelated golden churn.

**Third decision recorded:** 2026-09-02. The user said **“You have all the
approvals you need. Drive this to full completion!”** This approves the two
newly exposed, concrete closeout decisions `AB-07` and `RB-01` below. It does
not approve unrelated API, fixture, golden, or language-surface changes.

**Supervisor decisions recorded — 2026-09-08:** the user delegated review
with the exact instruction **"Also review the APPROVAL-PACKAET, and andwer
with the best/appropriate answers."** Acting under that delegation, the
supervisor approved the four then-pending decisions: direct frontend
implementation by Sol lane agents, `RP-01`, `UP-01` and `PC-D04-CMI`, exactly
within their prepared scope. These are supervisor decisions under user
delegation, not verbatim user selections of those four answers.

**Subsequent direct user override — 2026-09-08:** **"Do not run anything
through GLM. Run everything through gpt-6-astra at varying intelligence
levels, as appropriate for the subagents!"** All new/restarted implementation
and review agents must now use `gpt-6-astra`. This replaces the Sol provider
choice and the old GLM-only rule, while retaining isolated worktrees, ACLs,
tests, independent review, controller integration and all four approvals.
Do not launch real GLM, ZCode, zrun or Sol jobs. The active Sol reader was
stopped; no non-Astra writer was active at the override.

**Integrated compiler source:** `d7394446f`, byte-identical to validated
composition `f7c6e047e` for compiler/lane source. Later exact decisions and
test-only integration are recorded in the appendices below.

**Scope:** only the exact test expectations, generated map candidates,
fixtures/examples, public diagnostic preflights, evaluator boundaries, D1
expectations, and canonical Plutus V3 corpus changes listed below.

Each protected change has a stable ID and its own recorded scope. Earlier
blanket statements apply only to the IDs present at that decision; they do
not approve future API, test or artifact deltas. The four September 8
decisions above are approved. Wave 6 remains frozen and PREP_CEK remains
unqualified. Exact later map/golden and compatibility deltas still require
their prescribed review; do not push.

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

## Shared retained-route bounds

### RB-01 — One explicit bound profile for every enrolled list/map walk

**Recommendation:** Approve. **Decision:** Approved by the third recorded
decision.

| Protected boundary | Old expectation | New expectation | Reason and executable evidence required |
|---|---|---|---|
| Enrolled signatory walks | Several retained routes omit `max_signatories`; an early match can accept an over-bound tail. | Set `S = 8`. Preflight the complete signatory list before membership or threshold success. | FC03 already freezes `MAX 8`. For every signatory behavior: eight with the needed item last accepts; nine with the needed item last rejects; early success plus an unrelated ninth item rejects. |
| FC05 Claim output walk | Several retained routes omit `max_outputs`; an early sufficient payment can accept an over-bound tail. | Set `O = 8`. Preflight all Claim outputs before payment success. Cancel does not inspect outputs. | The accepted AdaBasic FC05 surface already states `UP TO 8`. Eight with the needed output last accepts; nine with it last rejects; early sufficient payment plus a ninth output rejects. A valid Cancel with nine outputs accepts. |
| FC04 authority-input walk | Retained mint routes pass `max_inputs=None`. | Set `I = 64`. Preflight the complete input list before authority success. | The limit bounds on-chain work while allowing realistic transactions. Test authority last at 64, authority last at 65, and authority first followed by an over-bound tail. |
| FC04 outer mint-policy map walk | Retained mint routes pass `max_policies=None`. A cap of eight would reject an existing valid Karda case with more than eight unrelated policies. | Set `P = 64`. Preflight the complete outer policy map. Keep the current-policy inner token map exact-singleton rule. | The limit bounds on-chain work without regressing the accepted unrelated-policy case. Test current policy last at 64, last at 65, and valid first followed by an over-bound tail. |
| Shared backend API | The bounds live as scattered optional arguments. Missing values still compile unbounded artifacts. | Add one tracked installed backend profile containing `max_signatories=8`, `max_outputs=8`, `max_inputs=64`, and `max_policies=64`, plus strict bounded route entrypoints. Preserve old unbounded helpers only as compatibility/teaching seams; no enrolled route may call them. | A controller RED/GREEN proves all four N/N+1/over-bound-tail families. Each FE then proves that all ten enrolled installed routes consume the shared profile. This is an additive pre-v1 installed API change and a one-time rebuild boundary for precompiled OCaml clients. |
| Runtime purpose gates | Existing route gates often test only one generic wrong known purpose. | Execute all five wrong purposes for each of the ten enrolled routes. | Use canonical V3 ScriptInfo tags/arities: Minting `0/1`, Spending `1/2`, Rewarding `2/1`, Certifying `3/2`, Voting `4/1`, Proposing `5/2`. Each incompatible purpose must reject in the emitted retained UPLC. |

The limits apply only to variable-length ledger data that an enrolled contract
walks. They do not cap fixed ScriptContext/ScriptInfo constructor fields,
fixed datum/redeemer fields, byte strings, integers, or the FC04 current-policy
inner map beyond its existing exact-singleton semantic check.

Every boundary assertion must execute retained UPLC. A host/reference
precheck is not evidence. Each installed artifact must first be shown
byte-identical to the direct lowerer artifact. The per-language minimum is 40
dynamic bound assertions, 50 wrong-purpose executions, ten source-purpose
mutations, and ten installed/direct identities. Final D1/D2/D3 composition
alone may refresh tracked roots, canonical vectors, maps, fingerprints, or
blueprints.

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

### AB-07 — Basic_ir source API stability with one rebuild boundary

**Recommendation:** Approve. **Decision:** Approved by the third recorded
decision.

| Protected boundary | Old expectation | New expectation | Reason and executable evidence |
|---|---|---|---|
| AdaBasic OX-B05 installed `Basic_ir.cmi` | Require raw byte identity with base `504370356`, SHA-256 `4f19ef25bb65b7b8f022b3e9817f0db6671b37c011940c1797350a87e449357f`. | Require the exact 29-name public CMI inventory; exact complete `ocamlc -i` interfaces for all seven inferred public units; exact installed `.mli` inventory/content; positive bytecode/native source clients; and negative retired/private imports. | The required exhaustive `TLocated` walker changes only OCaml 5.3.0 typedtree UIDs in the inferred CMI. Every exported name, type, constructor, record label, optional argument, and module remains unchanged. Canonical `Basic_ir` interface output is byte-identical at 5,829 bytes, SHA-256 `cf8c180c59072675ccf9459392513b2472f909e2fe1409404378fab0e0523210`. Raw CMI SHA also varies across equivalent build invocations, so it is not the correct source-API contract. |

This is an explicit one-time rebuild boundary for precompiled OCaml clients.
Fresh source clients remain compatible. Do not claim zero-rebuild binary
compatibility, and do not use this approval to add a public module or callable
API.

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

#### CV3-02 measured final delta (2026-08-31)

The complete implementation-only candidate was measured against merge
`a46ea85c4` (the partial FC05/FC06 candidate plus controller master). The
protected fixtures were still unchanged during this measurement.

- Counts stay at 77 semantic cases, 54 ABI cases, and 131 total cases.
- Case IDs, expected/observed outcomes, policy constants, policy roots, and
  policy-table root are unchanged. All 131 normalized outcomes still match.
- 47 semantic inputs change: every FC00/01/02/03/04/07 row. The 30
  already-canonical FC05/FC06 semantic inputs are byte-identical.
- 34 ABI inputs change and 20 stay byte-identical. The changes are exactly
  the canonical TxInfo/ScriptInfo consequences for the newly migrated bases;
  malformed whole-context bytes and the partial FC05/FC06 inputs do not churn.
- The datum selector is now only `+(2,1,2,0)`. The active schema no longer
  contains a teaching-layout or FC05/FC06-only canonical exception.

| Root/count field | Partial candidate | Final canonical candidate |
|---|---|---|
| `semantic_root` | `d3ce34bb124582561326bba675252371fcd47013b151c4d53a465b69fa8db93f` | `1afb71b30db7b7d7ec21019e5341c2d9abd1289b07f8cb6db91982a7aba94db6` |
| `bases_root` | `e92438a1983f5bbe7cdbcd682b35aed518c041d1553180a6324964190e21cfaa` | `97e303b9f6268cfc696f47f324b2b8e27397c09d3fed13a47a114d844a163a7f` |
| `vector_schema_root` | `b82833f34554cfe54c14e752b496b96871575739da7ae7def47c6b9ca57c3f8a` | `368a9e3acef28f87d93d8fd4a5a7cce1b915beae8fb2a4678e26915423524a1b` |
| `vector_root` | `02ed0a979e2e3f68afbfc455533424f7926a7edfddcaaf6506080e92b4e60a67` | `115ff37353c52bddf55463494984485036ca2a9b59c19f0226b04c58f10faae2` |
| `abi_root` | `5557cdb658e78c3b3838a879933fe47be772336576165ef531d6192ca57f2f43` | `5544cee3704a2cd7b9be625cd0ee0d882073eac40f594e612a4db46e4c9fcd2e` |
| `semantic_case_ids_sha256` | `6cf9bededeb2042c2580a94b472f515bbf902a0f9fc306bcc6b320e499317e7f` | `6cf9bededeb2042c2580a94b472f515bbf902a0f9fc306bcc6b320e499317e7f` |
| `abi_case_ids_sha256` | `51568d207d34021478092508b61e81bfc48367a694c2125734d9a9af71b767ab` | `51568d207d34021478092508b61e81bfc48367a694c2125734d9a9af71b767ab` |
| `policy_table_root` | `8286adaaeef7c481c60bd8066c62b0eb9b2fbb7c3dbba7e2e638e0fcefb6babb` | `8286adaaeef7c481c60bd8066c62b0eb9b2fbb7c3dbba7e2e638e0fcefb6babb` |
| semantic cases | `77` | `77` |
| ABI cases | `54` | `54` |
| total cases | `131` | `131` |

Canonical-only rejection is executable in
`CensusTests.test_active_evaluator_rejects_retired_v3_encodings`. In the
final evaluator, the historical FC05 accept input mutated to the retired
resolved-`TxOut` ScriptInfo has input SHA-256
`668a62aa52ddea1e066072928ab18e67ba2b3085642cccfb518adea00709b6fc`
and returns `validator-failure`. The same input with retired lower/upper
`False` closure bytes has SHA-256
`25565487b16dd377fb4ba208b46215719da715b8e0f8fa8f24b88600b0ef7372`
and returns `validator-failure`. The test also rejects the retired teaching
OutputDatum wrapper and bare treasury integer.

The retired bytes have these explicit historical labels only:

- `retired-partial-v3-root-d3ce34bb`
- `retired-teaching-spending-scriptinfo-resolved-txout`
- `retired-teaching-output-datum-wrapper`
- `retired-inverted-validity-closure`
- `retired-bare-treasury-zero`

The table below is the complete retained-input inventory. Thus it records
every final semantic and ABI input hash, including unchanged partial rows,
and makes the exact mechanical old/new delta independently checkable.

| Kind / case | Partial-candidate SHA-256 | Final canonical SHA-256 | Delta |
|---|---|---|---|
| semantic `fc00-accept` | `2fd5e8a15b1d943fe920b7eb201cd7d37d28ac8e38e0f55b389f6b4e6b8a2b84` | `e37a661de0b6bae15d96feff99d39667ce7aa60373b8a8b24f3884ff6d28bba0` | changed |
| semantic `fc00-datum-arbitrary` | `857cab6f3f1d50166a6f45eb08cae157af2852c50d55abeaf9d95c6f9c13f5d8` | `08dba8f25d65160dfaa5d5a06a652265b685b6ae8761b9110e7a87032ec6225b` | changed |
| semantic `fc00-redeemer-arbitrary` | `e9d0402de843b6020dd0abe58b3248aed14e8e46b1c68295269a398b0455f9a6` | `a3d6bd10d8becc1c4878904b1bf3208a3fa898adf3b96ef883c4f08c817b06a1` | changed |
| semantic `fc01-claim-accept` | `d7ec2c1c3f5539394f37ddd29f8d5a8797d0183076f654567d3b5b02d12d513f` | `a9223061e7ee9464b7b8ae439c4b60165be6cacc028fdf02d3254b85c5ca168b` | changed |
| semantic `fc01-claim-early` | `494c23fea455aa07ce4952c5f96d4c09866c308adb6f9573ec4aba1dd451c450` | `8b8daeca27a1a0d9aa0e029d2ab994562477131a6d6b6a7d9419295ffb8e0497` | changed |
| semantic `fc01-claim-missing-beneficiary` | `1384b3932690d3217c0f95e00746304038b1bd232a425e0346fe6b4d879d4f47` | `03a62fee881d278a34afca645d1e3f4bde854283dbc6fa94d6a391d3029996dc` | changed |
| semantic `fc01-claim-wrong-signer` | `db8e72a90966cd683ad6c2379f0f63397469537b15ff4ed5ee448bb50e75fa0f` | `39ae82cca842913231e90e9fea6352454f7868aef0a2d1bf00d2c8f2f5e8057b` | changed |
| semantic `fc01-claim-payment-noninterference` | `32a0e0fc12a0c5e70f8c8304e334af72a61b519484d1e0642230d548d04807c2` | `2df7b036e969500ae32dac6b10603edfd03e0b51f31d444c6326b25c2847d1c1` | changed |
| semantic `fc01-refund-accept` | `98499de7c25ec777efde8bd3621fd0b74acd1749ff5ffa0fcbdcd30714a48ba5` | `d1ef434e5aa139b9f68c9e8aec06c63fddb97e82978c141627d90c583520dee6` | changed |
| semantic `fc01-refund-wrong-custodian` | `627823e899f2634e380f8370e25fc3f52f07865d399f180bf4b91dcd2ae558a2` | `61d5f219d556267b2fec07c80b4e3b645cbca163cbe12682ae9fc5afad261c1a` | changed |
| semantic `fc01-refund-missing-custodian` | `e12cc8dc26414c48d00d2d4df624b255fd3cc2d1c70cb57c8bbbe3ff943e0d39` | `ead3b680a293bc71c148a5f30a52df73285fc9109b0939626320d66ee5663128` | changed |
| semantic `fc01-refund-time-noninterference` | `e0f94d0841181e928bb24341886b41461801c949f5306af066313ff5c4dc4043` | `a13b50fba8f9fe1bd4a7febaf6a44b2db9bc4242592d6eaf46801a987efd7465` | changed |
| semantic `fc01-refund-payment-noninterference` | `b2e930479a50a857211cf30bd5ff98434c45dacf39dea3677e8ee3d3269e4c8a` | `ce1980610285e4b19948414bc3d31578443fe7a662eaaa5856b5a515727fb2b2` | changed |
| semantic `fc02-accept` | `e39f98dad2b46e36c33757f01efc00ff90708fa26b5797fc4ec0bf6e58819807` | `a0de613c206fbc911ad0b4909103f6d27242791f0c2d7be5f5acac089b90d7f5` | changed |
| semantic `fc02-message-missing-bang` | `9f0faeb3f1e1a60e1adcb47da20ac186112507b1ff6acd4d16aa39884c66b28a` | `83eef24593d93dea2e1dc0c5947b126df2d3852cb88352a5925035eb33376339` | changed |
| semantic `fc02-message-extra-nul` | `0b887e13c0eba8961b7b6a2cdcee29a6efc3dc6e2d40048c142988ccd936850c` | `b276b267cd48da09235cdac5a80a0e689ab12d7109632a15817533547b5f9bef` | changed |
| semantic `fc02-message-wrong` | `04f2195d95aa9688e23ccf1c7819e20ef8b81eca0a010dfe040ca6c9b4ad287f` | `64401ed20b854d6c43a29ef246b707e99b7961f754cc45172d0c27950bb6e5f0` | changed |
| semantic `fc02-redeemer-wrong-data-shape` | `ec7e3ff0b32e91bc87c4d0f7bad210bb43faeb102df4d3758b23a8b26a6f72a9` | `9a03fd1878ad6ba0955d0bfedd836b5b14892821d6596abff33beaacf60cff9b` | changed |
| semantic `fc02-owner-signer` | `aba0ec6a858c9260e413a7298162d4dd4b9748eb048015808227a14cde7dfc8b` | `be46480159f91cde0a2307d590c3fbf8e4f424c9d6055a8bed7ee700120f25c6` | changed |
| semantic `fc02-output-noninterference` | `918f46850f0685bbb5497f70c010f6c0d1f5073231726b8811e12ec996087c36` | `5f7632be79de0b62b1fe6f12940b05c4c7f86529cd50cc0a917fc47595e702b0` | changed |
| semantic `fc02-unused-context-noninterference` | `e5e62e91434ef8da6db5be0ee7112efb64c836a35681cb4893fa98b9335d4eed` | `20bebb3fb56552a83a84368683fc1fba69f199b1a17e05f1a626594262249312` | changed |
| semantic `fc03-accept` | `2fd5e8a15b1d943fe920b7eb201cd7d37d28ac8e38e0f55b389f6b4e6b8a2b84` | `e37a661de0b6bae15d96feff99d39667ce7aa60373b8a8b24f3884ff6d28bba0` | changed |
| semantic `fc03-a1-a1-a2-accept` | `9aa0b823f2ab6ecc60285b4c8e69cbe9f8119ac53ec727238f55d4bed5831ee9` | `d175e66cd0d10c6af6c98f6bd3199126cb62bceceabd51f2a0bca9b36b8fec90` | changed |
| semantic `fc03-a1-a2-other-accept` | `739ea9783186338270ba24b44b8aaa6f40fbabc7de9aaf36ce6bae3c22ebd982` | `9f14deac93be5cc13bb00b150d9fa2a195ff4cab1b4b9f1a95418cdff5630765` | changed |
| semantic `fc03-a1-a1-reject` | `374d80608b09059eb266cc545fdee40829a25fc3f996c8de7f5bc9a38ce3bf4b` | `dfbe21e144e84c120b7a458c55a2853de05bb6d8c679589fcb403d6427cd7232` | changed |
| semantic `fc03-a1-other-reject` | `53653206fd5e74caa43f812367c03aa346c265e94b67023e93dd7e33842eab15` | `915882a643b99a3c64ffe8581d2eab54cb08542d756ff3e61dbad247c20ab5be` | changed |
| semantic `fc03-one-reject` | `27cfc5acca6a876ee832ff988f29152cd6c56c47ef59501929ee005b093dfe80` | `0f3da71519a8a0aac07fc1d75419ba3f6cf49ff5b8f02bd831851040556502ee` | changed |
| semantic `fc03-none-reject` | `ef141a86999e283d82f1cb50980a019e912224fab48f4659298c5114a20c7a4f` | `5f2c0513f4ca2cb6faaa7aadc8e4f18cb21cd928b86a14062fb54d1bf7959289` | changed |
| semantic `fc03-more-than-eight-reject` | `cdb672cccce649d2ec9f6a222b2dec8acc2fe0808edfce1d4e9a3796a350e2d1` | `61030d41c2fe3f6693e69ddc4a273fdde09861f83a17f37c154fb330c6656f77` | changed |
| semantic `fc04-accept` | `bc5b5f5c829ba672c2527dd0e5cd50ffa02132614885ea19300dcd2587b1eab3` | `f7e4956f19ea7f0bd4134af5052449f52854a72bb64c7163a8d43a396b0d97be` | changed |
| semantic `fc04-missing-authority` | `81486d457bceedb176c663ecc4ba2c1e68fa28d7698decd67115cfa6cc3e46f8` | `6283f6977999d7df2366bf3a520804c178ff22bee675943397cae88d41e6896d` | changed |
| semantic `fc04-duplicate-authority` | `f4286873733e46720348e436727a374f9498867987806eb847dc5dfde4746511` | `a9647c1a66bef8c06463b89c59d0ea5908dfd300df1319e332125a35ea76e072` | changed |
| semantic `fc04-wrong-authority` | `fec17f0155113376637881f78e03cad8bf61884c0b9275ae0075abd727338e9f` | `a75445754e59b0555113f5300d114d01d0e9104ce127d3a9438725124b772593` | changed |
| semantic `fc04-mint-missing` | `a5000e217131e3ff8d2053876c2f16132468f5ed34d25ef144d562938efe5069` | `5c9296d565a2a6593e2dadeb055e8db10d6bb73c2b4926c72aea7f9181cff107` | changed |
| semantic `fc04-mint-current-zero` | `ce6b0b6335d9fb25be38adc92a82cc6adf5e33b49d1bc25030df200887a970c8` | `5eeff358e23773a84c5a05fd7708c9c27c04f22a54b8067e0be591796a3433e2` | changed |
| semantic `fc04-mint-current-extra-zero` | `f9efb82fd1537a9ac90d34e027f57675322c60697e5286e6a89811b26af98949` | `bdf255ddbb32ececc6c8355aa1b6ff2eafdf221fe463d66ea900d0f5da876f36` | changed |
| semantic `fc04-mint-alternate-token-accept` | `9f1d843483220d692bd471205dd79be9bb4a76bbab65bba4813096f33920861a` | `7327605c6a5c8a4fa8485f3818d866af0697779d8ffdce88f8f3537bde61fa05` | changed |
| semantic `fc04-mint-unrelated-policy-accept` | `67af4d4aebf3d796f6fa679995543c6da142554158e8234a2c32ee89baac825d` | `ed86da88d1917e46d4c6b304824657ffba587e49a2b1dd16034d09d91f0f7ff7` | changed |
| semantic `fc04-mint-wrong-policy` | `96ab0b192a928d0dd5d5683916cff91c76aceb517f76fed93161ed2e862728ea` | `7283a6451f4b37f463dd4ea5c5c3e73581c3e38b8e926efcaee1fb78c84bca2f` | changed |
| semantic `fc04-mint-negative` | `c3bee2a9652b6819cc5a4a199eea2d8967e95d547bea4647e1bd02347c84227d` | `5dc47c577749fd4830d05fbe1001fd98c2eec29e0a2a75cc38eebe55d49a3f8e` | changed |
| semantic `fc04-input-noninterference` | `854dfd46ecb7477572f4e4f547edca2c5d560595dd6639c59946bb61caec1c90` | `76eb8bb7a3c5280528e51f105aecdc74a07fadbd41dab8e7b353a3cdf791d8c4` | changed |
| semantic `fc05-claim-accept` | `22d0777f3e35d8f4803964d7f980cfc4857665049c14b110c9c28030f24d6bbc` | `22d0777f3e35d8f4803964d7f980cfc4857665049c14b110c9c28030f24d6bbc` | unchanged |
| semantic `fc05-claim-wrong-signer` | `0f6cc1b293235a068d15bb69debfd2d9abcc93ad85b7055690e11af1f1f113a6` | `0f6cc1b293235a068d15bb69debfd2d9abcc93ad85b7055690e11af1f1f113a6` | unchanged |
| semantic `fc05-claim-early` | `5081113b9878f550894f7ba6732d0e3ce6ec92d9b472aafb8d11a790b39e0b14` | `5081113b9878f550894f7ba6732d0e3ce6ec92d9b472aafb8d11a790b39e0b14` | unchanged |
| semantic `fc05-claim-underpayment` | `ca723e14c60a4607f51f50b0de30d2cca7f4c3b65b73b23b538811dfeededb79` | `ca723e14c60a4607f51f50b0de30d2cca7f4c3b65b73b23b538811dfeededb79` | unchanged |
| semantic `fc05-cancel-accept` | `f048ba827e723cfe18c6174e0519fbfac8f0c5abf66ce1f250844f403f597a4c` | `f048ba827e723cfe18c6174e0519fbfac8f0c5abf66ce1f250844f403f597a4c` | unchanged |
| semantic `fc05-cancel-wrong-custodian` | `48393f52cb35085d25848404747db2ec5717c917fd77f082e593237971f0b8c2` | `48393f52cb35085d25848404747db2ec5717c917fd77f082e593237971f0b8c2` | unchanged |
| semantic `fc05-unknown` | `300d41101a34f99aba97f0677ef319c426a4f7167015e98c6fdf7f850cc939bb` | `300d41101a34f99aba97f0677ef319c426a4f7167015e98c6fdf7f850cc939bb` | unchanged |
| semantic `fc05-claim-wrong-arity` | `b6296bfe5fc3ed343a837597bece267d011a32e284ae4606b9f926b63af4d7f4` | `b6296bfe5fc3ed343a837597bece267d011a32e284ae4606b9f926b63af4d7f4` | unchanged |
| semantic `fc05-cancel-wrong-arity` | `e3b1924c34b1fde950fec88e994d1ba9c43a731e888a016eab5144289207d1f1` | `e3b1924c34b1fde950fec88e994d1ba9c43a731e888a016eab5144289207d1f1` | unchanged |
| semantic `fc05-claim-fee-noninterference` | `0914da6b815d84d3a04268aca39f2f8c516cf543ecd4192a8f6839cbfa14c338` | `0914da6b815d84d3a04268aca39f2f8c516cf543ecd4192a8f6839cbfa14c338` | unchanged |
| semantic `fc05-cancel-fee-noninterference` | `b4924e0cc4f872b4a46e2819871c0635e1519b1c1f6d97f891c7dfa47907f687` | `b4924e0cc4f872b4a46e2819871c0635e1519b1c1f6d97f891c7dfa47907f687` | unchanged |
| semantic `fc05-cancel-payment-noninterference` | `f546a1375686ae2dd8100cafc686d054bb3fbdca74b13494fa2e03daf6e19e01` | `f546a1375686ae2dd8100cafc686d054bb3fbdca74b13494fa2e03daf6e19e01` | unchanged |
| semantic `fc05-cancel-time-noninterference` | `7674a3e9e6d87162175e0b806769881c857192eb27adbc01fb2f4680a3865596` | `7674a3e9e6d87162175e0b806769881c857192eb27adbc01fb2f4680a3865596` | unchanged |
| semantic `fc06-claim-accept` | `596885f35d434eea78b70616beab6635fd63eaef18b8a41dd85cf83aa160e6ff` | `596885f35d434eea78b70616beab6635fd63eaef18b8a41dd85cf83aa160e6ff` | unchanged |
| semantic `fc06-unknown-action` | `8c5017761ba86fe5e849a6caa31f6ce87d8274f6cf094f6e4f205f449f332ebe` | `8c5017761ba86fe5e849a6caa31f6ce87d8274f6cf094f6e4f205f449f332ebe` | unchanged |
| semantic `fc06-wrong-preimage` | `6e143ec5455b8f273f1a9f116e47e3d174ad593f460095707844eb83fc5f51a9` | `6e143ec5455b8f273f1a9f116e47e3d174ad593f460095707844eb83fc5f51a9` | unchanged |
| semantic `fc06-empty-preimage` | `8aeebb6847a51cc8aed4d04e72d8b51a792602631def59fcdf5a59171cba9085` | `8aeebb6847a51cc8aed4d04e72d8b51a792602631def59fcdf5a59171cba9085` | unchanged |
| semantic `fc06-wrong-hash` | `898fa314472c6b7abe01c2156301a6aa7cc545b114a64858239d47fd7bf47833` | `898fa314472c6b7abe01c2156301a6aa7cc545b114a64858239d47fd7bf47833` | unchanged |
| semantic `fc06-missing-buyer` | `2e0de9ad17224ec9c19df2089668c90aa685b319a4fd8ec100ffd6f4bb572e3c` | `2e0de9ad17224ec9c19df2089668c90aa685b319a4fd8ec100ffd6f4bb572e3c` | unchanged |
| semantic `fc06-wrong-buyer` | `d68f2dfb6d5e0192751ea384ba3d8b23e5fbd3742ea2152a335ab51ecdb0572e` | `d68f2dfb6d5e0192751ea384ba3d8b23e5fbd3742ea2152a335ab51ecdb0572e` | unchanged |
| semantic `fc06-datum-wrong-arity` | `26996e9cccfe7b4392115af4c2f67e9f82d4ee7cdbcd1105d8c7a7081df3a012` | `26996e9cccfe7b4392115af4c2f67e9f82d4ee7cdbcd1105d8c7a7081df3a012` | unchanged |
| semantic `fc06-claim-redeemer-wrong-arity` | `3532bec5dd43c3c23acfb7cb0c11f3c99c388229c244f1201f44c682eb8eaa92` | `3532bec5dd43c3c23acfb7cb0c11f3c99c388229c244f1201f44c682eb8eaa92` | unchanged |
| semantic `fc06-refund-accept` | `7a46f5bcf119bdf922e3aad4e12d8115b15e95d6ca596d430f8898ab026f1341` | `7a46f5bcf119bdf922e3aad4e12d8115b15e95d6ca596d430f8898ab026f1341` | unchanged |
| semantic `fc06-refund-lower-equal` | `39b6dadebaedab6b3910d55e392a555c1dbf1b0c0814da93920df4e28573f85a` | `39b6dadebaedab6b3910d55e392a555c1dbf1b0c0814da93920df4e28573f85a` | unchanged |
| semantic `fc06-refund-lower-minus-one` | `88a3f553d75455f34652ebefc9ad3da25f6454160cc33a05250a24b58d0424b5` | `88a3f553d75455f34652ebefc9ad3da25f6454160cc33a05250a24b58d0424b5` | unchanged |
| semantic `fc06-refund-missing-seller` | `2f514cf045d96c3cc717ead8dc29ac974e3e72dbc64659ca19d549fc538b291a` | `2f514cf045d96c3cc717ead8dc29ac974e3e72dbc64659ca19d549fc538b291a` | unchanged |
| semantic `fc06-refund-wrong-seller` | `e219f21fe07c17a1d0fb039d558903b8fb61f231aeb118dde570bea69374d29c` | `e219f21fe07c17a1d0fb039d558903b8fb61f231aeb118dde570bea69374d29c` | unchanged |
| semantic `fc06-refund-buyer-noninterference` | `d6109f8d9aaa4a5d13bc00a5664a67e300a708d691f570cedfbd2c255eb836f7` | `d6109f8d9aaa4a5d13bc00a5664a67e300a708d691f570cedfbd2c255eb836f7` | unchanged |
| semantic `fc06-refund-hashlock-noninterference` | `1a0ca63c2d7177bbd3cfb9f2a5c677ee82d2e442cd6a3ce7d104f3fc0d4fc114` | `1a0ca63c2d7177bbd3cfb9f2a5c677ee82d2e442cd6a3ce7d104f3fc0d4fc114` | unchanged |
| semantic `fc06-refund-redeemer-wrong-arity` | `52966530cd893dc9aeb55198910aeccb3302efe6cffb4801951136097bb7759a` | `52966530cd893dc9aeb55198910aeccb3302efe6cffb4801951136097bb7759a` | unchanged |
| semantic `fc07-accept` | `edfdc7a12da0bd7ca660a0c0b34ba521be35f2b1c044775def40440947d17402` | `dcd9c3c576cf611e3fd5778c8f3f9dc67cb397b2c3d6193409529ac2c12d8313` | changed |
| semantic `fc07-wrong-beneficiary` | `e60ac14a58b5d9f63746e7a0ba9a3ec237776ed9152fe86090c3506e9ea82993` | `df7f9db1339bb2c783860a52e824449cd7fa8da92c4d60610b6c0b2014bc9284` | changed |
| semantic `fc07-wrong-signer` | `2ae37b76d453fdbc72566feed1a8f6e0744cf9a0cbce00c82ed25cfd17d566fa` | `689a91e408c433b38462766f05aa282cf4e85814046620a55a615c25a86ad080` | changed |
| semantic `fc07-missing-signer` | `c08c1296435176b1278655a50ce2743f398020e20eaf1809a97eb710c8760b39` | `7c8ce04dec075e3fa8e66d608d93d2e349f4bdbb38d1fe093cba98f3520958fa` | changed |
| semantic `fc07-wrong-redeemer` | `0fbfa3cb788ce1bca4df548be37d2c2fb3254d8121bdffad56ba180aeeb5bb87` | `fc29ad630afcfc7034b6148312b0105f43a7c665b69fd5048b0acba939f3c42f` | changed |
| semantic `fc07-unrelated-txid-noninterference` | `b62a754240fc7d9149337f9d381ae3b02606fd9712780e0be259a29f281b3207` | `6fab73c9988e09edd16f74c710dc58f474d109f5535410a2eafa574041494ec1` | changed |
| ABI `abi-always-accept-wrong-known-purpose` | `4dd1c983c7bf80156d4c3a0659ba14e275528fd831f25d6bc7b1bdca9fd07dba` | `733b099b07cfc261369acdb8734e43ef3d994e8b7bec2893bbab5712cbd38662` | changed |
| ABI `abi-always-accept-unknown-scriptinfo-tag` | `26441b4e1ec181b15efcb7fa9414cb1d5a4bfc0d6d749c680768159a9c52945e` | `df5a7061457c4d701447dd89d955d09d7336dfe2fbc156834f6e17dc3edc907f` | changed |
| ABI `abi-always-accept-short-scriptinfo-fields` | `4df80eaf7da90163d36dd281c2eb05857d45647f136428a219b5c3eff79e1119` | `0b0c3fafccbd3edfae4363dd0d05413be7a5fcfd1bdddc3170292ebd36a02c93` | changed |
| ABI `abi-always-accept-long-scriptinfo-fields` | `a3e1e3912cdfca8fffcb3bc89bdb4789a9924aea7dcd82506355782710edeb04` | `19c0a7f80487345d6c0424182a190b8f5ab8f1e14296b26b81f183193483f2ce` | changed |
| ABI `abi-always-accept-malformed-outer-scriptcontext` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | unchanged |
| ABI `abi-always-accept-malformed-consumed-txinfo-or-scriptinfo-field` | `d0f7c759627ecbe7a8fd11f78808e6d0000976ee124bfbf0a2db779bc3c55214` | `b61fd221cd7f7287e2ef6b0d7e2cae8469dea081e37140ce189d6319cd3767e3` | changed |
| ABI `abi-vesting-claim-wrong-known-purpose` | `6a0f49d23aa4270cb1987a24fa963d559f9659299bf4464d587ea120e4d69c97` | `fd686ba818c9380d95627769e71367049b4f0d2ff0305a6801b0a2a7133ddd8e` | changed |
| ABI `abi-vesting-claim-unknown-scriptinfo-tag` | `fcf95dd3dc4bb2f96e5ddc260d92fbd29da711b43b055b94f4795731a09bbf92` | `5b100a1def93b0c17bcbcb0d86ec827e907b8eb49b0b708c976519ab6fc21986` | changed |
| ABI `abi-vesting-claim-short-scriptinfo-fields` | `ced68c8b55f42a4f54428264aa63c9e0a8caec636bc8de55a7e641030f0c6054` | `48c4bde3d7e50469ae7623a6e481f0fad32df0ce2a8d0cb0aea2def617148b71` | changed |
| ABI `abi-vesting-claim-long-scriptinfo-fields` | `1b92b70698b52ed08b227eac27faa7b0f78e59a4bfd12aed38baf9cffc5022b3` | `11da23bd5f79a0ed0c51db49b8a4e48fc36aa369f579b91b7b41eb3ba0e3023c` | changed |
| ABI `abi-vesting-claim-malformed-outer-scriptcontext` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | unchanged |
| ABI `abi-vesting-claim-malformed-consumed-txinfo-or-scriptinfo-field` | `93c682f924478a32d5eebf0284b69a7eea0b3d4bbfde9700e2b3ebaff4b4ea25` | `c0f750f203f33c911308ff1712fffd3e71aac6c59200428e09d8449a21015e52` | changed |
| ABI `abi-vesting-refund-wrong-known-purpose` | `a8b5fb1efd6cc363afb475a586743a802d9a8b9f5dee9a0ff9da09e72e3e9500` | `636fa072daceb8894293d14ab99795bb65cc4de59835f2c39b7c77a758f8afe3` | changed |
| ABI `abi-vesting-refund-unknown-scriptinfo-tag` | `b961be54034065c352d9461c32a3a0e5ad8d983ea5bb26e9e21c568def609f45` | `60b4620cea18adbdbf2c3a3a5fdd2f90a9b46150d9b16ae69ed60726bbcb78fc` | changed |
| ABI `abi-vesting-refund-short-scriptinfo-fields` | `548be398b6459c2b391a936f5487622f296423a269ce28bbfa7d3f6d646aff7d` | `0a7944dac49c33762e76cf749d7bbb58d9b31eb4b610c8c767bcf816985f7187` | changed |
| ABI `abi-vesting-refund-long-scriptinfo-fields` | `fea5cf9afd872aacb690ae8047937747030508461e6fef47972418b49c6ef6b1` | `68e23d1178ff098ccee8aca1e6a22d13e70a2cffefc55f3faf3f07f81af262c7` | changed |
| ABI `abi-vesting-refund-malformed-outer-scriptcontext` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | unchanged |
| ABI `abi-vesting-refund-malformed-consumed-txinfo-or-scriptinfo-field` | `4e49f4fd727c82a840349ec9b1f7001fd158761bf7e232e2cb2dbd29f4eb484f` | `00c82dbe07dc6b979baac7cdca73947d57a6c145dad753a0ec67c7e30ed5c132` | changed |
| ABI `abi-hello-owner-wrong-known-purpose` | `71fefab6b9bf3998c517ce2ee5fdbacb487785a51dd2f371a3125b246974c930` | `4e5230b6ca1965f8b59d66fb488d69d0b6c5fbc8f8a1421ca422afaa2fc321d0` | changed |
| ABI `abi-hello-owner-unknown-scriptinfo-tag` | `d0a7138bae5fb156134e22bb09c75e441055a63db4ed2f33503e44170a26b258` | `d0a8d4c042a3b0f5b641e72621ca7541aea41cd9ba6a95015b7ecdd99c2188d5` | changed |
| ABI `abi-hello-owner-short-scriptinfo-fields` | `456d8e3d5bba1799ee8510f517e901bb229aed118a02eef940ace3b3e2abbc9c` | `7b7d6a8288a60df9b908eeabbca48bcaad2c35b49bf707b803dea838c1aa0cfa` | changed |
| ABI `abi-hello-owner-long-scriptinfo-fields` | `66cc9cccedf080a99d0c4741ee86041efb05cbc1b438dafe5b6c0e3c2edda982` | `f23a88be5966a30b3b26167db68c6d1313b128a98f3615d6a77939077080fa39` | changed |
| ABI `abi-hello-owner-malformed-outer-scriptcontext` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | unchanged |
| ABI `abi-hello-owner-malformed-consumed-txinfo-or-scriptinfo-field` | `dedb07c3e769835ea775d870a9d41ff00551f19066abbe32e67e2b5d1acb7e15` | `f5d416b0ec8c12987f1cfc8d1ab78fbc0d0f38012d7c77e5cc1d6e2471b17b59` | changed |
| ABI `abi-multisig-threshold-wrong-known-purpose` | `4dd1c983c7bf80156d4c3a0659ba14e275528fd831f25d6bc7b1bdca9fd07dba` | `733b099b07cfc261369acdb8734e43ef3d994e8b7bec2893bbab5712cbd38662` | changed |
| ABI `abi-multisig-threshold-unknown-scriptinfo-tag` | `26441b4e1ec181b15efcb7fa9414cb1d5a4bfc0d6d749c680768159a9c52945e` | `df5a7061457c4d701447dd89d955d09d7336dfe2fbc156834f6e17dc3edc907f` | changed |
| ABI `abi-multisig-threshold-short-scriptinfo-fields` | `4df80eaf7da90163d36dd281c2eb05857d45647f136428a219b5c3eff79e1119` | `0b0c3fafccbd3edfae4363dd0d05413be7a5fcfd1bdddc3170292ebd36a02c93` | changed |
| ABI `abi-multisig-threshold-long-scriptinfo-fields` | `a3e1e3912cdfca8fffcb3bc89bdb4789a9924aea7dcd82506355782710edeb04` | `19c0a7f80487345d6c0424182a190b8f5ab8f1e14296b26b81f183193483f2ce` | changed |
| ABI `abi-multisig-threshold-malformed-outer-scriptcontext` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | unchanged |
| ABI `abi-multisig-threshold-malformed-consumed-txinfo-or-scriptinfo-field` | `d0f7c759627ecbe7a8fd11f78808e6d0000976ee124bfbf0a2db779bc3c55214` | `b61fd221cd7f7287e2ef6b0d7e2cae8469dea081e37140ce189d6319cd3767e3` | changed |
| ABI `abi-nft-mint-one-shot-wrong-known-purpose` | `4faeeadfa6a43bbadeeed80978fe0a3895b36521638c5871307ef7bd435d4c11` | `c347fa2c516658bd20a2497f657b5e0f0798f7696cba139ee7e925a8cafac385` | changed |
| ABI `abi-nft-mint-one-shot-unknown-scriptinfo-tag` | `a681a53b353c14248e3db30e51b3c9ebc762b0646a455128f57ebb3cbfeb80b0` | `f3ff1a59e9089882b41aa2752b935ba8255df84fd689f6b36abb3892cd08d2ad` | changed |
| ABI `abi-nft-mint-one-shot-short-scriptinfo-fields` | `2f326caebda44998697da30525f993051a043ee2ee96f89ef0989f65f1dcd51a` | `ffca44ea19332a0c66458269d2d72ac58cff4ae5153b4b296ae8b15748d4c730` | changed |
| ABI `abi-nft-mint-one-shot-long-scriptinfo-fields` | `193ebc8ec779312de249451fe1c40aab728d2170367c89ef718bb4c84ad49355` | `0aca7a97dae8072d1b416daa909c9f3aefa383d37294452b23412f314da82722` | changed |
| ABI `abi-nft-mint-one-shot-malformed-outer-scriptcontext` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | unchanged |
| ABI `abi-nft-mint-one-shot-malformed-consumed-txinfo-or-scriptinfo-field` | `94f4deac1df5f8fc2bc6bae016e7d4e24c2bf7809c5869d78a8a71c5d8fcc643` | `94f4deac1df5f8fc2bc6bae016e7d4e24c2bf7809c5869d78a8a71c5d8fcc643` | unchanged |
| ABI `abi-vault-claim-cancel-wrong-known-purpose` | `fd686ba818c9380d95627769e71367049b4f0d2ff0305a6801b0a2a7133ddd8e` | `fd686ba818c9380d95627769e71367049b4f0d2ff0305a6801b0a2a7133ddd8e` | unchanged |
| ABI `abi-vault-claim-cancel-unknown-scriptinfo-tag` | `5b100a1def93b0c17bcbcb0d86ec827e907b8eb49b0b708c976519ab6fc21986` | `5b100a1def93b0c17bcbcb0d86ec827e907b8eb49b0b708c976519ab6fc21986` | unchanged |
| ABI `abi-vault-claim-cancel-short-scriptinfo-fields` | `48c4bde3d7e50469ae7623a6e481f0fad32df0ce2a8d0cb0aea2def617148b71` | `48c4bde3d7e50469ae7623a6e481f0fad32df0ce2a8d0cb0aea2def617148b71` | unchanged |
| ABI `abi-vault-claim-cancel-long-scriptinfo-fields` | `cdba7f341b99e0baecfddd7f1023f0890edfe3e1c5b2da0a6b3c713704d68a18` | `cdba7f341b99e0baecfddd7f1023f0890edfe3e1c5b2da0a6b3c713704d68a18` | unchanged |
| ABI `abi-vault-claim-cancel-malformed-outer-scriptcontext` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | unchanged |
| ABI `abi-vault-claim-cancel-malformed-consumed-txinfo-or-scriptinfo-field` | `da8b6efce03962382fbd76d2a94f0fa5af63da77f5871095075a2d707e80f88d` | `da8b6efce03962382fbd76d2a94f0fa5af63da77f5871095075a2d707e80f88d` | unchanged |
| ABI `abi-htlc-hashlock-wrong-known-purpose` | `6a650be31431fa4e14b44b8536d745d6221a5294f5cfe9d000536f00de00c577` | `6a650be31431fa4e14b44b8536d745d6221a5294f5cfe9d000536f00de00c577` | unchanged |
| ABI `abi-htlc-hashlock-unknown-scriptinfo-tag` | `da9d4c0227403de741b13080a81e506f6b8e44c14924681b95a94afdf95fa4af` | `da9d4c0227403de741b13080a81e506f6b8e44c14924681b95a94afdf95fa4af` | unchanged |
| ABI `abi-htlc-hashlock-short-scriptinfo-fields` | `56aaffe13b72cff5fd1f7a2b71a8fd61f130b4641c9e28c42173d63b31a8c7f7` | `56aaffe13b72cff5fd1f7a2b71a8fd61f130b4641c9e28c42173d63b31a8c7f7` | unchanged |
| ABI `abi-htlc-hashlock-long-scriptinfo-fields` | `f192431a2c88cf552509fd88d3280c1e3436d9ccc0dd404cf122f799ad38fc0f` | `f192431a2c88cf552509fd88d3280c1e3436d9ccc0dd404cf122f799ad38fc0f` | unchanged |
| ABI `abi-htlc-hashlock-malformed-outer-scriptcontext` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | unchanged |
| ABI `abi-htlc-hashlock-malformed-consumed-txinfo-or-scriptinfo-field` | `9fff1af045114d860dfbbfe7b95efa144a8a0103b72eaaa7c84a3f2e7606747b` | `9fff1af045114d860dfbbfe7b95efa144a8a0103b72eaaa7c84a3f2e7606747b` | unchanged |
| ABI `abi-gift-simple-wrong-known-purpose` | `6a0f49d23aa4270cb1987a24fa963d559f9659299bf4464d587ea120e4d69c97` | `fd686ba818c9380d95627769e71367049b4f0d2ff0305a6801b0a2a7133ddd8e` | changed |
| ABI `abi-gift-simple-unknown-scriptinfo-tag` | `fcf95dd3dc4bb2f96e5ddc260d92fbd29da711b43b055b94f4795731a09bbf92` | `5b100a1def93b0c17bcbcb0d86ec827e907b8eb49b0b708c976519ab6fc21986` | changed |
| ABI `abi-gift-simple-short-scriptinfo-fields` | `ced68c8b55f42a4f54428264aa63c9e0a8caec636bc8de55a7e641030f0c6054` | `48c4bde3d7e50469ae7623a6e481f0fad32df0ce2a8d0cb0aea2def617148b71` | changed |
| ABI `abi-gift-simple-long-scriptinfo-fields` | `fbe2c8bf3ee9cef29feffc4bef0156698298069d1d908b9e2a2fc09aee710b54` | `a6b19f1396e7089275d500a056d1bc3bbd1373efa138233d7c8cd4535d54899d` | changed |
| ABI `abi-gift-simple-malformed-outer-scriptcontext` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` | unchanged |
| ABI `abi-gift-simple-malformed-consumed-txinfo-or-scriptinfo-field` | `886b21d3095a9989462f1bf94143c868160f8082b0f9690d2973f5d1ffc7641c` | `1735fa066c781511d5863ca5a717a3e649d8f8c09aa2c9e0298e7f84b70a40b6` | changed |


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

## Follow-up decision packet — 2026-09-01

**Status:** approved by the user on 2026-09-01.

The user approved the complete recommended response in the immediate decision
context: “You have all the approvals you need. Drive this to full completion!”
This records approval of exactly `CL-04`, `KD-06`, `AB-06`, `PC-03`,
`OX-B03-API`, `CL-H05-01`, and `CL-H12-01` under the scope limit at the end of
this packet. It is not approval for unrelated churn, PREP_CEK qualification,
or a push.

These seven deltas were discovered after the 2026-08-31 decision. The earlier
“Approve all!” covered every ID that existed in this packet at that time. It
did not pre-approve these later test or installed-API changes.

CardaLog H03 is not an eighth approval item. The user direction already
selects an additive external-bounds, generic finite checked-Horn retained
slice rather than an exact-template-only refusal. Its implementation remains
frozen with Wave 6 until the corrected D123/L4 boundary. Inline bound syntax
and any default-route replacement remain separate future approval gates.

### CL-04 — Canonical CardaLog diagnostic ownership and semantic mutant

**Recommendation:** Approve.

The canonical parser and checker now own the public narrowing route. Retaining
the old scanner codes or scanner-renumbered spans would require the forbidden
fallback route. The source compiler behavior is already green at
`201d4d2fa`; only the exact protected test oracle remains uncommitted.

| Protected assertion | Old expectation | New expectation | Reason and executable evidence |
|---|---|---|---|
| FC01 claim invalid source | `CLOG-LC2-E-PARSE`, `8:1-8:1` | Same code, `11:1-11:1` | The old scanner counted only nonblank/noncomment rows. Canonical Syntax reports the actual appended `@@@` position. |
| FC01 port invalid source | `CLOG-SC-NARROW`, `11:1-11:1` | `CLOG-LC2-E-PARSE`, `11:1-11:1` | The invalid token is a terminal canonical syntax error. Scanner ownership would require fallback. |
| FC01 refund invalid source | `CLOG-LC2-E-PARSE`, `7:1-7:1` | Same code, `10:1-10:1` | Replaces scanner row numbering with the true source position. |
| FC02 hello-owner invalid source | `CLOG-RESIDUAL-SC`, `5:1-5:1` | `CLOG-LC2-E-PARSE`, `11:1-11:1` | The current frozen source is a typed declarative program; Syntax owns the appended invalid token. |
| FC07 gift-simple invalid source | `CLOG-LC2-E-PARSE`, `11:1-11:1` | Same code, `10:1-10:1` | The current frozen source has eight lines. The canonical parser reports the true inserted-token position. |
| Public semantic mutant | Replace absent `Lower >= 1000` with `Lower >= 1001`. | Require one exact `From >= Deadline`, replace it with `From >= 0`, and make the now-unused datum slot `_`. | The old mutation was vacuous. With deadline 1000 and validity lower 999, the original rejects and the mutant accepts; pretty UPLC and fingerprint differ. |
| H11 legacy relation | `CLOG-LC2-E-PARSE`; no exact span. | Checked undeclared-relation `CLOG-E2001`, `2:1-2:13`. | `tx_signed_by(cust).` is valid canonical syntax. Checked semantics, not a scanner parse error, owns the undeclared relation. |
| Assertion support | No diagnostic printers or runtime witness libraries. | Add printers and the backend/kernel test libraries. | Improves failure output and runs the opposite-verdict witness; it changes no expected product behavior. |

Focused invalid-route, semantic-mutant, and H11 tests pass. Full
`make test-cardalog` passes, including installed clients 2/2, public profile
10/10, H11 60/60, and examples. The installed inferred interface digest stays
`b37d938cc41caf0ec241b9849ee12bdd`; no `.mli`, public type, or variant changes.

### KD-06 — Replace the stale Karda FC01 public mutation

**Recommendation:** Approve.

| Old expectation | New expectation | Reason and executable evidence |
|---|---|---|
| Replace `["ben"]` with `["cust"]` in the canonical FC01 claim source. Both strings occur zero times, so the public-profile gate stops before compilation. | Require one exact ``unlocked: tx`validity`from >= datum`deadline`` and replace it with ``unlocked: tx`validity`from >= 0``. | The canonical source now binds the beneficiary through the datum rather than a literal list. Both sources compile through the installed five-output public profile. Pretty UPLC differs and the fingerprint changes `44ca78bfd268c821ccefc94bb54d33a2` to `7bef4f938c98bfefce0b12ff36f5f3e6`. With signer `ben`, validity lower 1000, and datum deadline 5000, the original rejects and the mutant accepts. |

The old target/replacement counts are 0/0. The new target/replacement counts
are 1/0. The compile and runtime proofs both passed under bounded 600-second
Nix commands. This repairs a pre-existing test failure; it is not part of the
Karda FC07 implementation candidate.

### AB-06 — AdaBasic pre-v1 typed-core installed API expansion

**Recommendation:** Approve the clean pre-v1 break.

The canonical D1/D2/D3 sources require the checked core to retain typed
constants and transaction predicates. The final public type additions are:

- `Syntax_ast.declaration`: `Typed_const`;
- `Basic_core.typ`: `TxId`;
- `Basic_core.expr_node`: `Bytes_literal`,
  `Transaction_redeemer_message`, `Transaction_authority_spent`, and
  `Transaction_mints_exactly_one`;
- `Basic_eval.value`: `TxId`.

| Installed interface | Old digest on `master` | Final digest |
|---|---|---|
| `syntax_ast.mli` | `6f0b655a97fcea8ab71b4a320c7d8033` | `2680ad4b711bc8ac20bbaff3acdb6174` |
| `basic_core.mli` | `421bc57fdb33ef6666d0f0fcda36ab8b` | `5aa61a9f11ace1fef62a842bd1a435e8` |
| `basic_eval.mli` | `b8305c67afb0f65ae62dd89e3c65cdca` | `9d4a4d5a0b01f3f06822e1b0c4c94c4f` |

An old exhaustive matcher is intentionally not source-compatible under
`-warn-error +8`. The project is not public and these installed AST/core types
have no versioned v1 stability promise. Approval chooses truthful first-class
typed IR over a private duplicate representation. If rejected, the candidate
needs a separate versioned/private-core redesign before integration.

The candidate passes D1/D2/D3 8/8, typed constants 9/9, L4 28/28, main
270/270, examples, native 4/4, all installed source profiles, and `@install`.
Its only full-lane failure is the intentionally unchanged exact API digest
gate described here.

### PC-03 — PasCard declared-record operand installed API expansion

**Recommendation:** Approve the clean pre-v1 break.

The source lowerer must retain the complete declared datum schema rather than
only the selected field index. The candidate adds:

- `Lower.bound_operand.Op_datum_record` with field, index, declared record
  shape, and optional subrange;
- `Lower.datum_record_shape` with record name, constructor tag, and exact
  field count.

| Installed interface | Old CMI digest | Candidate CMI digest |
|---|---|---|
| `Cabol_pascard__Lower` | `136e7aecfad7ab5d09f8a29bb0a1ebc9` | `4623b72581542caf1f08c2fc9bd53622` |
| `Cabol_pascard__Pascard` | `071b9dffd28a61dd64a7f91d30cc9e8f` | `1c1f936e82533f0ff00ea5acad305359` |

An old exhaustive `bound_operand` matcher becomes non-exhaustive under
`-warn-error +8`. Approval makes the public lower plan truthfully represent
the source-declared Data schema before v1. If rejected, a substantial private
enriched-plan channel must be designed and reviewed instead.

One public FC07 artifact now accepts only `Constr 0` with exactly one field;
wrong tag, zero/extra fields, exact FC01/FC05 datum shapes, absent datum, wrong
purpose, and MAX8+1 reject. Full PasCard, seven examples, native 4/4, installed
clients, all four installed profiles, `@install`, clean archive, ACL, and
`git diff --check` pass.

### OX-B03-API — Narrow the installed Blaster generator facade

**Status:** approved by the user on 2026-09-01. The approval does not implement
the interface, qualify PREP_CEK, or close OX-B03.

**Recommendation:** Approve the exact pre-v1 narrowing below. Keep the
separate PREP_CEK proof-qualification decision pending.

#### Old installed API

At controller base `9b5ecf7cd38f5a9af584f851b0bd7dd0c2b64f2d`,
`src/blaster_gen.ml` is a three-line unsealed compatibility facade:

```ocaml
(** Public compatibility facade for Blaster project generation. *)
include Blaster_scaffold_internal
```

There is no `src/blaster_gen.mli`. The Nix-built installed CMI
`Cabol_blaster__Blaster_gen` has interface digest
`d025fe65d996b0df544c4a8fdb7703b2` and file SHA-256
`dc0b5da5abef35d332ae6bea23e02ec978dab266e0a1a4c132a6b957ebeb35d3`.
The complete inferred text has SHA-256
`f201227f733db281309e82ac2e6abc37f9feaa0db65543e52b4caa11d7c829df`.
It exports 462 top-level items: six concrete types and 456 values.

The six current type exports are:

```ocaml
type proof_preparation_profile =
  Cabol_blaster.Blaster_model_internal.proof_preparation_profile = {
  recursive_uplc : bool;
  recursive_list_walker : bool;
  uplc_text_bytes : int;
  uplc_text_lines : int;
  uplc_builtin_count : int;
}
type selected_binding_kind =
  Cabol_blaster.Blaster_model_internal.selected_binding_kind =
    SelectedUtxoRef
  | SelectedReferenceInput
  | SelectedScriptHash
  | SelectedKeyHash
  | SelectedByteConstant of Cabol_common.Ast.select_bytes_kind
  | SelectedData
  | SelectedAddress of Cabol_common.Ast.select_address_kind
type lean_field_kind =
  Cabol_blaster.Blaster_theorem_model_internal.lean_field_kind =
    LeanBytes
  | LeanInteger
  | LeanTxOutRef
type theorem_field_source =
  Cabol_blaster.Blaster_theorem_model_internal.theorem_field_source =
    SourceDatum
  | SourceRedeemer
  | SourceReferenceInput of string
  | SourceCurrentCertificate
  | SourceCurrentProposalAction
  | SourceCurrentProposal
  | SourceCurrentStakeCredential
  | SourceCurrentVoter
type theorem_field =
  Cabol_blaster.Blaster_theorem_model_internal.theorem_field = {
  theorem_field_name : string;
  theorem_field_qualifiers : string list;
  theorem_field_source : theorem_field_source;
  theorem_field_path : int list;
  theorem_field_kind : lean_field_kind option;
}
type top_level_data_record_source =
  Cabol_blaster.Blaster_theorem_model_internal.top_level_data_record_source =
    TopLevelDatum
  | TopLevelRedeemer
  | TopLevelReferenceInput of string
  | TopLevelCurrentCertificate
  | TopLevelCurrentProposalAction
  | TopLevelCurrentProposal
  | TopLevelCurrentStakeCredential
  | TopLevelCurrentVoter
```

The 456 current value exports, in inferred-interface order, are:

```text
ensure_dir write_text_file write_binary_file sanitize_lean_name lower_lean_name lean_string
json_string hex_char_value hex_byte_values lean_byte_string_literal lean_bytes_from_hex lean_selected_byte_constant
show_script_purpose theorem_effective_purpose current_policy_id_operand show_source_location loc_filename program_source_filename
with_source_location validate_theorem_purposes lean_input_constructor show_operand operand_sort_key unique_operands
operand_function_depth dependency_order_operands show_theorem_comparison_op show_count_expectation show_predicate show_conclusion
conclusion_direction conclusion_predicates source_location_json source_file_json predicate_required_purpose validate_theorem_predicate_purposes
validate_theorem_names validate_theorems split_once string_has_prefix string_has_suffix string_contains
lean_identifier_char string_contains_lean_identifier count_substring count_lines entry_paragraph_is_unconditional_accept txinfo_occurs_bound
signatories_occurs_bound inputs_occurs_bound reference_inputs_occurs_bound outputs_occurs_bound linkage_occurs_bound_by_name output_value_map_bounds
input_value_map_bounds mint_value_map_bounds nonrecursive_proof_preparation_profile proof_preparation_profile_of_uplc_text same_identifier assoc_identifier
selected_utxo_refs find_selected_utxo selected_script_hashes find_selected_script_hash selected_key_hashes find_selected_key_hash
selected_byte_constants find_selected_byte_constant selected_data_constants find_selected_data_constant selected_address_constants find_selected_address_constant
selected_reference_inputs find_selected_reference_input show_select_bytes_kind show_select_address_kind selected_binding_declarations validate_unique_selected_bindings
selected_binding_lean_names validate_unique_selected_binding_lean_names show_selected_binding_kind selected_binding_kind selected_binding_kind_of_operand lean_utxo_ref_literal
placeholder_integer_name placeholder_pubkey_name placeholder_bytes_name placeholder_token_name_name placeholder_data_name placeholder_script_hash_name
placeholder_datum_hash_name placeholder_utxo_name placeholder_integer_operand_name placeholder_pubkey_operand_name placeholder_bytes_operand_name placeholder_token_name_operand_name
placeholder_data_operand_name placeholder_script_hash_operand_name placeholder_datum_hash_operand_name placeholder_utxo_operand_name lean_hash_function_name is_serialise_data_function_name
is_append_bytestring_function_name is_slice_bytestring_function_name is_cons_bytestring_function_name is_length_bytestring_function_name is_index_bytestring_function_name is_tx_valid_from_function_name
is_tx_valid_to_function_name lean_binary_integer_function_name binary_integer_function_returns_except is_i_data_function_name is_b_data_function_name is_list_data_function_name
is_constr_data_function_name is_head_list_function_name is_tail_list_function_name is_null_list_function_name is_un_i_data_function_name is_un_b_data_function_name
is_value_of_mint_asset_function_name is_value_of_output_asset_function_name is_value_of_input_asset_function_name is_indexed_value_asset_function_name indexed_value_asset_label is_value_spent_of_asset_function_name
is_value_paid_to_pubkey_function_name is_count_signatures_in_function_name count_signature_pairs_of_args is_value_asset_function_name is_sum_input_value_at_script_function_name is_sum_output_value_at_script_function_name
is_sum_value_at_script_function_name is_sum_output_value_at_address_function_name is_sum_input_value_at_address_function_name is_count_tx_inputs_at_script_function_name is_count_tx_outputs_at_script_function_name is_count_tx_at_script_function_name
is_count_tx_outputs_at_address_lovelace_at_least_function_name is_count_tx_inputs_at_address_lovelace_at_least_function_name is_bytestring_to_integer_function_name is_integer_to_bytestring_function_name is_replicate_byte_function_name lean_binary_bitwise_bytestring_function_name
is_complement_bytestring_function_name lean_integer_shift_bytestring_function_name is_write_bit_bytestring_function_name is_test_bit_bytestring_function_name lean_bool_bytestring_function_name lean_bool_integer_function_name
lean_bool_data_function_name lean_signature_bool_function_name is_bls_g1_uncompress_function_name is_bls_g1_compress_function_name is_bls_g1_hash_to_group_function_name is_bls_g1_add_function_name
is_bls_g1_neg_function_name is_bls_g1_scalar_mul_function_name is_bls_g1_equal_function_name is_bls_g2_uncompress_function_name is_bls_g2_compress_function_name is_bls_g2_hash_to_group_function_name
is_bls_g2_add_function_name is_bls_g2_neg_function_name is_bls_g2_scalar_mul_function_name is_bls_g2_equal_function_name is_bls_miller_loop_function_name is_bls_mul_ml_result_function_name
is_bls_final_verify_function_name is_bls_bool_function_name is_data_constr_tag_function_name is_data_constr_field_data_function_name is_data_constr_field_int_function_name is_data_constr_field_bytes_function_name
show_blaster_parameter_kind lean_type_of_blaster_parameter_kind external_parameter_placeholder_name blaster_theorem_parameters external_parameter_kind_of_operand external_parameter_kind_of_theorem
fail_external_parameter_type lean_integer_operand lean_bytes_operand lean_raw_bytes_operand lean_token_name_operand is_empty_literal_operand
lean_data_operand lean_contextual_function_body lean_data_constr_field_data_expr lean_data_constr_field_bytes_expr lean_bls_bind2 lean_byte_function_expr
lean_bls_g1_except_expr lean_bls_g2_except_expr lean_bls_ml_except_expr lean_bls_bool_except_expr lean_bool_function_prop_expr lean_selected_address_data
selected_utxo_operand_name selected_script_hash_operand_name selected_key_hash_operand_name selected_byte_constant_operand_name selected_asset_name_operand_name selected_datum_hash_operand_name
lean_pubkey_operand lean_script_hash_operand lean_datum_hash_operand lean_utxo_operand lean_integer_function_expr is_byte_theorem_operand_function_name
is_integer_theorem_operand_function_name is_contextual_integer_function_name is_late_integer_operand is_integer_dependent_byte_operand is_integer_dependent_operand lean_data_function_expr
integer_placeholders_of_operand count_expectation_operand integer_placeholders_of_count_expectation bytes_placeholders_of_operand pubkey_placeholders_of_operand token_name_placeholders_of_operand
data_placeholders_of_operand bls_g1_placeholders_of_operand bls_g2_placeholders_of_operand bls_ml_placeholders_of_operand bls_bool_placeholders_of_function script_hash_placeholders_of_operand
datum_hash_placeholders_of_operand show_lean_field_kind show_optional_lean_field_kind fail_theorem_field_type fail_unsupported_theorem_operand fail_selected_binding_type
usage_field_kind picture_field_kind data_description_field_kind data_children child_kind_at tx_out_ref_group_kind
fields_of_descriptions fields_at_path find_group_in_entries find_group_in_records find_record_by_suffix find_record_by_names
fields_from_record datum_record_fields redeemer_record_fields selected_reference_input_record_fields top_level_data_record_for_operand current_certificate_record_fields
current_proposal_record_fields current_stake_credential_record_fields current_voter_record_fields theorem_fields theorem_field normalize_name
qualifier_chain_matches qualified_theorem_field theorem_field_for_operand lean_nat_list lean_path_accessor lean_data_path_accessor
int_list_is_prefix theorem_leaf_fields_for_source validate_datum_replacements replacement_for_field lean_data_expr_for_theorem_field lean_datum_from_expr
datum_replacement_operands unique placeholders_for_predicate function_argument_placeholders function_argument_token_name_placeholders safe_bytes_placeholders_of_function_argument
value_asset_function_bytes_placeholders function_argument_pubkey_placeholders function_argument_script_hash_placeholders add_function_argument_placeholders placeholders_for_theorem datum_hash_placeholders_for_predicate
datum_hash_placeholders_for_theorem address_operands_for_predicate address_operands_for_theorem referenced_fields_for_operand datum_from_source_fields referenced_fields_for_predicate
referenced_fields_for_theorem referenced_selected_reference_input_field_names_for_theorem referenced_selected_reference_input_data_names_for_theorem referenced_selected_reference_input_names_for_theorem referenced_selected_reference_input_names placeholders_for_reference_input_filters
selected_reference_input_filter_placeholders_for_names selected_reference_input_filter_placeholders lean_script_hash_target lean_selected_reference_input_filter_expr lean_selected_reference_input_declaration selected_reference_input_decls
placeholders_for_program datum_hash_placeholders_for_program fail_theorem_operand_validation validate_external_parameter_for_theorem validate_field_kind_for_theorem validate_selected_kind_for_theorem
validate_theorem_field_for_operand validate_unsupported_operand_for_theorem validate_data_like_function_argument validate_bls_g1_operand_with validate_bls_g2_operand_with validate_hash_function_operand
validate_bytes_operand validate_integer_operand validate_raw_data_operand validate_pubkey_operand validate_bls_g1_operand validate_bls_g2_operand
validate_bls_ml_operand validate_bls_bool_function_operand validate_bool_function_operand validate_token_name_operand validate_script_hash_operand validate_datum_hash_operand
validate_data_operand validate_address_operand validate_utxo_operand validate_no_selected_reference_filter_cycle validate_selected_reference_input_filter_operands validate_datum_from_replacements
validate_bool_function_predicates selected_binding_for_lean_name theorem_field_operand theorem_field_lean_names_for_operand theorem_field_lean_names theorem_field_qualified_lean_names
theorem_field_for_lean_name validate_placeholder_lean_name_collisions validate_external_parameter_declarations validate_theorem_generation_operands validate_theorem_generation unique_blaster_theorem_parameters
external_parameter_decl external_parameter_decls spec_source lean_integer_equals lean_bounded_data_count_expr lean_bounded_data_sum_expr
lean_bounded_data_value_asset_quantity_expr lean_bounded_data_txout_address_asset_quantity_expr lean_bounded_txout_address_asset_quantity_expr lean_bounded_data_txout_script_hash_asset_quantity_expr lean_bounded_txout_script_hash_asset_quantity_expr lean_bounded_data_txin_script_hash_asset_quantity_expr
lean_bounded_txin_script_hash_asset_quantity_expr lean_native_asset_quantity_in_value_expr lean_bool_prop lean_not_bool_prop lean_prop_and lean_prop_or
lean_bounded_data_exact_count_prop lean_bounded_data_at_least_count_prop lean_bounded_data_exact_count lean_integer_at_least lean_count_expectation lean_bounded_data_count_expectation
lean_integer_comparison predicate_expr conclusion_expr theorem_purpose purpose_context_expr purpose_shape_guards
transparent_singleton_spending_input_guard predicate_needs_bounded_spending_input_context theorem_needs_bounded_spending_input_context transparent_bounded_spending_input_guard theorem_references_spending_datum transparent_singleton_spending_datum_guard
transparent_bounded_spending_datum_guard transparent_singleton_txout_value_validity_guards theorem_list_length_at_most_guard theorem_context_bound_guards theorem_field_guard_expr proper_prefixes
theorem_constructor_guard_expr theorem_constructor_guard_exprs theorem_linkage_root_guard_exprs valid_context_guards valid_context_hypothesis_lines hypothesis_lines
prop_conjunction diagnostic_theorem_name contains_substring diagnostic_definition_body conjunction_projection projection_theorem_params
source_hypotheses_call_for source_hypotheses_call hypotheses_call source_hypotheses_exprs source_hypotheses_exprs_for indexed_input_predicate_index
indexed_output_predicate_index max_indexed_output_index theorem_prefers_opaque_output_tail max_indexed_input_index input_datum_record_name input_out_ref_record_name
output_datum_record_name indexed_input_datum_field_source_facts indexed_output_datum_field_source_facts indexed_output_source_fact_projection_blocks indexed_projection_lemma diagnostic_hypothesis_projection_defs
theorem_projection_args theorem_have_line theorem_hypothesis_is_integer_equals theorem_source_fact_name theorem_can_clear_projection_facts theorem_can_clear_valid_context_facts
theorem_should_preserve_valid_context_fact theorem_projection_fact_lines theorem_minting_script_info_split_lines theorem_structural_split_lines diagnostic_theorem_defs theorem_source
lean_toolchain plutus_core_blaster_rev cardano_ledger_api_blaster_rev lean_blaster_rev lakefile root_source
prepared_source_with_prep_fuel_with_profile prepared_source_with_prep_fuel prepared_source strip_binder_types prepared_composed_source obligations_source_with_prep_fuel
obligations_source lean_source_with_prep_fuel lean_source optimize_command_source optimize_source_with_prep_fuel optimize_source
diagnostics_source_with_prep_fuel diagnostics_source manifest_json_with_prep_fuel_with_profile manifest_json_with_prep_fuel manifest_json readme_source_with_prep_fuel_with_profile
readme_source_with_prep_fuel readme_source hex_of_bytes single_cbor_wrap_hex generate_with_prep_fuel generate
```

This old surface lets an installed client call internal helpers such as
`lean_integer_equals`. It also lets the client construct, inspect, and
exhaustively destructure `proof_preparation_profile`.

#### Proposed installed API

Add one explicit `src/blaster_gen.mli` with exactly one abstract type and the
following 20 values. There are 18 callable functions and two string constants
(`lakefile` and `root_source`). Preserve the inferred polymorphism of ignored
arguments; narrowing those arguments would be an additional break.

```ocaml
type proof_preparation_profile

val proof_preparation_profile_of_uplc_text :
  string -> proof_preparation_profile

val spec_source : program:Cabol_common.Ast.program -> string
val lakefile : string
val root_source : string

val prepared_source_with_prep_fuel_with_profile :
  proof_profile:proof_preparation_profile ->
  prep_fuel:int ->
  program:Cabol_common.Ast.program -> artifact_hex:string -> string

val prepared_source_with_prep_fuel :
  prep_fuel:int ->
  program:Cabol_common.Ast.program -> artifact_hex:string -> string

val prepared_source :
  program:Cabol_common.Ast.program -> artifact_hex:string -> string

val prepared_composed_source :
  ?composed_name:string ->
  program:Cabol_common.Ast.program ->
  deep_binders:string ->
  pin_ctx_app:string -> prep_fuel:int -> unit -> string

val obligations_source_with_prep_fuel :
  prep_fuel:'a ->
  program:Cabol_common.Ast.program -> artifact_hex:'b -> string

val obligations_source :
  program:Cabol_common.Ast.program -> artifact_hex:'a -> string

val lean_source_with_prep_fuel :
  prep_fuel:'a ->
  solver_timeout:int ->
  program:Cabol_common.Ast.program -> artifact_hex:'b -> string

val lean_source :
  program:Cabol_common.Ast.program -> artifact_hex:'a -> string

val optimize_source_with_prep_fuel :
  prep_fuel:'a ->
  program:Cabol_common.Ast.program -> artifact_hex:'b -> string

val diagnostics_source_with_prep_fuel :
  prep_fuel:'a ->
  program:Cabol_common.Ast.program -> artifact_hex:'b -> string

val manifest_json_with_prep_fuel_with_profile :
  proof_profile:proof_preparation_profile ->
  prep_fuel:int ->
  solver_timeout:int ->
  program:Cabol_common.Ast.program ->
  uplc_file:string -> flat_file:string -> cbor_file:string -> string

val manifest_json_with_prep_fuel :
  prep_fuel:int ->
  solver_timeout:int ->
  program:Cabol_common.Ast.program ->
  uplc_file:string -> flat_file:string -> cbor_file:string -> string

val manifest_json :
  program:Cabol_common.Ast.program ->
  uplc_file:string -> flat_file:string -> cbor_file:string -> string

val readme_source_with_prep_fuel_with_profile :
  proof_profile:proof_preparation_profile ->
  prep_fuel:int ->
  solver_timeout:int ->
  program:Cabol_common.Ast.program ->
  uplc_file:string -> flat_file:string -> cbor_file:string -> string

val readme_source :
  program:Cabol_common.Ast.program ->
  uplc_file:string -> flat_file:string -> cbor_file:string -> string

val generate_with_prep_fuel :
  prep_fuel:int ->
  solver_timeout:int ->
  program:Cabol_common.Ast.program ->
  uplc_text:string -> flat_bytes:bytes -> output_dir:string -> unit
```

The new surface hides 436 values and five types. It also makes
`proof_preparation_profile` abstract, so its five record fields stop being
part of the installed contract. It does not change generator behavior or
generated project bytes.

#### Tracked callers and compatibility

An exact tracked-tree search finds only two direct consumers and exactly the
20 names retained above:

| Consumer | Retained names used |
|---|---|
| `src/cabol.ml` | `generate_with_prep_fuel` |
| `test/test_blaster_theorem.ml` | `diagnostics_source_with_prep_fuel`, `lakefile`, `lean_source`, `lean_source_with_prep_fuel`, `manifest_json`, `manifest_json_with_prep_fuel`, `manifest_json_with_prep_fuel_with_profile`, `obligations_source`, `obligations_source_with_prep_fuel`, `optimize_source_with_prep_fuel`, `prepared_composed_source`, `prepared_source`, `prepared_source_with_prep_fuel`, `prepared_source_with_prep_fuel_with_profile`, `proof_preparation_profile_of_uplc_text`, `readme_source`, `readme_source_with_prep_fuel_with_profile`, `root_source`, `spec_source` |

No tracked caller accesses a proof-profile field. A set comparison between
the proposed 20 `val` names and all tracked
`Cabol_blaster.Blaster_gen.<name>` references is empty. Therefore the current
repository is source-compatible with this exact interface.

The change is still a public source and binary compatibility break for an
unknown external installed client that uses any hidden helper, any of the five
removed types, or the concrete proof-profile record. Existing compiled OCaml
clients must rebuild after the CMI changes even if they use only retained
names.

#### Executable evidence

All commands ran in Nix in the isolated worktree at the exact base above.

- `timeout 1200 nix develop -c dune build @install` — exit 0.
- `ocamlobjinfo _build/install/default/lib/cabol/blaster/cabol_blaster__Blaster_gen.cmi`
  — unit `Cabol_blaster__Blaster_gen`, interface digest
  `d025fe65d996b0df544c4a8fdb7703b2`.
- `ocamlc ... -i` over `include Cabol_blaster.Blaster_gen`, followed by a
  top-level declaration count — `items=462 types=6 values=456`; the complete
  inferred text has the SHA-256 recorded above.
- `git grep -h -o 'Cabol_blaster\.Blaster_gen\.[a-zA-Z0-9_]*' -- src test`
  with `sort -u` — 20 names. `git grep -l` returns only `src/cabol.ml` and
  `test/test_blaster_theorem.ml`.
- A temporary proposed module was sealed by the exact interface above —
  `PROPOSED_SEAL_COMPILE=PASS`.
- A temporary client that references all 20 retained values compiled against
  that sealed module — `PRESERVED_20_CLIENT_COMPILE=PASS`.
- The same temporary old-surface client compiled against the current
  installed CMI while calling `lean_integer_equals` and exhaustively matching
  all five proof-profile fields — `OLD_SURFACE_COMPILE=PASS`.
- Against the sealed proposed interface, the hidden-helper probe fails with
  exit 2 and `Unbound value "Ox_b03_proposed_api.lean_integer_equals"`.
- Against the sealed proposed interface, the exhaustive-profile probe fails
  with exit 2 and `Unbound record field "recursive_uplc"`.

The temporary proposal text used by these probes is 83 lines, contains
exactly 20 `val` declarations, and has SHA-256
`4be5d40b658b9404e793eebfe0b3c34ca4ac04d643a7bb2a9120ab88f2ffb6d3`.
No production or test file was changed for this decision packet.

#### Decision, fallback, and rollback

Approve because CABOL is pre-v1, every tracked caller is preserved, and the
current inferred surface exposes hundreds of split-module implementation
details by accident. Approval authorizes only adding the exact `.mli` above,
then rebuilding and rerunning the focused generator, byte-identity, installed
client, `@install`, and bounded Blaster gates. It does not approve PREP_CEK as
a product proof route and does not by itself close OX-B03.

If source compatibility with unknown external users is required, reject or
defer this row and keep the current unsealed facade through a versioned
release boundary. The more costly fallback is a deprecation `.mli` that lists
all 462 current items before a later removal. If an implemented narrowing
must be rolled back, remove the new `.mli`, rebuild the install, and rerun the
same gates; this restores the inferred source surface, but external compiled
clients still need a rebuild.

The precise approval phrase is:

```text
Approve OX-B03-API exactly as specified; keep PREP_CEK qualification pending.
```

### CL-H05-01 — CardaLog Horn operators and typed atomic unification

**Recommendation:** Approve.

The installed CardaLog representation currently exposes only these arithmetic
comparison constructors:

```ocaml
type comparison_operator =
  | Greater_equal
  | Less_equal
```

The ancestor-shaped vocabulary needs unification and arithmetic comparison to
remain distinct. Preserve the existing two constructors, retain `<=` as an
exact deprecated compatibility spelling, and expand the installed surface to:

```ocaml
type comparison_operator =
  | Greater_equal
  | Less_equal
  | Arithmetic_equal
  | Arithmetic_not_equal
  | Less_than
  | Greater_than
  | Less_equal_ancestor

type unification_operator =
  | Unify
  | Not_unifiable

type unification = {
  left : term located;
  operator : unification_operator located;
  right : term located;
}
```

Add a separate unification goal and marker to `Syntax.goal`, `Checked.goal`,
`Planner.scheduled_goal`, planner schedule evidence, and reference execution
evidence. The affected installed interfaces are `Syntax`, `Checked`,
`Planner`, inferred `Planner_schedule`, `Reference_types`, and
`Reference_executor`. Existing constructors remain, but external exhaustive
matches can require updates.

The exact source vocabulary is typed atomic unification `=`, ground atomic
disequality `\=`, and integer arithmetic comparisons `=:=`, `=\=`, `<`, `>`,
`=<`, and `>=`. Existing `<=` remains accepted and prints exactly as `<=`.
Canonical `=<` prints exactly as `=<`. Reject `<>`, `==`, `!=`, `/=`, `=>`,
and word aliases.

The precise approval phrase is:

> **CL-H05-01 — Approve.** Expand the installed CardaLog typed Horn
> AST/checked/planner/reference API with typed atomic unification `=`, ground
> atomic disequality `\=`, and canonical integer comparisons `=:=`, `=\=`,
> `<`, `>`, `=<`, `>=`. Preserve existing `<=` acceptance and exact formatting
> as a deprecated compatibility alias. Reject `<>` and other aliases. Existing
> constructors remain, but exhaustive installed-client matches may require
> updates.

Approval permits H05 after the Wave 6 freeze lifts. H05 must land before H03
so the first generic retained slice consumes one checked/planner operator
representation.

### CL-H12-01 — Canonical CardaLog Value walk and bounded exported ABI

**Recommendation:** Approve.

`Cabol_cardalog.Relcore` currently exports these inferred outputs-sum
signatures without an output bound:

```ocaml
val compile_residual_sc_outputs_sum :
  ?config:Backend_config.t ->
  name:string -> threshold:int -> unit -> Compile.compile_outcome

val eval_residual_sc_outputs_sum :
  ?config:Backend_config.t ->
  name:string -> threshold:int ->
  Sc_fixture.t -> output_lovelaces:int list ->
  Compile.compile_outcome * Eval_reference.t
```

Preserve OCaml call syntax by adding one optional argument to each exact
signature:

```ocaml
val compile_residual_sc_outputs_sum :
  ?config:Backend_config.t ->
  ?max_outputs:int ->
  name:string -> threshold:int -> unit -> Compile.compile_outcome

val eval_residual_sc_outputs_sum :
  ?config:Backend_config.t ->
  ?max_outputs:int ->
  name:string -> threshold:int ->
  Sc_fixture.t -> output_lovelaces:int list ->
  Compile.compile_outcome * Eval_reference.t
```

`max_outputs = None` returns `CLOG-E2830` with no artifact. A negative value
returns `CLOG-E2831` with no artifact. No unbounded wrapper remains. The
compiled path enforces exact ScriptContext/TxInfo/TxOut shapes, real Spending,
and a full output-list preflight before any sufficient-prefix success. It
accepts only canonical `Map CurrencySymbol (Map TokenName Integer)` Value.
Empty symbol/name selects ADA. Duplicate outputs and matching ADA entries
retain Bag/list sum semantics.

This intentionally removes the former teaching `Constr` Value acceptance and
unbounded artifact production. It is a canonical V3/ABI repair, not Wave 6
language expansion. After approval, it must precede the corrected D123 retry.
The `N`/`N+1`, sufficient-prefix-plus-over-bound-tail, and all five
non-Spending mutants are required gates.

The precise approval phrase is:

> **CL-H12-01 — Approve.** Correct the exported
> `Cabol_cardalog.Relcore` outputs-sum path to accept only canonical Plutus V3
> nested-Map Value, enforce exact ScriptContext/TxInfo/TxOut shape, enforce
> Spending at runtime, and require an explicit `max_outputs`. Preserve source
> compatibility by adding optional `?max_outputs`, but produce no artifact
> when it is omitted. Former teaching-Value acceptance and unbounded behavior
> are intentionally removed. Duplicate outputs and matching ADA entries retain
> bag/list sum semantics.

## Follow-up approval response

The recommended response is:

```text
Approve CL-04, KD-06, AB-06, PC-03, OX-B03-API, CL-H05-01, and CL-H12-01.
```

Approval permits only the exact protected assertions and installed type
additions above. It does not approve unrelated golden churn, a fallback route,
other API removals, PREP_CEK qualification, or later Wave 6 expansion. H12 is
the approved pre-D123 canonical/ABI repair; it does not lift that freeze.


## Direct Astra frontend implementation — approved provider exception

The supervisor approved direct lane implementation under the user delegation
quoted above. The later direct user override changes the provider to
`gpt-6-astra` only. Existing lane tasks may resume as Astra agents in their
isolated task worktrees, after preserving any previous edits and stopping
other writers. This supersedes `CLAUDE.md`'s GLM provider rule after repeated
bounded GLM failures. It preserves all frontend ACLs, required tests,
independent reviews and controller-owned integration. It does not authorize
frontend implementation in the controller cwd, protected test changes beyond
approved IDs, a push, or Wave 6 expansion. Failed GLM partials must be preserved
and reviewed before use. Do not request this provider approval again.

## RP-01 — Bind the accepted process directory and relative output leaf

**Prepared:** 2026-09-08. **Decision:** approved by the supervisor under the
user's explicit delegation above. Preserve `Invocation.cwd : string option`
for no-output routes; the older architecture note's plain-string signature
is superseded. Required tests and independent candidate review remain gates.

The recovered exact-candidate D123 run attempted every route twice (40 routes,
80 cases and 568 vectors per generation); R5 rejected all 40 artifact pairs.
The focused Karda FC00 probe at serial/serial, serial/eight-worker and
eight-worker/eight-worker settings identifies differing source-map `file`
bytes containing D1's fresh private root nonce. The source, pretty UPLC,
compact UPLC and fingerprint match. R5 is correctly rejecting those different
maps. See the preserved [architecture proposal](D123-MAP-PATH-ARCHITECTURE-2026-09-08.md)
and `/private/tmp/cabol-completion-20260908/d123-r2-diff-probe.log`.

The proposed production change keeps D1's random exclusive directories and
absolute owned output facts. R1 seals a relative output leaf together with
its absolute process directory; D2 executes that exact accepted invocation.

| Field | Current | Proposed |
|---|---|---|
| Process cwd | Captured caller directory for every entry | That entry's reserved private directory |
| Accepted output argv | `/.../cabol-family-<nonce>/r000-positive/out.uplc` | `out.uplc` |
| Owned output fact | Absolute private path | Same absolute private path |
| Generated map `file` | Includes random physical path | Exact supplied `out.uplc` token |
| R5 comparison | Exact artifact bytes except generation | Unchanged |

The installed R1 private-output constructor gains required `route_cwd` and
`argv_token` labels alongside `absolute_path`; all three are checked together.
The leaf must equal the accepted slot's output leaf, with no path components,
traversal, control bytes or mismatched parent. R1 retains an accepted cwd and
rejects mixed output directories. D1's entry exposes that accepted cwd; D2
uses it without modifying the accepted argv beyond D1's existing executable
resolution. Source and input argv remain canonical absolute paths.

One detail added to the architecture proposal is explicit handling of profiles
without private outputs: `Invocation.cwd` is `string option`; absence retains
the captured caller cwd, while `Entry.cwd` resolves to one absolute directory.
A mixed absolute-only/relative-output invocation is rejected. This preserves
the established non-output route behavior rather than inventing a cwd from an
absent output binding.

Approval authorizes this concrete installed-API and process-context change,
the corresponding source-client rebuild, tests and documentation, and accepted
profile re-enrollment if its descriptor must record the new invocation policy.
It does not authorize R5 normalization, postprocessing retained maps, fixed
allocator names, arbitrary compiler flags, changed vector verdicts, or automatic
promotion. Any resulting generated profile/evidence delta must be recorded and
independently checked before integration; final map artifacts remain subject
to the existing exact candidate review boundary.

Required RED/GREEN: mismatched directory/token and path-traversal negatives;
wrong-cwd child rejection; unchanged no-output-route behavior; two distinct
exclusive roots with identical accepted relative output argv and distinct
absolute ownership; direct bytecode/native installed API clients; retained
Karda FC00 and CardaLog FC04 R5 at 1/1, 1/8 and 8/8 jobs; then all 40 routes,
80 cases and 568 vectors per generation with no R5 differences. A different
reviewer must approve the candidate before composition.

## UP-01 — Carry variable-use origins through the public UPLC AST

**Decision:** approved by the supervisor under the user's explicit delegation
above, including reviewed repaired candidate `93347f504` and coordinated
mechanical exhaustive-client adaptations. This is source/API approval only;
it does not automatically qualify artifacts or approve map/golden changes.

The accepted CPS location work exposes a later-stage requirement: CPS lowering
reorders uses, and UPLC optimization deletes or substitutes them. Name-ordered
location queues cannot identify the surviving occurrence. The exact public
source API proposal is one constructor:

```ocaml
(* Cabol_uplc.Uplc_ast.term *)
| TLocated of Cabol_common.Ast.loc * term
```

No UPLC public function or map/snapshot record type changes. Existing exhaustive
UPLC matches must add a case that unwraps `TLocated` and rebuild. The concrete
observed frontend boundary is PasCard's property-test normalizer at
`test/pascard/test_l_p2_properties.ml`; the same coordinated window also repairs
previously approved CPS exhaustive matches in all four lanes. This approval
would cover the exact new UPLC constructor and those mechanical exhaustive
client adaptations. It would not permit other API growth or weaken tests.

Codegen places wrappers on variable leaves and inherits the nearest enclosing
CPS origin, with nested override and sibling isolation. Printers, validators and
reference evaluation treat them as semantically transparent. O0–O3 codegen
output is checked for unchanged UPLC text while variable origins survive
reordering and removal. Arbitrary direct placement of public wrappers between
structural optimizer patterns is not promised to give identical optimized
syntax; the compiler does not generate that shape.

The reviewed initial candidate `5abfea927` was rejected for an identity
optimization that kept the argument origin instead of the retained use origin.
That exact rejection is preserved in
`UPLC-PROVENANCE-CLEARED-REQUEST-CHANGES-2026-09-08.md`. RED `0f2650501` and GREEN
`93347f504` in `cabol-cps-located-phase-b-20260908` address the finding. The
10-case provenance suite and combined CPS/backend/integration/LSP gates pass.
The independent re-review clears that exact repair: 11/11 independent controls,
10/10 candidate cases, and the expected 1/10 RED failure. Verbatim evidence is
`UPLC-PROVENANCE-R2-CLEARED-APPROVE-2026-09-08.md`. This source review is not
user approval of the public compatibility boundary.

The composed backend also filters node origins against exact nonempty source
paths, preserves explicit declaration/use-table authority per table, and keeps
unqualified empty/disabled maps. CABOL CLI, batch and LSP callers supply source
declarations and use node provenance. Their public argument/result types are
preserved. This does not authorize changes to tracked source-map bytes: the
four-lane code composition and separate exact map-diff approval remain required.

## PC-D04-CMI — Refresh two PasCard interface pins after reviewed D04

**Prepared:** 2026-09-08. **Decision:** approved by the supervisor under the
user's explicit delegation above, for precisely the two constants below.
Validate this D04 boundary before later API composition. If a subsequent
approved API change moves a CRC again, present the concrete measured new
delta to the supervisor; this approval does not cover unknown future pins.

The independently approved D04 kernel unit is integrated at `b2d3d71bf`.
A clean detached install at that exact commit was compared with the built
pre-D04 tree `829212622`. PasCard's installed inventory is unchanged: 32 CMIs,
21 public and 11 private. The complete installed Lower, Pascard and
Surface_bridge `.mli` files are byte-identical across those two builds. The
existing two PC-03 source-client tests pass. The digest assertion fails first
at Lower; inspection shows Pascard also changed through imported dependencies.

Approve only these constants in `test/pascard/test_pc03_installed_api.ml`:

| Pin | Current | Proposed |
|---|---|---|
| `lower_cmi_digest` | `971271093369c881741aa3b763637fb7` | `9d920dda7db20ea0e21f211deb8771a2` |
| `pascard_cmi_digest` | `b3c801c68f9a9409f13bbce1ac59d1c4` | `0649482300059d2b94f4bef6123b79a2` |

Keep `surface_bridge_cmi_digest=cccb474bea8a15b423e51365169cf088`, all client
probes and every assertion unchanged. Update the pin comment to identify
D04's wrapped kernel dependency. This does not authorize an interface,
inventory, map, fixture or semantic change. The repair must be made in an
isolated PasCard worktree and reviewed, then pass the full PasCard lane and
the integrated family checks. No test constant has been changed yet.

Read-only evidence: `/private/tmp/cabol-pascard-d04-cmi-post` is clean at
`b2d3d71bf`; `nix develop -c timeout 300 dune build @install` exited 0.
The exact PC-03 run tried three tests: the digest case failed and both source
clients passed. The full comparison is preserved in
[PASCARD-PC03-D04-CMI-READONLY-2026-09-08.md](PASCARD-PC03-D04-CMI-READONLY-2026-09-08.md).


## C03-TB-01 — approved supervisor budget decision, 2026-09-08

**APPROVED under the user's explicit delegated approval review:**
"Also review the APPROVAL-PACKAET, and andwer with the best/appropriate answers."
This is a supervisor decision, not a verbatim user selection. It was recorded
before application. No further approval is needed for this exact scope.

The supervisor reviewed `C03-POST-MOCK-ASTRA-REPAIR.md`, the independent scoped
review at `bb73923ab`, and the exact four-edit patch with SHA-256
`762b3cb4e98a84f0427071c180bf01b03777618181829d5710548bffe866a351`.
Apply only the success/aggregate inner budgets from 5 to 15 seconds and their
outer budgets from 15 to 45 seconds. Keep the paired normal-release and
forced-retirement-timeout cases unchanged: they cover the actual lock defect
independently of successful-mock timing budgets.

The supervisor also approved exactly this Makefile recipe replacement:

```diff
-@timeout 180 $(GLM_TEST_BASH) scripts/test/family/test_glm_four_launchers.sh
+@timeout --kill-after=15s 600 $(GLM_TEST_BASH) scripts/test/family/test_glm_four_launchers.sh
```

The retained phase trace reached signal9 only at `SECONDS178`; the former
180-second suite limit could preempt later required cases. The new suite
bound leaves each individual stubborn/signal deadline intact and adds a
finite cleanup kill grace. Original aggregate results remain PasCard 124,
AdaBasic 1, Karda 124 and CardaLog 125 with the non-acquiring-lock diagnostic.
Artifact mtimes are preserved evidence, but **do not prove phase start/end
durations**. This decision does not reinterpret them as phase timers.

This approves harness budgets only. It does not qualify sources/artifacts or
change result, identity, process-ownership, residue or product-timeout checks.
Run the complete selected-shell suite under both Bash versions from the final
exact head, then obtain final full-composition review after GREEN. A focused
success-only copy cannot replace that suite. Astra-only, no-push, Wave 6 freeze
and unqualified PREP_CEK rules remain in force.


### RB-01 application to AdaBasic's old FC04 MAX8 assertions — 2026-09-08

The third recorded user decision already approves the protected FC04 input
and outer-policy boundaries as I64/P64, including exact64/65 and over-bound-tail
controls. The composed AdaBasic full gate at `195751096` ran707 cases:706
passed; `test_d123_public_routes.ml:521` expected nine authority inputs to
reject, but the approved strict I64 route returned Success(unit). The same
file's later outer-policy MAX8+1 assertion is not reached and conflicts with
approved P64 for the same reason. New retained I64/P64 boundary controls pass.

Apply the existing RB-01 decision to this enrolled-route test: retain eight
and nine as positive controls; require64 with the authority/current policy
last to accept,65 with it last to reject, and an early match with an unrelated
65th element to reject, for both walks. Keep exact current-policy singleton,
purpose, identity and every other route assertion. No new language surface,
production limit, map/golden, or artifact qualification is approved here.
This records controller application of the already approved protected boundary,
not a new verbatim user selection or additional supervisor decision. The
original failed full-gate evidence remains preserved; independent review and
a new full gate remain required after the test migration.


## PC-UP01-CMI — supervisor delegated decision, 2026-09-08

The supervisor APPROVED this precise decision under the user's delegation,
"Also review the APPROVAL-PACKAET, and andwer with the best/appropriate answers."
This records a supervisor decision, not a verbatim user selection. Record
precedes application in the isolated PasCard lane.

At exact installed candidate `ce2abd6464e05cd323ea4ed2dad70ff5b766c5f2`,
approve only these constants in `test/pascard/test_pc03_installed_api.ml`
and an accurate dependency comment:

- `lower_cmi_digest`: `9d920dda7db20ea0e21f211deb8771a2` → `b77c16ebed4391b52a2b7e254b2893ee`.
- `pascard_cmi_digest`: `0649482300059d2b94f4bef6123b79a2` → `374cc50e0d31225fd8e8cfbef6d318ef`.
- Keep `surface_bridge_cmi_digest` exactly `cccb474bea8a15b423e51365169cf088`.

Keep every client, assertion and inventory check. The supervisor independently
read `FINAL-CMI-DECISION-EVIDENCE.json`, SHA256
`8d4331ba0bbb50727aac8fb4bdd863b60e1bef83577b64dd4efd00703d7be81c`,
verified the three installed CMI file hashes, exact self/import deltas,
21 public/11 private units with no extra or missing units, source-interface
evidence, direct c7a82976c..ce2abd646 diff and focused logs. Only two already
reviewed private MLIs changed; public source MLIs are unchanged. The imported
CPS/UPLC compatibility change is already approved. Full installed build is
GREEN; the old PC03 pin fails while both source-client controls pass.

Scoped independent review and green PC03/full lane at the final candidate
remain required. This approves no other source API, pin, golden, map, profile
or artifact promotion. No repeated human confirmation is needed. Raw packet
and measured JSON are preserved here with PASCARD-prefixed names. Astra-only,
isolated FE worktree, no-push and all prior qualification limits remain.


## New measured PasCard decisions — pending supervisor review

These new items are outside the PC-UP01-CMI approval above. Prior approved
IDs remain approved. No protected change below has been applied.

### PC-P3-LOC — exact reordered-source comparison proposal

Nominal/reordered FC01 retain identical location-erased UPLC, version, pretty,
compact, fingerprint, structural report and runtime outcomes. Only location
wrappers/maps differ at the actual moved source occurrences. Payment40→41
changes the erased term/serializations/fingerprint and rejects the original
positive context. Proposed patch removes only TLocated for this one reordered
comparison, keeps exact byte/fingerprint checks and adds permanent operation
mutation/positive guards. Identical-source artifact equality stays unchanged.
Reviewable patch and evidence: `PASCARD-PROPOSED-P3-LOCATION-COMPARISON.patch`,
its companion report and `PASCARD-fc01-reordered-probe-result.json`.

### PC-BOUNDS-SCOPE — enrolled strict profile versus authored source

The enrolled literal-key FamilyMultisigThreshold bounded8→9 mutation is
required to reject by the preserved RB01 WO. The separate protected symbolic
CanonicalThresholdV2 source explicitly permits authored bounded9. Both share
one Canonical_v2 owner, currently rejecting9 at compile while parsing it.
RB01 specifies enrolled walks; it does not clearly retire every authored9
source. Decide whether to approve rejection for all sources of this canonical
owner, or require an internal source-compatible distinction for enrolled
strict compilation. No filename/contract-name dispatch or public API expansion
is proposed. The separate synthetic FC01 ninth-output expectation also needs
this source/route distinction. Full sources and exact source-located diagnostic
are preserved in the lane and `PASCARD-FC03-BOUNDS-SCOPE-DECISION.md`.

### PC-ARTIFACT-DELTA — exact observations and finite envelopes

Full failure census and old/new exact source/config/artifact/PluC/reference
measurements are preserved in `PASCARD-FINAL-ARTIFACT-DELTA-{PACKET.md,EVIDENCE.json}`
and `PASCARD-FINAL-FULL-LANE-FAILURE-CENSUS.json`. FC01 flagship checks pin
**Ceiling_exceeded observations**: the old route already exceeded historical
30000/5000/600/620 budgets. Preserve that classification; do not convert these
to Within_ceiling. Separate finite threshold/FC05 envelopes do fail at current
measured sizes/costs. No replacement numeric ceiling, protected artifact
refresh, isolated causal attribution or optimization has been approved.
Assess exact legitimate composition deltas and specify any finite-envelope
change, or require a measured source repair. Validated Flat remains unavailable
with the same parse error; rejecting paths remain Uncosted. Full final lane
and composition qualification remain pending.


## PC-P3-LOC and PC-CANONICAL-BOUNDS — supervisor decisions, 2026-09-08

The supervisor APPROVED these decisions under the user's exact delegation,
"Also review the APPROVAL-PACKAET, and andwer with the best/appropriate answers."
This is a supervisor decision record, not a verbatim user selection. It
supersedes the two pending source/test decisions immediately above and is
recorded BEFORE isolated lane test edits.

**PC-P3-LOC:** approve exactly the proposed patch SHA256
`85ac2202209c716f0d0e07d9e634813dd907054d1587fc034b7469688cb0ec43`.
It removes only TLocated for cross-source plan comparison, preserves complete
program/version and exact serialization/fingerprint/structural checks, leaves
identical-source comparison unchanged, and adds actual payment40/41 negative
and positive guards. Obtain scoped independent review and full p3 suite.

**PC-CANONICAL-BOUNDS:** explicit source compatibility approval: every source
accepted by the shared canonical threshold/paid-walk owner uses sealed S8/O8.
General CanonicalThresholdV2 bounded9 remains syntactically valid but compile
rejects with exact source-located PASC-P5-E010. Keep bounded8 and authored
capacity4 positives. Canonical FC01 eight-output success, nine-output rejection
and early-success plus unrelated ninth rejection apply to that owner. Never
infer enrollment by filename/contract name or add arbitrary route exceptions.
Preserve explicitly separate existing raw compatibility/teaching helpers.
This approves no other general language-bound ban. Add precise scope docs,
paired regressions and scoped independent review/full gates.

The supervisor read the scope document, exact p3 patch/report, probes and
artifact packet. **No numeric ceiling refresh is approved yet.** Prepare an
exact test-only diff for measured observation/fingerprint/Flat-candidate
updates and the smallest justified finite-envelope revisions, including old
and new limits and measured headroom. Keep historical Exceeded classification
and unvalidated Flat. Separate final D123 source composition and exact
map/artifact qualification remain required before tracked publication
artifact refresh. All Astra-only, isolation and no-push limits persist.


## PC-ARTIFACT-TEST-01 — supervisor delegated approval, 2026-09-08

The supervisor APPROVED exact three-file test-only proposal SHA256
`ea9f1c39c0cc563a73ea5801ed0d2365195f1cb5e24576d0127ce9b15cbeae97`
at clean408d2fa76; production source remains reviewedce2. This records the
supervisor's decision under the user's delegation, "Also review the
APPROVAL-PACKAET, and andwer with the best/appropriate answers.", BEFORE
isolated lane application. It is not a verbatim user selection.

The supervisor read the full patch/table/packet and verified all52 retained
files' lengths and SHA256s with zero mismatches. Evidence JSON SHA256 is
`f0d76897d27a42dac7dcd99a505529f76d2bc081cebfe9a3fe42f2545a660909`;
old/new filename, output argument and configuration are exact matches.

Approve listed exact FC05 fingerprint/sizes/unvalidated-Flat candidate
SHA/length/Claim and Cancel costs, FC01 historical Exceeded observations,
and the nine finite strict limits `measured + 1` in the preserved patch.
This deliberately permits zero additional integer growth for fixed
deterministic samples. Keep every still-fitting limit, historical ceiling
and Exceeded classification, FC03 limit, failed Flat validation,
Unavailable/Uncosted assertion, semantic positive/negative and source-map
validation. The patch/report are preserved as
`PASCARD-PROPOSED-ARTIFACT-OBSERVATIONS-AND-LIMITS.{patch,md}`.

Obtain independent scoped review and affected suites/full PasCard GREEN on
the final candidate. Measurements cover combined source changes, not isolated
causal attribution or performance improvement. This approves test expectations
only: no tracked publication/map fixture refresh, final four-lane D123
qualification, PREP_CEK, Wave6 or push. Prior approvals and constraints persist.


## Supervisor delegated decision K-ARTIFACT-TEST-01 — approved before application

Authority is the user's delegation, quoted accurately: "Also review the
APPROVAL-PACKAET, and andwer with the best/appropriate answers." These are
supervisor decisions under that delegation, not verbatim user selections.

APPROVED exact KARDA-FINAL-ARTIFACT-PROPOSAL.patch SHA256
7abe1c0fa5a89f16b60684ca3d874f5b419ad12fbb237515dfc60ac9e82bc9db
at d87afcd8a. Supervisor independently ran read-only verify.py: PASS46pluc
decisions, CLI/API/fingerprint identities,6paired operation origins, sibling
separation,975shifted positions each,unchangedFC05 executable/config, same
substrate,cleanhead,applycheck. Exact scope: FC01 canonical fingerprint
44ca78bfd268c821ccefc94bb54d33a2 ->94e5e4e27c1001c096142070db3049f7;
mutant7bef4f938c98bfefce0b12ff36f5f3e6 ->9ba2af46adf01bbb20cc83434e9ff0d6.
FC05 JSON source_map.status.byte_size and ceiling_checks[source-map].status.actual
8767 ->8795, plus matching two text-golden observations. Retain semantic
mutation assertions, executable fingerprint,11000limits/within status, other
goldens and raw-map truth checks. Isolated lane application, independent
scoped review and full Karda GREEN including wrappers remain gates. Preserve
detailed report verbatim when available. No publication/map fixture refresh,
finalD123 qualification, unknown CRC permission or push.

Supervisor also reaffirmed identical-source P3 strictness: PC-P3-LOC did not
authorize weakening that invariant through a shared helper. Restore the raw
comparison and paired guards within the previously required scope.


## Supervisor delegated decision PC-STRUCTURAL-TEST-02 — approved before application

Under the user's explicit delegation, "Also review the APPROVAL-PACKAET,
and andwer with the best/appropriate answers.", the supervisor APPROVED:

- PROPOSED-P3-EXACT-SOURCE-RESTORATION.patch SHA256
  90b7e8dfb29b3f6b49644f35089b8159f52edcbe48c1af7f97234795ea540923.
  Restore raw program equality including locations for identical sources;
  add the location-only mutation guard.
- PROPOSED-RAW-CPS-SHAPE-WITH-GUARD.patch SHA256
  842771419453f1d7971fa50ef4091196e89f58c232c2cdd0248e046a355f2664.
  Change only22 structural match inputs to remove TLocated while retaining
  all patterns/operands; add bare/located positives,wrong-boolean negative
  and production-wrapper preservation controls.

The supervisor reviewed both complete proposals and Cps_ast.strip_locations.
Keep exact same-source checks and all origin tests; no production changes.
Paired controls,all409 main cases,fullP3,independent scoped review and full
composed PasCard gate remain required. This resolves these compatibility
tests only; no broader expectation refresh. Decisions are supervisor
selections under delegation, not verbatim user selections.


## Supervisor delegated decision K-CMI-REBUILD-01 — exact binary boundary approved

Under the user's delegation, "Also review the APPROVAL-PACKAET, and andwer
with the best/appropriate answers.", the supervisor APPROVED precisely:

- Cabol_karda__Fc05_cps self CRC
  87ee8251e9d7adb97be0d8be5325e0bf ->641d631b29343921087a0047a2f8c267.
- Cabol_karda__Smoke self CRC
  14dc3d1d4c509916909876bfb5a362ea ->61900a4748c1dd1b64b5caf3d340773a.

Baseline969d5ef5a/candidate d87afcd8a, with identical production source
through approved test-only descendantc74fed19d. Clients must rebuild; do
not claim old compiled-object reuse. Supervisor reviewed comparison.json
and independent client-boundary.py/results: baseline clients compile/link/run;
same source rebuilt on candidate compiles/links/runs; both stale candidate
links reject naming the changed interface; four complete inferred outputs
are identical. Every retained stdout/stderr SHA independently verified, zero
mismatches. client-boundary-runs.json SHA256
accff2a07efc71ec57283b62bea8e5a213ea47ce59090a7fa324e2d2e231f17f.
Inventory34 unchanged;86shared CMIs identical. This is supervisor delegated
binary-compatibility approval for exactly these units, not verbatim user
selections, source API expansion, blanket CRC updates or old-client reuse.
Preserve final independent report verbatim and obtain disposition against
this explicit decision without repeating completed read-only measurements.


## Real family qualification exporter — supervisor scope confirmation

The supervisor reviewed final-family-qualification-prep/DESIGN-FOR-INDEPENDENT-REVIEW.md
and confirmed that private real-evidence exporter implementation, explicit
manifest route/source join, strict JSON validation and unaccepted candidate/
provenance outputs are within the existing authorized completion task. No
new human permission question is needed. Use an isolated controller worktree,
paired controls and independent source review. Actual accepted D3/R5 bundles
remain authoritative; all40 current reviews are required, and source53 versus
route40 inventories stay distinct. Never fabricate reviewer verdicts or
promote hash-only roots. Preserve the unchanged R3 policy/vector block.

After implementation, prepare exact candidate/ledger/overlay/map deltas with
attested validation for supervisor delegated final acceptance. This scope
confirmation authorizes implementation and unaccepted proposal preparation;
it does not yet accept generated metadata, reviews or publication artifacts.
Final D123 and other independent checks continue in parallel with read/edit
work under the serialized heavy-build schedule.


## Producer F1–F4 and SPEC preview sequencing — supervisor guidance

Supervisor read the architecture findings and confirmed F1–F4 are bounded
repairs within the existing authorized task. Keep the public L4 schema closed
with a private envelope/adapter. For SPEC policy roots, prepare a pure and
explicitly unaccepted document preview from proposed derived levels in
scratch; freeze those exact candidate document bytes before computing final
evidence roots. Never fabricate accepted reviewer rows to drive generation
or silently change the policy hash scope. Include the exact derived
family_contract_coverage.json declaration delta and all generated documents
in the later acceptance packet; preserve R3 byte identity. A necessary
bounded preview adapter is authorized with independent source review.
This authorizes proposal preparation only, not acceptance or promotion.


## RP-01 measured profile re-enrollment — 2026-09-08

Candidate `fe45a198f` replaces only output-slot descriptor values
`slot.path-policy=private-route-output` with
`slot.path-policy=private-route-output-leaf-cwd`. The v2 transcript framing,
identities, slot order, templates, output leaves, capabilities and exit policies
are unchanged. The new value binds the approved leaf/cwd invocation policy.
Each of the forty production descriptors changes five values and grows by 45
bytes. A separate Python length-prefix decoder transformed saved old payloads;
all forty live new payload hashes and lengths match that independent transform.
Raw before/after bytes and the transform report are retained under
`/private/tmp/cabol-completion-20260908/astra-rp01-profile-{before,after}` and
`astra-rp01-profile-predicted.json`. Independent candidate review is a required
integration gate; this appendix alone does not approve integration or maps.

| Profile | Old bytes | New bytes | Old SHA-256 | New SHA-256 |
|---|---:|---:|---|---|
| `adabasic.fc00.always-accept.compile` | 2933 | 2978 | `73d461c60fb13618648e0dcf7a7f34a65c294842dfcee42934b27dbaf0b6978e` | `2690866588f086e80790dd6966a860a90685a7db1118a61fbbaf8f23db34f180` |
| `adabasic.fc01.claim.compile` | 2925 | 2970 | `b869a5174dfdc7ad26c585a7b907ef07468a52eb3773195b7b2aa12048ee1e31` | `ac188dde1f2a34beba04733bf8baac0713ace0edb4755d11095da4391cd9e040` |
| `adabasic.fc01.port.compile` | 2924 | 2969 | `e40f5b6eb30a21f055c005774de9b4ddb52bbd41d3d39d4e944f5a8b2b784f0e` | `b603a2c21df937c8cb7501d5b3661b736af33cf1d67e6a15d9cf7e4c57cfda52` |
| `adabasic.fc01.refund.compile` | 2926 | 2971 | `5a0ae2d7b7006b4b31d87488b6b453515ccfe4f382e2aa2e30421d1491e03d73` | `4e896585235eafe21252d2ecba8d2a7815196f6625769bd7e0253312590bfa57` |
| `adabasic.fc02.hello-owner.compile` | 2931 | 2976 | `086a091d5fa0168a8b4651fc3a68514aa07155c374b6dbf2a4b0b5543cc2861b` | `1ddb25eae8b23112ad5b42a509d28ec5e1a19f8c6cf2d8b44571110854fcb83b` |
| `adabasic.fc03.multisig-threshold.compile` | 2938 | 2983 | `81216bf615be99f96ded05c005a333732e582aa7fa7a5905d553ad614f08de71` | `939d99bd0f6b46ca80113ea0528dfe7577d818183d46a359981f67c18dc03c57` |
| `adabasic.fc04.nft-mint-one-shot.compile` | 2936 | 2981 | `cdc2c2e93f7e260e40d2214d1c4c663ad7edf63f48cc6b83c8e9a615298813de` | `2615ce1f1b116515088bf67636cfe5f40cffcdf3e870702eec9932699983adfe` |
| `adabasic.fc05.vault-claim-cancel.compile` | 2938 | 2983 | `51d48cf26bc7cff8c910b7c39eba13b21e205ac7343c2db570a4e6400b3a6a6d` | `10134df0a587374739ad41d171efdd5ae5a9a9e32f71fa90669c65a597f67cda` |
| `adabasic.fc06.htlc-hashlock.compile` | 2933 | 2978 | `ececcc3704e5e8871204481be500152c0c5c931029f4f501c6f502e628ec3070` | `d2a45f91d14697b0ecba1f32c83bc0b0c502f5062741ec41d149a4c341c4e6d2` |
| `adabasic.fc07.gift-simple.compile` | 2931 | 2976 | `57413d0f1ab3277f5473d9e3c88f48917a0524b4e7d0e41d4ee048b7f7450be5` | `55bedf2f0dea3a9c717959e2ab6884c873637e26d7475963267487354c5cffa6` |
| `cardalog.fc00.always-accept.compile` | 2933 | 2978 | `22b35905bd1ca8ddb3fc7ef30da0edadb3d2ded01f3ca128cb2319210de8f1a6` | `56ab60407efefdf04c971abcd6fdefe3b8e28f4e49147b931f3154c49a1d0f91` |
| `cardalog.fc01.claim.compile` | 2925 | 2970 | `7c338b0f936eae080149148b918e316c910679db14d3e5e4e6329b89d83f323b` | `45e8f17ff4f9f492a829f63ed609b274bf1f2811fa82740946f2f88edbcd852a` |
| `cardalog.fc01.port.compile` | 2924 | 2969 | `bffcdbd129010ea1dfc309b18c72e3d4aecaafe1acf30249bdc9ccfa49852e5b` | `749806f9d708964f138a81796911901e2699d48d9597e65c0efde7d989f6e776` |
| `cardalog.fc01.refund.compile` | 2926 | 2971 | `d79f9c2b202ec81effd93cf838c4b76240895f4165b0e435c1b61d4e1ac715ae` | `fa90ea6d2ac22c63082aa93c36c7f7d7c75daff5975ca9b556eaea1e57e42b12` |
| `cardalog.fc02.hello-owner.compile` | 2931 | 2976 | `49d40cff1f64e39d34100490654ae35a0b2a09476d1272c3cdf65d7697747e6d` | `7843293b1ba765f4c166d7a32c3b52c42ca015406779ccd9c3a0b2bbcf2abeba` |
| `cardalog.fc03.multisig-threshold.compile` | 2938 | 2983 | `ffa7572c30a8400457266f015ffada124dccbe435f48cc6bdf9b31af48fa3699` | `ffe9c426c89b114993a7d9b1a6c26edb65a9cb5808b6fcd2afd0bc8f4651f9b9` |
| `cardalog.fc04.nft-mint-one-shot.compile` | 2936 | 2981 | `ba284297121a99a7d59f861e93944132c30f4a343798bdad9dcb19bccd19e913` | `d7c975287a9f2b023c7171672096be54ee3c16f1c38adc5100419ebe3d7b8a80` |
| `cardalog.fc05.vault-claim-cancel.compile` | 2938 | 2983 | `4ebeecdc1b799e9a521f1f01355188f019baab01b57f39d47b5d39c01e773480` | `cafbb591d1830aff5c9843e9e02536f832beebbf2e58a2ac82cbeca190e0fc0f` |
| `cardalog.fc06.htlc-hashlock.compile` | 2933 | 2978 | `ddb61e84e30e34f2c4792d7bb8d3062bc5e27f986e12feb40995d24b5e248c33` | `870f3a8c563298c9f95066f2c75a970801703b82d9b14504d574116ab2a35a3c` |
| `cardalog.fc07.gift-simple.compile` | 2931 | 2976 | `e2d3378be5961a52b6e42374e748ff344677ab7e46b12f1d157071c7b843b11c` | `1910dd1a71e13d91d0639654b52c0c600790b515aef4ce886e6d21e667d69f43` |
| `karda.fc00.always-accept.compile` | 2925 | 2970 | `518156f26713838f9bcdd9294876069c71bb57296a8b0c9f2940e9dd9a55750c` | `15c7f37b21a414fff6da6a0badaeae3bec50812bbb4513329848e76b0e1a85a5` |
| `karda.fc01.claim.compile` | 2917 | 2962 | `768f2655f632ee0f39a4106f34e0484816225c6a666e0793578273d8d0877e2e` | `6914cb5e89406f5d7e198bb2ce9ef42993270dac3f7aac5893bfb1b7184f35f1` |
| `karda.fc01.port.compile` | 2916 | 2961 | `11f4ec178c867d7401b1d759442aa5cde41d2f330e54742b3747d23a69aaffff` | `37aaf767f39f3204391d70f5a43975abcf4e37efb5e85dd06cc3d854bd741380` |
| `karda.fc01.refund.compile` | 2918 | 2963 | `898a1db17fcc18d8af173b6ee8b0192ff022c0e5abf20a22b63ca2f394b36d03` | `84347376b04dc2ccd221605d314306f3eef18648de4f73806a17c341f5888733` |
| `karda.fc02.hello-owner.compile` | 2923 | 2968 | `5f6b54937fbc8b5b53ed974122128e13a29886da9bd7c0b47e6bbbf9478361bc` | `5c969c509277f0a2d2d1187d2dda015f50b332bd3f834a6af8ec443778d018f7` |
| `karda.fc03.multisig-threshold.compile` | 2930 | 2975 | `d591edb6e24daaffca712bd97646c3060665ecb83b2b141e5be1ce3bd056dfe3` | `07ec2a868f6bc569ba892182a9080ee6360a7fb5649e2b4ac89b0afe90046154` |
| `karda.fc04.nft-mint-one-shot.compile` | 2928 | 2973 | `1bd36e3ac3a99957b18787b868b9a2495cea62771635ba423d0ac07082bedfdf` | `63088f00f7cbbbd281fbd580a03ea83e6bf7249e8cf153faad2cc5f72982f432` |
| `karda.fc05.vault-claim-cancel.compile` | 2930 | 2975 | `b2d0ca66d33402691ded2318690c1c9320e8a547a00c87dc3331a000ebfb9914` | `e9274de7bd94d63e4c0bf47969aefd0a7716e32e12fc067feb51928783838faa` |
| `karda.fc06.htlc-hashlock.compile` | 2925 | 2970 | `db0c053761c8e234563e08b5b153075a6d772a4f4feb32a4edaad58b4421c9ca` | `787416272d064c04d0f4f696bb6e019b8596d8d6f564473235154a715e4988a0` |
| `karda.fc07.gift-simple.compile` | 2923 | 2968 | `31cc0d6dd6faf0f8481197e6a983b33200ec0cc958c86b3d115c3fab7d9fb1da` | `f7009257538b5f71b7811530983f3aa53fca40051a4d69ddd0f15801bbab410c` |
| `pascard.fc00.always-accept.compile` | 2937 | 2982 | `05867c2be8025a94dab15d6011b8494090a2dc6afbca674a35ea8f998ef856d2` | `ce5e368731f3b30f770ca173e2907d4dd556fa836a1ad213436a625bdd70c32d` |
| `pascard.fc01.claim.compile` | 2929 | 2974 | `ce392b128ea10d7680c7502c129d458a0d2ee42c26c1787da502090da87e0af0` | `4d09b002b955bfc99d716aec55c330c9414f93afc30a335eb7f8d6a9acbe13d3` |
| `pascard.fc01.port.compile` | 2928 | 2973 | `b171aa0df5f144dc91b55fe0a31ea065216510d6b8773f7044d57059141b6f7e` | `d44a7fb7a8f116c43d192c08a2d9c0fe360bdd9434b8c1615898344348ec8361` |
| `pascard.fc01.refund.compile` | 2930 | 2975 | `af6458d5eacfcac896d45453962c7aebf280bdbe07fd7a391400d2cd0c7e5977` | `0e803d405b594705e290ec2beca2336be7e45b1341cfccbf8d48981cc84ba9be` |
| `pascard.fc02.hello-owner.compile` | 2935 | 2980 | `615e3156e896ecdd949be531ed5777f35032de5e6f4f6564f63633c537a79dff` | `abc7276f93bbc97c8b9727521605f5d54eac30ddbf85889f9c550017d7c8546d` |
| `pascard.fc03.multisig-threshold.compile` | 2942 | 2987 | `f0d10cfcc4967689de73c17552e420284ab4cc631adcb4f0f90d00eb065cd7d9` | `e27abb56e63fc49802246e8e45b8388ff7ede59349cd1eb53b82b807d824cdc9` |
| `pascard.fc04.nft-mint-one-shot.compile` | 2940 | 2985 | `a3d3125fc8832621dc98c26124211287a0ff3aa97e5838ec093b6b7014547e8d` | `f880eb8c0581a526445d68271a9465677a9194de64faa699a289241b73f3f059` |
| `pascard.fc05.vault-claim-cancel.compile` | 2942 | 2987 | `489c6f094fbd14eecdb877aff2cd62a5a01c3f968ef96150fbffae274cc9569b` | `439a56f0444340912e1dbd0e9e616708800d826b4843164bf8409b7b5c1f241b` |
| `pascard.fc06.htlc-hashlock.compile` | 2937 | 2982 | `368f50443291b9cfe261f4670c4d17ffadf6547aab2fdad25ee77f27c2eb2d5e` | `4fc060cb47bba0b2dd9c3318450d6db8793ba600c87d8285f78d76c484f16916` |
| `pascard.fc07.gift-simple.compile` | 2935 | 2980 | `f2ba43b0399bf6eb6d3c1bdf1d3a4f55347fd24f97d1fc8042f60f35ce014027` | `dbe81dcdc23e4293fae0b04e6d0615a60c913e8e59869291af39f0f704bfffbb` |
| `synthetic-arguments` | 894 | 894 | `918972cf6d5ca7393e2a1f929b9418a2fef91cfeceb797741503393b30b9cff8` | `918972cf6d5ca7393e2a1f929b9418a2fef91cfeceb797741503393b30b9cff8` |
| `synthetic-compile` | 1912 | 1930 | `feb0f6ed5c051a5a94eff4f545423ad6cde3472438b5e23d531f1992075ca835` | `4c2828e3fc933d6ef8385a7e4e6fdddd98b8ab6c14e228f58754a7405c311789` |
| `synthetic-eval` | 1373 | 1373 | `2cb9d60dabb30647a100b51a34ab49c6cfb8aae0ad4bd411156871e02472517b` | `2cb9d60dabb30647a100b51a34ab49c6cfb8aae0ad4bd411156871e02472517b` |

The synthetic compile profile changes two output policies (+18 bytes). The
synthetic eval and arguments profiles have no output slots and retain their
exact descriptors. R1 tests pin those independent new values and reject the
old production profile digest. No map, vector, source, or golden was refreshed.
The exact test-only receipt API dependency `da436a3d6038de84f1d98a9cb3c2c07df9c06b91`
is reproduced in `c461d2b3d`; its source range is `da436a3d6^..da436a3d6`.
It builds the private seam explicitly and loads C stubs from the fresh install.

## RP01-ROUTE-TEST-01 — delegated supervisor approval, 2026-09-08

The supervisor approved the exact current one-file diff in the isolated
`cabol-packaging-harness-20260908` worktree under the user's delegation:
"Also review the APPROVAL-PACKAET, and andwer with the best/appropriate answers."
This is a supervisor decision under delegation, not a verbatim user selection.

File: `test/family/test_l4_public_route_runner.ml`. Exact git-diff SHA-256:
`10d24247fd76efba276a5758c38d228c5a66af85c74100e32c2bf18c29206d17`.
The controller independently measured the same hash before recording this
decision. Scope: assert absolute cwd and relative leaf argv; compare typed
absolute outputs with cwd/leaf, preserving exact order/kinds; add independent
generation ownership controls. This completes the approved RP-01 client
contract. Relevant green testing and independent review remain integration
gates. The copied installed-client test now passes all 13 cases.

No D3 fact-root golden change is approved. Its independent diagnostic report
is preserved and further exact derivation is required. The 247-file map
proposal remains unapproved: the preserved source-aware review requests
changes for real constant ownership errors. Repair source and regenerate
new exact candidates before requesting delegated acceptance. The private
qualification exporter/preview implementation continues independently.

## S01-FIXTURE-TEST-01 — delegated supervisor approval, 2026-09-08

The supervisor approved exact `PROPOSED-S01-FIXTURE-AND-UNIT-CONTROLS.patch`
SHA-256 `83960583b5cbb9952033dff18d09d4f24e35f8560fd977b7e3becddda4a22106`
under the user's delegation: "Also review the APPROVAL-PACKAET, and andwer
with the best/appropriate answers." This records a supervisor decision under
delegation, not a verbatim user selection. The controller verified the full
patch hash before recording and applying it in the isolated harness worktree.

Scope: apply AdaBasic FC05's three declared parameters before context; use
actual canonical two-bound Interval constructors; keep raw `ben` only for the
authored raw PasCard teaching source; require the complete evaluated V3 Unit
result; retain all five sources' empty/one/three-field and early-time rejection
assertions; add actual under-application and wrong-credential controls.
The supervisor independently verified final run streams and 3/3 success.
Usual independent review and relevant installed/package rerun remain gates
before controller integration. This is test-only: no source contract,
canonical credential, frozen vector, public API or artifact golden changes.

## D3 fact-root golden — exact proposal ready, not yet approved

The independent private reconstruction now proves the five approved RP-01
profile descriptor substitutions sufficient for this unit-fixture root delta:
`186ef488c04065e684ad29b085a25712e73e69f3cfc6bcec7cfa5099a9108a50`
→ `7c7c71fe8d37193f639aecf4fbf4efd29a72a18483048fb72f6d4c4c0e3599e0`.
It verifies all 216 preimages and 512 leaf records; all 27 propagated current
preimages equal the independently captured values. Original ten assertions
remain unchanged: baseline10/10, current9/10 with only this golden failure.
Identical-input, reversed-array, changed-R4 and missing-domain-NUL controls
are retained. These are explicitly synthetic unit fixtures, not live vectors.

Exact UNAPPLIED golden-only patch SHA-256:
`ae326ba23d87e1071d3df1bbae5e656eba1e83694b267abe544cbe76c3a5c5f3`.
One line in `test/family/receipt_d3_input_test_seam.ml.inc` changes.
The complete evidence and separate dumper review are preserved under
`RECEIPT-D3-PREIMAGE-ASTRA-EVIDENCE.md` and `receipt-d3-preimage-evidence/`;
all raw binary preimages remain in the referenced private scratch directory.
The current proposed pin file is SHA-256
`cc5c64d51bf1fd98a3355ba4df7b51a64ac98de5e187c7369052ac162d6b6d42`.
This proposal awaits exact delegated supervisor decision. It does not grant
artifact/map, API, serializer/domain or vector changes.

## D3-FACT-ROOT-GOLDEN-01 — delegated supervisor approval, 2026-09-08

Under the user's delegation, "Also review the APPROVAL-PACKAET, and andwer
with the best/appropriate answers.", the supervisor approved exactly the
one-line `UNAPPLIED-D3-GOLDEN-ONLY.patch`, SHA-256
`ae326ba23d87e1071d3df1bbae5e656eba1e83694b267abe544cbe76c3a5c5f3`.
This is a supervisor decision, not a verbatim user selection. It supersedes
only the pending status of the immediately preceding exact proposal.

File: `test/family/receipt_d3_input_test_seam.ml.inc`. Old root
`186ef488c04065e684ad29b085a25712e73e69f3cfc6bcec7cfa5099a9108a50`
becomes `7c7c71fe8d37193f639aecf4fbf4efd29a72a18483048fb72f6d4c4c0e3599e0`.
The supervisor read the exact patch, full preimage evidence and independent
dumper review and independently reran the verifier: 216 preimages,512 leaves,
27/27 before-only five-field propagation equality and paired controls pass.
Verified `verification.json` SHA-256:
`3bc501f8207aff4c46a414ba412eae578f3568e251268c3926a39dfbc184b716`.
The controller separately verified that hash and reran the same verifier.

This is the already approved RP-01 descriptor change propagated through
unchanged serializers for the explicitly synthetic unit fixture. Record
before application, apply only this exact change in isolation, then run the
D3 unit/package gate and integrate if green. No real execution facts,
outcomes, vector policies, maps or public schema change is implied.

## Archive collector R3 — supervisor execution clearance, 2026-09-08

Under the user's delegation, "Also review the APPROVAL-PACKAET, and andwer
with the best/appropriate answers.", the supervisor read the full independent
R3 review and cleared precisely `collect_archive_interfaces-r3.py`, SHA256
`bea117157ac9b6314b88fab9472d632d626a788c76c69ff52e8ed2a6745ec969`,
for planned trusted, quiescent archive collection. This records the supervisor's
decision, not a verbatim user selection. Both bounded defects close with49
independent mock controls. No further permission question is pending here.

Use the original sequence RUN-UNACCEPTED.json beside its retained archive-install
streams, an outer wall-clock bound, and pinned unchanged reference copies.
Assess the actual167/106 census and populated CRCs. COMPLETE alone does not
approve an interface delta. Actual collection, final source closure, maps,
metadata acceptance, PREP_CEK and Wave6 remain separate boundaries; no push.

## Supervisor source-composition clearance — 0664

Under the existing user delegation, the supervisor read the complete M1-OPERAND-CONSTRUCTION-INDEPENDENT-ASTRA-REVIEW.md (36388 bytes; SHA25664aa11cbc8538de9477d6fb8d40e3cb175d0b9f59a21775c8b78961c1169b602), independently verified successor patch SHAd3d3027a8297857677af2a82ef31a2744ab51b33deb5cff9e94b5ad95a297201 and clean0664d8572, and cleared ordinary controller composition. Integrated c9a9da1cd contains the reviewed M1/M2/R1/R2 closure. Proof limits remain57 tests,208 raw UPLC pairs,242 ownership pairs and disposition of24 retained vesting O3 tuples;7462 reverted entries are distinct from24 retained CALL key-lift entries. This does not accept fresh169 maps/audit or40-route qualification.

## CALL-CPS-LOCATION-TEST-01 — delegated supervisor approval

The supervisor approved exactly call-cps-location-test-proposal.patch SHA2566e08c4c6dd1d49b913bd6ce220f597e1f362b6849bbd4fecf79a6a5097c117ee and test source41db1edb8fa961ee77e48d385bbf7aa88a03594937efdba357e6191441d486db, after reading the full proposal, diff and independent review and matching tested/worktree bytes and115/115 output. This is a supervisor decision under the existing user delegation, not a verbatim user selection. Scope: only test/test_call_cps.ml, eight transparent TLocated search branches, unary PBData operand unwrap restricted to locations and VByteString, paired controls and production root-location assertions. Existing fixtures, predicate semantics and suite registration stay intact. Record precedes isolated commit/controller integration; scoped Dune gate remains required. No production stripping, map/golden/public-interface or PasCard artifact adjustment is approved.

## Map-driver R3 scoped supervisor clearance

Supervisor read the complete R3 independent review SHAfcfa09b6fcb63fa8937be30928caf72c4e6d8e4ceaa832fe2ddae7fbe2c19941 and cleared exactly run-candidates.py SHA554c4bb6407832616aac336b4c35c395f182ae1a76d0c94b35740256b438b146 for the planned bounded169 launcher. Twenty-three reviewed controls close parent-interruption and normal-leader/surviving-owned-group cleanup, preserve actual leader exit/raw streams, and reject incomplete cleanup. This is scoped supervisor clearance under existing user delegation. No Blaster/SIGKILL/escaped-descendant, compiler/map/audit/artifact acceptance follows. Bind only the final appropriate reviewed compiler pin after current lane diagnoses; c9 unbound pin preparation is not execution authorization for superseded source.
