# SOURCE — CU-165-plinth-plutarch-comparison-sundaeswap-nf

- **Corpus row id:** CC-0165
- **Contract:** Plinth–Plutarch comparison — SundaeSwap NFT / minting
- **Category / wave:** Protocol NFT minting / W7 (makeup)
- **License situation:** per campaign law (see units.jsonl)
- **Source repo (upstream):** seungheonoh/plinth-plutarch-comparison
- **Pinned commit:** e21532661107f5d4feb380f9b1dcdf3ddb3b023f
- **Source path:** src/Settings/Contracts/Settings.hs
- **Source sha256:** b99020a6d45abd1c1330602d1822e06848607a8218dcfe4cc59db288d26a2e34
- **License:** BSD-3-Clause
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W7 makeup (T-28 resolution; waves/W7-makeup-selection.md). Controller pre-resolved and
hash-verified provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.cabol
- Purpose (header): Protocol settings NFT minting (the corpus row's SundaeSwap settings-NFT subject): the minting entry of the source's dual-purpose settings validator — mints exactly one 'settings' token at +1 under the own policy, requires the boot UTxO to be consumed, and requires a settings-script output carrying an inline datum. The spending (admin-update) arm is the disclosed dropped alternative per the CU-092/CU-062 dual-purpose rule; header purpose token records both (spending+minting, source dispatch order).
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.pascard
- Purpose (header): spending/minting — mkSettingsValidator (:408-422) dispatches on ScriptInfo: PMintingScript → psettingsMintValidator (rendered here — the row's authorizing-NFT mint per README/T-27 subject) and PSpendingScript → psettingsValidator (disclosed, unrendered); never swapped
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.abas
- Purpose (header): spending/minting (dual-purpose; built as spending)
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.karda
- Purpose (header): spending/minting (dual-purpose script: spending endpoint = settings-state admin updates behind per-field multisig gates; minting endpoint = one-shot settings NFT bootstrap from a boot UTxO). Purpose preserved, never swapped: the spending endpoint takes the locked spendingValidator entry; the minting endpoint records the gap and registers no entry.
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.clog
- Purpose (header): spending+minting — the single source entry mkSettingsValidator (Settings.hs:408-422) is genuinely dual-purpose: PSpendingScript drives the settings spend validator (411-418), PMintingScript the one-shot settings-NFT mint policy (419-421); preserved in source dispatch order per the CU-061 dual-purpose convention, never swapped.
- Provenance verified by lane: yes
