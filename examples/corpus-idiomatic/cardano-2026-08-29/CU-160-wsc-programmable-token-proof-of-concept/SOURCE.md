# SOURCE — CU-160-wsc-programmable-token-proof-of-concept

- **Corpus row id:** CC-0160
- **Contract:** WSC / programmable-token proof of concept
- **Category / wave:** Programmable tokens / W7 (makeup)
- **License situation:** per campaign law (see units.jsonl)
- **Source repo (upstream):** input-output-hk/wsc-poc
- **Pinned commit:** 2e815a1c034b33d7e06123fe2422e004d395fd28
- **Source path:** src/programmable-tokens-onchain/lib/SmartTokens/Contracts/ProgrammableLogicBase.hs
- **Source sha256:** 99b225e33aeed730dca64c8eb50c632dd50ba2704fda36bca0d720e08b79f51e
- **License:** unknown
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W7 makeup (T-28 resolution; waves/W7-makeup-selection.md). Controller pre-resolved and
hash-verified provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-160-wsc-programmable-token-proof-of-concept/CU-160-wsc-programmable-token-proof-of-concept.cabol
- Purpose (header): spending+rewarding (module's actual purposes). Declared subject: the spending base validator mkProgrammableLogicBase (SPENDING-INFO TAG 1, LD-C3); the two rewarding validators are recorded dropped alternatives.
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-160-wsc-programmable-token-proof-of-concept/CU-160-wsc-programmable-token-proof-of-concept.pascard
- Purpose (header): spending
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-160-wsc-programmable-token-proof-of-concept/CU-160-wsc-programmable-token-proof-of-concept.abas
- Purpose (header): spending/rewarding: the source module hosts three validators — mkProgrammableLogicBase (SPENDING base spend, ProgrammableLogicBase.hs:793-821) plus two withdraw-zero REWARDING stake validators, mkProgrammableLogicGlobal (:1283-1389, TransferAct) and mkProgrammableSeize (:1405-1446, SeizeAct clawback). Only the spending endpoint renders on the locked surface; the rewarding endpoints are recorded unrendered (no purpose swap).
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-160-wsc-programmable-token-proof-of-concept/CU-160-wsc-programmable-token-proof-of-concept.karda
- Purpose (header): spending+rewarding: base spending validator (mkProgrammableLogicBase) delegating via withdraw-zero to two rewarding stake validators (mkProgrammableLogicGlobal TransferAct, mkProgrammableSeize SeizeAct). Purpose preserved, never swapped; no entry registered under the locked surface.
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-160-wsc-programmable-token-proof-of-concept/CU-160-wsc-programmable-token-proof-of-concept.clog
- Purpose (header): spending/rewarding. The module hosts three validators of the WSC mini-ledger: the base spend mkProgrammableLogicBase (:793-821, spending; the exported entry) plus the two withdraw-zero rewarding stake validators it delegates to, mkProgrammableLogicGlobal (:1283-1389) and mkProgrammableSeize (:1405-1446), both self-checking pisRewardingScript (:1374, :1436). Only the base spend renders because the locked head schema has no rewarding purpose constructor (would-be withdraw_script/1, the CU-085/CU-083 record); re-heading them as spending would swap purposes. Purpose preserved, never swapped.
- Provenance verified by lane: yes
