# SOURCE — CU-231-pluto-assembler-examples

- **Corpus row id:** CC-0231
- **Contract:** Pluto assembler examples
- **Category / wave:** Low-level UPLC authoring / W6
- **Source repo (upstream):** Plutonomicon/pluto
- **Pinned commit:** e0b3263702329be09a636a16b64251b15f5e1590
- **Source path:** examples/contracts/sample/validator.pluto
- **Source sha256:** 98ce993ea539a6fed24bfcdb8ffd7607de97e8b27c58d768468d403a6cf20b74
- **License:** Apache-2.0
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W6 (T-19 selection: waves/W6-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.cabol
- Purpose (header): Idiomatic cabol rendering of the pluto assembler sample validator (the give/grab gift validator): a spending validator whose datum carries the beneficiary key hash and whose only policy leg is signatory-list membership, spelled with the locked VALIDATE SIGNATURE form (CONTRACT-ID CU-231-PLUTO-SAMPLE-VALIDATOR).
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.pascard
- Purpose (header): Idiomatic pascard rendering of the Plutonomicon/pluto assembler sample validator: a gift-style spending gate that admits a spend iff the transaction is signed by the datum-carried beneficiary PubKeyHash, with an ignored redeemer and no other constraint.
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.abas
- Purpose (header): Idiomatic locked-surface adabasic translation of the Plutonomicon/pluto assembler's sample validator (CC-0231): a signature-gated spend — the datum names the beneficiary PubKeyHash; the spending transaction must be signed by it. Rendered as CONTRACT FamilyPlutoSignerCheck / VALIDATOR Spend / SPENDING CONTEXT Ctx / DIM / REQUIRE SpendDatum.Beneficiary IN Ctx.Signers / ACCEPT (posture rung a, expressible-subset faithful).
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.karda
- Purpose (header): Idiomatic locked-surface karda translation of the Pluto assembler sample validator (the repo's sample gift contract): accept a spend iff the datum-carried beneficiary PubKeyHash is among the transaction signatories. Source hash verified this session (shasum -a 256 matched 98ce993e…20b74). The hand-assembled UPLC term collapses to one require guard over checked views; the source's own failure message is preserved verbatim; net acceptance relation stated as neither weaker nor stronger modulo the datum-encoding wrapper.
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.clog
- Purpose (header): Faithful locked-surface cardalog translation of the Pluto assembler sample validator (Plutonomicon/pluto e0b3263, examples/contracts/sample/validator.pluto, sha256 verified this session: matches 98ce993e...20b74). A gift/grab spending validator: accept iff the beneficiary PubKeyHash carried in the DATUM is a signatory of the spending transaction. The hand-rolled low-level UPLC prelude (Z combinator, list/product utilities, hasElem) has no policy of its own; its positional ctx-field-0/txInfo-field-7 decode maps onto the schema-checked clause head, its EqualsData signatory walk maps onto the imported tx_signer/2 relation with the fixture's traversal bound, and the explicit Error maps to no-solution rejection. Posture CLG-17 rung (a): one clause, net relation stated against the source (neither weaker nor stronger on the wrapped datum shape; strictly stronger on the source's bare datum encoding, disclosed as the CU-141 shape coarsening).
- Provenance verified by lane: yes
