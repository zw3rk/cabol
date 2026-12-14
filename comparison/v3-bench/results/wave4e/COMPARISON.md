# Plutus V3 benchmark across all 12 compilers

Each contract ranks the five family compilers at O1 and O3 alongside seven external builds. Lower fees rank first, with ties sorted by Flat size, CPU, memory and compiler name. All rows use the same vectors and pinned evaluator.

CPU and memory are execution units for the first accepting scenario. Fee is the benchmark score in lovelace, including the script witness. See [the benchmark rules](../../README.md#rules-of-the-benchmark) and [the separate validation probes](../../README.md#validation-outside-the-scored-vectors).

## Fee scores in lovelace

Each compiler matched all 62 verdicts. This overview uses O3 for the family. Bold marks the lowest score for each workload.

| Compiler | Auction | Vesting | Escrow | Minting |
|---|---:|---:|---:|---:|
| AdaBasic | 69,029 | 13,030 | **18,064** | 17,103 |
| Aiken | 96,442 | 14,809 | 37,763 | 17,292 |
| CABOL | 80,287 | 13,999 | 19,153 | 18,065 |
| CardaLog | 66,920 | 13,030 | 19,869 | 17,960 |
| Karda | 71,316 | 13,030 | 18,103 | 16,745 |
| Moist | 109,984 | 10,772 | 30,632 | 19,452 |
| OpShin | 174,101 | 44,000 | 69,845 | 41,343 |
| PasCard | 70,591 | 13,030 | 18,080 | 16,605 |
| Pebble | **59,686** | 12,383 | 19,441 | 18,149 |
| Plinth | 161,314 | 103,432 | 94,166 | 77,079 |
| Plutarch | 172,200 | 44,100 | 75,909 | 25,981 |
| Scalus | 93,691 | **9,729** | 64,556 | **12,131** |

## Rankings by contract

Inputs include after O1 after-o1.json, after O3 after-o3.json, reference external.json, O3 compiler 4d9e4bd0a, Aiken 1.1.24 and Pebble 0.7.1 refreshed from 161fd983e.

| Contract | Rank | Level | Compiler | Matched/total | Flat (B) | CPU | Memory | Fee (lovelace) |
|---|---|---|---|---|---|---|---|---|
| auction | 1 | external | pebble | 30/30 | 1,167 | 34,772,434 | 96,484 | 59,686 |
| auction | 2 | O3 | cardalog | 30/30 | 1,356 | 23,532,239 | 91,770 | 66,920 |
| auction | 3 | O3 | adabasic | 30/30 | 1,419 | 21,680,676 | 82,604 | 69,029 |
| auction | 4 | O3 | pascard | 30/30 | 1,454 | 21,877,261 | 82,735 | 70,591 |
| auction | 5 | O3 | karda | 30/30 | 1,456 | 23,451,775 | 91,800 | 71,316 |
| auction | 6 | O3 | cabol | 30/30 | 1,615 | 32,060,218 | 115,269 | 80,287 |
| auction | 7 | external | scalus | 30/30 | 1,937 | 33,055,330 | 100,798 | 93,691 |
| auction | 8 | external | aiken | 30/30 | 1,886 | 56,608,385 | 157,927 | 96,442 |
| auction | 9 | external | moist | 30/30 | 2,312 | 30,614,725 | 100,254 | 109,984 |
| auction | 10 | O1 | cardalog | 30/30 | 2,869 | 51,347,655 | 202,711 | 141,899 |
| auction | 11 | O1 | adabasic | 30/30 | 3,070 | 46,131,394 | 184,832 | 149,335 |
| auction | 12 | O1 | pascard | 30/30 | 3,217 | 51,299,046 | 205,036 | 157,341 |
| auction | 13 | external | plinth | 30/30 | 3,237 | 49,580,255 | 260,779 | 161,314 |
| auction | 14 | O1 | karda | 30/30 | 3,355 | 52,762,091 | 210,460 | 163,832 |
| auction | 15 | external | plutarch | 30/30 | 3,510 | 67,338,668 | 219,075 | 172,200 |
| auction | 16 | external | opshin | 30/30 | 3,219 | 107,435,706 | 423,831 | 174,101 |
| auction | 17 | O1 | cabol | 30/30 | 7,487 | 132,159,032 | 571,758 | 372,211 |
| vesting | 1 | external | scalus | 9/9 | 181 | 7,232,219 | 18,498 | 9,729 |
| vesting | 2 | external | moist | 9/9 | 199 | 6,738,343 | 23,474 | 10,772 |
| vesting | 3 | external | pebble | 9/9 | 228 | 8,770,663 | 26,729 | 12,383 |
| vesting | 4 | O3 | adabasic | 9/9 | 252 | 4,597,493 | 24,867 | 13,030 |
| vesting | 5 | O3 | cardalog | 9/9 | 252 | 4,597,493 | 24,867 | 13,030 |
| vesting | 6 | O3 | karda | 9/9 | 252 | 4,597,493 | 24,867 | 13,030 |
| vesting | 7 | O3 | pascard | 9/9 | 252 | 4,597,493 | 24,867 | 13,030 |
| vesting | 8 | O3 | cabol | 9/9 | 268 | 6,070,629 | 26,088 | 13,999 |
| vesting | 9 | external | aiken | 9/9 | 276 | 10,097,383 | 28,991 | 14,809 |
| vesting | 10 | O1 | adabasic | 9/9 | 460 | 12,008,473 | 51,107 | 24,319 |
| vesting | 11 | O1 | cardalog | 9/9 | 460 | 12,008,473 | 51,107 | 24,319 |
| vesting | 12 | O1 | pascard | 9/9 | 460 | 12,008,473 | 51,107 | 24,319 |
| vesting | 13 | O1 | karda | 9/9 | 468 | 12,104,473 | 51,707 | 24,712 |
| vesting | 14 | external | opshin | 9/9 | 816 | 23,603,098 | 106,245 | 44,000 |
| vesting | 15 | external | plutarch | 9/9 | 822 | 26,997,786 | 99,157 | 44,100 |
| vesting | 16 | O1 | cabol | 9/9 | 1,309 | 33,509,139 | 140,440 | 68,379 |
| vesting | 17 | external | plinth | 9/9 | 2,129 | 23,925,653 | 134,612 | 103,432 |
| escrow | 1 | O3 | adabasic | 13/13 | 346 | 7,340,275 | 35,465 | 18,064 |
| escrow | 2 | O3 | pascard | 13/13 | 347 | 7,276,275 | 35,065 | 18,080 |
| escrow | 3 | O3 | karda | 13/13 | 348 | 7,228,275 | 34,765 | 18,103 |
| escrow | 4 | O3 | cabol | 13/13 | 367 | 8,886,659 | 36,408 | 19,153 |
| escrow | 5 | external | pebble | 13/13 | 367 | 11,506,858 | 38,117 | 19,441 |
| escrow | 6 | O3 | cardalog | 13/13 | 385 | 7,693,532 | 36,568 | 19,869 |
| escrow | 7 | external | moist | 13/13 | 614 | 13,203,144 | 41,589 | 30,632 |
| escrow | 8 | external | aiken | 13/13 | 732 | 21,541,071 | 64,781 | 37,763 |
| escrow | 9 | O1 | pascard | 13/13 | 797 | 16,923,548 | 72,404 | 40,730 |
| escrow | 10 | O1 | adabasic | 13/13 | 803 | 17,067,548 | 73,304 | 41,056 |
| escrow | 11 | O1 | cardalog | 13/13 | 797 | 18,453,231 | 79,502 | 41,250 |
| escrow | 12 | O1 | karda | 13/13 | 904 | 16,779,548 | 71,504 | 45,376 |
| escrow | 13 | external | scalus | 13/13 | 1,276 | 28,287,049 | 105,869 | 64,556 |
| escrow | 14 | external | opshin | 13/13 | 1,298 | 38,991,213 | 167,371 | 69,845 |
| escrow | 15 | external | plutarch | 13/13 | 1,518 | 31,212,739 | 114,433 | 75,909 |
| escrow | 16 | O1 | cabol | 13/13 | 1,699 | 38,099,479 | 162,291 | 87,131 |
| escrow | 17 | external | plinth | 13/13 | 1,893 | 27,153,237 | 149,952 | 94,166 |
| minting | 1 | external | scalus | 10/10 | 235 | 7,419,451 | 18,715 | 12,131 |
| minting | 2 | O3 | pascard | 10/10 | 321 | 6,024,087 | 30,903 | 16,605 |
| minting | 3 | O3 | karda | 10/10 | 321 | 6,399,384 | 32,846 | 16,745 |
| minting | 4 | O3 | adabasic | 10/10 | 332 | 6,056,087 | 31,103 | 17,103 |
| minting | 5 | external | aiken | 10/10 | 334 | 10,086,305 | 27,813 | 17,292 |
| minting | 6 | O3 | cardalog | 10/10 | 345 | 6,852,592 | 35,048 | 17,960 |
| minting | 7 | O3 | cabol | 10/10 | 353 | 7,194,147 | 30,332 | 18,065 |
| minting | 8 | external | pebble | 10/10 | 342 | 11,247,468 | 35,121 | 18,149 |
| minting | 9 | external | moist | 10/10 | 379 | 8,886,386 | 32,425 | 19,452 |
| minting | 10 | external | plutarch | 10/10 | 492 | 16,299,757 | 50,156 | 25,981 |
| minting | 11 | O1 | pascard | 10/10 | 591 | 12,740,238 | 63,005 | 30,822 |
| minting | 12 | O1 | karda | 10/10 | 606 | 13,447,584 | 66,549 | 31,737 |
| minting | 13 | O1 | adabasic | 10/10 | 632 | 13,514,045 | 66,781 | 32,900 |
| minting | 14 | O1 | cardalog | 10/10 | 654 | 13,948,792 | 69,051 | 34,030 |
| minting | 15 | external | opshin | 10/10 | 769 | 23,306,743 | 96,399 | 41,343 |
| minting | 16 | O1 | cabol | 10/10 | 1,352 | 23,907,804 | 108,496 | 67,736 |
| minting | 17 | external | plinth | 10/10 | 1,572 | 19,290,513 | 108,424 | 77,079 |
