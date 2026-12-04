# SOURCE — CU-232-purus-example-contracts

- **Corpus row id:** CC-0232
- **Contract:** Purus example contracts
- **Category / wave:** Example collection / W6
- **Source repo (upstream):** mlabs-haskell/purus
- **Pinned commit:** f4d50126ecccb92cf4d939f0c0a18dc5294c4692
- **Source path:** tests/purus/passing/CoreFn/Validator/Validator.purs
- **Source sha256:** c11d93549ec4e9e8d35df314b1d9a4bbf4b228f703a44e1f4e35dea84ab80b7d
- **License:** BSD-3-Clause
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W6 (T-19 selection: waves/W6-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-232-purus-example-contracts/CU-232-purus-example-contracts.cabol
- Purpose (header): Idiomatic cabol translation of the purus test validator (Validator.purs:39-53): accept iff the transaction's signatories include a fixed pubkey hash, hardcoded at authoring time as PubKeyHash (encodeUtf8 "woop"); datum and redeemer ignored. Rendered as the single leg VALIDATE SIGNATURE OF WS-PKH USING TX-INFO OF SCRIPT-CONTEXT under the locked tagged LINKAGE (spending, SPENDING-INFO TAG 1).
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-232-purus-example-contracts/CU-232-purus-example-contracts.pascard
- Purpose (header): Purus (PureScript-to-Plutus) CoreFn compiler-test validator: admit a spend iff the transaction's signatory set contains the pinned key PubKeyHash (encodeUtf8 "woop") (Validator.purs:50-53 via equalsPKH:39-40 and validateIfSignedBy:42-48); datum and redeemer ignored. Rendered as the single guard require Context.Tx.SignedBy(owner) under PAS-17 shell 2 (CU-019/CU-169 arrangement).
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-232-purus-example-contracts/CU-232-purus-example-contracts.abas
- Purpose (header): Idiomatic locked-surface AdaBasic render of the Purus CoreFn signature validator (Validator.purs): a spending validator whose whole policy is that the transaction be signed by the configured key, translated as `REQUIRE SpendDatum.RequiredSigner IN Ctx.Signers` under `CONTRACT FamilyPurusSignatureValidator / TARGET PlutusV3 / USES SignerDatumV1`, with the module-pinned key relocated to the datum and the full provenance/limitation disclosure in the artifact's apostrophe comment block.
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-232-purus-example-contracts/CU-232-purus-example-contracts.karda
- Purpose (header): Idiomatic locked-surface karda translation of the CU-232 Purus CoreFn test validator (mlabs-haskell/purus f4d50126, Validator.purs, sha256-verified this session): a spending validator whose whole policy is one signer leg, translated as a guard-clause require over the checked TxInfo signatory list, with the pinned key relocated to the datum per KRD-19(3) and every gap disclosed in the slash-comment header.
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-232-purus-example-contracts/CU-232-purus-example-contracts.clog
- Purpose (header): Idiomatic CardaLog translation of the Purus CoreFn test validator (mlabs-haskell/purus @ f4d50126, Validator.purs): a spending entry `signed_spend/1` that accepts iff the transaction's signatory set contains the pinned key — the whole source policy `anyList (equalsPKH pkh) signatories` (purs:42-53), with datum and redeemer ignored as in the source (`_ _`, purs:43). Purpose spending is inferred from the three-positional-BuiltinData shape (CU-148 posture, disclosed).
- Provenance verified by lane: yes
