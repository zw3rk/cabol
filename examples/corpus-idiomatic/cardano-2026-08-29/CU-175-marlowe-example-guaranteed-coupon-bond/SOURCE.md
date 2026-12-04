# SOURCE — CU-175-marlowe-example-guaranteed-coupon-bond

- **Corpus row id:** CC-0175
- **Contract:** Marlowe example — Guaranteed coupon bond
- **Category / wave:** Coupon bond / W6
- **Source repo (upstream):** marlowe-lang/marlowe-cardano
- **Pinned commit:** 99f432d8ef9dbd1b52b7fa089254de15913b490f
- **Source path:** marlowe-cli/test/inline/role-based/cli/coupon-bond-guaranteed.yaml
- **Source sha256:** 4ee19fab42b15681e85e2164d5d3d13c66bb9f9891ec1732403edc86eb3b05d7
- **License:** Apache-2.0
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W6 (T-19 selection: waves/W6-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.cabol
- Purpose (header): Translate the pinned Marlowe guaranteed coupon bond (CC-0175, marlowe-cli inline role-based CLI yaml, sha256 verified 4ee19fab...b05d7) into an idiomatic locked-surface cabol spending validator: a five-state role-based bond machine where a guarantor fronts principal+3 coupons (62000000) into the lender's account, the lender disburses 50000000 to the borrower, the borrower pays two 4000000 coupons and a 54000000 final payment, every Party payout forwarded to the guarantor, and the T2 make-whole timeout refunds the guarantor if the lender never disburses.
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.pascard
- Purpose (header): Idiomatic pascard translation of the Marlowe guaranteed-coupon-bond example (CC-0175, marlowe-cli role-based driver coupon-bond-guaranteed.yaml, sha256 4ee19fab... verified by shasum -a 256 this session) under the locked surface: the Initialize-source contract (yaml:31-177) — a three-party guaranteed loan where the guarantor posts principal+3xinterest (62M) as escrow, the lender advances the 50M principal, and the borrower's two interest payments and final principal+interest pass through to the guarantor — rendered as one spending validator with a five-input redeemer ABI, datum-relocated role parties, and per-arm SignedBy + ValuePaidToAtLeast policies.
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.abas
- Purpose (header): Idiomatic locked-surface adabasic rendering of the Marlowe guaranteed coupon bond (CC-0175, Apache-2.0) as a fail-closed spending stand-in on the W6 model-translation track, with full provenance, verified V1-semantics anchors, and the gap register.
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.karda
- Purpose (header): Marlowe guaranteed coupon bond (marlowe-cli inline role-based scenario, testName 'Coupon Bond Guaranteed') translated onto the locked Karda surface; on-chain subject is the embedded Marlowe contract AST applied by the pinned Marlowe V1 semantics, so the artifact mirrors the MarloweData datum and lands fail-closed.
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.clog
- Purpose (header): spending
- Provenance verified by lane: yes
