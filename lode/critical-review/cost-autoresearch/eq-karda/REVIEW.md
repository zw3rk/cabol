verdict: REVISE
# Independent review of Karda spent-reference strictness
reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: grok-4.7

## Scope

Reviewed branch `family/eq-karda`, base `2f17eba11`, and exactly these commits:

- `180e1c172` — spending-boundary rule.
- `c5691ebb1` — value tests.
- `e16c1083e` — library type-count pin.

The new reference check passes the requested shape tests and the manifest guard. REVISE is for one name-resolution defect exposed by the explicitly requested adversarial acceptance probes. Unused program helpers named `constrTag`, `count`, or `constrFields` capture calls inside the shipped library. Compilation succeeds, but a well-formed context fails before the always-true policy can accept. This defect also exists on the base; it is not a regression introduced by these commits. It blocks this review because the user expressly required acceptance or a located compiler refusal for colliding names.

Read the lane work order, the ruling in `lode/language-family/cost-autoresearch-2026-10-13/PLAN.md:200`, the complete commit diff, the relevant Karda parser/checker/resolver/emitter and legacy boundaries, PasCard's unit/checker/lowering/decoder, the fixed harness source and help, and the author's scratch evidence and final report in `karda-run.log`.

Evidence roots used below:

```text
R = /Users/angerman/Projects/zw3rk/cabol-eq-karda
H = /Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost
B = /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin3
S = /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/karda-probes
A = /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/eq/karda
```

Commands below use these roots as abbreviations. Harness `*.argv.json` and probe `*-results.jsonl` preserve expanded argument arrays, including every concrete `pluc --arg` value and raw probe stdout/stderr. These are independent reviewer runs, not copied author results.

The evaluator reports exactly `pluc version 0.2.0`. Protocol-parameter SHA-256: `66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`. Base Karda executable SHA-256: `cfe656d33a6fca595a0703deef142ff9e16038f72efad28e70902aca04c5758b`. Reviewed executable SHA-256: `b0ad1a41152de6e51e60336fea19527bf2f25094f6ddf84936134a1ff65cb115`; the installed Karda link resolves to `_build/default/src/karda/karda_main.exe`.

No build, dune, lake, commit, push, or source edit was performed. The only worktree write is this dossier; programs, UPLC, logs, test outputs, and matrices are under S.

## The rule

### What PasCard checks

`src/pascard/lib/PlutusV3.pasunit:4` declares `TxOutRef = record constr 0` with `id: Bytes` and `idx: Integer`; line 49 places it in `SpendingScript`. `src/pascard/ep_check.ml:1070` obtains the opening from `Ep_schema.datum_open`; line 1094 retains its payload checks even if the policy never reads the reference. `src/pascard/ep_schema.ml:475` constructs the record check from the declared field types. `src/pascard/ep_lower.ml:325` emits it through `expect_record`.

`src/pascard/ep_decode.ml:237` first checks that Data is a constructor, then the constructor tag and exact list length. Lines 253 and 257 check bytes/integer Data kinds; line 305 checks both record fields. A wrong kind, tag, short list, or extra field reaches the explicit reject. `expect_bytes28` at line 261 is a separate operation and is not used for the transaction id. There is no id-length restriction and no sign/range restriction on the integer index.

Thus the exact reference shape is `Constr 0 [B any_bytes; I any_integer]`. This is the declared Plutus Data representation under review; it does not impose additional ledger transaction-id lengths or nonnegative-index constraints.

### What Karda checks

`src/karda/lib/PlutusV3.karda:32` declares the same tag and two field kinds (`PlutusV3.Bytes`, `PlutusV3.Integer`). Line 111 unconditionally binds `outRef:cast[TxOutRef;spending`txOutRef]` after the spending cast and before `unwrapJust` and the policy. It is ordinary library text, not a fixture name, source digest, or contract-specific branch.

`src/karda/locked_lib.ml:534` recognizes the two shape scalars; `locked_resolve.ml:42` gives them `NFShape` meanings; `locked_check.ml:801` carries those kinds into each cast. `src/karda/locked_emit.ml:405` checks constructor Data kind before `unConstrData`, tag 0, then each nonempty list position, field kind, tail, and finally an empty tail. Every failure branch is `C.TError`. It does not unwrap the fields to bytes/integers during this check. `locked_emit.ml:670` selects this path for a cast with shaped fields. Casts without shaped fields retain their historical path.

The shape matches PasCard exactly. The original cell is returned on success. Empty bytes, short/long bytes, zero, negative and arbitrary large integers pass. The unused binding's check is not eliminated: `always.karda` ignores both policy arguments yet rejects every malformed reference probe explicitly. With both a list reference and an integer datum, the result is still the reference's error term; with a good reference and that same integer datum, the older datum decoder faults. This proves ordering through the production compiler and evaluator.

The qualification is name resolution: the shape operation itself is sound, but some primitive calls elsewhere in this same boundary remain capturable by program helpers; see the required finding.

### Routes covered

| Route/boundary | New reference rule? | Evidence |
|---|---|---|
| Locked q-shaped `PlutusV3.spendingValidator[Module.Type; policy]` | Yes, in the shipped adapter, before datum/policy | Library line 111; 12 successful spending probe variants; locked matrix |
| Ordinary shaped `cast[PlutusV3.TxOutRef; raw_data]` | Yes wherever the cast is applied | `any-redeemer-cast.karda`: spending and minting contexts both accept good redeemer cells and explicitly reject bad ones |
| Locked `PlutusV3.anyValidator` without that explicit cast | No spent-reference decode | Library lines 196–203; `any-validator.karda` accepts all 18 reference variants |
| Locked `PlutusV3.validator` (no-purpose, zero-argument policy) | No context decode | Library lines 191–194; `validator-no-purpose.karda` accepts all 18 variants |
| Other five named purpose combinators | No spent-reference boundary; their purpose-specific payloads differ | Library lines 121–189, purpose rows in the guard; unchanged |
| Older narrowing `s: Spending` | No eager reference check; a named field is decoded only when read | `narrowing_impl.ml:2535` → `residual_sc_fragment.ml:3131`; legacy FC01 accepts empty/list/wrong-kind references |
| Older Script_argument, Constr-case/dispatch, source-truth/vector, parameter-aware and catalog/live-core spending routes | No added rule; use their existing shared residual boundaries | `surface.ml:3073` routes them separately; `script_argument_impl.ml:1082`, `constr_dispatch.ml:275`, `fc01_live_core.ml:364`, `fc05_live_core.ml:527`; no changed code in these paths |

`Surface.compile_body` at `src/karda/surface.ml:3073` sends automatic locked sources to `Locked_surface.compile`, before the other routes. Public CLI compile/check and family diagnostics reach this same locked implementation; the changed rule is not a separate CLI-only path. The work order expressly excludes changing the older boundary.

The adapter loader also permits an explicit sibling `PlutusV3.karda` replacement (`locked_lib.ml:675`, `:738`). This review's invariant is about the shipped adapter; I did not replace or rewrite the standard library in a probe. The register should not imply the compiler seals arbitrary user-supplied replacement adapter text.

## Matrix comparison

Executed `python3 "$S/run_harness.py"`. It runs the snapshot guard's `matrix` with every one of the 14 Karda manifest case IDs, first `--bindir "$B"`, then `--bindir "$R/_build/install/default/bin"`, followed by `compare`. The complete expanded commands are in S's `matrix-before.argv.json`, `matrix-after.argv.json`, and `compare.argv.json`.

Both matrix commands exited 0. The comparison exited 1 with exact first output line `9 flip(s)`, as expected for this strictness change. Matrices each contain 1,942 rows, mutation depth 8. All 14 snapshot source digests match the corresponding worktree files. All context names/digests, generator, evaluator and parameter identities match. No experiment errors occurred.

| Class | Before | After |
|---|---:|---:|
| Accept | 1,262 | 1,253 |
| Reject by check | 351 | 360 |
| Reject by evaluator fault | 329 | 329 |
| Error | 0 | 0 |

There are nine class (a) accept-to-explicit-reject changes, zero class (b) evaluator-to-check changes, zero reject-to-accept changes, and zero check-to-evaluator changes. All 18 explicitly assigned accepting context rows still accept. The other 1,933 rows keep both verdict and rejection kind. The 13 nonlocked case UPLC digests are unchanged.

| Case | Rows | Before accept/reject | After accept/reject |
|---|---:|---:|---:|
| fc00-karda-port | 92 | 74/18 | 74/18 |
| fc01-karda-claim | 202 | 122/80 | 122/80 |
| fc01-karda-port | 202 | 122/80 | 122/80 |
| fc01-karda-refund | 95 | 73/22 | 73/22 |
| fc02-karda-port | 103 | 78/25 | 78/25 |
| fc03-karda-port | 97 | 72/25 | 72/25 |
| fc04-karda-port | 140 | 104/36 | 104/36 |
| fc05-karda-cancel | 95 | 72/23 | 72/23 |
| fc05-karda-claim | 130 | 74/56 | 74/56 |
| fc05-karda-port | 247 | 144/103 | 144/103 |
| fc06-karda-port | 215 | 131/84 | 131/84 |
| fc06-karda-refund | 104 | 65/39 | 65/39 |
| fc07-karda-port | 102 | 70/32 | 70/32 |
| locked-fc01-karda | 118 | 61/57 | 52/66 |

Every changed row is on `locked-fc01-karda`, and every changed value is the spent reference or one of its two fields. The `wrong_kind` generator substitutes an integer for the reference/id and bytes for the index; missing/extra fields and tag changes violate the declared shape. The exact list matches all nine names in the author's `changed-rows.txt`.

| Context | Before | After |
|---|---|---|
| `malformed.reference_extra_field` | accept | reject/check |
| `malformed.reference_integer` | accept | reject/check |
| `malformed.reference_tag_1` | accept | reject/check |
| `mutate.vesting_claim.root.2.0.0:wrong_kind` | accept | reject/check |
| `mutate.vesting_claim.root.2.0.1:wrong_kind` | accept | reject/check |
| `mutate.vesting_claim.root.2.0:extra_field` | accept | reject/check |
| `mutate.vesting_claim.root.2.0:missing_field` | accept | reject/check |
| `mutate.vesting_claim.root.2.0:wrong_kind` | accept | reject/check |
| `mutate.vesting_claim.root.2.0:wrong_tag` | accept | reject/check |

No well-formed context changed. In addition to inspecting each flipped mutation, the four explicit good-reference boundary variants and their PasCard counterparts below confirm that newly checked byte lengths and integer signs are not extra restrictions.

## The 13 shapes

The snapshot guard generated these from the accepting vesting context; these are measured verdicts, not inferred source matches. `check` means an error term; `evaluator` means a builtin fault. All 13 now reject, ten by check and three by evaluator fault. The three newly covered references all reject by check.

| Shape | Before Karda | After Karda | PasCard |
|---|---|---|---|
| `datum_extra_field` | reject/check | reject/check | reject/check |
| `datum_integer` | reject/evaluator | reject/evaluator | reject/check |
| `datum_missing_field` | reject/evaluator | reject/evaluator | reject/check |
| `datum_tag_1` | reject/check | reject/check | reject/check |
| `maybe_integer` | reject/evaluator | reject/evaluator | reject/check |
| `maybe_just_empty` | reject/check | reject/check | reject/check |
| `maybe_just_extra` | reject/check | reject/check | reject/check |
| `maybe_nothing` | reject/check | reject/check | reject/check |
| `maybe_nothing_extra` | reject/check | reject/check | reject/check |
| `maybe_tag_2` | reject/check | reject/check | reject/check |
| `reference_extra_field` | accept | reject/check | reject/check |
| `reference_integer` | accept | reject/check | reject/check |
| `reference_tag_1` | accept | reject/check | reject/check |

The pre-existing datum/Maybe evaluator faults are outside this reference-only rule; they are not claimed as explicit checks.

## Remaining differences to PasCard

Executed the snapshot guard with `--case locked-fc01-pascard --bindir "$B"`; exit 0, exact summary `locked-fc01-pascard: 118 rows {'accept': 48, 'reject': 70}`. Karda's fixture has 118 rows, 52 accepts and 66 rejects. Paired the matrices by context name, asserting identical context SHA-256 for every pair, mutation depth/generator, evaluator and parameters. Sources necessarily differ across languages, so the same-source `guard compare` is not used to waive that identity requirement. `S/pascard-differences.json` preserves all pairs.

Four verdict differences remain: Karda accepts and PasCard rejects/checks each of these validity-bound mutations:

- `mutate.vesting_claim.root.0.7.0.0:extra_field`

- `mutate.vesting_claim.root.0.7.0.1:extra_field`

- `mutate.vesting_claim.root.0.7.0.1:wrong_tag`

- `mutate.vesting_claim.root.0.7.0:extra_field`

Twenty-four rejection-kind differences remain: both reject, Karda by evaluator fault and PasCard by check:

- `malformed.datum_integer`

- `malformed.datum_missing_field`

- `malformed.maybe_integer`

- `mutate.vesting_claim.root.0.7.0.0.0:wrong_kind`

- `mutate.vesting_claim.root.0.7.0.0:missing_field`

- `mutate.vesting_claim.root.0.7.0.0:wrong_kind`

- `mutate.vesting_claim.root.0.7.0.1:wrong_kind`

- `mutate.vesting_claim.root.0.7.0:missing_field`

- `mutate.vesting_claim.root.0.7.0:wrong_kind`

- `mutate.vesting_claim.root.0.7:missing_field`

- `mutate.vesting_claim.root.0.7:wrong_kind`

- `mutate.vesting_claim.root.0.8:extra_field`

- `mutate.vesting_claim.root.0.8:wrong_kind`

- `mutate.vesting_claim.root.0.8[0]:wrong_kind`

- `mutate.vesting_claim.root.0:missing_field`

- `mutate.vesting_claim.root.0:wrong_kind`

- `mutate.vesting_claim.root.2.1.0.1:wrong_kind`

- `mutate.vesting_claim.root.2.1.0:missing_field`

- `mutate.vesting_claim.root.2.1.0:wrong_kind`

- `mutate.vesting_claim.root.2.1:wrong_kind`

- `mutate.vesting_claim.root.2:missing_field`

- `mutate.vesting_claim.root.2:wrong_kind`

- `mutate.vesting_claim.root:missing_field`

- `mutate.vesting_claim.root:wrong_kind`

These 28 differences are INFO for the later ruling, not reasons for REVISE. No reference row differs. The author's final answer counts 24 kind differences but its written list omits `mutate.vesting_claim.root.0.7.0.0.0:wrong_kind`; the complete independent list above includes it.

## Adversarial probes

Executed `python3 "$S/run_probes.py"`, `python3 "$S/followup.py"`, and `python3 "$S/routes.py"`. Each compilation invokes the built Karda CLI and each evaluation invokes `pluc --costs-stdout FILE --arg CONCRETE_DATA`, with a timeout. There are 306 initial value evaluations, 36 follow-up evaluations, and 15 route evaluations. Raw arguments, outputs, return codes and verdict classification are preserved in `probe-results.jsonl`, `followup-results.jsonl`, and `route-results.jsonl`. Compilation logs and `probe-compiles.json` preserve successful compilation versus located refusal.

### Values beyond the 13 shapes and mutations

`always.karda` ignores the transaction and datum. `read-bound.karda` binds a datum deadline and reads that binding. Both are separate programs from the fixture. Each accepts all four good references and explicitly rejects all fourteen bad references:

| Good reference | Result on both programs and PasCard fixture |
|---|---|
| Empty bytes, index 0 | accept |
| Five-byte `c01tx`, index -1 | accept |
| 65-byte id, index 2^200 | accept |
| Empty bytes, index -(2^200) | accept |
| Bad reference | Result on both programs and PasCard fixture |
|---|---|
| Empty `Constr 0 []` | reject/check |
| List `[B id; I 0]` instead of constructor | reject/check |
| Map instead of constructor | reject/check |
| Bytes instead of constructor | reject/check |
| Integer instead of constructor | reject/check |
| Tag 0, two fields, integer id | reject/check |
| Tag 0, two fields, bytes index | reject/check |
| Id is a constructor containing a map with a list key and constructor value | reject/check |
| Index is a list containing a constructor containing a map | reject/check |
| Both kinds wrong: list id, map index | reject/check |
| Constructor tag 2^60, otherwise correct | reject/check |
| Constructor tag 1, otherwise correct | reject/check |
| Tag 0, correct fields plus third integer | reject/check |
| Tag 0 with just the id field | reject/check |

The two ordering probes give exact evaluator outputs:

```text
bad-ref-and-bad-datum: reject/check
always.uplc:152:173: Evaluation error: Encountered error term

good-ref-and-bad-datum: reject/evaluator
Type mismatch: unConstrData() failed: empty Data
```

The first diagnostic above abbreviates the absolute S prefix only; the complete stderr is in `followup-results.jsonl`.

### Name resolution

The following spending variants each accept all four good references and reject/check all fourteen bad ones:

- `datum-type-collision.karda` and `datum-type-collision-reverse.karda`: imported `Collision.karda` declares its own type `TxOutRef`, another type `ScriptContext`, and datum fields `cast` and `outRef`; opposite import orders.
- `local-type-name.karda`, `local-cast-name.karda`: policy bindings named `TxOutRef` and `cast`.
- `param-type-name.karda`: policy parameters named `TxOutRef` and `outRef`.
- `helper-type-name.karda`: program lambda named `TxOutRef`.
- `helper-unwrapJust-name.karda`, `helper-spendingValidator-name.karda`, `helper-spendingValidatorApply-name.karda`: colliding program lambdas with library helper/entry names.
- `rebound-entry.karda`: exported binding itself named `spendingValidator`.

`locked_check.ml:888` resets inlined library statics to library types, which protects `TxOutRef` from the imported type and caller bindings. Library lambdas take priority over program lambdas of those same names (`locked_resolve.ml:110`).

These unsupported forms refuse with a located diagnostic rather than compile a bypass:

```text
helper-cast-name: exit 1
KARD-E2827 line 108, column 17-line 108, column 28: symbol-key lookup reads the checked tx or datum parameter; this subject is bytes

helper-first-name: exit 1
KARD-E2905 line 103, column 3-line 103, column 7: `cast` checks a Constr data cell against the declared type VestingDatumV1.VestingDatum; this cell is a data list

alias-entry: exit 1
KARD-E2801 line 3, column 30-line 3, column 31: expected `[` (PlutusV3.spendingValidator[...])

rebinding-before-entry: exit 1
KARD-E2801 line 2, column 19-line 2, column 20: expected `{[` (a lambda definition) or `PlutusV3.` (a combinator) after `:`

inline-type: exit 1
KARD-E2801 line 2, column 31-line 2, column 32: expected `]` closing the PlutusV3.constrType application

any-explicit-cast of ctx`scriptInfo: exit 1
KARD-E2905 line 4, column 40-line 4, column 42: the script info is a checked value, not data: it cannot be passed as a call argument — read its views first (KRD-06)
```

The negative result is three unused helper names. A representative complete program is:

```karda
imports:`PlutusV3`VestingDatumV1;
constrTag:{[x]0};
logic:{[tx;datum] 1b };
c:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;logic];
PlutusV3.exportValidator[`c;c];
```

Substitute `count:{[x]0};` or `constrFields:{[x]x};` for the unused helper and the other reproducers result. All three compile with exit 0. On the same well-formed accepting context with `Constr 0 [B #; I 0]` as reference:

```text
always.karda: pluc exit 0
(program 1.1.0 (con unit ()))
({cpu: 22209589 | mem: 85399})

helper-constrTag-name.karda: pluc exit 1
helper-constrTag-name.uplc:164:139: Evaluation error: Encountered error term

helper-count-name.karda: pluc exit 1
helper-count-name.uplc:95:245: Evaluation error: Encountered error term

helper-constrFields-name.karda: pluc exit 1
Type mismatch: unListData((Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]])) failed: expected List (array), got major type 6 (tagged - possibly Constr)
```

The two error-term diagnostics abbreviate the absolute S prefix only. All four good boundary references fail in these three programs, not just the empty-id example. The base compiler produces the same failures, independently confirmed in `followup-results.jsonl`. No malformed-reference acceptance bypass was found in the shipped adapter. The defect is loss of valid acceptance, including an evaluator fault for a valid context.

### Register proposal and its DO/DON'T

The author proposes KRD-35 in `karda-run.log:109`: the spending combinator casts the reference before the datum, requires constructor/tag 0/two fields/bytes/integer, and ends at Error on a miss. Its DO explicitly promises an empty id, negative index, and `c01tx` can reach the policy; its DON'T lists wrong tag, extra field, nonconstructor, wrong kinds and missing field. It correctly excludes the older `s: Spending` route.

The shape, placement, negative-reference claims and legacy exception are true for the shipped adapter and were run in `always.karda`, `read-bound.karda`, the collision variants, and the legacy route. All DO/DON'T values have concrete evaluator evidence above. The unconditional DO promise is false when an otherwise unused program helper captures one of the adapter's primitives. Resolve the required name-resolution finding before applying this entry. For precision, describe the shipped `PlutusV3` adapter; sibling replacement adapter text is intentionally loadable and is not compiler-sealed.

## Cost

Executed the snapshot `measure.py` before and after on all 14 Karda cases through `run_harness.py`; both exited 0. The locked fixture accepting run reproduces every author number:

| Locked vesting `vesting_claim` | CPU | Memory | Witness bytes | Fee, lovelace | Reference-script fee, lovelace |
|---|---:|---:|---:|---:|---:|
| Before | 31,118,398 | 114,552 | 962 | 51181.2868958 | 23283.2868958 |
| After | 36,886,328 | 137,775 | 1,175 | 62309.1217488 | 28234.1217488 |
| Delta | +5,767,930 | +23,223 | +213 | +11127.8348530 | +4950.8348530 |

Flat bytes are 956 → 1,169; witness size is the flat script double-wrapped in CBOR. Pinned prices are 44 lovelace/byte, 0.0577/memory unit and 0.0000721/CPU unit. Fee excludes the fixed transaction fee, as specified by the harness.

All 17 accepting rows of the other 13 cases have identical CPU, memory, witness bytes, fee and UPLC digest. Their values are preserved in `cost-before.json` and `cost-after.json`:

| Case / accepting contexts | CPU, before = after | Memory | Witness | Fee, lovelace |
|---|---:|---:|---:|---:|
| fc00-karda-port / spending_empty | 7,745,846 | 22,985 | 196 | 10508.7099966 |
| fc01-karda-claim / vesting_at_deadline | 33,584,730 | 125,987 | 1040 | 55450.908933 |
| fc01-karda-claim / vesting_claim | 33,584,730 | 125,987 | 1040 | 55450.908933 |
| fc01-karda-port / vesting_at_deadline | 33,584,730 | 125,987 | 1040 | 55450.908933 |
| fc01-karda-port / vesting_claim | 33,584,730 | 125,987 | 1040 | 55450.908933 |
| fc01-karda-refund / refund_custodian | 12,767,456 | 49,754 | 446 | 23415.3393776 |
| fc02-karda-port / hello_ok | 13,944,614 | 54,416 | 499 | 26101.2098694 |
| fc03-karda-port / multisig_two | 29,808,531 | 124,757 | 760 | 42787.6739851 |
| fc04-karda-port / mint_one | 17,288,576 | 68,712 | 634 | 33107.1887296 |
| fc05-karda-cancel / vault_literal_cancel | 17,965,440 | 72,107 | 648 | 33967.882124 |
| fc05-karda-claim / vault_literal_claim | 48,079,330 | 186,872 | 2499 | 124205.034093 |
| fc05-karda-port / vault_family_cancel | 30,683,785 | 114,937 | 3695 | 171424.1657985 |
| fc05-karda-port / vault_family_claim | 73,639,903 | 279,875 | 3695 | 184038.2245063 |
| fc06-karda-port / htlc_family_claim | 36,461,512 | 135,239 | 2411 | 116516.1653152 |
| fc06-karda-port / htlc_family_refund | 48,209,847 | 179,156 | 2411 | 119897.2311687 |
| fc06-karda-refund / refund_seller_2000 | 23,588,316 | 89,401 | 1098 | 55171.1552836 |
| fc07-karda-port / gift_locked | 15,843,387 | 47,046 | 404 | 21632.8624027 |

The additional cost is reasonable for the explicit shape check: a single two-field walk, no separate list-length walk followed by projections, and no unnecessary scalar unwrapping. I found no plainly redundant operation requiring revision. Selecting success/error branches directly with a Data chooser rather than classifying then comparing could be a future measured experiment; no cheaper-cost claim is made here and no optimization was attempted.

## Tests and pins

Read every test/pin edit. `test/karda/test_karda_txoutref_strict.ml:125` distinguishes exactly `Failure("error term")` from builtin failures; it is value-level evaluation of compiled artifacts. Lines 147–154 test good reference boundaries. Lines 156–169 test the three newly rejected shapes, wrong field kinds, and a short reference. Lines 171–178 test a second real policy that does not read the reference. This is discriminating coverage: accepting the malformed reference or turning it into an evaluator fault fails the assertion.

Ran the already-built executables directly, sequentially, with cwd S and `OUNIT_RUNNER=sequential`, each under a 120-second subprocess timeout. No dune was invoked:

```text
$R/_build/default/test/karda/test_karda_txoutref_strict.exe
exit 0
...
Ran: 3 tests in: 0.02 seconds.
OK

$R/_build/default/test/karda/test_ep_karda_m4.exe
exit 0
....................................................
Ran: 52 tests in: 0.44 seconds.
OK
```

Only one pin changed: `test/karda/test_ep_karda_m4.ml:283`, `test_lib_parse_counts`, exact library type count 9 → 10, matching the added `TxOutRef` declaration. This is a declaration-count pin, not a generated byte/cost pin and not a weaker behavior assertion. No ceiling was raised, no behavior assertion was weakened, and no other pin moved. The new suite currently lacks the primitive-collision positive tests required by the finding.

### Unchanged files and sweep

`git diff --name-only 2f17eba11..HEAD` lists only six Karda implementation/library files and three Karda test/build-declaration files. It lists no locked fixture, PasCard/other-language file, lode file, example or corpus source. Initial git status was clean. The final untracked dossier is the sole worktree change.

Compared SHA-256 of every locked fixture with `git show 2f17eba11:PATH`, the worktree, and the fixed snapshot. All three copies match in each language:

| Fixture | SHA-256, base = worktree = snapshot |
|---|---|
| family_vesting_claim.abas | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` |
| family_vesting_claim.cabol | `8d249a7e6ba3f89254539fdb643c9450851fdf458ae34a1efb48cd357ce84af5` |
| family_vesting_claim.clog | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` |
| family_vesting_claim.karda | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` |
| family_vesting_claim.pascard | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` |

Executed the requested command:

```sh
python3 scripts/test/family/route_sweep.py --langs karda --out "$S/sweep.jsonl"
```

Exit 0. Exact output:

```text
  … 100/155 (HOLD 100 IMPROVE 0 REGRESS 0)
sweep: 155 rows  HOLD 155  IMPROVE 0  REGRESS 0
  karda     HOLD 155  IMPROVE   0  REGRESS   0
```

## Findings with severity and exact required changes

### MEDIUM — required: library primitive calls resolve to unused user helpers

**Evidence:** `src/karda/locked_check.ml:546` resolves every `ECall` against statics/program lambdas before selecting primitives at line 556. `src/karda/locked_resolve.ml:110` prioritizes library lambdas but retains user lambdas after them, even inside library bodies. No library lambda defines `constrTag`, `count` or `constrFields`, so a caller's helper with that name wins. This captures the calls at `src/karda/lib/PlutusV3.karda:109`, `:102`, and `:101`. The isolated programs, compile exit 0 and exact pluc failures are reproduced above and preserved under S.

**Impact:** a correct reference and datum in an accepting context reject in an always-true policy simply because an unused helper is declared. One collision turns a valid context into a builtin fault. This violates the user's positive name-resolution acceptance criterion. It predates this diff; it is not a forbidden change in the manifest matrices, and the reference shape guard itself remains enforced.

**Required changes, in one fix round:**

1. Make calls authored inside the shipped PlutusV3 library resolve their primitives in the library's own scope, preserving explicitly passed user callbacks and the documented ability for program code to shadow primitives in its own scope. An acceptable alternative is a located compiler refusal at the user's conflicting declaration/application; silently compiling the altered boundary is not acceptable. Cover at least `cast`, `constrTag`, `constrFields`, `count`, and `first` rather than patching these three reproducers individually.
2. Add value-level positive and negative regression coverage for an otherwise always-accept spending program with unused colliding helpers. For each name, compilation must either refuse with a located diagnostic or the good references must accept and the malformed references must end at the script's error term. Include the already passing imported `TxOutRef`/field collision and reversed-import controls so the fix does not break legitimate user names.
3. Re-run the affected built value tests, the positive/negative collision probes, and the before/after Karda matrix comparison. Preserve the nine authorized reference flips, every assigned acceptance, and no newly accepted malformed row. If hygiene repairs change previously captured programs outside the manifest, record those changes explicitly as this requested fix.

No required change concerns the older spending route, the 28 remaining PasCard differences, or a speculative cost optimization. After the name-resolution fix, the register's DO/DON'T should be rerun before applying the entry.

## What you did not check

- No rebuilding or source-to-binary reproducibility check; the supplied binaries were used and their digests recorded, as instructed.
- No full Karda/backend suite rerun. The two relevant prebuilt executables ran; the author's broader suite logs are not presented as independent reviewer runs.
- No dune, lake, Lean, Blaster proof qualification, golden rebaseline, live-chain deployment or alternate evaluator/cost-model run.
- No exhaustive test of every custom sibling PlutusV3 adapter, arbitrary imported module or possible name. Ordinary imported datum collisions, policy/local names, helper/primitive names, aliases/rebinding and two import orders were exercised.
- No cost optimization, alternative implementation measurement, or wider language strictness repair. Costs are evaluator execution units, not compiler latency or a production-readiness claim.
