# W6 wave selection (T-19)

Campaign: `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17`

Date: 2026-09-30. Branch context: controller main worktree. Selection-only ask.

Selected from `units.jsonl` (158 selected; 114 translated through W5). Every pick
cross-checked against `catalogue-map.jsonl`: each of the 13 contract_ids maps to exactly
one `selected` catalogue row (row numbers 169, 170, 171, 172, 174, 175, 176, 182, 183,
231, 232, 233, 234).

Law applied:

- Plan §4.5 wave ladder: **W6 = Marlowe and formal/compiler artifacts as labelled
  model-translation tracks** — 10 Marlowe example contracts (zero-coupon bonds,
  escrows, CFDs, atomic swaps, financial swaps, oracle CFD) plus 3 formal/compiler
  artifact collections (Pluto assembler, Purus, JuLC Java, Hebi).
- Prior-wave exclusion: 114 translated through W5.
- Hard bias: non-empty `source_sha256` (13/13); `completeness: complete-source` (13/13);
  license recorded — Apache-2.0 ×10, BSD-3-Clause ×1, MIT ×2.
- Wave-field preference: 13/13 picks carry the `W6` tag (every remaining W6-tagged row
  is picked). No slides needed.
- Core-target preference: Marlowe contracts are labelled model-translation tracks
  (the Marlowe DSL compiles to Plutus Core via its own compiler; the source is the
  Marlowe contract definition, not raw Plutus). The 3 compiler-artifact collections
  (CU-231 Pluto assembler, CU-232 Purus, CU-233 JuLC, CU-234 Hebi) test the locked
  surface's ability to express contracts authored in non-OCaml/higher-level toolchains.

## Selected units

| Row | Unit | Contract | License |
|----:|------|----------|---------|
| 169 | CU-169-marlowe-example-zero-coupon-bond | CC-0169 zero-coupon bond | Apache-2.0 |
| 170 | CU-170-marlowe-example-escrow | CC-0170 escrow | Apache-2.0 |
| 171 | CU-171-marlowe-example-contract-for-difference | CC-0171 CFD | Apache-2.0 |
| 172 | CU-172-marlowe-example-atomic-swap | CC-0172 atomic swap | Apache-2.0 |
| 174 | CU-174-marlowe-example-escrow-with-collateral | CC-0174 escrow with collateral | Apache-2.0 |
| 175 | CU-175-marlowe-example-guaranteed-coupon-bond | CC-0175 guaranteed coupon bond | Apache-2.0 |
| 176 | CU-176-marlowe-example-cfd-with-oracle | CC-0176 CFD with oracle | Apache-2.0 |
| 182 | CU-182-marlowe-example-financial-swap | CC-0182 financial swap | Apache-2.0 |
| 183 | CU-183-marlowe-example-zero-coupon-bond-variant | CC-0183 zero-coupon bond variant | Apache-2.0 |
| 231 | CU-231-pluto-assembler-examples | CC-0231 Pluto assembler examples | Apache-2.0 |
| 232 | CU-232-purus-example-contracts | CC-0232 Purus example contracts | BSD-3-Clause |
| 233 | CU-233-julc-java-examples | CC-0233 JuLC Java examples | MIT |
| 234 | CU-234-hebi-example-contracts | CC-0234 Hebi example contracts | MIT |

13 units × 5 languages = **65 lanes**.
