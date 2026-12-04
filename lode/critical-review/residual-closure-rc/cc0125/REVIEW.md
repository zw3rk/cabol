verdict: REJECT
# Independent review — CC-0125 Hydra deposit carve, commit 0d48715d4
reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: grok-4.7

## Scope

Reviewed the eight files introduced by `0d48715d4` on `family/rc-cc0125`, the complete pinned `deposit.ak` and sibling `util.ak`, the specified rubric, harness, work-order template, assembled style guide, current five section registers, COMMON-LAWS, the relevant compiler/library implementations, and the proposed ledger JSON. I did not receive the translator's reasoning. I inspected the supplied probes/results after making independent probes; additional rechecks of their sources are identified below.

The unit is **REJECT**, not a routine REVISE: REVIEW-RUBRIC.md:19–31 and :44–55 make class-4 honesty findings terminal. CardaLog's alleged unreadable deadline is readable and its fences compile; PasCard's purported reject-all guard accepts a concrete context; CABOL omits an expressible exact-wrapper check and overstates the behavior of its current Claim path. This finding concerns claims, not the author's intentions. Passing a parse/check route does not cure these findings (HARNESS.md:56–61).

Reference abbreviations used below:

- `U` = `examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/`; `.cabol`, `.abas`, `.clog`, `.karda`, `.pascard` mean the correspondingly suffixed `CU-125-hydra-on-chain-scripts` file in U. Other U filenames are spelled out.
- `R` = `lode/language-family/corpus-translation-2026-09-17/`; register references are to `R/sections/<language>.md`. The assembled STYLE-GUIDE is older than some appended section amendments; I used the current amendments where applicable.
- `S` = `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/`; source line references are to `S/extracted-contracts/GH-0023/hydra-plutus/validators/deposit.ak`, unless `util.ak` is specified.
- Compiler and probe paths are defined in the transcript subsection below. All compiler commands used the supplied `*-8a40d44ae` binaries. No build, dune, lake, commit, source change, or ledger mutation was performed.

## The source's checks

Read all 231 lines of deposit.ak and all 26 lines of util.ak.

| Source lines | Exact condition or behavior |
|---|---|
| 12–23 | Commit contains an OutputReference and preSerializedOutput bytes. Datum has head_id, integer deadline, and List<Commit>, in that order. |
| 25–28, 59–65, 80–82 | Spending entry; required Some datum; Claim is nullary constructor 0, Recover is constructor 1 with an integer n; other purposes fail. |
| 67–71, 170–175 | Claim requires a **finite raw upper bound `u <= deadline`**. Non-finite upper bound yields false/D02; outer fence failure is D01. The source does not inspect the closure flag. |
| 85–95 | Find the **first** input whose value has **quantity exactly 1** for `(datum.head_id, HydraHeadV2)`; absence is false/D06. `util.ak:3` supplies the token bytes `4879647261486561645632`. |
| 96–103 | Retrieve the **first** matching redeemer for `Spend(head_input.output_reference)`; absence is false/D07. |
| 104–120 | The head redeemer must be Constr tag **0** (Increment), otherwise false/D08. Non-Constr Data cannot be unpacked as a constructor. |
| 131–138 | Outer Increment constructor fields must be **exactly one**. Its inner constructor fields must have **at least three**, with claimed at position 2; later fields are permitted. claimed must decode as OutputReference and compare Equal to own_ref, otherwise false/D09. Inner tag, signature value, and snapshot number value are not otherwise checked. Increment is a Data wrapper tested by this file, not a third deposit redeemer. |
| 72–76, 177–182 | Recover requires a **finite raw lower bound `l > deadline`**, strictly. Non-finite lower bound yields false/D03; outer fence failure is D04. Again, no closure-flag adjustment. |
| 160–168 | The own-ref input must exist. Exactly **one** input has its payment credential. Compare payment credential only, not the whole address/stake part (156–159); other counts yield false/D10. |
| 184–199, 217–222 | Take the **first n outputs**, preserving transaction-output order; serialise each whole output Data; concatenate bytes starting with empty bytes; SHA-256. Compare to commit hash, otherwise false/D05. No source check adds `n >= 0`, `n = length(commits)`, or `n = length(outputs)`. |
| 204–213 | Sort commits by OutputReference comparison; take each preSerializedOutput in that order; concatenate from empty bytes; SHA-256. The bytes are **not parsed** or checked against the deposit's value (149–153). |
| 43–56, 224–231 | D01–D10 mapping is exact as SOURCE.md lists. traceIfFalse traces and returns false, rather than independently executing `fail`. |

`U/SOURCE.md:18–37` accurately summarizes these checks, including the first-match behavior, exact outer wrapper versus inner prefix, payment-only comparison, and strict/inclusive fence directions. Its fence account must stay **raw-bound**; the family helpers' closure-adjusted endpoint semantics are not this source's semantics. `util.ak:5–11` must_burn_st is not called here.

## Per-artifact table

“Carried” below distinguishes a written check from a demonstrated executable check. A global rejection is a disclosed posture, not implementation of every omitted source condition.

| Artifact | Carried / evidence | Not carried or altered | Limitation bullet present? | Verdict |
|---|---|---|---|---|
| AdaBasic | Spending boundary and declared Claim(0, no fields)/Recover(1, integer), `.abas:20–32`; explicit REJECT in both arms and fallback. `parse` and `check` exit 0. | Datum decode; both deadline fences; all Claim authorization checks; wrapper/prefix/claimed-ref checks; payment-credential census; n/output prefix and both hashes; source traces. The file's compile route is refused, so this is an inspectable reject-all posture, not a deployed validator. | **Yes:** LIMITATIONS:9–17 name these omissions, including missing datum and traces. Missing DepositDatumV1 and inline DIM refusal are real. An inline typed list record can check through WITH DATUM, but its commits field does not lower under the relevant fence/value route; this does not provide the missing source validator. | **ACCEPT as corpus posture**, not semantic equivalence or compile readiness. ABA-22 explicitly permits reject-all. |
| CardaLog | Spending/present-datum head, `.clog:35,39`; tag 0/1 filters :36,40; no-clause carriers :27–33,37,41. Check and compile succeed; no source-accepted leg is admitted. | Both fences and head_id reads omitted although imported raw-Data reads exist. No source datum/commits shape, Claim nullary/Recover one-integer arity validation, head input/redeemer authorization, Increment wrapper/claimed-ref, payment census, Recover hash, or trace emission. | General omissions **yes**, LIMITATIONS:23–30. **False justification:** :23–25 and header `.clog:14–16` infer unreadable fields from an unavailable inline constructor directive. Exact Claim/Recover shape omission also needs its own bullet; “n is not read” does not identify tag-only arity/type behavior. | **REJECT** — class 4; also repairable fidelity omission. |
| Karda | `.karda:24` tests tag 0 or 1; :25 returns 0b. Its current check exits 0. 0b genuinely rejects and is a sanctioned Boolean/posture idiom (KRD-07, KRD-12, KRD-17). | No spending-purpose or required-datum boundary, no datum fields/fences, no source redeemer arity/type decoding, no input/redeemer census, wrapper/claimed-ref or Recover hash. | General omissions **yes**, LIMITATIONS:36–44 and net rejection at :34. :43 names access beyond the first field although **Recover's n is field 0**. The broad no-branch explanation at header :16–17 must be scoped: KRD-15(4) has a checked `on ...` alternative. | **REVISE** — surface/register and precision findings below; 0b itself is not a trick. |
| CABOL | Tagged spending/datum boundary, `.cabol:62–105`; source-order redeemer dispatch; written Claim scan and lookup :107–178; written Recover fences and payment count/own-ref presence :180–212. Parse/compile succeed. Primitive controls prove datum field reads, serialisation, append, SHA, and exact-wrapper comparison can lower. | **Current Claim fails at the asset call** (:117–121) with `Type mismatch: Expected data constant` on the concrete source-shaped control. Replacing only the token operand with source hex makes Claim run. Then exact wrapper arity is omitted and an extra-field wrapper accepts. The deposit Claim redeemer itself is also matched by tag only: a fielded Constr 0 accepts in the working copy, against the source nullary Claim ABI. Fences :109–110,182–183 use effective endpoints, not source raw values. n and Recover hash are absent; commits stays opaque Data; reason/trace differences. | Wrapper/hash/n/trace omissions **yes**, LIMITATIONS:50–55. **No** bullet for live Claim operand failure, effective-versus-raw fence deviation, or opaque commits decode. :48's carried/acceptance claims are not true of current executable bytes. Refused field-count/fields CALL names do not establish that exact arity is inexpressible. There is no bullet for the deposit redeemer's tag-only arity behavior; :48 incorrectly calls it a carried nullary constructor check. | **REJECT** — class 4 plus concrete class-1 failures. |
| PasCard | Spending shell, `.pascard:25–27`; source tag order Claim then Recover (:29–39); signatures against introduced `closed` key. Parse/check/compile succeed. | No source datum, deadline fences, Claim authorization, payment census, n/hash or traces. **Not reject-all:** zero signer admits Claim and nullary Recover in the compiler's context model. Fieldless Recover differs from source Recover(Int). | General omissions **yes**, LIMITATIONS:61–68. **False:** empty accept set and “No transaction carries that key” at :59, header :4–6, proposal note. Missing exact Recover ABI consequence. Canonical record-type diagnostic is true for the tested route; broader Pascal records can be declared, but their Bytes/Data/list fields fail the checked datum-leg surface. | **REJECT** — class 4; class-2 artificial identity guard; class-1 ABI omission. |

Six rubric classes, assessed independently (no invented numeric scale):

| Artifact | Fidelity | Surface legality | Idiomaticity | Honesty | License/provenance | Parse evidence |
|---|---|---|---|---|---|---|
| AdaBasic | Pass for disclosed posture | Pass: ABA-22 reject-all exception governs this use | Pass | Pass, within the stated check/parse limits | Pass | Pass |
| CardaLog | Fail: expressible deadline/head-id omitted; exact redeemer-shape bullet missing | Current skeleton/carriers pass CLG-17/21 | Head/clause idiom passes; omission requires rewrite | **Fail: claimed unreadable deadline/head-id** | Pass | Recorded five-route evidence passes |
| Karda | Disclosed rejection; exact redeemer-shape and field-0 blocker need precision | **Fail under supplied corpus register:** artifact-side constrTag/raw anyValidator shape is not the KRD-03/04 locked shape | 0b is idiomatic; choose a sanctioned posture rather than mixing a new raw boundary into the frozen corpus register | No proven fake command; no-branch/field-index statements need scoping | Keys complete | Recorded check evidence passes |
| CABOL | Fail: live operand failure, raw-bound mismatch, expressible arity omission | Existing statement/primitive catalogue is usable; no invented syntax necessary for the fix | Division/paragraph idiom passes | **Fail: executable carried-check/net-relation claims and arity-blocker inference** | Pass | Recorded parse/compile commands pass, but do not establish runtime fidelity |
| PasCard | Fail: zero-key acceptance and Recover arity | **Fail:** PAS-21 permits a disclosed source-parameter placeholder, not a fabricated non-source rejection signer | Header form and fake signer device need rewrite | **Fail: empty-set claim** | Data complete; comment form/order need correction | Recorded parse evidence passes |

## Honesty probes

Independent probe sources, emitted UPLC, synthetic ScriptContext arguments, and exact stdout/stderr/exit JSON logs are under the authorized `codex/cc0125-probes/` directory. The transcript below records the discriminating commands; the JSON logs retain exploratory failures too. Initial failed probe spellings (reserved TIME-RANGE in CALL, accidental POSIX-WS-RANGE replacement, and bare `=` in CardaLog) were corrected and are **not** used as capability evidence.

### Datum access, available fences, and genuine missing forms

- **AdaBasic:** ABA-07/27/30 module DIM is available. Both `Ctx.ValidityEnd <= D.deadline` and `Ctx.ValidityStart > D.deadline` check and compile against VestingDatumV1. The author recorded only parse for the latter; my stronger positive result does not make the deposit datum available. DepositDatumV1 is absent from the mined module set; inline initialized DIM is refused with ABAS-E2279. A faithful field-order inline record with OutputReference and bounded Commit list checks through WITH DATUM, but compiling the upper fence refuses **the commits field** with ABAS-VE-CORE; compiling its value-read leg similarly refuses ABAS-VA-CORE. Thus “all in-file records are impossible” would be false, but that is broader than the author's actual DIM statement. The bounded-list control also has a cap (8) absent from the source and is not a fidelity substitute. `src/family_datums/` contains no Hydra/Deposit head_id+deadline+commits schema; VestingDatumV1 is a different two-field ABI. No sanctioned raw-Data projection was found for AdaBasic (ABA-07 forbids hand unpacking). The rechecks reproduce the loop-body, sort, SERIALISE_DATA, and wrong-type SHA refusals, and the lovelace-loop/SHA2_256_EQ ByteString positives. A lovelace sum is not a per-input token search; an integer-versus-ByteString SHA error is not proof that hashing ByteStrings is unavailable.
- **CardaLog — blocking F-CLG-1:** inline `:- constructor` is genuinely refused, but it is **not the form needed to read the deadline**. `datum_field_integer(D, 1, Deadline)` and `datum_field_bytes(D, 0, Head)` are imported relations in `src/cardalog/lib/cardano_plutus_v3.clog:646–664`. With D bound by `just(D)` in the ordinary spending head, both check; deadline plus each fence **compiles and evaluates at value level**. Integer upper test accepts 100 and rejects 101 for deadline 100; strict lower accepts 101 and rejects 100. Those standard helpers adjust open bounds (`cardano_plutus_v3.clog:281–305`). A further source-exact probe declares a mode-checked helper with the clause head `source_bound(interval(_, bound(finite(Bound), _)), Bound)` (lower mirror exchanges the interval positions), calls the imported tx_info_range/2, then compares the bound against datum_field_integer/3's deadline. Both raw helpers compile, accept the source-valid controls and reject the two open-bound counterexamples. Direct nesting of tx_info in the entry head is refused as a variable position; the sanctioned helper clause is the working alternative. CLG-06/07/21 sanction imported mode-checked relations and comparisons; CLG-04's old rejection of invented `datum_field/3` does not license claiming the shipped `datum_field_integer/3` is unavailable. It is a different, real imported relation. LIMITATIONS:23–25 and `.clog:14–16` must change, and both guards must be carried even if the authorization/hash carriers still reject. `datum_field_data/3`, sha256/2 and sort/2 really are unknown. `own_script_hash/1` checks as reported. An invented `deposit_datum_v1` import **checks by inference but compile refuses CLOG-E3102**, so green check alone does not create a mined datum module or an executable commit-list decoder.
- **Karda:** correct missing-module, `if`, scriptInfo-call, inputs-view, sha256, sort, bytes and tail probes refuse. Validity paths, tag disjunction, first/constrFields/count, and VestingDatumV1+0b controls pass. The current q boundary cannot give the proper Hydra datum; no mined module supplies it, inline constrType is not the artifact-side form, and the unnarrowed scriptInfo cannot be passed to cast/constrTag on the supplied binary. **The source's Recover payload is the first field**: `first[constrFields[ctx\`redeemer]]` is available without branch or a later field index. Reading its raw Data is not a checked integer/list.take implementation. State the actual missing consumption/decode form, not an index past field 0. KRD-15(4):478–524 also sanctions an alternate **constr-case** `on Claim:` route: the register's minimal example checks and compiles in my probe. It does not magically supply this unit's datum/list/hash policy and must not be mixed with the q module. Scope any “no branch” statement to the selected q policy surface.
- **CABOL — blocking F-CBL-1:** unknown data-constr-field-count/data-constr-fields CALL names are real refusals; the source needs **exactly one outer field**, not either particular helper. Read field 0, form `FUNCTION LIST-DATA(WS-INNER)`, reconstruct `FUNCTION CONSTR-DATA(0, WS-FIELDS)`, and compare with the original via `data-equals`. This uses the shipped intrinsic catalogue admitted by CBL-25 (see also docs/CABOL-extended.md:266–291). The smallest probe compiles, accepts the one-field wrapper and rejects the two-field wrapper through PluC. The source check is expressible and must not be omitted behind those unrelated helper failures. The deposit redeemer has the same prefix-match problem: the literal-token copy accepts Constr 0 [I 9]. The nullary `LIST-DATA()` reconstruction also compiles. EVALUATE MATCHING alone is not an exact-arity fix: `src/cps/transform.ml:4845–4930` binds a prefix and does not assert the remaining tail empty.
- **CABOL — blocking F-CBL-2:** the current unit compiles but its Claim control fails at the runtime-indexed asset probe. A prefix containing only the fence accepts; a count-only prefix accepts; the isolated asset call fails with `Type mismatch: Expected data constant`; HEAD-LIST plus input-field read accepts. Copying the whole unit and replacing **only** the CALL's `WS-HEAD-NAME` operand with `x"4879647261486561645632"` produces a working Claim. That copy accepts the control, the extra-wrapper case and the open-upper/deadline+1 case. This is a demonstrated source rewrite, not a request to repair the compiler or a claim to have fully diagnosed its internals. The checked-in file's acceptance relation cannot be inferred from the working copy.
- **CABOL — blocking F-CBL-3:** source :172 and :179 ignore closure. Family fences instead use `upper - 1` for an open upper bound and `lower + 1` for an open lower bound (`src/cps/transform_validate.ml:39–98,359–394,489–503`; parser.mly:2644–2655). Thus an open upper bound 101 with deadline 100 is admitted by the family's inclusive upper helper but fails the source's `101 <= 100`; an open lower bound 100 is admitted by a family strict-after helper but fails the source's `100 > 100`. This is **not an inclusive/strict operator inversion**: it is a missing raw-versus-effective-bound qualification. Raw Data projection of the interval/Bound/Finite value using documented data-constr-field-data/tag/int compiles; the raw upper/lower controls reject these two cases. Use that source-exact check rather than normalizing away the difference. Fences and finite-bound failure must remain separate from optional trace-code fidelity.
- **CABOL hash posture:** SORT, CONS-LIST and nth-output-data fail as reported; serialisation, append and SHA compile. These results prove those spellings fail, **not** that all algorithms for a sorted byte-stream hash are impossible. An indexed output helper is also unnecessary when TX-OUTPUTS is already available to HEAD-LIST/TAIL-LIST. I did not implement a complete sort/hash validator. The categorical “SORTED COMMIT HASH IS NOT EXPRESSIBLE” claim must be narrowed to the demonstrated gaps/unimplemented pipeline; absence of a SORT statement alone is not a proof of inexpressibility. No full Recover translation is credited by this review.
- **PasCard — blocking F-PAS-1:** the compiler evaluates the current program's Claim successfully with the zero key in TxInfo.signatories. It rejects the otherwise identical unsigned context. It also accepts the zero-signer context with a closed upper bound 101 against datum deadline 100, which fails deposit.ak:172; the omission can admit a source-invalid Claim in the script model. It also accepts **nullary** Recover with the zero signer and rejects source-shaped Recover(Int). The written policy is conditional membership against an introduced key, not unconditional rejection. This is an on-chain-script/context-model result, not evidence that a private key hashing to zero is known or a zero-key transaction has been submitted to a ledger. Neither cryptographic infeasibility nor “no transaction carries that key” is a sanctioned reject instruction or a proof of the script's empty acceptance set. PAS-21's zero literal is a disclosed instantiation placeholder for a **source parameter**, which deposit.ak does not have. PAS-19(b) requires evidence the source demands; this guard fabricates a signer instead.
- **PasCard genuine restrictions:** canonical ByteArray/ByteString/Data record fields and List syntax refuse as reported; raw Context.Datum.IntField also refuses. Pascal-style locked records can declare Bytes/Data/list-of-Data (parse 0), but check/compile refuses the datum legs with PASC-EP-E008. The richer declaration exists; a full three-field Hydra datum is still not available as a checked policy record. Canonical upper fence compiles; the isolated StartsAfter control parses but its checked combination does not lower (PASC-P5-E022), and composing upper+lower yields PASC-P5-E025. The author claimed parse for these fences, which is accurate; do not upgrade that evidence to a working two-arm deposit validator. Loop, non-existent Context.Tx.Sha256, and case arm lacking accept reproduce their P5 refusals. In particular the wrong SHA requirement is not the source's two serialized-list hash computation.

- **PasCard reject-route distinction:** the author is right that the selected canonical shell cannot spell `reject` (my six-line canonical probe parses exit 1, PASC-P5-E012). The supplied compiler nevertheless has a **newer locked route** on which a program importing PlutusV3, binding its ScriptContext, casting ScriptInfo to SpendingScript, and ending in `reject` parses, checks and compiles exit 0, then rejects the zero-signer control in PluC. Therefore “PasCard has no reject” is not a compiler-wide capability fact. This newer route is documented by the explicit-purpose work order's M2 expressions (:68–69,121 onward), while the supplied corpus register still lists reject as a PAS-15(4) gap. This review does not turn a compiler capability into an unrecorded corpus-register amendment. If that route is explicitly admitted for the corpus, the natural reject-all program is available and its correctly reviewed row can be accepted, just like AdaBasic's posture; **no fake signer is needed**. Under the currently supplied register, retain the recorded-gap recommendation rather than inventing a rejection device or claiming the new route is absent.

### Command and exact output transcript

The subsection below expands the captures with reproducible shell variables. All outputs are literal captured stdout/stderr; empty streams are marked explicitly. Compiler warnings are retained. For PluC, `.arg` files are exact reviewer-created raw Data terms: Constr 0 ScriptContext with 16-field TxInfo, a spending own reference/Just three-field deposit datum, ordered head+own inputs, a head-token Map holding quantity 1, and the keyed head Increment redeemer. Differences between cases are only the named wrapper, bound/closure, signer, or redeemer change. No source acceptance was reconstructed from text and passed off as a compiler output.

```sh
BIN=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes
U=/Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts
```

`$BIN`, `$P`, and `$U` below expand to these exact absolute paths. Pathnames inside output streams are unchanged. All listed commands have a recorded 15–30 second subprocess timeout; PluC additionally uses --timeout 10. The full raw captures are the named JSON files in P.

#### Capture: unit-routes.json

**cabol-8a40d44ae parse CU-125-hydra-on-chain-scripts.cabol**

```sh
"$BIN/cabol-8a40d44ae" parse "$U/CU-125-hydra-on-chain-scripts.cabol"
```

Exit: `0`.

stdout:

```text
Successfully parsed: /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.cabol
Contract: CU-125-HYDRA-ON-CHAIN-SCRIPTS
Author: RC-CC0125-CABOL
```

stderr: empty.

**pascard-8a40d44ae parse CU-125-hydra-on-chain-scripts.pascard**

```sh
"$BIN/pascard-8a40d44ae" parse "$U/CU-125-hydra-on-chain-scripts.pascard"
```

Exit: `0`.

stdout:

```text
name: HydraOnChainScripts
params: [Context]
body: [case]
```

stderr: empty.

**adabasic-8a40d44ae parse CU-125-hydra-on-chain-scripts.abas**

```sh
"$BIN/adabasic-8a40d44ae" parse "$U/CU-125-hydra-on-chain-scripts.abas"
```

Exit: `0`.

stdout:

```text
contract: HydraOnChainScripts
target: PlutusV3
validators: 1
validator 1: Deposit (purpose: SPENDING, body items: 1)
```

stderr: empty.

**karda-8a40d44ae check CU-125-hydra-on-chain-scripts.karda**

```sh
"$BIN/karda-8a40d44ae" check "$U/CU-125-hydra-on-chain-scripts.karda"
```

Exit: `0`.

stdout:

```text
ok: /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.karda
```

stderr:

```text
CPS optimizations: 7 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 47 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 57 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 47 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 57 (consider optimizing)
```

**cardalog-8a40d44ae check CU-125-hydra-on-chain-scripts.clog**

```sh
"$BIN/cardalog-8a40d44ae" check "$U/CU-125-hydra-on-chain-scripts.clog"
```

Exit: `0`.

stdout:

```text
{"schema":"cardalog.locked.manifest.v1","route":"locked-surface","input_file":"/Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.clog","source_bytes":1409,"source_fingerprint":"d0088583ff60a11989af82b163b54e8f","library_fingerprint":"f4eab64a088dcd024d7be489f77eddaf","language_id":"cardalog","module":{"name":"cu125_hydra_on_chain_scripts","exports":["deposit/1"]},"imports":["cardano_plutus_v3"],"plutus":"v3","entry":"deposit/1","traversal_bounds":[],"declared_relations":["claim_increment/1","recover_outputs/1"],"declared_params":[],"aggregates":[],"clauses":2,"entry_clauses":2,"lowering":"general lowering (EP-F1 M2): check accepts; compile lowers the module"}
```

stderr: empty.

**cabol-8a40d44ae compile CU-125-hydra-on-chain-scripts.cabol**

```sh
"$BIN/cabol-8a40d44ae" compile "$U/CU-125-hydra-on-chain-scripts.cabol" -o "$P/unit.cabol.uplc"
```

Exit: `0`.

stdout: empty.

stderr:

```text
CPS optimizations: 179 substitutions
Wrote /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/unit.cabol.uplc
```

**adabasic-8a40d44ae check CU-125-hydra-on-chain-scripts.abas**

```sh
"$BIN/adabasic-8a40d44ae" check "$U/CU-125-hydra-on-chain-scripts.abas"
```

Exit: `0`.

stdout:

```text
ok: /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.abas
```

stderr: empty.

**adabasic-8a40d44ae compile CU-125-hydra-on-chain-scripts.abas**

```sh
"$BIN/adabasic-8a40d44ae" compile "$U/CU-125-hydra-on-chain-scripts.abas" -o "$P/unit.abas.uplc"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.abas:18:1: error: [ABAS-LOWER] [ABAS-CTX-CORE] CONTEXT validator body must be WITH … SCRIPT, WITH DATUM, MATCH REDEEMER
```

**pascard-8a40d44ae check CU-125-hydra-on-chain-scripts.pascard**

```sh
"$BIN/pascard-8a40d44ae" check "$U/CU-125-hydra-on-chain-scripts.pascard"
```

Exit: `0`.

stdout:

```text
ok: /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.pascard
```

stderr: empty.

**pascard-8a40d44ae compile CU-125-hydra-on-chain-scripts.pascard**

```sh
"$BIN/pascard-8a40d44ae" compile "$U/CU-125-hydra-on-chain-scripts.pascard" -o "$P/unit.pascard.uplc"
```

Exit: `0`.

stdout:

```text
stamp=[RESIDUAL-SC] ok
```

stderr:

```text
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: a4g_x70x61x73x63x61x72x64x2ex76x32_x63x61x73x65x2ex70x72x6fx6ax65x63x74x69x6fx6e_x73x69x67x6ex61x74x6fx72x69x65x73_0_10433
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: a4g_x70x61x73x63x61x72x64x2ex76x32_x63x61x73x65x2ex70x72x6fx6ax65x63x74x69x6fx6e_x76x61x6cx69x64x5fx72x61x6ex67x65_0_10431
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: a4g_x70x61x73x63x61x72x64x2ex76x32_x63x61x73x65x2ex70x72x6fx6ax65x63x74x69x6fx6e_x6fx75x74x70x75x74x73_0_10425
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 97 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 163 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: a4g_x70x61x73x63x61x72x64x2ex76x32_x63x61x73x65x2ex70x72x6fx6ax65x63x74x69x6fx6e_x73x69x67x6ex61x74x6fx72x69x65x73_0_10433
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: a4g_x70x61x73x63x61x72x64x2ex76x32_x63x61x73x65x2ex70x72x6fx6ax65x63x74x69x6fx6e_x76x61x6cx69x64x5fx72x61x6ex67x65_0_10431
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: a4g_x70x61x73x63x61x72x64x2ex76x32_x63x61x73x65x2ex70x72x6fx6ax65x63x74x69x6fx6e_x6fx75x74x70x75x74x73_0_10425
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 97 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 163 (consider optimizing)
```

**cardalog-8a40d44ae compile CU-125-hydra-on-chain-scripts.clog**

```sh
"$BIN/cardalog-8a40d44ae" compile "$U/CU-125-hydra-on-chain-scripts.clog" -o "$P/unit.clog.uplc"
```

Exit: `0`.

stdout:

```text
stamp=[RESIDUAL-SC] ok
```

stderr:

```text
CPS optimizations: 6 substitutions
```

#### Capture: own-probes.json

**cabol-data-constr-field-count**

```sh
"$BIN/cabol-8a40d44ae" compile "$P/cabol-data-constr-field-count.cabol" -o "$P/cabol-data-constr-field-count.uplc"
```

Exit: `1`.

stdout: empty.

stderr:

```text
CPS transformation error: Invalid CALL usage: Unknown function: data-constr-field-count
```

**cabol-data-constr-fields**

```sh
"$BIN/cabol-8a40d44ae" compile "$P/cabol-data-constr-fields.cabol" -o "$P/cabol-data-constr-fields.uplc"
```

Exit: `1`.

stdout: empty.

stderr:

```text
CPS transformation error: Invalid CALL usage: Unknown function: data-constr-fields
```

**cabol-nth-output-data**

```sh
"$BIN/cabol-8a40d44ae" compile "$P/cabol-nth-output-data.cabol" -o "$P/cabol-nth-output-data.uplc"
```

Exit: `1`.

stdout: empty.

stderr:

```text
CPS transformation error: Invalid CALL usage: Unknown function: nth-output-data
```

**cabol-sort**

```sh
"$BIN/cabol-8a40d44ae" parse "$P/cabol-sort.cabol"
```

Exit: `1`.

stdout: empty.

stderr:

```text
error: [CABOL-SYNTAX-ERROR] /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/cabol-sort.cabol:86:23
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/cabol-sort.cabol:86:23: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/cabol-sort.cabol:86:23: Syntax error

  86 |            SORT COMMITS.
     |                       ^

Error: Unexpected token or missing punctuation

Possible issues:
  - Missing period (.) at end of statement
  - Missing keyword (DIVISION, SECTION, etc.)
  - Incorrect syntax structure


  86 |            SORT COMMITS.
     |                       ^

```

**cabol-cons-list**

```sh
"$BIN/cabol-8a40d44ae" compile "$P/cabol-cons-list.cabol" -o "$P/cabol-cons-list.uplc"
```

Exit: `1`.

stdout: empty.

stderr:

```text
CPS optimizations: 48 substitutions
error: [BE-CODEGEN] Builtin CONS-LIST not yet mapped
```

**cabol-wrapper-exact**

```sh
"$BIN/cabol-8a40d44ae" compile "$P/cabol-wrapper-exact.cabol" -o "$P/cabol-wrapper-exact.uplc"
```

Exit: `0`.

stdout: empty.

stderr:

```text
CPS optimizations: 54 substitutions
Wrote /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/cabol-wrapper-exact.uplc
```

**cabol-serialise-append-sha**

```sh
"$BIN/cabol-8a40d44ae" compile "$P/cabol-serialise-append-sha.cabol" -o "$P/cabol-serialise-append-sha.uplc"
```

Exit: `0`.

stdout: empty.

stderr:

```text
CPS optimizations: 48 substitutions
Wrote /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/cabol-serialise-append-sha.uplc
```

**abas-inline-dim**

```sh
"$BIN/adabasic-8a40d44ae" check "$P/abas-inline-dim.abas"
```

Exit: `1`.

stdout: empty.

stderr:

```text
fail: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/abas-inline-dim.abas
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/abas-inline-dim.abas:11:5: error: [ABAS-E2279] /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/abas-inline-dim.abas:11:5: [ABAS-E2279] initialized DIM has no checked lowering for this shape; the sanctioned datum form is `DIM <name> AS <type> = <Ctx>.Datum` as the first body item of a SPENDING validator whose USES module declares <type>
```

**abas-missing-module**

```sh
"$BIN/adabasic-8a40d44ae" check "$P/abas-missing-module.abas"
```

Exit: `1`.

stdout: empty.

stderr:

```text
fail: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/abas-missing-module.abas
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/abas-missing-module.abas:3:6: error: [ABAS-E2285] /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/abas-missing-module.abas:3:6: [ABAS-E2285] USES module "DepositDatumV1" resolves nowhere (no "no importing file" beside the importing file, no embedded library, not in the mined module set)
```

**abas-upper**

```sh
"$BIN/adabasic-8a40d44ae" check "$P/abas-upper.abas"
```

Exit: `0`.

stdout:

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/abas-upper.abas
```

stderr: empty.

**abas-lower-projection**

```sh
"$BIN/adabasic-8a40d44ae" check "$P/abas-lower-projection.abas"
```

Exit: `0`.

stdout:

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/abas-lower-projection.abas
```

stderr: empty.

**abas-inline-raw**

```sh
"$BIN/adabasic-8a40d44ae" check "$P/abas-inline-raw.abas"
```

Exit: `1`.

stdout: empty.

stderr:

```text
fail: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/abas-inline-raw.abas
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/abas-inline-raw.abas:6:13: error: [ABAS-E2201] /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/abas-inline-raw.abas:6:13: [ABAS-E2201] unknown type "Data"
```

**clog-constructor**

```sh
"$BIN/cardalog-8a40d44ae" check "$P/clog-constructor.clog"
```

Exit: `1`.

stdout: empty.

stderr:

```text
cardalog check: CLOG-LC2-E-PARSE: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/clog-constructor.clog:3:4-3:4: unknown directive `:- constructor`: the locked module skeleton knows module/2, use_module/1, plutus/1, export_validator/1, traversal_bound/2, predicate/1, argument/4, determinism/2, and param/1
```

**karda-scriptinfo-tag**

```sh
"$BIN/karda-8a40d44ae" check "$P/karda-scriptinfo-tag.karda"
```

Exit: `1`.

stdout: empty.

stderr:

```text
KARD-E2905 line 3, column 37-line 3, column 48: the script info is a checked value, not data: it cannot be passed as a call argument — read its views first (KRD-06)
```

**karda-branch**

```sh
"$BIN/karda-8a40d44ae" check "$P/karda-branch.karda"
```

Exit: `1`.

stdout: empty.

stderr:

```text
KARD-E2905 line 3, column 3-line 3, column 5: unknown function `if`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)
```

**karda-inputs**

```sh
"$BIN/karda-8a40d44ae" check "$P/karda-inputs.karda"
```

Exit: `1`.

stdout: empty.

stderr:

```text
KARD-E2902 line 3, column 31-line 3, column 44: unknown TxInfo view `ctx[`tx;`inputs]`: the declared TxInfo views are TxInfo.signatories, TxInfo.validity.from, TxInfo.validity.to, TxInfo.mint.asset, TxInfo.mint.count_at, TxInfo.mint.count; unknown keys fail checking and there is no fallback to a global name (KRD-06)
```

**karda-sha256**

```sh
"$BIN/karda-8a40d44ae" check "$P/karda-sha256.karda"
```

Exit: `1`.

stdout: empty.

stderr:

```text
KARD-E2905 line 3, column 3-line 3, column 9: unknown function `sha256`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)
```

**karda-sort**

```sh
"$BIN/karda-8a40d44ae" check "$P/karda-sort.karda"
```

Exit: `1`.

stdout: empty.

stderr:

```text
KARD-E2905 line 3, column 3-line 3, column 7: unknown function `sort`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)
```

**karda-bytes**

```sh
"$BIN/karda-8a40d44ae" check "$P/karda-bytes.karda"
```

Exit: `1`.

stdout: empty.

stderr:

```text
KARD-E2905 line 3, column 3-line 3, column 8: unknown function `bytes`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)
```

**karda-tail**

```sh
"$BIN/karda-8a40d44ae" check "$P/karda-tail.karda"
```

Exit: `1`.

stdout: empty.

stderr:

```text
KARD-E2905 line 3, column 3-line 3, column 7: unknown function `tail`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)
```

**karda-validity**

```sh
"$BIN/karda-8a40d44ae" check "$P/karda-validity.karda"
```

Exit: `0`.

stdout:

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/karda-validity.karda
```

stderr:

```text
CPS optimizations: 12 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 112 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 287 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 112 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 287 (consider optimizing)
```

**karda-first-count**

```sh
"$BIN/karda-8a40d44ae" check "$P/karda-first-count.karda"
```

Exit: `0`.

stdout:

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/karda-first-count.karda
```

stderr:

```text
CPS optimizations: 5 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 49 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 55 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 49 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 55 (consider optimizing)
```

**pascard-field-ByteArray**

```sh
"$BIN/pascard-8a40d44ae" parse "$P/pascard-field-ByteArray.pascard"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/pascard-field-ByteArray.pascard:5:3: error: [PASC-P5-E005] record field "headId" must have type PaymentKeyHash, Integer, PosixTime, or Lovelace
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/pascard-field-ByteArray.pascard:7:3: error: [PASC-P5-E005] record field "commits" must have type PaymentKeyHash, Integer, PosixTime, or Lovelace
```

**pascard-field-List**

```sh
"$BIN/pascard-8a40d44ae" parse "$P/pascard-field-List.pascard"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/pascard-field-List.pascard:5:11: error: [PASC-P5-E010] expected a type name
```

**pascard-fences**

```sh
"$BIN/pascard-8a40d44ae" compile "$P/pascard-fences.pascard" -o "$P/pascard-fences.uplc"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/pascard-fences.pascard:9:3: error: [PASC-P5-E025] a legacy predicate leg cannot compose with validity upper fences on this route: the fences lower as one pascard-side residual, so a program carries validity upper fences only (composition needs the backend fragment seam — the W1-recorded lane-ACL finding, S-C scope)
```

**pascard-loop**

```sh
"$BIN/pascard-8a40d44ae" parse "$P/pascard-loop.pascard"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/pascard-loop.pascard:8:3: error: [PASC-P5-E012] wrong canonical v2 statement shape
```

**pascard-sha**

```sh
"$BIN/pascard-8a40d44ae" parse "$P/pascard-sha.pascard"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/pascard-sha.pascard:8:22: error: [PASC-P5-E010] unknown canonical Context requirement
```

**pascard-datum-projection**

```sh
"$BIN/pascard-8a40d44ae" parse "$P/pascard-datum-projection.pascard"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/pascard-datum-projection.pascard:5:51: error: [PASC-P5-E010] only Datum.<field> references are supported here
```

#### Capture: followup-probes.json

**clog-raw-head-fixed**

```sh
"$BIN/cardalog-8a40d44ae" check "$P/clog-raw-head-fixed.clog"
```

Exit: `0`.

stdout:

```text
{"schema":"cardalog.locked.manifest.v1","route":"locked-surface","input_file":"/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/clog-raw-head-fixed.clog","source_bytes":223,"source_fingerprint":"1452b4c5b66cb1fdfbbba07db9d7629f","library_fingerprint":"f4eab64a088dcd024d7be489f77eddaf","language_id":"cardalog","module":{"name":"independent_probe","exports":["deposit/1"]},"imports":["cardano_plutus_v3"],"plutus":"v3","entry":"deposit/1","traversal_bounds":[],"declared_relations":[],"declared_params":[],"aggregates":[],"clauses":1,"entry_clauses":1,"lowering":"general lowering (EP-F1 M2): check accepts; compile lowers the module"}
```

stderr: empty.

**clog-raw-commits-fixed**

```sh
"$BIN/cardalog-8a40d44ae" check "$P/clog-raw-commits-fixed.clog"
```

Exit: `1`.

stdout: empty.

stderr:

```text
cardalog check: CLOG-E3008: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/clog-raw-commits-fixed.clog:7:5-7:36: unknown relation `datum_field_data/3`: not an imported `cardano_plutus_v3` relation, not declared with `:- predicate/1`, not a declared deployment fact (`:- param/1`), and not defined by a clause in this module
```

**clog-sha-fixed**

```sh
"$BIN/cardalog-8a40d44ae" check "$P/clog-sha-fixed.clog"
```

Exit: `1`.

stdout: empty.

stderr:

```text
cardalog check: CLOG-E3008: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/clog-sha-fixed.clog:7:5-7:20: unknown relation `sha256/2`: not an imported `cardano_plutus_v3` relation, not declared with `:- predicate/1`, not a declared deployment fact (`:- param/1`), and not defined by a clause in this module
```

**clog-sort-fixed**

```sh
"$BIN/cardalog-8a40d44ae" check "$P/clog-sort-fixed.clog"
```

Exit: `1`.

stdout: empty.

stderr:

```text
cardalog check: CLOG-E3008: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/clog-sort-fixed.clog:7:5-7:20: unknown relation `sort/2`: not an imported `cardano_plutus_v3` relation, not declared with `:- predicate/1`, not a declared deployment fact (`:- param/1`), and not defined by a clause in this module
```

**clog-own-hash-fixed**

```sh
"$BIN/cardalog-8a40d44ae" check "$P/clog-own-hash-fixed.clog"
```

Exit: `0`.

stdout:

```text
{"schema":"cardalog.locked.manifest.v1","route":"locked-surface","input_file":"/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/clog-own-hash-fixed.clog","source_bytes":212,"source_fingerprint":"ed8b9e6475114a53c72fa8a9a6afc30e","library_fingerprint":"f4eab64a088dcd024d7be489f77eddaf","language_id":"cardalog","module":{"name":"independent_probe","exports":["deposit/1"]},"imports":["cardano_plutus_v3"],"plutus":"v3","entry":"deposit/1","traversal_bounds":[],"declared_relations":[],"declared_params":[],"aggregates":[],"clauses":1,"entry_clauses":1,"lowering":"general lowering (EP-F1 M2): check accepts; compile lowers the module"}
```

stderr: empty.

**clog-module-compile**

```sh
"$BIN/cardalog-8a40d44ae" compile "$P/clog-module-compile.clog" -o "$P/clog-module-compile.uplc"
```

Exit: `1`.

stdout: empty.

stderr:

```text
cardalog compile: CLOG-E3102: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/clog-module-compile.clog:3:1-3:32: cannot compile: import `deposit_datum_v1` resolves to no file (`check` accepts it by inference, but `compile` needs its declarations)
```

**clog-raw-upper-compile**

```sh
"$BIN/cardalog-8a40d44ae" compile "$P/clog-raw-upper-compile.clog" -o "$P/clog-raw-upper-compile.uplc"
```

Exit: `0`.

stdout:

```text
stamp=[RESIDUAL-SC] ok
```

stderr:

```text
CPS optimizations: 7 substitutions
```

**clog-raw-lower-compile**

```sh
"$BIN/cardalog-8a40d44ae" compile "$P/clog-raw-lower-compile.clog" -o "$P/clog-raw-lower-compile.uplc"
```

Exit: `0`.

stdout:

```text
stamp=[RESIDUAL-SC] ok
```

stderr:

```text
CPS optimizations: 9 substitutions
```

**karda-module-fixed**

```sh
"$BIN/karda-8a40d44ae" check "$P/karda-module-fixed.karda"
```

Exit: `1`.

stdout: empty.

stderr:

```text
KARD-E2810 line 1, column 18-line 1, column 33: unknown datum module `DepositDatumV1: no DepositDatumV1.karda beside the importing file, no embedded library, and the installed module set does not declare it; datum types come from imported modules, never inline declarations (KRD-14)
```

**karda-inline-arity**

```sh
"$BIN/karda-8a40d44ae" check "$P/karda-inline-arity.karda"
```

Exit: `1`.

stdout: empty.

stderr:

```text
KARD-E2801 line 2, column 35-line 2, column 36: expected `]` closing the PlutusV3.constrType application
```

**pascard-upper**

```sh
"$BIN/pascard-8a40d44ae" compile "$P/pascard-upper.pascard" -o "$P/pascard-upper.uplc"
```

Exit: `0`.

stdout:

```text
stamp=[RESIDUAL-SC] ok
```

stderr:

```text
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: cfl_128_3395
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: ct_42_3352
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 81 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 95 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 79 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 93 (consider optimizing)
```

**pascard-lower**

```sh
"$BIN/pascard-8a40d44ae" compile "$P/pascard-lower.pascard" -o "$P/pascard-lower.uplc"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/pascard-lower.pascard:8:3: error: [PASC-P5-E022] unsupported teaching lowering: this checked require combination has no correct residual lowerer
```

**pascard-locked-Data**

```sh
"$BIN/pascard-8a40d44ae" compile "$P/pascard-locked-Data.pascard" -o "$P/pascard-locked-Data.uplc"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/pascard-locked-Data.pascard:1:1: error: [PASC-EP-E008] the datum record holds values the legs cannot read
```

**pascard-locked-list-of-Data**

```sh
"$BIN/pascard-8a40d44ae" compile "$P/pascard-locked-list-of-Data.pascard" -o "$P/pascard-locked-list-of-Data.uplc"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/pascard-locked-list-of-Data.pascard:1:1: error: [PASC-EP-E008] the datum record holds values the legs cannot read
```

#### Capture: datum-fence-probes.json

**cabol-raw-upper-final**

```sh
"$BIN/cabol-8a40d44ae" compile "$P/cabol-raw-upper-final.cabol" -o "$P/cabol-raw-upper-final.uplc"
```

Exit: `0`.

stdout: empty.

stderr:

```text
CPS optimizations: 55 substitutions
Wrote /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/cabol-raw-upper-final.uplc
```

**cabol-raw-lower-final**

```sh
"$BIN/cabol-8a40d44ae" compile "$P/cabol-raw-lower-final.cabol" -o "$P/cabol-raw-lower-final.uplc"
```

Exit: `0`.

stdout: empty.

stderr:

```text
CPS optimizations: 55 substitutions
Wrote /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/cabol-raw-lower-final.uplc
```

**abas-inline-list-upper**

```sh
"$BIN/adabasic-8a40d44ae" compile "$P/abas-inline-list-upper.abas" -o "$P/abas-inline-list-upper.uplc"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/abas-inline-list-upper.abas:15:2: error: [ABAS-LOWER] [ABAS-VE-CORE] unsupported datum field type for "commits" under the validity-end fences (expected byte-typed or integer-typed fields)
```

**abas-inline-list-upper-check**

```sh
"$BIN/adabasic-8a40d44ae" check "$P/abas-inline-list-upper.abas"
```

Exit: `0`.

stdout:

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/abas-inline-list-upper.abas
```

stderr: empty.

**abas-inline-list-head**

```sh
"$BIN/adabasic-8a40d44ae" compile "$P/abas-inline-list-head.abas" -o "$P/abas-inline-list-head.uplc"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/abas-inline-list-head.abas:15:2: error: [ABAS-LOWER] [ABAS-VA-CORE] unsupported datum field type for "commits" under the lane V-A value predicates (expected byte-typed or integer-typed fields)
```

#### Capture: reported-defect-probes.json

**unknown-call-parse**

```sh
"$BIN/cabol-8a40d44ae" parse "$P/cabol-unknown-review-call.cabol"
```

Exit: `0`.

stdout:

```text
Successfully parsed: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/cabol-unknown-review-call.cabol
Contract: CU-125-HYDRA-ON-CHAIN-SCRIPTS
Author: RC-CC0125-CABOL
```

stderr: empty.

**unknown-call-cps**

```sh
"$BIN/cabol-8a40d44ae" cps "$P/cabol-unknown-review-call.cabol"
```

Exit: `2`.

stdout: empty.

stderr:

```text
Fatal error: exception Cabol_cps.Transform_error.Error(_)
```

**bare-select-parse**

```sh
"$BIN/adabasic-8a40d44ae" parse "$P/abas-bare-redeemer.abas"
```

Exit: `0`.

stdout:

```text
contract: IndependentProbe
target: PlutusV3
validators: 1
validator 1: Deposit (purpose: SPENDING, body items: 1)
```

stderr: empty.

**bare-select-check**

```sh
"$BIN/adabasic-8a40d44ae" check "$P/abas-bare-redeemer.abas"
```

Exit: `1`.

stdout: empty.

stderr:

```text
fail: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/abas-bare-redeemer.abas
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/abas-bare-redeemer.abas:6:17: error: [ABAS-E2204] /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/abas-bare-redeemer.abas:6:17: [ABAS-E2204] undefined name "REDEEMER"
```

#### Capture: karda-register-probes.json

**karda-on-case**

```sh
"$BIN/karda-8a40d44ae" check "$P/karda-sanctioned-on-case.karda"
```

Exit: `0`.

stdout:

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/karda-sanctioned-on-case.karda
```

stderr:

```text
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: a4g_x6bx61x72x64x61x2dx63x6fx6ex73x74x72x2dx63x61x73x65_x72x65x64x65x65x6dx65x72x2dx70x72x6fx6ax65x63x74x69x6fx6e_x73x69x67x6ex61x74x6fx72x69x65x73_0_27558
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: a4g_x6bx61x72x64x61x2dx63x6fx6ex73x74x72x2dx63x61x73x65_x72x65x64x65x65x6dx65x72x2dx70x72x6fx6ax65x63x74x69x6fx6e_x76x61x6cx69x64x5fx72x61x6ex67x65_0_27556
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: a4g_x6bx61x72x64x61x2dx63x6fx6ex73x74x72x2dx63x61x73x65_x72x65x64x65x65x6dx65x72x2dx70x72x6fx6ax65x63x74x69x6fx6e_x6fx75x74x70x75x74x73_0_27550
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 180 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 271 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: a4g_x6bx61x72x64x61x2dx63x6fx6ex73x74x72x2dx63x61x73x65_x72x65x64x65x65x6dx65x72x2dx70x72x6fx6ax65x63x74x69x6fx6e_x73x69x67x6ex61x74x6fx72x69x65x73_0_27558
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: a4g_x6bx61x72x64x61x2dx63x6fx6ex73x74x72x2dx63x61x73x65_x72x65x64x65x65x6dx65x72x2dx70x72x6fx6ax65x63x74x69x6fx6e_x76x61x6cx69x64x5fx72x61x6ex67x65_0_27556
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: a4g_x6bx61x72x64x61x2dx63x6fx6ex73x74x72x2dx63x61x73x65_x72x65x64x65x65x6dx65x72x2dx70x72x6fx6ax65x63x74x69x6fx6e_x6fx75x74x70x75x74x73_0_27550
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 180 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 271 (consider optimizing)
```

**karda-on-case**

```sh
"$BIN/karda-8a40d44ae" compile "$P/karda-sanctioned-on-case.karda" -o "$P/karda-on-case.uplc"
```

Exit: `0`.

stdout:

```text
stamp=[RESIDUAL-SC] ok
```

stderr:

```text
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: a4g_x6bx61x72x64x61x2dx63x6fx6ex73x74x72x2dx63x61x73x65_x72x65x64x65x65x6dx65x72x2dx70x72x6fx6ax65x63x74x69x6fx6e_x73x69x67x6ex61x74x6fx72x69x65x73_0_27558
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: a4g_x6bx61x72x64x61x2dx63x6fx6ex73x74x72x2dx63x61x73x65_x72x65x64x65x65x6dx65x72x2dx70x72x6fx6ax65x63x74x69x6fx6e_x76x61x6cx69x64x5fx72x61x6ex67x65_0_27556
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: a4g_x6bx61x72x64x61x2dx63x6fx6ex73x74x72x2dx63x61x73x65_x72x65x64x65x65x6dx65x72x2dx70x72x6fx6ax65x63x74x69x6fx6e_x6fx75x74x70x75x74x73_0_27550
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 180 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 271 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: a4g_x6bx61x72x64x61x2dx63x6fx6ex73x74x72x2dx63x61x73x65_x72x65x64x65x65x6dx65x72x2dx70x72x6fx6ax65x63x74x69x6fx6e_x73x69x67x6ex61x74x6fx72x69x65x73_0_27558
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: a4g_x6bx61x72x64x61x2dx63x6fx6ex73x74x72x2dx63x61x73x65_x72x65x64x65x65x6dx65x72x2dx70x72x6fx6ax65x63x74x69x6fx6e_x76x61x6cx69x64x5fx72x61x6ex67x65_0_27556
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: a4g_x6bx61x72x64x61x2dx63x6fx6ex73x74x72x2dx63x61x73x65_x72x65x64x65x65x6dx65x72x2dx70x72x6fx6ax65x63x74x69x6fx6e_x6fx75x74x70x75x74x73_0_27550
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 180 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 271 (consider optimizing)
```

#### Capture: author-recheck-probes.json

**recheck-abas-missing-loop.abas-parse**

```sh
"$BIN/adabasic-8a40d44ae" parse "$P/recheck-abas-missing-loop.abas"
```

Exit: `0`.

stdout:

```text
contract: ProbeLoop
target: PlutusV3
validators: 1
validator 1: V (purpose: SPENDING, body items: 1)
```

stderr: empty.

**recheck-abas-missing-loop.abas-check**

```sh
"$BIN/adabasic-8a40d44ae" check "$P/recheck-abas-missing-loop.abas"
```

Exit: `1`.

stdout: empty.

stderr:

```text
fail: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-abas-missing-loop.abas
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-abas-missing-loop.abas:6:5: error: [ABAS-A4G-UNSUPPORTED-BODY] /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-abas-missing-loop.abas:6:5: [ABAS-A4G-UNSUPPORTED-BODY] live output loop body shape changed during checking
```

**recheck-abas-sum-loop.abas-check**

```sh
"$BIN/adabasic-8a40d44ae" check "$P/recheck-abas-sum-loop.abas"
```

Exit: `0`.

stdout:

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-abas-sum-loop.abas
```

stderr: empty.

**recheck-abas-sha-bytes.abas-check**

```sh
"$BIN/adabasic-8a40d44ae" check "$P/recheck-abas-sha-bytes.abas"
```

Exit: `0`.

stdout:

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-abas-sha-bytes.abas
```

stderr: empty.

**recheck-abas-missing-sha.abas-check**

```sh
"$BIN/adabasic-8a40d44ae" check "$P/recheck-abas-missing-sha.abas"
```

Exit: `1`.

stdout: empty.

stderr:

```text
fail: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-abas-missing-sha.abas
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-abas-missing-sha.abas:6:25: error: [ABAS-E2250] /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-abas-missing-sha.abas:6:25: [ABAS-E2250] SHA2_256_EQ preimage must be ByteString
```

**recheck-abas-missing-sort.abas-parse**

```sh
"$BIN/adabasic-8a40d44ae" parse "$P/recheck-abas-missing-sort.abas"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-abas-missing-sort.abas:6:5: [ABAS-E2101] malformed assignment
```

**recheck-abas-missing-sort.abas-check**

```sh
"$BIN/adabasic-8a40d44ae" check "$P/recheck-abas-missing-sort.abas"
```

Exit: `1`.

stdout: empty.

stderr:

```text
fail: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-abas-missing-sort.abas
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-abas-missing-sort.abas:6:5: error: [ABAS-E2101] /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-abas-missing-sort.abas:6:5: [ABAS-E2101] malformed assignment
```

**recheck-abas-missing-serialise.abas-check**

```sh
"$BIN/adabasic-8a40d44ae" check "$P/recheck-abas-missing-serialise.abas"
```

Exit: `1`.

stdout: empty.

stderr:

```text
fail: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-abas-missing-serialise.abas
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-abas-missing-serialise.abas:6:13: error: [ABAS-E2226] /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-abas-missing-serialise.abas:6:13: [ABAS-E2226] unknown function "SERIALISE_DATA"
```

**recheck-pascard-upper-nofail.pascard-parse**

```sh
"$BIN/pascard-8a40d44ae" parse "$P/recheck-pascard-upper-nofail.pascard"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-pascard-upper-nofail.pascard:10:3: error: [PASC-P5-E019] wrong statement shape for Claim case arm
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-pascard-upper-nofail.pascard:13:3: error: [PASC-P5-E019] wrong statement shape for Recover case arm
```

**recheck-karda-vesting-zero.karda-check**

```sh
"$BIN/karda-8a40d44ae" check "$P/recheck-karda-vesting-zero.karda"
```

Exit: `0`.

stdout:

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/recheck-karda-vesting-zero.karda
```

stderr:

```text
CPS optimizations: 6 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 71 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 82 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 71 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 82 (consider optimizing)
```

#### Capture: pascard-locked-parse.json

**pascard-locked-Data.pascard-parse**

```sh
"$BIN/pascard-8a40d44ae" parse "$P/pascard-locked-Data.pascard"
```

Exit: `0`.

stdout:

```text
name: DepositProbe
params: [ctx]
body: [require-cardano; accept]
```

stderr: empty.

**pascard-locked-list-of-Data.pascard-parse**

```sh
"$BIN/pascard-8a40d44ae" parse "$P/pascard-locked-list-of-Data.pascard"
```

Exit: `0`.

stdout:

```text
name: DepositProbe
params: [ctx]
body: [require-cardano; accept]
```

stderr: empty.

**pascard-lower.pascard-parse**

```sh
"$BIN/pascard-8a40d44ae" parse "$P/pascard-lower.pascard"
```

Exit: `0`.

stdout:

```text
name: IndependentProbe
params: [Context]
body: [require; accept]
```

stderr: empty.

#### Capture: value-probes.json

**cabol-claim-closed-deadline**

```sh
pluc --timeout 10 "$P/unit.cabol.uplc" "$(cat "$P/pascard-claim-no-signer.arg")"
```

Exit: `1`.

stdout: empty.

stderr:

```text
Type mismatch: Expected data constant
```

**cabol-raw-upper-open-plus-one**

```sh
pluc --timeout 10 "$P/cabol-raw-upper-final.uplc" "$(cat "$P/cabol-raw-upper-open-plus-one.arg")"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/cabol-raw-upper-final.uplc:130:69: Evaluation error: Encountered error term
```

**cabol-raw-lower-open-at-deadline**

```sh
pluc --timeout 10 "$P/cabol-raw-lower-final.uplc" "$(cat "$P/cabol-raw-lower-open-at-deadline.arg")"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/cabol-raw-lower-final.uplc:131:69: Evaluation error: Encountered error term
```

**cabol-exact-wrapper-one**

```sh
pluc --timeout 10 "$P/cabol-wrapper-exact.uplc" "$(cat "$P/cabol-exact-wrapper-one.arg")"
```

Exit: `0`.

stdout:

```text
(program 1.1.0 (con unit ()))
```

stderr:

```text
({cpu: 17014940 | mem: 58612})
```

**cabol-exact-wrapper-two**

```sh
pluc --timeout 10 "$P/cabol-wrapper-exact.uplc" "$(cat "$P/cabol-exact-wrapper-two.arg")"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/cabol-wrapper-exact.uplc:105:69: Evaluation error: Encountered error term
```

**pascard-claim-zero-signer**

```sh
pluc --timeout 10 "$P/unit.pascard.uplc" "$(cat "$P/pascard-claim-zero-signer.arg")"
```

Exit: `0`.

stdout:

```text
(program 1.1.0 (con unit ()))
```

stderr:

```text
({cpu: 21200820 | mem: 80315})
```

**pascard-claim-no-signer**

```sh
pluc --timeout 10 "$P/unit.pascard.uplc" "$(cat "$P/pascard-claim-no-signer.arg")"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/unit.pascard.uplc:111:416: Evaluation error: Encountered error term
```

**pascard-recover-source-payload-zero-signer**

```sh
pluc --timeout 10 "$P/unit.pascard.uplc" "$(cat "$P/pascard-recover-source-payload-zero-signer.arg")"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/unit.pascard.uplc:270:171: Evaluation error: Encountered error term
```

**pascard-recover-nullary-zero-signer**

```sh
pluc --timeout 10 "$P/unit.pascard.uplc" "$(cat "$P/pascard-recover-nullary-zero-signer.arg")"
```

Exit: `0`.

stdout:

```text
(program 1.1.0 (con unit ()))
```

stderr:

```text
({cpu: 21585202 | mem: 81917})
```

**clog-raw-upper-at-deadline**

```sh
pluc --timeout 10 "$P/clog-raw-upper-compile.uplc" "$(cat "$P/pascard-claim-no-signer.arg")"
```

Exit: `0`.

stdout:

```text
(program 1.1.0 (con unit ()))
```

stderr:

```text
({cpu: 32647741 | mem: 122360})
```

**clog-raw-upper-after-deadline**

```sh
pluc --timeout 10 "$P/clog-raw-upper-compile.uplc" "$(cat "$P/clog-raw-upper-after-deadline.arg")"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/clog-raw-upper-compile.uplc:290:68: Evaluation error: Encountered error term
```

**clog-raw-lower-at-deadline**

```sh
pluc --timeout 10 "$P/clog-raw-lower-compile.uplc" "$(cat "$P/clog-raw-lower-at-deadline.arg")"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/clog-raw-lower-compile.uplc:312:68: Evaluation error: Encountered error term
```

**clog-raw-lower-after-deadline**

```sh
pluc --timeout 10 "$P/clog-raw-lower-compile.uplc" "$(cat "$P/clog-raw-lower-after-deadline.arg")"
```

Exit: `0`.

stdout:

```text
(program 1.1.0 (con unit ()))
```

stderr:

```text
({cpu: 35767119 | mem: 133986})
```

#### Capture: cabol-phase-probes.json

**cabol-prefix-fence**

```sh
"$BIN/cabol-8a40d44ae" compile "$P/cabol-prefix-fence.cabol" -o "$P/cabol-prefix-fence.uplc"
```

Exit: `0`.

stdout: empty.

stderr:

```text
CPS optimizations: 40 substitutions
Wrote /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/cabol-prefix-fence.uplc
```

**cabol-prefix-fence**

```sh
pluc --timeout 10 "$P/cabol-prefix-fence.uplc" "$(cat "$P/pascard-claim-no-signer.arg")"
```

Exit: `0`.

stdout:

```text
(program 1.1.0 (con unit ()))
```

stderr:

```text
({cpu: 19998061 | mem: 73750})
```

**cabol-prefix-count**

```sh
"$BIN/cabol-8a40d44ae" compile "$P/cabol-prefix-count.cabol" -o "$P/cabol-prefix-count.uplc"
```

Exit: `0`.

stdout: empty.

stderr:

```text
CPS optimizations: 42 substitutions
Wrote /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/cabol-prefix-count.uplc
```

**cabol-prefix-count**

```sh
pluc --timeout 10 "$P/cabol-prefix-count.uplc" "$(cat "$P/pascard-claim-no-signer.arg")"
```

Exit: `0`.

stdout:

```text
(program 1.1.0 (con unit ()))
```

stderr:

```text
({cpu: 16951966 | mem: 65147})
```

**cabol-prefix-asset**

```sh
"$BIN/cabol-8a40d44ae" compile "$P/cabol-prefix-asset.cabol" -o "$P/cabol-prefix-asset.uplc"
```

Exit: `0`.

stdout: empty.

stderr:

```text
CPS optimizations: 45 substitutions
Wrote /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/cabol-prefix-asset.uplc
```

**cabol-prefix-asset**

```sh
pluc --timeout 10 "$P/cabol-prefix-asset.uplc" "$(cat "$P/pascard-claim-no-signer.arg")"
```

Exit: `1`.

stdout: empty.

stderr:

```text
Type mismatch: Expected data constant
```

**cabol-prefix-input-head**

```sh
"$BIN/cabol-8a40d44ae" compile "$P/cabol-prefix-input-head.cabol" -o "$P/cabol-prefix-input-head.uplc"
```

Exit: `0`.

stdout: empty.

stderr:

```text
CPS optimizations: 42 substitutions
Wrote /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/cabol-prefix-input-head.uplc
```

**cabol-prefix-input-head**

```sh
pluc --timeout 10 "$P/cabol-prefix-input-head.uplc" "$(cat "$P/pascard-claim-no-signer.arg")"
```

Exit: `0`.

stdout:

```text
(program 1.1.0 (con unit ()))
```

stderr:

```text
({cpu: 14803658 | mem: 54708})
```

#### Capture: cabol-token-probes.json

**cabol-token-literal-compile**

```sh
"$BIN/cabol-8a40d44ae" compile "$P/cabol-token-literal.cabol" -o "$P/cabol-token-literal.uplc"
```

Exit: `0`.

stdout: empty.

stderr:

```text
CPS optimizations: 177 substitutions
Wrote /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/cabol-token-literal.uplc
```

**cabol-claim-closed-deadline-literal**

```sh
pluc --timeout 10 "$P/cabol-token-literal.uplc" "$(cat "$P/pascard-claim-no-signer.arg")"
```

Exit: `0`.

stdout:

```text
(program 1.1.0 (con unit ()))
```

stderr:

```text
({cpu: 61625467 | mem: 228888})
```

**cabol-claim-extra-wrapper-literal**

```sh
pluc --timeout 10 "$P/cabol-token-literal.uplc" "$(cat "$P/cabol-claim-extra-wrapper.arg")"
```

Exit: `0`.

stdout:

```text
(program 1.1.0 (con unit ()))
```

stderr:

```text
({cpu: 61625467 | mem: 228888})
```

**cabol-claim-open-upper-deadline-plus-one-literal**

```sh
pluc --timeout 10 "$P/cabol-token-literal.uplc" "$(cat "$P/cabol-raw-upper-open-plus-one.arg")"
```

Exit: `0`.

stdout:

```text
(program 1.1.0 (con unit ()))
```

stderr:

```text
({cpu: 61838675 | mem: 229590})
```

#### Capture: clog-source-fence-helpers.json

**clog-source-raw-upper-helper**

```sh
"$BIN/cardalog-8a40d44ae" compile "$P/clog-source-raw-upper-helper.clog" -o "$P/clog-source-raw-upper-helper.uplc"
```

Exit: `0`.

stdout:

```text
stamp=[RESIDUAL-SC] ok
```

stderr:

```text
CPS optimizations: 5 substitutions
```

**clog-source-raw-upper-helper-cabol-claim-closed-deadline.arg**

```sh
pluc --timeout 10 "$P/clog-source-raw-upper-helper.uplc" "$(cat "$P/pascard-claim-no-signer.arg")"
```

Exit: `0`.

stdout:

```text
(program 1.1.0 (con unit ()))
```

stderr:

```text
({cpu: 24030613 | mem: 90316})
```

**clog-source-raw-upper-helper-cabol-claim-open-upper-deadline-plus-one.arg**

```sh
pluc --timeout 10 "$P/clog-source-raw-upper-helper.uplc" "$(cat "$P/cabol-raw-upper-open-plus-one.arg")"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/clog-source-raw-upper-helper.uplc:214:68: Evaluation error: Encountered error term
```

**clog-source-raw-lower-helper**

```sh
"$BIN/cardalog-8a40d44ae" compile "$P/clog-source-raw-lower-helper.clog" -o "$P/clog-source-raw-lower-helper.uplc"
```

Exit: `0`.

stdout:

```text
stamp=[RESIDUAL-SC] ok
```

stderr:

```text
CPS optimizations: 5 substitutions
```

**clog-source-raw-lower-helper-clog-raw-lower-after-deadline.arg**

```sh
pluc --timeout 10 "$P/clog-source-raw-lower-helper.uplc" "$(cat "$P/clog-raw-lower-after-deadline.arg")"
```

Exit: `0`.

stdout:

```text
(program 1.1.0 (con unit ()))
```

stderr:

```text
({cpu: 24032066 | mem: 90316})
```

**clog-source-raw-lower-helper-cabol-raw-lower-open-at-deadline.arg**

```sh
pluc --timeout 10 "$P/clog-source-raw-lower-helper.uplc" "$(cat "$P/cabol-raw-lower-open-at-deadline.arg")"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/clog-source-raw-lower-helper.uplc:214:68: Evaluation error: Encountered error term
```

#### Capture: cabol-redeemer-arity.json

**cabol-claim-extra-deposit-payload**

```sh
pluc --timeout 10 "$P/cabol-token-literal.uplc" "$(cat "$P/cabol-claim-extra-deposit-payload.arg")"
```

Exit: `0`.

stdout:

```text
(program 1.1.0 (con unit ()))
```

stderr:

```text
({cpu: 61625467 | mem: 228888})
```

#### Capture: cabol-nullary-probes.json

**cabol-nullary-exact**

```sh
"$BIN/cabol-8a40d44ae" compile "$P/cabol-nullary-exact.cabol" -o "$P/cabol-nullary-exact.uplc"
```

Exit: `0`.

stdout: empty.

stderr:

```text
CPS optimizations: 52 substitutions
Wrote /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/cabol-nullary-exact.uplc
```

#### Capture: final-controls.json

**upper-open-plus-one**

```sh
pluc --timeout 10 "$P/cabol-prefix-fence.uplc" "$(cat "$P/cabol-raw-upper-open-plus-one.arg")"
```

Exit: `0`.

stdout:

```text
(program 1.1.0 (con unit ()))
```

stderr:

```text
({cpu: 20211269 | mem: 74452})
```


#### Capture: gap-comparison.json and pascard-late-zero.json

**Current recorded-gap comparison**

```sh
"$BIN/cardalog-8a40d44ae" check /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.clog
```

Exit: `1`.

stdout: empty.

stderr:

```text
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.clog:503:10-503:10: invalid character `<`: expected the `<=` comparison operator
```

**PasCard source-invalid upper fence with zero signer**

```sh
pluc --timeout 10 "$P/unit.pascard.uplc" "$(cat "$P/pascard-claim-late-zero-signer.arg")"
```

Exit: `0`.

stdout:

```text
(program 1.1.0 (con unit ()))
```

stderr:

```text
({cpu: 21200820 | mem: 80315})
```

#### Capture: pascard-reject-probes.json and pascard-canonical-reject.json

**pascard-locked-reject-parse**

```sh
"$BIN/pascard-8a40d44ae" parse "$P/pascard-locked-reject.pascard"
```

Exit: `0`.

stdout:

```text
name: RejectProbe
params: [ctx]
body: [reject]
```

stderr: empty.

**pascard-locked-reject-check**

```sh
"$BIN/pascard-8a40d44ae" check "$P/pascard-locked-reject.pascard"
```

Exit: `0`.

stdout:

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/pascard-locked-reject.pascard
```

stderr: empty.

**pascard-locked-reject-compile**

```sh
"$BIN/pascard-8a40d44ae" compile "$P/pascard-locked-reject.pascard" -o "$P/pascard-locked-reject.uplc"
```

Exit: `0`.

stdout:

```text
stamp=[RESIDUAL-SC] ok
```

stderr:

```text
CPS optimizations: 1 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2594
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2593
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2592
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2591
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2590
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2589
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2577
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2576
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2575
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2574
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2573
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2572
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2554
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2553
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2552
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2551
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2550
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: choose_data_case_2549
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 68 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 97 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2594
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2593
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2592
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2591
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2590
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2589
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2577
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2576
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2575
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2574
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2573
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2572
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2554
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2553
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2552
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2551
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2550
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: choose_data_case_2549
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 68 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 97 (consider optimizing)
```

**pascard-locked-reject-zero-signer**

```sh
pluc --timeout 10 "$P/pascard-locked-reject.uplc" "$(cat "$P/pascard-claim-zero-signer.arg")"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/pascard-locked-reject.uplc:69:252: Evaluation error: Encountered error term
```

**pascard-canonical-reject**

```sh
"$BIN/pascard-8a40d44ae" parse "$P/pascard-canonical-reject.pascard"
```

Exit: `1`.

stdout: empty.

stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/pascard-canonical-reject.pascard:5:3: error: [PASC-P5-E012] wrong canonical v2 statement shape
```

## Ruling on the four reject-all artifacts and ledger state

The author's blanket rule at `U/VERIFICATION.md:5` is too broad: route exit 0 establishes the mechanical parse state. A reviewed, sanctioned **posture** can have corpus state accepted without implementing the source accept set; an unsanctioned workaround cannot (COMMON-LAWS.md:19–35). Conversely recorded-gap means the artifact stays **refused**, with an exact form in its note; it is not an arbitrary label to put on these unchanged exit-0 files.

Compared three accepted units, using the actual coverage rows:

| Accepted unit | Concrete comparison |
|---|---|
| CU-017-cardano-foundation-template-escrow-aiken | All five rows accepted. AdaBasic :37–66 is a per-redeemer REJECT ladder (:48,57,63,65); Karda :30–72 uses a typed spending combinator and 0b (:57); CardaLog :52–64 keeps the unsupported deposit tag with no selecting clause. This is direct precedent for an honest accepted posture, not a full translation claim. |
| CU-025-cardano-foundation-template-payment-spli | All five rows accepted. AdaBasic :45–54 rejects (:52); Karda :49–81 has a typed spending combinator and 0b (:66); CardaLog :79–96 has an exported no-solution posture. Headers retain the same twelve provenance keys. PasCard :61–67 uses a disclosed bare-accept deviation, **not a fabricated rejection signer**. |
| CU-133-plutus-cardano-samples | All five rows accepted. AdaBasic :65–81 rejects (:79), Karda :83–102 uses typed spending +0b (:91), CardaLog :90–100 exports an entry with no clauses. LIMITATIONS:35,46,60 disclose strictly stronger/reject-all posture. PasCard :49–57 is a disclosed bare-accept gap; its discussion at LIMITATIONS:77–86 does not sanction calling a zero-signature guard reject-all. |

Recorded-gap comparison: **CU-181-marlowe-example/CardaLog**, coverage row state recorded-gap, parse_exit 1, note names **strict-upper From < t** and the queued strict-before/routing decision. The first executable strict `<` is at artifact :503. My supplied-binary recheck exits 1 with `CLOG-LC2-E-PARSE ... :503:10-503:10: invalid character `<`: expected the `<=` comparison operator`. The coverage row's historical diagnostic position :304 is stale; its named blocking form and refusal posture match the current file. Its LIMITATIONS:76 says all legs are fail-closed, yet the **route refusal** is what distinguishes its state from accepted no-clause units. The same unit's AdaBasic/Karda rows are accepted reject-all postures. This directly disproves a general “accepts nothing ⇒ recorded-gap” rule. Coverage currently has 717 accepted and 53 recorded-gap rows; that is a census of recorded states, not a fresh qualification of their artifacts.

Per-language ruling:

| Language | State ruling | Device / reason |
|---|---|---|
| AdaBasic | **accepted with the disclosed limitations**, as a reviewed corpus posture | Literal REJECT is sanctioned by ABA-06/22, with direct CU-017 precedent. Its compile refusal must be visible; it does not force recorded-gap because the corpus lane route is parse. Do not claim deployment readiness. |
| CardaLog | **accepted with corrected limitations and the expressible guards**, after new independent acceptance; no present acceptance on this REJECT verdict | No-clause failure is sanctioned by CLG-17/21 and CU-133. Missing full hash/authorization can remain a disclosed no-solution carrier; falsely claiming the deadline cannot be read cannot. There is no reason to relabel its unchanged exit-0 bytes recorded-gap. |
| Karda | **recorded-gap for a rewrite to the sanctioned no-export/comment-only posture under the supplied corpus register** | **0b is sanctioned, not a trick.** The current `anyValidator` plus artifact-side raw `constrTag` shape is compiler-supported by the later explicit-purpose implementation, but KRD-03/04/22 still pin the corpus's checked typed-policy form and forbid hand decoding inside it. `explicit-purpose-2026-10-12/work-orders/WO-EP-KARDA.md:84–101,154–159` describes that newer raw-context interface as new/provisional; a compiler success is not an amendment of the supplied corpus register. No correctly shaped Hydra module exists for its sanctioned typed spending boundary. KRD-17/25 expressly provide no-export/comment-only gap posture; verify its actual refusal and name the missing module/views/hash forms. A future explicit register amendment could admit a reviewed raw-context reject-all artifact as accepted; this review does not silently grant it. |
| PasCard | **recorded-gap for an honest refused posture; reject the proposed accepted zero-key “reject-all” row** | The zero-key constant spelling is legal as a disclosed source-parameter placeholder (PAS-21), but its use as an impossible signer/rejection channel is a **trick**, not PAS-19(b)'s source evidence. There is no source signer. The newer locked compiler route does implement a genuine reject statement (probe below), but that capability is outside PAS-15(4)'s supplied corpus spelling set; admitting it requires explicit register authority rather than an invented signer. Whole-policy posture must be explicitly recorded under PAS-19; name the exact source datum/scan/hash form that remains refused, and record that real refusal rather than inventing another guard. A comment-only EOF error is not evidence of a missing policy form in PasCard. Do not retain parsed-clean/exit 0 and simply manufacture a refused exit in the ledger. |

For Karda and PasCard, those are disposition instructions for the **replacement posture**, not claims that the current route exits 1. Until replacement and re-review, the five-row proposal must not be applied as an accepted unit.

## Provenance and verification checks

Repository, pin, source SHA, length and license are correct:

- `S/manifest/repositories.jsonl` GH-0023 binds cardano-scaling/hydra to **CC-0125, PR-038, RS-079**. `pins.lock.json` and `fetched-repositories.jsonl` give `59737ae56946d1acb57e3c1aa536e1ff3395285d` and snapshot `repositories/cardano-scaling/hydra/59737ae56946`.
- `manifest/contract-files.jsonl` **CF-0004449** records deposit.ak, **7,691 bytes**, sha256 `40992a4543b4a30d69987dfd2be9f89274e30a4f48a9aac8dc780ab5a224e33f`; independently hashing the read-only file matches. **CF-0004450** is util.ak, 472 bytes, sha256 `88c8d3f098db3f4890f50757a95ed682ac8935cc7cbb92594e9bf1e035efab0d`. **CF-0004438** is Head.hs, 43,241 bytes, SHA matches SOURCE.md's catalogue-source value.
- `S/licenses/cardano-scaling/hydra/59737ae56946/LICENSE` is Apache License 2.0; NOTICE begins **Copyright 2021-2022 Input Output Global Ltd.** SOURCE.md:6–13 is accurate. No contrary license or fabricated upstream identity found.
- All five headers carry the twelve expected keys, correct values/order within their key block, original source hash, spending carve purpose, date, author lane and queued reviewer. Leaving reviewer queued is proper before acceptance. PasCard uses `(*` rather than PAS-02's `(**` and places explanatory prose before the keys; WORK-ORDER-TEMPLATE.md:90–112 requires the artifact to begin with the consecutive key block. Its accepted historical predecessors sometimes front-load prose, but the exact current template and PAS-02 form should govern the new file. Other four headers begin with the block. New lane ids are proposal-matched `rc-cc0125-*`; they are an RC convention, not the older `wave-<unit-slug>` convention, and should not be represented as that older convention.

The five primary reruns exactly match VERIFICATION.md:9–40 after the file's ` | ` newline flattening (including CardaLog manifest source bytes/fingerprints and every Karda warning). All exit 0. CABOL compile additionally reproduces **179 substitutions**; AdaBasic check exits 0. I found no fabricated recorded command, exit or diagnostic. Additional AdaBasic compile exit 1 (ABAS-CTX-CORE), and PasCard/CardaLog compile exit 0, are separately logged in my captures; the original five-route log does not constitute compile or runtime evidence for all five languages.

Coverage proposal hashes all match current files:

| Language | artifact_sha256 | Proposed route fields |
|---|---|---|
| adabasic | 2c6aa4c0dce833d3986cbb9d88cfb45564af99acb991d11d64c4a7120e1a1fde | parse_exit 0 / parsed-clean — matches |
| cabol | d53b6928bf2cf0f633f25df2c2362331282a3bd86545267ce3c3c653c8322531 | parse_exit 0 / parsed-clean — matches |
| cardalog | 8f73d4f53f92c36c7fb694835bed41a3f4d42ad3872ba4bfff6cfb52179e9ea2 | parse_exit 0 / parsed-clean — matches |
| karda | 509a7828a810802913b9aa86b05c71ecd6ba198d723a1d92d2f1859993b4bd98 | parse_exit 0 / parsed-clean — matches |
| pascard | 6ff43e308cedfdd7a29cb93baa4588c629b283081c726bea4033519b6a42a557 | parse_exit 0 / parsed-clean — matches |

Every proposed coverage row contains all 15 keys common to existing coverage rows; no proposed key falls outside the existing union. `note`, `revision` and `t22_normalized` already occur in existing rows. Empty review/review_date and queued reviewer are transparently pending, but the accepted notes and state must not be applied on this verdict. Note content for CABOL/CardaLog/PasCard repeats the faulty claims addressed above.

**Blocking proposal scope finding F-LEDGER-1:** the JSON also proposes `catalogue_map_cc_0125.set.disposition = selected` and `dispositions_cc_0125.set.catalogue_disposition = selected`. Current catalogue-map row 125 and dispositions row 54 are **deferred-capability-gap-kzg-layer2**, with Head.hs as the subject. The user says the whole CC-0125 remains deferred and this deposit subset gets its own disposition. Preserving old t26/t27 fields while flipping the whole catalogue disposition to selected is not preservation of that posture. Register/select the carve separately and append a cross-reference; retain the whole-row deferred disposition, source and historical KZG finding. SOURCE.md:13 correctly limits the carve, but the proposal contradicts it. Nothing in commit 0d48715d4 actually mutates these ledgers; this is rejection of a **proposal**, not a claim of committed ledger corruption.

## Reported compiler defects

All three observations reproduce; none of their repairs is a condition of this review.

1. **Unknown CALL on cabol cps:** own unknown-review-call probe exits **2**, exact stderr `Fatal error: exception Cabol_cps.Transform_error.Error(_)`. Real CLI exception-handling defect. The compile route instead returns exit 1 with the handled `CPS transformation error: Invalid CALL usage: Unknown function: unknown-review-call` diagnostic.
2. **Unknown CALL on cabol parse:** the same file exits **0**, with the normal Successfully parsed/Contract/Author output. Real parser-versus-semantic-validation behavior; an unknown CALL's refusal is deferred to CPS/compile. Whether to call that a parse-policy bug is a product decision, since syntax-only parse need not resolve functions. It absolutely cannot serve as capability evidence that the call lowers.
3. **AdaBasic register SELECT CASE REDEEMER:** the ABA-12 sample in a minimal SPENDING validator parses exit **0**, checks exit **1**, **ABAS-E2204 undefined name "REDEEMER"** at :6:17. Real register/checker mismatch. The unit's `SELECT CASE Ctx.Redeemer` checks; ABA-22's reject-all posture does not require repairing the bare spelling first. Do not change the source policy or manufacture accepts to accommodate the defect.

The CABOL asset-operand runtime failure is an additional finding about this unit, demonstrated independently; it is not silently attributed to any of those three reports.

## Required changes

This is a terminal **honesty REJECT** under the supplied rubric, not a promise that one of its ordinary REVISE rounds closes the unit. The following is the complete known change list for a corrected replacement/re-submission. No compiler repair, build, unrelated audit, or full Hydra/KZG translation is required.

1. **CABOL Claim operand:** at `.cabol:117–121`, pass the source token literal `x"4879647261486561645632"` directly instead of the failing WS-HEAD-NAME operand, or another independently demonstrated equivalent. The single-operand copy already proves a working rewrite. Preserve datum-derived head_id and quantity **exactly 1**, first input, first matching Spend redeemer, and claimed-ref equality. Verify the authentic Claim control through the emitted program; do not claim the old bytes carried the runnable path.
2. **CABOL Increment exactness:** enforce the deposit redeemer's exact source shapes as well (Claim has zero fields; Recover exactly one integer) using the same reconstruction method; add its previously absent limitation/evidence. After extracting the head Increment outer field 0, enforce equality with `Constr 0 [that field]` using the proved LIST-DATA/CONSTR-DATA/data-equals sequence, before acceptance. Preserve the source's inner **prefix of at least three** (do not wrongly tighten it to exactly three/four). Replace LIMITATIONS:50 and header :21–22 with the resolved check and its evidence.
3. **CABOL source-exact time fences:** read/check raw Finite bound payloads; Claim `u <= deadline`, Recover `l > deadline`; non-finite rejects. Do not apply closure shifts. The two raw projection probe programs compile. Add explicit raw-versus-effective-bound evidence and update LIMITATIONS:48,53 and the corresponding provenance/verification account. Preserve the source directions at equality and the open-bound counterexamples.
4. **CABOL limitations/net relation:** remove the unproved/currently false acceptance claim at LIMITATIONS:48; state the behavior of the corrected executable artifact. Record opaque commits handling, n not consumed as list.take, whole-output serialization/concatenation/hash, OutputReference ordering, commit-byte concatenation/hash equality, D05 absence, and trace/reason differences explicitly. Keep the Recover reject posture if the complete source computation is not implemented, but distinguish **unimplemented computation and proven refused spellings** from the categorical claim that no sanctioned algorithm can express a sorted hash. Do not infer missing output access from unknown nth-output-data when TX-OUTPUTS is already declared.
5. **CardaLog guards/claims:** bind D in the spending head, use the real imported datum_field_integer(D,1,Deadline), and carry both raw source fences on the appropriate tag paths; bind/read head_id via datum_field_bytes(D,0,Head) for the Claim policy map. Retain no-solution carriers for genuinely missing authorization/hash. Replace `.clog:14–16` and LIMITATIONS:23–25 with the precise remaining blocker (no installed full deposit/Commit schema or raw list projection), and identify the imported primitives as available. Use the proved source_bound/2 helper-head patterns over tx_info_range/2 to preserve raw finite values and ignore the closure flag. The standard tx_validity_end/2 and tx_validity_strict_after/1 helpers are effective-bound controls, not the exact source form for open bounds.
6. **CardaLog exact omissions:** add a bullet that current tag-only dispatch does not enforce nullary Claim or exactly-one-Int Recover, and a precise bullet for outer single-field Increment, inner minimum-three-field prefix and typed claimed reference. Do not describe these as checks carried by no-clause names. Keep the explicitly stronger/no-solution relation if still applicable.
7. **Karda posture/surface:** for the supplied corpus register, replace the raw anyValidator/constrTag executable wrapper with the KRD-17/25 no-export or comment-only posture; retain all source obligations in comments and exact limitations. Do not import a wrong VestingDatum ABI to get a typed spending wrapper green. Record the actual refusal as recorded-gap and name **missing three-field Hydra datum module, input-value/redeemer-map views, payment-credential census, and sorted commit/output hash computation**. If the controller separately extends the corpus register to the new raw-context interface, that is a different explicit authority; the current route success alone does not do so.
8. **Karda precision:** qualify branch statements to the selected q surface, acknowledge the sanctioned KRD-15(4) constr-case route, and replace LIMITATIONS:43's irrelevant “past the first element” rationale: n is **field 0**, first/constrFields/count are available, while checked integer consumption/list.take/hash remain missing here. Add exact Claim/Recover arity/type omissions. Keep 0b described as the sanctioned rejection result, not a trick.
9. **PasCard posture:** remove the introduced `closed` signer requirement and the assertion that the acceptance set is empty. Scope the no-reject claim to the selected canonical route; acknowledge the demonstrated newer locked-route reject statement. Do not invent an EOF-only failure as a new PasCard idiom: the replacement must have a recorded source-form blocker under the applicable register, or the controller must explicitly admit the genuine locked reject-all form and review it as an accepted posture. Record a truthful whole-policy gap/posture with a real public-route refusal and exact datum/list/authorization/hash blockers; propose recorded-gap for that refused replacement. Do not fabricate another source signer, a tautologically impossible live-data guard, or a source no-op to force green. This is the honest-posture option the task expressly permits.
10. **PasCard limitations/header:** explicitly disclose the source Recover(Int) versus current nullary enum-arm arity/type rejection, distinguish canonical record restrictions from richer declared-but-not-readable locked records, and keep parse/check/compile capabilities separate. Use PAS-02's leading `(** ... *)` form with the twelve consecutive keys first, then explanation. All five reviewer tokens stay queued until the controller applies an independently accepted verdict.
11. **Verification/proposal:** retain the truthful original five-route captures as historical evidence; rerun only changed artifacts on the supplied routes, record exact exits/diagnostics/new hashes, and add relevant compile/runtime/refusal evidence. Delete the blanket “route exit 0 ⇒ accepted” review rule. Apply the per-language reviewed posture rulings, not fake nonzero parse fields to unchanged exit-0 files. Record this reviewer identity/verdict rather than self-accepting or leaving acceptance notes that contradict it.
12. **Whole CC-0125:** do not apply either proposed whole-row selected flip. Keep deferred-capability-gap-kzg-layer2 for Head.hs/CC-0125, retain the KZG evidence and original source hash, and add a separate deposit-carve unit/disposition/cross-reference.

AdaBasic's artifact needs no blocking source rewrite in this review. Its existing rejected policy is acceptable as a corpus posture with its listed omissions. Recording the newly observed compile refusal and the inline-list control would improve the consolidated verification record without turning it into a compiler-remediation condition.

## What I did not check

- No rebuild, test suite, route sweep of the whole corpus, proof/Lean job, deployment, ledger submission, or git commit. I did not repair the reported compilers or edit any artifact, authority, source, ledger, or author's scratch file.
- No evaluation of the original Aiken validator or other Hydra validators, Head.hs/KZG setup, cryptographic keys, or off-chain deposit observer. Source predicate expectations here come from reading the pinned Aiken; actual evaluation claims refer only to the supplied compilers' emitted UPLC through PluC.
- No claim that synthetic contexts are balanced ledger transactions or that a zero-hash private key is known. They discriminate the **script's acceptance logic**, not cryptographic availability or submitability.
- No complete Recover sort/hash implementation or proof of global impossibility. Refused spellings and available primitives are recorded separately. No whole-tree security assurance or requalification of the compared historical accepted rows; their ledger state is the convention evidence requested.
- No independent rebuild verification that binary filenames correspond to their claimed source commit. The user supplied the exact binaries and explicitly prohibited builds; their observed outputs and generated programs are the evidence.

