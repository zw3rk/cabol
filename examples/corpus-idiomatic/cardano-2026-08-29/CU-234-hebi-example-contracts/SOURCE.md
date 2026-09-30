# SOURCE — CU-234-hebi-example-contracts

- **Corpus row id:** CC-0234
- **Contract:** Hebi example contracts
- **Category / wave:** Example collection / W6
- **Source repo (upstream):** OpShin/hebi
- **Pinned commit:** c598196f2d20b5a053d1a0dedd7e551d74299cac
- **Source path:** examples/smart_contracts/marketplace.py
- **Source sha256:** ebaae625d64a05462eab193a6cfc6c2dac5156aa6e67779dc6625b4c300b4ebe
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W6 (T-19 selection: waves/W6-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.cabol
- Purpose (header): Idiomatic cabol translation of the OpShin/hebi marketplace example (fixed-price listing escrow; Buying pays the vendor, Unlist withdraws with owner signature) under the locked surface. Contract CU-234-HEBI-MARKETPLACE, 194 lines, artifact sha256 f68e46a95d1ff7e235e5299d9377b97c61b368bd964ce2b897d14e7ed901f0b1. Modeled on accepted CU-105 (same subject from OpShin/opshin); banner grounds the hebi-specific facts (api_v2 shapes, typed entrypoint) with file:line cites; gaps and posture recorded in-banner per CBL-26/CBL-28 for controller LIMITATIONS assembly.
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.pascard
- Purpose (header): spending
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.abas
- Purpose (header): Translated the pinned Hebi marketplace validator (OpShin/hebi c598196, examples/smart_contracts/marketplace.py) into idiomatic locked-surface adabasic. `shasum -a 256` on the local source returned ebaae625…b4ebe, matching the ask's pre-verified value exactly (ran as the first command of this ask; source read in full, never executed). Authorities read before writing: sections/adabasic.md including the binding v1.1 additions (ABA-01..ABA-24), locked fixture family_vesting_claim.abas, Phase 8 LD-A2/LD-A3/LD-A4, and precedent artifacts CU-105 (opshin marketplace, the direct sibling shape), W6 siblings CU-231/232/233 (wave header/lane-id conventions). Artifact follows CU-105's accepted disposition with hebi-specific corrections: the hebi validator takes typed datum/redeemer parameters and calls no check_integrity (diff-verified this session against OpShin/opshin 8708177 marketplace.py). Posture: Buy leg ABA-22(b) fail-closed REJECT; Unlist leg ABA-22(a) expressible subset; net acceptance relation stated in the artifact header (neither weaker nor stronger overall: Buy strictly stronger, Unlist strictly weaker).
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.karda
- Purpose (header): Locked-surface karda translation of the hebi marketplace listing validator (OpShin/hebi c598196f, examples/smart_contracts/marketplace.py, sha256 ebaae625… verified this session via `shasum -a 256`, output equaled the ask's value exactly). One contract UTxO holds a Listing datum (price/vendor/owner); the artifact states the Unlist owner-signature leg as a redeemer-blind spending policy (CU-021/CU-011 disposition, the accepted CU-105 same-contract twin's mapping with hebi line numbers), drops the inexpressible legs as recorded gaps, and states the net acceptance relation (KRD-17).
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.clog
- Purpose (header): spending
- Provenance verified by lane: yes
