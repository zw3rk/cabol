# Verification — CU-125-hydra-on-chain-scripts

- date: 2026-10-13
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- Round 1 of this unit was rejected by gpt-6.1-sol (commit 400412c14, dossier `lode/critical-review/residual-closure-rc/cc0125/REVIEW.md`). Reviewer fields on the five artifacts stay `queued`. This note does not self-accept.
- A route exit is the mechanical result of that command. Exit 0 does not by itself set the corpus state to accepted. Exit 1 does not by itself set it to recorded-gap. The proposed state for each language is in the last section, and it follows the dossier's per-language ruling together with the round-2 runs below.

Artifact sha256 (`shasum -a 256` of the five files in this directory):

- adabasic `2c6aa4c0dce833d3986cbb9d88cfb45564af99acb991d11d64c4a7120e1a1fde` (unchanged from round 1)
- cabol `5d7cb486c76cd383f949763ac19795a9b943762c83900ec628aabeb29a381b48`
- cardalog `83a12ae209d884f90e11331e71c015e7d5b74b2903ad671b3f76379a259a8c3d`
- karda `3619501160eba2b848cd05b5a8313c7606f3534ac53ce75afa146751479179ed`
- pascard `02dc80ae8ff33c9f4058314715b528aefdd9a451c495fc9a994ce93d1563d620`

Round-2 binaries, used for every command in the round-2 section:

`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin2/`

`pluc` is the evaluator on `PATH`. Captures are under `.../scratchpad/takeover/grok/cc0125/r2/`.

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-125-hydra-on-chain-scripts --levels default,O1` (approved pluc)
- exit: 0
- mechanical state: 53-row wire battery PASS at default and -O1 with dflt/O1 agreement (19 accept/accept-original, 34 reject-original, 0 gap)
- diagnostic: contract CU-125-HYDRA-ON-CHAIN-SCRIPTS compiles clean at default and -O1

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard parse`, `check` and `compile` (default and -O1) exit 0. Battery r37-batteries/CU-125.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 53 rows (19 accepts, 34 rejects, e.g. rows acc-claim-honest and acc-recover-commits-sorted-by-reference accept, rows rej-claim-after-deadline and rej-recover-outputs-in-datum-order reject), default and -O1 agree on every row. Log: r37-batteries/CU-125.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 1
- (retired form, superseded w3d3) mechanical state: parse-rejected-route-prelock
- (retired form, superseded w3d3) diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.pascard:44:12: error: [PASC-P5-E010] expected a type name
- (retired form, superseded w3d3) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-2.json CU-125-hydra-on-chain-scripts: original never compiled (PASC-P5-E010 on BASE at 44:12, self-documented in the artifact header), so the verdict rule is vacuous; the rewrite is the first compiling version. HEAD artifact evaluates the documented accept-all-under-spending on all 9 contexts at default and -O1 (pinned pluc): spending rows accept, other purposes reject.
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-125.prefail value-proves the pre-r27 form fail-open (bare accept admits late/boundless/unclaimed deposits and multi-recoveries the source rejects); located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (56:11), no artifact. R27 battery CU-125.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-125, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 53-row wire battery PASS with the approved pluc (19 accept/accept, 34 reject/reject, 0 disclosed; Wave 3d-3 re-expression)

## karda

- command: `karda check` and `karda compile` of the artifact at default and `-O 1` (built karda, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-125-hydra-on-chain-scripts`.
- exit: 0 at both levels; `ok`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-125-hydra-on-chain-scripts.json: 53 rows, every artifact verdict equals the original verdict and the pluc verdict at default and -O1 (53 MATCH + 0 DIFFs: 19 original accepts, 34 original rejects), claim FAITHFUL. The 12 former Recover accept DIFF rows now match.
- checker: `scripts/test/family/check_karda_corpus_records.py` (original-sha, wire cite deposit.ak:19-23, cites, counts) via the unit verifier.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: deposit/1 | clauses: 4

## Round 1 history (2026-10-13, `bin/*-8a40d44ae`)

The five captures below are the text that was in this file before the rejection. They describe the round-1 bytes. They are not descriptions of the current Karda, PasCard, CABOL, or CardaLog files. The AdaBasic file is unchanged; its round-2 rerun is in the next section. The round-1 sentence that treated route exit 0 as the proposed ledger state "accepted" is withdrawn.

### adabasic

- command: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin/adabasic-8a40d44ae parse /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.abas`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: HydraOnChainScripts | target: PlutusV3 | validators: 1 | validator 1: Deposit (purpose: SPENDING, body items: 1)

### cabol

- command: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin/cabol-8a40d44ae parse /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.cabol`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.cabol | Contract: CU-125-HYDRA-ON-CHAIN-SCRIPTS | Author: RC-CC0125-CABOL

### cardalog

- command: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin/cardalog-8a40d44ae check /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.clog`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: {"schema":"cardalog.locked.manifest.v1","route":"locked-surface","input_file":"/Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.clog","source_bytes":1409,"source_fingerprint":"d0088583ff60a11989af82b163b54e8f","library_fingerprint":"f4eab64a088dcd024d7be489f77eddaf","language_id":"cardalog","module":{"name":"cu125_hydra_on_chain_scripts","exports":["deposit/1"]},"imports":["cardano_plutus_v3"],"plutus":"v3","entry":"deposit/1","traversal_bounds":[],"declared_relations":["claim_increment/1","recover_outputs/1"],"declared_params":[],"aggregates":[],"clauses":2,"entry_clauses":2,"lowering":"general lowering (EP-F1 M2): check accepts; compile lowers the module"}

### karda

- command: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin/karda-8a40d44ae check /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.karda`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: ok: /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.karda | CPS optimizations: 7 substitutions | warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 47 levels (recommended max: 20) | warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 57 (consider optimizing) | warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 47 levels (recommended max: 20) | warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 57 (consider optimizing)

### pascard

- command: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin/pascard-8a40d44ae parse /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.pascard`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: HydraOnChainScripts | params: [Context] | body: [case]

Round-1 provenance sentence, kept as history: lane rc-cc0125 carved hydra-plutus/validators/deposit.ak out of catalogue row CC-0125. The five routes above exited 0 on the 8a40d44ae binaries. `cabol compile` of that round's .cabol exited 0 (179 substitutions). `adabasic check` of the .abas exited 0. Head.hs and the KZG fanout are not this unit. gpt-6.1-sol rejected that submission under the honesty class.

## Round 2 routes

`U` is `/Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts`. `B` is the bin2 directory above.

### adabasic (source unchanged)

- `B/adabasic parse U/CU-125-hydra-on-chain-scripts.abas` — exit 0. Stdout (`r2/abas-parse.out`): `contract: HydraOnChainScripts`, `target: PlutusV3`, `validators: 1`, `validator 1: Deposit (purpose: SPENDING, body items: 1)`. Stderr empty.
- `B/adabasic check` of the same file — exit 0. Stdout (`r2/abas-check.out`): `ok:` and the path. Stderr empty.
- `B/adabasic compile` of the same file — exit 1. Stderr (`r2/abas-compile.err`): `U/CU-125-hydra-on-chain-scripts.abas:18:1: error: [ABAS-LOWER] [ABAS-CTX-CORE] CONTEXT validator body must be WITH … SCRIPT, WITH DATUM, MATCH REDEEMER`.
- Inline-list control, not this artifact: `B/adabasic check r2/forms/abas-inline-list-upper.abas` exit 0, stdout `ok:` and the path (`r2/forms/abas-inline-list-upper-check.out`). `B/adabasic compile` of that file exit 1, `[ABAS-LOWER] [ABAS-VE-CORE]` on field "commits" (`r2/forms/abas-inline-list-upper-compile.err`).

### cabol

- `B/cabol parse U/CU-125-hydra-on-chain-scripts.cabol` — exit 0. Stdout (`r2/cabol-parse.out`): `Successfully parsed:` the path, `Contract: CU-125-HYDRA-ON-CHAIN-SCRIPTS`, `Author: RC-CC0125-CABOL`. Stderr empty.
- `B/cabol compile` of the same file `-o r2/unit.cabol.uplc` — exit 0. Stderr (`r2/cabol-compile.err`): `CPS optimizations: 153 substitutions` and `Wrote` that UPLC path.

pluc command, one per context, timeout 10 seconds:

`pluc --timeout 10 r2/unit.cabol.uplc --arg "$(cat r2/<case>.arg)"`

The transcript is `r2/cabol-pluc-log.txt`. Accept stdout is `(program 1.1.0 (con unit ()))`. Reject stdout is empty unless noted.

| case | exit | output |
| --- | --- | --- |
| claim-accept | 0 | `(program 1.1.0 (con unit ()))`, stderr `({cpu: 65232219 \| mem: 235022})` |
| claim-upper-open-equal | 0 | same unit and the same cpu/mem line |
| claim-upper-after | 1 | `r2/unit.cabol.uplc:161:69: Evaluation error: Encountered error term` |
| claim-upper-open-after | 1 | same site 161 |
| claim-upper-nonfinite | 1 | site 993, same error text |
| claim-no-head-token | 1 | site 211 |
| claim-wrong-quantity | 1 | site 211 |
| claim-with-field | 1 | site 1059 |
| claim-extra-wrapper | 1 | site 411 |
| claim-wrong-ref | 1 | site 376 |
| recover-then-hash | 1 | site 1272 |
| recover-lower-equal | 1 | site 1592 |
| recover-lower-open-equal | 1 | site 1592 |
| recover-lower-nonfinite | 1 | site 1605 |
| recover-no-integer | 1 | `Evaluation error: headList: empty list` |
| recover-extra-field | 1 | site 1681 |
| recover-bytes-field | 1 | `Type mismatch: unIData((B #00)) failed: expected I (integer), got major type 2 (bytestring)` |
| recover-two-credentials | 1 | site 1274 |
| recover-missing-own-ref | 1 | site 1213 |

Per-case stdout and stderr are `r2/<case>.pluc.out` and `r2/<case>.pluc.err`.

### cardalog

- `B/cardalog check U/CU-125-hydra-on-chain-scripts.clog` — exit 0. Stdout (`r2/clog-check.out`) is one JSON manifest: source_bytes 2670, source_fingerprint `fb1a5c6f62acee311bed5d2345733945`, library_fingerprint `f4eab64a088dcd024d7be489f77eddaf`, declared_relations `claim_increment/2`, `recover_outputs/1`, `source_lower_bound/2`, `source_upper_bound/2`, clauses 4, entry_clauses 2, lowering `general lowering (EP-F1 M2): check accepts; compile lowers the module`. Stderr empty.
- `B/cardalog compile` of the same file `-o r2/unit.clog.uplc` — exit 0. Stdout (`r2/clog-compile.out`): `stamp=[RESIDUAL-SC] ok`. Stderr (`r2/clog-compile.err`): `CPS optimizations: 15 substitutions`.
- `pluc --timeout 10 r2/unit.clog.uplc` on the nine contexts in `r2/clog-unit-pluc-log.txt` — every one exit 1, `r2/unit.clog.uplc:512:70: Evaluation error: Encountered error term`. The unit is evaluable and admits no solution on those contexts. That log does not show the fence boundary.
- Fence modules, same helper heads, no carriers. `B/cardalog check r2/clog-fence-upper.clog` exit 0 (`r2/clog-fence-upper-check.out`, clauses 2, `source_upper_bound/2`). `B/cardalog check r2/clog-fence-lower.clog` exit 0 (`r2/clog-fence-lower-check.out`, `source_lower_bound/2`). `B/cardalog compile` of each `-o r2/forms/clog-fence-*-recompile.uplc` exit 0: upper `CPS optimizations: 8 substitutions` and `stamp=[RESIDUAL-SC] ok`; lower 7 substitutions and the same stamp. `shasum -a 256` of each recompile matches the evaluated `r2/clog-fence-upper.uplc` (`4c64ea17c6862fb16324557bf1b9d0bbef53ec8d83d84dc0d46f7646b742378b`) and `r2/clog-fence-lower.uplc` (`c996905ed03085de1e9c1ad47d7ced3a5f7bea4d52f72a0fedd3f10406314107`).
- Fence pluc, same `--timeout 10` and `--arg` form, program `r2/clog-fence-upper.uplc` or `r2/clog-fence-lower.uplc`:

| case | exit | output |
| --- | --- | --- |
| upper equal (claim-accept arg) | 0 | `(program 1.1.0 (con unit ()))`, `({cpu: 29372090 \| mem: 111270})` (`r2/upper-equal.out`, `r2/upper-equal.err`) |
| upper open equal | 0 | same unit (`r2/upper-open-equal.out`) |
| upper after | 1 | `clog-fence-upper.uplc:272:68: Evaluation error: Encountered error term` |
| upper open after | 1 | same site 272 |
| upper non-finite | 1 | same site 272 |
| upper Claim with a field | 0 | unit (`r2/upper-claim-field.out`) |
| upper extra Increment field | 0 | unit (`r2/upper-extra-wrapper.out`) |
| lower after (recover-then-hash arg) | 0 | unit, `({cpu: 27672807 \| mem: 103907})` (`r2/lower-after.out`, `r2/lower-after.err`) |
| lower equal | 1 | `clog-fence-lower.uplc:242:68` |
| lower open equal | 1 | same site 242 |
| lower non-finite | 1 | same site 242 |

### karda

- `B/karda check U/CU-125-hydra-on-chain-scripts.karda` — exit 1. Stdout empty (`r2/karda-check.out`). Stderr (`r2/karda-check.err`): `karda vector: empty`. No `KARD-E2400` prefix on this compiler.

### pascard

Three separate commands on `U/CU-125-hydra-on-chain-scripts.pascard`:

- `B/pascard parse` — exit 1. Stdout empty. Stderr (`r2/pascard-parse.err`): `…pascard:44:12: error: [PASC-P5-E010] expected a type name`.
- `B/pascard check` — exit 1. Stdout empty. Stderr (`r2/pascard-check.err`): `fail:` and the path, then the same `:44:12` E010 line.
- `B/pascard compile` of the same file `-o r2/unit.pascard.uplc` — exit 1. Stdout empty. Stderr (`r2/pascard-compile.err`): the same `:44:12` E010 line. No UPLC was produced as a successful compile.

## Proposed corpus state

Reviewer stays `queued` on every row. Round-1 verdict remains REJECT by gpt-6.1-sol. These are the states this round proposes, not an acceptance.

| language | proposed state | note |
| --- | --- | --- |
| adabasic | accepted | Reject-all posture. Parse and check exit 0. Compile is refused ABAS-CTX-CORE. Not deployment-ready. Omissions in LIMITATIONS.md. |
| cardalog | accepted | Both raw fences and the head id are in the checked module. Authorization and the hash stay no-solution carriers. The unit evaluation does not admit a solution; the fence probes show the equality boundary. |
| cabol | accepted | Claim accepts the source-shaped control and rejects the carried checks that were evaluated. Recover never accepts; the hash is not computed. |
| karda | recorded-gap | Comment-only file. Route refusal `karda vector: empty`. Blocking forms: no three-field Hydra datum module, no input-value or redeemer-map view, no payment-credential census, no sorted commit/output hash. |
| pascard | recorded-gap | Canonical datum refused PASC-P5-E010 at commits: List. No signer. Blocking forms: ByteArray and List are not canonical field types, there is no input walk, and there is no sorted-hash requirement. |

## Ledger

The proposal file is `.../scratchpad/takeover/grok/cc0125/CC-0125-ledger-proposal-r2.json`. It does not change the CC-0125 catalogue-map row or the dispositions row off `deferred-capability-gap-kzg-layer2`, and it does not add a `units.jsonl` row. `units.jsonl` has 171 rows, every disposition is `selected`, and `contract_id` is unique. Notes that say "split at wave selection" (for example CC-0019) stay inside that one selected row. There is no precedent here for a second unit under one contract_id, or for a deferred catalogue row with a selected child unit. The smallest addition the existing rows allow is a cross-reference in the CC-0125 notes plus the five coverage rows in the proposal.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda, pascard blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## Lane 90 r18 provenance

- 2026-11-22 (lane l90-r18-cu-125-karda): locked rewrite — spendingValidator host with the DepositDatumV1 import. Route: `dune exec karda -- check` exit 1 with the located `KARD-E2810 line 85 ... unknown datum module `DepositDatumV1`` (was exit 1, `karda vector: empty`). Claim legs as code behind the import refusal; Recover, redeemer dispatch, input-value/redeemer-map views and the hash are contract prose. State stays recorded-gap.
