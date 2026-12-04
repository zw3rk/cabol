# SOURCE — CU-226-bifrost-bridge

- **Corpus row id:** CC-0226
- **Contract:** Bifrost bridge
- **Category / wave:** Bridge / interoperability / W7 (makeup)
- **License situation:** per campaign law (see units.jsonl)
- **Source repo (upstream):** FluidTokens/ft-bifrost-bridge
- **Pinned commit:** 3a6f29eb7c3458a73b67df632d263d2be902760e
- **Source path:** onchain/validators/bitcoin/peg-in.ak
- **Source sha256:** 68a46ce29155f1074b12a138c65ece05b50e79533fa0c57264c82c273ee974c6
- **License:** unknown
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W7 makeup (T-28 resolution; waves/W7-makeup-selection.md). Controller pre-resolved and
hash-verified provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.cabol
- Purpose (header): minting+withdrawal+spending
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.pascard
- Purpose (header): minting+rewarding+spending (one Aiken multi-purpose validator, peg-in.ak:95-524; the artifact renders the withdraw handler - the rewarding script whose CompletePegIn leg mints the bridged fBTC and whose Close leg burns dead requests - under the clauseless shell with the purpose in header only, gap 13, never swapped to spending; mint and spend handlers are the disclosed dropped alternative)
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.abas
- Purpose (header): minting/rewarding/spending (multi-purpose; built as spending) — the source validator peg_in_validator (peg-in.ak:95-98) declares mint (:99), withdraw (:214) and spend (:499) endpoints plus an else-fail fallback (:521-523); purpose preserved in the header, rendered on the only sanctioned boundary (SPENDING, LD-A3).
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.karda
- Purpose (header): minting/spending/withdrawing — one tri-purpose validator (mint peg-in.ak:99, withdraw :214, spend :499); no entry registered
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.clog
- Purpose (header): minting+withdrawal+spending — the source is ONE Aiken tri-purpose validator (mint handler :99-212, withdraw :214-497, spend :499-519, else-fail :521-523); purpose preserved in header declaration order, never swapped. No purpose constructor is instantiated in code: the corpus sweep (this session, 138 artifacts) shows 197/197 purpose-bearing code lines are spending_script; minting/withdrawal heads are unattested (CU-084/CU-083 records), and with no clause there is no head (CU-229 record).
- Provenance verified by lane: yes
