# Plutus V3 benchmark across all 12 compilers

Each contract ranks the five family compilers at O1 and O3 alongside seven external builds. Lower fees rank first, with ties sorted by Flat size, CPU, memory and compiler name. All rows use the same vectors and pinned evaluator.

CPU and memory are execution units for the first accepting scenario. Fee is the benchmark score in lovelace, including the script witness. See [the benchmark rules](../../README.md#rules-of-the-benchmark) and [the separate validation probes](../../README.md#validation-outside-the-scored-vectors).

## Fee scores in lovelace

Each compiler matched all 62 verdicts. This overview uses O3 for the family. Bold marks the lowest score for each workload.

| Compiler | Auction | Vesting | Escrow | Minting |
|---|---:|---:|---:|---:|
| AdaBasic | 78,764 | 13,686 | 20,935 | 19,687 |
| Aiken | 96,442 | 14,809 | 37,763 | 17,248 |
| CABOL | 91,703 | 14,173 | 20,422 | 18,410 |
| CardaLog | 73,208 | 13,686 | 22,875 | 18,726 |
| Karda | 88,200 | 13,686 | 21,199 | 17,270 |
| Moist | 109,984 | 10,772 | 30,632 | 19,452 |
| OpShin | 174,101 | 44,000 | 69,845 | 41,343 |
| PasCard | 78,825 | 13,686 | 20,676 | 17,798 |
| Pebble | **61,603** | 13,008 | **19,626** | 18,587 |
| Plinth | 161,314 | 103,432 | 94,166 | 77,079 |
| Plutarch | 172,200 | 44,100 | 75,909 | 25,981 |
| Scalus | 93,691 | **9,729** | 64,556 | **12,131** |

## Rankings by contract

Inputs include after O1 after-o1.json, after O3 after-o3.json, reference external.json.

| Contract | Rank | Level | Compiler | Matched/total | Flat (B) | CPU | Memory | Fee (lovelace) |
|---|---|---|---|---|---|---|---|---|
| auction | 1 | external | pebble | 30/30 | 1,206 | 35,236,434 | 99,384 | 61,603 |
| auction | 2 | O3 | cardalog | 30/30 | 1,485 | 25,701,604 | 99,661 | 73,208 |
| auction | 3 | O3 | adabasic | 30/30 | 1,622 | 24,454,519 | 93,054 | 78,764 |
| auction | 4 | O3 | pascard | 30/30 | 1,623 | 24,575,055 | 93,184 | 78,825 |
| auction | 5 | O3 | karda | 30/30 | 1,817 | 26,908,318 | 104,818 | 88,200 |
| auction | 6 | O3 | cabol | 30/30 | 1,855 | 34,967,448 | 126,481 | 91,703 |
| auction | 7 | external | scalus | 30/30 | 1,937 | 33,055,330 | 100,798 | 93,691 |
| auction | 8 | external | aiken | 30/30 | 1,886 | 56,608,385 | 157,927 | 96,442 |
| auction | 9 | external | moist | 30/30 | 2,312 | 30,614,725 | 100,254 | 109,984 |
| auction | 10 | O1 | cardalog | 30/30 | 2,994 | 53,789,979 | 211,435 | 148,078 |
| auction | 11 | O1 | adabasic | 30/30 | 3,193 | 48,525,718 | 193,256 | 155,406 |
| auction | 12 | external | plinth | 30/30 | 3,237 | 49,580,255 | 260,779 | 161,314 |
| auction | 13 | O1 | pascard | 30/30 | 3,340 | 53,693,370 | 213,460 | 163,412 |
| auction | 14 | O1 | karda | 30/30 | 3,507 | 55,609,623 | 221,086 | 171,338 |
| auction | 15 | external | plutarch | 30/30 | 3,510 | 67,338,668 | 219,075 | 172,200 |
| auction | 16 | external | opshin | 30/30 | 3,219 | 107,435,706 | 423,831 | 174,101 |
| auction | 17 | O1 | cabol | 30/30 | 7,497 | 132,684,102 | 573,086 | 372,766 |
| vesting | 1 | external | scalus | 9/9 | 181 | 7,232,219 | 18,498 | 9,729 |
| vesting | 2 | external | moist | 9/9 | 199 | 6,738,343 | 23,474 | 10,772 |
| vesting | 3 | external | pebble | 9/9 | 240 | 8,994,663 | 28,129 | 13,008 |
| vesting | 4 | O3 | adabasic | 9/9 | 263 | 4,856,643 | 25,999 | 13,686 |
| vesting | 5 | O3 | cardalog | 9/9 | 263 | 4,856,643 | 25,999 | 13,686 |
| vesting | 6 | O3 | karda | 9/9 | 263 | 4,856,643 | 25,999 | 13,686 |
| vesting | 7 | O3 | pascard | 9/9 | 263 | 4,856,643 | 25,999 | 13,686 |
| vesting | 8 | O3 | cabol | 9/9 | 271 | 6,233,779 | 26,620 | 14,173 |
| vesting | 9 | external | aiken | 9/9 | 276 | 10,097,383 | 28,991 | 14,809 |
| vesting | 10 | O1 | adabasic | 9/9 | 463 | 12,171,623 | 51,639 | 24,493 |
| vesting | 11 | O1 | cardalog | 9/9 | 463 | 12,171,623 | 51,639 | 24,493 |
| vesting | 12 | O1 | pascard | 9/9 | 463 | 12,171,623 | 51,639 | 24,493 |
| vesting | 13 | O1 | karda | 9/9 | 471 | 12,267,623 | 52,239 | 24,887 |
| vesting | 14 | external | opshin | 9/9 | 816 | 23,603,098 | 106,245 | 44,000 |
| vesting | 15 | external | plutarch | 9/9 | 822 | 26,997,786 | 99,157 | 44,100 |
| vesting | 16 | O1 | cabol | 9/9 | 1,311 | 33,624,289 | 140,672 | 68,489 |
| vesting | 17 | external | plinth | 9/9 | 2,129 | 23,925,653 | 134,612 | 103,432 |
| escrow | 1 | external | pebble | 13/13 | 372 | 11,426,858 | 37,617 | 19,626 |
| escrow | 2 | O3 | cabol | 13/13 | 390 | 9,853,841 | 39,641 | 20,422 |
| escrow | 3 | O3 | pascard | 13/13 | 396 | 8,903,834 | 40,663 | 20,676 |
| escrow | 4 | O3 | adabasic | 13/13 | 400 | 9,095,834 | 41,863 | 20,935 |
| escrow | 5 | O3 | karda | 13/13 | 406 | 9,095,834 | 41,863 | 21,199 |
| escrow | 6 | O3 | cardalog | 13/13 | 443 | 9,353,091 | 42,366 | 22,875 |
| escrow | 7 | external | moist | 13/13 | 614 | 13,203,144 | 41,589 | 30,632 |
| escrow | 8 | external | aiken | 13/13 | 732 | 21,541,071 | 64,781 | 37,763 |
| escrow | 9 | O1 | pascard | 13/13 | 816 | 17,562,287 | 74,501 | 41,733 |
| escrow | 10 | O1 | adabasic | 13/13 | 821 | 17,706,287 | 75,401 | 42,015 |
| escrow | 11 | O1 | cardalog | 13/13 | 815 | 19,091,970 | 81,599 | 42,209 |
| escrow | 12 | O1 | karda | 13/13 | 924 | 17,418,287 | 73,601 | 46,423 |
| escrow | 13 | external | scalus | 13/13 | 1,276 | 28,287,049 | 105,869 | 64,556 |
| escrow | 14 | external | opshin | 13/13 | 1,298 | 38,991,213 | 167,371 | 69,845 |
| escrow | 15 | external | plutarch | 13/13 | 1,518 | 31,212,739 | 114,433 | 75,909 |
| escrow | 16 | O1 | cabol | 13/13 | 1,703 | 38,331,736 | 162,755 | 87,351 |
| escrow | 17 | external | plinth | 13/13 | 1,893 | 27,153,237 | 149,952 | 94,166 |
| minting | 1 | external | scalus | 10/10 | 235 | 7,419,451 | 18,715 | 12,131 |
| minting | 2 | external | aiken | 10/10 | 333 | 10,086,305 | 27,813 | 17,248 |
| minting | 3 | O3 | karda | 10/10 | 331 | 6,727,641 | 33,910 | 17,270 |
| minting | 4 | O3 | pascard | 10/10 | 344 | 6,636,393 | 33,268 | 17,798 |
| minting | 5 | O3 | cabol | 10/10 | 359 | 7,517,587 | 31,328 | 18,410 |
| minting | 6 | external | pebble | 10/10 | 351 | 11,343,468 | 35,721 | 18,587 |
| minting | 7 | O3 | cardalog | 10/10 | 360 | 7,228,849 | 36,412 | 18,726 |
| minting | 8 | external | moist | 10/10 | 379 | 8,886,386 | 32,425 | 19,452 |
| minting | 9 | O3 | adabasic | 10/10 | 386 | 6,790,826 | 33,779 | 19,687 |
| minting | 10 | external | plutarch | 10/10 | 492 | 16,299,757 | 50,156 | 25,981 |
| minting | 11 | O1 | pascard | 10/10 | 594 | 12,972,495 | 63,469 | 30,997 |
| minting | 12 | O1 | karda | 10/10 | 610 | 13,679,841 | 67,013 | 31,957 |
| minting | 13 | O1 | adabasic | 10/10 | 635 | 13,746,302 | 67,245 | 33,075 |
| minting | 14 | O1 | cardalog | 10/10 | 657 | 14,181,049 | 69,515 | 34,205 |
| minting | 15 | external | opshin | 10/10 | 769 | 23,306,743 | 96,399 | 41,343 |
| minting | 16 | O1 | cabol | 10/10 | 1,355 | 24,140,061 | 108,960 | 67,911 |
| minting | 17 | external | plinth | 10/10 | 1,572 | 19,290,513 | 108,424 | 77,079 |
