# Corpus 735 checked vs --unchecked -O3 sweep

All 155 CABOL deployments plus the 580 sibling deployments (PasCard 144, AdaBasic 130, CardaLog 151, Karda 155) compiled at -O3 in both modes. `--unchecked` flag: `--unchecked=ledger-context,fault-guards,purpose,payload-shape,purpose-tag,scriptinfo-payload,txinfo-arity,txoutref-walk,field-kinds`. Flat sizes measured with pinned pluc `--echo --output-format flat` (`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`), git `fd8464b7c25c7181327abdbbe99e24c9bc893108`.

Deployments below 16,384 Flat bytes: 735/735 checked, 735/735 --unchecked. Compile errors: 0.

Wave 1 M1/M2 reclamation: 31 of 735 deployments hit the best-of-checked safety net (`unchecked-fallback`: the organic --unchecked term was larger than the checked build and the checked artifact was returned; per-deployment flags are in `corpus-735-unchecked.json`). The other 704 shrank organically via M1 (compact guard sharing under an unchecked policy) and M2 earlier O3 size rescue (4 KiB threshold) plus elision. Fallback rows by language: cabol 3, pascard 5, adabasic 3, cardalog 2, karda 18. Growers (unchecked > checked): 0; zero-delta deployments: 31.

## Per-language summary

| Language | Deployments | Checked total | --unchecked total | Saved | Reduction | Checked median | --unchecked median | Checked mean | --unchecked mean | Checked max | --unchecked max | <16,384 checked | <16,384 --unchecked |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| cabol | 155 | 344,447 | 296,002 | 48,445 | 14.06% | 1,711 | 1,670 | 2,222 | 1,910 | 12,192 | 10,508 | 155/155 | 155/155 |
| pascard | 144 | 258,906 | 235,695 | 23,211 | 8.96% | 1,176 | 1,136 | 1,798 | 1,637 | 13,505 | 11,509 | 144/144 | 144/144 |
| adabasic | 130 | 165,231 | 151,130 | 14,101 | 8.53% | 1,092 | 986 | 1,271 | 1,163 | 4,757 | 4,219 | 130/130 | 130/130 |
| cardalog | 151 | 284,026 | 248,353 | 35,673 | 12.56% | 1,311 | 1,093 | 1,881 | 1,645 | 15,051 | 13,015 | 151/151 | 151/151 |
| karda | 155 | 422,219 | 298,356 | 123,863 | 29.34% | 1,528 | 1,453 | 2,724 | 1,925 | 15,019 | 8,460 | 155/155 | 155/155 |
| **all** | **735** | **1,474,829** | **1,229,536** | **245,293** | **16.63%** | **1,325** | **1,200** | **2,007** | **1,673** | **15,051** | **13,015** | **735/735** | **735/735** |

## Top 15 biggest byte reductions

| Rank | Language | Unit | Params | Checked | --unchecked | Saved | Saved % |
|---:|---|---|---|---:|---:|---:|---:|
| 1 | karda | CU-165-plinth-plutarch-comparison-sundaeswap-nf | CU-165-plinth-plutarch-comparison-sundaeswap-nf.params.json | 13,239 | 3,785 | 9,454 | 71.41% |
| 2 | karda | CU-017-cardano-foundation-template-escrow-aiken | default | 12,656 | 3,697 | 8,959 | 70.79% |
| 3 | karda | CU-106-opshin-example-micropayments | default | 12,005 | 3,814 | 8,191 | 68.23% |
| 4 | karda | CU-128-muesliswap-pool-contracts | CU-128-muesliswap-pool-contracts.params.json | 15,019 | 8,460 | 6,559 | 43.67% |
| 5 | karda | CU-051-encoins-core-aiken | CU-051-encoins-core-aiken.params.json | 9,734 | 3,940 | 5,794 | 59.52% |
| 6 | cardalog | CU-175-marlowe-example-guaranteed-coupon-bond | CU-175-marlowe-example-guaranteed-coupon-bond.params.json | 11,749 | 6,748 | 5,001 | 42.57% |
| 7 | karda | CU-175-marlowe-example-guaranteed-coupon-bond | default | 9,112 | 4,302 | 4,810 | 52.79% |
| 8 | karda | CU-088-linked-list | CU-088-linked-list.params.json | 9,040 | 4,552 | 4,488 | 49.65% |
| 9 | karda | CU-030-cardano-foundation-template-simple-trans | default | 7,820 | 3,427 | 4,393 | 56.18% |
| 10 | cardalog | CU-174-marlowe-example-escrow-with-collateral | CU-174-marlowe-example-escrow-with-collateral.params.json | 12,357 | 8,020 | 4,337 | 35.10% |
| 11 | karda | CU-143-plutus-apps-use-case-governance | CU-143-plutus-apps-use-case-governance.params.json | 9,270 | 5,525 | 3,745 | 40.40% |
| 12 | karda | CU-050-projected-nft-whirlpool | default | 7,599 | 4,067 | 3,532 | 46.48% |
| 13 | karda | CU-012-cardano-foundation-template-crowdfund-sc | default | 10,699 | 7,187 | 3,512 | 32.83% |
| 14 | karda | CU-062-payment-subscription | CU-062-payment-subscription.params.json | 9,748 | 6,352 | 3,396 | 34.84% |
| 15 | karda | CU-044-minswap-dex-v2 | CU-044-minswap-dex-v2.params.json | 8,411 | 5,172 | 3,239 | 38.51% |

## Flagship units

| Language | Unit | Checked | --unchecked | Saved | Saved % | Overall rank (of 735) |
|---|---|---:|---:|---:|---:|---:|
| cabol | CU-059-charli3-pull-oracle-contracts | 6,022 | 4,668 | 1,354 | 22.48% | 47 |
| pascard | CU-059-charli3-pull-oracle-contracts | 13,505 | 11,509 | 1,996 | 14.78% | 38 |
| cabol | CU-128-muesliswap-pool-contracts | 3,301 | 3,196 | 105 | 3.18% | 291 |
| cardalog | CU-128-muesliswap-pool-contracts | 2,892 | 2,819 | 73 | 2.52% | 392 |
| karda | CU-128-muesliswap-pool-contracts | 15,019 | 8,460 | 6,559 | 43.67% | 4 |
| adabasic | CU-162-plinth-plutarch-comparison-guardrail-pro | 1,543 | 1,344 | 199 | 12.90% | 161 |
| cabol | CU-162-plinth-plutarch-comparison-guardrail-pro | 9,149 | 6,531 | 2,618 | 28.62% | 23 |
| cardalog | CU-162-plinth-plutarch-comparison-guardrail-pro | 2,699 | 2,436 | 263 | 9.74% | 124 |
| karda | CU-162-plinth-plutarch-comparison-guardrail-pro | 5,105 | 2,842 | 2,263 | 44.33% | 32 |
| karda | CU-162-plinth-plutarch-comparison-guardrail-pro | 4,949 | 2,686 | 2,263 | 45.73% | 33 |
| pascard | CU-162-plinth-plutarch-comparison-guardrail-pro | 1,965 | 1,730 | 235 | 11.96% | 133 |
| adabasic | CU-176-marlowe-example-cfd-with-oracle | 1,428 | 1,260 | 168 | 11.76% | 185 |
| cabol | CU-176-marlowe-example-cfd-with-oracle | 4,074 | 3,988 | 86 | 2.11% | 346 |
| cardalog | CU-176-marlowe-example-cfd-with-oracle | 15,051 | 13,015 | 2,036 | 13.53% | 37 |
| karda | CU-176-marlowe-example-cfd-with-oracle | 3,620 | 3,050 | 570 | 15.75% | 78 |
| pascard | CU-176-marlowe-example-cfd-with-oracle | 6,293 | 5,581 | 712 | 11.31% | 74 |
| cabol | CU-229-scalus-merkle-patricia-forestry | 12,192 | 10,508 | 1,684 | 13.81% | 41 |
| cardalog | CU-229-scalus-merkle-patricia-forestry | 42 | 30 | 12 | 28.57% | 682 |
| pascard | CU-229-scalus-merkle-patricia-forestry | 1,614 | 1,501 | 113 | 7.00% | 271 |

## Deployments that did not shrink under --unchecked

31 of 735 deployments had zero or negative delta (full per-deployment rows, with these reasons, are in corpus-735-unchecked.json):

| Language | Unit | Params | Checked | --unchecked | Delta | Reason |
|---|---|---|---:|---:|---:|---|
| adabasic | CU-032-cardano-foundation-template-simple-walle | default | 255 | 255 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| adabasic | CU-144-plutus-apps-use-case-multisig | default | 283 | 283 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| adabasic | CU-181-marlowe-example | default | 1,869 | 1,869 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| cabol | CU-005-cardano-foundation-template-auction-aike | default | 3,824 | 3,824 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| cabol | CU-125-hydra-on-chain-scripts | default | 3,199 | 3,199 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| cabol | CU-163-plinth-plutarch-comparison-crowdfund-spe | default | 3,102 | 3,102 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| cardalog | CU-110-opshin-example-pool-validator | default | 1,862 | 1,862 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| cardalog | CU-150-plutus-apps-use-case-stablecoin | CU-150-plutus-apps-use-case-stablecoin.params.json | 2,224 | 2,224 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-005-cardano-foundation-template-auction-aike | default | 2,431 | 2,431 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-018-cardano-foundation-template-escrow-scalu | default | 1,203 | 1,203 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-027-cardano-foundation-template-price-bet-ai | default | 1,876 | 1,876 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-032-cardano-foundation-template-simple-walle | CU-032-cardano-foundation-template-simple-walle.params.json | 339 | 339 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-039-cardano-foundation-template-vault-aiken | CU-039-cardano-foundation-template-vault-aiken.params.json | 1,336 | 1,336 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-132-cardano-options-catalyst-milestone | CU-132-cardano-options-catalyst-milestone.fee.params.json | 3,440 | 3,440 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-132-cardano-options-catalyst-milestone | CU-132-cardano-options-catalyst-milestone.params.json | 3,408 | 3,408 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-144-plutus-apps-use-case-multisig | CU-144-dup.params.json | 346 | 346 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-144-plutus-apps-use-case-multisig | CU-144-m0.params.json | 374 | 374 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-144-plutus-apps-use-case-multisig | CU-144.params.json | 374 | 374 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-146-plutus-apps-use-case-ping-pong | default | 644 | 644 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-164-plinth-plutarch-comparison-vesting-spend | default | 975 | 975 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-166-plinth-plutarch-comparison-certifying-vo | CU-166-exp500.params.json | 374 | 374 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-166-plinth-plutarch-comparison-certifying-vo | CU-166-expneg.params.json | 373 | 373 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-166-plinth-plutarch-comparison-certifying-vo | CU-166.params.json | 374 | 374 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-203-nft-multisig | default | 645 | 645 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-205-donation | default | 1,528 | 1,528 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-212-pebble-two-party-escrow | CU-212-pebble-two-party-escrow.params.json | 3,019 | 3,019 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| pascard | CU-008-cardano-foundation-template-bet-scalus | default | 2,354 | 2,354 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| pascard | CU-035-cardano-foundation-template-token-transf | CU-035.params.json | 918 | 918 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| pascard | CU-047-jpg-store-contracts-v3 | default | 3,389 | 3,389 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| pascard | CU-053-cip-113-programmable-tokens-platform | CU-053.params.json | 2,675 | 2,675 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| pascard | CU-106-opshin-example-micropayments | default | 2,481 | 2,481 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |

## Value-level parity (checked -O3 vs --unchecked -O3)

1397/1397 business-logic vectors agree (100.00%): 431 accept, 966 reject. Filter: original==artifact verdicts, CABOL kind=wire only, excluding purpose/envelope-malformed/non_wire rows.

| Language | Unit | Vectors | Accept | Reject | Agree | Disagree |
|---|---|---:|---:|---:|---:|---:|
| pascard | CU-059-charli3-pull-oracle-contracts | 44 | 21 | 23 | 44 | 0 |
| karda | CU-128-muesliswap-pool-contracts | 54 | 19 | 35 | 54 | 0 |
| cardalog | CU-128-muesliswap-pool-contracts | 36 | 9 | 27 | 36 | 0 |
| cabol | CU-162-plinth-plutarch-comparison-guardrail-pro | 65 | 27 | 38 | 65 | 0 |
| pascard | CU-162-plinth-plutarch-comparison-guardrail-pro | 65 | 27 | 38 | 65 | 0 |
| adabasic | CU-162-plinth-plutarch-comparison-guardrail-pro | 65 | 27 | 38 | 65 | 0 |
| cardalog | CU-162-plinth-plutarch-comparison-guardrail-pro | 65 | 27 | 38 | 65 | 0 |
| karda | CU-162-plinth-plutarch-comparison-guardrail-pro | 72 | 32 | 40 | 72 | 0 |
| cabol | CU-176-marlowe-example-cfd-with-oracle | 2 | 1 | 1 | 2 | 0 |
| pascard | CU-176-marlowe-example-cfd-with-oracle | 189 | 51 | 138 | 189 | 0 |
| adabasic | CU-176-marlowe-example-cfd-with-oracle | 21 | 8 | 13 | 21 | 0 |
| cardalog | CU-176-marlowe-example-cfd-with-oracle | 63 | 20 | 43 | 63 | 0 |
| karda | CU-176-marlowe-example-cfd-with-oracle | 59 | 19 | 40 | 59 | 0 |
| cabol | CU-229-scalus-merkle-patricia-forestry | 17 | 3 | 14 | 17 | 0 |
| pascard | CU-229-scalus-merkle-patricia-forestry | 14 | 6 | 8 | 14 | 0 |
| cardalog | CU-229-scalus-merkle-patricia-forestry | 2 | 0 | 2 | 2 | 0 |
| cabol | CU-001-cardano-foundation-template-anonymous-da | 29 | 11 | 18 | 29 | 0 |
| pascard | CU-001-cardano-foundation-template-anonymous-da | 23 | 9 | 14 | 23 | 0 |
| adabasic | CU-001-cardano-foundation-template-anonymous-da | 23 | 7 | 16 | 23 | 0 |
| cardalog | CU-001-cardano-foundation-template-anonymous-da | 11 | 3 | 8 | 11 | 0 |
| karda | CU-001-cardano-foundation-template-anonymous-da | 29 | 11 | 18 | 29 | 0 |
| adabasic | CU-062-payment-subscription | 259 | 47 | 212 | 259 | 0 |
| cabol | CU-005-cardano-foundation-template-auction-aike | 6 | 3 | 3 | 6 | 0 |
| karda | CU-005-cardano-foundation-template-auction-aike | 60 | 15 | 45 | 60 | 0 |
| adabasic | CU-012-cardano-foundation-template-crowdfund-sc | 81 | 17 | 64 | 81 | 0 |
| karda | CU-012-cardano-foundation-template-crowdfund-sc | 43 | 11 | 32 | 43 | 0 |

Per-deployment rows, UPLC sha256 values, errors, and the parity detail are in `corpus-735-unchecked.json`.
