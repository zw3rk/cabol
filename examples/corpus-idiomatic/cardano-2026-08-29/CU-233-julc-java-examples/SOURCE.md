# SOURCE — CU-233-julc-java-examples

- **Corpus row id:** CC-0233
- **Contract:** JuLC Java examples
- **Category / wave:** Example collection / W6
- **Source repo (upstream):** bloxbean/julc
- **Pinned commit:** 4401b1a81e67e9e01e6f32c3a3fd5d08802d7db6
- **Source path:** julc-playground/src/main/resources/examples/VestingValidator.java
- **Source sha256:** 8e95f696d3ac5b7d76862c42ce1304b2931c9577be7f578a4cebf6dfb3f74fb5
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W6 (T-19 selection: waves/W6-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.cabol
- Purpose (header): W6 cabol cell for CU-233: the bloxbean/julc playground VestingValidator.java (@SpendingValidator, sha256 8e95f696…4fb5 verified this ask) translated to the locked cabol surface. The source's whole on-chain policy is one signer leg — signedBy(getTxInfo(ctx), datum.beneficiary) — so the artifact is the locked tagged-LINKAGE decode plus a single VALIDATE SIGNATURE OF leg under an OMITTED guard, with the dead deadline helper and the CBL-28 net acceptance relation disclosed in the banner.
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.pascard
- Purpose (header): Idiomatic pascard translation of the JuLC (bloxbean/julc) playground VestingValidator.java spending validator under the locked surface: a datum-carried beneficiary signature gate whose datum also carries an unread deadline (the source's isPastDeadline helper is dead code, never called by the entrypoint). Shell 2 of PAS-17 (params-before-purpose, CU-112 vesting arrangement), W6 corpus wave, row CC-0233.
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.abas
- Purpose (header): Idiomatic locked-surface adabasic rendering of the pinned bloxbean/julc playground VestingValidator.java (MIT): a spending validator whose sole policy leg is that the spending transaction be signed by the beneficiary payment-key-hash named in the decoded datum. Source hash verified this ask with shasum -a 256 (matches 8e95f696d3ac5b7d76862c42ce1304b2931c9577be7f578a4cebf6dfb3f74fb5).
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.karda
- Purpose (header): Idiomatic karda translation of the JuLC playground VestingValidator.java (bloxbean/julc @ 4401b1a81e67) under the locked FC01 surface (KRD-01..KRD-19). The source's effective policy — accept iff the datum-carried beneficiary key hash is among the transaction signatories (signedBy, ContextsLib.java:107-117) — becomes one require guard + 1b in vestingLogic, composed via PlutusV3.spendingValidator over the imported VestingDatumV1.VestingDatum module and registered with exportValidator. The dead isPastDeadline helper (source:7-9, never called) drops with disclosure; deliberately no deadline guard is added, matching the same-unit pascard sibling so the unit tells one policy story. Source sha256 verified this session via shasum -a 256; corpus code read/hashed only, never executed.
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.clog
- Purpose (header): spending
- Provenance verified by lane: yes
