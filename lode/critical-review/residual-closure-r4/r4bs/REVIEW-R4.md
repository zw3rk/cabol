verdict: ACCEPT

# R4BS residual-closure — round-4 narrow re-review

reviewer: gpt-6.1-sol (codex CLI, fresh context, round-4 narrow re-review of the round-3 change list; assigned by the user on 2026-10-13)

## Scope

Reviewed `8b0aea8e304b714259373945ea2462ac228a47ac` on `family/r4bs-res01`; HEAD equals that commit and the worktree was clean at entry. I did not write the reviewed work or delegate this review. I read REVIEW-R3's “New findings with severity and exact required changes” first, then `git show --stat 8b0aea8e3` and its diff. **By the controller's ruling, this checks only the sixteen listed changes; no new completeness pass or sampling of unrelated corpus statements was made.**

`git diff --name-only 8b0aea8e3^ 8b0aea8e3` and `P/audit.py` find exactly four files: the lane report, dispositions, and CU-108's LIMITATIONS.md / VERIFICATION.md. Exact audit output: `changed_files 4`, `scope_violations []`, `missing_allowed_files []`. No compiler source, test, register, ledger or corpus source artifact changed. Scope passes.

Abbreviations: `R` = `lode/language-family/residual-closure-2026-10-05/lanes/R4BS-REPORT.md`; `D` = its sibling `R4BS-dispositions.json`; `U` = `examples/corpus-idiomatic/cardano-2026-08-29/`; `L` = `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`. Unit identifiers in the table resolve to the full directory named by that D row.

`P` is `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4bs-r4-probes/`; `BIN` is `/Users/angerman/Projects/zw3rk/cabol-r4bs-res01/_build/default/src/`. All probe sources, scripts, logs and emitted files stayed in P.

## Sixteen required changes

Commands below run with cwd P: **check** means `BIN/<language>/<language>_main.exe check <file>`; **compile** means the same binary with `compile <file> -o <stem>.uplc`. CABOL uses `BIN/cabol.exe compile <file> -o <stem>.uplc`. Complete literal commands and unedited outputs are in `P/TRANSCRIPT.md`; quoted diagnostics below are exact excerpts. “Yes / yes” means applied / true within the stated scope.

| # | Required change | Applied / true | Evidence: location, command and output |
|---|---|---|---|
| 1 | R3-F1 CU-048 PasCard | Yes / yes | D:251, L:317: `accepted` in both. U/CU-048/LIMITATIONS.md:23: paid_buyer take/concat/drop; metadata/value/list edges retained. Check `p_concat.pascard` and `p_take.pascard`: exit 1, `[PASC-EP-E008] expected a value operand here`. |
| 2 | R3-F1 CU-048 CardaLog | Yes / yes | D:244, L:320: `accepted` in both. U/CU-048/LIMITATIONS.md:76: paid_buyer take/compare plus value/list edges. Check `l_slice.clog` / `l_lt.clog`: exit 1, ``unknown relation `bytes_slice/4` `` / ``unknown relation `bytes_lt/2` `` (CLOG-E3008). |
| 3 | R3-F1 CU-050 Karda | Yes / yes | D:258, L:324: `accepted` in both. U/CU-050/LIMITATIONS.md:74: bytearray.push receipt-name construction, encode/hash/serialization edges. Check `k_at_as_byte.karda`: exit 1, ``argument 2 of bytes[`concat(…)] is Integer``; `k_encode.karda`: exit 1, ``unknown byte view bytes[`fromint…]``; `k_blake.karda` / `k_serialise.karda`: exit 1, ``unknown function `blake2b_256` `` / ``unknown function `serialise_data` ``. |
| 4 | R3-F1 CU-056 CABOL | Yes / yes | D:307, L:421: `accepted` in both. U/CU-056/LIMITATIONS.md:20 and artifact:49–53 name beacon concat and sorted-pair ordering. Compile `c_append_lt_live.cabol`: exit 0, `Wrote c_append_lt_live.uplc`; emitted `appendByteString` and `lessThanByteString`. Remaining companion endpoints are at **this artifact's one-purpose LINKAGE boundary** (LIMITATIONS.md:9), not a claim that generic minting/rewarding hosts are absent. |
| 5 | R3-F1 CU-056 AdaBasic | Yes / yes | D:300, L:423: `accepted` in both. U/CU-056/LIMITATIONS.md:50: sorted-pair byte ordering plus beacon hashing. Check `a_order.abas`: exit 1, `[ABAS-E2207] <: ordering operands must both be Integer, Lovelace, or PosixTime`; `a_sha256.abas`: exit 1, `[ABAS-E2226] unknown function "SHA256"`. |
| 6 | R3-F1 CU-056 Karda | Yes / yes | D:321, L:424: `accepted` in both. U/CU-056/LIMITATIONS.md:68: asset ordering and beacon hashing. Check `k_order.karda`: exit 1, `byte arrays have no locked ordering comparison — only bytewise equality is attested` (KARD-E2823); `k_sha2.karda`: exit 1, ``unknown function `sha2_256` `` (KARD-E2905). `k_concat.karda` checks/compiles 0, `stamp=[RESIDUAL-SC] ok`. |
| 7 | R3-F1 CU-132 PasCard | Yes / yes | D:748, L:457: `accepted` in both. U/CU-132/LIMITATIONS.md:40: `output_index_byte || tx_id` before hashing; OutputReference/hash operand edge retained. Check `p_concat.pascard`: exit 1, `[PASC-EP-E008] expected a value operand here`. |
| 8 | R3-F1 CU-161 CABOL | Yes / yes | D:797, L:736: `accepted` in both. U/CU-161/LIMITATIONS.md:12: currency-symbol node ordering; proof-driven directory walk remains unrendered. Compile `c_append_lt_live.cabol`: exit 0, `Wrote c_append_lt_live.uplc`, emitted `lessThanByteString`. |
| 9 | R3-F2 CU-024 AdaBasic arithmetic | Yes / yes | D:153 removes arithmetic absence, keeps preimage/length operands. `a_mod_integer.abas` check/compile 0: `ok: a_mod_integer.abas`; `uplc_text length: 101011 mode=residual stamp=[RESIDUAL-SC] ok`, emitted `modInteger`. Check `a_length.abas`: exit 1, `[ABAS-E2226] unknown function "LENGTH"`. |
| 10 | R3-F2 CU-021 / CU-057 AdaBasic equality | Yes / yes | D:139/:328 remove generic equality absence, retain source payload/hash/framing edges. `a_distinct_bytes_eq.abas` check/compile 0: `ok: a_distinct_bytes_eq.abas`; `uplc_text length: 97555 mode=residual stamp=[RESIDUAL-SC] ok`, emitted `equalsByteString`. Check `a_sha.abas` / `a_concat.abas`: exit 1, `unknown function "SHA2_256"` / `unknown function "CONCAT"` (ABAS-E2226). |
| 11 | R3-F2 CU-228 AdaBasic type | Yes / yes | D:881 drops nonexistent-type blocker. `a_bytes_plain.abas` check/compile 0: `ok: a_bytes_plain.abas`; `uplc_text length: 75746 mode=residual stamp=[RESIDUAL-SC] ok`. Check `a_length.abas`, `a_index.abas`, `a_slice.abas`, `a_concat.abas`: exit 1, ABAS-E2226 naming `LENGTH`, `INDEX`, `SLICE`, `CONCAT`. |
| 12 | R3-F2 CU-108 / CU-114 PasCard arithmetic | Yes / yes | D:636/:699 drop blanket arithmetic absence, retain byte construction/serialization residuals. `p_arith_slot.pascard` check/compile 0: `ok: p_arith_slot.pascard`; `stamp=[RESIDUAL-SC] ok`, emitted `remainderInteger`. Concat refusal as #7. |
| 13 | R3-F2 CU-113 CardaLog mint view | Yes / yes | D:650 exposes `tx_mint/3`, retains computed-name concat. `l_mint.clog` check/compile 0: locked manifest; `stamp=[RESIDUAL-SC] ok`, `CPS optimizations: 14 substitutions`. Check `l_concat.clog`: exit 1, ``unknown relation `bytes_concat/3` `` (CLOG-E3008). |
| 14 | R3-F2 CU-014 CardaLog value view | Yes / yes | D:83 removes blanket value/token relation absence. `l_input_enumerate.clog` check/compile 0: locked manifest; `stamp=[RESIDUAL-SC] ok`, `CPS optimizations: 20 substitutions`. Prefix-scan residual retained; check `l_slice.clog`: exit 1, ``unknown relation `bytes_slice/4` `` (CLOG-E3008). |
| 15 | R3-F2 CU-108 Karda construction, both records | Yes / yes | D:629 and U/CU-108/LIMITATIONS.md:55 both say at/int return Integer and explicitly require an encode view; VERIFICATION.md:73 records provenance. `k_at_as_byte.karda` / `k_int_as_byte.karda` check 1, KARD-E2833, ``argument 2 of bytes[`concat(…)] is Integer``; `k_encode.karda` check 1, KARD-E2801. `k_byte_views.karda` and `k_concat.karda` check/compile 0. Source confirms TInt/TBytes results: `src/karda/locked_check.ml:464`; closed view catalogue: `src/karda/locked_parse.ml:328`. |
| 16 | R3-F3 CU-149 CABOL argument order | Yes / yes | D:762 gives `INTEGER-TO-BYTES(big-endian, width, value)`, first argument Boolean. `BIN/cabol.exe compile c_bytes_fixed.cabol -o cbf.uplc`: exit 0, `Wrote cbf.uplc`; source contains `INTEGER-TO-BYTES(TRUE, 1, 5)`. `src/cps/transform_expr.ml:1439` matches flag/width/value; :1580 maps the alias directly without reordering. No complete encoder-equivalence claim added. |

## Counts check

`python3 P/audit.py`, exit 0; exact output saved in `P/audit.txt`:

```text
parent {"languages": {"adabasic": 24, "cabol": 24, "cardalog": 28, "karda": 27, "pascard": 24}, "rows": 127, "states": {"accepted": 114, "recorded-gap": 13}, "units": 33}
added {"languages": {"adabasic": 1, "cabol": 2, "cardalog": 1, "karda": 2, "pascard": 2}, "rows": 8, "states": {"accepted": 8}, "units": 5}
current {"languages": {"adabasic": 25, "cabol": 26, "cardalog": 29, "karda": 29, "pascard": 26}, "rows": 135, "states": {"accepted": 122, "recorded-gap": 13}, "units": 36}
existing_state_changes []
duplicates []
removed_rows []
```

R:885–887 matches. The additions touch five units, three newly represented: CU-048, CU-050, CU-161. The script asserts each of the eight additions equals its ledger `accepted` state (ledger lines in the table). R:901–910 explicitly subtracts CU-048 PasCard/CardaLog from the historical 31 exclusions, leaving 29, and explains the other six omissions without claiming another search pass. The cited T1/T3 terms (R:706/:713) do not match those named bullets. No new search was run.

## Probes and audit honesty

**41 bounded compiler commands over 31 sources; no timeout.** Each subprocess had a 30-second limit. Earlier-review probe sources were copied into P, inspected and independently rerun; the ten section-11 author probe sources at `takeover/r4bs/r3/` are byte-identical to their copies here. Positive checks were followed by compilation; refusals above come from the built public check routes. `P/TRANSCRIPT.md` retains full stdout/stderr, including structure warnings and optimization messages.

Exact Karda refusal for `k_at_as_byte.karda` (check, exit 1):

```text
KARD-E2833 line 3, column 22-line 3, column 67: the byte views consume byte values — a declared bytes-shaped datum field (bytes / pub_key_hash / script_hash), a quoted-string byte operand, or another byte view's byte result; argument 2 of bytes[`concat(…)] is Integer (the byte domain is not an integer width, KRD-09)
```

The int variant reproduces columns 22–66; encode reproduces KARD-E2801 columns 23–31. These match R:939–947 and the corrected LIMITATIONS suffix.

R:817–824 now explicitly distinguishes reading blockers from probing only listed statements and disclaims testing every compiler-facing claim. R:875–878 and :914–956 accurately describe documentation-only changes and the named probe results; those outputs reproduce, including `Wrote cbf.uplc`. No evidence contradicts its no-build account; I cannot authenticate the historical timing of author commands.

One scoped control, `a_hash_fields.abas`, checks 0 (`ok: a_hash_fields.abas`) but compile exits 1: `[ABAS-LOWER] [ABAS-CTX-CORE] CONTEXT validator body must be WITH … SCRIPT, WITH DATUM, MATCH REDEEMER`. This is not used as proof of universal hash impossibility or whole-contract closure. The named SHA2_256/SHA256 function refusals and source-operand scoping are the relevant claims here.

## Findings

None. All sixteen required changes are applied and true in their stated scope. No plainly false compiler statement was found in the fix's changed text.

## INFO

I read all of “Seen, not changed” (R:958–967). **None requires a further lane fix before merge under the controller's ruling.** The old CBL-42 draft argument order at R:341 is a real, disclosed defect already assigned to the controller when applying the register entry. Its compilation caveat also reproduces: `BIN/cabol.exe compile c_wrong_order.cabol -o c_wrong_order.uplc`, exit 0, `Wrote c_wrong_order.uplc` for `INTEGER-TO-BYTES(WS-N, 8, TRUE)`; compilation alone does not establish correct argument types. The other listed items are unchanged exclusions and explicitly unrederived historical/purpose statements, outside this acceptance list.

## What I did not check

No new census completeness pass, corpus sweep, unrelated statement sampling, build, dune, lake, Lean, suite or executable gate rerun. I did not requalify round-1 byte-view value semantics, full source-contract equivalence, arbitrary-precision encoder equivalence, or every alternative language spelling. Those are not required for this narrow documentation/census re-review. Only this dossier and P were written; no commit, push, source, test, register, ledger or corpus artifact change was made.
