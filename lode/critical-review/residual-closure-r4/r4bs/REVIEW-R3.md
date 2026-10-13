verdict: REVISE

# R4BS residual-closure — round-3 focused re-review

reviewer: gpt-6.1-sol (codex CLI, fresh context, round-3 focused re-review; assigned by the user on 2026-10-13)

## Scope

Reviewed `f2de06aa009b267a201baa42bbb2bad13296d028` against its parent on `family/r4bs-res01`; HEAD equals that commit. The worktree was clean at entry. I did not author the work or delegate this review. I read round 2's complete “My completeness pass” and “New findings with severity” first, the work order and row contract, then the fix diff and affected records.

`git show --stat f2de06aa0`, `git diff f2de06aa0^ f2de06aa0`, and the independent allowlist script find **26 changed files**: the report, dispositions, and 12 LIMITATIONS/VERIFICATION pairs. **No compiler, test, register, ledger or corpus source artifact changed. Scope passes.** No build or commit was made in this review.

Abbreviations: `REPORT` and `DISPOSITIONS` are `lode/language-family/residual-closure-2026-10-05/lanes/R4BS-REPORT.md` and `R4BS-dispositions.json`. `U` is `examples/corpus-idiomatic/cardano-2026-08-29/`; a unit's LIMITATIONS location is `U/<full unit directory>/LIMITATIONS.md:<line>`. Ledger is `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`.

All review scripts, probe sources, logs and generated UPLC are under:

```
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4bs-r3-probes/
```

Below, `P` denotes that directory and `BIN` denotes `/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/`. Commands run with cwd `P`, using `BIN/<language>/<language>_main.exe check <file>` or `compile <file> -o <name>.uplc`; CABOL uses `BIN/cabol.exe`. Every subprocess had a 30-second timeout. There were **115 probe commands over 87 probe sources**, followed by **12 artifact spot checks**, with no timeout. `P/TRANSCRIPT.md` preserves every command, exit, and complete unedited stdout/stderr, including unsuccessful exploratory controls. Tables quote exact stdout or diagnostic excerpts; optimization/structure warnings are in that transcript, not silently represented as empty streams.

## Resolution table for R2-F1 to R2-F5

| Finding | Resolution | Evidence |
|---|---|---|
| R2-F1 HIGH: 25 named missing rows | All 25 resolved, same ledger state. Overall completeness still fails on eight further rows. | `P/audit.py`: `R2_required 25`, `R2_missing []`, `R2_newly_added 25`; census and new-finding tables below. |
| R2-F2 MEDIUM: dyadic OR / certifying combinator | Resolved. Replacement encode, crypto and module-shape refusals reproduce. | CU-057 LIMITATIONS:61, DISPOSITIONS:307; CU-060 LIMITATIONS:55, DISPOSITIONS:335; `k_or.karda` and `k_certifying.karda` check/compile 0. `k_multiple.karda` refuses KARD-E2831. |
| R2-F3 MEDIUM: CABOL Ed25519 gap | Resolved. Verification exists; decimal-message builder is a distinct residual. | DISPOSITIONS:538; `c_ed25519.cabol` compile 0, `Wrote c_ed25519.uplc`, containing `verifyEd25519Signature`; `c_decimal.cabol` compile 1, `error: [BE-CODEGEN] Builtin INTEGER-TO-STRING not yet mapped`. |
| R2-F4 MEDIUM: redeemer access / mint scope | Named scoping errors resolved. The replacement CU-108 note separately mislabels integer reads as byte construction (R3-F2). | DISPOSITIONS:489/:587; `k_raw_redeemer.karda` check/compile 0; `k_mint_redeemer.karda` KARD-E2821; literal scalar mint check/compile 0; whole mint KARD-E2827; computed name KARD-E2801. |
| R2-F5 LOW: section 9 false statement | Resolved, with accurate historical disclosure. | REPORT:602–606 explicitly retracts “do not carry”; CU-095 LIMITATIONS:51/:85 and CU-108:50/:79 still carry the earlier-lane text. Independent case-insensitive `no (?:minting |certifying )?combinator` search matches **52 files**, agreeing with REPORT:810–815. |

Section 9 remains a dated account of round 1's fix, including superseded redeemer/mint wording. Section 10 supplies the current scoping. I do not require rewriting earlier lanes' original bullets or residual sections.

## Census checks

Command: `python3 P/audit.py` (actual absolute path above). Exit 0; relevant exact output:

```text
parent {"languages": {"adabasic": 19, "cabol": 19, "cardalog": 22, "karda": 22, "pascard": 19}, "rows": 101, "states": {"accepted": 88, "recorded-gap": 13}, "units": 31}
added {"languages": {"adabasic": 5, "cabol": 5, "cardalog": 6, "karda": 5, "pascard": 5}, "rows": 26, "states": {"accepted": 26}, "units": 12}
current {"languages": {"adabasic": 24, "cabol": 24, "cardalog": 28, "karda": 27, "pascard": 24}, "rows": 127, "states": {"accepted": 114, "recorded-gap": 13}, "units": 33}
new_units ['CU-149-plutus-apps-use-case-sealed-bid-auction', 'CU-225-hydrozoa']
state_mismatches []
existing_state_changes []
duplicates []
missing_artifacts []
key_sets [('artifact', 'disposition', 'note', 'provenance', 'unit_id')]
changed_files 26
scope_violations []
R2_required 25
R2_missing []
R2_newly_added 25
```

Thus REPORT:679–682's counts are correct for the file, including two new units. All **127** rows equal their existing ledger states; every existing row keeps its state. The 26 additions are accepted states, not assertions that omitted policy legs now execute. CU-063 AdaBasic is the extra addition beyond the named 25.

I read the actual bullets for all 26 additions. The following adjudications cover 19 rows, all five languages, and each principal byte-fragment family. “In class” does not validate the entire original contract.

| Added row(s) | Actual bullet(s), full unit directory | Adjudication |
|---|---|---|
| CU-001 PasCard | `CU-001-cardano-foundation-template-anonymous-da`:69 | In class: `concat(pkh, nonce)` before blake2b. The unchanged accepted state is correct; Concat/Blake2b256 refusals reproduce. |
| CU-014 CABOL, Karda, CardaLog | `CU-014-cardano-foundation-template-decentralize`:12/:66/:87/:89 | In class: i/d/a token-name prefix selection. CABOL slice and Karda slice check/compile; CardaLog slice relation refuses. CardaLog's broad value-relation blocker is false; see R3-F2. |
| CU-024 AdaBasic, CardaLog, Karda, PasCard | `CU-024-cardano-foundation-template-lottery-scal`:13/:43/:46/:63/:79 | In class: preimage length, with parity and operand-access edges. Karda length works; the other three named length forms refuse. AdaBasic's added arithmetic blocker is false; see R3-F2. |
| CU-063 AdaBasic | `CU-063-zklogin-aiken`:38 | In class: explicit “byte split.” Slice/concat refusals reproduce; reject-all posture is retained. |
| CU-106 Karda | `CU-106-opshin-example-micropayments`:62 | In class: decimal message `str(amount)+str(nonce)`. Concat works; `str`, encode and signature calls refuse. |
| CU-114 CardaLog | `CU-114-steak-protocol`:95 | In class: explicit 32-byte lengths, alongside list bounds. `bytes_length/2` refuses. |
| CU-128 CABOL, AdaBasic, CardaLog | `CU-128-muesliswap-pool-contracts`:10/:56/:59/:94 | In class: base-256 token-name decode. CABOL binary decode compiles; AdaBasic byte functions and CardaLog byte-decode relation refuse. Positional selection remains a separate edge. |
| CU-149 all five | `CU-149-plutus-apps-use-case-sealed-bid-auction`:10/:28/:45/:65/:79 | In class: named sign-prefixed little-endian `packInteger` chain. Encoding/hash residuals are distinguished from fixed-width CABOL capability. The CABOL row openly leaves the complete encoder unverified, but its displayed function argument order is wrong (R3-F3). |

I also read CU-213 PasCard:31–32, CU-225's four additions (:12/:33/:48/:68), CU-228 CABOL:12 and CU-229 CardaLog:60: concat/replicate/slice, prefix/take, served length, and an explicit byte-builtin family are respectively in class. Their ledger states are unchanged.

## My pass and ruling on the exclusions

I reran the author's script, writing its output only to `P/author-exclusions.json`:

```
python3 /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/r4bs/pass2.py P/author-exclusions.json
```

Exit 0; exact stdout:

```text
files 154 bullets 7990
T1 concat/append/slice/take/drop/prefix/substr 102
T2 byte length 28
T3 byte ordering/compare 13
T4 int<->bytes/decode/pack 49
T6 token-name decode/CIP-67/68 labels 39
T5 framing/builtins 29
hit rows (unit,lang): 153 censused: 122 uncovered: 31 bullet-hits 260
```

REPORT:699–726's counts reproduce. “260 bullet hits” counts term-group matches, so a bullet matching multiple groups contributes multiple hits; it is not 260 distinct bullets.

My own `P/search.py` independently attributes bullets to languages, joins the census, strips lane sharpening tails, and uses a broader union: byte/preimage/concat/append/slice/slicing/substr/WithPrefix/prefix/packInteger/framing/take/drop/str/from_utf8/length/ordering/lexicograph/convert_int/serialis. Its exact first output line is:

```text
independent_files 154 language_bullets 7990 candidate_bullets 798 candidate_rows 442 uncensused_candidate_bullets 498 uncensused_candidate_rows 318
```

I read the resulting candidates (`P/independent-candidates.txt`), then separately searched push/cons/indexByte/contains, symbolic concatenation, asset ordering and node ordering. This intentionally admits many type, list, hash-only, historical “byte-frozen,” and process-text false positives. The six uncensused clear rows outside the author's exclusion list, plus two indefensible exclusions, are enumerated under R3-F1 below; no keyword count alone establishes their membership.

### Every declared exclusion

| Excluded rows and actual LIMITATIONS lines | Ruling |
|---|---|
| CU-005 CABOL:27; CU-008 CABOL:32/:34 | Defensible: sentinel equality and token-name enumeration, without a length/slice/index/concat fragment in those bullets. Serving bytes as equality operands is not automatically this remainder class. |
| CU-023 AdaBasic:13, CardaLog:38, Karda:55/:56, PasCard:77; CU-045 CABOL:10, CardaLog:98, PasCard:35; additionally unhit CU-045 AdaBasic:62 and Karda:74 | Defensible declared text-parsing boundary; see ruling below. CU-023 Karda:56 is also a literal/sentinel claim, not an explicit byte primitive. |
| CU-047 CABOL:27, PasCard:73; CU-062 AdaBasic:51 | Defensible: output-list slicing and installment-list take/drop. |
| CU-048 PasCard:23 and CardaLog:76 | **Not defensible.** Both explicitly name ByteArray operations within the `paid_buyer` CIP-68 label/type/trait leg. The referenced source uses `bytearray.take`, `concat` and `drop`; see R3-F1. Calling the claims generic does not exclude those concrete byte fragments. |
| CU-048 CABOL:13 | INFO / defensible at the bullet's abstraction: opaque Option/BidOption metadata constraints, without the siblings' explicit ByteArray-ops claim. The referenced family does contain byte operations; including this row would be reasonable, but I do not make this borderline attribution a required ninth row. |
| CU-062 CABOL:10, CardaLog:94; CU-225 CardaLog:84/:94 | INFO / defensible: abstract CIP-68 name swap, unused/prose prefix constants, and reference-input fetching. The bullets do not spell the prefix-testing primitive. A traversal blocker alone would not justify exclusion if a byte test were explicitly named. |
| CU-116 CardaLog:74, Karda:59, PasCard:28 | Defensible: unread CIP68 Union/type carriers. |
| CU-061 CardaLog:49 | Defensible: hash of CBOR; no additional byte surgery is named. |
| CU-227 PasCard:22 | Defensible: token-name equality and mint access, not a named remainder primitive. |
| CU-029 CABOL:24; CU-131 CABOL:16; CU-142 AdaBasic:60; CU-143 PasCard:31; CU-145 PasCard:35/:38; CU-147 AdaBasic:35/:41; CU-201 CABOL:29; CU-230 CABOL:12 | Defensible false positives: layout fidelity, acceptance-relation “framing,” process greps, state-machine substrate, and mint/MlResult prose. None is byte surgery. |
| Additional declared non-hits: CU-060 PasCard:27; CU-203 Karda:48 | Defensible / INFO: ByteArray decoding/type carrier and mint/Value/UTF-8 operand carriers, without a specific byte primitive in the bullet. |

Thus **29 of the 31 search exclusions are defensible or borderline INFO; two must become rows**. The additional declared non-hits and the two unhit CU-045 rows have also been adjudicated.

**Text-parsing family ruling:** keep the nine CU-023/CU-045 exclusions as INFO, not required additions. WO-R4C-BS.md:16 defines the mission as the remaining **bytestring builtins**, exemplified by slice/index/contains/concat beyond the word policies. `int.from_utf8` and ASCII-decimal `bytearray_to_int` describe textual numeric parsing, not the unsigned binary byte-to-integer builtin. Binary decode does not implement their character validation, decimal interpretation or malformed-text behavior. The exclusion is defensible because it states this boundary explicitly; the served binary decode in CU-023 CABOL remains censused. This does not excuse omitted byte primitives explicitly named inside another fragment. Nor does it mean textual formatting plus an explicit concatenation, such as CU-106's signed message, is excluded.

## Blocker-statement probes

### Corrected notes and dispositions

I checked all ten rewritten existing dispositions and the compiler-facing suffixes changed in the 12 units. Shared probes below are independent sources, not copies of the author's output. They test availability/refusal, not full source equivalence.

| Correction | Probe and exact result |
|---|---|
| CU-057 OR (LIMITATIONS:61, DISPOSITIONS:307) | `check k_or.karda`: exit 0, stdout `ok: k_or.karda`; compile: exit 0, stdout `stamp=[RESIDUAL-SC] ok`. |
| CU-057 remaining encode/crypto/redeemer forms | `k_encode.karda`: exit 1, `KARD-E2801 line 3, column 23-line 3, column 31: unknown byte view bytes[\`fromint…]: the byte domain spells bytes[\`len(x)], bytes[\`at(x;i)], bytes[\`slice(x;from;to)], bytes[\`concat(x;y)], and bytes[\`int(x)]`. `k_sha2`, `k_keccak`, `k_ecdsa` respectively name unknown functions `sha2_256`, `keccak_256`, `verify_secp256k1_ecdsa` (KARD-E2905); `k_redeemer` is KARD-E2821. |
| CU-060 certifying / two entries (LIMITATIONS:55, DISPOSITIONS:335) | `check k_certifying.karda`: exit 0, `ok: k_certifying.karda`; compile 0, `stamp=[RESIDUAL-SC] ok`. `k_multiple.karda`: exit 1, `KARD-E2831 line 4, column 1-line 4, column 2: exactly one entry is selected: this artifact applies a purpose combinator more than once (certifyingValidator and rewardingValidator) (KRD-05)`. `k_ed25519` refuses KARD-E2905. |
| CU-106 CABOL (DISPOSITIONS:538) | `compile c_ed25519.cabol -o c_ed25519.uplc`: exit 0, stderr `CPS optimizations: 7 substitutions` and `Wrote c_ed25519.uplc`; UPLC contains `verifyEd25519Signature`. `c_decimal.cabol`: exit 1, stderr ends `error: [BE-CODEGEN] Builtin INTEGER-TO-STRING not yet mapped`. |
| CU-108 raw versus policy-channel redeemer (DISPOSITIONS:587) | `k_raw_redeemer.karda`: check/compile 0, `ok: k_raw_redeemer.karda` / `stamp=[RESIDUAL-SC] ok`. `k_mint_redeemer.karda`: exit 1, `KARD-E2821 line 2, column 42-line 2, column 50: unknown name \`redeemer\`: the locked surface resolves names only through the lambda's parameters and bindings; there is no fallback to a global name (KRD-06)`. |
| CU-108 exact raw projection / script-info spellings | `k_raw_payload.karda`: exit 1, stderr exactly `locked_surface: emit_as_rawbytes on a non-bytes operand`. `k_info_call`: KARD-E2905 “the script info is a checked value, not data: it cannot be passed as a call argument”; `k_info_read`: KARD-E2903 “the script info is unnarrowed under anyValidator (R2): narrow it to one purpose before reading below it”. These reproduce the named spellings, not a proof that every possible nominal cast is unavailable. |
| CU-095 / CU-108 mint scope | `k_mint_scalar.karda`: check/compile 0. `k_mint_whole`: KARD-E2827 “unknown TxInfo view \`tx\`mint\`”. `k_mint_computed`: exit 1, `KARD-E2801 line 3, column 41-line 3, column 46: expected the token name string in the mint view, as in tx[\`mint;\`asset(\`script;"6e6674")]`. |
| CU-014/:66, CU-024/:63, CU-225/:68 landed fragment suffixes | `k_byte_views.karda` (length, int, at, prefix slice) check/compile 0; `k_prefix4.karda` check 0, `ok: k_prefix4.karda`. |
| CU-108 CABOL (LIMITATIONS:9, DISPOSITIONS:573) | Its actual artifact compiles 0, stderr `CPS optimizations: 10 substitutions` / `Wrote CU-108-artifact.uplc`; its source already declares MINTING-POLICY-OF and SCRIPT-PURPOSE. MINTING. Catalogue fixture `c_bytes_fixed.cabol` compiles 0, `Wrote c_bytes_fixed.uplc`. Dynamic SELECT-reference spelling in `c_dynamic_select.cabol` refuses CABOL-SYNTAX-ERROR at 9:53; `src/cps/transform_validate.ml:1433/:1453` projects input refs only for `select_utxo_names`, supporting the scoped membership residual. |

**Additional corrected blocker audit sample (nine units, exceeding the required five):** CU-001 LIMITATIONS:80 / DISPOSITIONS:27; CU-016:62/:125; CU-088:67; CU-095:55/:489; CU-108:55/:587; CU-113:60; CU-226:70; CU-053 DISPOSITIONS:265; CU-128 LIMITATIONS:77 / DISPOSITIONS:685. The live mint host checks/compiles; `tx.inputs`, `tx.inputs.out_ref`, `tx.inputs.datum`, `tx.outputs`, whole `tx.mint`, and `tx.value.token_name` each refuse KARD-E2827 with their exact view name. `k_hex.karda` refuses `KARD-E2801 line 3, column 37-line 3, column 42: expected \`]\` closing the require`; `k_library.karda` refuses KARD-E2832 and ends “this artifact applies none”; `k_sha256d` refuses KARD-E2905 unknown function `sha256d`. The dual/tri-purpose histories are expressly not re-derived and are not treated as fresh host-absence claims. **These corrections hold except CU-108's surviving byte-construction claim**, detailed below.

Artifact spot checks corroborate the posture wording: CU-001/053/095/108/113 Karda exit 1 with `karda vector: empty`; CU-060/088/226 exit 1 with KARD-E2832; CU-057 exits 1 with KARD-E2826 at 117:55–117:64 (unknown datum key `deadline`); CU-016/128 check 0. An accepted ledger state is not silently changed because a current route refuses.

### Sixteen further statements not probed by either earlier review

These samples concern additional forms/claims, not re-counting the earlier OR, length, ordering, host and raw-redeemer probes. **10 hold; 6 do not.** Some claims occur in more than one lane-authored row; required matching corrections are enumerated under R3-F2.

| Statement / location | New probe, exact output excerpt | Holds? |
|---|---|---|
| CU-024 AdaBasic, DISPOSITIONS:153: parity “needs arithmetic” | `a_mod_integer.abas` uses the installed AuctionDatum's Integer `highest_bid MOD 2`; check 0, stdout `ok: a_mod_integer.abas`; compile 0, stdout `uplc_text length: 101011 mode=residual stamp=[RESIDUAL-SC] ok`. | **No** |
| CU-021 AdaBasic, :139: byte equality unsanctioned | `a_distinct_bytes_eq.abas` compares distinct ByteString datum fields `asset_policy = asset_name`; check 0, `ok: a_distinct_bytes_eq.abas`; compile 0, `uplc_text length: 97555 mode=residual stamp=[RESIDUAL-SC] ok`, containing `equalsByteString`. | **No** |
| CU-228 AdaBasic, :825: no byte-string type | `a_bytes_plain.abas`: `DIM Probe AS ByteString`, assignment `"abc"`, equality; check 0, `ok: a_bytes_plain.abas`; compile 0, `uplc_text length: 75746 mode=residual stamp=[RESIDUAL-SC] ok`. | **No** |
| CU-149 PasCard, :734: no usable byte-string datum field | `p_bytes_datum.pascard` decodes a record with a Bytes payload; check 1, `p_bytes_datum.pascard:1:1: error: [PASC-EP-E008] the datum record holds values the legs cannot read`. An unused Bytes type declaration itself passes (`p_bytes.pascard`); the missing consumable leg, rather than every type declaration, is supported. | Yes, scoped |
| CU-108 PasCard, :594: no arithmetic | `p_arith_slot.pascard` uses `Datum.x mod 2` in OutputPaysLovelaceAtLeast; check 0, `ok: p_arith_slot.pascard`; compile 0, `stamp=[RESIDUAL-SC] ok`, containing `remainderInteger`. | **No** |
| CU-113 CardaLog, :608: tx mint field unexposed | `l_mint.clog`, `tx_mint(<28-byte policy>, "77", 1)`: check/compile 0; compile stdout `stamp=[RESIDUAL-SC] ok`, stderr `CPS optimizations: 14 substitutions`. | **No** |
| CU-108 CardaLog, :580: no integer-to-byte conversion | `l_encode.clog`: check 1, `CLOG-E3008: l_encode.clog:18:5-18:32: unknown relation \`integer_to_bytes/2\``. | Yes |
| CU-149 CardaLog, :720: FC06 sha256_eq not a locked relation | `l_sha.clog`: check 1, `CLOG-E3008: l_sha.clog:18:5-18:40: unknown relation \`sha256_eq/2\``. | Yes |
| CU-114 Karda, :650: CBOR serialization remains missing | `k_serialise.karda`: check 1, `KARD-E2905 line 3, column 17-line 3, column 31: unknown function \`serialise_data\``. | Yes |
| CU-106 Karda, :552: decimal string formatting missing | `k_str.karda`: check 1, `KARD-E2905 line 3, column 17-line 3, column 20: unknown function \`str\``. | Yes |
| CU-226 Karda, :818: withdrawals view missing | `k_withdrawals.karda`: check 1, `KARD-E2827 line 3, column 29-line 3, column 41: unknown TxInfo view \`tx\`withdrawals\``. | Yes |
| CU-037 AdaBasic, :188: integer-to-string missing | `a_str.abas`: check 1, `a_str.abas:13:13: error: [ABAS-E2226] a_str.abas:13:13: [ABAS-E2226] unknown function "STR"`. | Yes |
| CU-024 CardaLog, :167: mod arithmetic missing | `l_mod_fixed.clog`: check 1, `CLOG-LC2-E-PARSE: l_mod_fixed.clog:18:7-18:7: expected a comparison operator (\`>=\`, \`>\`, or \`<=\`), found identifier \`is\``. | Yes |
| CU-024 Karda, :174: mod spelling missing | `k_mod_percent`: KARD-E2800 “unexpected character \`%\`”; `k_mod_call`: `KARD-E2801 line 3, column 17-line 3, column 20: expected an expression`. | Yes |
| CU-014 CardaLog, :83: no value/token-map relation | `l_input_enumerate.clog`, `tx_input_value(Beneficiary, _Cs, _Name, _Qty)`: check/compile 0; compile stdout `stamp=[RESIDUAL-SC] ok`, stderr `CPS optimizations: 20 substitutions`. | **No** |
| CU-229 Karda, :881: cons has no spelling | `k_cons.karda`: check 1, `KARD-E2801 line 3, column 23-line 3, column 28: unknown byte view bytes[\`cons…]`. | Yes |

The accepted generic forms do not establish closure of the corresponding corpus contracts. Conversely, operand/traversal gaps cannot justify claiming that these generic forms do not exist. Initial unsupported DIM initialization, wrong nominal arguments, and naked PasCard arithmetic-expression attempts were exploratory failures; the accepted forms above replace them as discriminating evidence. A check-only AdaBasic mint/hash experiment that failed during lowering is not used to claim a working compiled capability.

## New findings with severity and exact required changes

### R3-F1 HIGH — Eight clear class rows remain missing

Add the following same-state rows to DISPOSITIONS, naming the byte fragment and its actual remaining operand/other-class edges. Update the report's current counts and search/exclusion account. **All eight ledger states are `accepted`; none is already a census row. No state flip or artifact rewrite is required.**

| Required row | Actual file and line | Clear class evidence |
|---|---|---|
| CU-048 PasCard | `U/CU-048-nebula/LIMITATIONS.md:23` | `paid_buyer` explicitly lists ByteArray ops within CIP-68 label/type/trait matching. |
| CU-048 CardaLog | `U/CU-048-nebula/LIMITATIONS.md:76` | Same named `paid_buyer` leg explicitly lists bytearray ops. The artifact itself says take/compare at `CU-048-nebula.clog:46`. |
| CU-050 Karda | `U/CU-050-projected-nft-whirlpool/LIMITATIONS.md:74` | Explicit `bytearray.push` receipt-name construction; a single-byte append is in this class even though hashing and mint operands also block. |
| CU-056 CABOL | `U/CU-056-cardano-swaps/LIMITATIONS.md:20` | Named beacon-generation and sorted-pair legs. The artifact's :49–53 explicitly describes byte concatenation and asset ordering. |
| CU-056 AdaBasic | `U/CU-056-cardano-swaps/LIMITATIONS.md:50` | Explicit sorted-pair ordering `asset1 < asset2` and missing bytestring spelling. |
| CU-056 Karda | `U/CU-056-cardano-swaps/LIMITATIONS.md:68` | Same named asset ordering / beacon derivation. |
| CU-132 PasCard | `U/CU-132-cardano-options-catalyst-milestone/LIMITATIONS.md:40` | Explicit concatenation `output_index_byte || tx_id` before sha2_256. |
| CU-161 CABOL | `U/CU-161-plinth-plutarch-comparison-smart-tokens-/LIMITATIONS.md:12` | Explicit `nodeKey < currCS < nodeNext`; the source's keys are currency-symbol bytes. |

I followed the named references into the local pinned corpus (read-only root `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/`):

- `spacebudz/nebula/4226eae252f3/contract/src/nebula/lib/nebula/validation.ak:189/:214/:216/:252` has take/concat/drop/take in `paid_buyer` (:168). This defeats REPORT:744–748's exclusion of the two explicit ByteArray-ops bullets; an unrelated Value/metadata blocker does not remove those byte fragments.
- `PaimaStudios/projected-nft-whirlpool/53f8840c2535/cardano/validators/hololocker.ak:428` has `blake2b_256(bytearray.push(base, counter))`.
- `fallen-icarus/cardano-swaps/5657d09c2f85/aiken/lib/cardano_swaps/two_way_swap/utils.ak:62–64/:73` has byte concat in beacon generation; `common/utils.ak:61–69` implements asset ordering with `bytearray.compare` on policy IDs, then names.
- `seungheonoh/plinth-plutarch-comparison/e21532661107/src/SmartTokens/Contracts/ProgrammableLogicBase.hs:705–711` compares nodeKey/currCS/nodeNext; `src/SmartTokens/Types/PTokenDirectory.hs:198–199` declares key/next as `PAsData PCurrencySymbol`.

These are named corpus byte operations, not merely hash-only or type-only mentions. Six are absent from both the census and declared exclusions; two are incorrectly excluded. The stated file counts are accurate but are not evidence of a complete class census.

### R3-F2 MEDIUM — Lane-authored records still contain false compiler blockers

Required edits are confined to the following current lane text; preserve old source artifacts and earlier-lane historical bullets. Each row specifies the false text and replacement scope.

| Unit / required file:line | Wrong lane text | What the compiler does / required correction |
|---|---|---|
| CU-024 AdaBasic — DISPOSITIONS:153 | “the mod-2 parity pick needs arithmetic … Unblocking … an arithmetic class” | `a_mod_integer` checks and compiles dynamic Integer MOD. Drop the arithmetic-absence blocker/unblocking class; retain the actual missing byte-length/preimage operand forms. Do not copy the old bullet's stale arithmetic claim into the current note. |
| CU-021 AdaBasic — DISPOSITIONS:139; CU-057 AdaBasic — :286 | “byte equality … unsanctioned” / “byte-equality … register decisions” | Distinct declared ByteString fields compare and compile with `equalsByteString` (`a_distinct_bytes_eq`). Remove generic byte-equality absence as a blocker; name the unavailable digest/preimage/redeemer operands and hash/framing forms instead. |
| CU-228 AdaBasic — DISPOSITIONS:825 | “no byte-string type … exists” | `a_bytes_plain` checks/compiles ByteString declaration, quoted text assignment and equality. Drop the nonexistent type blocker; length/index/slice/append remain independently missing. |
| CU-108 PasCard — DISPOSITIONS:594; CU-114 PasCard — :657 | “no … arithmetic” / “no … arithmetic forms” | `p_arith_slot` checks/compiles dynamic MOD in a canonical integer operand slot. Scope limitations to the specific needed route/operands or operations; retain byte construction/serialization residuals, without declaring all arithmetic absent. |
| CU-113 CardaLog — DISPOSITIONS:608 | “tx mint field unexposed … Unblocking: the mint view” | `l_mint` checks/compiles `tx_mint/3`. Drop generic mint-view absence; retain the computed-name byte-concat and any precise missing source-selection/operand form. |
| CU-014 CardaLog — DISPOSITIONS:83 | A byte-prefix test and value/token-map relation: “neither exists” | `l_input_enumerate` checks/compiles `tx_input_value/4` yielding policy/name/quantity. Remove blanket value/token relation absence. The prefix builtin still refuses; describe any source-specific input-selection limitation separately, or simply retain the unrendered prefix-scan posture without inventing a general missing view. |
| CU-108 Karda — DISPOSITIONS:587 and `U/CU-108-opshin-example-nft-minting-policy/LIMITATIONS.md:55` (R4BS suffix) | “Byte construction and concatenation landed (bytes[\`at], bytes[\`int], bytes[\`concat])” / “construction/concatenation landed” for `bytes([ref.idx])` | `at` and `int` return **Integer**, not a singleton ByteString. `k_at_as_byte` and `k_int_as_byte` refuse KARD-E2833, naming concat argument 2 as Integer; `k_encode` refuses an encode view. Say indexing/binary decode and concat landed; the integer-to-singleton-byte construction needed by `bytes([ref.idx])` remains missing. Add that exact residual/unblocking encode form. |

For the last row, the exact first refusal is:

```text
KARD-E2833 line 3, column 22-line 3, column 67: the byte views consume byte values — a declared bytes-shaped datum field (bytes / pub_key_hash / script_hash), a quoted-string byte operand, or another byte view's byte result; argument 2 of bytes[`concat(…)] is Integer (the byte domain is not an integer width, KRD-09)
```

`src/karda/locked_check.ml:466–472` confirms that len/int/at yield TInt and concat/slice yield TBytes. This is a false landed-capability claim, not a demand to implement encoding in this documentation round.

Update REPORT section 10's audit account at :817–849 to reflect the corrected, explicitly tested scopes. The present assertion that every compiler-facing blocker was audited is stronger than the demonstrated results; the missing coverage is not repaired by the spot refusals it lists.

### R3-F3 LOW — New CABOL row gives the conversion's arguments in the wrong order

CU-149 CABOL, DISPOSITIONS:713, displays `INTEGER-TO-BYTES(value, width, endianness)`. Replace it with **`INTEGER-TO-BYTES(big-endian, width, value)`**, where the first argument is Boolean. `src/cps/transform_expr.ml:1578–1586` maps the alias directly to the established `integerToByteString` primitive, without reordering. My correct-order `FUNCTION INTEGER-TO-BYTES(TRUE, 1, 5)` compiles in `c_bytes_fixed.cabol` (exit 0, `Wrote c_bytes_fixed.uplc`). This correction does not assert that the whole sign-prefixed arbitrary-precision encoder has been re-derived.

**INFO:** CU-149 CABOL's admitted lack of complete encoder qualification is disclosed honestly (:695–697 and :713); my `c_sha.cabol` additionally compiles `FUNCTION SHA2-256` (0, `Wrote c_sha.uplc`). A hash spelling is therefore available, but no complete seal-equivalence claim follows. PasCard knows a `Bytes` declaration (`p_bytes` checks/compiles), while the attempted usable datum record refuses PASC-EP-E008; do not equate the two observations. Borderline text parsing and indirect/type-only rows above do not determine REVISE.

## Section 10 honesty and what I did not check

The numerical census/search claims reproduce. The report clearly says no build/sweep ran, distinguishes shipped fragments from byte-frozen artifacts, retracts the round-2 false claims, discloses the 52 historical files, and labels CU-149 CABOL and dual/tri-purpose semantics as not re-derived. I found no evidence of a hidden executable gate rerun or altered ledger. I cannot authenticate the time at which every author command ran. Its broad blocker-audit assurance is incomplete in light of R3-F2; an honestly listed spot probe does not prove absence of every related compiler form.

No dune, lake, Lean, build, executable gate rerun, suite, corpus sweep, fixture repin, evaluator campaign or performance measurement ran. None is required to close this documentation/census fix. I did not requalify original value-level byte-view semantics, whole-contract equivalence, or all 127 original translations. A failed exploratory spelling is not proof of universal impossibility; accepted forms are used only to refute generic absence claims. No unrelated earlier-lane stale text is a required edit. The only repository write is this dossier; probe writes stayed in `P`. No commit, push, source/test/register/ledger change was made.
