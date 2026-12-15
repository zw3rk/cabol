# Top-30 Batch 1 shootout results (v0.4.0 Wave 1 Part 2)

Five permissive Plutus V3 contracts x five CABOL-family languages, compiled at `-O3` (checked) and `-O3 --unchecked`, evaluated through pinned `pluc` on the shared wire vectors in `vectors.py`.

- Result: **PASS**
- Evaluator: `pluc version 0.2.0` — `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`
  - sha256 `83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8`, pinned store True, rev `d35af1cca52894ca70a53b5a095fe9a1ded8cabd`
- Git HEAD: `9e3e2972c823cae41514e9dd5641419ff24d1d6e`
- Protocol parameters: `/Users/angerman/Projects/zw3rk/cabol/comparison/v3-bench/protocol-parameters.json` (sha256 `66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`)
- Compile (checked): `<exe> compile SRC -O3 -o OUT.uplc`
- Compile (unchecked): `<exe> compile SRC --unchecked=ledger-context,fault-guards,purpose,payload-shape,purpose-tag,scriptinfo-payload,txinfo-arity,txoutref-walk,field-kinds -O3 -o OUT.uplc`
- Fee score (first accept): witness_bytes * txFeePerByte + memory * priceMemory + cpu * priceSteps (scripts/cost/fee.py); a score, not a full transaction fee. Rejecting runs print no budget in pluc.

## Size and first-accept cost by contract and language

| Contract | Lang | Flat checked | Flat unchecked | Saved | Fee checked | Fee unchecked |
|---|---|---:|---:|---:|---:|---:|
| escrow3 | CABOL | 1,303 | 1,244 | +59 | 62429.0277388 | 59466.7562848 |
| escrow3 | PasCard | 843 | 750 | +93 | 40666.0856394 | 36465.860024 |
| escrow3 | AdaBasic | 861 | 756 | +105 | 41548.0924394 | 36771.401624 |
| escrow3 | CardaLog | 1,005 | 906 | +99 | 48536.1290738 | 43851.113344 |
| escrow3 | Karda | 974 | 898 | +76 | 46478.5508394 | 43005.554424 |
| propose20 | CABOL | 662 | 614 | +48 | 33652.3926387 | 31556.4260767 |
| propose20 | PasCard | 573 | 498 | +75 | 30140.6212552 | 26335.6103198 |
| propose20 | AdaBasic | 571 | 487 | +84 | 29791.6953402 | 25609.6106434 |
| propose20 | CardaLog | 713 | 591 | +122 | 38934.403044 | 32587.1606931 |
| propose20 | Karda | 742 | 613 | +129 | 39112.9466725 | 32549.0771535 |
| oracle22 | CABOL | 1,527 | 1,428 | +99 | 81404.9192934 | 76429.6149778 |
| oracle22 | PasCard | 973 | 900 | +73 | 51941.0188253 | 48500.5658614 |
| oracle22 | AdaBasic | 967 | 868 | +99 | 51663.3639301 | 46914.641616 |
| oracle22 | CardaLog | 1,105 | 1,000 | +105 | 59405.4759399 | 54349.8524419 |
| oracle22 | Karda | 1,167 | 1,086 | +81 | 62770.2332219 | 58919.4702869 |
| campaign19 | CABOL | 570 | 535 | +35 | 29254.5939059 | 27498.0263686 |
| campaign19 | PasCard | 407 | 342 | +65 | 21063.7178552 | 17861.5986774 |
| campaign19 | AdaBasic | 405 | 347 | +58 | 20959.4942977 | 18126.7652392 |
| campaign19 | CardaLog | 608 | 504 | +104 | 31804.1408566 | 26606.4398589 |
| campaign19 | Karda | 496 | 404 | +92 | 26110.8233237 | 21521.568618 |
| identity12 | CABOL | 1,433 | 1,393 | +40 | 71457.3503953 | 69422.0954198 |
| identity12 | PasCard | 855 | 798 | +57 | 43599.2984853 | 40833.4830993 |
| identity12 | AdaBasic | 673 | 596 | +77 | 34894.8638096 | 31130.3840073 |
| identity12 | CardaLog | 750 | 670 | +80 | 38906.8047453 | 34990.9885897 |
| identity12 | Karda | 1,018 | 914 | +104 | 52522.9364389 | 47267.6114187 |

## First-accept CPU / memory (checked, then unchecked)

| Contract | Lang | CPU checked | Mem checked | CPU unchecked | Mem unchecked |
|---|---|---:|---:|---:|---:|
| escrow3 | CABOL | 15,515,228 | 64,374 | 14,785,488 | 58,938 |
| escrow3 | PasCard | 9,171,314 | 45,907 | 9,328,440 | 43,835 |
| escrow3 | AdaBasic | 9,379,314 | 47,207 | 9,424,440 | 44,435 |
| escrow3 | CardaLog | 11,383,578 | 56,003 | 10,821,640 | 51,003 |
| escrow3 | Karda | 9,283,314 | 46,607 | 9,392,440 | 44,235 |
| propose20 | CABOL | 12,631,547 | 58,053 | 12,860,327 | 58,045 |
| propose20 | PasCard | 13,233,912 | 64,306 | 12,110,838 | 56,957 |
| propose20 | AdaBasic | 12,484,762 | 60,720 | 11,526,554 | 53,493 |
| propose20 | CardaLog | 21,954,640 | 99,055 | 19,035,011 | 85,732 |
| propose20 | Karda | 17,678,725 | 85,378 | 15,253,335 | 73,021 |
| oracle22 | CABOL | 51,835,054 | 177,047 | 50,408,818 | 168,096 |
| oracle22 | PasCard | 31,793,293 | 113,912 | 31,504,134 | 110,314 |
| oracle22 | AdaBasic | 30,669,981 | 115,079 | 30,099,960 | 108,985 |
| oracle22 | CardaLog | 37,417,719 | 135,592 | 36,438,339 | 129,266 |
| oracle22 | Karda | 38,272,139 | 145,560 | 37,596,789 | 141,434 |
| campaign19 | CABOL | 11,846,179 | 52,972 | 11,432,166 | 49,736 |
| campaign19 | PasCard | 8,568,912 | 39,409 | 7,998,094 | 34,193 |
| campaign19 | AdaBasic | 8,458,337 | 39,266 | 8,089,952 | 34,861 |
| campaign19 | CardaLog | 14,841,446 | 64,438 | 13,209,109 | 55,703 |
| campaign19 | Karda | 11,781,397 | 54,998 | 10,572,580 | 47,128 |
| identity12 | CABOL | 25,535,993 | 109,189 | 24,973,838 | 105,121 |
| identity12 | PasCard | 17,654,893 | 76,991 | 17,376,233 | 72,871 |
| identity12 | AdaBasic | 20,029,376 | 61,954 | 19,339,713 | 56,291 |
| identity12 | CardaLog | 22,018,493 | 70,282 | 21,103,857 | 64,565 |
| identity12 | Karda | 22,485,909 | 101,312 | 20,627,347 | 91,861 |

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

## Notes

- Flat = `pluc --output-format flat` byte length; witness = double-CBOR wrap of the Flat bytes (CIP-57 compiledCode). Envelope: Flat < 16,384 B.
- Business vectors must match in both modes (100% parity claim); structural wrong-purpose probes assert in checked mode only.
- Regenerate: `nix develop -c python3 comparison/v3-bench-top30/run_top30.py`
