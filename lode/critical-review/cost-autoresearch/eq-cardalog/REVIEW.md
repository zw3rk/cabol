verdict: REVISE
# CardaLog spent-reference strictness review
reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: grok-4.7

## Scope

Reviewed `family/eq-cardalog` at `276c859d4`, against `2f17eba11`, including `6ed20cbd3` (rule), `bab4c8b81` (tests), and `276c859d4` (fingerprint). I did not author these changes. This is a bounded independent semantic review of the author's work order and ruling 1 of `lode/language-family/cost-autoresearch-2026-10-13/PLAN.md:200`. The ordinary fixture result is correct, but two schema-resolution defects prevent the rule from holding for every locked spending program.

Read the work order at `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/eq/cardalog-prompt.txt`, the author's final report `.../takeover/eq/cardalog-run.log`, and the author's matrices, changed rows, and costs under `.../takeover/eq/cardalog/`.

All new programs, scripts, UPLC, verdicts, and raw evaluator outputs are under:

`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cardalog-probes`

Commands below use these exact path definitions:

```sh
CARDALOG_REVIEW_REPO=/Users/angerman/Projects/zw3rk/cabol-eq-cardalog
CARDALOG_REVIEW_SNAP=/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap
CARDALOG_REVIEW_BASE=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin3
CARDALOG_REVIEW_BIN=/Users/angerman/Projects/zw3rk/cabol-eq-cardalog/_build/install/default/bin
CARDALOG_REVIEW_PROBES=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cardalog-probes
```

Ran `git log --oneline 2f17eba11..HEAD`, `git diff 2f17eba11..HEAD`, `git diff --check 2f17eba11..HEAD` (exit 0), and the snapshot harness's help commands and source. No build, dune, lake, Lean, commit, push, or change to the implementation was made. The initial worktree was clean. The only review file added inside it is this dossier.

The default and installed candidate CardaLog executables resolve to the same built executable, SHA-256 `5d1dee30fe89f119edd3e4e7846541f47bf3082db6cbc00836163231cd9b8e1d`. The base executable is SHA-256 `ed88ff2df8f2c02a258a4269096309c63c0595943afd170cd8b698f756162317`. Evaluator: `pluc version 0.2.0`. Pinned harness parameter SHA-256: `66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`.

The commit diff changes exactly:

```text
src/cardalog/lib/cardano_plutus_v3.clog
src/cardalog/locked_lower_common.ml
test/cardalog/test_locked_fixture.ml
test/cardalog/test_locked_library.ml
test/cardalog/test_locked_m4.ml
```

There are no commit changes to PasCard, other languages, lode, examples, corpus sources, or locked fixtures. I compared all five fixture bytes to `git show 2f17eba11:<path>` and independently computed their SHA-256 values:

| Fixture suffix | SHA-256 (base and worktree identical) |
|---|---|
| `.abas` | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` |
| `.cabol` | `8d249a7e6ba3f89254539fdb643c9450851fdf458ae34a1efb48cd357ce84af5` |
| `.clog` | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` |
| `.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` |
| `.pascard` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` |


The snapshot source bytes equal the worktree bytes for every CardaLog and PasCard manifest source. Thus the snapshot's default source root did not substitute different programs in this review.

## The rule

### What PasCard checks

`src/pascard/lib/PlutusV3.pasunit:4` declares `TxOutRef = record constr 0` with `id: Bytes` and `idx: Integer`; `:49` places that record in `SpendingScript`. The record has no transaction-ID length restriction and no index sign/range restriction. In particular, Bytes is not PaymentKeyHash (which has a separate 28-byte check).

`src/pascard/ep_check.ml:1066` derives the datum opening from the resolved spending case and carries its payload checks into the lowered program. `src/pascard/ep_schema.ml:491` turns the non-datum record into `Check_record` using its declared constructor tag and scalar kinds. `src/pascard/ep_lower.ml:300` checks these other ScriptInfo fields before entering the datum envelope; `:324` calls `D.expect_record` regardless of whether the policy uses the out-reference fields.

`src/pascard/ep_decode.ml:305` checks: Data is Constr, constructor tag is 0, field list has exactly 2 elements, first field is bytes, second is integer. `expect_constr_exact` at `:237` uses chooseData before unConstrData; `check_list_len` at `:210` proves length before projections; scalar checks at `:254` and `:258` use chooseData before unBData/unIData. A mismatch executes the reject term. No byte length or integer value is checked for this record. This comparison concerns the locked spending/datum cast used by the fixture, not a claim about all PasCard routes.

### What CardaLog checks

The new record is source-declared at `src/cardalog/lib/cardano_plutus_v3.clog:38` and `:39`: bytes scalar `tx_out_id`, constructor `tx_out_ref` at tag 0, with fields `(tx_out_id, integer)`. This is not a fixture-name, source-text, or vesting-policy special case.

`src/cardalog/locked_lower_common.ml:314` visits a constructor pattern's declared field types. At `:337`–`:343`, a scalar record under `script_info` gets `expect_scalar_record` before the field pattern is ignored, bound, or matched. With only the standard library declarations, `expect_scalar_record` at `:266` checks exactly PasCard's reference shape: Constr kind, tag 0, exact field count 2, bytes kind then integer kind. It uses chooseData before unConstrData and nullList before each headList/tailList. The scalar values do not need an additional unBData/unIData because only their kinds are required. No length/sign/range restriction is added.

On a mismatch this routine returns the lowering mode's failure (`false` for boolean goals); the validator's normal final branch becomes `(error)`. My raw pluc probes distinguish this from builtin faults. Malformed outer ScriptContext, ScriptInfo, datum, or Maybe values can still fault in pre-existing decode paths; that is reported below and is outside the reference rule.

However, the declaration lookup is not stable under additional imports. `constructors_of_type` at `:217` merges same-named type heads from every module; `script_info_scalar_record` at `:235` only recognizes a singleton and silently returns None otherwise. `scalar_kind_of_field` at `:211` resolves a scalar by the environment's first import, rather than its owning schema. These are the required findings, not fixture exceptions.

### Routes covered

| Route / boundary | Does this change supply the reference rule? | Evidence / limit |
|---|---|---|
| Default `cardalog compile FILE -o OUT` for a `:- module` program with a `spending_script` head | Yes with the unambiguous standard schema; defective under collisions | `cardalog_tooling.ml:2117`, `:1575`; `locked_lower.ml:259`; shared pattern code `locked_lower_common.ml:343` |
| Locked helper/library head that destructures a `script_info` as `spending_script` | Same check, including a ScriptInfo first bound to a variable | `locked_lower.ml:246`; own `helper.clog` probe passes all 22 cases |
| Locked `cost` / `map` and direct `Locked_lower.compile` clients | Same lowering and same limitation | `cardalog_main.ml:817`; `cardalog_tooling.ml:1617`; built fixture test uses direct compile |
| Locked spending head with `_`, `_Ref`, or `Ref` in the reference position | Check runs even when unused or passed to a helper | own ignored, named, and exact register-DO programs |
| Locked whole context or whole ScriptInfo left as an ignored/bound variable without later spending destructuring | No new check | `locked_heads.ml:295` and `:376`; `locked_lower_common.ml:302` and `:309`. Own `any_info` and `any_context` programs accept all 22 variants. These clauses do not decode the spending boundary and were already permissive; this is not a requested revision. |
| Locked MINTING / REWARDING / CERTIFYING / VOTING / PROPOSING head | No spent-reference field exists at that boundary | own five purpose programs accept their matching purpose and reject the other five. The new scalar-record rule does not run there. |
| TxOutRef in TxInInfo or a raw value outside a matched `script_info` constructor | No new recursive/general TxOutRef validation | guard is restricted to `type_head = "script_info"` at `locked_lower_common.ml:231` |
| Older canonical narrowing (`script(Ctx, spending(_Ref, just(D)))`), including public `compile --source` profile | No new rule | `residual_sc_narrowing.ml:1713`–`:1760`; separate `public_narrowing_compile` route. The family FC01/FC07 profile artifacts are unchanged. |
| Older typed / bounded-auth / family-port and dispatcher routes | No new rule from this change | `cardalog_tooling.ml:2291`, `:2324`, `:2451`; `Family_ports`, `Surface`, and shared residual builders do not call `Locked_lower_common`. All measured FC00–FC07 CardaLog UPLC digests are identical before/after. |
| Retired line-oriented legacy surface | No reachable new boundary | public compiler refuses it (`cardalog_tooling.ml:2430`); not a route covered by this change |

Binding the reference to a name does not bypass the ordinary check. Binding ScriptInfo to a name and later decoding it in a declared helper also does not bypass it. Adding a second schema constructor does bypass a genuine spending head, which is a defect.

## Matrix comparison

Reproduced every CardaLog case in the snapshot manifest, base and candidate, plus PasCard's locked fixture. The exact case selection is all 16 CardaLog ids in the table below. The saved runner expands those ids into repeated `--case` flags and records each matrix's compiler path/digest and compile argv.

```sh
PYTHONDONTWRITEBYTECODE=1 python3 "$CARDALOG_REVIEW_PROBES/reproduce.py"
```

That runner invokes:

```sh
python3 "$CARDALOG_REVIEW_SNAP/scripts/cost/guard.py" matrix --bindir "$CARDALOG_REVIEW_BASE" --out "$CARDALOG_REVIEW_PROBES/matrix-before.json" [all 16 CardaLog --case flags]
python3 "$CARDALOG_REVIEW_SNAP/scripts/cost/guard.py" matrix --bindir "$CARDALOG_REVIEW_BIN" --out "$CARDALOG_REVIEW_PROBES/matrix-after.json" [the same flags]
python3 "$CARDALOG_REVIEW_SNAP/scripts/cost/guard.py" matrix --bindir "$CARDALOG_REVIEW_BASE" --out "$CARDALOG_REVIEW_PROBES/matrix-pascard.json" --case locked-fc01-pascard
python3 "$CARDALOG_REVIEW_SNAP/scripts/cost/guard.py" compare "$CARDALOG_REVIEW_PROBES/matrix-before.json" "$CARDALOG_REVIEW_PROBES/matrix-after.json" --out "$CARDALOG_REVIEW_PROBES/compare.json"
```

Each matrix exits 0. Compare exits 1 with exact stderr `9 flip(s)`; the nine expected changes are listed below. There are 1,897 measured rows across 14 cases, and two declared exclusions (FC04 port and FC06 port). No experiment errors occurred.

| Class | Base | Candidate |
|---|---:|---:|
| accept | 1,220 | 1,211 |
| reject/check | 362 | 371 |
| reject/evaluator | 315 | 315 |
| experiment error | 0 | 0 |
| named accepting controls | 18/18 accept | 18/18 accept |

| Case | Rows | Accept before → after | Reject/check before → after | Reject/evaluator before → after |
|---|---:|---:|---:|---:|
| `fc00-cardalog-port` | 92 | 74 → 74 | 12 → 12 | 6 → 6 |
| `fc01-cardalog-claim` | 202 | 116 → 116 | 42 → 42 | 44 → 44 |
| `fc01-cardalog-port` | 202 | 116 → 116 | 42 → 42 | 44 → 44 |
| `fc01-cardalog-refund` | 95 | 73 → 73 | 14 → 14 | 8 → 8 |
| `fc02-cardalog-port` | 103 | 78 → 78 | 16 → 16 | 9 → 9 |
| `fc03-cardalog-port` | 97 | 72 → 72 | 15 → 15 | 10 → 10 |
| `fc04-cardalog-port` | excluded | — | — | — |
| `fc05-cardalog-cancel` | 95 | 73 → 73 | 14 → 14 | 8 → 8 |
| `fc05-cardalog-claim` | 130 | 74 → 74 | 26 → 26 | 30 → 30 |
| `fc05-cardalog-dispatch` | 247 | 144 → 144 | 51 → 51 | 52 → 52 |
| `fc06-cardalog-claim` | 95 | 71 → 71 | 15 → 15 | 9 → 9 |
| `fc06-cardalog-dispatch` | 215 | 131 → 131 | 44 → 44 | 40 → 40 |
| `fc06-cardalog-port` | excluded | — | — | — |
| `fc06-cardalog-refund` | 104 | 70 → 70 | 18 → 18 | 16 → 16 |
| `fc07-cardalog-port` | 102 | 70 → 70 | 19 → 19 | 13 → 13 |
| `locked-fc01-cardalog` | 118 | 58 → 49 | 34 → 43 | 26 → 26 |


Change classes: 9 accept → reject/check; 0 evaluator → check; 0 reject → accept; 0 check → evaluator; 1,888 unchanged rows. All nine changed references violate the declared Plutus V3 TxOutRef shape. No well-formed row changed verdict in this manifest. Every baseline accepting row outside those nine remains accepting. All non-locked family artifact UPLC digests are unchanged, as well as their row verdicts and rejection kinds.

| Context (all on `locked-fc01-cardalog`) | Before | After | Defect in the reference |
|---|---|---|---|
| `malformed.reference_extra_field` | accept | reject/check | 3 fields instead of 2 |
| `malformed.reference_integer` | accept | reject/check | integer instead of constructor |
| `malformed.reference_tag_1` | accept | reject/check | constructor tag 1 instead of 0 |
| `mutate.vesting_claim.root.2.0.0:wrong_kind` | accept | reject/check | id is integer instead of bytes |
| `mutate.vesting_claim.root.2.0.1:wrong_kind` | accept | reject/check | index is bytes instead of integer |
| `mutate.vesting_claim.root.2.0:extra_field` | accept | reject/check | 3 fields instead of 2 |
| `mutate.vesting_claim.root.2.0:missing_field` | accept | reject/check | 1 field instead of 2 |
| `mutate.vesting_claim.root.2.0:wrong_kind` | accept | reject/check | integer instead of constructor |
| `mutate.vesting_claim.root.2.0:wrong_tag` | accept | reject/check | constructor tag 1 instead of 0 |


I joined the author's `changed-rows.tsv` against this independent list on case, context name, before verdict/kind, and after verdict/kind: **9/9 exact, no missing or extra row**. The author's full before/after matrices also match the independent statuses, verdicts, rejection kinds, and context digests for all 16 cases. This manifest result does not cover import-collision programs. A well-formed probe changes from accept to reject outside the manifest (finding R1).

## The 13 shapes

The candidate rejects all 13 named shapes: 9 explicit checks and 4 evaluator faults. PasCard rejects all 13 by explicit check.

| Named shape | Base CardaLog | Candidate CardaLog | PasCard |
|---|---|---|---|
| `datum_extra_field` | reject/check | reject/check | reject/check |
| `datum_integer` | reject/evaluator | reject/evaluator | reject/check |
| `datum_missing_field` | reject/evaluator | reject/evaluator | reject/check |
| `datum_tag_1` | reject/check | reject/check | reject/check |
| `maybe_integer` | reject/evaluator | reject/evaluator | reject/check |
| `maybe_just_empty` | reject/evaluator | reject/evaluator | reject/check |
| `maybe_just_extra` | reject/check | reject/check | reject/check |
| `maybe_nothing` | reject/check | reject/check | reject/check |
| `maybe_nothing_extra` | reject/check | reject/check | reject/check |
| `maybe_tag_2` | reject/check | reject/check | reject/check |
| `reference_extra_field` | accept | reject/check | reject/check |
| `reference_integer` | accept | reject/check | reject/check |
| `reference_tag_1` | accept | reject/check | reject/check |


Ran pluc directly for every row and saved argv, return code, stdout, and stderr in `13-shapes-raw.json`. Every rejection returns exit 1, with empty stdout. The nine explicit checks report:

```text
<probe-dir>/matrix-after.json.work/locked-fc01-cardalog.uplc:431:68: Evaluation error: Encountered error term
```

The four retained faults are exact:

```text
maybe_just_empty: Evaluation error: headList: empty list
maybe_integer: Type mismatch: unConstrData() failed: empty Data
datum_missing_field: Evaluation error: headList: empty list
datum_integer: Type mismatch: unConstrData() failed: empty Data
```

`maybe_nothing` is a valid absent-Maybe encoding rejected by this claim policy's required Just datum; the harness includes it among its 13 named malformed/unsuitable shapes. None of the nine changed rows is merely an absent datum or a policy failure on a well-typed reference.

## Remaining differences to PasCard

Compared by row name and verified context SHA-256 equality for all 118 fixture rows. These are two independently compiled source fixtures, so I joined the rows directly rather than waiving the guard's same-source constraint. The independent results are saved in `pascard-differences.json` and agree with the author's stated counts.

One verdict difference:

| Context | CardaLog | PasCard |
|---|---|---|
| `mutate.vesting_claim.root.0.8:extra_field` | accept | reject/check |

This mutation adds an integer to the signatories list. CardaLog's successful membership search does not validate that later element; PasCard rejects it.

The following 26 rows differ only in rejection kind: **CardaLog reject/evaluator, PasCard reject/check**:

```text
malformed.datum_integer
malformed.datum_missing_field
malformed.maybe_integer
malformed.maybe_just_empty
mutate.vesting_claim.root.0.7.0.0.0:wrong_kind
mutate.vesting_claim.root.0.7.0.0:missing_field
mutate.vesting_claim.root.0.7.0.0:wrong_kind
mutate.vesting_claim.root.0.7.0.1:wrong_kind
mutate.vesting_claim.root.0.7.0:missing_field
mutate.vesting_claim.root.0.7.0:wrong_kind
mutate.vesting_claim.root.0.7:missing_field
mutate.vesting_claim.root.0.7:wrong_kind
mutate.vesting_claim.root.0.8:wrong_kind
mutate.vesting_claim.root.0.8[0]:wrong_kind
mutate.vesting_claim.root.0:missing_field
mutate.vesting_claim.root.0:wrong_kind
mutate.vesting_claim.root.2.1.0.0:wrong_kind
mutate.vesting_claim.root.2.1.0.1:wrong_kind
mutate.vesting_claim.root.2.1.0:missing_field
mutate.vesting_claim.root.2.1.0:wrong_kind
mutate.vesting_claim.root.2.1:missing_field
mutate.vesting_claim.root.2.1:wrong_kind
mutate.vesting_claim.root.2:missing_field
mutate.vesting_claim.root.2:wrong_kind
mutate.vesting_claim.root:missing_field
mutate.vesting_claim.root:wrong_kind
```

These pre-existing differences are for a later ruling. They do not require revision in this lane. The three named spent-reference shapes now agree with PasCard.

## Adversarial probes

```sh
PYTHONDONTWRITEBYTECODE=1 python3 "$CARDALOG_REVIEW_PROBES/adversarial.py"
PYTHONDONTWRITEBYTECODE=1 python3 "$CARDALOG_REVIEW_PROBES/replay-findings.py"
```

Both exit 0. Scripts compile through the installed public `cardalog compile ... -o ...` route and evaluate actual emitted UPLC with `pluc --costs-stdout FILE --arg ARG`. Each subprocess is bounded. Results and exact raw outputs are in `adversarial-results.json`, `collisions-register-results.json`, `base-collisions.json`, and `findings-replay.json`. No reconstructed output or source-text assertion was used as a verdict.

Three programs other than the fixture received all 22 reference variants (5 valid, 17 invalid):

```prolog
% ignored.clog, with normal locked module/import/plutus/export directives:
go(script_context(_, _, spending_script(_, _))).

% named.clog:
go(script_context(Tx, R, spending_script(Ref, Datum))) :- ok(Ref).
ok(_).

% helper.clog declares check_info/1 as (script_info, in), semidet:
go(script_context(_, _, Info)) :- check_info(Info).
check_info(spending_script(_, _)).
```

All three accept all five valid values and explicitly reject all 17 invalid values: **15 accept controls, 51 reject/check controls, no evaluator faults**. The empty constructor, list/map/bytes reference, deeply nested kinds, swapped kinds, and very large tag are not all exercised by the harness's local mutation set. Valid empty bytes, zero, negative integers, short bytes, long bytes, and huge integers demonstrate that no unintended length/range law was added.

| Probe variants | Reference value | Result on ignored, named, and helper programs |
|---|---|---|
| valid32_zero | `Constr 0 [32 bytes, I 0]` | accept |
| valid_empty_zero | `Constr 0 [B #, I 0]` | accept |
| valid_empty_negative | `Constr 0 [B #, I -1]` | accept |
| valid_one_byte_negative | `Constr 0 [B #78, I -(2^100)]` | accept |
| valid_4096_byte_huge_integer | `Constr 0 [4096 bytes, I 2^128]` | accept |
| empty_constructor | `Constr 0 []` | reject/check |
| list_as_reference | `List [B #78, I 0]` | reject/check |
| empty_map_as_reference | `Map []` | reject/check |
| bytes_as_reference | `B #78` | reject/check |
| integer_as_reference | `I 42` | reject/check |
| tag_one | `Constr 1 [B #78, I 0]` | reject/check |
| extra_field | `Constr 0 [B #78, I 0, I 1]` | reject/check |
| tag_very_large | `Constr 9223372036854775807 [B #78, I 0]` | reject/check |
| id_is_integer | `Constr 0 [I 7, I 0]` | reject/check |
| index_is_bytes | `Constr 0 [B #78, B #]` | reject/check |
| both_wrong_kinds | `Constr 0 [I 0, B #]` | reject/check |
| id_is_deep_constructor, id_is_list, id_is_map | first field is nested Constr/List/Map, second is `I 0` | reject/check |
| index_is_deep_constructor, index_is_list, index_is_map | first field is bytes, second is nested Constr/List/Map | reject/check |


Example exact plain-program output for an accepted boundary value:

```text
(program 1.1.0 (con unit ()))
({cpu: 10073092 | mem: 39310})
```

A rejected variant on the exact register-DO program returns exit 1 and exact stderr suffix `register_do-candidate-replay.uplc:94:68: Evaluation error: Encountered error term`.

The extra-import program `extended.clog` compiles but accepts **22/22**, including all 17 malformed values. The scalar collision program rejects byte-valued IDs and accepts an integer ID. Full reproducers and exact required changes are in the findings section.

Also exercised a whole-ScriptInfo binding, a whole-context binding, and one locked program for each other purpose. Their behavior matches the route limits above; a whole-ScriptInfo variable acquires the rule when a declared helper destructures it.

### Proposed register entry

Read the proposed entry in `.../takeover/eq/cardalog-run.log:80`–`:88`. Its record-shape description, unrestricted byte length/integer value, and explicit error path are accurate for the normal unambiguous library imports. Its universal statements (“A locked spending clause checks…” and wrong kind/count/tag ending in the error term) are **not yet true for all compiled spending clauses** because of R1/R2. Do not register the entry as an unconditional compiler law before those repairs.

Ran the exact DO with the normal locked skeleton:

```prolog
go(script_context(_Tx, _R, spending_script(_Ref, _D))).
```

`register_do.clog` accepts empty bytes with index -1 and bytes with index 0. It rejects the exact DON'T values (tag 1, third field, integer replacing the reference), all by error term. It also explicitly rejects an integer ID. The proposal's examples pass as written; its universal law is what fails under additional imports. Repairing the compiler and re-running these examples is sufficient; the older canonical route remains outside the proposed locked-spending law.

## Cost

Reproduced with the snapshot `measure.py`, every CardaLog manifest case, both compiler directories. Commands are in `reproduce.py`, equivalent to:

```sh
python3 "$CARDALOG_REVIEW_SNAP/scripts/cost/measure.py" --bindir "$CARDALOG_REVIEW_BASE" --out "$CARDALOG_REVIEW_PROBES/measure-before.json" [all 16 CardaLog --case flags]
python3 "$CARDALOG_REVIEW_SNAP/scripts/cost/measure.py" --bindir "$CARDALOG_REVIEW_BIN" --out "$CARDALOG_REVIEW_PROBES/measure-after.json" [the same flags]
```

Both exit 0. These are on-chain execution CPU/memory units and double-CBOR witness bytes, not host compile latency. Fee uses the snapshot's pinned execution/byte prices and excludes the fixed transaction fee. Plain numbers in the following table are identical before and after:

| Case / accepting context | CPU before → after | Memory before → after | Witness bytes before → after | Fee before → after (lovelace) |
|---|---:|---:|---:|---:|
| `fc00-cardalog-port` / `spending_empty` | 9745846 | 35485 | 285 | 15290.1599966 |
| `fc01-cardalog-claim` / `vesting_at_deadline` | 45726021 | 169895 | 1385 | 74039.7876141 |
| `fc01-cardalog-claim` / `vesting_claim` | 45726021 | 169895 | 1385 | 74039.7876141 |
| `fc01-cardalog-port` / `vesting_at_deadline` | 45726021 | 169895 | 1385 | 74039.7876141 |
| `fc01-cardalog-port` / `vesting_claim` | 45726021 | 169895 | 1385 | 74039.7876141 |
| `fc01-cardalog-refund` / `refund_custodian` | 13352906 | 51950 | 463 | 24332.2595226 |
| `fc02-cardalog-port` / `hello_ok` | 14578064 | 56912 | 517 | 27082.9008144 |
| `fc03-cardalog-port` / `multisig_two` | 28924677 | 121597 | 736 | 41485.6161117 |
| `fc05-cardalog-cancel` / `vault_literal_cancel` | 13304792 | 51650 | 436 | 23123.4805032 |
| `fc05-cardalog-claim` / `vault_literal_claim` | 34192663 | 137212 | 1284 | 66878.4234023 |
| `fc05-cardalog-dispatch` / `vault_family_cancel` | 30683785 | 114937 | 3695 | 171424.1657985 |
| `fc05-cardalog-dispatch` / `vault_family_claim` | 73639903 | 279875 | 3695 | 184038.2245063 |
| `fc06-cardalog-claim` / `htlc_bytes_open_sesame` | 14436404 | 55520 | 504 | 26420.3687284 |
| `fc06-cardalog-dispatch` / `htlc_family_claim` | 36461512 | 135239 | 2079 | 101908.1653152 |
| `fc06-cardalog-dispatch` / `htlc_family_refund` | 48209847 | 179156 | 2079 | 105289.2311687 |
| `fc06-cardalog-refund` / `refund_seller_2000` | 19346929 | 74601 | 650 | 34299.3912809 |
| `fc07-cardalog-port` / `gift_locked` | 28201412 | 105676 | 854 | 45706.8270052 |
| `locked-fc01-cardalog` / `vesting_claim` | 40776743 → 46006943 | 151170 → 172497 | 1282 → 1487 | 68070.5121703 → 78698.1774903 |


The locked accepting row exactly reproduces the author:

```text
before: CPU 40776743, memory 151170, witness 1282, fee 68070.5121703
after:  CPU 46006943, memory 172497, witness 1487, fee 78698.1774903
delta:  CPU +5230200, memory +21327, witness +205, fee +10627.66532
```

Reference-script score: `30892.5121703 → 35575.1774903` lovelace, delta `+4682.66532`. Both excluded cases remain excluded. Every family accepting row's CPU, memory, witness, and fees is unchanged. Rejected rows have no execution-fee measurement; their locked script size changes with the same artifact.

The added cost is reasonable for one explicit guard. The independent plain DO program changes from CPU `4842892` / memory `17983` to `10073092` / `39310`, exactly the same CPU/memory delta as the fixture. The implementation walks the two fields once, uses three Data-kind tests, one constructor-tag test, and three null-list tests; it does not redundantly unwrap the scalar payloads. I found no plainly redundant decode defect. This is not proof of optimality. INFO: returning Boolean results directly from chooseData could avoid the three integer tag comparisons; that is an unmeasured candidate, not a demonstrated cheaper form or a required change. I did not optimize or alter the compiled artifact.

## Tests and pins

The new fixture tests at `test/cardalog/test_locked_fixture.ml:285`–`:348` compile and evaluate real artifacts. They discriminate unit success from exactly `Failure "error term"`, and cover tag/count/kind failures plus empty bytes with a negative index. They apply the same cases to a second program that ignores the reference fields. These are useful value-level tests; they would fail on the base's permissive decoder. The schema test at `test/cardalog/test_locked_library.ml:75` is a declaration pin, supplementary to those runtime tests. The missing discriminating tests are the import-collision cases in R1/R2.

Ran these existing built executables directly, without dune or build, from the probe directory, with sequential runner and cache/log writes disabled:

```sh
"$CARDALOG_REVIEW_REPO/_build/default/test/cardalog/test_locked_fixture.exe" -runner sequential -no-cache-filename -no-output-file
"$CARDALOG_REVIEW_REPO/_build/default/test/cardalog/test_locked_library.exe" -runner sequential -no-cache-filename -no-output-file
"$CARDALOG_REVIEW_REPO/_build/default/test/cardalog/test_locked_m4.exe" -runner sequential -no-cache-filename -no-output-file
```

Exact test summaries (all exit 0):

```text
Ran: 13 tests in: 0.09 seconds.
OK
Ran: 39 tests in: 0.04 seconds.
OK
Ran: 17 tests in: 0.27 seconds.
OK
```

Only one pin changed (two occurrences in one test): `test/cardalog/test_locked_m4.ml:359` and `:366`, library fingerprint `f4eab64a088dcd024d7be489f77eddaf → 5a202f55a0cf32e8623aefc6ad17d6fc`. This is the digest of framed library source, not a behavioral assertion or ceiling. Independently recomputed both from base/HEAD text using the exact algorithm in `locked_schema.ml:71` (module name + NUL + text, MD5). Both match; the executable pin test passes. No acceptance/rejection assertion was weakened and no size/cost ceiling was raised.

Ran the requested sweep:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 scripts/test/family/route_sweep.py --langs cardalog --out "$CARDALOG_REVIEW_PROBES/sweep.jsonl"
```

Exit 0; exact stdout:

```text
  … 100/155 (HOLD 100 IMPROVE 0 REGRESS 0)
sweep: 155 rows  HOLD 155  IMPROVE 0  REGRESS 0
  cardalog  HOLD 155  IMPROVE   0  REGRESS   0
```

This is the existing public `check` route sweep, not a claim that every corpus program was lowered and evaluated.

## Findings with severity and exact required changes

### R1 — HIGH / P1: an unrelated scalar declaration changes the library record's field kind

Location: `src/cardalog/locked_lower_common.ml:211`, used at `:237`; `src/cardalog/locked_schema.ml:891` resolves the first scalar declaration in import order.

Reviewer-created `scalar_collision.clog:1`:

```prolog
:- scalar(tx_out_id, integer).
```

Reviewer-created `scalar_shadow.clog`:

```prolog
:- module(scalar_shadow, [go/1]).
:- use_module(scalar_collision).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
go(script_context(_, _, spending_script(_, _))).
```

Reproduce with `PYTHONDONTWRITEBYTECODE=1 python3 "$CARDALOG_REVIEW_PROBES/replay-findings.py"`. It invokes both built compilers with this source and pluc on the same accepting vesting context except for the reference. Both compilations return 0. Exact candidate results:

```text
scalar_shadow candidate compile exit 0
valid_empty_negative exit 1
<probe-dir>/scalar_shadow-candidate-replay.uplc:94:68: Evaluation error: Encountered error term
valid_bytes_zero exit 1
<probe-dir>/scalar_shadow-candidate-replay.uplc:94:68: Evaluation error: Encountered error term
integer_id exit 0
(program 1.1.0 (con unit ()))
({cpu: 10073092 | mem: 39310})
```

`valid_empty_negative` has `Constr 0 [B #, I -1]`; `valid_bytes_zero` has 32 bytes and index 0; `integer_id` has `Constr 0 [I 7, I 0]`. The base accepts both well-formed references with exact output `(program 1.1.0 (con unit ()))` and `({cpu: 4842892 | mem: 17983})`. Thus the new decoder changes a well-formed acceptance into rejection and permits the wrong field kind in a standard-library spending head. The manifest missed it because it has no colliding imports.

**Required change:** resolve the scalar field kinds from the schema that owns the referenced standard-library record, so another module's `tx_out_id` declaration cannot redefine that record. If declarations cannot be resolved unambiguously, issue a precise located compile diagnostic rather than emitting a different runtime law. Add a value-level regression for the collision import before and after the standard library: compiled standard-library spending programs must accept byte IDs including empty bytes/negative index, and explicitly reject integer IDs. Preserve the ordinary 13-shape and guard results.

### R2 — HIGH / P1: a second imported constructor silently disables the entire spending-reference check

Location: `src/cardalog/locked_lower_common.ml:217`–`:241`, followed by unchecked `lower ()` at `:339`.

Reviewer-created `extra_record.clog:1`:

```prolog
:- constructor(tx_out_ref, 99, extra_ref(integer)).
```

Reviewer-created `extended.clog`:

```prolog
:- module(extended, [go/1]).
:- use_module(cardano_plutus_v3).
:- use_module(extra_record).
:- plutus(v3).
:- export_validator(go/1).
go(script_context(_, _, spending_script(_, _))).
```

The spending constructor still resolves from `cardano_plutus_v3`; the added schema is not used by this program. Nevertheless, merging all constructors with type head `tx_out_ref` makes the singleton test fail, and the normal spending boundary becomes unchecked. `adversarial.py` reports exact summary:

```text
extended compile 0
extended {'accept/None': 22}
```

The replay of the three required malformed references is exact:

```text
extended candidate compile exit 0
reference_tag_1 exit 0
(program 1.1.0 (con unit ()))
({cpu: 4842892 | mem: 17983})
reference_extra_field exit 0
(program 1.1.0 (con unit ()))
({cpu: 4842892 | mem: 17983})
reference_integer exit 0
(program 1.1.0 (con unit ()))
({cpu: 4842892 | mem: 17983})
```

It also accepts empty constructor, list/map/bytes in place of a reference, a huge tag, and wrong/deeply nested field kinds. This is a genuine spending head bypass, unlike an intentionally unopened whole-ScriptInfo variable.

**Required change:** make the spent-reference record check depend on the declaration belonging to the matched library boundary, rather than the count of same-named constructors across all imports. An additional module must not silently remove the check; unresolved/conflicting ownership must produce a located compile refusal instead of falling through to unchecked lowering. Add a regression using the two imports above (and reversed order) with valid controls and the three named reference failures, plus wrong field kinds. For any emitted standard-library spending program, invalid references must end in the normal explicit reject path. Re-run the focused tests and matrices and re-qualify the register examples after R1/R2 are fixed.

There are no required changes to the locked fixtures, older canonical route, remaining 27 PasCard differences, cost ceilings, or unrelated compiler behavior. The optional cost candidate above is INFO only.

## What you did not check

No build/rebuild was performed. I used the supplied built binaries, verified their identity, and ran only the three affected built test executables, matrices, cost measurement, route sweep, and the described probes. I did not independently rerun the author's 69-executable full CardaLog suite, backend suite, golden UPLC gate, whole-repository qualification, or Lean/Blaster proofs. I did not conduct a general source-map audit or prove the cost check optimal. The source changes are in a lowerer/library used by compiler semantics; no proof qualification is implied.

The older routes were inspected and their manifest artifacts verified unchanged, but I did not exhaustively adversarially qualify every historical specialization. Missing manifest accepting cases remain excluded coverage. This dossier establishes the ordinary fixture improvement and the two demonstrated schema-resolution defects, not production readiness.
