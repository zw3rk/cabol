# SOURCE — CU-161-plinth-plutarch-comparison-smart-tokens-

- **Corpus row id:** CC-0161
- **Contract:** Plinth–Plutarch comparison — Smart Tokens / rewarding
- **Category / wave:** Programmable tokens / W7 (makeup)
- **License situation:** per campaign law (see units.jsonl)
- **Source repo (upstream):** seungheonoh/plinth-plutarch-comparison
- **Pinned commit:** e21532661107f5d4feb380f9b1dcdf3ddb3b023f
- **Source path:** src/SmartTokens/Contracts/ProgrammableLogicBase.hs
- **Source sha256:** 3720864b9d9365504baab5e9c40d5dadb6bd7d03df059811a951343f3a91d6a0
- **License:** BSD-3-Clause
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W7 makeup (T-28 resolution; waves/W7-makeup-selection.md). Controller pre-resolved and
hash-verified provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.cabol
- Purpose (header): rewarding — both source entry points run in the rewarding context; the global validator's TransferAct arm requires ScriptInfo constructor 2 (isRewardingScriptInfo, source:455,1125)
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.pascard
- Purpose (header): rewarding (mkProgrammableLogicGlobal demands the rewarding ScriptInfo constr 2 at :1125; mkProgrammableLogicBase is the withdraw-zero stake-credential check :1037-1058; no rewarding clause exists on this surface - gap 13 - so the clauseless shell carries the purpose in the header only, never swapped)
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.abas
- Purpose (header): rewarding
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.karda
- Purpose (header): rewarding (both source endpoints are rewarding validators; no locked combinator -- no entry registered)
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.clog
- Purpose (header): rewarding
- Provenance verified by lane: yes
