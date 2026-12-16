# Top-30 Batch 1 shootout results (v0.4.0 Wave 1 Part 2)

Five permissive Plutus V3 contracts x five CABOL-family languages, compiled at `-O3` (checked) and `-O3 --unchecked`, evaluated through pinned `pluc` on the shared wire vectors in `vectors.py`.

- Result: **PASS**
- Evaluator: `pluc version 0.2.0` — `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`
  - sha256 `83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8`, pinned store True, rev `d35af1cca52894ca70a53b5a095fe9a1ded8cabd`
- Git HEAD: `77643d8f993ca62271b9cd8ece08a78756dac778`
- Protocol parameters: `/Users/angerman/Projects/zw3rk/cabol/comparison/v3-bench/protocol-parameters.json` (sha256 `66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`)
- Compile (checked): `<exe> compile SRC -O3 -o OUT.uplc`
- Compile (unchecked): `<exe> compile SRC --unchecked=ledger-context,fault-guards,purpose,payload-shape,purpose-tag,scriptinfo-payload,txinfo-arity,txoutref-walk,field-kinds -O3 -o OUT.uplc`
- Fee score (first accept): witness_bytes * txFeePerByte + memory * priceMemory + cpu * priceSteps (scripts/cost/fee.py); a score, not a full transaction fee. Rejecting runs print no budget in pluc.

## Size and first-accept cost by contract and language

| Contract | Lang | Flat checked | Flat unchecked | Saved | Fee checked | Fee unchecked |
|---|---|---:|---:|---:|---:|---:|
| escrow3 | CABOL | 1,303 | 1,210 | +93 | 62429.0277388 | 57749.0649839 |
| escrow3 | PasCard | 843 | 705 | +138 | 40666.0856394 | 34185.3280313 |
| escrow3 | AdaBasic | 861 | 712 | +149 | 41548.0924394 | 34534.8696313 |
| escrow3 | CardaLog | 1,005 | 873 | +132 | 48536.1290738 | 42239.8202906 |
| escrow3 | Karda | 971 | 852 | +119 | 46346.5508394 | 40715.6404313 |
| propose20 | CABOL | 657 | 531 | +126 | 33387.549157 | 27553.6247904 |
| propose20 | PasCard | 573 | 490 | +83 | 30140.6212552 | 26193.9480352 |
| propose20 | AdaBasic | 571 | 492 | +79 | 29791.6953402 | 26178.0940352 |
| propose20 | CardaLog | 703 | 553 | +150 | 38328.236644 | 30797.0592717 |
| propose20 | Karda | 739 | 543 | +196 | 38960.1758725 | 29154.374881 |
| oracle22 | CABOL | 1,527 | 1,430 | +97 | 81404.9192934 | 76539.3168871 |
| oracle22 | PasCard | 970 | 882 | +88 | 51767.4772253 | 47491.3452177 |
| oracle22 | AdaBasic | 967 | 863 | +104 | 51663.3639301 | 46660.1226578 |
| oracle22 | CardaLog | 1,105 | 983 | +122 | 59405.4759399 | 53466.7838889 |
| oracle22 | Karda | 1,159 | 1,061 | +98 | 62314.3792219 | 57598.1193711 |
| campaign19 | CABOL | 567 | 472 | +95 | 29098.5212242 | 24577.9632069 |
| campaign19 | PasCard | 401 | 392 | +9 | 20758.1762552 | 19880.4775099 |
| campaign19 | AdaBasic | 403 | 398 | +5 | 20850.7234977 | 20227.5607099 |
| campaign19 | CardaLog | 598 | 463 | +135 | 31281.0576566 | 24888.4129628 |
| campaign19 | Karda | 494 | 357 | +137 | 26002.0525237 | 19506.976585 |
| identity12 | CABOL | 1,422 | 1,379 | +43 | 70832.8094295 | 68577.9319424 |
| identity12 | PasCard | 850 | 722 | +128 | 43337.7568853 | 37185.0533888 |
| identity12 | AdaBasic | 670 | 582 | +88 | 34742.0930096 | 30219.610035 |
| identity12 | CardaLog | 744 | 675 | +69 | 38615.1103453 | 35234.5560267 |
| identity12 | Karda | 1,013 | 924 | +89 | 52261.3948389 | 47778.5848417 |
| hns_sig | CABOL | 721 | 642 | +79 | 39581.9623871 | 35684.0711382 |
| hns_sig | PasCard | 557 | 460 | +97 | 31369.4193165 | 26577.5725371 |
| hns_sig | AdaBasic | 553 | 465 | +88 | 31128.730559 | 26811.4197371 |
| hns_sig | CardaLog | 719 | 646 | +73 | 40434.6517877 | 37027.8808218 |
| hns_sig | Karda | 672 | 576 | +96 | 37915.8863041 | 33336.4392137 |
| atomic_swap | CABOL | 450 | 387 | +63 | 26302.6750794 | 23171.1853575 |
| atomic_swap | PasCard | 423 | 355 | +68 | 24295.3220338 | 21130.1029266 |
| atomic_swap | AdaBasic | 421 | 339 | +82 | 23835.1763116 | 19971.7962851 |
| atomic_swap | CardaLog | 438 | 357 | +81 | 25356.682964 | 21476.6176134 |
| atomic_swap | Karda | 417 | 339 | +78 | 24332.6159836 | 20599.0806921 |
| dia_oracle17 | CABOL | 1,650 | 1,485 | +165 | 88315.1854658 | 79977.4912448 |
| dia_oracle17 | PasCard | 1,176 | 1,104 | +72 | 63659.4543915 | 60226.5276095 |
| dia_oracle17 | AdaBasic | 1,138 | 1,077 | +61 | 61727.4022097 | 58852.8609618 |
| dia_oracle17 | CardaLog | 1,166 | 1,094 | +72 | 62713.7469391 | 59297.9659953 |
| dia_oracle17 | Karda | 1,272 | 1,200 | +72 | 68174.1815541 | 64727.4075721 |
| zk_password | CABOL | 604 | 542 | +62 | 237349.4507836 | 234218.7053116 |
| zk_password | PasCard | 175 | 152 | +23 | 153313.1906371 | 152226.6651067 |
| zk_password | AdaBasic | 175 | 152 | +23 | 153313.1906371 | 152226.6651067 |
| zk_password | CardaLog | 200 | 152 | +48 | 154378.5726371 | 152226.6651067 |
| zk_password | Karda | 175 | 152 | +23 | 153313.1906371 | 152226.6651067 |
| ibc_trace25 | CABOL | 1,305 | 1,226 | +79 | 69259.7353679 | 65342.2265946 |
| ibc_trace25 | PasCard | 912 | 864 | +48 | 49272.0924793 | 47062.410195 |
| ibc_trace25 | AdaBasic | 875 | 838 | +37 | 47377.017562 | 45725.2975127 |
| ibc_trace25 | CardaLog | 997 | 934 | +63 | 62954.2970753 | 58247.0161506 |
| ibc_trace25 | Karda | 1,740 | 1,726 | +14 | 87239.7839339 | 87034.9168642 |

## First-accept CPU / memory (checked, then unchecked)

| Contract | Lang | CPU checked | Mem checked | CPU unchecked | Mem unchecked |
|---|---|---:|---:|---:|---:|
| escrow3 | CABOL | 15,515,228 | 64,374 | 14,729,359 | 55,166 |
| escrow3 | PasCard | 9,171,314 | 45,907 | 9,139,153 | 38,863 |
| escrow3 | AdaBasic | 9,379,314 | 47,207 | 9,235,153 | 39,463 |
| escrow3 | CardaLog | 11,383,578 | 56,003 | 11,153,986 | 47,827 |
| escrow3 | Karda | 9,283,314 | 46,607 | 9,283,153 | 39,763 |
| propose20 | CABOL | 12,544,170 | 57,385 | 16,013,624 | 48,025 |
| propose20 | PasCard | 13,233,912 | 64,306 | 17,822,712 | 53,465 |
| propose20 | AdaBasic | 12,484,762 | 60,720 | 17,582,712 | 51,965 |
| propose20 | CardaLog | 21,570,640 | 96,655 | 27,461,277 | 73,156 |
| propose20 | Karda | 17,630,725 | 85,078 | 21,498,610 | 59,763 |
| oracle22 | CABOL | 51,835,054 | 177,047 | 50,524,151 | 168,328 |
| oracle22 | PasCard | 31,697,293 | 113,312 | 31,295,537 | 106,810 |
| oracle22 | AdaBasic | 30,669,981 | 115,079 | 30,264,618 | 108,181 |
| oracle22 | CardaLog | 37,417,719 | 135,592 | 36,354,409 | 127,030 |
| oracle22 | Karda | 38,032,139 | 144,060 | 37,574,191 | 137,626 |
| campaign19 | CABOL | 11,806,802 | 52,604 | 13,427,989 | 44,676 |
| campaign19 | PasCard | 8,472,912 | 38,809 | 10,124,419 | 28,397 |
| campaign19 | AdaBasic | 8,410,337 | 38,966 | 10,316,419 | 29,597 |
| campaign19 | CardaLog | 14,649,446 | 63,238 | 19,433,668 | 49,415 |
| campaign19 | Karda | 11,733,397 | 54,698 | 15,125,850 | 42,364 |
| identity12 | CABOL | 25,180,895 | 107,197 | 25,986,744 | 99,901 |
| identity12 | PasCard | 17,558,893 | 76,391 | 20,138,728 | 64,143 |
| identity12 | AdaBasic | 19,981,376 | 61,654 | 21,141,350 | 48,931 |
| identity12 | CardaLog | 21,954,493 | 69,882 | 24,599,827 | 60,605 |
| identity12 | Karda | 22,389,909 | 100,712 | 24,655,977 | 88,057 |
| hns_sig | CABOL | 57,251,151 | 60,072 | 57,933,142 | 51,908 |
| hns_sig | PasCard | 53,507,365 | 47,479 | 55,025,651 | 36,503 |
| hns_sig | AdaBasic | 53,284,790 | 46,636 | 55,057,651 | 36,703 |
| hns_sig | CardaLog | 59,555,237 | 73,496 | 62,685,458 | 66,209 |
| hns_sig | Karda | 58,012,921 | 67,611 | 60,855,297 | 57,899 |
| atomic_swap | CABOL | 53,716,714 | 41,000 | 53,487,575 | 35,056 |
| atomic_swap | PasCard | 50,961,178 | 30,243 | 51,017,146 | 27,171 |
| atomic_swap | AdaBasic | 49,664,996 | 25,413 | 49,470,531 | 21,230 |
| atomic_swap | CardaLog | 51,727,840 | 36,241 | 51,735,254 | 30,754 |
| atomic_swap | Karda | 51,977,316 | 34,195 | 52,026,201 | 28,908 |
| dia_oracle17 | CABOL | 99,888,098 | 142,968 | 97,650,088 | 127,087 |
| dia_oracle17 | PasCard | 84,300,115 | 96,593 | 85,285,695 | 90,770 |
| dia_oracle17 | AdaBasic | 83,487,057 | 93,102 | 84,700,858 | 88,283 |
| dia_oracle17 | CardaLog | 80,543,271 | 92,523 | 81,580,993 | 86,932 |
| dia_oracle17 | Karda | 84,954,421 | 100,814 | 85,908,001 | 94,791 |
| zk_password | CABOL | 2,878,331,316 | 51,677 | 2,877,386,996 | 45,877 |
| zk_password | PasCard | 1,998,926,651 | 22,783 | 1,999,096,627 | 21,279 |
| zk_password | AdaBasic | 1,998,926,651 | 22,783 | 1,999,096,627 | 21,279 |
| zk_password | CardaLog | 1,998,846,651 | 22,283 | 1,999,096,627 | 21,279 |
| zk_password | Karda | 1,998,926,651 | 22,783 | 1,999,096,627 | 21,279 |
| ibc_trace25 | CABOL | 42,509,399 | 147,501 | 41,545,226 | 141,054 |
| ibc_trace25 | PasCard | 32,216,033 | 113,645 | 34,131,950 | 109,558 |
| ibc_trace25 | AdaBasic | 31,443,220 | 109,982 | 33,581,487 | 106,899 |
| ibc_trace25 | CardaLog | 75,209,793 | 232,230 | 72,644,586 | 201,895 |
| ibc_trace25 | Karda | 49,939,859 | 118,113 | 57,613,202 | 115,650 |

## Verdict parity (business vectors, both modes; structural, checked)

Each cell shows business pass/total (checked = unchecked required) and structural pass/total in checked mode. Unchecked structural verdicts are recorded in results.json without gating.

| Contract | Lang | Business checked | Business unchecked | Structural checked |
|---|---|---|---|---|
| escrow3 | CABOL | 15/15 | 15/15 | 1/1 |
| escrow3 | PasCard | 15/15 | 15/15 | 1/1 |
| escrow3 | AdaBasic | 15/15 | 15/15 | 1/1 |
| escrow3 | CardaLog | 15/15 | 15/15 | 1/1 |
| escrow3 | Karda | 15/15 | 15/15 | 1/1 |
| propose20 | CABOL | 13/13 | 13/13 | 1/1 |
| propose20 | PasCard | 13/13 | 13/13 | 1/1 |
| propose20 | AdaBasic | 13/13 | 13/13 | 1/1 |
| propose20 | CardaLog | 13/13 | 13/13 | 1/1 |
| propose20 | Karda | 13/13 | 13/13 | 1/1 |
| oracle22 | CABOL | 13/13 | 13/13 | 1/1 |
| oracle22 | PasCard | 13/13 | 13/13 | 1/1 |
| oracle22 | AdaBasic | 13/13 | 13/13 | 1/1 |
| oracle22 | CardaLog | 13/13 | 13/13 | 1/1 |
| oracle22 | Karda | 13/13 | 13/13 | 1/1 |
| campaign19 | CABOL | 12/12 | 12/12 | 1/1 |
| campaign19 | PasCard | 12/12 | 12/12 | 1/1 |
| campaign19 | AdaBasic | 12/12 | 12/12 | 1/1 |
| campaign19 | CardaLog | 12/12 | 12/12 | 1/1 |
| campaign19 | Karda | 12/12 | 12/12 | 1/1 |
| identity12 | CABOL | 14/14 | 14/14 | 1/1 |
| identity12 | PasCard | 14/14 | 14/14 | 1/1 |
| identity12 | AdaBasic | 14/14 | 14/14 | 1/1 |
| identity12 | CardaLog | 14/14 | 14/14 | 1/1 |
| identity12 | Karda | 14/14 | 14/14 | 1/1 |
| hns_sig | CABOL | 12/12 | 12/12 | 1/1 |
| hns_sig | PasCard | 12/12 | 12/12 | 1/1 |
| hns_sig | AdaBasic | 12/12 | 12/12 | 1/1 |
| hns_sig | CardaLog | 12/12 | 12/12 | 1/1 |
| hns_sig | Karda | 12/12 | 12/12 | 1/1 |
| atomic_swap | CABOL | 11/11 | 11/11 | 1/1 |
| atomic_swap | PasCard | 11/11 | 11/11 | 1/1 |
| atomic_swap | AdaBasic | 11/11 | 11/11 | 1/1 |
| atomic_swap | CardaLog | 11/11 | 11/11 | 1/1 |
| atomic_swap | Karda | 11/11 | 11/11 | 1/1 |
| dia_oracle17 | CABOL | 14/14 | 14/14 | 1/1 |
| dia_oracle17 | PasCard | 14/14 | 14/14 | 1/1 |
| dia_oracle17 | AdaBasic | 14/14 | 14/14 | 1/1 |
| dia_oracle17 | CardaLog | 14/14 | 14/14 | 1/1 |
| dia_oracle17 | Karda | 14/14 | 14/14 | 1/1 |
| zk_password | CABOL | 12/12 | 12/12 | 1/1 |
| zk_password | PasCard | 12/12 | 12/12 | 1/1 |
| zk_password | AdaBasic | 12/12 | 12/12 | 1/1 |
| zk_password | CardaLog | 12/12 | 12/12 | 1/1 |
| zk_password | Karda | 12/12 | 12/12 | 1/1 |
| ibc_trace25 | CABOL | 12/12 | 12/12 | 1/1 |
| ibc_trace25 | PasCard | 12/12 | 12/12 | 1/1 |
| ibc_trace25 | AdaBasic | 12/12 | 12/12 | 1/1 |
| ibc_trace25 | CardaLog | 12/12 | 12/12 | 1/1 |
| ibc_trace25 | Karda | 12/12 | 12/12 | 1/1 |

## Notes

- Flat = `pluc --output-format flat` byte length; witness = double-CBOR wrap of the Flat bytes (CIP-57 compiledCode). Envelope: Flat < 16,384 B.
- Business vectors must match in both modes (100% parity claim); structural wrong-purpose probes assert in checked mode only.
- Regenerate: `nix develop -c python3 comparison/v3-bench-top30/run_top30.py`
