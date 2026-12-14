# Plutus V3 benchmark across all 12 compilers

Each contract ranks the five family compilers at O1, O3 (checked) and O3 --unchecked alongside seven external builds. Lower fees rank first, with ties sorted by Flat size, CPU, memory and compiler name. All rows use the same vectors and pinned evaluator.

CPU and memory are execution units for the first accepting scenario. Fee is the benchmark score in lovelace, including the script witness. See [the benchmark rules](../../README.md#rules-of-the-benchmark) and [the separate validation probes](../../README.md#validation-outside-the-scored-vectors).

## Fee scores in lovelace

Each compiler matched all 62 verdicts. This overview uses O3 for the family, with the five `--unchecked` family rows below their checked counterparts. Bold marks the lowest score for each workload.

| Compiler | Auction | Vesting | Escrow | Minting |
|---|---:|---:|---:|---:|
| AdaBasic | 68,635 | 13,030 | **18,064** | 16,957 |
| AdaBasic (--unchecked) | 71,780 | 14,777 | 19,766 | 18,856 |
| Aiken | 96,442 | 14,809 | 37,763 | 17,292 |
| CABOL | 79,929 | 13,894 | 19,049 | 16,330 |
| CABOL (--unchecked) | 78,108 | 14,319 | 19,474 | 18,147 |
| CardaLog | 66,546 | 13,030 | 19,869 | 17,777 |
| CardaLog (--unchecked) | 68,936 | 14,777 | 21,974 | 19,567 |
| Karda | 70,898 | 13,030 | 18,103 | 17,624 |
| Karda (--unchecked) | 72,093 | 14,777 | 19,768 | 19,523 |
| Moist | 109,984 | 10,772 | 30,632 | 19,452 |
| OpShin | 174,101 | 44,000 | 69,845 | 41,343 |
| PasCard | 70,194 | 13,030 | 18,080 | 16,636 |
| PasCard (--unchecked) | 72,746 | 14,061 | 18,979 | 18,470 |
| Pebble | **59,686** | 12,383 | 19,441 | 18,149 |
| Plinth | 161,314 | 103,432 | 94,166 | 77,079 |
| Plutarch | 172,200 | 44,100 | 75,909 | 25,981 |
| Scalus | 93,691 | **9,729** | 64,556 | **12,131** |

## Rankings by contract

Inputs include after O1 after-o1.json, after O3 after-o3.json, reference external.json, after O3-unchecked after-o3-unchecked.json, Aiken 1.1.24 and Pebble 0.7.1 refreshed from 161fd983e.

| Contract | Rank | Level | Compiler | Matched/total | Flat (B) | CPU | Memory | Fee (lovelace) |
|---|---|---|---|---|---|---|---|---|
| auction | 1 | external | pebble | 30/30 | 1,167 | 34,772,434 | 96,484 | 59,686 |
| auction | 2 | O3 | cardalog | 30/30 | 1,349 | 23,359,507 | 90,842 | 66,546 |
| auction | 3 | O3 | adabasic | 30/30 | 1,412 | 21,459,944 | 81,376 | 68,635 |
| auction | 4 | O3-unchecked | cardalog | 30/30 | 1,393 | 25,714,999 | 95,770 | 68,936 |
| auction | 5 | O3 | pascard | 30/30 | 1,446 | 21,752,529 | 82,107 | 70,194 |
| auction | 6 | O3 | karda | 30/30 | 1,448 | 23,279,043 | 90,872 | 70,898 |
| auction | 7 | O3-unchecked | adabasic | 30/30 | 1,474 | 23,724,253 | 85,772 | 71,780 |
| auction | 8 | O3-unchecked | karda | 30/30 | 1,466 | 25,511,352 | 95,068 | 72,093 |
| auction | 9 | O3-unchecked | pascard | 30/30 | 1,495 | 23,968,838 | 86,203 | 72,746 |
| auction | 10 | O3-unchecked | cabol | 30/30 | 1,569 | 31,794,692 | 112,919 | 78,108 |
| auction | 11 | O3 | cabol | 30/30 | 1,608 | 31,930,669 | 114,573 | 79,929 |
| auction | 12 | external | scalus | 30/30 | 1,937 | 33,055,330 | 100,798 | 93,691 |
| auction | 13 | external | aiken | 30/30 | 1,886 | 56,608,385 | 157,927 | 96,442 |
| auction | 14 | external | moist | 30/30 | 2,312 | 30,614,725 | 100,254 | 109,984 |
| auction | 15 | O1 | cardalog | 30/30 | 2,869 | 51,347,655 | 202,711 | 141,899 |
| auction | 16 | O1 | adabasic | 30/30 | 3,070 | 46,131,394 | 184,832 | 149,335 |
| auction | 17 | O1 | pascard | 30/30 | 3,217 | 51,299,046 | 205,036 | 157,341 |
| auction | 18 | external | plinth | 30/30 | 3,237 | 49,580,255 | 260,779 | 161,314 |
| auction | 19 | O1 | karda | 30/30 | 3,355 | 52,762,091 | 210,460 | 163,832 |
| auction | 20 | external | plutarch | 30/30 | 3,510 | 67,338,668 | 219,075 | 172,200 |
| auction | 21 | external | opshin | 30/30 | 3,219 | 107,435,706 | 423,831 | 174,101 |
| auction | 22 | O1 | cabol | 30/30 | 7,487 | 132,159,032 | 571,758 | 372,211 |
| vesting | 1 | external | scalus | 9/9 | 181 | 7,232,219 | 18,498 | 9,729 |
| vesting | 2 | external | moist | 9/9 | 199 | 6,738,343 | 23,474 | 10,772 |
| vesting | 3 | external | pebble | 9/9 | 228 | 8,770,663 | 26,729 | 12,383 |
| vesting | 4 | O3 | adabasic | 9/9 | 252 | 4,597,493 | 24,867 | 13,030 |
| vesting | 5 | O3 | cardalog | 9/9 | 252 | 4,597,493 | 24,867 | 13,030 |
| vesting | 6 | O3 | karda | 9/9 | 252 | 4,597,493 | 24,867 | 13,030 |
| vesting | 7 | O3 | pascard | 9/9 | 252 | 4,597,493 | 24,867 | 13,030 |
| vesting | 8 | O3 | cabol | 9/9 | 266 | 6,027,446 | 25,856 | 13,894 |
| vesting | 9 | O3-unchecked | pascard | 9/9 | 267 | 6,479,227 | 27,420 | 14,061 |
| vesting | 10 | O3-unchecked | cabol | 9/9 | 272 | 6,579,369 | 27,952 | 14,319 |
| vesting | 11 | O3-unchecked | adabasic | 9/9 | 281 | 6,781,802 | 28,763 | 14,777 |
| vesting | 12 | O3-unchecked | cardalog | 9/9 | 281 | 6,781,802 | 28,763 | 14,777 |
| vesting | 13 | O3-unchecked | karda | 9/9 | 281 | 6,781,802 | 28,763 | 14,777 |
| vesting | 14 | external | aiken | 9/9 | 276 | 10,097,383 | 28,991 | 14,809 |
| vesting | 15 | O1 | adabasic | 9/9 | 460 | 12,008,473 | 51,107 | 24,319 |
| vesting | 16 | O1 | cardalog | 9/9 | 460 | 12,008,473 | 51,107 | 24,319 |
| vesting | 17 | O1 | pascard | 9/9 | 460 | 12,008,473 | 51,107 | 24,319 |
| vesting | 18 | O1 | karda | 9/9 | 468 | 12,104,473 | 51,707 | 24,712 |
| vesting | 19 | external | opshin | 9/9 | 816 | 23,603,098 | 106,245 | 44,000 |
| vesting | 20 | external | plutarch | 9/9 | 822 | 26,997,786 | 99,157 | 44,100 |
| vesting | 21 | O1 | cabol | 9/9 | 1,309 | 33,509,139 | 140,440 | 68,379 |
| vesting | 22 | external | plinth | 9/9 | 2,129 | 23,925,653 | 134,612 | 103,432 |
| escrow | 1 | O3 | adabasic | 13/13 | 346 | 7,340,275 | 35,465 | 18,064 |
| escrow | 2 | O3 | pascard | 13/13 | 347 | 7,276,275 | 35,065 | 18,080 |
| escrow | 3 | O3 | karda | 13/13 | 348 | 7,228,275 | 34,765 | 18,103 |
| escrow | 4 | O3-unchecked | pascard | 13/13 | 361 | 9,158,009 | 37,618 | 18,979 |
| escrow | 5 | O3 | cabol | 13/13 | 365 | 8,843,476 | 36,176 | 19,049 |
| escrow | 6 | external | pebble | 13/13 | 367 | 11,506,858 | 38,117 | 19,441 |
| escrow | 7 | O3-unchecked | cabol | 13/13 | 371 | 9,395,399 | 38,272 | 19,474 |
| escrow | 8 | O3-unchecked | adabasic | 13/13 | 376 | 9,524,584 | 39,361 | 19,766 |
| escrow | 9 | O3-unchecked | karda | 13/13 | 377 | 9,428,584 | 38,761 | 19,768 |
| escrow | 10 | O3 | cardalog | 13/13 | 385 | 7,693,532 | 36,568 | 19,869 |
| escrow | 11 | O3-unchecked | cardalog | 13/13 | 423 | 10,001,024 | 41,196 | 21,974 |
| escrow | 12 | external | moist | 13/13 | 614 | 13,203,144 | 41,589 | 30,632 |
| escrow | 13 | external | aiken | 13/13 | 732 | 21,541,071 | 64,781 | 37,763 |
| escrow | 14 | O1 | pascard | 13/13 | 797 | 16,923,548 | 72,404 | 40,730 |
| escrow | 15 | O1 | adabasic | 13/13 | 803 | 17,067,548 | 73,304 | 41,056 |
| escrow | 16 | O1 | cardalog | 13/13 | 797 | 18,453,231 | 79,502 | 41,250 |
| escrow | 17 | O1 | karda | 13/13 | 904 | 16,779,548 | 71,504 | 45,376 |
| escrow | 18 | external | scalus | 13/13 | 1,276 | 28,287,049 | 105,869 | 64,556 |
| escrow | 19 | external | opshin | 13/13 | 1,298 | 38,991,213 | 167,371 | 69,845 |
| escrow | 20 | external | plutarch | 13/13 | 1,518 | 31,212,739 | 114,433 | 75,909 |
| escrow | 21 | O1 | cabol | 13/13 | 1,699 | 38,099,479 | 162,291 | 87,131 |
| escrow | 22 | external | plinth | 13/13 | 1,893 | 27,153,237 | 149,952 | 94,166 |
| minting | 1 | external | scalus | 10/10 | 235 | 7,419,451 | 18,715 | 12,131 |
| minting | 2 | O3 | cabol | 10/10 | 318 | 6,702,835 | 27,563 | 16,330 |
| minting | 3 | O3 | pascard | 10/10 | 322 | 5,992,087 | 30,703 | 16,636 |
| minting | 4 | O3 | adabasic | 10/10 | 329 | 6,024,087 | 30,903 | 16,957 |
| minting | 5 | external | aiken | 10/10 | 334 | 10,086,305 | 27,813 | 17,292 |
| minting | 6 | O3 | karda | 10/10 | 338 | 6,703,384 | 34,746 | 17,624 |
| minting | 7 | O3 | cardalog | 10/10 | 341 | 6,751,384 | 35,046 | 17,777 |
| minting | 8 | O3-unchecked | cabol | 10/10 | 351 | 7,768,232 | 32,555 | 18,147 |
| minting | 9 | external | pebble | 10/10 | 342 | 11,247,468 | 35,121 | 18,149 |
| minting | 10 | O3-unchecked | pascard | 10/10 | 355 | 8,176,396 | 34,599 | 18,470 |
| minting | 11 | O3-unchecked | adabasic | 10/10 | 363 | 8,256,396 | 35,099 | 18,856 |
| minting | 12 | external | moist | 10/10 | 379 | 8,886,386 | 32,425 | 19,452 |
| minting | 13 | O3-unchecked | karda | 10/10 | 372 | 8,935,693 | 38,942 | 19,523 |
| minting | 14 | O3-unchecked | cardalog | 10/10 | 373 | 8,935,693 | 38,942 | 19,567 |
| minting | 15 | external | plutarch | 10/10 | 492 | 16,299,757 | 50,156 | 25,981 |
| minting | 16 | O1 | pascard | 10/10 | 586 | 12,612,238 | 62,205 | 30,547 |
| minting | 17 | O1 | adabasic | 10/10 | 618 | 13,290,045 | 65,381 | 32,187 |
| minting | 18 | O1 | karda | 10/10 | 623 | 13,655,584 | 67,849 | 32,575 |
| minting | 19 | O1 | cardalog | 10/10 | 650 | 13,751,584 | 68,449 | 33,805 |
| minting | 20 | external | opshin | 10/10 | 769 | 23,306,743 | 96,399 | 41,343 |
| minting | 21 | O1 | cabol | 10/10 | 1,099 | 22,255,369 | 100,165 | 56,004 |
| minting | 22 | external | plinth | 10/10 | 1,572 | 19,290,513 | 108,424 | 77,079 |
