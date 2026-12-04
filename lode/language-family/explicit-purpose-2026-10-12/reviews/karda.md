# Karda frontend review — findings (2026-10-12)

HEAD `9a1a4a52c`; `src/` has no uncommitted change. Read-only: nothing built, no test run.
CLI results come from `_build/default/src/karda/karda_main.exe`, mtime 2026-10-08 09:21:11 +0900. The last commit under `src/karda` is `287d6e620` (2026-10-08 08:31) and the binary prints that commit's six-combinator diagnostic, so it matches the source.
Probe inputs and outputs: `scratchpad/lang-review/karda-out/`. Paths are relative to the repository root.
Short names: **LS** `src/karda/locked_surface.ml`, **SF** `src/karda/surface.ml`, **KM** `src/karda/karda_main.ml`, **AUTH** `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`, **REG** `lode/language-family/corpus-translation-2026-09-17/sections/karda.md`.

## 1. Surfaces and routes

Six source surfaces share one route order (`compile_body`, SF:3023-3067; the located path repeats it at SF:3245):

1. Retired tabular dialect (`TABLE`/`ROW`/`SCHEMA`): refused `KARD-E1008` (SF:3073-3074, KM:707-713).
2. **Locked Phase-8 module form.** Owned when the text has `imports:` at a line start, a `PlutusV3.<x>Validator[` spelling, or a top-level `name:{[` (LS:1127-1184, SF:3032-3033).
3. Narrowing header: `plutus: v3`, `ctx: ScriptContext`, ``s: Spending $ ctx`script`` (`narrowing.mli:1-18`, SF:3035-3051), with constructor-case as a sub-route (SF:3044-3048).
4. Script-argument header: `plutus:`, `purpose:`, `datum: […]`, `redeemer: _` (`script_argument.mli:1-20`, SF:3053-3064).
5. Canonical array syntax: `%` comments, optional first-line `purpose:` header (`syntax.mli:108-120`, SF:3066).
6. Vector-leg sugar: the fallback when the canonical parse fails (SF:2969-2984).

`array_core` is an OCaml host API, not a source surface (`array_core.mli:1-8`). The CLI uses it only for `pluc` helpers (KM:932-947).

Every public command takes this one route: `compile` (KM:693-795), `check` (KM:798-838), `eval` (KM:847-900) and `cost` (KM:904-948) call `Surface.compile_auto`; `compile --family-diagnostic` calls `Surface.compile_located_for_output` (KM:601); `plan` and `audit-normalize` compile the same way (KM:950-957). `check` demands an artifact (KM:830-838), so check equals compile.

**The locked fixture checks and compiles today.** `check`: exit 0, `ok:`. `compile -o`: exit 0, `stamp=[RESIDUAL-SC] ok`, 30,412 bytes of UPLC text and an 8,772-byte map. `compile --family-diagnostic`: exit 0, five files. `plan`, `audit-normalize`: exit 0, `route=general`. Only `eval` and `cost` refuse (exit 3, "the source does not parse as a Karda program", `karda_cli_honesty.ml:286`): the teaching-fixture classifier does not know the locked form.

## 2. Lowering

**Locked surface: general inside a small fixed grammar, not shape-matched.** One module, LS (3,364 lines, no `.mli`): lexer 251-414, AST 420-525, parser 570-1113, checker to a typed `lexpr` 1190-1939, CPS emission 1952-2767, six purpose decoders 2800-3223, assembly 3224-3364. Any program inside the grammar lowers compositionally (`emit_expr`, LS:2300-2418). The grammar's limits:

- exactly one combinator and one export (LS:1724-1742, 1902-1913); the policy lambda has exactly two parameters (LS:1794-1806);
- helper lambdas are name-checked only and never lowered (LS:1646-1675, 1807-1811); a call is refused `KARD-E2829` (LS:1592-1598);
- operators `| & >= > <= < = <> in + +/ &/` (LS:570-634); `* / mod` are lexed (LS:233-243) but have no parser rule; no prefix application;
- a reduction is consumed only over a membership vector (LS:1559-1576).

**Older surfaces: shape-matched.** `compile_without_header_impl` (SF:2302-3002) tries the FC01/FC03/FC05 classifiers (`semantic_specialization.ml`, 605 lines; `fc01/fc03/fc05_live_core.ml`, 559/331/843), the family-policy leg recogniser (`family_policy_impl.ml`, 780; legs in `family_policy.mli:30-68`), `array_live_impl.ml` (883) and `value_view.ml` (1,779). A well-typed program that matches none is refused `KARD-E2213` "not yet supported" (SF:2335-2340, 2252-2253). Narrowing (`narrowing_impl.ml`, 2,748) and script-argument (`script_argument_impl.ml`, 1,395) are separate header-driven compilers. `typed.ml` (1,969) types the canonical syntax but has no general lowering behind it. `src/karda` holds 38,526 lines in total.

## 3. Library

**`PlutusV3` resolves to nothing.** It is a parser keyword (LS:973, 1036) and is dropped from the import list (LS:1706). A program that does not import it still compiles (probe `no_plutus_import.karda`: `ok`). Other imports resolve through `Family_datums.load ()` (LS:1692-1717), an OCaml table that "reads no filesystem" (`src/family_datums/family_datums.mli:22-23`): 135 schemas, 8 without a recorded shape, in `family_datums_data.ml` (1,162 lines). `src/cps/dune:4` and `src/adabasic/dune:8` link the same library.

Hard-coded knowledge in LS:

| What | Count | Where |
|---|---|---|
| Combinators | 6 purposes and `exportValidator` | `kind` 482-488; parser table 1041-1048; ownership 1173-1180 |
| Purpose decoders, hand-written CPS | 6 (424 lines) | 2800-3223 |
| Context views | 4: `` tx`signatories ``, `` tx[`validity;`from] ``, `` tx[`validity;`to] ``, `` tx[`mint;`asset(`script;"hex")] `` | 1328; 1383-1384; 652-700 and 1401-1446 |
| Types | a 9-value lattice; a map from 14 datum field types | 1190-1199; 1242-1250 |
| Verbs | `require`, `in`, 6 comparisons, `&`, `\|`, `+`, `+/`, `&/` | 827; 241-244; 570-634 |
| Ledger layout | constants of `Cabol_common.Plutus_v3` | LS:147; `src/common/plutus_v3.ml` (187 lines) |

The locked surface has no redeemer, output, input or value view (probe: `` tx`outputs `` gives `KARD-E2827`).

- **Module system:** none that resolves to files. `Module.Type` is accepted only as a combinator's first argument (LS:1058-1064).
- **User lambda:** can be defined (LS:988-1035), cannot be called. A helper with nonsense types passes `check` (probe `helper_bad.karda`: `ok`).
- **User record type:** cannot be declared. `!` is a lexer error `KARD-E2800` (probe `inline_type.karda`), and rule KRD-14 forbids inline types (REG:181-196). The narrowing and script-argument surfaces do declare records inline and compile (`narrowing.mli:7-18`; `examples/family/contracts/FC07-gift-simple/karda/port.karda` checks `ok`).

**The library is already designed, and the design is locked.** AUTH:905-955 gives the source of `PlutusV3.q` (`module PlutusV3;`, `unwrapJust`, `spendingValidatorApply`, and `spendingValidator` as a q projection) and of `VestingDatumV1.q` (`` constrType[0; `beneficiary`deadline!(PlutusV3.PubKeyHash; PlutusV3.POSIXTime)] ``). AUTH:895-896 calls both "part of its public implementation contract". None of `module`, `constrType`, `cast`, `constrTag`, `constrFields`, `count`, `first`, projection or prefix application exists in `src/karda` (grep: one message string, LS:1770).

## 4. Script purpose

| Surface | How the purpose is set | Spending default |
|---|---|---|
| Locked | the combinator (LS:1041-1048); its decoder checks the ScriptInfo tag (spending: LS:2875-2887) | none; no combinator is `KARD-E2832` (LS:1724-1734) |
| Narrowing | the cast ``X $ ctx`script``, required exactly once (`narrowing_impl.ml:1567-1572`, `:2601`) | none |
| Script-argument | a mandatory `purpose: spending\|minting` line (`script_argument_impl.ml:1081-1090`) | none |
| Canonical | optional `purpose:` header (`syntax.ml:126`), else the recognised legs | yes: always-accept SF:2581-2585; family legs SF:1199, 1304, 1357, 1436, 1490, 1726, 1924; FC routes SF:2849-2862; array-live SF:2873-2878 |
| Canonical value view | a label only (`value_view.ml:1742-1745`) | no gate is emitted at all (`value_view.ml:1452-1473`) |
| `array_core` API | optional argument (`array_core.ml:2513`) | yes, but reached only from tests (`test/karda/test_karda.ml:1570-1615`) |

`Backend_input.purpose` is "pass-through metadata only" (`src/backend/backend_input.mli:45-46`). The gate is the CPS that the frontend emits.

`WO-EP-KARDA.md` at this HEAD:

- "Combinators: LS:449-451 and :994-996": **stale**. Lane XK moved them to `kind_name` LS:490-496 and the parser table LS:1041-1048. `kind` (482-488) and `owns` (1173-1180) also need the new spellings.
- "Diagnostic codes: LS:136-149": **stale**; now LS:162-177.
- "Route order: SF:3023-3067": correct.
- "`array_core.ml:2511`": the line is right, but no public route reaches it and the value is metadata. Not worth changing.
- "what wave 2 adds": done. Certifying, voting and proposing exist (LS:1045-1047).
- `KARD-E2831` for a second combinator: correct (LS:1736-1742).
- Item 2 spells the script info ``ctx`script``; the locked adapter spells it ``ctx`scriptInfo`` (AUTH:918). One spelling must be chosen.
- Item 4 (any role by inference on the older surface) cannot be done inside `src/karda` on the fragment-based routes; see section 6.

**`PlutusV3.validator[f]`** is refused today with `KARD-E2801` at the combinator name (probe `r1.karda`). It needs: a one-argument combinator form (the parser demands `Module.Type;`, LS:1054-1066); a zero-parameter policy (the checker demands two, LS:1794); no module lookup (LS:1749-1779); and a program that ignores `ctx` (the shape of `Cps_builder.c00_accept`, `src/backend/cps_builder.mli:93-94`). `{[] 1b}` already parses (LS:1014).

**`PlutusV3.anyValidator[f]`** is refused today with `KARD-E2801` at the third key of `` ctx[`tx;`validity;`from] `` (probe `r2.karda`): index-at-depth takes exactly two keys (LS:645-731). It needs: an n-key index; a one-parameter policy; a raw-context type with keys for the transaction, the redeemer and the script info; a redeemer read (context field 1 is not bound today, LS:2787-2790); and a located refusal for a read on the unnarrowed script info. The context decode without a ScriptInfo check exists (`bind_context`, LS:2772-2793).

## 5. Corpus status

- 154 `.karda` files, all under `examples/corpus-idiomatic/cardano-2026-08-29/`.
- Newest ledger: `lode/language-family/residual-closure-2026-10-05/sweep-r3-xk-merge.jsonl` (2026-10-12 12:29, untracked). `scripts/test/family/route_sweep.py:37` runs `karda check`. 154 rows, all `HOLD`: **117 exit 0, 37 exit 1**.
- I reran `check` and `compile` on all 154 with the binary above: 117 and 37 for both; no file differs between the two commands.
- Refusals: `KARD-E2832` 17 (helper-only files with no combinator; a sanctioned posture, REG:930-947); `karda vector: empty` 14 (comment-only files; REG:966-976); `KARD-E2826` 4 (unknown datum key); `KARD-E2830` 2 (module without a recorded shape).
- What the corpus uses (my count, by regular expression over non-comment lines): 1,561 code lines in all. 123 files apply `spendingValidator`; none applies another combinator. `` tx`signatories `` 53 times, `` tx[`validity;`from] `` 25 times, `require` 83 times. 23 files hold 95 helper lambdas, none of them called. All 123 import `PlutusV3`; 90 distinct import names, `PlutusV3` included.

## 6. Shared substrate

- **Purpose rules, locked surface: no substrate change.** LS builds CPS with `Cps_builder` and `Transform_v3_helpers` and emits its own ScriptInfo check. `purpose = None` is legal and other frontends pass it (`src/cabol.ml:329`, `src/pascard/product_compile.ml:1042`).
- **Any role on the older surfaces: blocked in `src/backend`.** The family-leg, narrowing and script-argument routes build through `Residual_sc_fragment`. There the purpose is "required … and never defaulted" (`src/backend/residual_sc_fragment.mli:519-523`, `:664-669`), the guard type has six purposes and no "any" (`.mli:64-70`), and a context-reading fragment without a gate raises `A4G-E-UNGATED-CONTEXT` (`residual_sc_fragment.ml:6773-6790`). This needs a new guard in `src/backend`, or those routes rebuilt on raw CPS.
- **Library in source: possible inside `src/karda`.** CPS has recursion (the `fix` and `lambda` builtins, used at LS:2139-2148) and the Data primitives. Embedding the library text is a rule in `src/karda/dune`. `src/family_datums` stays as the fallback module set, unedited.
- **Library hash in the artifact:** the build fingerprint is a hash of the UPLC text (`src/backend/compile.ml:254`, `:482`), so it already changes when the library changes. A separate library hash would need `src/backend`. Not worth doing.

## 7. Recommended work order

Precondition, as in the CardaLog order: record the exit code and first diagnostic code of `karda check` for the fixture and the 154 corpus files (117 and 37 today). The list stays unchanged after every milestone.

**M1 — `validator` and `anyValidator`, hard-coded in today's tables** (items 1 to 3 of `WO-EP-KARDA.md`).
Delivers the two combinators and a six-purpose evaluation harness that the later milestones use as their oracle.
Proof: the two samples of `DECISION.md:167-180`, with an `imports:` line and an export line, compile through `Surface.compile_auto`. R1 accepts under all six ScriptInfo shapes and a malformed one. R2 accepts under all six when the lower bound is at least 1790000000, and rejects below it and on an infinite lower bound.
Risk: the key spelling (`script` or `scriptInfo`) and the three-key index are public syntax. The code is replaced in M4; the tests stay.

**M2 — Real lambdas, and LS split into modules.**
Delivers bracket application of user lambdas by static inlining (no recursion; no closures, AUTH:929-932), lambdas and types as static arguments, projection with an elided argument, prefix application, and an n-key index. A lambda is typed where it is applied (AUTH:897-899); an uncalled helper stays a name-checked record, so the baseline holds. New modules of at most about 1,000 lines.
Proof: a copy of the fixture whose two `require` lines live in helper lambdas called from `claimLogic` gives the fixture's verdict on every context of `test/karda/test_karda_locked_route.ml`.
Risk: rule KRD-22 forbids helper calls (REG:838-842) and `test_karda_locked_route.ml:523` pins `KARD-E2829`. Both are intended changes; the register amendment is the controller's.

**M3 — Modules in source and `constrType`.**
Delivers `module X;`; an import that resolves to a file beside the importer, then to a library embedded from `src/karda/lib/`, then to `Family_datums` as today; `constrType`; the scalar types `PlutusV3.PubKeyHash` and `PlutusV3.POSIXTime`; and `VestingDatumV1` written as in AUTH:943-955.
Proof: the fixture compiles with its datum type read from the source file. A second test compiles against a datum module in a temporary directory that `Family_datums` does not hold, and rejects a wrong tag and a wrong arity.
Risk: the file extension (AUTH says `.q`, the fixture is `.karda`). A shipped module must equal the mined shape it shadows: 7 corpus files import `VestingDatumV1`.

**M4 — The `PlutusV3` adapter in Karda.**
Delivers one small OCaml table of primitives (`cast`, `constrTag`, `constrFields`, `count`, `first`, `require`); `PlutusV3` written as in AUTH:905-928, then the five other named combinators and the two of M1 as library lambdas; the context types and the four views declared in the library. It deletes `kind`, the parser table, the six decoders and the text-matched views.
Proof: the fixture compiles with no schema knowledge in OCaml beyond the primitive table. Verdicts equal the M1 artifacts on every context of the seven `test/karda/test_karda_*_route.ml` files. Record UPLC size and execution units before and after; measure only.
Risks: (1) The adapter contract is stricter than today's code. AUTH:932-936 demands three context fields, TxInfo tag 0 with arity 16, SpendingScript arity 2, and exactly one `Just` field. Today's code checks none of these (LS:2772-2793, 2855-2887; `src/cps/transform_v3_helpers.ml:68-74`, `:90-93`; by code reading, not evaluated). Verdicts on malformed contexts and the cost will change. This needs a ruling before dispatch. (2) The authority gives no syntax for declaring a checked view (AUTH:973-977 says only that views are "declared generically", and that lowering must not match the text of `` tx[`validity;`from] ``, which LS:1383 does). (3) The five wave-2 purposes have no adapter text in the authority.

**M5 — Older surfaces (separate decision; do not bundle).** Item 4 of `WO-EP-KARDA.md` needs the `src/backend` change of section 6. The locked design also says to retire these routes with `KARD-SURFACE-RETIRED` (AUTH:884-889); that code exists nowhere in `src/` (grep).

Already done: the six named purposes, the route landing, and the fixture compile. M1 and M2 are the minimum useful result.
Not worth doing: the `array_core` default; moving the 135 mined datum schemas into source; byte-identical UPLC as a proof (fresh-name counters make it brittle; compare verdicts).

## Surprises

1. Karda is not where CardaLog was: the locked fixture compiles, and 117 of 154 corpus files compile.
2. The library source is already written, in the authority (AUTH:905-955), and none of its constructs is implemented.
3. On the canonical value-view route the `purpose:` header has no on-chain effect. `purpose: spending`, `purpose: minting` and no header give byte-identical UPLC (probes `vv_*.karda`, sha256 `564fb1f22ad4…`). A value-view program that declares minting is not gated. This is an existing gap in the purpose gate, outside the locked surface.
4. Helper lambdas are unchecked: 95 of them in 23 corpus files are neither typed nor compiled, so "check ok" covers only the policy lambda.
5. The five non-spending combinators and the mint view have no corpus user. Only tests exercise them.
6. Two diagnostics name the wrong item. In `| second :: _` the name binds the first element (LS:1736-1742, 1910-1913). Probe `two_comb.karda` (spending, then minting) reports "spendingValidator and spendingValidator"; probe `two_exports.karda` reports line 4 for a duplicate on line 6.
7. `` tx`validity`from `` is parsed as a nested lookup and refused `KARD-E2827` (LS:639-641, 1327-1336). The authority reads it as two top-level keys (AUTH:432-434). Both refuse, for different reasons.
