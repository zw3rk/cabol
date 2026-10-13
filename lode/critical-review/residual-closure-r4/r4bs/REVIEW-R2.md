verdict: REVISE

# R4BS residual-closure — round-2 focused re-review

reviewer: gpt-6.1-sol (codex CLI, fresh context, round-2 focused re-review; assigned by the user on 2026-10-13)

## Scope (commits reviewed)

Reviewed `b6e5f3484940c936f06e712da835a6cb80cb283d`, parent `900b3a27d6f7f478bcfe7cf9664f2847c9043adc`, on `family/r4bs-res01`. The intervening `900b3a27d` commit only adds the round-1 dossier; `8be6edfc6` is the round-1 reviewed lane head. HEAD was the reviewed commit and the worktree was clean at entry. I read the complete round-1 `REVIEW.md` first, then the read-only work order `/Users/angerman/Projects/zw3rk/cabol/lode/language-family/residual-closure-2026-10-05/work-orders/WO-R4C-BS.md`, COMMON-LAWS, the fix diff, current report/dispositions, relevant unit bullets and compiler paths. This is my independent review of the fix; I did not author it or use another reviewer.

Commands: `git show --stat b6e5f3484`, `git diff b6e5f3484^ b6e5f3484`, and the scripted scope check below. Result: **16 changed files**, consisting of the report, dispositions, and seven pairs of LIMITATIONS.md/VERIFICATION.md (CU-008, CU-043, CU-053, CU-057, CU-060, CU-082, CU-128). No compiler source, test, register, ledger, fixture, or corpus source artifact changed. Scope passes.

Throughout this dossier, `REPORT` and `DISPOSITIONS` mean `lode/language-family/residual-closure-2026-10-05/lanes/R4BS-REPORT.md` and `R4BS-dispositions.json`. A unit's `LIMITATIONS.md` means the full unit directory under `examples/corpus-idiomatic/cardano-2026-08-29/`; tables below give the full directory names. Ledger means `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`.

## Resolution table per round-1 finding

| Round-1 finding | Round-2 result | Evidence |
|---|---|---|
| 1 HIGH: missing CU-053 and named CU-008/CU-043/CU-057/CU-106 cells | Named cells added correctly; overall completeness remains REVISE | CU-053's five entries are DISPOSITIONS:184–217; named Karda entries CU-008:44–49, CU-043:170–175, CU-057:247–252; CU-106 PasCard:485–490. Independent row adjudications and additional omissions below. |
| 2 MEDIUM: stale Karda byte-length notes | Resolved for the two named bullets | CU-008 LIMITATIONS:70 and CU-053 LIMITATIONS:66 explicitly date the old claim and name `bytes[`len(...)]`. `len_player2.karda`, `len_highest_bidder.karda`, `len_seller.karda` all check exit 0. CU-053's remaining `[tx;datum]` redeemer blocker reproduces as KARD-E2821. |
| 3 MEDIUM: CU-095/CU-108 stale “no combinator” lead | Old lead removed; exact remaining blockers need further scoping | DISPOSITIONS:426 and :517; `mint_host.karda` checks exit 0. Input/out_ref/inline-datum/whole-mint access refusals reproduce. However raw redeemer access and tag inspection already work under `anyValidator`; CU-108's unqualified “redeemer access” is too broad. See R2-F4. |
| 4 LOW: 17 versus 18 sharpened bullets | Resolved | REPORT:56, :613–614. Script independently finds 18 bullets in 16 LIMITATIONS files at parent; 27 in 23 files at fix head: exactly +9 in +7. |
| 5 LOW: bracket-reservation disclosure | Resolved as a disclosure correction | REPORT:257–264 and :605–609 explicitly distinguish canonical byte-view spellings from an old generic bracket expression over a parameter named `bytes`. `git show 6e733691a:src/karda/locked_parse.ml` at lines 113–145 shows the generic arm without the new reservation. Current `reserved_bytes.karda` refuses KARD-E2801; `reservation_control.karda` and `bound_bytes.karda` check exit 0. No old executable was run. |
| 6 LOW: missing ABA-37/PAS-27/CLG-29 DO/DON'T examples | Resolved | REPORT:356–369, :385–398, :410–425. All six examples ran through the built public check routes. Every DO exits 0; every DON'T exits 1 with the quoted diagnostic, including 13:13 / 19:11 / 19:5–19:34. Exact streams below. |

## Census checks

The script `audit-census.py` in the probe directory loads JSON with Python's JSON parser, obtains the parent JSON with `git show`, joins every artifact to the ledger, checks paths/duplicates/key sets and checks the fix's file allowlist. It reads existing states; it performs no ledger writes. The exact command is:

```
python3 /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4bs-probes/audit-census.py
```

Exit 0; stdout:

```
round1 {"languages": {"adabasic": 14, "cabol": 13, "cardalog": 10, "karda": 15, "pascard": 12}, "rows": 64, "states": {"accepted": 55, "recorded-gap": 9}, "units": 21}
added {"languages": {"adabasic": 5, "cabol": 6, "cardalog": 12, "karda": 7, "pascard": 7}, "rows": 37, "states": {"accepted": 33, "recorded-gap": 4}, "units": 19}
current {"languages": {"adabasic": 19, "cabol": 19, "cardalog": 22, "karda": 22, "pascard": 19}, "rows": 101, "states": {"accepted": 88, "recorded-gap": 13}, "units": 31}
new_units 10
state_mismatches []
duplicate_artifacts []
missing_artifacts []
key_sets [('artifact', 'disposition', 'note', 'provenance', 'unit_id')]
changed_files 16
scope_violations []
sharpening b6e5f3484^ bullets 18 files 16
sharpening b6e5f3484 bullets 27 files 23
```

Thus REPORT:528–532 matches the file: **101 rows / 31 units / 88 accepted / 13 recorded-gap**; Cabol 19, Karda 22, PasCard 19, AdaBasic 19, CardaLog 22. The +37 rows affect 19 units and introduce 10 new units; “10 new” in the report is correct. All 101 dispositions equal their existing ledger states. Existing entries change only the CU-095 and CU-108 note fields. There are no state flips, duplicated artifact keys, missing artifacts or unexpected object keys. COMMON-LAWS:130–134's row shape is satisfied. These are state counts, not claims that every accepted artifact implements its omitted byte leg.

### Independent row adjudications

I read the actual language bullets for the required nine cells and 21 additional newly added cells (30 cells total, covering all five languages). The table separates class membership and note accuracy. “Correct posture” means the byte fragment has a named residual or a landed form while the existing artifact/state remains unchanged; it does not requalify the entire original translation.

| Row | Actual LIMITATIONS evidence | Independent adjudication |
|---|---|---|
| CU-053 cabol | `CU-053-cip-113-programmable-tokens-platform/LIMITATIONS.md:18`, `CU-053-cip-113-programmable-tokens-platform/LIMITATIONS.md:20` | In class: length and ordering. Correct landed-form posture; LENGTH-BYTES at artifact:309 and LT-BYTES at :326/:331/:362/:432; actual artifact parse exits 0. |
| CU-053 adabasic | `CU-053-cip-113-programmable-tokens-platform/LIMITATIONS.md:47`, `CU-053-cip-113-programmable-tokens-platform/LIMITATIONS.md:48` | In class: bytearray_lt and 28-byte key length. Correct recorded posture; no new form claimed. Existing accepted state is unchanged. |
| CU-053 pascard | `CU-053-cip-113-programmable-tokens-platform/LIMITATIONS.md:28`, `CU-053-cip-113-programmable-tokens-platform/LIMITATIONS.md:29` | In class: byte length and strict byte ordering. Correct recorded posture; redeemer payload is an additional blocker. Length refusal reproduced by PAS-27 probe. |
| CU-053 karda | `CU-053-cip-113-programmable-tokens-platform/LIMITATIONS.md:65`, `CU-053-cip-113-programmable-tokens-platform/LIMITATIONS.md:66` | In class. Correct local byte claims: length now checks, both kinds of ordering refuse; redeemer name remains unavailable to the stated [tx;datum] policy. Artifact still refuses (vector: empty). |
| CU-053 cardalog | `CU-053-cip-113-programmable-tokens-platform/LIMITATIONS.md:84` | In class: length and strict ordering. Correct recorded posture; CLG-29 length-relation refusal reproduced. |
| CU-008 karda | `CU-008-cardano-foundation-template-bet-scalus/LIMITATIONS.md:70` | In class: PubKeyHash length/emptiness. Correct landed-form posture; the actual BettingConfigV1.Config/player2 form also checks, beyond the author’s AuctionDatum proxy. |
| CU-043 karda | `CU-043-sundaeswap-v3-contracts/LIMITATIONS.md:78`, `CU-043-sundaeswap-v3-contracts/LIMITATIONS.md:79` | In class: ordering, concat/drop, encode. Correct byte posture: ordering refuses, concat/slices check; inputs, encode and blake2b remain unavailable. Actual artifact refuses KARD-E2826 at marketOpen. |
| CU-057 karda | `CU-057-fluidswaps/LIMITATIONS.md:61` | In class: message framing/concat/length-prefix encode. Partly correct: byte forms check and encode/crypto remain absent, but the new assertion that dyadic OR is unsanctioned is false (R2-F2). |
| CU-106 pascard | `CU-106-opshin-example-micropayments/LIMITATIONS.md:76` | In class: decimal-message construction plus byte concatenation. Correct recorded posture; no claim that binary int-to-bytes would implement decimal rendering. |
| CU-001 cardalog | `CU-001-cardano-foundation-template-anonymous-da/LIMITATIONS.md:39` | In class: pkh||nonce byte concat. Correct recorded posture, with a separate hash relation residual. |
| CU-014 pascard | `CU-014-cardano-foundation-template-decentralize/LIMITATIONS.md:26` | In class: byte concat and token-name prefixes. Correct recorded posture; crypto is a separate edge. |
| CU-016 cardalog | `CU-016-cardano-foundation-template-editable-nft/LIMITATIONS.md:76` | In class: CIP-68 label ++ tokenId. Correct recorded concat posture. |
| CU-023 cabol | `CU-023-cardano-foundation-template-lottery-aike/LIMITATIONS.md:27` | In class via the landed big-endian byte decode. CALL bytestring-to-integer appears at artifact:397/:400; actual artifact parse exits 0. The decimal/UTF-8 numeric parser is a different residual, not implemented by that binary decode. |
| CU-024 cabol | `CU-024-cardano-foundation-template-lottery-scal/LIMITATIONS.md:23`, `CU-024-cardano-foundation-template-lottery-scal/LIMITATIONS.md:34` | In class: LENGTH-BYTES. Correct capability record; artifact:313/:381/:447/:526 contains the form, and parse exits 0. The unexercised-FC flag is historical. |
| CU-037 cardalog | `CU-037-cardano-foundation-template-upgradable-p/LIMITATIONS.md:38` | In class: concat and integer-to-string framing of a token name. Correct recorded posture with hash/encode edges. |
| CU-060 adabasic | `CU-060-pyth-crosschain-cardano-components/LIMITATIONS.md:43` | In class: binary Wormhole framing. Correct recorded byte-parsing posture; crypto/literals remain separate edges. |
| CU-060 karda | `CU-060-pyth-crosschain-cardano-components/LIMITATIONS.md:55` | In class: byte-level parsing. Landed slice/at/int claims check; actual no-entry artifact refuses. The new disposition’s “no certifying combinator” assertion is false (R2-F2). |
| CU-060 cardalog | `CU-060-pyth-crosschain-cardano-components/LIMITATIONS.md:71` | In class: byte-slice framing comparison. Correct recorded posture with a separate signature relation residual. |
| CU-063 cardalog | `CU-063-zklogin-aiken/LIMITATIONS.md:61` | In class: byte split and big-endian decode. Correct recorded posture; Groth16 is a separate class. |
| CU-082 karda | `CU-082-wingriders-parsing-comparison/LIMITATIONS.md:79` | In class: byte concat in share-class-name construction. Correct landed concat + remaining sha3_256 posture; concat checks and sha3_256 refuses. |
| CU-082 cardalog | `CU-082-wingriders-parsing-comparison/LIMITATIONS.md:104` | In class: byte concat in name derivation. Correct recorded posture with crypto edge. |
| CU-088 adabasic | `CU-088-linked-list/LIMITATIONS.md:53` | In class: namespace take/drop and byte ordering. Correct recorded posture; operand/Option carriers are also missing. |
| CU-103 pascard | `CU-103-opshin-example-liquidity-pool/LIMITATIONS.md:28` | In class: byte slice 16:32 and big-endian decode. Correct recorded posture; positional input/upper-bound edges are disclosed. |
| CU-103 cardalog | `CU-103-opshin-example-liquidity-pool/LIMITATIONS.md:83` | In class: byte slice 16:32 and binary decode. Correct recorded posture. |
| CU-114 cabol | `CU-114-steak-protocol/LIMITATIONS.md:20` | In class: integer-to-bytes encoding. Actual INTEGER-TO-BYTESTRING(TRUE,0,...) at artifact:664 and APPEND-BYTES at :666/:673; parse exits 0. Width-0 value behavior was not requalified in this review. |
| CU-114 adabasic | `CU-114-steak-protocol/LIMITATIONS.md:54`, `CU-114-steak-protocol/LIMITATIONS.md:60` | In class: concatenated bytes and 32-byte hash lengths. Correct recorded posture; crypto is a separate residual. |
| CU-128 karda | `CU-128-muesliswap-pool-contracts/LIMITATIONS.md:77` | In class: big-endian byte decode. Correct landed int view + unreachable per-value token-name operand posture; direct datum byte decode checks and value/token-name lookup refuses. |
| CU-132 cardalog | `CU-132-cardano-options-catalyst-milestone/LIMITATIONS.md:93` | In class: token-name byte concat. Correct recorded posture with hash edge. |
| CU-106 cabol | `CU-106-opshin-example-micropayments/LIMITATIONS.md:24` | In class: decimal-message construction. Decimal rendering is a real named residual, but the new separate arbitrary-message Ed25519 gap is false (R2-F3). |
| CU-106 cardalog | `CU-106-opshin-example-micropayments/LIMITATIONS.md:42` | In class: decimal message framing/concatenation. Correct recorded posture; signature relation remains separate. |

### Fix-author exclusions (REPORT:568–574)

| Exclusion | Adjudication |
|---|---|
| CU-106 Karda LIMITATIONS:62 | **Clear member, omitted incorrectly.** Exactly the same `str(amount)+str(nonce)` message-construction shape as the three new CU-106 rows. A signature blocker does not remove the byte-concat/framing mesh edge. |
| CU-114 CardaLog LIMITATIONS:95 | **Clear member, omitted incorrectly.** The bullet includes **32-byte lengths**, not just list surgery. A list/aggregate operand blocker does not remove the byte-length claim. |
| CU-228 Cabol LIMITATIONS:12 | **Clear member, omitted incorrectly.** Explicit LENGTH-BYTES use is an already-served byte-length row, like CU-024 Cabol. “Claims no gap” is not an exclusion compatible with the census’s other capability-present rows. |
| CU-060 PasCard LIMITATIONS:27 | **INFO, borderline.** “ByteArray decoding (no byte-array type)” can mean a wire/type carrier, rather than a particular operation on an already-decoded bytestring. It does not explicitly name framing/slice/index. No REVISE is based on this bullet. |
| CU-227 PasCard LIMITATIONS:22 | Exclusion defensible under the stated net: token-name equality and mint access/type carriers, without slice/length/ordering/construction. |
| CU-203 Karda LIMITATIONS:48 | Exclusion defensible: UTF-8 token-name **bytes** are mentioned as a value/identity carrier with Value/mint construction; no byte operation is explicitly named. |
| Empty-sentinel equality bullets in CU-005/CU-007/CU-023, and variable-length PIC/ByteArray-type bullets | Exclusion defensible as literal/type-only. This does not exclude separate length or decode bullets in the same units. |

## My completeness pass

I independently traversed the 154 LIMITATIONS files and their 8,122 language-attributed bullets, using a broader candidate search for byte/bytestring/bytearray, concat/append/slice/take/drop/prefix/index/length/ordering, byte/int conversions, framing, and integer packing. I inspected missing-row candidates against their actual bullets, including token-name/preimage wording that lacks the word “bytes.” Initial byte-related candidate locations and text are preserved in `census-candidates.txt` in the probe directory; secondary searches also covered token-name/preimage/packing wording. A row is `(unit_id, language)`; multiple omitted bullets below require only one missing row. Hash-only, type-only, list-only and literal-only mentions do not establish membership. An unrelated value/traversal blocker does not exclude an explicitly named byte fragment. Already-served byte operations remain in class.

**25 clear missing rows** are listed here. Every location below is absent from DISPOSITIONS for that unit/language. This is R2-F1, not a request for new compiler features or ledger-state flips.

| Missing row | Full unit LIMITATIONS location(s) | Byte-operation evidence |
|---|---|---|
| CU-001 pascard | `CU-001-cardano-foundation-template-anonymous-da/LIMITATIONS.md:69` | `concat(pkh, nonce)`; explicit no concat form. |
| CU-014 cabol | `CU-014-cardano-foundation-template-decentralize/LIMITATIONS.md:12` | Token-name prefix scan (`findTokenWithPrefix`). |
| CU-014 karda | `CU-014-cardano-foundation-template-decentralize/LIMITATIONS.md:66` | `findTokenWithPrefix` i/d/a token-name recovery; byte-prefix selection plus a traversal edge. |
| CU-014 cardalog | `CU-014-cardano-foundation-template-decentralize/LIMITATIONS.md:87`, `CU-014-cardano-foundation-template-decentralize/LIMITATIONS.md:89` | Input/token-name prefix scans; byte-prefix selection plus a value-map edge. |
| CU-024 adabasic | `CU-024-cardano-foundation-template-lottery-scal/LIMITATIONS.md:13` | Preimage byte-length binding; arithmetic is an additional edge. |
| CU-024 cardalog | `CU-024-cardano-foundation-template-lottery-scal/LIMITATIONS.md:43`, `CU-024-cardano-foundation-template-lottery-scal/LIMITATIONS.md:46` | `length===preimage.length` and preimage lengths used for parity. |
| CU-024 karda | `CU-024-cardano-foundation-template-lottery-scal/LIMITATIONS.md:63` | Preimage length plus mod-2 parity; redeemer/modulo edges do not remove length. |
| CU-024 pascard | `CU-024-cardano-foundation-template-lottery-scal/LIMITATIONS.md:79` | Explicit no byte-string length for preimage-length match. |
| CU-106 karda | `CU-106-opshin-example-micropayments/LIMITATIONS.md:62` | `str(amount)+str(nonce)` signed decimal-message construction, just as in the three censused siblings. |
| CU-114 cardalog | `CU-114-steak-protocol/LIMITATIONS.md:95` | Explicit 32-byte lengths among list/size bounds. |
| CU-128 cabol | `CU-128-muesliswap-pool-contracts/LIMITATIONS.md:10` | Base-256 token-name decode; runtime input selection/name enumeration is the operand blocker. |
| CU-128 adabasic | `CU-128-muesliswap-pool-contracts/LIMITATIONS.md:56`, `CU-128-muesliswap-pool-contracts/LIMITATIONS.md:59` | License token-name-to-integer decode, with the same machinery used by the ApplyPool license leg. |
| CU-128 cardalog | `CU-128-muesliswap-pool-contracts/LIMITATIONS.md:94` | Explicit `bsToInteger` byte decode. |
| CU-149 cabol | `CU-149-plutus-apps-use-case-sealed-bid-auction/LIMITATIONS.md:28` | Explicit sign-byte little-endian packing of an integer before hashing. |
| CU-149 karda | `CU-149-plutus-apps-use-case-sealed-bid-auction/LIMITATIONS.md:65` | Explicit sign-prefixed little-endian `packInteger` encoding before hashing. |
| CU-149 pascard | `CU-149-plutus-apps-use-case-sealed-bid-auction/LIMITATIONS.md:79` | `packInteger n` with a sign byte: integer-to-byte encoding. |
| CU-149 adabasic | `CU-149-plutus-apps-use-case-sealed-bid-auction/LIMITATIONS.md:10` | The named `packInteger/hashInteger/sealBid` chain includes the same encoder expressly described by this unit’s Cabol/Karda/PasCard bullets; not merely an unspecified hash call. |
| CU-149 cardalog | `CU-149-plutus-apps-use-case-sealed-bid-auction/LIMITATIONS.md:45` | Named `sha2_256 . packInteger` over the revealed integer, the same byte encoder described by the sibling bullets. |
| CU-213 pascard | `CU-213-cardano-masterpiece/LIMITATIONS.md:31`, `CU-213-cardano-masterpiece/LIMITATIONS.md:32`, `CU-213-cardano-masterpiece/LIMITATIONS.md:35` | Explicit byte concat, `replicateByte` construction, and byte slicing. |
| CU-225 cabol | `CU-225-hydrozoa/LIMITATIONS.md:12` | CIP-67 token-name prefix check within treasury beacon Value legs. |
| CU-225 pascard | `CU-225-hydrozoa/LIMITATIONS.md:33` | Explicit `take(4)` CIP-67 test. |
| CU-225 adabasic | `CU-225-hydrozoa/LIMITATIONS.md:48` | Explicit byte-string prefix tests. |
| CU-225 karda | `CU-225-hydrozoa/LIMITATIONS.md:68` | Explicit token-name `take(4)` tests; a literal/operand blocker remains, but the byte slice fragment has landed. |
| CU-228 cabol | `CU-228-scalus-merkle-tree/LIMITATIONS.md:12` | Already-served LENGTH-BYTES level-count computation. |
| CU-229 cardalog | `CU-229-scalus-merkle-patricia-forestry/LIMITATIONS.md:60` | Explicit “no ... bytestring builtins” whole-policy gap; this family of byte builtins is the work order’s class. |

A separate JSON-key lookup checked all 25 table pairs against DISPOSITIONS (unit prefix + language inferred from artifact suffix): exact output `clear_missing_rows_checked: 25` and `unexpected_existing_rows: []`; exit 0.

The following additional candidates are **INFO**, not completeness blockers: they name specialized textual/numeric parsing without an explicit slice/index/concat/length primitive. They warrant a declared class boundary, but I do not equate them with the shipped unsigned big-endian view.

| Borderline row | Full unit LIMITATIONS location | Why INFO |
|---|---|---|
| CU-023 adabasic | `CU-023-cardano-foundation-template-lottery-aike/LIMITATIONS.md:13` | `int.from_utf8` numeric parsing; CU-023 Cabol’s disposition explicitly distinguishes this residual from binary byte decode. |
| CU-023 cardalog | `CU-023-cardano-foundation-template-lottery-aike/LIMITATIONS.md:38` | `int.from_utf8` numeric parsing; CU-023 Cabol’s disposition explicitly distinguishes this residual from binary byte decode. |
| CU-023 karda | `CU-023-cardano-foundation-template-lottery-aike/LIMITATIONS.md:55` | `int.from_utf8` numeric parsing; CU-023 Cabol’s disposition explicitly distinguishes this residual from binary byte decode. |
| CU-023 pascard | `CU-023-cardano-foundation-template-lottery-aike/LIMITATIONS.md:77` | `int.from_utf8` numeric parsing; CU-023 Cabol’s disposition explicitly distinguishes this residual from binary byte decode. |
| CU-045 cabol | `CU-045-minswap-stableswap/LIMITATIONS.md:10` | `bytearray_to_int` license-name parsing; CardaLog:98 identifies the shared helper as ASCII-decimal parsing, which is not the binary int view. |
| CU-045 pascard | `CU-045-minswap-stableswap/LIMITATIONS.md:35` | `bytearray_to_int` license-name parsing; CardaLog:98 identifies the shared helper as ASCII-decimal parsing, which is not the binary int view. |
| CU-045 adabasic | `CU-045-minswap-stableswap/LIMITATIONS.md:62` | `bytearray_to_int` license-name parsing; CardaLog:98 identifies the shared helper as ASCII-decimal parsing, which is not the binary int view. |
| CU-045 karda | `CU-045-minswap-stableswap/LIMITATIONS.md:74` | `bytearray_to_int` license-name parsing; CardaLog:98 identifies the shared helper as ASCII-decimal parsing, which is not the binary int view. |
| CU-045 cardalog | `CU-045-minswap-stableswap/LIMITATIONS.md:98` | `bytearray_to_int` license-name parsing; CardaLog:98 identifies the shared helper as ASCII-decimal parsing, which is not the binary int view. |

Also INFO: CU-062 Cabol `CU-062-payment-subscription/LIMITATIONS.md:10` names a CIP-68 name swap without specifying a byte primitive; CU-225 CardaLog `CU-225-hydrozoa/LIMITATIONS.md:94` discusses beacon-prefix constants consumed only inside gapped scans. CU-060 PasCard:27 is adjudicated in the exclusion table. None contributes to the 25 clear omissions.

## Probes (commands and exact output)

All probe sources, helper scripts, logs and generated UPLC are inside the user-designated directory:

```
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4bs-probes/
```

I used the existing binaries under this worktree’s `_build/default/src/`. Each subprocess was bounded by a 30-second timeout. No dune/lake/build command or sweep ran. `--help` for all five binaries confirmed the public routes; compiler acceptance/refusal claims use the actual routes, rather than reconstructed outcomes.

### All nine sharpened bullets

| Changed bullet | Result from real compiler probes |
|---|---|
| CU-008 LIMITATIONS:70 | Correct: actual `bytes[`len(datum`player2)] = 0` on BettingConfigV1.Config checks exit 0; the two AuctionDatum hash-field proxies also check. This establishes spellability, not semantic closure of the whole bet contract. |
| CU-043 LIMITATIONS:78 | Correct: ordering declared byte fields and computed slices both refuses KARD-E2823. |
| CU-043 LIMITATIONS:79 | Correct: concat and slice take/drop composition checks exit 0; input view refuses KARD-E2827, encode refuses KARD-E2801/E2905, blake2b_256 refuses KARD-E2905. |
| CU-053 LIMITATIONS:65 | Correct: same two ordering refusals. |
| CU-053 LIMITATIONS:66 | Correct as scoped: len on datum hash/string/nested byte results checks; `redeemer` in the stated two-argument policy refuses KARD-E2821. This is not a claim that every Karda route lacks a redeemer. |
| CU-057 LIMITATIONS:61 | Byte concat/slice/len and absent encode/crypto claims reproduce. **Incorrect remaining dyadic-OR blocker**: scalar `|` checks and compiles, R2-F2. |
| CU-060 LIMITATIONS:55 | Slice/at/int checks; signature primitive registry contains no crypto call. Actual artifact refuses because it applies no combinator. The associated new disposition falsely says no certifying combinator, R2-F2. |
| CU-082 LIMITATIONS:79 | Correct: concat checks; sha3_256 call refuses KARD-E2905. |
| CU-128 LIMITATIONS:77 | Correct: big-endian int on a declared datum byte field checks; per-value token-name view refuses KARD-E2827. |

The seven new R4BS provenance headings are present in the corresponding VERIFICATION.md files, and the scope diff agrees that only notes changed in those units. The compiler sources corroborate the probe results: byte checking `src/karda/locked_check.ml:413–478`, ordering :323–332, scalar OR :351–359; byte lowering uses the shared primitives in locked_emit.ml. These source reads do not replace the probes.

### CU-095 / CU-108 leading blockers

Both actual artifacts still refuse `karda vector: empty`, and `mintingValidator[BankDatumV1.BankDatum; p]` checks exit 0. This resolves the old host claim. Input/per-input out_ref/foreign inline-datum access refuses KARD-E2827; no encode view/call exists. The whole `tx`mint` view refuses while the **scalar** `tx[`mint;`asset(`script;"6e6674")]` checks: CU-095’s remaining mint blocker must mean whole-mint traversal/equality, not absence of every mint view.

CU-108’s redeemer statement needs the same precision. `anyValidator` allows `constrTag[ctx`redeemer]` and compiles it; the old two-argument checked policy cannot use an unbound `redeemer`. Direct purpose/script-info manipulation remains restricted: the probes refuse KARD-E2905 for passing opaque script info to a cast/tag/fields call, and KARD-E2903 for an unnarrowed sub-read. I do not claim that the complete purpose/own-policy/per-input contract is solved. Exact outputs, including unsuccessful exploratory spellings, appear below. A missing datum/module shape is not evidence that a combinator or a raw-redeemer form is absent.

### Register drafts and disclosure honesty

ABA-37, PAS-27 and CLG-29 DO fragments were inserted in the locked FC01 fixture of their language; the DON'T expressions were inserted before ACCEPT / the next body goal, preserving the quoted lines and columns. All three DOs check exit 0; all three DON'Ts reproduce the report’s diagnostic text and source span exactly. KRD-30’s full DO was extracted verbatim from REPORT:307–318 and checks exit 0. Its explicit time-index, computed-byte ordering, byte-as-integer and unknown-view DON'Ts refuse with the named codes. CBL-42’s two DO expressions were placed in a complete fixture-based source: parse and compile both exit 0. Its prose-only DON'T about false citations is not an executable example. These checks do not establish the runtime meaning of every CBL-42 catalogue entry.

REPORT section 6.6’s amended parse-history disclosure is supported by the old parser **read**, current reservation/control probes, and the previously recorded corpus sweep. Section 9 correctly says the old parser was only read (:608–609) and no build/sweep was rerun (:660–661). A documentation-only fix does not need a new build or sweep. I did not independently authenticate when the author executed each historical command. The newly added examples reproduce. Section 9 nevertheless contains the specifically false “in-repo LIMITATIONS ... do not carry the stale phrase” claim (R2-F5); blanket language that every compiler claim was checked cannot establish the false blockers identified by the new probes.

### Exact probe transcript

For every entry below, the current directory is the probe directory stated above; filenames in commands are relative to that directory unless absolute. `stdout` and `stderr` are reproduced separately without trimming diagnostics or warnings. An empty fenced block denotes an empty stream. Probe source files and JSON records remain available in that directory.

#### P01: len_seller.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check len_seller.karda
```

Exit: `0`.

stdout:

```text
ok: len_seller.karda
```

stderr:

```text
CPS optimizations: 7 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 81 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 93 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 81 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 93 (consider optimizing)
```

#### P02: len_highest_bidder.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check len_highest_bidder.karda
```

Exit: `0`.

stdout:

```text
ok: len_highest_bidder.karda
```

stderr:

```text
CPS optimizations: 7 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 82 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 94 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 82 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 94 (consider optimizing)
```

#### P03: len_player2.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check len_player2.karda
```

Exit: `0`.

stdout:

```text
ok: len_player2.karda
```

stderr:

```text
CPS optimizations: 7 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 80 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 92 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 80 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 92 (consider optimizing)
```

#### P04: len_string.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check len_string.karda
```

Exit: `0`.

stdout:

```text
ok: len_string.karda
```

stderr:

```text
CPS optimizations: 8 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 77 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 89 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 77 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 89 (consider optimizing)
```

#### P05: len_nested.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check len_nested.karda
```

Exit: `0`.

stdout:

```text
ok: len_nested.karda
```

stderr:

```text
CPS optimizations: 7 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 95 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 107 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 95 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 107 (consider optimizing)
```

#### P06: concat.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check concat.karda
```

Exit: `0`.

stdout:

```text
ok: concat.karda
```

stderr:

```text
CPS optimizations: 6 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 102 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 114 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 102 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 114 (consider optimizing)
```

#### P07: take_drop.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check take_drop.karda
```

Exit: `0`.

stdout:

```text
ok: take_drop.karda
```

stderr:

```text
CPS optimizations: 9 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 118 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 130 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 118 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 130 (consider optimizing)
```

#### P08: at.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check at.karda
```

Exit: `0`.

stdout:

```text
ok: at.karda
```

stderr:

```text
CPS optimizations: 8 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 86 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 98 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 86 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 98 (consider optimizing)
```

#### P09: decode.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check decode.karda
```

Exit: `0`.

stdout:

```text
ok: decode.karda
```

stderr:

```text
CPS optimizations: 7 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 86 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 98 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 86 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 98 (consider optimizing)
```

#### P10: ordering_datum.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check ordering_datum.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2823 line 3, column 39-line 3, column 40: ordering comparisons hold between integer widths (PosixTime and integer); byte arrays have no locked ordering comparison — only bytewise equality is attested
```

#### P11: ordering_computed.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check ordering_computed.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2823 line 3, column 58-line 3, column 59: ordering comparisons hold between integer widths (PosixTime and integer); byte arrays have no locked ordering comparison — only bytewise equality is attested
```

#### P12: redeemer_unbound.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check redeemer_unbound.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2821 line 3, column 31-line 3, column 39: unknown name `redeemer`: the locked surface resolves names only through the lambda's parameters and bindings; there is no fallback to a global name (KRD-06)
```

#### P13: inputs.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check inputs.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2827 line 3, column 22-line 3, column 29: unknown TxInfo view `tx`inputs`: the declared TxInfo views are TxInfo.signatories, TxInfo.validity.from, TxInfo.validity.to, TxInfo.mint.asset; unknown keys fail checking and there is no fallback to a global name (KRD-06)
```

#### P14: out_ref.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check out_ref.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2827 line 3, column 22-line 3, column 40: unknown TxInfo view `tx[`inputs;`out_ref]`: the declared TxInfo views are TxInfo.signatories, TxInfo.validity.from, TxInfo.validity.to, TxInfo.mint.asset; unknown keys fail checking and there is no fallback to a global name (KRD-06)
```

#### P15: mint_map.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check mint_map.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2827 line 3, column 22-line 3, column 27: unknown TxInfo view `tx`mint`: the declared TxInfo views are TxInfo.signatories, TxInfo.validity.from, TxInfo.validity.to, TxInfo.mint.asset; unknown keys fail checking and there is no fallback to a global name (KRD-06)
```

#### P16: inline_datum.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check inline_datum.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2827 line 3, column 22-line 3, column 38: unknown TxInfo view `tx[`inputs;`datum]`: the declared TxInfo views are TxInfo.signatories, TxInfo.validity.from, TxInfo.validity.to, TxInfo.mint.asset; unknown keys fail checking and there is no fallback to a global name (KRD-06)
```

#### P17: map_token_decode.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check map_token_decode.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2827 line 3, column 33-line 3, column 53: unknown TxInfo view `tx[`value;`token_name]`: the declared TxInfo views are TxInfo.signatories, TxInfo.validity.from, TxInfo.validity.to, TxInfo.mint.asset; unknown keys fail checking and there is no fallback to a global name (KRD-06)
```

#### P18: or.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check or.karda
```

Exit: `0`.

stdout:

```text
ok: or.karda
```

stderr:

```text
CPS optimizations: 11 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: lk_in_valid_79_7056
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 109 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 125 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: lk_in_valid_79_7056
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 109 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 125 (consider optimizing)
```

#### P19: sha2_256.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check sha2_256.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2905 line 3, column 20-line 3, column 28: unknown function `sha2_256`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)
```

#### P20: keccak_256.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check keccak_256.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2905 line 3, column 20-line 3, column 30: unknown function `keccak_256`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)
```

#### P21: sha3_256.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check sha3_256.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2905 line 3, column 20-line 3, column 28: unknown function `sha3_256`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)
```

#### P22: blake2b_256.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check blake2b_256.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2905 line 3, column 20-line 3, column 31: unknown function `blake2b_256`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)
```

#### P23: verify_secp256k1_ecdsa.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check verify_secp256k1_ecdsa.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2905 line 3, column 20-line 3, column 42: unknown function `verify_secp256k1_ecdsa`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)
```

#### P24: encode.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check encode.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2800 line 3, column 31-line 3, column 31: unexpected character '-' on the locked surface
```

#### P25: mint_host.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check mint_host.karda
```

Exit: `0`.

stdout:

```text
ok: mint_host.karda
```

stderr:

```text
CPS optimizations: 4 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 53 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 64 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 53 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 64 (consider optimizing)
```

#### P26: certifying_host.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check certifying_host.karda
```

Exit: `0`.

stdout:

```text
ok: certifying_host.karda
```

stderr:

```text
CPS optimizations: 4 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 58 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 69 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 58 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 69 (consider optimizing)
```

#### P27: mint_asset.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check mint_asset.karda
```

Exit: `0`.

stdout:

```text
ok: mint_asset.karda
```

stderr:

```text
CPS optimizations: 4 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 105 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 187 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 104 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 187 (consider optimizing)
```

#### P28: mint_own_policy.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check mint_own_policy.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2810 line 6, column 29-line 6, column 37: mintingValidator's datum module PlutusV3 is not imported by this artifact's imports: line (KRD-03: import the datum module; KRD-14: datum types come from imported modules)
```

#### P29: r2_access.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check r2_access.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2905 line 3, column 39-line 3, column 50: the script info is a checked value, not data: it cannot be passed as a call argument — read its views first (KRD-06)
```

#### P30: reserved_bytes.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check reserved_bytes.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2801 line 3, column 26-line 3, column 35: unknown byte view bytes[`validity…]: the byte domain spells bytes[`len(x)], bytes[`at(x;i)], bytes[`slice(x;from;to)], bytes[`concat(x;y)], and bytes[`int(x)]
```

#### P31: reservation_control.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check reservation_control.karda
```

Exit: `0`.

stdout:

```text
ok: reservation_control.karda
```

stderr:

```text
CPS optimizations: 6 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 121 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 141 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 121 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 141 (consider optimizing)
```

#### P32: bare_bytes.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check bare_bytes.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2821 line 3, column 20-line 3, column 25: unknown name `bytes`: the locked surface resolves names only through the lambda's parameters and bindings; there is no fallback to a global name (KRD-06)
```

#### P33: krd_time_index.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check krd_time_index.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2833 line 3, column 25-line 3, column 65: a byte view's index/length argument is an Integer width; argument 2 of bytes[`at(…)] is PosixTime (a byte index is a width, not a unit — PosixTime and Boolean refuse, KRD-09)
```

#### P34: krd_integer_consumer.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check krd_integer_consumer.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2823 line 3, column 72-line 3, column 74: this comparison joins bytes with Integer; the locked surface compares like units only — Lovelace and PosixTime are units rather than widths, and byte arrays have only bytewise equality (KRD-09)
```

#### P35: krd_unknown.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check krd_unknown.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2801 line 3, column 26-line 3, column 33: unknown byte view bytes[`nosuch…]: the byte domain spells bytes[`len(x)], bytes[`at(x;i)], bytes[`slice(x;from;to)], bytes[`concat(x;y)], and bytes[`int(x)]
```

#### P36: krd_do.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check krd_do.karda
```

Exit: `0`.

stdout:

```text
ok: krd_do.karda
```

stderr:

```text
CPS optimizations: 11 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 110 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 123 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 110 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 123 (consider optimizing)
```

#### P37: aba_do.abas

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/adabasic/adabasic_main.exe check aba_do.abas
```

Exit: `0`.

stdout:

```text
ok: aba_do.abas
```

stderr:

```text
```

#### P38: aba_dont.abas

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/adabasic/adabasic_main.exe check aba_dont.abas
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
fail: aba_dont.abas
aba_dont.abas:13:13: error: [ABAS-E2226] aba_dont.abas:13:13: [ABAS-E2226] unknown function "LENGTH"
```

#### P39: pas_do.pascard

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/pascard/pascard_main.exe check pas_do.pascard
```

Exit: `0`.

stdout:

```text
ok: pas_do.pascard
```

stderr:

```text
```

#### P40: pas_dont.pascard

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/pascard/pascard_main.exe check pas_dont.pascard
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
fail: pas_dont.pascard
pas_dont.pascard:19:11: error: [PASC-EP-E008] expected a value operand here
```

#### P41: clg_do.clog

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/cardalog/cardalog_main.exe check clg_do.clog
```

Exit: `0`.

stdout:

```text
{"schema":"cardalog.locked.manifest.v1","route":"locked-surface","input_file":"clg_do.clog","source_bytes":655,"source_fingerprint":"862f7ddbf773f768da576ebe46274e1d","library_fingerprint":"bfae5e8c11146117d52d1c83b1bf4f72","language_id":"cardalog","module":{"name":"family_vesting_claim","exports":["claim/1"]},"imports":["cardano_plutus_v3","vesting_datum_v1"],"plutus":"v3","entry":"claim/1","traversal_bounds":[{"relation":"tx_signer/2","bound":"signatories_of(1)"}],"declared_relations":[],"declared_params":[],"aggregates":[],"clauses":1,"entry_clauses":1,"lowering":"general lowering (EP-F1 M2): check accepts; compile lowers the module"}
```

stderr:

```text
```

#### P42: clg_dont.clog

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/cardalog/cardalog_main.exe check clg_dont.clog
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
cardalog check: CLOG-E3008: clg_dont.clog:19:5-19:34: unknown relation `bytes_length/2`: not an imported `cardano_plutus_v3` relation, not declared with `:- predicate/1`, not a declared deployment fact (`:- param/1`), and not defined by a clause in this module
```

#### P43: cbl_do.cabol

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/cabol.exe parse cbl_do.cabol
```

Exit: `0`.

stdout:

```text
Successfully parsed: cbl_do.cabol
Contract: FAMILY-VESTING-CLAIM
```

stderr:

```text
```

#### P44: r2_redeemer.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check r2_redeemer.karda
```

Exit: `0`.

stdout:

```text
ok: r2_redeemer.karda
```

stderr:

```text
CPS optimizations: 3 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 40 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 40 levels (recommended max: 20)
```

#### P45: r2_redeemer_key.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check r2_redeemer_key.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
locked_surface: emit_as_rawbytes on a non-bytes operand
```

#### P46: r2_purpose.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check r2_purpose.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2905 line 3, column 36-line 3, column 47: the script info is a checked value, not data: it cannot be passed as a call argument — read its views first (KRD-06)
```

#### P47: r2_own_policy.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check r2_own_policy.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2905 line 3, column 53-line 3, column 64: the script info is a checked value, not data: it cannot be passed as a call argument — read its views first (KRD-06)
```

#### P48: r2_subread.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check r2_subread.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2903 line 3, column 45-line 3, column 60: the script info is unnarrowed under anyValidator (R2): narrow it to one purpose before reading below it
```

#### P49: encode_key.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check encode_key.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2801 line 3, column 26-line 3, column 34: unknown byte view bytes[`fromInt…]: the byte domain spells bytes[`len(x)], bytes[`at(x;i)], bytes[`slice(x;from;to)], bytes[`concat(x;y)], and bytes[`int(x)]
```

#### P50: encode_function.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check encode_function.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2905 line 3, column 20-line 3, column 40: unknown function `integer_to_bytearray`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)
```

#### P51: mint_own_policy_declared.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check mint_own_policy_declared.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2830 line 6, column 41-line 6, column 47: type Policy is not declared by the imported module MintSubject (MintSubject): the module's constrType records declare no recorded shape (the module is name-resolvable, shape-unrecorded) (KRD-14)
```

#### P52: cabol_ed25519.cabol

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/cabol.exe compile -o cabol_ed25519.uplc cabol_ed25519.cabol
```

Exit: `0`.

stdout:

```text
```

stderr:

```text
CPS optimizations: 5 substitutions
Wrote cabol_ed25519.uplc
```

#### P53: CU-053-cip-113-programmable-tokens-platform.cabol

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/cabol.exe parse /Users/angerman/Projects/zw3rk/cabol-r4bs-res01/examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.cabol
```

Exit: `0`.

stdout:

```text
Successfully parsed: /Users/angerman/Projects/zw3rk/cabol-r4bs-res01/examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.cabol
Contract: CU-053-BLACKLIST-MINT
Author: W3-CU-0053-CABOL
```

stderr:

```text
```

#### P54: CU-043-sundaeswap-v3-contracts.cabol

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/cabol.exe parse /Users/angerman/Projects/zw3rk/cabol-r4bs-res01/examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.cabol
```

Exit: `0`.

stdout:

```text
Successfully parsed: /Users/angerman/Projects/zw3rk/cabol-r4bs-res01/examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.cabol
Contract: CU-043-SUNDAESWAP-V3-CONTRACTS
Author: W7-CU-0043-CABOL
```

stderr:

```text
```

#### P55: CU-114-steak-protocol.cabol

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/cabol.exe parse /Users/angerman/Projects/zw3rk/cabol-r4bs-res01/examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.cabol
```

Exit: `0`.

stdout:

```text
Successfully parsed: /Users/angerman/Projects/zw3rk/cabol-r4bs-res01/examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.cabol
Contract: CU-114-STEAK-PROTOCOL
Author: W7-CU-0114-CABOL
```

stderr:

```text
```

#### P56: CU-024-cardano-foundation-template-lottery-scal.cabol

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/cabol.exe parse /Users/angerman/Projects/zw3rk/cabol-r4bs-res01/examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.cabol
```

Exit: `0`.

stdout:

```text
Successfully parsed: /Users/angerman/Projects/zw3rk/cabol-r4bs-res01/examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.cabol
Contract: CU-024-LOTTERY
Author: W2-CU-024-CABOL
```

stderr:

```text
```

#### P57: CU-023-cardano-foundation-template-lottery-aike.cabol

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/cabol.exe parse /Users/angerman/Projects/zw3rk/cabol-r4bs-res01/examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.cabol
```

Exit: `0`.

stdout:

```text
Successfully parsed: /Users/angerman/Projects/zw3rk/cabol-r4bs-res01/examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.cabol
Contract: CU-023-LOTTERY
Author: W2-CU-023-CABOL
```

stderr:

```text
```

#### P58: CU-043-sundaeswap-v3-contracts.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check /Users/angerman/Projects/zw3rk/cabol-r4bs-res01/examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2826 line 300, column 54-line 300, column 65: unknown datum key `marketOpen`: the declared datum type PoolDatum declares no such field (KRD-06: unknown keys fail checking; there is no fallback)
```

#### P59: CU-053-cip-113-programmable-tokens-platform.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check /Users/angerman/Projects/zw3rk/cabol-r4bs-res01/examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
karda vector: empty
```

#### P60: CU-057-fluidswaps.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check /Users/angerman/Projects/zw3rk/cabol-r4bs-res01/examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2826 line 117, column 55-line 117, column 64: unknown datum key `deadline`: the declared datum type SwapDatum declares no such field (KRD-06: unknown keys fail checking; there is no fallback)
```

#### P61: CU-060-pyth-crosschain-cardano-components.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check /Users/angerman/Projects/zw3rk/cabol-r4bs-res01/examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
KARD-E2832 line 1, column 1-line 1, column 1: the locked module form applies a purpose combinator (KRD-03): name:PlutusV3.spendingValidator[Module.Type; policy]; or name:PlutusV3.rewardingValidator[Module.Type; policy]; or name:PlutusV3.mintingValidator[Module.Type; policy]; or name:PlutusV3.certifyingValidator[Module.Type; policy]; or name:PlutusV3.votingValidator[Module.Type; policy]; or name:PlutusV3.proposingValidator[Module.Type; policy]; or name:PlutusV3.validator[policy]; or name:PlutusV3.anyValidator[policy]; — this artifact applies none
```

#### P62: CU-095-mesh-nft-minting-machine.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check /Users/angerman/Projects/zw3rk/cabol-r4bs-res01/examples/corpus-idiomatic/cardano-2026-08-29/CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
karda vector: empty
```

#### P63: CU-108-opshin-example-nft-minting-policy.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check /Users/angerman/Projects/zw3rk/cabol-r4bs-res01/examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.karda
```

Exit: `1`.

stdout:

```text
```

stderr:

```text
karda vector: empty
```

#### P64: cbl_do.cabol

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/cabol.exe compile cbl_do.cabol -o cbl_do.uplc
```

Exit: `0`.

stdout:

```text
```

stderr:

```text
CPS optimizations: 9 substitutions
Wrote cbl_do.uplc
```

#### P65: or.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe compile or.karda -o or.uplc
```

Exit: `0`.

stdout:

```text
stamp=[RESIDUAL-SC] ok
```

stderr:

```text
CPS optimizations: 11 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: lk_in_valid_79_7056
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 109 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 125 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: lk_in_valid_79_7056
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 109 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 125 (consider optimizing)
```

#### P66: certifying_host.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe compile certifying_host.karda -o certifying_host.uplc
```

Exit: `0`.

stdout:

```text
stamp=[RESIDUAL-SC] ok
```

stderr:

```text
CPS optimizations: 4 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 58 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 69 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 58 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 69 (consider optimizing)
```

#### P67: r2_redeemer.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe compile r2_redeemer.karda -o r2_redeemer.uplc
```

Exit: `0`.

stdout:

```text
stamp=[RESIDUAL-SC] ok
```

stderr:

```text
CPS optimizations: 3 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 40 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 40 levels (recommended max: 20)
```

#### P68: bound_bytes.karda

Command:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/karda/karda_main.exe check bound_bytes.karda
```

Exit: `0`.

stdout:

```text
ok: bound_bytes.karda
```

stderr:

```text
CPS optimizations: 7 substitutions
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: lk_in_valid_69_5857
warning: [BE-UPLC-STRUCT-W] [pre-opt] Deep nesting detected: 98 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [pre-opt] Excessive builtin applications: 110 (consider optimizing)
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: lk_in_valid_69_5857
warning: [BE-UPLC-STRUCT-W] [post-opt] Deep nesting detected: 98 levels (recommended max: 20)
warning: [BE-UPLC-STRUCT-W] [post-opt] Excessive builtin applications: 110 (consider optimizing)
```

## New findings with severity

1. **R2-F1 [HIGH] — Census remains incomplete: 25 clear missing unit/language rows.** Exact locations and byte fragments are listed in “My completeness pass.” This includes three exclusions that are plainly in class (CU-106 Karda:62, CU-114 CardaLog:95, CU-228 Cabol:12), the uncensused CU-149 byte-encoding family, and CU-225’s prefix/take fragments. The file’s counts are accurate for its contents; its contents are not a complete class census. Add same-state posture/landed-form rows and update current counts; do not force state flips. The separate INFO candidates do not determine this verdict.

2. **R2-F2 [MEDIUM] — New records retain compiler blockers that do not exist.** `CU-057-fluidswaps/LIMITATIONS.md:61` and DISPOSITIONS:251 newly assert dyadic OR “stay[s] unsanctioned.” `or.karda` checks and compiles exit 0 with scalar `|`; the implemented Boolean OR case is `src/karda/locked_check.ml:351–359`. DISPOSITIONS:279 newly says CU-060 has “no certifying combinator.” `certifying_host.karda` checks and compiles exit 0; `src/karda/lib/PlutusV3.karda:79` declares it and :134–146 implements it. Encoding, crypto, traversal and the no-entry/multi-endpoint shape still prevent whole-contract closure; they do not justify these false individual blockers. Refresh the records to name those real remaining forms.

3. **R2-F3 [MEDIUM] — CU-106 Cabol adds a false arbitrary-message Ed25519 gap.** DISPOSITIONS:475 says “arbitrary-message ed25519 verification is a separate gap,” and requires a signature-class unblocking. The real binary compiles `FUNCTION VERIFY-ED25519-SIGNATURE(WS-PUBKEY, WS-MESSAGE, WS-SIGNATURE)` exit 0, writing UPLC containing `verifyEd25519Signature`. `src/cps/transform_expr.ml:1482–1485` maps this form to the established builtin. The decimal `str(amount)+str(nonce)` builder remains a real separate issue; a 28-byte payment-key hash is also not itself a 32-byte public key. Name the exact missing message/key operand construction, rather than claiming the verification builtin is missing.

4. **R2-F4 [MEDIUM] — CU-108’s replacement blocker overstates missing redeemer access.** DISPOSITIONS:517 and REPORT:596–597 present unqualified redeemer access as a remaining gap. `r2_redeemer.karda` reads and tags `ctx`redeemer` under `anyValidator`, checks exit 0, and compiles exit 0. `src/karda/lib/PlutusV3.karda:20–26` declares that raw context field. The specific `[tx;subject]` policy channel remains redeemer-blind, and input/out_ref access and script-info narrowing are still real restrictions. Scope the note to that channel or to the exact missing TxOutRef payload projection; no complete re-expression or artifact change is implied by this probe. CU-095’s whole-mint versus scalar-mint distinction should likewise be explicit.

5. **R2-F5 [LOW] — Section 9 makes a false statement about the current notes.** REPORT:602–603 says CU-095/CU-108’s in-repo LIMITATIONS bullets “do not carry the stale phrase (checked).” They do: `CU-095-mesh-nft-minting-machine/LIMITATIONS.md:51` and :85, and `CU-108-opshin-example-nft-minting-policy/LIMITATIONS.md:50` and :79, explicitly say there is no minting combinator. The two R4P2 residual sections at :85/:79 even lead with it. Those old sections are unchanged by this fix, so I am not treating their existence as a new required cross-lane edit. Correct the new report’s assertion and disclose the remaining historical/cross-lane residue accurately.

**INFO:** The raw `first constrFields ctx`redeemer` byte-length exploratory probe fails during emission with `locked_surface: emit_as_rawbytes on a non-bytes operand`. I do not use this failed payload spelling as evidence that bytes from arbitrary Data projections are supported, or require a compiler repair in this documentation-only round. The supported tag-only raw-redeemer probe suffices for R2-F4’s narrower finding. Decimal parsing and type-only exclusions are separately marked INFO above.

The result is REVISE, not REJECT: scope and counts pass, the named round-1 cells are restored, the two requested length notes are corrected, and the three new register example pairs work. The remaining defects are incomplete census records and false documentation/disposition claims, repairable without a compiler change, build, sweep, artifact rewrite, or ledger-state flip.

## What I did not check

- No dune, lake, Lean, build, full workspace suite, route sweep, fixture pin rerun, evaluator campaign or performance measurement ran. No such gate is required by this documentation-only re-review.
- No old executable ran. Old parse behavior was read from the specified historical parser. I did not requalify the original shipping/rebase commits or authenticate all historical log files.
- No whole-contract source-equivalence proof was attempted; parse/check/compile exit 0 is used only for language-form availability. Original value-level byte-view semantics and width-0 encoding behavior were not rerun.
- I adjudicated 30 selected new rows, rather than re-probing every unchanged census entry. Completeness candidates were searched across all 154 LIMITATIONS files, not across all upstream source trees; the named ASCII/UTF-8 parsing boundary remains INFO.
- No compiler, test, register, ledger, corpus artifact, other checkout, or existing dossier was modified. No commit or push was made. The only repository write is this REVIEW-R2.md; all probe artifacts are in the designated directory.
