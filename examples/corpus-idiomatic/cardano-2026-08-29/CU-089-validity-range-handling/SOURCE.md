# SOURCE — CU-089-validity-range-handling

- **Corpus row id:** CC-0089
- **Contract:** Validity-range handling
- **Category / wave:** Validity interval / W0-candidate
- **Source repo (upstream):** Anastasia-Labs/aiken-design-patterns
- **Pinned commit:** dab059406035ed30a9464211822b1e5520d21cfc
- **Source path:** lib/aiken-design-patterns/validity-range-normalization.ak
- **Source sha256:** 6d8e3379285513c8d4458ea43538ecbe2d316755b70fcb9ae084bc56ca2cc5a9
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-23

Wave W1 (T-19 selection: waves/W1-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently.

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.abas
- Purpose (source): Source has NO script purpose: it is a pure Aiken library module (NormalizedTimeRange datatype + normalize_time_range function), confirmed by W1-selection.md:65,108. Header purpose: is filled 'none (pure library module; no validator or script purpose in source)'. The artifact's SPENDING CONTEXT is the locked surface's only sanctioned validator vehicle (ABA-20), not a purpose swap — none exists to swap.
- Provenance verified by lane: yes

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.cabol
- Purpose (source): Source is a pure library module (lib/aiken-design-patterns/validity-range-normalization.ak) with no validator and no script purpose; nothing swapped. The artifact wrapper is a disclosed CBL-29 subject choice on a spending boundary (TAG 1); the A1 purpose token records 'none (pure library; spending wrapper disclosed)'.
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.clog
- Purpose (source): spending-vehicle rendering of a purpose-less pure library module: validity-range normalization (NormalizedTimeRange datatype + total classifier over the tx validity range); the source states no script purpose, so none is preserved and the spending head is the disclosed artifact vehicle (CU-086/AdaBasic pattern)
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.karda
- Purpose (source): none — the source is a pure library module (validity-range normalization classifier), not a validator; it declares no script purpose. Header records 'purpose: none (library module -- no validator or script purpose in source)', consistent with the unit's pascard sibling (CU-089...pascard:50). No purpose swapped.
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.pascard
- Purpose (source): Source has NO script purpose: it is an Aiken library module (NormalizedTimeRange datatype + total pure classifier normalize_time_range over the tx's own ValidityRange; no validator, datum, redeemer, signer, deadline, or amounts). Purpose preserved as 'none (library module)' in the header; no purpose clause written (PAS-17 shell 1, clauseless); nothing swapped (PAS-03). Subject choice per PAS-20: the module renders as one entry program (no library/module form, PAS-15(1)); no alternative on-chain leg existed to drop. Closest precedent CU-084 (same repo/commit), which could pin spending from its source's own docs — this source pins nothing.
- Provenance verified by lane: yes
