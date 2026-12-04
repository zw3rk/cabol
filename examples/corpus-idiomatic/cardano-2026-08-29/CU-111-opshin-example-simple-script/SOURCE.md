# SOURCE — CU-111-opshin-example-simple-script

- **Corpus row id:** CC-0111
- **Contract:** OpShin example — Simple script
- **Category / wave:** Basic validation / tutorial / W1
- **Source repo (upstream):** OpShin/opshin
- **Pinned commit:** 870817746fecf13ac7d0bdea99ff3f35702c38ae
- **Source path:** examples/smart_contracts/simple_script.py
- **Source sha256:** 768babf1f304bae2d19f177fa380131e49123cc6ec31a001966aa8240cb4658c
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-23

Wave W1 (T-19 selection: waves/W1-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently.

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.abas
- Purpose (source): spending
- Provenance verified by lane: yes

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.cabol
- Purpose (source): spending — pinned from the source's own deployment comment (simple_script.py:111, 'to fully emulate simple script behaviour, compile with --force-three-params'), ARCHITECTURE.md:139-169 (the flag selects the datum+redeemer+context spending call shape), and the repo's binary_size_tracker.py:42-61 associating that flag with purpose 'spending'.
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.clog
- Purpose (source): Idiomatic locked-surface cardalog translation of OpShin's simple_script.py (native-script emulation). The source's Script parameter tree cannot be a variable, so the two expressible parameter forms render as deployment-extended relations (CU-019/CLG-19.3 pattern) under one purpose-agnostic entry validate_script/1: RequireSignature via tx_signer/2, RequireAfter via tx_validity_start/2 + From >= t; the four inexpressible forms (RequireBefore, AllOf, AnyOf, MOf) take the CLG-17(b) fail-closed posture with the net acceptance relation stated. No compiler/parser/build route was run (prohibited by the ask; controller verifies; A6 accepted-pending-route applies regardless per the style guide's HARNESS.md baseline).
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.karda
- Purpose (source): spending
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.pascard
- Purpose (source): spending — OpShin's default validator purpose for validator(script, context); preserved, never swapped. The source reads no spending datum and no redeemer.
- Provenance verified by lane: yes
