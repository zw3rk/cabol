# SOURCE — CU-169-marlowe-example-zero-coupon-bond

- **Corpus row id:** CC-0169
- **Contract:** Marlowe example — Zero-coupon bond
- **Category / wave:** Zero-coupon bond / W6
- **Source repo (upstream):** marlowe-lang/marlowe-cardano
- **Pinned commit:** 99f432d8ef9dbd1b52b7fa089254de15913b490f
- **Source path:** marlowe-cli/test/inline/role-based/cli/zero-coupon-bond.yaml
- **Source sha256:** f805644888afc632519762767d1f8db6135593b85ca4f26decb4e95132fa7d6a
- **License:** Apache-2.0
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W6 (T-19 selection: waves/W6-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.cabol
- Purpose (header): Model translation of the Marlowe zero-coupon bond (zero-coupon-bond.yaml, CC-0169) into a CABOL spending state-machine validator under the locked surface: the embedded When/Case/timeout tree becomes a two-state machine with two deposit arms played per the pinned Marlowe reference semantics (keyed fail-closed payout pins) and decision-exact timeout-close arms.
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.pascard
- Purpose (header): W6 Marlowe/formal wave: idiomatic pascard translation of the Marlowe zero-coupon bond example (marlowe-cli inline role-based CLI test, row CC-0169, sha256 verified this session: f805644888afc632…a7d6a) under the locked surface — the embedded when/deposit/pay/timeout contract rendered as a PAS-17(2) shell-2 spending validator dispatching the two deposit arms.
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.abas
- Purpose (header): W6 model-translation track: the Marlowe zero-coupon bond (lender role deposits 50 ADA principal, paid to borrower; borrower role deposits 53 ADA principal+interest before a second timeout, paid to lender; both Whens close on timeout) rendered as a locked-surface AdaBasic spending stand-in; both deposit classes fail closed.
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.karda
- Purpose (header): spending
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.clog
- Purpose (header): Model translation of the Marlowe zero-coupon bond (marlowe-cli inline role-based test, CC-0169): the embedded two-stage contract (lender role deposits 50 ADA principal, paid onward to the borrower role; borrower role deposits 53 ADA principal+interest, paid back to the lender role; both timeouts fall to close) rendered as a spending-validator Horn program under the locked CardaLog surface.
- Provenance verified by lane: yes
