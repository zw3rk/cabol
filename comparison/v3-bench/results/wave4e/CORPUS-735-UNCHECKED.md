# Corpus 735 checked vs --unchecked -O3 sweep

All 155 CABOL deployments plus the 580 sibling deployments (PasCard 144, AdaBasic 130, CardaLog 151, Karda 155) compiled at -O3 in both modes. `--unchecked` flag: `--unchecked=ledger-context,fault-guards,purpose,payload-shape,purpose-tag,scriptinfo-payload,txinfo-arity,txoutref-walk,field-kinds`. Flat sizes measured with pinned pluc `--echo --output-format flat` (`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`), git `a688ba82554ff2059cb91ab2be64340f02032bb6`.

Deployments below 16,384 Flat bytes: 735/735 checked, 735/735 --unchecked. Compile errors: 0.

## Per-language summary

| Language | Deployments | Checked total | --unchecked total | Saved | Reduction | Checked median | --unchecked median | Checked mean | --unchecked mean | Checked max | --unchecked max | <16,384 checked | <16,384 --unchecked |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| cabol | 155 | 344,053 | 292,616 | 51,437 | 14.95% | 1,711 | 1,630 | 2,220 | 1,888 | 12,192 | 10,508 | 155/155 | 155/155 |
| pascard | 144 | 257,989 | 223,076 | 34,913 | 13.53% | 1,172 | 1,058 | 1,792 | 1,549 | 13,463 | 11,047 | 144/144 | 144/144 |
| adabasic | 130 | 164,709 | 146,096 | 18,613 | 11.30% | 1,086 | 956 | 1,267 | 1,124 | 4,741 | 4,121 | 130/130 | 130/130 |
| cardalog | 151 | 283,661 | 240,275 | 43,386 | 15.29% | 1,311 | 1,047 | 1,879 | 1,591 | 15,051 | 13,038 | 151/151 | 151/151 |
| karda | 155 | 421,240 | 290,701 | 130,539 | 30.99% | 1,521 | 1,418 | 2,718 | 1,875 | 15,152 | 8,171 | 155/155 | 155/155 |
| **all** | **735** | **1,471,652** | **1,192,764** | **278,888** | **18.95%** | **1,324** | **1,161** | **2,002** | **1,623** | **15,152** | **13,038** | **735/735** | **735/735** |

## Top 15 biggest byte reductions

| Rank | Language | Unit | Params | Checked | --unchecked | Saved | Saved % |
|---:|---|---|---|---:|---:|---:|---:|
| 1 | karda | CU-165-plinth-plutarch-comparison-sundaeswap-nf | CU-165-plinth-plutarch-comparison-sundaeswap-nf.params.json | 13,234 | 3,732 | 9,502 | 71.80% |
| 2 | karda | CU-017-cardano-foundation-template-escrow-aiken | default | 12,623 | 3,723 | 8,900 | 70.51% |
| 3 | karda | CU-106-opshin-example-micropayments | default | 11,958 | 3,671 | 8,287 | 69.30% |
| 4 | karda | CU-128-muesliswap-pool-contracts | CU-128-muesliswap-pool-contracts.params.json | 15,152 | 8,171 | 6,981 | 46.07% |
| 5 | karda | CU-051-encoins-core-aiken | CU-051-encoins-core-aiken.params.json | 9,740 | 3,865 | 5,875 | 60.32% |
| 6 | cardalog | CU-175-marlowe-example-guaranteed-coupon-bond | CU-175-marlowe-example-guaranteed-coupon-bond.params.json | 11,749 | 6,640 | 5,109 | 43.48% |
| 7 | karda | CU-175-marlowe-example-guaranteed-coupon-bond | default | 9,103 | 4,261 | 4,842 | 53.19% |
| 8 | karda | CU-088-linked-list | CU-088-linked-list.params.json | 9,038 | 4,377 | 4,661 | 51.57% |
| 9 | karda | CU-030-cardano-foundation-template-simple-trans | default | 7,766 | 3,305 | 4,461 | 57.44% |
| 10 | cardalog | CU-174-marlowe-example-escrow-with-collateral | CU-174-marlowe-example-escrow-with-collateral.params.json | 12,357 | 7,932 | 4,425 | 35.81% |
| 11 | karda | CU-012-cardano-foundation-template-crowdfund-sc | default | 10,689 | 6,542 | 4,147 | 38.80% |
| 12 | karda | CU-044-minswap-dex-v2 | CU-044-minswap-dex-v2.params.json | 8,428 | 4,558 | 3,870 | 45.92% |
| 13 | karda | CU-143-plutus-apps-use-case-governance | CU-143-plutus-apps-use-case-governance.params.json | 9,197 | 5,344 | 3,853 | 41.89% |
| 14 | karda | CU-062-payment-subscription | CU-062-payment-subscription.params.json | 9,754 | 6,125 | 3,629 | 37.21% |
| 15 | karda | CU-050-projected-nft-whirlpool | default | 7,553 | 3,938 | 3,615 | 47.86% |

## Flagship units

| Language | Unit | Checked | --unchecked | Saved | Saved % | Overall rank (of 735) |
|---|---|---:|---:|---:|---:|---:|
| cabol | CU-059-charli3-pull-oracle-contracts | 6,019 | 4,628 | 1,391 | 23.11% | 51 |
| pascard | CU-059-charli3-pull-oracle-contracts | 13,463 | 11,047 | 2,416 | 17.95% | 29 |
| cabol | CU-128-muesliswap-pool-contracts | 3,301 | 3,172 | 129 | 3.91% | 332 |
| cardalog | CU-128-muesliswap-pool-contracts | 2,884 | 2,707 | 177 | 6.14% | 251 |
| karda | CU-128-muesliswap-pool-contracts | 15,152 | 8,171 | 6,981 | 46.07% | 4 |
| adabasic | CU-162-plinth-plutarch-comparison-guardrail-pro | 1,532 | 1,337 | 195 | 12.73% | 232 |
| cabol | CU-162-plinth-plutarch-comparison-guardrail-pro | 9,139 | 6,531 | 2,608 | 28.54% | 25 |
| cardalog | CU-162-plinth-plutarch-comparison-guardrail-pro | 2,694 | 2,433 | 261 | 9.69% | 173 |
| karda | CU-162-plinth-plutarch-comparison-guardrail-pro | 5,105 | 3,605 | 1,500 | 29.38% | 46 |
| karda | CU-162-plinth-plutarch-comparison-guardrail-pro | 4,949 | 3,449 | 1,500 | 30.31% | 47 |
| pascard | CU-162-plinth-plutarch-comparison-guardrail-pro | 1,960 | 1,761 | 199 | 10.15% | 229 |
| adabasic | CU-176-marlowe-example-cfd-with-oracle | 1,426 | 1,315 | 111 | 7.78% | 383 |
| cabol | CU-176-marlowe-example-cfd-with-oracle | 4,074 | 3,951 | 123 | 3.02% | 352 |
| cardalog | CU-176-marlowe-example-cfd-with-oracle | 15,051 | 13,038 | 2,013 | 13.37% | 36 |
| karda | CU-176-marlowe-example-cfd-with-oracle | 3,607 | 2,998 | 609 | 16.88% | 84 |
| pascard | CU-176-marlowe-example-cfd-with-oracle | 6,285 | 5,111 | 1,174 | 18.68% | 57 |
| cabol | CU-229-scalus-merkle-patricia-forestry | 12,192 | 10,508 | 1,684 | 13.81% | 41 |
| cardalog | CU-229-scalus-merkle-patricia-forestry | 42 | 30 | 12 | 28.57% | 701 |
| pascard | CU-229-scalus-merkle-patricia-forestry | 1,614 | 1,472 | 142 | 8.80% | 307 |

## Deployments that did not shrink under --unchecked

27 of 735 deployments had zero or negative delta (full per-deployment rows, with these reasons, are in corpus-735-unchecked.json):

| Language | Unit | Params | Checked | --unchecked | Delta | Reason |
|---|---|---|---:|---:|---:|---|
| adabasic | CU-032-cardano-foundation-template-simple-walle | default | 255 | 255 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| adabasic | CU-130-spectrum-finance-cardano-dex | default | 1,218 | 1,218 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| adabasic | CU-144-plutus-apps-use-case-multisig | default | 283 | 283 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| adabasic | CU-181-marlowe-example | default | 1,867 | 1,867 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| cabol | CU-005-cardano-foundation-template-auction-aike | default | 3,824 | 3,824 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| cabol | CU-125-hydra-on-chain-scripts | default | 3,184 | 3,184 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-005-cardano-foundation-template-auction-aike | default | 2,424 | 2,424 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-018-cardano-foundation-template-escrow-scalu | default | 1,203 | 1,203 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-027-cardano-foundation-template-price-bet-ai | default | 1,869 | 1,869 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-032-cardano-foundation-template-simple-walle | CU-032-cardano-foundation-template-simple-walle.params.json | 339 | 339 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-039-cardano-foundation-template-vault-aiken | CU-039-cardano-foundation-template-vault-aiken.params.json | 1,334 | 1,334 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-132-cardano-options-catalyst-milestone | CU-132-cardano-options-catalyst-milestone.fee.params.json | 3,396 | 3,396 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-132-cardano-options-catalyst-milestone | CU-132-cardano-options-catalyst-milestone.params.json | 3,364 | 3,364 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-137-plutus-apps-use-case-currency | CU-137-plutus-apps-use-case-currency.params.json | 562 | 562 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-144-plutus-apps-use-case-multisig | CU-144-dup.params.json | 346 | 346 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-144-plutus-apps-use-case-multisig | CU-144-m0.params.json | 374 | 374 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-144-plutus-apps-use-case-multisig | CU-144.params.json | 374 | 374 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-146-plutus-apps-use-case-ping-pong | default | 639 | 639 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-164-plinth-plutarch-comparison-vesting-spend | default | 961 | 961 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-201-nft-mint | default | 467 | 467 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-203-nft-multisig | default | 645 | 645 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-205-donation | default | 1,521 | 1,521 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| karda | CU-212-pebble-two-party-escrow | CU-212-pebble-two-party-escrow.params.json | 3,010 | 3,010 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| pascard | CU-035-cardano-foundation-template-token-transf | CU-035.params.json | 916 | 916 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| pascard | CU-047-jpg-store-contracts-v3 | default | 3,383 | 3,383 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| pascard | CU-053-cip-113-programmable-tokens-platform | CU-053.params.json | 2,660 | 2,660 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |
| pascard | CU-106-opshin-example-micropayments | default | 2,462 | 2,462 | 0 | identical UPLC (sha256 equal): --unchecked elided no code in this deployment (no envelope/guard code remained at -O3) |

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
