verdict: REVISE
# Independent review: Karda identical-matrix boundary
reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: grok-4.7

## scope

Reviewed exactly `git diff e67d161c3..HEAD`, on `family/eq-karda`, HEAD `de41049fb`: `0b5139e1a` (laws) and `de41049fb` (tests and corrected contexts). The fixture acceptance test passes. Required changes concern a new rejection of ordinary byte-list membership, an evaluator-specific upper-bound bypass, repeated decoding, and inaccurate documentation of the boundary. The differences reserved for a user ruling below do not themselves cause REVISE.

Read the lane work order, the register proposal, and the staging PLAN's rulings 5, 9, and 13. Applied the controller's scope: the locked route for every program using it. Older routes and the family ports are reported, not extended. This is a bounded independent review, not release qualification. No build, dune, lake, commit, push, or production code edit was performed.

Evidence directory, abbreviated **P** below:

`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/karda-id-probes/`

The scripts and JSON there contain complete arguments, compiler commands, paths, verdicts, rejection kinds, and diagnostics. `check` means the script's error term; `evaluator` means a builtin fault. A parse/compile error is not counted as rejection evidence.

Executable provenance (`P/binary-hashes.json`):

| Executable | SHA-256 |
| --- | --- |
| Worktree `_build/install/default/bin/karda` | `10220f356dbcbb2ce3685a6018272adb41e9cbb676b2906af8e1591fcc4518e2` |
| Author's `eq/karda/id/round1-bin/karda` | `e89e6a71534b7b303f1b1289aab95743e534c42899177402a66f4e4de5aeadd5` |
| Reference `bin3/pascard` | `81192f3ac0da5f070adc98b5005241ae799bf4c4b7ad24897c12169d1810b867` |
| Pinned PATH pluc | `3e9abb12f8c881f26a7b81e861958710078a6a01118fc8c18dbbc7b7a04d968f` |
| Fixed pluc | `83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8` |

Pinned pluc resolves to `/nix/store/2wj6ag35y9zwl0ci9kw7lnadlhmpg09b-pluc-0.1.0/bin/pluc`. Fixed pluc is `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/pluc-probe/pluc-head/bin/pluc`. Both report `pluc version 0.2.0`; the version string does not identify which evaluator supplied evidence.

`git diff --name-status e67d161c3..HEAD` shows only six Karda implementation files and eight Karda test/build-declaration files: `karda_cli_honesty.ml`, `locked_ast.ml`, `locked_check.ml`, `locked_emit.ml`, `locked_prim.ml`, `locked_resolve.ml`; `test/karda/dune`, six existing route test files, and the new `test_karda_boundary_strict.ml`. No shipped library, PasCard, other language, shared backend, lode document, example, or corpus source changed in the reviewed commits. `git diff --check e67d161c3..HEAD` exits 0.

All six locked fixture directory files are byte-identical to the base and the harness snapshot (`P/locked-hashes.json`). In particular:

| Fixture | Base = HEAD SHA-256 |
| --- | --- |
| Karda | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` |
| PasCard | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` |
| AdaBasic | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` |
| CABOL | `8d249a7e6ba3f89254539fdb643c9450851fdf458ae34a1efb48cd357ce84af5` |
| CardaLog | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` |
| manifest.json | `9e0dfd80c4f31e5cbc62c12080fd112e7fe43a5edefa4f2cf43966a991548757` |

All 14 Karda manifest source hashes also equal the snapshot (`P/manifest-source-hashes.json`). Thus the snapshot harness's source root did not substitute changed fixture or family source text. Independent fixture probes additionally compile the worktree fixture text with the worktree executable.

## acceptance test

Used the fixed harness at `/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost/`, without editing it. `P/new-bin/karda` points to the worktree binary and its other four names to `bin3`. Actual command for the pinned matrix:

```sh
python3 /Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost/guard.py matrix --bindir /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/karda-id-probes/new-bin --case locked-fc01-karda --case locked-fc01-pascard --out /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/karda-id-probes/matrix-pinned.json
```

Repeated with `--pluc /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/pluc-probe/pluc-head/bin/pluc` and output `matrix-fixed.json`. Compared every row's name, verdict, and reject_kind, including the controller's saved target. `P/run_gates.py` records the comparison in `matrix-summary.json`.

| Evaluator | Karda | PasCard | Karda/PasCard differing rows | Karda/saved pinned target differing rows |
| --- | --- | --- | --- | --- |
| Pinned | 118: 48 accept, 70 reject/check | 118: 48 accept, 70 reject/check | 0 | 0 |
| Fixed | 118: 49 accept, 69 reject/check | 118: 49 accept, 69 reject/check | 0 | 1 |

The sole change from the saved target is `mutate.vesting_claim.root.0.7.0.1:wrong_tag`: lower closure `Constr 2 []`. Fixed Karda and fixed PasCard both accept it; pinned Karda and pinned PasCard both reject/check. This is the established evaluator distinction, not a lane mismatch.

Repeated both languages with `--depth 9` under each evaluator: still 118 rows, 0 differences (`P/depth9-{pinned,fixed}.json`). Depth 9 generates no additional rows for this fixture. It is not additional semantic coverage; the independent contexts below provide that coverage.

The exact batch command was:

```sh
python3 /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/karda-id-probes/run_gates.py
```

Each command's full expanded argv, output and exit code are in its `P/*.log`. Subprocesses were bounded: harness command 180 seconds, compiler invocation 30 seconds in independent probes, direct test executable 120 seconds. No timeout or operational error occurred in the gates.

## the laws value by value (PasCard, Karda, same or different)

PasCard's kind discriminator is `src/pascard/ep_decode.ml:181`; its constructor/exact-arity guard is at `:237`, null-proven list walk at `:210`, bytes/int/28-byte checks at `:254`, `:258`, `:262`. Karda's corresponding helpers are `src/karda/locked_emit.ml:19`, `:36`, `:60`, `:77`, and shaped casts at `:490`. These use real Data kind tests. The fixed evaluator is the authority for constructor tags 2 and 7 or greater.

| Value | PasCard | Karda | Same or different |
| --- | --- | --- | --- |
| ScriptContext | `ep_decode.ml:287`: constructor, library tag 0, exactly 3 fields; project tx and script info. | `PlutusV3.karda:24` declares the record; `locked_emit.ml:490` checks kind, tag, exact count. | Same on the fixture and named route. Karda retains the raw cell and unwraps it again; cost finding below. |
| TxInfo | `ep_lower.ml:232` / `ep_decode.ml:294`: constructor tag 0, exactly 16 fields. No blanket kind checks of its fields. Named/locked programs have `needs_tx = true` (`ep_check.ml:1097`). | `locked_emit.ml:1198`, `:1234`: same shape, checked eagerly even for constant policies; fields remain opaque until views use them. | Same shape, including a policy that reads no tx field. Neither validates every ledger field. |
| Validity interval | `ep_decode.ml:425`: constructor tag 0, exactly 2 fields. Only the lower bound is decoded for StartsAtOrAfter. | `locked_emit.ml:215`: constructor tag 0, exactly 2 fields. Only the selected bound is decoded. | Same for the fixture. Unread upper can be malformed and both still accept. |
| Read lower Bound | `ep_decode.ml:430`: constructor tag 0, exactly 2 fields. | `locked_emit.ml:179`: constructor tag 0, exactly 2 fields, collect extended and closure during the guarded walk. | Same. |
| Read lower Extended | `ep_decode.ml:437`: kind test, Finite tag 1, exactly one integer. Infinite/unknown tags reject/check. | `locked_emit.ml:188`: same; `finite_fields` at `:136` proves count and integer kind. | Same. No time sign restriction. |
| Lower closure | `ep_decode.ml:460`: any constructor with zero fields; tag 1 keeps t, every other tag yields t+1. | `locked_emit.ml:84`: same; lower +1, upper finite -1. | Same on lower under fixed pluc. Unknown tags are not rejected by the language. See ruling point. |
| Read upper Bound / Extended / closure | PasCard's locked predicate surface has no corresponding upper view. Its fixture does not decode upper. | Bound exact 2; finite extended exact 1 integer, closure constructor exact 0. `upper_extended` at `:145` deliberately performs raw `unConstrData` at `:153` without a kind test. Tags 0/2 yield false for a direct fence, or error on bare endpoint access (`:609`, `:819`). Infinite extended field counts and closure are not checked. | Karda's upper endpoint law is its own. The raw unwrap is a required fix, not justified by pinned pluc. Infinity's unused fields/closure and fence semantics must be named truthfully in the proposal. |
| Signatories outer value | `ep_lower.ml:134` / `ep_decode.ml:279`: list kind before unListData when SignedBy reads it. | `locked_emit.ml:309`: list kind before unListData on the view. | Same for fixture membership. |
| Signatory elements | `ep_decode.ml:365`: complete, unlimited walk; every element bytes/28 before result is used. | `locked_emit.ml:236`: complete, unlimited walk, kind/28 for every RHS element of membership. | Same for fixture signatories. **Different scope:** Karda applies this to ordinary byte-list membership too, rejecting well-formed short byte strings. A bare/count signatories view does not run this validation. |
| ScriptInfo | `ep_lower.ml:258`, `:331`: constructor, selected purpose tag, exact purpose field count. | Library purpose gates at `PlutusV3.karda:105`, `:121`, `:135`, `:149`, `:163`, `:177`; `constrTag` guarded at `locked_emit.ml:728`, every cast at `:754`. | Same outer tag/count for each named purpose. Karda additionally casts the supplied credential/voter/certificate/procedure type; PasCard's shipped named gates keep those Data payloads opaque. |
| Spent TxOutRef | Datum opening calls `expect_record` from `ep_lower.ml:294`: constructor tag 0, 2 fields, bytes then integer. `ep_schema.ml:476` builds that requirement from the declaration. No bytes length or integer sign restriction. A named spending gate without datum opening leaves the record unchecked (`ep_schema.ml:177`). | Shipped library `PlutusV3.karda:111` casts the reference before datum, even when unused by policy; `locked_emit.ml:490` proves its two declared shape kinds. Same no length/sign restriction. | Same on fixture and equivalent datum-opening programs; Karda's always-on spending cast is stronger than PasCard's named gate without a datum opening. Existing round-1 law, not a new finding. |
| Maybe around datum | `ep_decode.ml:328`: constructor; Just tag 0 exactly 1 field; Nothing tag 1 exactly 0 fields then absent-datum reject; other tags reject/check. | `PlutusV3.karda:99`: guarded constrTag, require tag 0, guarded constrFields, count = 1, then first and cast. Nothing/unknown tags reject before inspecting fields. | Same verdict/kind for datum opening; both reject Nothing, including a well-formed absence when datum is required. |
| Datum record | `ep_lower.ml:281`: declared tag, exact declared count, guarded constructor. Field checks occur when policy reads them (`:88`, `:116`). | `locked_ast.ml:367`, `locked_check.ml:805`, `locked_emit.ml:490`: declared tag/count, eagerly check scalar PubKeyHash and POSIXTime fields, including unused fields. | Same on fixture; eager vs use-time checks differ on other programs. Coherent Karda law allowed by ruling 9, but not presently named as a difference in the proposal. |
| PubKeyHash | At an actual datum key read, bytes kind and exactly 28 bytes (`ep_lower.ml:116`). | All such declared scalar fields get `Shape_bytes28` (`locked_ast.ml:369`), kind before unBData/length (`locked_emit.ml:548`). | Same property, different timing for unused fields. Not tied to beneficiary spelling or fixture tag. |
| POSIXTime | Integer kind on field read (`ep_lower.ml:88`), any integer. | `locked_check.ml:808` gives integer shape at cast, any integer; normal use still unIData-decodes the cell. | Same property, different timing for unused fields. Negative time accepted when policy permits it. |
| Other datum scalar/list/Data fields | PasCard's locked datum legs expose payment hashes and integers; other payload types can be opaque in named gates. | `locked_ast.ml:371`, `locked_check.ml:809`: no new cast checks for ordinary schema bytes/int/list/Data/unrecorded fields. Shape fields in the adapter, such as TxOutRef's Bytes/Integer, remain kind-checked. Raw use may fault. | Not a universal deep typed decoder. The existing exceptions must remain explicit; do not infer recursive checks from a declared nominal type. |

The property checks are driven by declarations and resolved views, not the locked fixture's names or constants. The Alpha/Beta probes below use different tags, field names, orders, and times. No library text or call was added. The round-1 library scope rule survives the changed `field_of_ftype` resolution line.

## probes beyond the 118 rows

Ran:

```sh
python3 /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/karda-id-probes/probes.py
python3 /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/karda-id-probes/supplement.py
python3 /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/karda-id-probes/ledger_positives.py
```

Main probe output:

```text
contexts: 385 evaluations: 2196 differences: 54 errors: 2
fixture 223 fixed differences 0
generality 127 fixed differences 28
purposes 32 fixed differences 4
scope 3 fixed differences 0
```

`P/probe-results.json` contains every complete `--arg` and both evaluator outcomes through each indicated UPLC file. `P/probe-differences.json` contains every Karda/PasCard difference with that exact argument (32 fixed, 22 pinned); `P/evaluator-differences.json` contains every difference between evaluators, including the old compiler. No unexplained script experiment error was discarded. The two fixed parse errors are the requested negative constructor tag probes, discussed below.

The **223 fixture contexts**, run through both fixtures and the old Karda compiler under both evaluators, include:

- All 36 products of lower/upper Extended kinds 0/1/2 and closure tags 0/1. Lower finite is 2000, upper finite 3000, fixture deadline 1000. Read infinite lower rejects/check; finite lower passes; every structurally well-formed unread upper kind/closure leaves the result unchanged.
- Finite lower 999/1000/2000/-5 with both closures; negative deadline and lower -100; boundary 999 open accepts, 999 closed rejects. Unknown lower closure tags 2/3/7/200 at t=999 discriminate the +1 adjustment.
- Extra fields at ScriptContext, TxInfo, interval, each Bound, each Extended, each closure, ScriptInfo, TxOutRef, Maybe and datum. Missing fields where a record has fields. Integer/list/map/bytes in place of each record, and changed constructor tags. An unread upper record's malformed payload is deliberately accepted by both fixture policies; an extra field on the enclosing interval is rejected by both.
- Malformed extended/finite payload and closure at each bound depth, including empty Finite, two-field Finite, non-integer time and list in place of constructor. Upper mutations remain unread in the two fixture policies; separate upper-view policies consume them below.
- Signatory lists of length 0, 1, 3, 9 and 16; absent signer; malformed integer/constr/list/map or 27/29-byte element at front, middle and end, including a matching signer before the malformed element. Every consumed malformed element rejects/check under fixed pluc. Empty/absent lists reach the policy's unauthorized decision; 1/3/9/16 valid matching signers accept. Constructor 2 as the list value rejects/check under fixed pluc but can produce a builtin fault in both languages under pinned pluc's erroneous list classification.
- Each datum field with integer, bytes, list, map, Constr 0 and Constr 2 alternatives; key lengths 0/27/28/29/32 (only 28 accepts with matching signatories). POSIXTime has no byte-length property: it must be Integer. Finite time wrong-kind variants reject/check.
- TxOutRef id lengths 0/1/28/32/40 and indexes -1/0/2 all accept when the business policy accepts. There is no 32-byte id restriction or nonnegative-index restriction. TxInfo's untouched id is not a read/checked datum field.

**All fixture comparisons agree under each respective evaluator**, including beyond the 118 rows. The probe names and replacements above are implemented in `P/probes.py`; the full arguments, not reconstructed verdicts, are the saved evidence.

For completeness, every non-fixture fixed Karda/PasCard difference is specified below. Let B be exactly `cost.contexts.named_context('vesting_claim')`, with its full argument saved as the `base` row. Replace B's datum at path `(2,1,0)` by Alpha `Constr 3 [B #6262... (28 bytes); I 50]` or Beta `Constr 7 [I 20; B #6262... (28 bytes); I 50]`. Other fields stay exactly B. Each row below then replaces the stated datum field; `integer = I 0`, `bytes = B #`, `list = List []`, `constr = Constr 0 []`. These definitions plus the saved full arguments specify exact contexts, without ambiguous hash/text encoding.

| Program / exact probe names | Further replacement | Fixed Karda / PasCard | Pinned comparison |
| --- | --- | --- | --- |
| `alpha-time.field0.{integer,bytes,list,constr}` (4) | Alpha field 0 (`auditKey`) | reject/check / accept | Same difference (4) |
| `alpha-constant.field0.{integer,bytes,list,constr}` (4) | Alpha field 0 | reject/check / accept | Same difference (4) |
| `alpha-constant.field1.{bytes,list,constr}` (3) | Alpha field 1 (`readyAt`) | reject/check / accept | Same difference (3) |
| `alpha-bound-unused.field0.{integer,bytes,list,constr}` (4) | Alpha field 0 | reject/check / accept | Same difference (4) |
| `alpha-bound-unused.field1.{bytes,list,constr}` (3) | Alpha field 1 | reject/check / accept | Same difference (3) |
| `beta-signer.field0.{bytes,list,constr}` (3) | Beta field 0 (`firstAt`) | reject/check / accept | Both reject/check before fields because record tag 7 is misclassified |
| `beta-signer.field2.{bytes,list,constr}` (3) | Beta field 2 (`lastAt`) | reject/check / accept | Both reject/check before fields |
| `beta-both-times.field1.{integer,bytes,list,constr}` (4) | Beta field 1 (`actor`) | reject/check / accept | Both reject/check before fields |
| `spending.unused-key27` (1) | `purpose_context('spending', datum=Alpha)`; datum field 0 = 27 `r` bytes | reject/check / accept | Same difference |
| `minting.symbol27` (1) | `purpose_context('minting')`; SI field 0 = 27 `p` bytes | reject/check / accept | Same difference |
| `rewarding.hash27` (1) | `purpose_context('rewarding')`; credential field 0 = 27 `r` bytes | reject/check / accept | Both reject/check at rewarding tag 2 |
| `drep-registration` (1) | `purpose_context('certifying', certificate=Constr 7 [Constr 0 [B #(63 repeated 28)]; I 100; Constr 1 []])`; Karda declares tag-0, two-field StakeDatum, PasCard declares only CertifyingScript | reject/check / accept | Karda reject/check / PasCard accept |

These are 32 fixed differences. The last row compares different payload contracts: Karda's declared tag-0/two-field cast rejects a tag-7/three-field certificate; it is not evidence that a matching Karda declared type rejects that certificate. PasCard's named gate leaves the certificate opaque. The Alpha/Beta differences are eager declared-field checks; they are coherent but must be recorded per ruling 9. The 27-byte named-purpose payloads are malformed against Karda's supplied PubKeyHash declaration, while PasCard's named gate does not apply that additional declaration.

The **22 pinned differences** are the 18 Alpha rows above, `spending.unused-key27`, `minting.symbol27`, `drep-registration`, and `stakepool`. The last uses `purpose_context('voting', voter=Constr 2 [B #(76 repeated 28)])` and a matching declared tag-2/one-PubKeyHash record in Karda. Fixed Karda and PasCard both accept; pinned Karda rejects/check and pinned PasCard accepts because its named voting gate does not decode the voter. It is an evaluator artifact, not a compiler finding.

Additional exact Karda-only outcomes (`P/supplement-results.json`, `P/membership-ledger-linked.json`):

| Probe | Context / policy | New / old, both evaluators |
| --- | --- | --- |
| `typed-list-Bytes.one-byte` | B datum = `PoolConfigV1.PoolConfig`, `stakeAdminPolicy = List [B #78]`; policy `require["membership";"x" in datum\`stakeAdminPolicy]`. All other fields are saved in the complete argument. | reject/check / accept |
| `typed-list-Bytes.28-byte` | Same shape, element and needle = 28 `x` bytes | accept / accept |
| `plain-membership.bytes-list` | B datum = `StakeDatumV1.StakeDatum`, raw `data = List [B #78]`; policy `"x" in datum\`data` | reject/check / accept |
| `plain-membership.ledger-linked` | Same valid raw Data datum; 32-byte spent reference occurs in inputs, its resolved script output has this inline datum, 2.9M output + 100k fee, half-open finite validity [0,3000), 28-byte signatory. Full argument in the named JSON. | reject/check / accept |
| `first.proven-empty-fields` | Raw datum `data = Constr 0 []`; `xs:constrFields[datum\`data]; h:first[xs]; 1b` | reject/evaluator / reject/evaluator |

The byte-list cases establish an introduced rejection of well-formed values unrelated to the signatory declaration. The empty first case establishes an existing exception missing from the proposal: a kind-proven list need not be proven nonempty.

For `upper-fence` and `upper-not-fence`, Alpha's well-formed datum is used. Policies are respectively `require["upper";tx[\`validity;\`to]>=1000]` and `require["upper";0b=(tx[\`validity;\`to]>=1000)]`. Exact rows are in `probe-results.json`:

- Replace path `(0,7,1,0)` by I 0, B #, List [], or Map []: both new and old Karda reject/evaluator under **fixed and pinned**. This is not an evaluator tag-classification artifact; the source directly unwraps non-constructor Data.
- A finite upper `Constr 1 [I 3000]` accepts the first policy. `Constr 1 [I 3000; I 0]` rejects/check after the change; old accepts. Finite closure is shape checked and open upper adjusts by -1.
- Upper `Constr 0 []` or `Constr 2 []` makes the fence false: first policy rejects/check, second accepts, under both evaluators. An extra field on either infinite constructor, or a malformed closure beside it, still allows the second policy to accept. That existing upper law is absent from the proposal's Finite-only account.
- Upper extended tag 7 rejects/check under fixed, faults under pinned; tag 200 rejects/check under both. No compiler finding is based on the pinned tag-7 fault.

## generality

Independent programs are written in P, not in the worktree. `ReviewData.karda` defines Alpha and Beta using ordinary imported scalar declarations; `ReviewData.pasunit` defines the corresponding PasCard records. Both use the shipped adapter unchanged.

| Program | Declared datum and fields read | Required Karda checks and observed result |
| --- | --- | --- |
| `alpha-time-karda.karda` | Tag 3, `auditKey: PubKeyHash`, `readyAt: POSIXTime`; reads only `readyAt >= 50`. | Context/tx shapes, spending shape, spent reference, Just/datum shape, both declared scalar fields; no signatories/validity decode. Good accepts fixed/pinned. Bad unused key rejects/check; PasCard counterpart accepts. |
| `beta-signer-karda.karda` | Tag 7, `firstAt: POSIXTime`, `actor: PubKeyHash`, `lastAt: POSIXTime`; reads only actor membership. | Same boundary records and all 3 declared scalar fields; complete signatory validation; no validity view. Good accepts fixed. Bad unused times reject/check; PasCard accepts. Pinned rejection of the valid tag-7 datum in both languages is evaluator-only. |
| `beta-both-times-karda.karda` | Same different datum; reads `lastAt >= firstAt`, not actor or tx fields. | Same boundary records and all declared scalar fields; no signatory/range decode. Good accepts fixed, unused malformed actor rejects/check; PasCard counterpart accepts. |
| `alpha-constant-karda.karda` | Returns 1b, reads no datum or tx field. | Declared key/time checks still run; malformed declared fields reject/check. PasCard's equivalent datum-opening policy checks the records but not these unused fields. Both reject a malformed TxInfo shape. |
| `alpha-bound-unused-karda.karda` | Binds `ignored:datum\`auditKey`, does not use it, returns 1b. | No bypass of eager key/time cast validation. Same malformed results as constant policy. |
| `signer-count.karda` / `signer-bound-unused.karda` | Reads count, or binds the signatories view without consuming its elements. | Outer list kind is checked. Integer/short elements are accepted, even though membership would reject them. This is a distinct, presently undocumented law. |

Thus the new scalar checks are general and cannot be avoided by leaving a declared scalar field unread or binding it unused. By contrast, an unread tx field remains opaque; malformed range/signatories can pass a policy that never reads those views, as in PasCard. The signatories view itself does not validate element types unless a membership walk consumes them. A declared raw/list field does not get recursive cast validation.

Replayed a colliding helper through the public CLI: `P/scope-collision.karda` declares `count:{[x] 7}`; the policy requires `7=count[datum]`. Good context accepts, malformed spent reference rejects/check, malformed two-field Just rejects/check, with both new and round-1 compilers under both evaluators. If the library's `count fields` were captured by the user helper, the good context would fail its `1=count fields` requirement. The program's own call demonstrably resolves to 7. The existing built `test_karda_lib_scope.exe` also passes all 9 cases, including all five primitive-name collisions and imported-type collisions. No added library call needs a new scope rule.

## never-looser comparison

`P/run_gates.py` ran the fixed guard on all 14 Karda manifest cases, 1,942 rows, using the author's round-1 compiler and the new worktree compiler, under each evaluator. It calls the guard's `compare_matrices`, which validates source/context/parameter coverage and rejects experiment errors. Full changed rows: `P/changes-pinned.json`, `P/changes-fixed.json`. Every advertised accepting seed stays accepting. No reject-to-accept row occurs.

| Evaluator | Changed rows | Classes | Outside locked fixture |
| --- | --- | --- | --- |
| Pinned | 28 | 24 reject/evaluator -> reject/check; 4 accept -> reject/check | 0 |
| Fixed | 27 | 24 reject/evaluator -> reject/check; 3 accept -> reject/check | 0 |

Pinned accept-to-reject names, exactly:

```text
mutate.vesting_claim.root.0.7.0.0:extra_field
mutate.vesting_claim.root.0.7.0.1:extra_field
mutate.vesting_claim.root.0.7.0.1:wrong_tag
mutate.vesting_claim.root.0.7.0:extra_field
```

Fixed excludes `wrong_tag` (closure 2), retaining the three extra-field rejections. These are lower Extended, lower closure, and lower Bound. They are not checks of the unread upper bound. The author's summary of 28 rows is reproducible specifically under pinned pluc.

| Family case | Rows | Changed, pinned / fixed |
| --- | --- | --- |
| fc00-karda-port | 92 | 0 / 0 |
| fc01-karda-claim | 202 | 0 / 0 |
| fc01-karda-port | 202 | 0 / 0 |
| fc01-karda-refund | 95 | 0 / 0 |
| fc02-karda-port | 103 | 0 / 0 |
| fc03-karda-port | 97 | 0 / 0 |
| fc04-karda-port | 140 | 0 / 0 |
| fc05-karda-cancel | 95 | 0 / 0 |
| fc05-karda-claim | 130 | 0 / 0 |
| fc05-karda-port | 247 | 0 / 0 |
| fc06-karda-port | 215 | 0 / 0 |
| fc06-karda-refund | 104 | 0 / 0 |
| fc07-karda-port | 102 | 0 / 0 |

The guard comparison passes its never-looser criterion. It does **not** establish that every accepting program/context remains accepted: the well-formed byte-list membership probes outside the manifest regress, as finding 1 records.

Route sweep command:

```sh
python3 scripts/test/family/route_sweep.py --langs karda --out /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/karda-id-probes/sweep-id.jsonl
```

Exact output, exit 0:

```text
sweep: 155 rows  HOLD 155  IMPROVE 0  REGRESS 0
  karda     HOLD 155  IMPROVE   0  REGRESS   0
```

This is a parse/check route sweep, not a value verdict sweep. The 1,942-row comparison supplies the latter for the manifest.

## well-formed contexts

All six named purposes are supported on the locked compile route. New outer shape laws reach all six. `karda eval`'s teaching-fixture command remains limited to spending/R1/R2 (`src/karda/karda_cli_honesty.ml:241`); that CLI teaching limitation is distinct from compiled-script support.

`P/ledger-positive-results.json` has six additional contexts with linked purpose payloads: the spending reference occurs in inputs and its resolved output carries the inline datum; mint contains the running policy; rewarding credential occurs in withdrawals; certificate/proposal index 0 refers to the matching list element; voting includes its voter map. They use 32-byte transaction identifiers, 28-byte key hashes, the frozen harness's ledger payload encodings, and a finite half-open validity interval. These are constructed ledger-shaped Data, not transactions submitted to a node.

| Purpose | Karda boundary law | Independent minimal program | Fixed new Karda / PasCard / old Karda | Pinned new Karda / PasCard / old Karda |
| --- | --- | --- | --- | --- |
| SPENDING | Context/tx, SI tag 1/count 2; always TxOutRef; require Just; supplied datum record and key/time scalars even if unused. | Alpha, constant 1b | accept / accept / accept | accept / accept / accept |
| MINTING | Context/tx, SI tag 0/count 1; cast the SI itself to supplied policy record. A supplied PubKeyHash field is 28 bytes. | BeneficiaryDatum, constant 1b | accept / accept / accept | accept / accept / accept |
| REWARDING | Context/tx, SI tag 2/count 1; cast credential to supplied record; its PubKeyHash field is 28 bytes. | BeneficiaryDatum, constant 1b, PubKeyCredential tag 0 | accept / accept / accept | reject/check / reject/check / accept |
| CERTIFYING | Context/tx, SI tag 3/count 2; index remains raw Data; cast certificate to supplied record. | StakeDatum (two opaque fields), constant 1b, real registration shape | accept / accept / accept | accept / accept / accept |
| VOTING | Context/tx, SI tag 4/count 1; cast voter to supplied record. | AccountDatum (opaque field), constant 1b, CommitteeVoter containing Credential | accept / accept / accept | accept / accept / accept |
| PROPOSING | Context/tx, SI tag 5/count 2; index remains raw Data; cast procedure to supplied record. | AttributeDatum (three opaque fields), constant 1b, proposal containing deposit/credential/action | accept / accept / accept | accept / accept / accept |

Malformed TxInfo kind and ScriptInfo kind reject/check in every minimal program under fixed pluc; malformed purpose field count also rejects/check. Certifying/proposing index bytes still accept in the constant programs: the shipped adapter declares those index fields as Data, not Integer, as does PasCard. No new index kind or sign law may be inferred from the purpose's ledger meaning.

An additional matching tag-2 StakePoolVoter program accepts with fixed Karda/PasCard/old Karda. Pinned new Karda rejects/check while pinned PasCard and old Karda accept; its payload kind test is correct. Constructor-tag-7 datum programs also accept under fixed, and reject under pinned in the stricter Karda/PasCard decoders. Governance tag 7 inside an opaque proposal field accepts under both; no decoder unwraps that field. A tag-7 certificate passed to a declared tag-0/two-field record is rejected by Karda under fixed both before and after this change; PasCard's opaque named gate accepts it. That is an older payload-contract difference, not an evaluator fault or a matching-declaration positive test.

Fixture positives also establish no signer cap (9 and 16 valid signers), arbitrary bytes length and negative integer in TxOutRef, and negative deadlines when the policy permits them. The separate ordinary byte-list positive is the new over-strictness finding. No claimed well-formed rewarding rejection rests on pinned evidence.

## tests and pins

Directly invoked built executables with `OUNIT_RUNNER=sequential`, using P as cwd to keep OUnit logs out of the worktree; no dune/build wrapper. All 15 executables pass, 262 OUnit cases total:

| Executable in `_build/default/test/karda/` | Cases / result |
| --- | --- |
| test_karda_boundary_strict.exe | 2 / OK |
| test_karda_lib_scope.exe | 9 / OK |
| test_karda_locked_route.exe | 43 / OK |
| test_ep_karda_m4.exe | 52 / OK |
| test_karda_voting_route.exe | 16 / OK |
| test_karda_proposing_route.exe | 17 / OK |
| test_karda_certifying_route.exe | 24 / OK |
| test_karda_minting_route.exe | 23 / OK |
| test_karda_rewarding_route.exe | 25 / OK |
| test_karda_txoutref_strict.exe | 3 / OK |
| test_karda_validity_upper.exe | 19 / OK |
| test_karda_cli_honesty.exe | 6 / OK |
| test_karda_count_route.exe | 13 / OK |
| test_karda_reduce_membership.exe | 4 / OK |
| test_karda_reduce_unchecked.exe | 6 / OK |

Exact invocations/output are in `P/<test-name>.log`, generated by `run_gates.py`. These tests use `Eval_reference`, which correctly treats constructor tag 2 as constructor. They are not evidence that pinned pluc accepts rewarding. Public CLI check, separately:

```text
_build/install/default/bin/karda eval test/family/locked_fc01/family_vesting_claim.karda
eval: fixture=[FIXTURE-LOCKED] (Success(unit))
exit: 0
```

Full absolute invocation is in `P/cli-eval.log`.

The new `test_karda_boundary_strict.ml` is value-level: compiled artifacts evaluated on Data, with exact `Failure("error term")` discrimination. Its 2 OUnit cases loop over 29 positive/business-decision contexts and 26 malformed contexts, through Karda fixture, PasCard fixture, and a second Karda policy. The malformed case would fail on the previous compiler: e.g. extra lower Finite field was accepted, and wrong scalar/context kinds reached builtin faults rather than the demanded error term. The positives cover existing behavior as well as closure tag 2 under the reference evaluator. The second Karda policy is essentially the same datum and fields as the fixture; by itself it is weak generality evidence. The independent Alpha/Beta/constant/purpose probes supply discriminating generality evidence.

Every existing changed test/policy/context is classified below. No expected verdict was reversed; no accepting/rejecting assertion was removed or relaxed. No numeric/byte pin or ceiling was moved in this diff.

| Changed file / assertion | Was the old value malformed against its own program? | Does the corrected test still prove its intent? |
| --- | --- | --- |
| `test_karda_locked_route.ml:316`, `test_fixture_checks` accept | The extra signer `B "ben"` was 3 bytes, malformed as a signatory. New `fb pkh_b` is 28 bytes. | Yes: whole combinator accepts with a nonmatching valid signer followed by the matching signer. Assertion unchanged. |
| `test_karda_locked_route.ml:608`, `test_eval_isolation` literal membership accept | The list element `B "aa"` was 2 bytes and malformed as a signatory. The policy literal was ordinary Bytes, not itself an invalid declared key. | Yes: changing both needle and signer to 28 ASCII `a` preserves isolation from the datum projection and a matching membership result. The literal remains bytes, not hex-decoded text. Assertion unchanged. |
| `test_ep_karda_m4.ml:1179`, subject-drives-decode accepts index 0 / rejects index mismatch | TxOutRef id `B "in_tx"` is **valid as TxOutRef.Bytes**, but the custom sibling deliberately casts the whole reference as VestingDatum. In that second declaration field 0 is PubKeyHash, so the old 5-byte value was malformed. | Yes: new 28 ASCII `a` id permits that deliberate cast; field 1 remains the spent output index 0 rather than the actual datum deadline 2000. Both original assertions unchanged, subject isolation preserved. |
| `test_karda_voting_route.ml:397`, committee role accept; `:413` signer accept/absent reject; boolean/wrong-purpose/arity rejections | `voter-key` was short against BeneficiaryDatum.PubKeyHash; `other-key` and signer `voter-key` were short signatories. | Yes for the declared synthetic key-record program: new 28-byte keys preserve matching/nonmatching membership, false result, wrong purpose and shape cases. It does not prove the actual ledger CommitteeVoter nested Credential encoding; the independent AccountDatum program covers that positive. Wrong-role payloads reject by tag before their short hashes matter. |
| `test_karda_proposing_route.ml:123`, deposit and signer matrix, boolean/wrong-purpose/arity rejection cases | Program declares TimeLockDatum `[POSIXTime; PubKeyHash; PubKeyHash]`: old return key was short, and governance-action Constr occupied a declared PubKeyHash field. Signatory teaching strings were also short. | Deposit/owner signer assertions still test the same comparisons with valid declared fields. However the new helper is a **synthetic TimeLockDatum**, not a ledger ProposalProcedure: its third field is now bytes instead of governance-action Data. Existing V3-shape comments are stale. |
| `test_karda_proposing_route.ml:459`, `test_eval_gov_action_boundary` reject | The retained `Constr 0 []` in the declared beneficiary field is malformed as PubKeyHash. The corrected owner now permits the cast to reach that field. | It now proves boundary rejection, not that an opaque Constr reached byte equality. The unchanged generic failure assertion does not prove explicit rejection by itself. `gov_action_source` at `:279` still wrongly says the check passes and equality executes. Rename/document this as malformed declared-field rejection and assert the error term. |
| `test_karda_certifying_route.ml:133`, registration role and constant/fence tests | Actual registration fields `[Credential Constr; Maybe Lovelace]` were malformed against the chosen **Parties** declaration of two PubKeyHashes. The new two hashes meet that declaration. | Constant/role/fence/boolean/arity assertions keep their intended declared-shape behavior. The helper ceases to be ledger RegStaking; the retained V3 teaching-shape comments and name must not claim otherwise. Independent StakeDatum certifying positive uses the actual nested fields. |
| `test_karda_certifying_route.ml:267`, field equality reject / inequality accept at `:478` | The old field was a Credential Constr in a declared PubKeyHash slot, so it was malformed. The old comparison literal `pkh_a` was 56 ASCII characters; it was an ordinary bytes literal and **not** malformed by a PubKeyHash declaration. | Both assertions unchanged and now discriminate byte equality/inequality on a valid declared owner (`0xbb` repeated 28) versus a distinct 28-ASCII-`a` literal. The literal change was unnecessary to fix the context but preserves outcomes. The test no longer proves Constr-vs-bytes equality; the comment at `:479` and label at `:487` remain wrong. |
| `test_karda_minting_route.ml:54`, own-policy equality and mint cap/census cases | `own-policy-id` / `someone-else` were short in the SI that is recast as BeneficiaryDatum.PubKeyHash. | Yes: 28-byte `p` / `q` values keep own/other discrimination, keys in the mint map and policy comparisons aligned, and original quantity/missing-policy assertions unchanged. This is a supplied datum type's width, not proof of a new generic Bytes width rule. |
| `src/karda/karda_cli_honesty.ml:249` (production teaching fixture, no assertion changed) | Teaching datum PubKeyHash `ben` and signatories `ben` / `cust` were short. Plain Bytes `ben` was and remains valid. | Correct scalar/list PubKeyHash fixture repair; POSIXTime remains I 0. Ordinary Bytes/ScriptHash fixtures keep their short values. Public locked fixture eval accepts. This does not change CLI support for the other five named purposes. |

The corrected typed synthetic contexts are authorized fixture repairs, not weakened behavior assertions. They must be labelled accurately. They cannot substitute for well-formed ledger-purpose positives. The latter were independently checked above.

## cost

Reproduced with snapshot `measure.py --bindir ... --case locked-fc01-karda --case locked-fc01-pascard --out ...`, for old and new binaries, repeated with fixed `--pluc`. Exact commands/output and JSON: `P/cost-{old,new}-{pinned,fixed}.{log,json}`.

| Evaluator / script | CPU | Memory | Witness bytes | Fee score (lovelace) |
| --- | ---: | ---: | ---: | ---: |
| Pinned / round-1 Karda | 36,886,328 | 137,775 | 1,175 | 62,309.1217488 |
| Pinned / new Karda | 63,460,106 | 249,258 | 2,202 | 115,845.6602426 |
| Pinned / PasCard | 55,800,042 | 222,339 | 2,033 | 106,304.1433282 |
| Fixed / round-1 Karda | 36,886,328 | 137,775 | 1,175 | 62,309.1217488 |
| Fixed / new Karda | 63,460,106 | 249,258 | 2,202 | 115,845.6602426 |
| Fixed / PasCard | 55,799,447 | 222,339 | 2,033 | 106,304.1004287 |

The author's Karda numbers reproduce exactly; rounded fee 62,309 -> 115,846. PasCard's fixed CPU differs by 595 despite the same version string. These are execution units and the harness's fee score, not compiler latency or a complete transaction fee.

After measuring, inspected and counted the authentic freshly emitted worktree fixture UPLC. `P/count_uplc.py` parses that emitted term and follows its accepting-context lambda applications, carrying original Data paths through pair/list operations; it is auxiliary instrumentation, not verdict or cost evidence. pluc supplies the actual verdict/cost. Its result is Unit and the static term also contains exactly 20 unConstrData applications. Full counts and call-site lines: `P/uplc-counts.json`.

| Same original Data cell | unConstrData applications on the accepting path | UPLC call-site lines in `P/fixture-karda.uplc` |
| --- | ---: | --- |
| root ScriptContext | 3 | 588, 577, 529 |
| root.0 TxInfo | 3 | 566, 384, 333 |
| root.2 SpendingScript | 4 | 516, 505, 496, 458 |
| root.2.0 TxOutRef | 1 | 485 |
| root.2.1 Maybe | 2 | 446, 435 |
| root.2.1.0 Datum | 3 | 417, 387, 338 |
| interval / lower Bound / Finite / closure | 1 each | 315, 297, 278, 253 |

The TxInfo field list is tailed **31 times**: the 16-field arity proof, then fresh 8-field and 7-field prefixes to read signatories and range. Root is tailed 5 times; datum 3 times; ScriptInfo 3 times. This is repeated work on the same immutable cells, not merely similar call sites. There is one complete signatory walk for this one-member fixture, not two; the interval's new `project_exact` already collects its selected fields in its arity walk.

The concrete cause is explicit: `emit_shaped_cast` continues with `k d` at `src/karda/locked_emit.ml:531`, discarding its decoded fields; ScriptContext binding re-unwraps at `:1257`; `check_txinfo_cell` proves arity with `needed:[]` at `:1205` and discards the decoded fields; `LNominalField` re-unwraps/projections at `:762`; view extraction re-unwraps TxInfo at `:312` and `:216` via the existing helper. Library constrTag/cast/projections similarly reuse Data but not the obtained pair/fields. This is the redundant work the controller explicitly requires corrected. No estimated CPU saving or unmeasured optimization claim is made.

Other possible optimizations, such as comparing already-decoded signer bytes instead of equalsData or hoisting validation across vector-membership searches, are INFO only. They are not acceptance requirements from this review.

## findings with severity and exact required changes

1. **P1 — The 28-byte signatory check is imposed on ordinary byte-list membership. Introduced by this change.** `src/karda/locked_emit.ml:257` checks every RHS element's length unconditionally; all `LIn` nodes use this walker at `:671`, while `src/karda/locked_ast.ml:354` / `locked_check.ml:323` permit ordinary byte lists and raw list fields. `PoolConfigV1.PoolConfig.stakeAdminPolicy` is explicitly `list Bytes`, not list PubKeyHash; `"x" in [B #78]` accepted before and now rejects/check. The ledger-linked raw-Data datum reproduces the same regression. This contradicts binding widths to declared types and the proposal's claim that non-PubKeyHash bytes do not receive the hash check.

   **Required change:** distinguish the membership element contract from the generic list representation, and propagate it through aliases/bindings. Apply exactly-28 validation only to the signatories view or a list actually declared to contain PubKeyHash. For ordinary Bytes/ScriptHash/string lists and raw Data byte-list membership, preserve the previous arbitrary-byte-width behavior, with explicit kind failure where that path promises total decoding. Keep the complete, unlimited signatory walk and malformed-later-element rejection. Add discriminating regressions for one-byte ordinary membership (including a declared list Bytes), 28-byte signatories, and 27/29-byte malformed signatories. The well-formed one-byte rows must return accept on the fixed evaluator; all fixture matrices must remain identical.

2. **P1 — Upper Extended deliberately skips the Data kind test to accommodate broken pinned pluc. Existing fault retained in the new law.** `src/karda/locked_emit.ml:152-153` explicitly says to avoid chooseData for Constr 2. Both upper-view policies fault on I/List/Map/Bytes extended values under the **fixed** evaluator. This directly violates the promised total constructor decode and the user's instruction not to weaken a kind test to please pinned pluc. It is not a pinned-only failure.

   **Required change:** wrap the upper Extended unConstrData in the same constructor-kind guard used for lower, rejecting non-constructors through TError. Remove the evaluator-specific bypass and its explanatory comments at `:15`, `:115`, `:152`, and the lower-specific pinned accommodation narrative at `:188`. Keep Karda's legitimate infinite-upper fence behavior on genuine Constr 0/2. Add a fixed-evaluator positive where a well-formed PosInf upper produces false and a policy requiring false accepts, plus I/List/Map/Bytes negatives requiring explicit rejection. Do not remove or broaden the kind discriminator to restore a pinned tag-2 accept; that evaluator limitation belongs to the pin/controller work.

3. **P2 — Decoded records are thrown away and unwrapped/walked again. Required by the controller's cost instruction.** The accepting fixture has 20 unConstrData calls for 10 constructor cells, including TxInfo 3 times and its 16/8/7 tail walks. Evidence and exact call sites are in the cost section.

   **Required change:** carry the decoded tag/field-list and selected fields alongside the original Data binding after a successful cast/record check; preserve that information through aliases. Use the original Data cell where Data equality/ABI requires it. Reuse those proven fields for ScriptContext tx/script-info projection, TxInfo views, purpose projections, datum projections, and Maybe tag/fields access. In particular, collect required TxInfo fields during its exact-count walk instead of `needed:[]` followed by new prefix walks. This must be a general private lowering rule, not keyed to the fixture. Preserve unused casts' rejection effects and the library-scope rule. Re-count freshly emitted fixture UPLC to demonstrate elimination of duplicate unwraps/prefix walks, then remeasure old/new under the same fixed evaluator and rerun the affected value matrices. Do not claim a particular cost saving before measuring it.

4. **P2 — Register and changed-test descriptions overstate what is checked and what the inputs represent.** The proposal's unconditional total-decoder wording and list of exceptions are not true as written. Its account says the read extended value is always Finite/other tags reject, but infinite upper fences may accept; it says all signatory elements are checked by the view, but count/bind-only views accept malformed elements; it calls the closure wrong-tag row a language rejection without identifying pinned pluc. It does not record the eager/lazy declared-field difference. Changed cert/proposal helpers retain ledger-shape and comparison-path claims they no longer prove.

   **Required change:** update the existing register proposal to state the actual selective/eager laws and known PasCard differences, after fixes 1-2: scalar PubKeyHash/POSIXTime checks are eager; other fields and unconsumed tx views are not deeply checked; signatory element validation is performed by membership, or strengthen that view deliberately only if separately authorized; upper finite/infinite/fence behavior and its unused infinite payload/closure checks must be named; adapter Bytes/Integer shape checks are distinct from ordinary datum-schema scalars. Report pinned 48/70 and fixed 49/69 separately and attribute closure 2's pinned rejection to the evaluator. Correct the changed-row record levels: the extra fields newly rejected are on lower Finite, lower closure, and lower Bound, not on the enclosing interval. Expand the exception list as described below. Correct the certifying/proposing helper/test comments and labels to describe synthetic declared records rather than ledger RegStaking/ProposalProcedure; reframe the proposing Constr-in-PubKeyHash negative as a malformed-field test and require `Failure("error term")`. Keep the existing equality/inequality/deposit/signer behavioral assertions. No user-law difference in the next section needs to be removed merely to match PasCard beyond the fixture.

## points for a ruling

**Closure tags are a common-law question, not a finding against Karda.** Fixed Karda and fixed PasCard accept lower closure tags **2, 3, 7, 200**, both with t=2000 and with t=999/deadline=1000. The latter establishes the t+1 law. Pinned Karda/PasCard reject/check tags 2 and 7, and accept 3/200. User-supplied information says AdaBasic/CABOL/CardaLog admit only 0/1; those languages were not executed in this review. Karda matches PasCard here and obeys the assigned law. A future shared closure rule needs a user ruling; it must not be silently imposed in this fix round.

**Negative closure tag -1 cannot supply a fixed-pluc script verdict through the supplied command line.** Fixed pluc rejects the argument before execution, exactly:

```text
Error parsing argument 1: <term>:1:135: Parse error: Constr tag must be non-negative
```

At t=999 the column is 134. Pinned text parsing accepts the negative-tag argument and both fixtures accept; this is not fixed-evaluator evidence. Also attempted a runtime `constrData -1` argument: both evaluators fault with `Evaluation error: Constructor tag too large or negative`. An independent always-accept Unit program faults on the same argument (`P/negative-tag-control.log`, exit 6), proving failure occurs during argument construction, before the script. Therefore I do not claim that fixed Karda accepts or rejects an already-existing Constr -1 cell. Its source closure law would treat any non-closed tag alike; testing that particular invalidly constructible value needs a different trusted injection surface. The exact attempted arguments and outcomes are saved.

**Ruling 9 permits eager-vs-lazy declared-field laws, but the proposal must name the difference.** The 28 Alpha/Beta fixed differences above concern malformed **unused** declared fields: Karda rejects at cast, PasCard accepts until a field is read. They are coherent Karda laws, not a reason to change Karda to lazy decoding. The proposal currently says only-as-far-as-PasCard without disclosing timing; correction, not semantic equalization, is required. No well-formed Alpha/Beta input differed under fixed pluc.

**Purpose payload casts are another distinct Karda contract.** Karda casts the user-supplied nominal credential/voter/certificate/procedure even for constant policies; PasCard's named gates keep those payloads Data. This explains the 27-byte rewarding/minting payload and mismatched tag-7 certificate differences. The policy/type combinations differ; do not turn them into a demand to bypass Karda's declared types. Named-gate-vs-datum-opening spent-reference behavior is also different and remains round-1 history. These facts need explicit register wording wherever its PasCard comparison would otherwise mislead.

**Upper infinity, view consumption, and residual surfaces need a truthful boundary description.** Beyond the fixture Karda may coherently keep its finite/infinite upper fence law. The proposal is silent or wrong about its ignored infinite fields/closure, so this point is reported for a ruling if a stronger common law is wanted. The raw kind bypass is independently a fix (finding 2), not part of that legitimate semantic choice. Similarly, count/bind-only signatory views currently check list kind but not elements; a universal eager signatories type law would require an explicit behavior decision. This review does not silently demand that expansion.

The author's **surfaces without the laws** list is substantially true but **not complete**:

- Older `s: Spending` (`narrowing_impl.ml`) and array/typed residual lowering (`value_view.ml` and its own validity walk) did not receive this change. All family cases stay on those older routes and have zero changed rows. FC05/06/07 narrowing and the array ports named in the proposal remain outside this strictness implementation. The older eight-signer path remains visible at `narrowing_impl.ml:2440`; the locked route has no cap. Removing that older cap is the separate ruled follow-up, not this review's fix.
- Mint map decoding remains raw UnMapData at `locked_emit.ml:635`, `:654`, `:667`; the nested helper walks are not made total by this patch. Own-policy resolution's input/address/credential walk at `:1098` is likewise unguarded. Additionally, **own-policy ScriptInfo dispatch itself** uses raw UnConstrData at `:1091`, before the later purpose cast when an own-policy asset/count-at view triggers derivation (`:1250`); the proposal's “own-policy input walk” wording misses that dispatch and minting payload extraction. `P/mint-own-dispatch.karda` with integer ScriptInfo rejects/evaluator under both evaluators with both compilers (`P/own-dispatch-results.json`). By contrast, whole-mint count needs no own-policy derivation and its malformed ScriptInfo now rejects/check (`P/extra-generalities.json`).
- Ordinary schema scalar/list/Data fields not proved by a cast remain raw at use: integer unIData (`:850`), bytes unBData (`:876`), list unListData (`:923`), reductions over unproved integers (`:988`). Nominal child fields are not recursively checked (`locked_check.ml:809`); their later projection can fault. The existing “projections of cells the cast did not prove” description covers this only if it is stated to include nested nominal records and ordinary scalar/list fields.
- First at `locked_emit.ml:749` can fault even on a **kind-proven but empty** list from constrFields, or empty signatories. “First on a list the route did not prove” is too narrow: nonemptiness is a separate proof. Count walks a proven list safely but does not validate elements.
- **Signatories kind-only/count/unused-binding paths** and **infinite upper Extended fields/closure** are additional selective-check exceptions. The current **upper Extended kind bypass** is a gap requiring fix, rather than an acceptable permanent exemption justified by pinned pluc.

No change to older routes, family sources, or protected fixtures is required by these reported residual surfaces. Their omissions must not be presented as shipped total decoding.

Register DO was exercised: different declared datum programs, pure policies, all six purposes, open/closed/infinite unread upper, one/several/many signers, empty reference id, empty TxInfo id (both fixture compilers accept under both evaluators; `P/extra-generalities.json`), zero/negative reference index, negative deadline. Register DON'T was exercised at each record/field depth with actual Data; all promised fixture malformed classes reject/check on fixed pluc. Its generic assertions are falsified by the separate upper unwrap and non-membership signatory probes, and its “wrong tag closure” explanation is evaluator-dependent. The new register sentence is therefore not ready to merge verbatim.

## what you did not check

- No build, full repository suite, Lean proof, release gate, evaluator rebuild or pin update. The built compiler/test executables were used as instructed. Evaluator pin movement/landing remains controller work under ruling 13.
- No ledger-node validation or transaction submission. Ledger-positive Data uses the fixed harness's encodings and linked purpose fields; it proves compiled execution, not an independently serialized on-chain transaction.
- No execution of the other three languages; their source/fixture immutability was checked. The closure-law statement about them comes from the controller's supplied facts.
- No exhaustive certificate/voter/governance variant coverage, no deep validation claim for opaque payloads, map/input walks or older routes. Scope gaps are reported above, not silently qualified.
- No fixed-pluc verdict on an injected Constr -1 cell: its parser and constructor builtin prevent that injection. No parse/argument-construction failure was counted as compiler rejection evidence.
- No measured benefit from a decoding-sharing fix, because this is a review and no compiler was edited. Costs and duplicated-work counts describe the reviewed binary only.

Only this dossier was added to the worktree; probe programs, contexts, logs and reports live in P. No commit was made.
