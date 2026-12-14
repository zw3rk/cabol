# Plutus V3 benchmark across all 12 compilers

Each contract ranks the five family compilers at O1 and O3 alongside seven external builds. Lower fees rank first, with ties sorted by Flat size, CPU, memory and compiler name. All rows use the same vectors and pinned evaluator.

CPU and memory are execution units for the first accepting scenario. Fee is the benchmark score in lovelace, including the script witness. See [the benchmark rules](../../README.md#rules-of-the-benchmark) and [the separate validation probes](../../README.md#validation-outside-the-scored-vectors).

## Fee scores in lovelace

Each compiler matched all 62 verdicts. This overview uses O3 for the family. Bold marks the lowest score for each workload.

| Compiler | Auction | Vesting | Escrow | Minting |
|---|---:|---:|---:|---:|
| AdaBasic | 72,592 | 14,151 | 19,113 | 18,204 |
| Aiken | 96,442 | 14,809 | 37,763 | 17,292 |
| CABOL | 79,929 | 13,894 | **19,049** | 16,330 |
| CardaLog | 67,808 | 14,151 | 21,131 | 18,914 |
| Karda | 74,675 | 14,151 | 19,115 | 18,761 |
| Moist | 109,984 | 10,772 | 30,632 | 19,452 |
| OpShin | 174,101 | 44,000 | 69,845 | 41,343 |
| PasCard | 76,106 | 15,209 | 20,545 | 17,729 |
| Pebble | **59,686** | 12,383 | 19,441 | 18,149 |
| Plinth | 161,314 | 103,432 | 94,166 | 77,079 |
| Plutarch | 172,200 | 44,100 | 75,909 | 25,981 |
| Scalus | 93,691 | **9,729** | 64,556 | **12,131** |

## Rankings by contract

Inputs include after O1 after-o1.json, after O3 after-o3.json, reference external.json, O3 compiler 117f661d8, Aiken 1.1.24 and Pebble 0.7.1 refreshed from 161fd983e.

| Contract | Rank | Level | Compiler | Matched/total | Flat (B) | CPU | Memory | Fee (lovelace) |
|---|---|---|---|---|---|---|---|---|
| auction | 1 | external | pebble | 30/30 | 1,167 | 34,772,434 | 96,484 | 59,686 |
| auction | 2 | O3 | cardalog | 30/30 | 1,374 | 24,708,248 | 91,974 | 67,808 |
| auction | 3 | O3 | adabasic | 30/30 | 1,498 | 22,829,502 | 82,676 | 72,592 |
| auction | 4 | O3 | karda | 30/30 | 1,531 | 24,536,601 | 91,472 | 74,675 |
| auction | 5 | O3 | pascard | 30/30 | 1,578 | 22,962,087 | 82,407 | 76,106 |
| auction | 6 | O3 | cabol | 30/30 | 1,608 | 31,930,669 | 114,573 | 79,929 |
| auction | 7 | external | scalus | 30/30 | 1,937 | 33,055,330 | 100,798 | 93,691 |
| auction | 8 | external | aiken | 30/30 | 1,886 | 56,608,385 | 157,927 | 96,442 |
| auction | 9 | external | moist | 30/30 | 2,312 | 30,614,725 | 100,254 | 109,984 |
| auction | 10 | O1 | cardalog | 30/30 | 2,891 | 52,852,445 | 204,344 | 143,069 |
| auction | 11 | O1 | adabasic | 30/30 | 3,160 | 47,636,184 | 186,465 | 153,498 |
| auction | 12 | external | plinth | 30/30 | 3,237 | 49,580,255 | 260,779 | 161,314 |
| auction | 13 | O1 | pascard | 30/30 | 3,354 | 52,803,836 | 206,669 | 163,572 |
| auction | 14 | O1 | karda | 30/30 | 3,443 | 54,266,881 | 212,093 | 167,906 |
| auction | 15 | external | plutarch | 30/30 | 3,510 | 67,338,668 | 219,075 | 172,200 |
| auction | 16 | external | opshin | 30/30 | 3,219 | 107,435,706 | 423,831 | 174,101 |
| auction | 17 | O1 | cabol | 30/30 | 7,487 | 132,159,032 | 571,758 | 372,211 |
| vesting | 1 | external | scalus | 9/9 | 181 | 7,232,219 | 18,498 | 9,729 |
| vesting | 2 | external | moist | 9/9 | 199 | 6,738,343 | 23,474 | 10,772 |
| vesting | 3 | external | pebble | 9/9 | 228 | 8,770,663 | 26,729 | 12,383 |
| vesting | 4 | O3 | cabol | 9/9 | 266 | 6,027,446 | 25,856 | 13,894 |
| vesting | 5 | O3 | adabasic | 9/9 | 272 | 5,919,051 | 25,867 | 14,151 |
| vesting | 6 | O3 | cardalog | 9/9 | 272 | 5,919,051 | 25,867 | 14,151 |
| vesting | 7 | O3 | karda | 9/9 | 272 | 5,919,051 | 25,867 | 14,151 |
| vesting | 8 | external | aiken | 9/9 | 276 | 10,097,383 | 28,991 | 14,809 |
| vesting | 9 | O3 | pascard | 9/9 | 293 | 6,303,242 | 27,700 | 15,209 |
| vesting | 10 | O1 | adabasic | 9/9 | 482 | 13,513,263 | 52,740 | 25,489 |
| vesting | 11 | O1 | cardalog | 9/9 | 482 | 13,513,263 | 52,740 | 25,489 |
| vesting | 12 | O1 | karda | 9/9 | 490 | 13,609,263 | 53,340 | 25,883 |
| vesting | 13 | O1 | pascard | 9/9 | 498 | 13,773,405 | 54,272 | 26,301 |
| vesting | 14 | external | opshin | 9/9 | 816 | 23,603,098 | 106,245 | 44,000 |
| vesting | 15 | external | plutarch | 9/9 | 822 | 26,997,786 | 99,157 | 44,100 |
| vesting | 16 | O1 | cabol | 9/9 | 1,309 | 33,509,139 | 140,440 | 68,379 |
| vesting | 17 | external | plinth | 9/9 | 2,129 | 23,925,653 | 134,612 | 103,432 |
| escrow | 1 | O3 | cabol | 13/13 | 365 | 8,843,476 | 36,176 | 19,049 |
| escrow | 2 | O3 | adabasic | 13/13 | 367 | 8,597,833 | 36,065 | 19,113 |
| escrow | 3 | O3 | karda | 13/13 | 368 | 8,501,833 | 35,465 | 19,115 |
| escrow | 4 | external | pebble | 13/13 | 367 | 11,506,858 | 38,117 | 19,441 |
| escrow | 5 | O3 | pascard | 13/13 | 394 | 9,238,024 | 39,498 | 20,545 |
| escrow | 6 | O3 | cardalog | 13/13 | 410 | 9,042,273 | 37,700 | 21,131 |
| escrow | 7 | external | moist | 13/13 | 614 | 13,203,144 | 41,589 | 30,632 |
| escrow | 8 | external | aiken | 13/13 | 732 | 21,541,071 | 64,781 | 37,763 |
| escrow | 9 | O1 | cardalog | 13/13 | 819 | 19,958,021 | 81,135 | 42,420 |
| escrow | 10 | O1 | adabasic | 13/13 | 848 | 18,572,338 | 74,937 | 43,239 |
| escrow | 11 | O1 | pascard | 13/13 | 874 | 18,688,480 | 75,569 | 44,428 |
| escrow | 12 | O1 | karda | 13/13 | 950 | 18,284,338 | 73,137 | 47,602 |
| escrow | 13 | external | scalus | 13/13 | 1,276 | 28,287,049 | 105,869 | 64,556 |
| escrow | 14 | external | opshin | 13/13 | 1,298 | 38,991,213 | 167,371 | 69,845 |
| escrow | 15 | external | plutarch | 13/13 | 1,518 | 31,212,739 | 114,433 | 75,909 |
| escrow | 16 | O1 | cabol | 13/13 | 1,699 | 38,099,479 | 162,291 | 87,131 |
| escrow | 17 | external | plinth | 13/13 | 1,893 | 27,153,237 | 149,952 | 94,166 |
| minting | 1 | external | scalus | 10/10 | 235 | 7,419,451 | 18,715 | 12,131 |
| minting | 2 | O3 | cabol | 10/10 | 318 | 6,702,835 | 27,563 | 16,330 |
| minting | 3 | external | aiken | 10/10 | 334 | 10,086,305 | 27,813 | 17,292 |
| minting | 4 | O3 | pascard | 10/10 | 344 | 7,249,645 | 31,303 | 17,729 |
| minting | 5 | external | pebble | 10/10 | 342 | 11,247,468 | 35,121 | 18,149 |
| minting | 6 | O3 | adabasic | 10/10 | 354 | 7,329,645 | 31,803 | 18,204 |
| minting | 7 | O3 | karda | 10/10 | 361 | 7,960,942 | 35,346 | 18,761 |
| minting | 8 | O3 | cardalog | 10/10 | 364 | 8,008,942 | 35,646 | 18,914 |
| minting | 9 | external | moist | 10/10 | 379 | 8,886,386 | 32,425 | 19,452 |
| minting | 10 | external | plutarch | 10/10 | 492 | 16,299,757 | 50,156 | 25,981 |
| minting | 11 | O1 | pascard | 10/10 | 609 | 14,117,028 | 63,838 | 31,761 |
| minting | 12 | O1 | adabasic | 10/10 | 640 | 14,794,835 | 67,014 | 33,357 |
| minting | 13 | O1 | karda | 10/10 | 646 | 15,160,374 | 69,482 | 33,790 |
| minting | 14 | O1 | cardalog | 10/10 | 672 | 15,256,374 | 70,082 | 34,976 |
| minting | 15 | external | opshin | 10/10 | 769 | 23,306,743 | 96,399 | 41,343 |
| minting | 16 | O1 | cabol | 10/10 | 1,099 | 22,255,369 | 100,165 | 56,004 |
| minting | 17 | external | plinth | 10/10 | 1,572 | 19,290,513 | 108,424 | 77,079 |
