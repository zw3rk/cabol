# Corpus 735 checked vs --unchecked -O3 sweep

All 155 CABOL deployments plus the 580 sibling deployments (PasCard 144, AdaBasic 130, CardaLog 151, Karda 155) compiled at -O3 in both modes. `--unchecked` flag: `--unchecked=ledger-context,fault-guards,purpose,payload-shape,purpose-tag,scriptinfo-payload,txinfo-arity,txoutref-walk,field-kinds`. Flat sizes measured with pinned pluc `--echo --output-format flat` (`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`), git `f04008fc28b6f7e39462bb8fa6a77ff7efde5f6d`.

Deployments below 16,384 Flat bytes: 735/735 checked, 735/735 --unchecked. Compile errors: 0.

## Per-language summary

| Language | Deployments | Checked total | --unchecked total | Saved | Reduction | Checked median | --unchecked median | Checked mean | --unchecked mean | Checked max | --unchecked max | <16,384 checked | <16,384 --unchecked |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| cabol | 155 | 344,447 | 331,562 | 12,885 | 3.74% | 1,711 | 1,670 | 2,222 | 2,139 | 12,192 | 12,123 | 155/155 | 155/155 |
| pascard | 144 | 258,906 | 245,307 | 13,599 | 5.25% | 1,176 | 1,136 | 1,798 | 1,704 | 13,505 | 13,369 | 144/144 | 144/144 |
| adabasic | 130 | 165,231 | 151,613 | 13,618 | 8.24% | 1,092 | 986 | 1,271 | 1,166 | 4,757 | 4,479 | 130/130 | 130/130 |
| cardalog | 151 | 284,026 | 266,080 | 17,946 | 6.32% | 1,311 | 1,093 | 1,881 | 1,762 | 15,051 | 15,184 | 151/151 | 151/151 |
| karda | 155 | 422,219 | 428,218 | -5,999 | -1.42% | 1,528 | 1,495 | 2,724 | 2,763 | 15,019 | 14,756 | 155/155 | 155/155 |
| **all** | **735** | **1,474,829** | **1,422,780** | **52,049** | **3.53%** | **1,325** | **1,203** | **2,007** | **1,936** | **15,051** | **15,184** | **735/735** | **735/735** |

## Top 15 biggest byte reductions

| Rank | Language | Unit | Params | Checked | --unchecked | Saved | Saved % |
|---:|---|---|---|---:|---:|---:|---:|
| 1 | karda | CU-175-marlowe-example-guaranteed-coupon-bond | default | 9,112 | 7,600 | 1,512 | 16.59% |
| 2 | pascard | CU-043-sundaeswap-v3-contracts | CU-043.params.json | 11,498 | 10,405 | 1,093 | 9.51% |
| 3 | karda | CU-170-marlowe-example-escrow | default | 3,971 | 2,971 | 1,000 | 25.18% |
| 4 | pascard | CU-153-plutus-apps-use-case-uniswap | CU-153.params.json | 6,692 | 5,834 | 858 | 12.82% |
| 5 | cardalog | CU-060-pyth-crosschain-cardano-components | CU-060-pyth-crosschain-cardano-components.params.json | 3,717 | 2,886 | 831 | 22.36% |
| 6 | karda | CU-060-pyth-crosschain-cardano-components | CU-060-pyth-crosschain-cardano-components.params.json | 4,627 | 3,905 | 722 | 15.60% |
| 7 | cardalog | CU-174-marlowe-example-escrow-with-collateral | CU-174-marlowe-example-escrow-with-collateral.params.json | 12,357 | 11,708 | 649 | 5.25% |
| 8 | karda | CU-088-linked-list | CU-088-linked-list.params.json | 9,040 | 8,399 | 641 | 7.09% |
| 9 | karda | CU-171-marlowe-example-contract-for-difference | default | 3,428 | 2,809 | 619 | 18.06% |
| 10 | karda | CU-017-cardano-foundation-template-escrow-aiken | default | 12,656 | 12,042 | 614 | 4.85% |
| 11 | karda | CU-172-marlowe-example-atomic-swap | default | 4,132 | 3,521 | 611 | 14.79% |
| 12 | karda | CU-174-marlowe-example-escrow-with-collateral | default | 4,132 | 3,521 | 611 | 14.79% |
| 13 | karda | CU-037-cardano-foundation-template-upgradable-p | CU-037-cardano-foundation-template-upgradable-p.params.json | 6,299 | 5,700 | 599 | 9.51% |
| 14 | karda | CU-103-opshin-example-liquidity-pool | default | 5,115 | 4,534 | 581 | 11.36% |
| 15 | karda | CU-012-cardano-foundation-template-crowdfund-sc | default | 10,699 | 10,128 | 571 | 5.34% |

## Flagship units

| Language | Unit | Checked | --unchecked | Saved | Saved % | Overall rank (of 735) |
|---|---|---:|---:|---:|---:|---:|
| cabol | CU-059-charli3-pull-oracle-contracts | 6,022 | 5,958 | 64 | 1.06% | 406 |
| pascard | CU-059-charli3-pull-oracle-contracts | 13,505 | 13,369 | 136 | 1.01% | 190 |
| cabol | CU-128-muesliswap-pool-contracts | 3,301 | 3,196 | 105 | 3.18% | 262 |
| cardalog | CU-128-muesliswap-pool-contracts | 2,892 | 2,819 | 73 | 2.52% | 371 |
| karda | CU-128-muesliswap-pool-contracts | 15,019 | 14,650 | 369 | 2.46% | 35 |
| adabasic | CU-162-plinth-plutarch-comparison-guardrail-pro | 1,543 | 1,344 | 199 | 12.90% | 116 |
| cabol | CU-162-plinth-plutarch-comparison-guardrail-pro | 9,149 | 9,022 | 127 | 1.39% | 201 |
| cardalog | CU-162-plinth-plutarch-comparison-guardrail-pro | 2,699 | 2,436 | 263 | 9.74% | 72 |
| karda | CU-162-plinth-plutarch-comparison-guardrail-pro | 5,105 | 4,962 | 143 | 2.80% | 174 |
| karda | CU-162-plinth-plutarch-comparison-guardrail-pro | 4,949 | 4,806 | 143 | 2.89% | 175 |
| pascard | CU-162-plinth-plutarch-comparison-guardrail-pro | 1,965 | 1,730 | 235 | 11.96% | 82 |
| adabasic | CU-176-marlowe-example-cfd-with-oracle | 1,428 | 1,260 | 168 | 11.76% | 141 |
| cabol | CU-176-marlowe-example-cfd-with-oracle | 4,074 | 3,994 | 80 | 1.96% | 340 |
| cardalog | CU-176-marlowe-example-cfd-with-oracle | 15,051 | 15,184 | -133 | -0.88% | 713 |
| karda | CU-176-marlowe-example-cfd-with-oracle | 3,620 | 3,050 | 570 | 15.75% | 16 |
| pascard | CU-176-marlowe-example-cfd-with-oracle | 6,293 | 6,062 | 231 | 3.67% | 83 |
| cabol | CU-229-scalus-merkle-patricia-forestry | 12,192 | 12,123 | 69 | 0.57% | 393 |
| cardalog | CU-229-scalus-merkle-patricia-forestry | 42 | 30 | 12 | 28.57% | 672 |
| pascard | CU-229-scalus-merkle-patricia-forestry | 1,614 | 1,501 | 113 | 7.00% | 240 |

## Deployments that did not shrink under --unchecked

41 of 735 deployments had zero or negative delta (full per-deployment rows, with these reasons, are in corpus-735-unchecked.json):

| Language | Unit | Params | Checked | --unchecked | Delta | Reason |
|---|---|---|---:|---:|---:|---|
| adabasic | CU-032-cardano-foundation-template-simple-walle | default | 255 | 281 | -26 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| adabasic | CU-144-plutus-apps-use-case-multisig | default | 283 | 309 | -26 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| adabasic | CU-181-marlowe-example | default | 1,869 | 2,040 | -171 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| cabol | CU-005-cardano-foundation-template-auction-aike | default | 3,824 | 3,891 | -67 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| cabol | CU-030-cardano-foundation-template-simple-trans | default | 5,302 | 5,307 | -5 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| cabol | CU-044-minswap-dex-v2 | default | 7,590 | 8,782 | -1192 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| cabol | CU-125-hydra-on-chain-scripts | default | 3,199 | 3,222 | -23 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| cabol | CU-163-plinth-plutarch-comparison-crowdfund-spe | default | 3,102 | 3,111 | -9 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| cardalog | CU-110-opshin-example-pool-validator | default | 1,862 | 1,867 | -5 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| cardalog | CU-150-plutus-apps-use-case-stablecoin | CU-150-plutus-apps-use-case-stablecoin.params.json | 2,224 | 2,225 | -1 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| cardalog | CU-171-marlowe-example-contract-for-difference | CU-171-marlowe-example-contract-for-difference.params.json | 13,950 | 14,037 | -87 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| cardalog | CU-176-marlowe-example-cfd-with-oracle | CU-176-marlowe-example-cfd-with-oracle.params.json | 15,051 | 15,184 | -133 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-005-cardano-foundation-template-auction-aike | default | 2,431 | 3,092 | -661 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-011-cardano-foundation-template-crowdfund-ai | default | 3,660 | 9,250 | -5590 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-018-cardano-foundation-template-escrow-scalu | default | 1,203 | 1,402 | -199 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-023-cardano-foundation-template-lottery-aike | default | 6,521 | 7,456 | -935 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-027-cardano-foundation-template-price-bet-ai | default | 1,876 | 2,116 | -240 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-032-cardano-foundation-template-simple-walle | CU-032-cardano-foundation-template-simple-walle.params.json | 339 | 364 | -25 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-039-cardano-foundation-template-vault-aiken | CU-039-cardano-foundation-template-vault-aiken.params.json | 1,336 | 2,139 | -803 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-040-cardano-foundation-template-vault-scalus | default | 2,303 | 14,756 | -12453 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-047-jpg-store-contracts-v3 | default | 3,716 | 5,291 | -1575 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-053-cip-113-programmable-tokens-platform | CU-053-cip-113-programmable-tokens-platform.params.json | 4,412 | 6,617 | -2205 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-106-opshin-example-micropayments | default | 12,005 | 12,031 | -26 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-132-cardano-options-catalyst-milestone | CU-132-cardano-options-catalyst-milestone.fee.params.json | 3,440 | 3,973 | -533 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-132-cardano-options-catalyst-milestone | CU-132-cardano-options-catalyst-milestone.params.json | 3,408 | 3,941 | -533 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-144-plutus-apps-use-case-multisig | CU-144-dup.params.json | 346 | 364 | -18 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-144-plutus-apps-use-case-multisig | CU-144-m0.params.json | 374 | 392 | -18 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-144-plutus-apps-use-case-multisig | CU-144.params.json | 374 | 392 | -18 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-146-plutus-apps-use-case-ping-pong | default | 644 | 1,199 | -555 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-164-plinth-plutarch-comparison-vesting-spend | default | 975 | 1,577 | -602 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-166-plinth-plutarch-comparison-certifying-vo | CU-166-exp500.params.json | 374 | 388 | -14 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-166-plinth-plutarch-comparison-certifying-vo | CU-166-expneg.params.json | 373 | 387 | -14 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-166-plinth-plutarch-comparison-certifying-vo | CU-166.params.json | 374 | 388 | -14 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-203-nft-multisig | default | 645 | 1,353 | -708 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-205-donation | default | 1,528 | 2,027 | -499 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| karda | CU-212-pebble-two-party-escrow | CU-212-pebble-two-party-escrow.params.json | 3,019 | 3,159 | -140 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| pascard | CU-008-cardano-foundation-template-bet-scalus | default | 2,354 | 2,399 | -45 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| pascard | CU-035-cardano-foundation-template-token-transf | CU-035.params.json | 918 | 1,119 | -201 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| pascard | CU-047-jpg-store-contracts-v3 | default | 3,389 | 4,682 | -1293 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| pascard | CU-053-cip-113-programmable-tokens-platform | CU-053.params.json | 2,675 | 2,971 | -296 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |
| pascard | CU-106-opshin-example-micropayments | default | 2,481 | 2,634 | -153 | grew under --unchecked (UPLC differs): elision changed optimizer sharing/layout adversely in this deployment |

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
