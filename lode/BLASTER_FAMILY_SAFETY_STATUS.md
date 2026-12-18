# Blaster 5-Language Safety-Invariant Falsification Status

Falsified: 120/120 (cabol 24, pascard 24, adabasic 24, cardalog 24, karda 24)

Every cell: compiled with the real language CLI, counterexample accepted by real `pluc` and by Eval_reference (`<lang> run`), and the intended safety invariant violated (`invariantHolds: false`).

Non-CABOL `ctf-02-vesting` Lean 4 `safety_falsified` proofs:

- adabasic: `CabolBlasterSafety.Family.VestingAdaBasic` theorem `safety_falsified` axioms ['propext', 'Classical.choice', 'Quot.sound']
- cardalog: `CabolBlasterSafety.Family.VestingCardaLog` theorem `safety_falsified` axioms ['propext', 'Classical.choice', 'Quot.sound']
- karda: `CabolBlasterSafety.Family.VestingKarda` theorem `safety_falsified` axioms ['propext', 'Classical.choice', 'Quot.sound']
- pascard: `CabolBlasterSafety.Family.VestingPascard` theorem `safety_falsified` axioms ['propext', 'Classical.choice', 'Quot.sound']

| lang | id | plucCpu | plucMem | uplcHash |
|---|---|---|---|---|
| cabol | bank-00-core-invariant | 38357654 | 163238 | `f6439b71d0e7` |
| cabol | bank-01-deposit | 26691384 | 137774 | `df65ed6c6f90` |
| cabol | bank-02-mutual-exclusion | 24540653 | 130945 | `5767263c1e54` |
| cabol | bank-03-increase-balance | 13264070 | 68722 | `eb2a21019020` |
| cabol | bank-04-lifecycle | 26385350 | 136241 | `d0a6d9481562` |
| cabol | bank-05-misconfiguration | 26720288 | 137945 | `897acce6b273` |
| cabol | bank-06-free-mint | 7313203 | 36501 | `56c11f66bcd3` |
| cabol | bank-07-no-mint-no-problem | 26627384 | 137374 | `b0c6e7125e6e` |
| cabol | bank-08-self-collision | 31926431 | 165308 | `dc97bf964401` |
| cabol | bank-09-twin-bank | 84102758 | 410172 | `eda79edd8f75` |
| cabol | bank-10-transfer | 43276309 | 226039 | `6d84362add89` |
| cabol | bank-11-cheques | 80547533 | 132535 | `56a79587a7a4` |
| cabol | bank-12-free-pass | 80993444 | 133640 | `dad57ce2ce50` |
| cabol | bank-13-almost-there | 88503007 | 161271 | `15d83e397531` |
| cabol | ctf-01-sell-nft | 8029950 | 29255 | `36ed16cbbf74` |
| cabol | ctf-02-vesting | 9105099 | 40038 | `a801a42a942d` |
| cabol | ctf-03-multisig-treasury | 32896698 | 149433 | `1f92f1ae5faf` |
| cabol | ctf-04-tipjar | 29620791 | 91602 | `4d1b73d625b2` |
| cabol | ctf-05-purchase-offer | 12458822 | 52319 | `9ea8f3fd1442` |
| cabol | ctf-06-tipjar-v2 | 36845578 | 178122 | `6c01be1ef25f` |
| cabol | ctf-07-multisig-treasury-v2 | 38835148 | 182908 | `4fef2d9f10c9` |
| cabol | ctf-08-lending | 27482169 | 115245 | `376605f03a8b` |
| cabol | ctf-09-multisig-treasury-v3 | 31210658 | 137870 | `0e8d06d956c6` |
| cabol | ctf-10-king-of-cardano | 28925907 | 122216 | `aaa1ea425db8` |
| pascard | bank-00-core-invariant | 28711805 | 127093 | `62fe2c110ffb` |
| pascard | bank-01-deposit | 20063994 | 109166 | `4f4d15d3a031` |
| pascard | bank-02-mutual-exclusion | 23539799 | 129670 | `e94dd662b6bb` |
| pascard | bank-03-increase-balance | 12566246 | 65621 | `3aa361249e79` |
| pascard | bank-04-lifecycle | 19754669 | 107701 | `64affb1e5322` |
| pascard | bank-05-misconfiguration | 19754669 | 107701 | `9e6b29ffdb96` |
| pascard | bank-06-free-mint | 6288878 | 32731 | `af3c6ffbbe6e` |
| pascard | bank-07-no-mint-no-problem | 19999994 | 108766 | `004220c00d20` |
| pascard | bank-08-self-collision | 24083974 | 131592 | `ee8a0c50eded` |
| pascard | bank-09-twin-bank | 64661594 | 319593 | `7a432e1bb5c0` |
| pascard | bank-10-transfer | 34822134 | 191640 | `67a4f5935a77` |
| pascard | bank-11-cheques | 78286635 | 125057 | `240209296230` |
| pascard | bank-12-free-pass | 78732546 | 126162 | `042b90967737` |
| pascard | bank-13-almost-there | 87238153 | 159301 | `3c804d047ea5` |
| pascard | ctf-01-sell-nft | 6035171 | 20178 | `4ff45b418c4c` |
| pascard | ctf-02-vesting | 5459360 | 28564 | `f41d286cc862` |
| pascard | ctf-03-multisig-treasury | 32629280 | 152914 | `166a41c0bdce` |
| pascard | ctf-04-tipjar | 23905571 | 63737 | `b25d62649244` |
| pascard | ctf-05-purchase-offer | 8294357 | 27095 | `a52f2eaacf85` |
| pascard | ctf-06-tipjar-v2 | 19549546 | 86921 | `2f9569bcb0b6` |
| pascard | ctf-07-multisig-treasury-v2 | 24813077 | 119237 | `b5750052426a` |
| pascard | ctf-08-lending | 20959237 | 87207 | `24134ca54525` |
| pascard | ctf-09-multisig-treasury-v3 | 18175893 | 74912 | `a04666ed847e` |
| pascard | ctf-10-king-of-cardano | 20615206 | 78849 | `0c7caacc8402` |
| adabasic | bank-00-core-invariant | 30151805 | 136093 | `09aa8c2cf094` |
| adabasic | bank-01-deposit | 21087994 | 115566 | `d65d36f680b3` |
| adabasic | bank-02-mutual-exclusion | 22950847 | 128878 | `1cb332e9b7ac` |
| adabasic | bank-03-increase-balance | 11993294 | 64929 | `e7bbbdbc47f2` |
| adabasic | bank-04-lifecycle | 20778669 | 114101 | `5b43cfc2044f` |
| adabasic | bank-05-misconfiguration | 20778669 | 114101 | `20104e979fd5` |
| adabasic | bank-06-free-mint | 6416878 | 33531 | `9a35832f8489` |
| adabasic | bank-07-no-mint-no-problem | 21023994 | 115166 | `9ec11d8a5e55` |
| adabasic | bank-08-self-collision | 25363974 | 139592 | `68802d1dd025` |
| adabasic | bank-09-twin-bank | 66808642 | 335901 | `33ffaf6e9ba2` |
| adabasic | bank-10-transfer | 35903658 | 199844 | `1aedd8812b08` |
| adabasic | bank-11-cheques | 77921683 | 125665 | `9664fbf481ea` |
| adabasic | bank-12-free-pass | 78367594 | 126770 | `f47b1c50baba` |
| adabasic | bank-13-almost-there | 86334540 | 158865 | `50d45b45dca5` |
| adabasic | ctf-01-sell-nft | 6131171 | 20778 | `23435b1f79c9` |
| adabasic | ctf-02-vesting | 5459360 | 28564 | `1a264899a1b0` |
| adabasic | ctf-03-multisig-treasury | 31719796 | 152478 | `45d2f58f7b5c` |
| adabasic | ctf-04-tipjar | 24130272 | 65205 | `8c4b3e638137` |
| adabasic | ctf-05-purchase-offer | 8390357 | 27695 | `169ddae3bf6a` |
| adabasic | ctf-06-tipjar-v2 | 20285546 | 91521 | `ed167a2c31f1` |
| adabasic | ctf-07-multisig-treasury-v2 | 25901077 | 126037 | `b3e94c56af28` |
| adabasic | ctf-08-lending | 21887237 | 93007 | `8666e0014115` |
| adabasic | ctf-09-multisig-treasury-v3 | 18783893 | 78712 | `459b3251d09f` |
| adabasic | ctf-10-king-of-cardano | 21415206 | 83849 | `14f4b6d05fb4` |
| cardalog | bank-00-core-invariant | 30947838 | 136115 | `67987136da21` |
| cardalog | bank-01-deposit | 22050075 | 117354 | `f9e89e0033d5` |
| cardalog | bank-02-mutual-exclusion | 15284528 | 73355 | `a3a8fc4a28f2` |
| cardalog | bank-03-increase-balance | 8715990 | 45972 | `cd0f19bd9b05` |
| cardalog | bank-04-lifecycle | 21745494 | 115821 | `644e01b62b5d` |
| cardalog | bank-05-misconfiguration | 21745494 | 115821 | `f53d4bd3e7e5` |
| cardalog | bank-06-free-mint | 7154116 | 37729 | `7558725582f4` |
| cardalog | bank-07-no-mint-no-problem | 21986075 | 116954 | `1125bfa83e36` |
| cardalog | bank-08-self-collision | 27584471 | 147984 | `58b9dde961ac` |
| cardalog | bank-09-twin-bank | 68463185 | 333317 | `b7253f047151` |
| cardalog | bank-10-transfer | 34078941 | 182384 | `ec70d0954e68` |
| cardalog | bank-11-cheques | 72530524 | 91854 | `8beaf020fe49` |
| cardalog | bank-12-free-pass | 72928435 | 92659 | `149f9ead61af` |
| cardalog | bank-13-almost-there | 87260471 | 96753 | `68ec69c95f88` |
| cardalog | ctf-01-sell-nft | 5629083 | 18513 | `df92262aa1f0` |
| cardalog | ctf-02-vesting | 5742435 | 30404 | `d7663cca3bf3` |
| cardalog | ctf-03-multisig-treasury | 20426755 | 84677 | `9251529a7d83` |
| cardalog | ctf-04-tipjar | 26888360 | 78605 | `d8679f8adbb8` |
| cardalog | ctf-05-purchase-offer | 7064854 | 23875 | `761e6730a362` |
| cardalog | ctf-06-tipjar-v2 | 20097855 | 90139 | `91ecfd1d6b1d` |
| cardalog | ctf-07-multisig-treasury-v2 | 26001010 | 124561 | `c0c747f647e5` |
| cardalog | ctf-08-lending | 23080901 | 95423 | `0fc308431863` |
| cardalog | ctf-09-multisig-treasury-v3 | 20080590 | 85176 | `0433d1797115` |
| cardalog | ctf-10-king-of-cardano | 21297187 | 81739 | `d9374bc579ec` |
| karda | bank-00-core-invariant | 30612286 | 130145 | `ad66af108311` |
| karda | bank-01-deposit | 21967647 | 115886 | `cdf77f5711d9` |
| karda | bank-02-mutual-exclusion | 15381279 | 79492 | `182cdb470784` |
| karda | bank-03-increase-balance | 9954093 | 51221 | `e12a423064f5` |
| karda | bank-04-lifecycle | 21658322 | 114421 | `cf2f59e4c1da` |
| karda | bank-05-misconfiguration | 21658322 | 114421 | `4fc09ff4ac6a` |
| karda | bank-06-free-mint | 6141103 | 30963 | `e32523d64571` |
| karda | bank-07-no-mint-no-problem | 21903647 | 115486 | `a01868777f6d` |
| karda | bank-08-self-collision | 26624579 | 139404 | `d8da8a4e7902` |
| karda | bank-09-twin-bank | 74092222 | 340360 | `18f100ba7a59` |
| karda | bank-10-transfer | 36336436 | 189391 | `22a83b2feb15` |
| karda | bank-11-cheques | 74248573 | 97725 | `0c3eb37a7a38` |
| karda | bank-12-free-pass | 74694484 | 98830 | `9196f9fa9881` |
| karda | bank-13-almost-there | 77630197 | 102032 | `7c1ed096e25e` |
| karda | ctf-01-sell-nft | 5581083 | 18213 | `0db65c8d3be7` |
| karda | ctf-02-vesting | 5861276 | 31303 | `977f18f40860` |
| karda | ctf-03-multisig-treasury | 23483535 | 95669 | `e56af810bbaa` |
| karda | ctf-04-tipjar | 30457359 | 96262 | `68afda5336c9` |
| karda | ctf-05-purchase-offer | 7474480 | 24503 | `5d5eb02b0242` |
| karda | ctf-06-tipjar-v2 | 21333669 | 92615 | `14ddca909fae` |
| karda | ctf-07-multisig-treasury-v2 | 27639276 | 127724 | `21ab8ddce3af` |
| karda | ctf-08-lending | 20699465 | 91313 | `88c0422bd056` |
| karda | ctf-09-multisig-treasury-v3 | 18175893 | 74912 | `0f793d26aa60` |
| karda | ctf-10-king-of-cardano | 18600627 | 76430 | `449ced7b645c` |
