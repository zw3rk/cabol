# Verification — CU-125-hydra-on-chain-scripts

- date: 2026-10-13
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: exit 0 on the language route is parsed-clean and the proposed ledger state is accepted; a nonzero route exit is parse-rejected-route-prelock. Reviewer stays queued.

## adabasic

- command: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin/adabasic-8a40d44ae parse /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.abas`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: HydraOnChainScripts | target: PlutusV3 | validators: 1 | validator 1: Deposit (purpose: SPENDING, body items: 1)

## cabol

- command: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin/cabol-8a40d44ae parse /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.cabol`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.cabol | Contract: CU-125-HYDRA-ON-CHAIN-SCRIPTS | Author: RC-CC0125-CABOL

## cardalog

- command: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin/cardalog-8a40d44ae check /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.clog`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: {"schema":"cardalog.locked.manifest.v1","route":"locked-surface","input_file":"/Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.clog","source_bytes":1409,"source_fingerprint":"d0088583ff60a11989af82b163b54e8f","library_fingerprint":"f4eab64a088dcd024d7be489f77eddaf","language_id":"cardalog","module":{"name":"cu125_hydra_on_chain_scripts","exports":["deposit/1"]},"imports":["cardano_plutus_v3"],"plutus":"v3","entry":"deposit/1","traversal_bounds":[],"declared_relations":["claim_increment/1","recover_outputs/1"],"declared_params":[],"aggregates":[],"clauses":2,"entry_clauses":2,"lowering":"general lowering (EP-F1 M2): check accepts; compile lowers the module"}

## karda

- command: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin/karda-8a40d44ae check /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.karda`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: ok: /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.karda | CPS optimizations: 7 substitutions | warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 47 levels (recommended max: 20) | warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 57 (consider optimizing) | warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 47 levels (recommended max: 20) | warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 57 (consider optimizing)

## pascard

- command: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin/pascard-8a40d44ae parse /Users/angerman/Projects/zw3rk/cabol-cc0125/examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.pascard`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: HydraOnChainScripts | params: [Context] | body: [case]

## RC CC-0125 provenance

- 2026-10-13: lane rc-cc0125 carved hydra-plutus/validators/deposit.ak out of catalogue row CC-0125 into CU-125-hydra-on-chain-scripts. The five routes above exited 0 on the 8a40d44ae binaries. `cabol compile` of the same .cabol exited 0 (179 substitutions). `adabasic check` of the same .abas exited 0. Head.hs and the KZG fanout are not this unit.
