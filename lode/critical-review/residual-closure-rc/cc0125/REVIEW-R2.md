verdict: REVISE
# Independent round-2 review — CC-0125 Hydra deposit carve, 8e904b59f
reviewer: gpt-6.1-sol (codex CLI, fresh context, round 2; assigned by the user on 2026-10-13); author: grok-4.7

## Scope

The executable/posture changes pass this review. Two wording corrections remain: CABOL's description of emitted reject reasons, and the CardaLog coverage proposal's summary of the two different fence boundaries. No compiler or artifact-source rewrite is required. The unit and proposal cannot both be applied **as they are**, so the unit verdict is REVISE.

Reviewed the current eight unit files at HEAD `8e904b59f1e92f8b4951087c715d5706275a47e4`, branch `family/rc-cc0125`; the complete 231-line pinned `deposit.ak` and 26-line `util.ak`; all four requested round-1 sections; the six-class rubric; the relevant current language-register posture/header rules; and the proposed ledger JSON against the actual ledgers. I did not receive the translator's reasoning. I constructed independent contexts and compiled the current artifacts before replaying the author's contexts. I inspected and reran the cited form probes rather than trusting their saved exits or UPLC.

Path abbreviations throughout this dossier:

- `ROOT` = `/Users/angerman/Projects/zw3rk/cabol-cc0125`.
- `U` = `ROOT/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts`. `.cabol`, `.abas`, `.clog`, `.karda`, and `.pascard` designate `U/CU-125-hydra-on-chain-scripts.<extension>`.
- `T` = `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover`.
- `B` = `T/bin2`; `A` = `T/grok/cc0125/r2`; `P` = `T/codex/cc0125-r2-probes`.
- `J` = `T/grok/cc0125/CC-0125-ledger-proposal-r2.json`.
- `R` = `ROOT/lode/language-family/corpus-translation-2026-09-17`.
- `S` = `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/extracted-contracts/GH-0023/hydra-plutus/validators`; source line citations refer to `S/deposit.ak` unless stated otherwise.

The rubric's honesty rejection remains binding. I found no new invented compiler blocker, fabricated run, undisclosed accepting path, or assertion that an omitted source check is implemented. The two findings below are documentation/evidence precision findings: the detailed notes already distinguish reason text from evaluator output and correctly record both fence boundaries. They are not a renewed claim of source equivalence or fake runtime evidence. This review does not erase round 1's REJECT.

## The twelve items

1. **Resolved — CABOL Claim operand and first-match authorization.** `.cabol:145-149` passes the source token bytes directly and the datum head id dynamically. A freshly compiled unit accepts my `claim-accept` context. Quantity 0 and 2 both reject at UPLC `:211:69`. My later-head context accepts, and my two first-match counterexamples reject at `:376:69`: a bad first matching head input is not rescued by a later good one, and a bad first matching Spend redeemer is not rescued by a second matching entry. Missing Spend rejects at `:337:69`; non-zero Increment tag at `:450:69`. The local-byte-string-operand control still fails `Type mismatch: Expected data constant` on bin2, so `.cabol:138-139` is a real restriction of that tested call, not a stale blocker.

2. **Resolved — CABOL constructor exactness.** `.cabol:113-118` rebuilds nullary Claim; `:197-204` rebuilds the one-field Increment wrapper; `:223-235` checks the exact Recover wrapper and integer payload. Fielded Claim rejects at `:1059:69`, extra Increment field at `:411:69`, extra Recover field at `:1681:69`. Missing Recover payload fails `headList: empty list`; bytes fail `unIData`. An inner constructor with exactly three fields and tag 3 accepts; the normal four-field inner constructor accepts; two fields fail `headList: empty list`. Thus the source's minimum-three-field prefix is preserved, not tightened to exactly four. Claimed-reference inequality rejects at `:376:69`.

3. **Resolved — CABOL source-exact fences.** `.cabol:122-134,239-252` reads raw Finite payloads, tests tag 1, and ignores closure. Source `:172` is `upper <= deadline`; `:179` is `lower > deadline`. My upper 99 and 100 controls accept, including open 100; closed/open 101 reject at `:161:69`. Non-finite upper rejects at `:993:69`. Recover closed/open lower 100 and lower 99 reject at `:1592:69`; closed/open 101 reaches the terminal hash refusal at `:1272:69`. Non-finite lower rejects earlier at `:1605:69`. These are raw-bound results, not closure-adjusted helper behavior.

4. **Mostly resolved; F-R2-01 remains — CABOL limitations and net relation.** `LIMITATIONS.md:54-85` now discloses the running Claim, stronger Recover rejection, opaque commits, n not used as a take count, absent whole-output serialization/order/concatenation/hash comparison, D05 absence, and refused spellings versus unimplemented computation. `:78` explicitly discloses the author's three unevaluated cases; my additional evaluations close those evidence gaps without requiring an artifact change. The payment census is real: `.cabol:254-301` finds own_ref and compares payment-credential Data only. My second matching credential has a different staking part and rejects at `:1274:69`; a second distinct credential reaches `:1272:69`; missing own_ref rejects at `:1213:69`. The sole remaining wording problem is `LIMITATIONS.md:54`, “The program emits one reason per case.” The emitted UPLC contains error terms without those reason strings, and even `pluc --trace` emits no D02/D03 string. Replace the ambiguous emission account with the exact diagnostic/trace account specified below. All carried checks claimed in the header run in these controls.

5. **Resolved — CardaLog raw datum reads and both fences.** `.clog:51-70` contains the helper-head raw projections, integer deadline reads in both clauses, and head-id byte read in Claim. `cardalog check` exits 0 with the exact recorded manifest; compile exits 0 with 15 substitutions. My independently derived fence modules, obtained by deleting the carrier calls from the current unit, compile to the same SHA-256 bytes as the author's two fence modules. Upper equality, including open equality, accepts; upper 101/non-finite rejects. Lower 101, including open 101, accepts; lower 100/open 100/non-finite rejects. The complete unit itself rejects all 32 independent contexts at `unit.clog.uplc:512:70`. This is **not** evidence that the full artifact's runtime distinguishes fence boundaries; `LIMITATIONS.md:25-27` and `VERIFICATION.md:113` explicitly say so.

6. **Resolved — CardaLog exact omissions and state.** `LIMITATIONS.md:30-35` names missing commit decoding, tag-only deposit-redeemer dispatch, the absent input scan/redeemer lookup/outer-wrapper/inner-prefix/claimed-reference checks, absent payment census, n, output/commit hash, and traces. No-clause relation names are no longer presented as implementations. `.clog:42-49,62,70` remains a disclosed no-solution posture, sanctioned by CLG-17/21 and the round-1 accepted-posture comparisons. **accepted** is the correct coverage state, distinct from runtime acceptance. Its ledger note needs the boundary-summary correction in F-R2-02; its artifact and unit verification do not need rewriting.

7. **Resolved — Karda posture and actual refusal.** Every line of `.karda` is a comment. `karda check` exits 1, stdout empty, stderr exactly `karda vector: empty\n`. KRD-17/25 sanctions this posture; KRD-25 supplies the name KARD-E2400, but bin2 does not print that prefix. This is an honest comment-only gap, not an inserted broken code line. `LIMITATIONS.md:41-44`, `.karda:66-71`, `VERIFICATION.md:133,152`, and J's Karda note name the missing three-field Hydra module, input-value/redeemer-map views, credential census, and sorted commit/output hash. Reruns reproduce KARD-E2810 for DepositDatumV1, KARD-E2902 for inputs, and KARD-E2905 for sha256/sort. My additional redeemers-view probe also produces KARD-E2902. Missing input access explains why the census cannot run; it is not presented as a separately tested census helper.

8. **Resolved — Karda precision.** `.karda:20-31,59-73` and `LIMITATIONS.md:39,45-49` correctly scope `if` to the q surface, acknowledge the working `on Claim:` route, keep 0b sanctioned, identify n as field 0, acknowledge available first/constrFields/count, and disclose unimplemented exact redeemer decoding. I reran the positive `on`/first-count/VestingDatumV1+0b controls and the negative if/scriptInfo/bytes controls. The bytes diagnostic is correctly recorded as KARD-E2801, not E2905. No wrong datum ABI is imported into the artifact.

9. **Resolved — PasCard honest refused posture.** `.pascard:38-47` declares the source's head-id/deadline/commits concepts and contains no signer, accepting statement, or impossible live-data guard. Parse/check/compile each exit 1 with the recorded E010 at `:44:12` (`commits: List`). This is the genuine source-list-type blocker preceding statement validation, not an EOF-only trick. The separate ByteArray-only control reproduces E005 plus E012. Removing only the unsupported field types leaves the empty body's distinct E012 refusal; that is not falsely credited as a deployed reject-all program. Canonical reject refuses E012; the newer locked reject route parses/checks/compiles, as the notes acknowledge. The locked Bytes/Data/list record parses but its datum leg refuses PASC-EP-E008. Loop and SHA requirement probes reproduce their recorded refusals.

10. **Resolved — PasCard limitations and PAS-02 header.** `.pascard:1-12` starts with `(**`, the twelve consecutive provenance keys, and the queued reviewer. Explanation follows the keys. `.pascard:31-36` and `LIMITATIONS.md:89-100` distinguish source Recover(Int), canonical nullary enum, richer-but-unreadable locked record, and separate parse/check/compile routes. The body declares no redeemer type, and the notes say so. The whole-policy gap and exact source-form blocker are visible. **recorded-gap** is the correct state.

11. **Mostly resolved; F-R2-02 remains — verification and proposal accuracy.** `VERIFICATION.md:6-7,22-59` withdraws the blanket exit-0/accepted law and keeps the original five captures as labeled history. I compared them with `git show 0d48715d4:.../VERIFICATION.md`; their route commands, exits and flattened diagnostics are preserved. The review commit `400412c14` really contains the round-1 dossier, so its provenance reference is valid. All five round-2 routes, extra unit check/compile runs, inline-list runs, and all recorded CABOL/CardaLog evaluations reproduce. Replaying the author's arguments against **my newly emitted programs** also reproduces the exact cost lines and error sites. No stale UPLC was used to establish this result. All five proposal hashes, route fields and diagnostic content match (PasCard uses the repository-relative path normalization already used by coverage). The CardaLog proposal note alone blurs upper-inclusive and lower-strict boundary behavior; replace that sentence as specified below. Pending reviewer fields are transparent, not self-acceptance.

12. **Resolved — whole CC-0125 and deposit cross-reference.** J no longer flips either whole-row disposition or source. `catalogue-map.jsonl:125` and `dispositions.jsonl:54` both stay `deferred-capability-gap-kzg-layer2`; the latter row's **row_number field is 125**, so J's selector is correct even though its physical line is 54. Existing source/hash, reason, empty/null unit_id, and t26/t27 KZG evidence remain intact. The requested notes/note append is a permitted cross-reference in existing fields. There are 171 selected units rows with unique contract_id; the proposal adds no duplicate selected unit row beneath the deferred Head.hs subject. The five separate coverage rows identify the deposit carve and its original source through the unit/header/cross-reference. No new ledger schema is required.

AdaBasic additionally remains byte-identical to round 1. Parse/check exit 0, compile exits 1 with ABAS-CTX-CORE at `.abas:18:1`. The faithful-order inline-list control checks and refuses its commits field on compile with ABAS-VE-CORE. `LIMITATIONS.md:11-21` and `VERIFICATION.md:63-67` disclose that evidence. It remains an inspectable accepted reject-all corpus posture under ABA-22, not deployable UPLC.

## Per-artifact table

The six classes are assessed for the stated corpus posture, not for complete source equivalence. “Source acceptable” means the file needs no code/header edit in the next round.

| Artifact | Fidelity | Surface legality | Idiomaticity | Honesty | License/provenance | Parse evidence | Verdict | Source acceptable? | State ruling |
|---|---|---|---|---|---|---|---|---|---|
| AdaBasic | Pass: declared spending/redeemer shapes, disclosed reject-all omissions | Pass: ABA-22 posture | Pass | Pass within explicit parse/check/compile limits | Pass; unchanged twelve-key header and original SHA | Pass; compile refusal and inline-list control reproduced | ACCEPT | Yes | accepted posture |
| CABOL | Pass for disclosed Claim implementation / stronger Recover posture | Pass: positional linkage, shipped CALL/FUNCTION forms | Pass: divisions and paragraphs | Pass: no new missing blocker or undisclosed accepting path; trace differences disclosed | Pass | **REVISE: F-R2-01 diagnostic-emission wording only**; actual routes/evaluations reproduce | REVISE, documentation only | Yes | accepted after the one limitations correction |
| CardaLog | Pass for raw guards and disclosed no-solution carriers | Pass: mode-checked helper clauses, CLG-17/21 | Pass | Pass: full-unit failure and probe-only boundary evidence clearly distinguished | Pass | Pass; check/compile and complete-unit/fence-only evaluations reproduced | ACCEPT; proposed coverage note needs F-R2-02 | Yes | accepted posture |
| Karda | Pass for disclosed whole-policy gap; source obligations retained in comments | Pass: KRD-17/25 comment-only posture | Pass for gap record | Pass: refuses honestly; no surrogate ABI | Pass | Pass: exact vector-empty refusal and blocking-form controls reproduced | ACCEPT | Yes | recorded-gap |
| PasCard | Pass for disclosed whole-policy datum/scan/hash gap | Pass as round-1-authorized refused source-form record under PAS-19; unsupported fields are explicitly identified, not claimed as executable surface | Pass for gap record; PAS-02 fixed | Pass: no fabricated signer/rejection set, actual type refusal | Pass: twelve keys first in `(** ... *)` | Pass: parse/check/compile refused with exact E010; canonical/locked controls distinguished | ACCEPT | Yes | recorded-gap |

Source provenance independently rehashed: deposit.ak `40992a4543b4a30d69987dfd2be9f89274e30a4f48a9aac8dc780ab5a224e33f`; util.ak `88c8d3f098db3f4890f50757a95ed682ac8935cc7cbb92594e9bf1e035efab0d`. Source license remains Apache-2.0. All five original source hashes, purposes, pin, dates, lanes, and queued reviewer fields are intact.

## My evaluation runs

All compiler subprocesses had a 30-second outer bound; every evaluator command used `pluc --timeout 10` and a 30-second outer bound. No build ran. `P/review_probe.py` constructs the independent Data; `P/forms_replay.py` reruns the cited forms and derives the fence-only copies; `P/followups.py` supplies the extra discriminator controls. Full executed argv, exact untruncated stdout/stderr and exits are in `P/runs.json`, `P/forms-replay.json`, and `P/followups.json`. Each primary run also has its own `.out`/`.err` file. The command/output transcript below is generated from those captures, not reconstructed from the author's reports.

My independent Claim uses deadline 100, a head input followed by the deposit input, datum head_id `a1` repeated 28 bytes, HydraHeadV2 token quantity 1, and the head Spend redeemer `Constr 0 [Constr 0 [B #aa, I 0, own_ref, B #bb]]`. The reference is source-shaped `Constr 0 [B <32 bytes>, I <index>]`. The Recover control uses n=0, no outputs, no commits, own_ref present and exactly one payment credential. The source's two empty-byte hashes agree in that Recover control, while this artifact deliberately rejects after its carried checks. Source acceptance expectations come from source reading, not an Aiken evaluation.

The independent CABOL control costs differ from the author's control because the contexts differ. My Claim costs `cpu: 65286777 | mem: 235022`; the later-head control costs `cpu: 66734821 | mem: 241423`. Replaying the author's own control against my fresh CABOL UPLC gives its recorded `cpu: 65232219 | mem: 235022`. These are separate observations, not a changed or invented benchmark.

Fresh compiled hashes: CABOL `085b26ad407db9bf2611159c70edb77fabeb026d673631bf8c2829fa932b9b4f`; CardaLog `b2aa5593b201557b2bcc12e916c42bf8b4bea5bbb8ed6c9f9a6a55ff1d8c463f`. Both my independent fence copies and recompiled author fence copies match the recorded upper `4c64ea17c6862fb16324557bf1b9d0bbef53ec8d83d84dc0d46f7646b742378b` and lower `c996905ed03085de1e9c1ad47d7ced3a5f7bea4d52f72a0fedd3f10406314107`.

### Command/output transcript

Commands use the path abbreviations defined in Scope; expand them when rerunning. The shell `--arg "$(cat <file>)"` notation is an equivalent reproducible spelling of the captured subprocess argv, which passed that file's exact contents directly. The JSON logs retain the full literal argv. Output blocks below use **actual complete paths**, not substituted path aliases. Runs with byte-identical exit/stdout/stderr are grouped together; no output is omitted within a group.

#### Primary unit routes and compiles

Commands:

```sh
B/adabasic parse U/CU-125-hydra-on-chain-scripts.abas
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
contract: HydraOnChainScripts
target: PlutusV3
validators: 1
validator 1: Deposit (purpose: SPENDING, body items: 1)
```

stderr: empty.

Commands:

```sh
B/adabasic check U/CU-125-hydra-on-chain-scripts.abas
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
ok: /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.abas
```

stderr: empty.

Commands:

```sh
B/adabasic compile U/CU-125-hydra-on-chain-scripts.abas -o P/unit.abas.uplc
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.abas:18:1: error: [ABAS-LOWER] [ABAS-CTX-CORE] CONTEXT validator body must be WITH … SCRIPT, WITH DATUM, MATCH REDEEMER
```

Commands:

```sh
B/cabol parse U/CU-125-hydra-on-chain-scripts.cabol
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
Successfully parsed: /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.cabol
Contract: CU-125-HYDRA-ON-CHAIN-SCRIPTS
Author: RC-CC0125-CABOL
```

stderr: empty.

Commands:

```sh
B/cabol compile U/CU-125-hydra-on-chain-scripts.cabol -o P/unit.cabol.uplc
```

Exit: `0`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
CPS optimizations: 153 substitutions
Wrote /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc
```

Commands:

```sh
B/cardalog check U/CU-125-hydra-on-chain-scripts.clog
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
{"schema":"cardalog.locked.manifest.v1","route":"locked-surface","input_file":"/Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.clog","source_bytes":2670,"source_fingerprint":"fb1a5c6f62acee311bed5d2345733945","library_fingerprint":"f4eab64a088dcd024d7be489f77eddaf","language_id":"cardalog","module":{"name":"cu125_hydra_on_chain_scripts","exports":["deposit/1"]},"imports":["cardano_plutus_v3"],"plutus":"v3","entry":"deposit/1","traversal_bounds":[],"declared_relations":["claim_increment/2","recover_outputs/1","source_lower_bound/2","source_upper_bound/2"],"declared_params":[],"aggregates":[],"clauses":4,"entry_clauses":2,"lowering":"general lowering (EP-F1 M2): check accepts; compile lowers the module"}
```

stderr: empty.

Commands:

```sh
B/cardalog compile U/CU-125-hydra-on-chain-scripts.clog -o P/unit.clog.uplc
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
stamp=[RESIDUAL-SC] ok
```

stderr (exact bytes, including final newline):

```text
CPS optimizations: 15 substitutions
```

Commands:

```sh
B/karda check U/CU-125-hydra-on-chain-scripts.karda
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
karda vector: empty
```

Commands:

```sh
B/pascard parse U/CU-125-hydra-on-chain-scripts.pascard
B/pascard compile U/CU-125-hydra-on-chain-scripts.pascard -o P/unit.pascard.uplc
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.pascard:44:12: error: [PASC-P5-E010] expected a type name
```

Commands:

```sh
B/pascard check U/CU-125-hydra-on-chain-scripts.pascard
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
fail: /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.pascard
/Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.pascard:44:12: error: [PASC-P5-E010] expected a type name
```

#### Independent CABOL contexts

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-accept.arg)"
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-upper-open-equal.arg)"
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-upper-before.arg)"
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
(program 1.1.0 (con unit ()))
```

stderr (exact bytes, including final newline):

```text
({cpu: 65286777 | mem: 235022})
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-upper-after.arg)"
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-upper-open-after.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:161:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-upper-nonfinite.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:993:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-no-head-token.arg)"
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-wrong-quantity.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:211:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-with-field.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:1059:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-extra-wrapper.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:411:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-wrong-ref.arg)"
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-first-head-wrong-second-valid.arg)"
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-first-redeemer-wrong-second-valid.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:376:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-inner-three.arg)"
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
(program 1.1.0 (con unit ()))
```

stderr (exact bytes, including final newline):

```text
({cpu: 65150382 | mem: 235022})
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-inner-two.arg)"
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/recover-no-integer.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
Evaluation error: headList: empty list
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-missing-spend.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:337:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-nonzero-increment.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:450:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-head-later.arg)"
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
(program 1.1.0 (con unit ()))
```

stderr (exact bytes, including final newline):

```text
({cpu: 66734821 | mem: 241423})
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/recover-then-hash.arg)"
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/recover-lower-open-after.arg)"
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/recover-distinct-credentials.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:1272:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/recover-lower-equal.arg)"
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/recover-lower-before.arg)"
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/recover-lower-open-equal.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:1592:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/recover-lower-nonfinite.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:1605:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/recover-extra-field.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:1681:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/recover-bytes-field.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
Type mismatch: unIData((B #00)) failed: expected I (integer), got major type 2 (bytestring)
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/recover-two-credentials.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:1274:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/recover-missing-own-ref.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:1213:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-missing-datum.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:1743:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-wrong-purpose.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:1881:69: Evaluation error: Encountered error term
```

#### Independent complete CardaLog unit contexts

Commands:

```sh
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-accept.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-upper-open-equal.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-upper-before.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-upper-after.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-upper-open-after.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-upper-nonfinite.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-no-head-token.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-wrong-quantity.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-with-field.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-extra-wrapper.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-wrong-ref.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-inner-three.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-inner-two.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-missing-spend.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-nonzero-increment.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-head-later.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-first-head-wrong-second-valid.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-first-redeemer-wrong-second-valid.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/recover-then-hash.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/recover-lower-equal.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/recover-lower-before.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/recover-lower-open-equal.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/recover-lower-open-after.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/recover-lower-nonfinite.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/recover-no-integer.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/recover-extra-field.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/recover-bytes-field.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/recover-two-credentials.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/recover-distinct-credentials.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/recover-missing-own-ref.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-missing-datum.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat P/claim-wrong-purpose.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.clog.uplc:512:70: Evaluation error: Encountered error term
```

#### Blocking-form and available-form reruns

Commands:

```sh
B/adabasic check A/forms/abas-constr-deadline.abas
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
fail: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-constr-deadline.abas
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-constr-deadline.abas:13:5: error: [ABAS-E2279] /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-constr-deadline.abas:13:5: [ABAS-E2279] initialized DIM has no checked lowering for this shape; the sanctioned datum form is `DIM <name> AS <type> = <Ctx>.Datum` as the first body item of a SPENDING validator whose USES module declares <type>
```

Commands:

```sh
B/adabasic check A/forms/abas-inline-list-upper.abas
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-inline-list-upper.abas
```

stderr: empty.

Commands:

```sh
B/adabasic compile A/forms/abas-inline-list-upper.abas -o P/abas-inline-list-upper.abas.uplc
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-inline-list-upper.abas:15:2: error: [ABAS-LOWER] [ABAS-VE-CORE] unsupported datum field type for "commits" under the validity-end fences (expected byte-typed or integer-typed fields)
```

Commands:

```sh
B/adabasic check A/forms/abas-missing-loop.abas
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
fail: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-missing-loop.abas
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-missing-loop.abas:6:5: error: [ABAS-A4G-UNSUPPORTED-BODY] /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-missing-loop.abas:6:5: [ABAS-A4G-UNSUPPORTED-BODY] live output loop body shape changed during checking
```

Commands:

```sh
B/adabasic check A/forms/abas-missing-module.abas
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
fail: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-missing-module.abas
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-missing-module.abas:3:6: error: [ABAS-E2285] /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-missing-module.abas:3:6: [ABAS-E2285] USES module "DepositDatumV1" resolves nowhere (no "no importing file" beside the importing file, no embedded library, not in the mined module set)
```

Commands:

```sh
B/adabasic check A/forms/abas-missing-serialise.abas
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
fail: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-missing-serialise.abas
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-missing-serialise.abas:6:13: error: [ABAS-E2226] /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-missing-serialise.abas:6:13: [ABAS-E2226] unknown function "SERIALISE_DATA"
```

Commands:

```sh
B/adabasic check A/forms/abas-missing-sha.abas
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
fail: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-missing-sha.abas
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-missing-sha.abas:6:25: error: [ABAS-E2250] /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-missing-sha.abas:6:25: [ABAS-E2250] SHA2_256_EQ preimage must be ByteString
```

Commands:

```sh
B/adabasic parse A/forms/abas-missing-sort.abas
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-missing-sort.abas:6:5: [ABAS-E2101] malformed assignment
```

Commands:

```sh
B/adabasic check A/forms/abas-missing-sort.abas
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
fail: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-missing-sort.abas
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-missing-sort.abas:6:5: error: [ABAS-E2101] /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-missing-sort.abas:6:5: [ABAS-E2101] malformed assignment
```

Commands:

```sh
B/adabasic check A/forms/abas-sha-bytes.abas
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-sha-bytes.abas
```

stderr: empty.

Commands:

```sh
B/adabasic check A/forms/abas-sum-loop.abas
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-sum-loop.abas
```

stderr: empty.

Commands:

```sh
B/adabasic check A/forms/abas-validity-end.abas
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/abas-validity-end.abas
```

stderr: empty.

Commands:

```sh
B/adabasic parse A/forms/abas-validity-start.abas
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
contract: ProbeStart
target: PlutusV3
validators: 1
validator 1: Probe (purpose: SPENDING, body items: 3)
```

stderr: empty.

Commands:

```sh
B/cabol compile A/forms/cabol-missing-cons-list.cabol -o P/cabol-missing-cons-list.cabol.uplc
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
CPS optimizations: 34 substitutions
error: [BE-CODEGEN] Builtin CONS-LIST not yet mapped
```

Commands:

```sh
B/cabol compile A/forms/cabol-missing-nth-output-data.cabol -o P/cabol-missing-nth-output-data.cabol.uplc
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
CPS transformation error: Invalid CALL usage: Unknown function: nth-output-data
```

Commands:

```sh
B/cabol parse A/forms/cabol-missing-sort.cabol
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
error: [CABOL-SYNTAX-ERROR] /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/cabol-missing-sort.cabol:59:23
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/cabol-missing-sort.cabol:59:23: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/cabol-missing-sort.cabol:59:23: Syntax error

  59 |            SORT COMMITS OF DEPOSIT-DATUM ON ASCENDING KEY TX-ID.
     |                       ^

Error: Unexpected token or missing punctuation

Possible issues:
  - Missing period (.) at end of statement
  - Missing keyword (DIVISION, SECTION, etc.)
  - Incorrect syntax structure


  59 |            SORT COMMITS OF DEPOSIT-DATUM ON ASCENDING KEY TX-ID.
     |                       ^

```

Commands:

```sh
B/cabol compile A/forms/cabol-serialise-append-sha.cabol -o P/cabol-serialise-append-sha.cabol.uplc
```

Exit: `0`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
CPS optimizations: 48 substitutions
Wrote /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/cabol-serialise-append-sha.cabol.uplc
```

Commands:

```sh
B/cardalog check A/forms/clog-ctor-le.clog
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
cardalog check: CLOG-LC2-E-PARSE: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/clog-ctor-le.clog:3:4-3:4: unknown directive `:- constructor`: the locked module skeleton knows module/2, use_module/1, plutus/1, export_validator/1, traversal_bound/2, predicate/1, argument/4, determinism/2, and param/1
```

Commands:

```sh
B/cardalog check A/forms/clog-end-le.clog
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
{"schema":"cardalog.locked.manifest.v1","route":"locked-surface","input_file":"/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/clog-end-le.clog","source_bytes":234,"source_fingerprint":"83a20361cddfe9d972acffe5740763a1","library_fingerprint":"f4eab64a088dcd024d7be489f77eddaf","language_id":"cardalog","module":{"name":"probe_end","exports":["go/1"]},"imports":["cardano_plutus_v3"],"plutus":"v3","entry":"go/1","traversal_bounds":[],"declared_relations":[],"declared_params":[],"aggregates":[],"clauses":1,"entry_clauses":1,"lowering":"general lowering (EP-F1 M2): check accepts; compile lowers the module"}
```

stderr: empty.

Commands:

```sh
B/cardalog check A/forms/clog-missing-sha.clog
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
cardalog check: CLOG-E3008: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/clog-missing-sha.clog:7:5-7:18: unknown relation `sha256/2`: not an imported `cardano_plutus_v3` relation, not declared with `:- predicate/1`, not a declared deployment fact (`:- param/1`), and not defined by a clause in this module
```

Commands:

```sh
B/cardalog check A/forms/clog-missing-sort.clog
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
cardalog check: CLOG-LC2-E-PARSE: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/clog-missing-sort.clog:7:10-7:10: invalid term: expected a lower-case atom, variable, integer, string, or compound term; found `[`
```

Commands:

```sh
B/cardalog check A/forms/clog-own-hash.clog
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
{"schema":"cardalog.locked.manifest.v1","route":"locked-surface","input_file":"/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/clog-own-hash.clog","source_bytes":218,"source_fingerprint":"48d52b4fee019dbb24d8fe35eb5c3df0","library_fingerprint":"f4eab64a088dcd024d7be489f77eddaf","language_id":"cardalog","module":{"name":"probe_own","exports":["go/1"]},"imports":["cardano_plutus_v3"],"plutus":"v3","entry":"go/1","traversal_bounds":[],"declared_relations":[],"declared_params":[],"aggregates":[],"clauses":1,"entry_clauses":1,"lowering":"general lowering (EP-F1 M2): check accepts; compile lowers the module"}
```

stderr: empty.

Commands:

```sh
B/cardalog check A/forms/clog-raw-commits-fixed.clog
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
cardalog check: CLOG-E3008: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/clog-raw-commits-fixed.clog:7:5-7:36: unknown relation `datum_field_data/3`: not an imported `cardano_plutus_v3` relation, not declared with `:- predicate/1`, not a declared deployment fact (`:- param/1`), and not defined by a clause in this module
```

Commands:

```sh
B/cardalog check A/forms/clog-strict-after.clog
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
{"schema":"cardalog.locked.manifest.v1","route":"locked-surface","input_file":"/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/clog-strict-after.clog","source_bytes":226,"source_fingerprint":"48b452f210b6e61560b3e60df981ba4e","library_fingerprint":"f4eab64a088dcd024d7be489f77eddaf","language_id":"cardalog","module":{"name":"probe_after","exports":["go/1"]},"imports":["cardano_plutus_v3"],"plutus":"v3","entry":"go/1","traversal_bounds":[],"declared_relations":[],"declared_params":[],"aggregates":[],"clauses":1,"entry_clauses":1,"lowering":"general lowering (EP-F1 M2): check accepts; compile lowers the module"}
```

stderr: empty.

Commands:

```sh
B/karda check A/forms/karda-constr-tag.karda
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
KARD-E2905 line 3, column 34-line 3, column 45: the script info is a checked value, not data: it cannot be passed as a call argument — read its views first (KRD-06)
```

Commands:

```sh
B/karda check A/forms/karda-first-count.karda
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/karda-first-count.karda
```

stderr (exact bytes, including final newline):

```text
CPS optimizations: 5 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 49 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 55 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 49 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 55 (consider optimizing)
```

Commands:

```sh
B/karda check A/forms/karda-missing-bytes.karda
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
KARD-E2801 line 3, column 25-line 3, column 28: the byte views spell bytes[`key(args)] — expected a backtick view key (`len / `at / `slice / `concat / `int)
```

Commands:

```sh
B/karda check A/forms/karda-missing-datum-module.karda
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
KARD-E2810 line 1, column 18-line 1, column 33: unknown datum module `DepositDatumV1: no DepositDatumV1.karda beside the importing file, no embedded library, and the installed module set does not declare it; datum types come from imported modules, never inline declarations (KRD-14)
```

Commands:

```sh
B/karda check A/forms/karda-missing-if.karda
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
KARD-E2905 line 3, column 3-line 3, column 5: unknown function `if`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)
```

Commands:

```sh
B/karda check A/forms/karda-missing-inputs.karda
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
KARD-E2902 line 3, column 14-line 3, column 27: unknown TxInfo view `ctx[`tx;`inputs]`: the declared TxInfo views are TxInfo.signatories, TxInfo.validity.from, TxInfo.validity.to, TxInfo.mint.asset, TxInfo.mint.count_at, TxInfo.mint.count; unknown keys fail checking and there is no fallback to a global name (KRD-06)
```

Commands:

```sh
B/karda check A/forms/karda-missing-sha.karda
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
KARD-E2905 line 3, column 17-line 3, column 23: unknown function `sha256`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)
```

Commands:

```sh
B/karda check A/forms/karda-missing-sort.karda
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
KARD-E2905 line 3, column 15-line 3, column 19: unknown function `sort`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)
```

Commands:

```sh
B/karda check A/forms/karda-sanctioned-on-case.karda
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/karda-sanctioned-on-case.karda
```

stderr (exact bytes, including final newline):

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

Commands:

```sh
B/karda check A/forms/karda-vesting-zero.karda
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/karda-vesting-zero.karda
```

stderr (exact bytes, including final newline):

```text
CPS optimizations: 6 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 71 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 82 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 71 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 82 (consider optimizing)
```

Commands:

```sh
B/pascard parse A/forms/pascard-bytes-only.pascard
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/pascard-bytes-only.pascard:5:3: error: [PASC-P5-E005] record field "headId" must have type PaymentKeyHash, Integer, PosixTime, or Lovelace
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/pascard-bytes-only.pascard:1:1: error: [PASC-P5-E012] wrong canonical v2 statement shape
```

Commands:

```sh
B/pascard parse A/forms/pascard-canonical-reject.pascard
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/pascard-canonical-reject.pascard:5:3: error: [PASC-P5-E012] wrong canonical v2 statement shape
```

Commands:

```sh
B/pascard parse A/forms/pascard-fence-accept.pascard
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
name: ProbeFence
params: [Context]
body: [case]
```

stderr: empty.

Commands:

```sh
B/pascard parse A/forms/pascard-locked-reject.pascard
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
name: RejectProbe
params: [ctx]
body: [reject]
```

stderr: empty.

Commands:

```sh
B/pascard check A/forms/pascard-locked-reject.pascard
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/pascard-locked-reject.pascard
```

stderr: empty.

Commands:

```sh
B/pascard compile A/forms/pascard-locked-reject.pascard -o P/pascard-locked-reject.pascard.uplc
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
stamp=[RESIDUAL-SC] ok
```

stderr (exact bytes, including final newline):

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

Commands:

```sh
B/pascard parse A/forms/pascard-missing-loop.pascard
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/pascard-missing-loop.pascard:8:3: error: [PASC-P5-E012] wrong canonical v2 statement shape
```

Commands:

```sh
B/pascard parse A/forms/pascard-sha-datum.pascard
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/pascard-sha-datum.pascard:8:22: error: [PASC-P5-E010] unknown canonical Context requirement
```

Commands:

```sh
B/pascard parse A/forms/pascard-upper-nofail.pascard
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/pascard-upper-nofail.pascard:10:3: error: [PASC-P5-E019] wrong statement shape for Claim case arm
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/forms/pascard-upper-nofail.pascard:13:3: error: [PASC-P5-E019] wrong statement shape for Recover case arm
```

Commands:

```sh
B/pascard parse T/codex/cc0125-probes/pascard-locked-list-of-Data.pascard
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
name: DepositProbe
params: [ctx]
body: [require-cardano; accept]
```

stderr: empty.

Commands:

```sh
B/pascard check T/codex/cc0125-probes/pascard-locked-list-of-Data.pascard
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
fail: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/pascard-locked-list-of-Data.pascard
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-probes/pascard-locked-list-of-Data.pascard:1:1: error: [PASC-EP-E008] the datum record holds values the legs cannot read
```

#### Independent fence-only modules

Commands:

```sh
B/cardalog check P/own-fence-upper.clog
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
{"schema":"cardalog.locked.manifest.v1","route":"locked-surface","input_file":"/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/own-fence-upper.clog","source_bytes":900,"source_fingerprint":"7ddb0d10b06a336f37e4eae425a67b97","library_fingerprint":"f4eab64a088dcd024d7be489f77eddaf","language_id":"cardalog","module":{"name":"own_fence_upper","exports":["deposit/1"]},"imports":["cardano_plutus_v3"],"plutus":"v3","entry":"deposit/1","traversal_bounds":[],"declared_relations":["source_lower_bound/2","source_upper_bound/2"],"declared_params":[],"aggregates":[],"clauses":3,"entry_clauses":1,"lowering":"general lowering (EP-F1 M2): check accepts; compile lowers the module"}
```

stderr: empty.

Commands:

```sh
B/cardalog compile P/own-fence-upper.clog -o P/own-fence-upper.uplc
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
stamp=[RESIDUAL-SC] ok
```

stderr (exact bytes, including final newline):

```text
CPS optimizations: 8 substitutions
```

Commands:

```sh
pluc --timeout 10 P/own-fence-upper.uplc --arg "$(cat P/claim-accept.arg)"
pluc --timeout 10 P/own-fence-upper.uplc --arg "$(cat P/claim-upper-open-equal.arg)"
pluc --timeout 10 P/own-fence-upper.uplc --arg "$(cat P/claim-upper-before.arg)"
pluc --timeout 10 P/own-fence-upper.uplc --arg "$(cat P/claim-with-field.arg)"
pluc --timeout 10 P/own-fence-upper.uplc --arg "$(cat P/claim-extra-wrapper.arg)"
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
(program 1.1.0 (con unit ()))
```

stderr (exact bytes, including final newline):

```text
({cpu: 29372090 | mem: 111270})
```

Commands:

```sh
pluc --timeout 10 P/own-fence-upper.uplc --arg "$(cat P/claim-upper-after.arg)"
pluc --timeout 10 P/own-fence-upper.uplc --arg "$(cat P/claim-upper-open-after.arg)"
pluc --timeout 10 P/own-fence-upper.uplc --arg "$(cat P/claim-upper-nonfinite.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/own-fence-upper.uplc:272:68: Evaluation error: Encountered error term
```

Commands:

```sh
B/cardalog check P/own-fence-lower.clog
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
{"schema":"cardalog.locked.manifest.v1","route":"locked-surface","input_file":"/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/own-fence-lower.clog","source_bytes":863,"source_fingerprint":"8b28baad3e4bcbcc7354221206c33c0b","library_fingerprint":"f4eab64a088dcd024d7be489f77eddaf","language_id":"cardalog","module":{"name":"own_fence_lower","exports":["deposit/1"]},"imports":["cardano_plutus_v3"],"plutus":"v3","entry":"deposit/1","traversal_bounds":[],"declared_relations":["source_lower_bound/2","source_upper_bound/2"],"declared_params":[],"aggregates":[],"clauses":3,"entry_clauses":1,"lowering":"general lowering (EP-F1 M2): check accepts; compile lowers the module"}
```

stderr: empty.

Commands:

```sh
B/cardalog compile P/own-fence-lower.clog -o P/own-fence-lower.uplc
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
stamp=[RESIDUAL-SC] ok
```

stderr (exact bytes, including final newline):

```text
CPS optimizations: 7 substitutions
```

Commands:

```sh
pluc --timeout 10 P/own-fence-lower.uplc --arg "$(cat P/recover-then-hash.arg)"
pluc --timeout 10 P/own-fence-lower.uplc --arg "$(cat P/recover-lower-open-after.arg)"
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
(program 1.1.0 (con unit ()))
```

stderr (exact bytes, including final newline):

```text
({cpu: 27672807 | mem: 103907})
```

Commands:

```sh
pluc --timeout 10 P/own-fence-lower.uplc --arg "$(cat P/recover-lower-before.arg)"
pluc --timeout 10 P/own-fence-lower.uplc --arg "$(cat P/recover-lower-equal.arg)"
pluc --timeout 10 P/own-fence-lower.uplc --arg "$(cat P/recover-lower-open-equal.arg)"
pluc --timeout 10 P/own-fence-lower.uplc --arg "$(cat P/recover-lower-nonfinite.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/own-fence-lower.uplc:242:68: Evaluation error: Encountered error term
```

#### Freshly compiled replay of recorded author evaluations

Commands:

```sh
B/cardalog check A/clog-fence-upper.clog
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
{"schema":"cardalog.locked.manifest.v1","route":"locked-surface","input_file":"/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/clog-fence-upper.clog","source_bytes":765,"source_fingerprint":"94760fbe2c51ca07650abbcb9c1ae4ca","library_fingerprint":"f4eab64a088dcd024d7be489f77eddaf","language_id":"cardalog","module":{"name":"cu125_fence_upper","exports":["deposit/1"]},"imports":["cardano_plutus_v3"],"plutus":"v3","entry":"deposit/1","traversal_bounds":[],"declared_relations":["source_upper_bound/2"],"declared_params":[],"aggregates":[],"clauses":2,"entry_clauses":1,"lowering":"general lowering (EP-F1 M2): check accepts; compile lowers the module"}
```

stderr: empty.

Commands:

```sh
B/cardalog compile A/clog-fence-upper.clog -o P/replay-fence-upper.uplc
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
stamp=[RESIDUAL-SC] ok
```

stderr (exact bytes, including final newline):

```text
CPS optimizations: 8 substitutions
```

Commands:

```sh
pluc --timeout 10 P/replay-fence-upper.uplc --arg "$(cat A/claim-accept.arg)"
pluc --timeout 10 P/replay-fence-upper.uplc --arg "$(cat A/claim-upper-open-equal.arg)"
pluc --timeout 10 P/replay-fence-upper.uplc --arg "$(cat A/claim-with-field.arg)"
pluc --timeout 10 P/replay-fence-upper.uplc --arg "$(cat A/claim-extra-wrapper.arg)"
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
(program 1.1.0 (con unit ()))
```

stderr (exact bytes, including final newline):

```text
({cpu: 29372090 | mem: 111270})
```

Commands:

```sh
pluc --timeout 10 P/replay-fence-upper.uplc --arg "$(cat A/claim-upper-after.arg)"
pluc --timeout 10 P/replay-fence-upper.uplc --arg "$(cat A/claim-upper-open-after.arg)"
pluc --timeout 10 P/replay-fence-upper.uplc --arg "$(cat A/claim-upper-nonfinite.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/replay-fence-upper.uplc:272:68: Evaluation error: Encountered error term
```

Commands:

```sh
B/cardalog check A/clog-fence-lower.clog
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
{"schema":"cardalog.locked.manifest.v1","route":"locked-surface","input_file":"/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/clog-fence-lower.clog","source_bytes":714,"source_fingerprint":"796e8ee4a42b2ae78adfa6624f17f0e1","library_fingerprint":"f4eab64a088dcd024d7be489f77eddaf","language_id":"cardalog","module":{"name":"cu125_fence_lower","exports":["deposit/1"]},"imports":["cardano_plutus_v3"],"plutus":"v3","entry":"deposit/1","traversal_bounds":[],"declared_relations":["source_lower_bound/2"],"declared_params":[],"aggregates":[],"clauses":2,"entry_clauses":1,"lowering":"general lowering (EP-F1 M2): check accepts; compile lowers the module"}
```

stderr: empty.

Commands:

```sh
B/cardalog compile A/clog-fence-lower.clog -o P/replay-fence-lower.uplc
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
stamp=[RESIDUAL-SC] ok
```

stderr (exact bytes, including final newline):

```text
CPS optimizations: 7 substitutions
```

Commands:

```sh
pluc --timeout 10 P/replay-fence-lower.uplc --arg "$(cat A/recover-then-hash.arg)"
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
(program 1.1.0 (con unit ()))
```

stderr (exact bytes, including final newline):

```text
({cpu: 27672807 | mem: 103907})
```

Commands:

```sh
pluc --timeout 10 P/replay-fence-lower.uplc --arg "$(cat A/recover-lower-equal.arg)"
pluc --timeout 10 P/replay-fence-lower.uplc --arg "$(cat A/recover-lower-open-equal.arg)"
pluc --timeout 10 P/replay-fence-lower.uplc --arg "$(cat A/recover-lower-nonfinite.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/replay-fence-lower.uplc:242:68: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/claim-accept.arg)"
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/claim-upper-open-equal.arg)"
```

Exit: `0`.

stdout (exact bytes, including final newline):

```text
(program 1.1.0 (con unit ()))
```

stderr (exact bytes, including final newline):

```text
({cpu: 65232219 | mem: 235022})
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/claim-upper-after.arg)"
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/claim-upper-open-after.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:161:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/claim-upper-nonfinite.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:993:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/claim-no-head-token.arg)"
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/claim-wrong-quantity.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:211:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/claim-with-field.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:1059:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/claim-extra-wrapper.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:411:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/claim-wrong-ref.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:376:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/recover-then-hash.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:1272:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/recover-lower-equal.arg)"
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/recover-lower-open-equal.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:1592:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/recover-lower-nonfinite.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:1605:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/recover-no-integer.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
Evaluation error: headList: empty list
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/recover-extra-field.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:1681:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/recover-bytes-field.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
Type mismatch: unIData((B #00)) failed: expected I (integer), got major type 2 (bytestring)
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/recover-two-credentials.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:1274:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.cabol.uplc --arg "$(cat A/recover-missing-own-ref.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:1213:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat A/claim-accept.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat A/claim-upper-after.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat A/claim-upper-open-after.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat A/claim-upper-open-equal.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat A/claim-upper-nonfinite.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat A/recover-then-hash.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat A/recover-lower-equal.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat A/recover-lower-open-equal.arg)"
pluc --timeout 10 P/unit.clog.uplc --arg "$(cat A/recover-lower-nonfinite.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.clog.uplc:512:70: Evaluation error: Encountered error term
```

#### Additional discriminators

Commands:

```sh
B/cabol compile P/cabol-local-asset-operand.cabol -o P/local-asset.uplc
```

Exit: `0`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
CPS optimizations: 156 substitutions
Wrote /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/local-asset.uplc
```

Commands:

```sh
pluc --timeout 10 P/local-asset.uplc --arg "$(cat P/claim-accept.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
Type mismatch: Expected data constant
```

Commands:

```sh
B/karda check P/karda-missing-redeemers.karda
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
KARD-E2902 line 3, column 14-line 3, column 30: unknown TxInfo view `ctx[`tx;`redeemers]`: the declared TxInfo views are TxInfo.signatories, TxInfo.validity.from, TxInfo.validity.to, TxInfo.mint.asset, TxInfo.mint.count_at, TxInfo.mint.count; unknown keys fail checking and there is no fallback to a global name (KRD-06)
```

Commands:

```sh
pluc --trace --timeout 10 P/unit.cabol.uplc --arg "$(cat P/claim-upper-nonfinite.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:993:69: Evaluation error: Encountered error term
```

Commands:

```sh
pluc --trace --timeout 10 P/unit.cabol.uplc --arg "$(cat P/recover-lower-nonfinite.arg)"
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/unit.cabol.uplc:1605:69: Evaluation error: Encountered error term
```

Commands:

```sh
B/pascard parse P/pascard-legal-fields-empty.pascard
```

Exit: `1`.

stdout: empty.

stderr (exact bytes, including final newline):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cc0125-r2-probes/pascard-legal-fields-empty.pascard:38:1: error: [PASC-P5-E012] wrong canonical v2 statement shape
```



## Ledger proposal check — what may be applied as it is

`P/ledger-check.json` records the independent hash/key-set/exit/diagnostic comparisons. All five proposed coverage rows have the exact same 18-key set as existing rows (15 common keys plus already-existing optional note/revision/t22_normalized); no new coverage key is introduced. All parse_exit and parse_state fields match their actual lane route. All five diagnostic fields match after the existing PasCard path normalization.

| Proposed coverage row | artifact_sha256 verified | state / route result | Apply-as-is ruling |
|---|---|---|---|
| adabasic | `2c6aa4c0dce833d3986cbb9d88cfb45564af99acb991d11d64c4a7120e1a1fde` | accepted / parse 0, parsed-clean | Entire proposed pending row is valid as-is. |
| cabol | `5d7cb486c76cd383f949763ac19795a9b943762c83900ec628aabeb29a381b48` | accepted / parse 0, parsed-clean | Every proposed field is valid as-is, including note; completion of its package awaits F-R2-01. Do not rewrite/hash the source for that prose fix. |
| cardalog | `83a12ae209d884f90e11331e71c015e7d5b74b2903ad671b3f76379a259a8c3d` | accepted / check 0, parsed-clean | Every field **except note** is valid as-is. Replace only the sentence identified in F-R2-02 before applying the complete row. |
| karda | `3619501160eba2b848cd05b5a8313c7606f3534ac53ce75afa146751479179ed` | recorded-gap / check 1, parse-rejected-route-prelock | Entire proposed pending row is valid as-is; exact blocker note is supported. |
| pascard | `02dc80ae8ff33c9f4058314715b528aefdd9a451c495fc9a994ce93d1563d620` | recorded-gap / parse 1, parse-rejected-route-prelock | Entire proposed pending row is valid as-is; exact blocker note is supported. |

“Pending row” preserves the proposal's queued/empty review fields; that is not the final review-log entry. The controller records the independent verdict and reviewer when integrating reviewed work. This dossier does not authorize marking the **unit** ACCEPT before its two corrections. No ledger was modified here.

J's `catalogue_map.notes_append` and `dispositions.note_append` are supported as-is as append operations, with all the change_* flags false. Preserve the existing values of disposition/catalogue_disposition, source, source_sha256, reason, unit_id, and all t26/t27 fields. J's no-add-row `units_jsonl` action and its 171-row/selected/unique-contract facts are correct. Do not interpret the proposed coverage state as changing the whole Head.hs row to selected.

## Required changes

Exactly two changes. Do not change any of the five artifact source/header files, SOURCE.md, their hashes, compiler code, or the whole-row dispositions to close this review.

1. **F-R2-01 — `U/LIMITATIONS.md:54`, CABOL diagnostic/trace description.** Replace this exact span:

   > Isolation is one changed field and, where they differ, the UPLC site. The program emits one reason per case. The source traces D02 and then D01 on a non-finite upper bound, and D03 and then D04 on a non-finite lower bound. This program stops at the first reason.

   with:

   > Isolation is one changed field and, where they differ, the UPLC site. Each reached REJECT statement aborts at an error term; its reason text is not emitted by the generated UPLC. The source traces D02 and then D01 on a non-finite upper bound, and D03 and then D04 on a non-finite lower bound. This program aborts at the first failed check and does not reproduce that trace sequence.

   The replacement preserves the control-flow account and states what actually reaches PluC. The earlier “pluc does not print the REJECT reason text” sentence can stay: it is consistent with this more precise account. Evidence: fresh UPLC has no trace builtin/reason constants; `pluc --trace` outputs above; source `:173,180,224-231`. This is a documentation-only correction. All CABOL source checks tested here already pass.

2. **F-R2-02 — `J:94`, the CardaLog coverage row's `note` string.** Replace only:

   > Separate fence modules accept at the equality boundary and reject past it, and they still accept a fielded Claim and an extra-field Increment wrapper.

   with:

   > The upper-fence module accepts a raw finite upper payload equal to the deadline and rejects a greater payload; the lower-fence module accepts only a raw finite lower payload strictly greater than the deadline and rejects equality. Both ignore closure and reject non-finite bounds. The upper-fence module still accepts a fielded Claim and an extra-field Increment wrapper; those are probe results, not acceptance by the unit artifact.

   Everything else in that row stays as proposed. Evidence: source `:172,179`; `.clog:51-70`; independent and replay fence runs; `U/VERIFICATION.md:119-129`. This sharpens the proposal to match its already-correct detailed verification. The CardaLog artifact is already acceptable.

AdaBasic, Karda and PasCard need no fix. CardaLog needs only its proposal-note edit. CABOL needs only its shared LIMITATIONS prose edit. Reuse these unchanged compiler/runtime results for that bounded correction round; no rebuild or new semantic implementation is required.

## What I did not check

- No dune, lake, compiler build, broad suite/corpus campaign, deployment, ledger submission, push, or commit. Only this dossier and files under P were written. No artifact, source, authority, author's proof file, or ledger was modified.
- No execution of the original Aiken validator, other Hydra validators, Head.hs/KZG, off-chain observers, or balanced ledger transactions. Synthetic ScriptContexts discriminate the emitted scripts' logic; they are not claimed as submitted transactions.
- No complete Recover sorting/hashing implementation, proof that all such algorithms are impossible, or full source equivalence for any posture. Available serialization/append/SHA controls are positive evidence for those primitives, not the missing algorithm.
- No independent rebuild/provenance attestation of supplied bin2 binaries. The user supplied them and prohibited builds; observations here are about those exact files.
- The author's earlier-binary I-DATA history is explicitly labeled history in LIMITATIONS:84 and was not requalified as bin2 evidence. It is not used to justify the current Recover posture.
- My exploratory inner tags 7/9 produced PluC constructor-decoding errors before a valid Claim result. A standalone `unConstrData` control reproduces the tag-7 `invalid tag 1280` error while tag 0 and tag 3 work (`P/high-tag-control.json`). Those exploratory results are retained in `P/exploratory-high-inner-tag-runs.json`; they establish an evaluator-control limitation, not an extra CABOL tag check. The main independent controls use tags 0/3. General high-tag evaluator behavior was not repaired or fully qualified.
- Historical accepted rows and their conventions were read through round 1 and the current registers; I did not requalify unrelated corpus artifacts or the retained KZG findings.
