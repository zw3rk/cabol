# SOURCE — CU-183-marlowe-example-zero-coupon-bond-variant

- **Corpus row id:** CC-0183
- **Contract:** Marlowe example — Zero-coupon bond variant
- **Category / wave:** Zero-coupon bond / W6
- **Source repo (upstream):** marlowe-lang/marlowe-cardano
- **Pinned commit:** 99f432d8ef9dbd1b52b7fa089254de15913b490f
- **Source path:** marlowe-cli/test/inline/role-based/cli/zero-coupon-bond-delayed-timeout.yaml
- **Source sha256:** 0c35e640030c169cdbba9276e763bc204a6cda57afdbd72b62f0c274572dec1f
- **License:** Apache-2.0
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W6 (T-19 selection: waves/W6-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.cabol
- Purpose (header): Idiomatic cabol (locked surface) rendering of the Marlowe zero-coupon bond with delayed timeout: the spending validator that plays the contract under Initialize's source: (yaml 35-87) — lender deposits 50 ADA, pays the borrower; borrower deposits 53 ADA (AddValue folded, Semantics.hs:471), pays the lender; each When node closes on its timeout. Model follows accepted sibling CU-169 (Constr 0/1 state datums, redeemer Constr 0/1 deposits + Constr 2 empty-input close, per-arm Role/Token dispatches, keyed fail-closed payout legs). The variant's defining difference — `relative: 240` timeouts — relocates the creation-resolved deadline into the state datum per CBL-30(3)'s default (marlowe-cli resolves both nodes to one absolute value with a single Now, ParametrizedMarloweJSON.hs:152-158, 210-223), so the delayed-close fence the scenario's ShouldFail/Sleep pair asserts is decision-exact as shipped.
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.pascard
- Purpose (header): Idiomatic pascard translation of the Marlowe zero-coupon-bond variant (delayed timeout) row: the two-arm when/timeout Marlowe contract embedded in the marlowe-cli driver's Initialize source (yaml:35-87) is rendered as one PAS-17 shell-2 spending program (program/params Context/purpose spending, datum record + action enum) with a two-constructor redeemer enum in when-arm order; role parties relocate to datum key hashes, pay legs become ValuePaidToAtLeast, and the row's distinctive relative timeout fences and delayed-close scenario are recorded as capability gaps in the header. All capability gaps are header-carried per the W6 convention; the unit LIMITATIONS.md is controller-assembled.
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.abas
- Purpose (header): Idiomatic locked-surface adabasic rendering of the Marlowe zero-coupon bond variant (delayed-timeout test): the embedded Marlowe contract (:36-87) rendered as a spending stand-in validator with two fail-closed SELECT CASE arms (Lend, Repay) plus CASE ELSE for refunds/other inputs; all gaps disclosed in provenance comments with a net-acceptance statement.
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.karda
- Purpose (header): Translate the Marlowe zero-coupon-bond variant with delayed timeout (marlowe-cli inline role-based scenario, CC-0183) onto the locked Karda surface. The row's on-chain subject is the Marlowe contract AST in Initialize (lender deposits 50 ADA loan, paid to the borrower's role; borrower repays 53 ADA = loan + 3 ADA interest, paid back; both whens close on their timeouts), applied by the pinned Marlowe V1 semantics over the MarloweData datum. The variant differs from sibling CU-169 only by spelling both when-timeouts relative 240 (resolved by the scenario driver into absolute POSIXTimes at initialization, ParametrizedMarloweJSON.hs:152-168) and by a scenario exercising the timeout-close path (ShouldFail close before the fence, Sleep 240, close after).
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.clog
- Purpose (header): Idiomatic cardalog translation of the Marlowe zero-coupon bond delayed-timeout variant (marlowe-cli inline test; the Initialize source block, yaml lines 35-87, is the on-chain policy) as a labelled model under the locked CardaLog surface. Follows the CU-169 sibling's established Marlowe convention, extended for this row's two distinguishing facts: (1) both timeouts are relative: 240, so no absolute constant exists to spell — the fences are carried as datum fields (zcb_state_awaiting_loan(LoanTimeout) / zcb_state_awaiting_repayment(RepayTimeout)), mirroring the real protocol where the resolved POSIXTime timeout rides the contract continuation; (2) the driver EXERCISES the timeout-close (ShouldFail pre-fence 164-170, Sleep 175, empty-input close 179-186), so unlike all eight W6 Marlowe .clog siblings a close tag (Constr 2 = empty input list) and two close clauses are spelled. Four clauses (loan leg, repayment leg, close-from-each-stage), all fail-closed via no-clause carriers (CLG-17b); net acceptance relation: stronger than the source. Provenance: sha256 verified this session via shasum -a 256 (0c35e640...dec1f, matches the ask); Semantics.hs:620-630 and CLI Types.hs:672-679 read at the pinned commit; no corpus code executed; no builds/parsers/compilers run per work order — accepted-pending-route (A6), controller verifies.
- Provenance verified by lane: yes
