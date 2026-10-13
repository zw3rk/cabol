verdict: REVISE
# Independent review of the R4 register application
reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13)

## scope

Reviewed `family/rc-registers` at `35149c6e4` against `73214fc97`, with fresh readers who did not author the application. Read-only parallel batches covered citation rewriting, the byte catalogue, and the CardaLog checked/reference boundary; the primary reviewer extracted/diffed all entries, reran all 96 reported probes, and added Karda value probes. This is the requested bounded independent review, not release qualification.

`git log --oneline 73214fc97..HEAD` returned exactly:

```text
35149c6e4 residual-closure(R4): draft-to-final register id table for the census wave
9a899e465 residual-closure(R4): census-wave registers applied — 20 entries under the final ids (CBL-42..47, PAS-27..29, ABA-37..39, KRD-30..34, CLG-29..31); KRD-33 states the landed reduction behaviour, CBL-47 argument orders corrected
644ee7c91 residual-closure(R4): rewrite the census-wave draft register ids to their final ids in unit notes and ledger notes (R4MV unchanged)
f70cf2d51 residual-closure(R4): register draft-id rewrite tool and its unit tests
```

Read `git diff 73214fc97..HEAD`, the six reports' REGISTER PROPOSAL sections, both rewrite files, affected source paths, and relevant tests. The initial worktree was clean. No dune, lake, build, commit, or compiler/source edit was performed. The only worktree addition is this dossier. All generated probes, scripts, copied notes and output files are under the authorized scratch root.

Command abbreviations used below are reproducible shell variables:

```sh
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/registers-probes
BIN=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin2
```

Register locations below are relative to `lode/language-family/corpus-translation-2026-09-17/sections/`; report locations are relative to `lode/language-family/residual-closure-2026-10-05/lanes/`.

## entry fidelity

Independent extractor: `python3 "$P/main/fidelity.py"` (exit 0). It extracts the explicitly delimited proposal entries directly from the reports and the appended entries directly from the registers, substitutes each lane's own draft-to-final mapping everywhere in that lane's text, and uses `difflib.unified_diff`. It does not use the implementer's assembled entries. Entry-edge separators are excluded. For the three R4BS amendments without a second numbered body title, the numbered proposal title is included. Complete extracted originals, normalized text, applied text and diffs are in `main/fidelity.json`; exact textual diff output is `main/fidelity.txt`.

The 20 own IDs and all in-wave citations match the controller's mapping. No R4RI citation was incorrectly assigned R4MV's KRD-30. There are ten text-identical entries after number normalization. Two entries have accurately named semantic corrections. Remaining differences are detailed below; cosmetic changes and added disposition pointers are not silently treated as verbatim text.

| Final ID | Lane / proposal lines | Applied file:line | Differences after normalizing IDs |
|---|---|---|---|
| CBL-42 | R4MV-REPORT.md:333–370 | cabol.md:1692 | None; verbatim after numbering. |
| PAS-27 | R4MV-REPORT.md:374–394 | pascard.md:1410 | None; verbatim after numbering. |
| ABA-37 | R4MV-REPORT.md:398–417 | adabasic.md:1406 | None; verbatim after numbering. |
| KRD-30 | R4MV-REPORT.md:421–447 | karda.md:1303 | None; verbatim after numbering. |
| CLG-29 | R4MV-REPORT.md:451–474 | cardalog.md:1558 | Bold proposal title → Markdown heading; inserted blank line. Unrecorded presentation change (F5). Body is otherwise verbatim, but contains three inherited false claims (F1–F3). |
| CBL-43 | R4MO-REPORT.md:246–289 | cabol.md:1735 | Removed `(as drafted)` from title. Allowed as part of applying the final ID; body identical. |
| CBL-44 | R4RI-REPORT.md:373–409 | cabol.md:1783 | Two heading lines joined into one bold title. Unrecorded presentation change (F5). Body identical. |
| KRD-31 | R4RI-REPORT.md:413–445 | karda.md:1335 | Two heading lines joined into one bold title. Unrecorded presentation change (F5). Body identical. |
| CBL-45 | R4PI-REPORT.md:310–343 | cabol.md:1824 | None; verbatim after numbering. |
| PAS-28 | R4PI-REPORT.md:345–351 | pascard.md:1436 | None; verbatim after numbering. |
| ABA-38 | R4PI-REPORT.md:353–359 | adabasic.md:1431 | None; verbatim after numbering. |
| KRD-32 | R4PI-REPORT.md:361–368 | karda.md:1372 | None; verbatim after numbering. |
| CLG-30 | R4PI-REPORT.md:370–377 | cardalog.md:1588 | Bold title → heading; `DO:` moved to a separate paragraph. Unrecorded presentation change (F5). Body otherwise identical. |
| CBL-46 | R4CL-REPORT.md:317–340 | cabol.md:1863 | None; verbatim after numbering. |
| KRD-33 | R4CL-REPORT.md:342–389 | karda.md:1385 | Replaced stale unchecked-list refusal with landed unchecked-list and membership-vector semantics; removed report-local `see Fix round 2`. All named in provenance, allowed and verified. |
| KRD-34 | R4BS-REPORT.md:276–328 | karda.md:1440 | None; verbatim after numbering. |
| CBL-47 | R4BS-REPORT.md:332–350 | cabol.md:1892 | Corrected INTEGER-TO-BYTES order, SLICE-BYTES DO order, and generic Bool-first bitwise description. All named in provenance, allowed and verified. |
| ABA-39 | R4BS-REPORT.md:352–371 | adabasic.md:1443 | Proposal title restyled; removed `(adabasic)`; inserted full R4BS-dispositions.json path into census-record reference. Unrecorded editorial changes (F5). Gap example ID correctly changed. |
| PAS-29 | R4BS-REPORT.md:373–399 | pascard.md:1448 | Proposal title restyled; removed `(pascard)`; expanded census-record pointer to full dispositions path and rewrapped sentence. Unrecorded editorial changes (F5). Gap example ID correctly changed. |
| CLG-31 | R4BS-REPORT.md:401–425 | cardalog.md:1603 | Removed `(cardalog)` from title; expanded census-record pointer to full dispositions path and rewrapped sentence. Unrecorded editorial changes (F5). Gap example ID correctly changed. |

Provenance fields pass for all 20 entries: lane, 2026-10-13, `reviewed ACCEPT`, `merged`, final ID and draft ID. R4MV explicitly says final equals draft; the other lanes explicitly state old → final. The 13 R4MV/R4MO/R4RI/R4PI entries name GLM-5.3; the seven R4CL/R4BS entries name gpt-6.1-sol. R4CL's round-3 and R4BS's round-4 review notes are preserved. The KRD-33 and CBL-47 corrections are named accurately. F5 addresses the editorial changes not currently named; F6 records the new semantic corrections required by this review.

Independently located every entry title and checked the numbers table's file:line target against it. Exact result: `PASS: all 20 table file:line targets and provenance lane/date/reviewer/merged/final id`. Every target in `R4-CENSUS-REGISTER-NUMBERS.md:9–28` is correct at this reviewed HEAD. Recompute those line targets after the required edits.

## the corrections

### KRD-33 — allowed and correct

`karda.md:1383` names the stale free-head compiler refusal and the two landed fixes. `karda.md:1393–1401` now correctly distinguishes integer-list reduction, Boolean membership reduction, and length. Reviewed `test/karda/test_karda_reduce_unchecked.ml`, `test_karda_reduce_membership.ml`, and `src/karda/locked_emit.ml:772–859`. The unchecked walker binds and decodes each head; its all-nonzero fold continues after a zero, so a subsequent non-integer still faults.

Own commands: `python3 "$P/main/value_probes.py"` (exit 0, exact terminal summary `PASS 51 route and value probes`); every generated policy was checked and compiled with `"$BIN/karda" check FILE` and `"$BIN/karda" compile FILE -o FILE.uplc`. Value checks used those emitted artifacts with `pluc --timeout 5 FILE.uplc '(con data (...))'`, not reconstructed expected UPLC. Exact commands, complete context terms, stdout/stderr and results are retained in `main/value-results.json`. All compiler subprocesses had a 30-second timeout, evaluations a 10-second subprocess timeout.

| Own program / supplied data | Runtime result | Judgment |
|---|---|---|
| ``s:+/datum`data; require["sum";s=6]``, [1,2,3] | exit 0, `(program 1.1.0 (con unit ()))` | Sum is 6. |
| Same, [1,2,4] | exit 1, `sum6.karda.uplc:101:439: Evaluation error: Encountered error term` | Rejects wrong sum. |
| Bound list ``xs:datum`data; s:+/xs``, empty list, sum=0 | exit 0, unit | Empty sum is 0. |
| Sum, [1, bytes #abcd, 3] | exit 1, `Type mismatch: unIData((B #abcd)) failed: expected I (integer), got major type 2 (bytestring)` | Non-integer fails closed. |
| Sum, bytes #abcd instead of list | exit 1, `Type mismatch: unListData((B #abcd)) failed: expected List (array), got major type 2 (bytestring)` | Non-list fails closed. |
| Direct and bound `&/` on [1,2,3] / [1,0,3] / [] | exit 0 / 1 / 0 | All-nonzero, including empty list. |
| Direct and bound `&/` on [0, bytes #abcd] | exit 1, same unIData error | Reads after false; no concealed malformed tail. |
| Direct and bound `&/` on non-list bytes | exit 1, same unListData error | Non-list fails closed. |
| Direct and bound membership `&/`, both / one / no needles present | exit 0 / 1 / 1 | All-hold Boolean fold. |
| Direct and bound membership `&/`, no needles | exit 0, unit | Empty membership vector holds. |
| Declared signers [a,a,dud], signatories [a], membership sum=2 | exit 0, unit | Counts each present needle. |
| Same context, declared length>=3 / membership sum>=3 | exit 0 / 1 | Length=3 versus membership count=2. |

Additional documented Constr-fields `count[...]` and ``count constrFields ctx`redeemer`` forms both check and compile through a `PlutusV3.anyValidator` context wrapper. KRD-33's bare count, vector/view operand and shadowing diagnostics were rerun as shown below. The existing OUnit suites were read, not rebuilt or claimed as freshly executed; the fresh value evidence above independently tests their important claims.

### CBL-47 — all three corrections allowed and correct

`cabol.md:1890` names every semantic change. `src/cps/transform_expr.ml:1158–1219` preserves argument order into CPS; the conversion literal validator at line 1439 matches flag, width, value. The source comment at line 1535 incorrectly generalizes Bool-first, but the actual dispatch branches and corrected register are consistent.

Own command: `python3 "$P/bytes/audit_catalogue.py"`, exit 0, exact output:

```text
100 spellings checked; 100 compiled; all compiled applications independently parsed/resolved
```

Each call used `"$BIN/cabol" compile --no-optimize "$P/bytes/SPELLING.cabol" -o "$P/bytes/SPELLING.uplc"`. All 100 dispatch spellings compiled, including hyphen/underscore aliases, BYTES/BYTESTRING variants, comparison aliases and policy spellings. The independent UPLC parser resolves lexical bindings to the supplied constants; it does not invent or reconstruct a compilation. Full commands and emitted terms are in `bytes/catalogue.json` and `bytes/catalogue.tsv`.

| Member | transform_expr.ml lines | Emitted builtin application (lexical arguments resolved) |
|---|---|---|
| APPEND-BYTES | 1495–1497 | `[(builtin appendByteString) (con bytestring #6162) (con bytestring #6364)]` |
| SLICE-BYTES | 1498–1500 | `[(builtin sliceByteString) (con integer 1) (con integer 4) (con bytestring #6162636465666768)]` |
| LENGTH-BYTES | 1501–1503 | `[(builtin lengthOfByteString) (con bytestring #6162)]` |
| EQ/EQUALS-BYTES | 1504–1508 | `[(builtin equalsByteString) (con bytestring #6162) (con bytestring #6364)]` |
| LT/LESS-THAN-BYTES | 1509–1513 | `[(builtin lessThanByteString) (con bytestring #6162) (con bytestring #6364)]` |
| LE-BYTES and comparison aliases | 1514–1528 | `[(builtin lessThanEqualsByteString) (con bytestring #6162) (con bytestring #6364)]` |
| CONS-BYTES | 1529–1531 | `[(builtin consByteString) (con integer 65) (con bytestring #6162)]` |
| INDEX-BYTES | 1532–1534 | `[(builtin indexByteString) (con bytestring #6162) (con integer 1)]` |
| AND-BYTES | 1536–1538 | `[(builtin andByteString) (con bool True) (con bytestring #6162) (con bytestring #6364)]` |
| OR-BYTES | 1539–1541 | `[(builtin orByteString) (con bool True) (con bytestring #6162) (con bytestring #6364)]` |
| XOR-BYTES | 1542–1544 | `[(builtin xorByteString) (con bool True) (con bytestring #6162) (con bytestring #6364)]` |
| COMPLEMENT-BYTES | 1545–1547 | `[(builtin complementByteString) (con bytestring #6162)]` |
| SHIFT-BYTES | 1548–1550 | `[(builtin shiftByteString) (con bytestring #6162) (con integer 3)]` |
| ROTATE-BYTES | 1551–1553 | `[(builtin rotateByteString) (con bytestring #6162) (con integer 3)]` |
| TEST-BIT-BYTES | 1554–1556 | `[(builtin testBitByteString) (con bytestring #6162) (con integer 3)]` |
| WRITE-BIT-BYTES | 1557–1559 | `[(builtin writeBitByteString) (con bytestring #6162) (con integer 3) (con bool True)]` |
| REPLICATE-BYTE | 1560–1561 | `[(builtin replicateByte) (con integer 4) (con integer 7)]` |
| BYTESTRING-AND/OR/XOR | 1566–1577 | Same Boolean-first applications, plus emitted length guard. |
| INTEGER-TO-BYTES | 1579–1582 | `[(builtin integerToByteString) (con bool True) (con integer 8) (con integer 258)]` |
| BYTES-TO-INTEGER | 1583–1585 | `[(builtin byteStringToInteger) (con bool True) (con bytestring #6162)]` |

No further wrong catalogue order or function description was found. `python3 "$P/bytes/rerun_examples.py"` independently exercised the exact SLICE and LT examples on parse/check/compile (all exit 0, `check` exactly `Check passed (source).`). CONTAINS-BYTES compile exits 1: `error: [BE-CODEGEN] Builtin CONTAINS-BYTES not yet mapped`. `PIC X ANY LENGTH USAGE BYTE-STRING` compile exits 1 with CABOL-SYNTAX-ERROR at 9:19 and `Error: Unexpected token or missing punctuation`. Each of BYTESTRING-AND/OR/XOR on "ab" and "c" exits 1 with `FUNCTION BYTESTRING-<operation>: operand length mismatch (2 vs 1 bytes) — bitwise operands must be equal length; CABOL never pads or truncates`. Complete exact output is in `bytes/examples.json`.

## the example reruns

`python3 "$P/main/rerun.py"` exited 0 and executed all 96 probes in the implementer's table afresh with bin2: 34 Karda, 23 CABOL, 15 PasCard, 12 AdaBasic and 12 CardaLog. Probe inputs were copied into the authorized scratch directory from inspected wrappers; the substantive example legs match the applied entries. Context declarations and placeholder expansion are disclosed in the labels below. These are fresh compiler executions, not reuse of the implementer's outcome table.

Coverage includes all concrete runnable examples surrounding the four recorded positional posture entries, both Karda neighbour entries, every KRD-33/KRD-34 concrete form, and all CBL-47 examples. Additional Constr-fields forms, 100 catalogue spellings and value discriminators appear above. Normative advice without a source spelling (for example “do not treat zero as whole-map emptiness”) is not misrepresented as a parse test.

Commands in the next table ran in `"$P/main"`: a command `LANG ROUTE FILE` means `"$BIN/LANG" ROUTE FILE`; every compile appended `-o FILE.uplc`. Output is an exact selected stdout or diagnostic line, not an invented expected result. Full stdout/stderr, including structural warnings, and complete commands are in `main/reruns.json`.

| Entry | Probe / wrapper | Command | Exit | Exact selected output |
|---|---|---|---:|---|
| KRD-30 | DO | ` karda check krd30_do.karda ` | 0 | ` ok: krd30_do.karda ` |
| KRD-30 | DO | ` karda compile krd30_do_c.karda ` | 0 | ` stamp=[RESIDUAL-SC] ok ` |
| KRD-30 | DON'T literal policy slot (locked lambda surface) | ` karda check krd30_dont_lit.karda ` | 1 | `` KARD-E2827 line 3, column 35-line 3, column 93: the mint census's policy slot is the symbolic `script — the census reads under the transaction context's own policy id (FAM-2: identity from context only); KRD-12 leaves identity literals unspelled on the locked surface, and `aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa` in the policy slot would fabricate one `` |
| KRD-31 | DO | ` karda check krd31_do.karda ` | 0 | ` ok: krd31_do.karda ` |
| KRD-31 | DO | ` karda compile krd31_do_c.karda ` | 0 | ` stamp=[RESIDUAL-SC] ok ` |
| KRD-31 | DON'T view outside a require comparison | ` karda check krd31_dont_bare.karda ` | 1 | ` KARD-E2206 line 3, column 1-line 3, column 21: require predicate must be scalar Boolean ` |
| KRD-31 | DON'T key a view at a token name | ` karda check krd31_dont_tn.karda ` | 1 | ` KARD-E2702 line 2, column 35-line 2, column 47: checked-view party credential must be exactly 56 hexadecimal characters (28 bytes), got 10 characters ` |
| KRD-31 | DON'T reference_inputs distinct from inputs (inputs domain check) | ` karda check krd31_inputs_ok.karda ` | 0 | ` ok: krd31_inputs_ok.karda ` |
| KRD-32 | DON'T tx[&#96;inputs; 0] (raw) | ` karda check krd32_dont_raw.karda ` | 1 | ``` karda syntax line 2, column 16-line 2, column 16: expected a `` ` ``-symbol for the key ``` |
| KRD-32 | DON'T tx[&#96;inputs; 0] (lambda) | ` karda check krd32_dont_lam.karda ` | 1 | ` KARD-E2801 line 3, column 17-line 3, column 18: expected a backtick symbol as the second depth key ` |
| KRD-33 | DO quorum guard | ` karda check krd33_do.karda ` | 0 | ` ok: krd33_do.karda ` |
| KRD-33 | DO quorum guard | ` karda compile krd33_do_c.karda ` | 0 | ` stamp=[RESIDUAL-SC] ok ` |
| KRD-33 | DO signatories view | ` karda check krd33_do_sig.karda ` | 0 | ` ok: krd33_do_sig.karda ` |
| KRD-33 | DO juxtaposition | ` karda check krd33_do_jux.karda ` | 0 | ` ok: krd33_do_jux.karda ` |
| KRD-33 | DO canonical threshold idiom (MultiSigDatumV1) | ` karda check krd33_do_canon.karda ` | 0 | ` ok: krd33_do_canon.karda ` |
| KRD-33 | DON'T bare count | ` karda check krd33_dont_bare.karda ` | 1 | `` KARD-E2821 line 3, column 5-line 3, column 10: primitive `count` is not a value: call it, as in count[...] `` |
| KRD-33 | DON'T count[signed] vector | ` karda check krd33_dont_vec.karda ` | 1 | `` KARD-E2905 line 4, column 5-line 4, column 10: `count` counts a data list (a signatory list, Constr fields, or an unchecked list field); this argument is a Boolean vector `` |
| KRD-33 | DON'T count[view] | ` karda check krd33_dont_view.karda ` | 1 | `` KARD-E2905 line 3, column 5-line 3, column 10: `count` counts a data list (a signatory list, Constr fields, or an unchecked list field); this argument is PosixTime `` |
| KRD-33 | DON'T count after binding | ` karda check krd33_dont_shadow.karda ` | 1 | `` KARD-E2905 line 5, column 5-line 5, column 10: `count` is bound to data, not a function: only lambdas, projections and types apply `` |
| KRD-33 | DO call prim first then bind | ` karda check krd33_do_first.karda ` | 0 | ` ok: krd33_do_first.karda ` |
| KRD-33 | reductions: unchecked sum | ` karda check krd33_sum.karda ` | 0 | ` ok: krd33_sum.karda ` |
| KRD-33 | reductions: unchecked sum | ` karda compile krd33_sum_c.karda ` | 0 | ` stamp=[RESIDUAL-SC] ok ` |
| KRD-33 | reductions: unchecked all | ` karda compile krd33_all_c.karda ` | 0 | ` stamp=[RESIDUAL-SC] ok ` |
| KRD-33 | reductions: bound unchecked sum | ` karda compile krd33_bound_c.karda ` | 0 | ` stamp=[RESIDUAL-SC] ok ` |
| KRD-33 | reductions: membership &/ | ` karda compile krd33_vecall_c.karda ` | 0 | ` stamp=[RESIDUAL-SC] ok ` |
| KRD-33 | reductions: membership +/ | ` karda compile krd33_vecsum_c.karda ` | 0 | ` stamp=[RESIDUAL-SC] ok ` |
| KRD-33 | count over unchecked field | ` karda compile krd33_cnt_unchecked_c.karda ` | 0 | ` stamp=[RESIDUAL-SC] ok ` |
| KRD-34 | DO | ` karda check krd34_do.karda ` | 0 | ` ok: krd34_do.karda ` |
| KRD-34 | DO | ` karda compile krd34_do_c.karda ` | 0 | ` stamp=[RESIDUAL-SC] ok ` |
| KRD-34 | DON'T byte index as time | ` karda check krd34_dont_time.karda ` | 1 | `` KARD-E2833 line 3, column 21-line 3, column 62: a byte view's index/length argument is an Integer width; argument 2 of bytes[`at(…)] is PosixTime (a byte index is a width, not a unit — PosixTime and Boolean refuse, KRD-09) `` |
| KRD-34 | DON'T order computed bytes | ` karda check krd34_dont_ord.karda ` | 1 | ` KARD-E2823 line 3, column 54-line 3, column 55: ordering comparisons hold between integer widths (PosixTime and integer); byte arrays have no locked ordering comparison — only bytewise equality is attested ` |
| KRD-34 | DON'T byte result as integer | ` karda check krd34_dont_int.karda ` | 1 | ` KARD-E2823 line 3, column 69-line 3, column 71: this comparison joins bytes with Integer; the locked surface compares like units only — Lovelace and PosixTime are units rather than widths, and byte arrays have only bytewise equality (KRD-09) ` |
| KRD-34 | DON'T unknown view | ` karda check krd34_dont_nosuch.karda ` | 1 | `` KARD-E2801 line 3, column 22-line 3, column 29: unknown byte view bytes[`nosuch…]: the byte domain spells bytes[`len(x)], bytes[`at(x;i)], bytes[`slice(x;from;to)], bytes[`concat(x;y)], and bytes[`int(x)] `` |
| KRD-34 | DON'T int-to-bytes (encode) | ` karda check krd34_dont_encode.karda ` | 1 | `` KARD-E2801 line 3, column 22-line 3, column 30: unknown byte view bytes[`fromint…]: the byte domain spells bytes[`len(x)], bytes[`at(x;i)], bytes[`slice(x;from;to)], bytes[`concat(x;y)], and bytes[`int(x)] `` |
| CBL-42 | DO (wrapped in the lane test shell; GAME-DATUM declared) | ` cabol parse cbl42_do.cabol ` | 0 | ` Successfully parsed: cbl42_do.cabol ` |
| CBL-42 | DO (wrapped in the lane test shell; GAME-DATUM declared) | ` cabol compile cbl42_do_c.cabol ` | 0 | ` CPS optimizations: 16 substitutions ` |
| CBL-43 | DO (wrapped; WS-PRICE renamed WS-A in the shell) | ` cabol parse cbl43_do.cabol ` | 0 | ` Successfully parsed: cbl43_do.cabol ` |
| CBL-43 | DO (wrapped; WS-PRICE renamed WS-A in the shell) | ` cabol compile cbl43_do_c.cabol ` | 0 | ` CPS optimizations: 6 substitutions ` |
| CBL-43 | DO map-contains-key / map-entry-count (text lists them) | ` cabol parse cbl43_do_b.cabol ` | 0 | ` Successfully parsed: cbl43_do_b.cabol ` |
| CBL-43 | DO map-contains-key / map-entry-count (text lists them) | ` cabol compile cbl43_do_b_c.cabol ` | 0 | ` CPS optimizations: 4 substitutions ` |
| CBL-43 | DON'T construct or rewrite map entries (no insert spelling) | ` cabol compile cbl43_dont_insert.cabol ` | 1 | ` CPS transformation error: Invalid CALL usage: Unknown function: map-insert ` |
| CBL-44 | DO (wrapped; record fields declared in the redeemer) | ` cabol parse cbl44_do.cabol ` | 0 | ` Successfully parsed: cbl44_do.cabol ` |
| CBL-44 | DO (wrapped; record fields declared in the redeemer) | ` cabol compile cbl44_do_c.cabol ` | 0 | ` CPS optimizations: 13 substitutions ` |
| CBL-44 | DON'T count-tx-reference-inputs USING ... | ` cabol compile cbl44_dont_using.cabol ` | 1 | ` CPS transformation error: cbl44_dont_using.cabol:29:8: count-tx-reference-inputs takes no USING params and requires a RETURNING variable ` |
| CBL-44 | count-tx-reference-inputs (no USING) is the transaction-level census | ` cabol compile cbl44_noargs.cabol ` | 0 | ` CPS optimizations: 6 substitutions ` |
| CBL-45 | DO (wrapped; WS-COUNT/WS-AMOUNT renamed WS-A/WS-B) | ` cabol parse cbl45_do.cabol ` | 0 | ` Successfully parsed: cbl45_do.cabol ` |
| CBL-45 | DO (wrapped; WS-COUNT/WS-AMOUNT renamed WS-A/WS-B) | ` cabol compile cbl45_do_c.cabol ` | 0 | ` CPS optimizations: 12 substitutions ` |
| CBL-45 | DON'T address-of-nth-output | ` cabol compile cbl45_dont_addr.cabol ` | 1 | ` CPS transformation error: Invalid CALL usage: Unknown function: address-of-nth-output ` |
| CBL-45 | DO outputs-side mirror value-of-nth-output-asset | ` cabol compile cbl45_do_out.cabol ` | 0 | ` CPS optimizations: 6 substitutions ` |
| CBL-46 | DO (fragment wrapped) | ` cabol parse cbl46_do.cabol ` | 0 | ` Successfully parsed: cbl46_do.cabol ` |
| CBL-46 | DO (fragment wrapped) | ` cabol compile cbl46_do_c.cabol ` | 0 | ` CPS optimizations: 8 substitutions ` |
| CBL-46 | DO count-tx-inputs | ` cabol compile cbl46_do_in.cabol ` | 0 | ` CPS optimizations: 6 substitutions ` |
| CBL-46 | DON'T key the total counts (USING) | ` cabol compile cbl46_dont_keyed.cabol ` | 1 | ` CPS transformation error: cbl46_dont_keyed.cabol:30:8: count-tx-outputs takes no USING params and requires a RETURNING variable ` |
| CBL-47 | DO catalogue fixture (corrected arg orders: SLICE-BYTES(start,len,bytes), INTEGER-TO-BYTES(flag,width,value)) | ` cabol parse cbl47_do.cabol ` | 0 | ` Successfully parsed: cbl47_do.cabol ` |
| CBL-47 | DO catalogue fixture (corrected arg orders: SLICE-BYTES(start,len,bytes), INTEGER-TO-BYTES(flag,width,value)) | ` cabol compile cbl47_do_c.cabol ` | 0 | ` CPS optimizations: 16 substitutions ` |
| CBL-47 | DON'T substring-search intrinsic (CONTAINS-BYTES) | ` cabol compile cbl47_dont_contains.cabol ` | 1 | ` error: [BE-CODEGEN] Builtin CONTAINS-BYTES not yet mapped ` |
| CBL-47 | all catalogue names compile (spot: CONS INDEX REPLICATE SHIFT ROTATE TEST-BIT WRITE-BIT COMPLEMENT AND OR XOR LE EQ) | ` cabol compile cbl47_names.cabol ` | 0 | ` CPS optimizations: 42 substitutions ` |
| PAS-27 | DO line 1 (wrapped in legacy shell; fields typed PaymentKeyHash) | ` pascard parse pas27_do1.pascard ` | 0 | ` name: VpProbe ` |
| PAS-27 | DO line 2 (wrapped) | ` pascard parse pas27_do2.pascard ` | 0 | ` name: VpProbe ` |
| PAS-27 | DO line 1 (wrapped in legacy shell; fields typed PaymentKeyHash) | ` pascard compile pas27_do1_c.pascard ` | 0 | ` stamp=[RESIDUAL-SC] ok ` |
| PAS-27 | DO line 2 (wrapped) | ` pascard compile pas27_do2_c.pascard ` | 0 | ` stamp=[RESIDUAL-SC] ok ` |
| PAS-27 | DON'T unquoted hex-shaped cs/tn | ` pascard parse pas27_dont_unq.pascard ` | 1 | ` pas27_dont_unq.pascard:10:56: error: [PASC-P5-E005] undeclared hexadecimal token name identifier "737562736372697074696f6e" must be a quoted hex literal or a declared constant (unquoted hex must not become a UTF-8 teaching atom) ` |
| PAS-27 | arity (text: malformed shapes) | ` pascard parse pas27_arity.pascard ` | 1 | ` pas27_arity.pascard:10:69: error: [PASC-P5-E010] expected ',' ` |
| PAS-27 | AtLeast with negative literal (non-negative bound law) | ` pascard parse pas27_atleast_neg.pascard ` | 1 | ` pas27_atleast_neg.pascard:10:71: error: [PASC-P5-E009] mint bound must be non-negative ` |
| PAS-28 | DON'T outputs[index] | ` pascard check pas28_dont_idx.pascard ` | 1 | ` pas28_dont_idx.pascard:19:29: error: [PASC-EP-E002] expected ')' to close 'require' ` |
| PAS-28 | DON'T positional input probe (Inputs.At) | ` pascard check pas28_dont_at.pascard ` | 1 | ` pas28_dont_at.pascard:19:11: error: [PASC-EP-E008] unknown predicate 'InputAt': the locked surface knows SignedBy and StartsAtOrAfter ` |
| PAS-28 | DO flat predicates AuthoritySpent+MintsExactlyOne (legacy Context.Tx route; wrapped as a pair) | ` pascard parse pas28_do_mint1.pascard ` | 0 | ` name: VpProbe ` |
| PAS-28 | DO flat predicate ValuePaidToAtLeast (legacy route; wrapped with SignedBy+StartsAtOrAfter) | ` pascard parse pas28_do_vpaid.pascard ` | 0 | ` name: VpProbe ` |
| PAS-28 | DO flat predicate AuthoritySpent (legacy route; wrapped) | ` pascard compile pas28_do_auth.pascard ` | 0 | ` stamp=[RESIDUAL-SC] ok ` |
| PAS-28 | DON'T positional (legacy route) outputs[0] | ` pascard compile pas28_dont_legacy_idx.pascard ` | 1 | ` pas28_dont_legacy_idx.pascard:10:30: error: [PASC-P5-E010] unexpected character '[' ` |
| PAS-29 | DO (record the gap as a comment) | ` pascard check pas29_do.pascard ` | 0 | ` ok: pas29_do.pascard ` |
| PAS-29 | DON'T Length(...) | ` pascard check pas29_dont.pascard ` | 1 | ` pas29_dont.pascard:19:11: error: [PASC-EP-E008] expected a value operand here ` |
| ABA-37 | DO (wrapped: canonical test shell, RefTokenName field) | ` adabasic check aba37_do.abas ` | 0 | ` ok: aba37_do.abas ` |
| ABA-37 | DO (wrapped) | ` adabasic compile aba37_do_c.abas ` | 0 | ` uplc_text length: 41653 mode=residual stamp=[RESIDUAL-SC] ok ` |
| ABA-37 | DON'T negative literal at AT_LEAST bound (E2261) | ` adabasic check aba37_dont_neg.abas ` | 1 | ` aba37_dont_neg.abas:13:53: error: [ABAS-E2261] aba37_dont_neg.abas:13:53: [ABAS-E2261] MINTS_ASSET_AT_LEAST bound must be a non-negative integer; negative bounds are trivially true and rejected ` |
| ABA-37 | DON'T fold into IF (check) | ` adabasic check aba37_dont_if.abas ` | 0 | ` ok: aba37_dont_if.abas ` |
| ABA-37 | DON'T fold into IF (compile) | ` adabasic compile aba37_dont_if_c.abas ` | 1 | ` <context>:1:0: error: [ABAS-LOWER] [ABAS-CTX-CORE] CONTEXT arm bodies must contain only REQUIRE legs before ACCEPT ` |
| ABA-37 | wrong arity E2404 (text claim) | ` adabasic check aba37_arity.abas ` | 1 | ` aba37_arity.abas:13:13: error: [ABAS-E2404] aba37_arity.abas:13:13: [ABAS-E2404] MINTS_ASSET_EXACTLY expects exactly 3 arguments (policy, name, quantity), got 2 ` |
| ABA-37 | explicit-purpose form + intrinsic (fixture shell) | ` adabasic check aba37_fix_form.abas ` | 1 | ` aba37_fix_form.abas:12:33: error: [ABAS-E2255] aba37_fix_form.abas:12:33: [ABAS-E2255] MINTS_ASSET_EXACTLY argument must be a ByteString datum field (policy and token names carry no literal spelling on this surface) ` |
| ABA-38 | DO (fixture; sanctioned projections) | ` adabasic check aba38_do.abas ` | 0 | ` ok: aba38_do.abas ` |
| ABA-38 | DON'T output[N] | ` adabasic check aba38_dont_output.abas ` | 1 | ` aba38_dont_output.abas:12:19: error: [ABAS-E-UNSUPPORTED-CHAR] aba38_dont_output.abas:12:19: [ABAS-E-UNSUPPORTED-CHAR] unsupported character '[' ` |
| ABA-38 | DON'T subscript a context collection | ` adabasic check aba38_dont_sub.abas ` | 1 | ` aba38_dont_sub.abas:12:24: error: [ABAS-E-UNSUPPORTED-CHAR] aba38_dont_sub.abas:12:24: [ABAS-E-UNSUPPORTED-CHAR] unsupported character '[' ` |
| ABA-39 | DO (record gap as comment) | ` adabasic check aba39_do.abas ` | 0 | ` ok: aba39_do.abas ` |
| ABA-39 | DON'T LENGTH(...) | ` adabasic check aba39_dont.abas ` | 1 | ` aba39_dont.abas:12:13: error: [ABAS-E2226] aba39_dont.abas:12:13: [ABAS-E2226] unknown function "LENGTH" ` |
| CLG-29 | DO (goal use in claim) | ` cardalog check clg29_do_goal.clog ` | 1 | `` cardalog check: CLOG-E3008: clg29_do_goal.clog:17:5-17:91: unknown relation `mint_policy_asset_count/2`: not an imported `cardano_plutus_v3` relation, not declared with `:- predicate/1`, not a declared deployment fact (`:- param/1`), and not defined by a clause in this module `` |
| CLG-29 | DO (goal use in claim) | ` cardalog compile clg29_do_goal_c.clog ` | 1 | `` cardalog compile: CLOG-E3008: clg29_do_goal_c.clog:17:5-17:91: unknown relation `mint_policy_asset_count/2`: not an imported `cardano_plutus_v3` relation, not declared with `:- predicate/1`, not a declared deployment fact (`:- param/1`), and not defined by a clause in this module `` |
| CLG-29 | DO verbatim block (pred decl + one_name) | ` cardalog check clg29_do_verbatim.clog ` | 1 | `` cardalog check: CLOG-LC2-E-PARSE: clg29_do_verbatim.clog:8:6-8:6: expected `.` for a fact or `:-` for a rule `` |
| CLG-29 | DON'T unbound In key | ` cardalog check clg29_dont_unbound.clog ` | 1 | `` cardalog check: CLOG-E3008: clg29_dont_unbound.clog:17:5-17:39: unknown relation `mint_policy_asset_count/2`: not an imported `cardano_plutus_v3` relation, not declared with `:- predicate/1`, not a declared deployment fact (`:- param/1`), and not defined by a clause in this module `` |
| CLG-30 | DON'T positional relation transaction_input_at/3 | ` cardalog check clg30_dont.clog ` | 1 | `` cardalog check: CLOG-E3008: clg30_dont.clog:17:5-17:40: unknown relation `transaction_input_at/3`: not an imported `cardano_plutus_v3` relation, not declared with `:- predicate/1`, not a declared deployment fact (`:- param/1`), and not defined by a clause in this module `` |
| CLG-31 | DO gap comment | ` cardalog check clg31_do.clog ` | 0 | ` {"schema":"cardalog.locked.manifest.v1","route":"locked-surface","input_file":"clg31_do.clog","source_bytes":586,"source_fingerprint":"3236c69e0ee29ed03969ca1763c4d837","library_fingerprint":"bfae5e8c11146117d52d1c83b1bf4f72","language_id":"cardalog","module":{"name":"family_vesting_claim","exports":["claim/1"]},"imports":["cardano_plutus_v3","vesting_datum_v1"],"plutus":"v3","entry":"claim/1","traversal_bounds":[{"relation":"tx_signer/2","bound":"signatories_of(1)"}],"declared_relations":[],"declared_params":[],"aggregates":[],"clauses":1,"entry_clauses":1,"lowering":"general lowering (EP-F1 M2): check accepts; compile lowers the module"} ` |
| CLG-31 | DON'T bytes_length/2 | ` cardalog check clg31_dont.clog ` | 1 | `` cardalog check: CLOG-E3008: clg31_dont.clog:17:5-17:34: unknown relation `bytes_length/2`: not an imported `cardano_plutus_v3` relation, not declared with `:- predicate/1`, not a declared deployment fact (`:- param/1`), and not defined by a clause in this module `` |
| CLG-29 | DO (residual wrapper: purpose(minting), go) | ` cardalog compile clg29_res_do.clog ` | 1 | ` cardalog compile: CLOG-E2783: clg29_res_do.clog:3:1-3:17: purpose unstated: extra unexplained Horn accompanies the purpose fact ` |
| CLG-29 | DO verbatim shape + one_name (wrapped with tx_signatory) | ` cardalog check clg29_chk_do.clog ` | 1 | ` cardalog check: CLOG-LC2-E-SHAPE: clg29_chk_do.clog:4:1-4:100: bounded-auth authorization rule must contain exactly one negated deny goal ` |
| CLG-29 | DON'T unbound In key (residual wrapper) | ` cardalog compile clg29_res_dont.clog ` | 1 | ` cardalog compile: CLOG-E2783: clg29_res_dont.clog:3:1-3:17: purpose unstated: extra unexplained Horn accompanies the purpose fact ` |
| CLG-29 | DON'T unbound In key (checked) | ` cardalog check clg29_chk_dont.clog ` | 1 | ` cardalog check: CLOG-LC2-E-SHAPE: clg29_chk_dont.clog:4:1-4:48: bounded-auth authorization rule must contain exactly one negated deny goal ` |
| CLG-29 | defining it in source (reserved) | ` cardalog check clg29_defined.clog ` | 1 | ` cardalog check: CLOG-LC2-E-SHAPE: clg29_defined.clog:1:1-1:1: bounded-auth requires exactly one authorization rule and no recursion or extra rules ` |

## the ten reported exceptions with ruling

All ten implementer mismatches reproduce. Nine are CardaLog public-route refusals; they are not nine independent compiler-contract defects. `cardalog.md:28–30` defines `accepted-pending-route` to include artifacts refused by the current route, and CLG-26 at lines 1293–1303 explicitly identifies `Cardano_relations.analyze_source` and reference execution, without a public CLI lowering route. CLG-29 invokes that family/status. In that context the status is accurate and sufficient to explain CLI rejection; it does not promise bin2 acceptance. The separate library defects F1–F3 remain blocking.

| Reported exception | Own exact command in $P/main | Exit / diagnostic | Ruling |
|---|---|---|---|
| ABA-37 DON'T fold into IF, checker | `"$BIN/adabasic" check aba37_dont_if.abas` | 0, `ok: aba37_dont_if.abas` | Entry is true as a placement rule; it never says check refuses. Same source compile exits 1 with `<context>:1:0: error: [ABAS-LOWER] [ABAS-CTX-CORE] CONTEXT arm bodies must contain only REQUIRE legs before ACCEPT`. Non-blocking checker/lowerer distinction; no sentence correction required. |
| CLG-29 goal DO / check | `"$BIN/cardalog" check clg29_do_goal.clog` | 1, CLOG-E3008 unknown mint_policy_asset_count/2 at 17:5–17:91 | Pending public route; not itself a false library promise. Literal output is separately invalid at the actual library seam (F3). |
| Same DO / compile | `"$BIN/cardalog" compile clg29_do_goal_c.clog -o clg29_do_goal_c.clog.uplc` | 1, CLOG-E3008 at 17:5–17:91 | Same. |
| Verbatim pred + one_name DO / check | `"$BIN/cardalog" check clg29_do_verbatim.clog` | 1, CLOG-LC2-E-PARSE at 8:6: ``expected `.` for a fact or `:-` for a rule`` (exact diagnostic in rerun table) | Typed declarations in locked-module wrapper are outside its library seam; public refusal is consistent with pending route. Own library execution exposes F3. |
| Unbound key / locked check | `"$BIN/cardalog" check clg29_dont_unbound.clog` | 1, CLOG-E3008 at 17:5–17:39 | Stops before mode scheduling. Library probe confirms CLOG-E2301 for unbound input; DON'T law true. |
| Residual DO / compile | `"$BIN/cardalog" compile clg29_res_do.clog -o clg29_res_do.clog.uplc` | 1, CLOG-E2783 at 3:1–3:17: `purpose unstated: extra unexplained Horn accompanies the purpose fact` | Residual wrapper boundary; pending route is accurate. DO literal output still needs F3. |
| Checked bounded-auth DO / check | `"$BIN/cardalog" check clg29_chk_do.clog` | 1, CLOG-LC2-E-SHAPE at 4:1–4:100: `bounded-auth authorization rule must contain exactly one negated deny goal` | Shape fails before registry. Does not contradict pending route; F3 tests actual library DO. |
| Residual unbound key / compile | `"$BIN/cardalog" compile clg29_res_dont.clog -o clg29_res_dont.clog.uplc` | 1, same CLOG-E2783 at 3:1–3:17 | Does not reach library scheduler. Library confirms unbound-input law. |
| Checked bounded-auth unbound key / check | `"$BIN/cardalog" check clg29_chk_dont.clog` | 1, same LC2-E-SHAPE at 4:1–4:48 | Does not reach library scheduler. Library confirms unbound-input law. |
| Reserved source definition / check | `"$BIN/cardalog" check clg29_defined.clog` | 1, LC2-E-SHAPE at 1:1–1:1: `bounded-auth requires exactly one authorization rule and no recursion or extra rules` | This refusal cannot establish a reserved-definition code. Authentic library probe proves CLOG-E2508, contrary to entry (F2). |

Fresh CardaLog library evidence used the existing `/Users/angerman/Projects/zw3rk/cabol/_build/install/default/lib/cabol/cardalog/cabol_cardalog.cma` via the OCaml interpreter; nothing was built. Authentication read original CMT compiled-source digests and compared them with this worktree's source, rather than assuming an adjacent artifact was current. All ten relevant modules match: cardano_relations, checked, syntax, planner, planner_schedule, fact_catalog, reference_executor, reference_runtime, reference_types, reference_aggregate. In particular:

```text
cardano_relations source=a8773b29d7b951b1b50f32d6ea5cf354 compiled=a8773b29d7b951b1b50f32d6ea5cf354 equal=true
```

`cardano_relations.ml` SHA256 is `90863309b905a60eae7348a098d1bc54e491bfdf8084b8d23f6569f5e3720cb7`. Digest script/output: `cardalog/cmt_source_probe.ml` and `.stdout`; snapshot/source comparisons: `cardalog/library-artifact-source.json`.

Exact interpreter commands (each exit 0):

```sh
ocaml -I /nix/store/gccaaagqw6kxns6jphxmp3arngl6vbcr-ocaml5.3.0-findlib-1.9.8/lib/ocaml/5.3.0/site-lib "$P/cardalog/cmt_source_probe.ml"
OCAMLPATH=/Users/angerman/Projects/zw3rk/cabol/_build/install/default/lib:$OCAMLPATH CAML_LD_LIBRARY_PATH=/Users/angerman/Projects/zw3rk/cabol/_build/install/default/lib/stublibs:$CAML_LD_LIBRARY_PATH ocaml -I /nix/store/gccaaagqw6kxns6jphxmp3arngl6vbcr-ocaml5.3.0-findlib-1.9.8/lib/ocaml/5.3.0/site-lib "$P/cardalog/library_probe.ml"
```

The authentic library checker and reference executor, with the ordinary tx_signatory declaration and expanded 56-hex placeholders, produced:

```text
two-case-equivalent-names: CHECK OK
census rows=(integer(2))
two-identical-rows: CHECK OK
census rows=(integer(2))
do-absent: CHECK OK
mint_policy_asset_count rows=
census rows=
dont-unbound: CLOG-E2301: dont-unbound:4:36-4:43: rule `leak` has no mode-safe schedule: goal `mint_policy_asset_count` is blocked (unbound input; variables: Unbound)
dont-source-definition: CLOG-E2508: dont-source-definition:3:1-3:24: source Fact cannot define reserved relation `mint_policy_asset_count`
do-verbatim-count-one: CLOG-E2301: do-verbatim-count-one:4:97-4:98: rule `one_name` has no mode-safe schedule: goal `mint_policy_asset_count` is blocked (output is not a fresh variable; variables: none)
correct-count-both-comparisons: CHECK OK
one_name rows=()
```

Rows omitted from that excerpt are retained exactly in `cardalog/library-probe.stdout` and `library-probe-output.json`. Two case-equivalent rows used token spellings `BEEF` / `beef`; two identical rows used exactly the same policy, token and quantity. Both represent one distinct decoded token name, yet count 2. A three-row fixture with two equivalent beef names and one cafe name counts 3. The corrected DO accepts one fixture row; additional interpreter probes in `library_probe_additional.ml`/`library-additional.json` give `CHECK OK` but `one_name rows=` for two rows and for an absent fixture. Neither `N = 1` nor `N == 1` parses (CLOG-E2100, invalid character '='), hence F3 uses the supported paired comparisons.

## the rewrite checks

All six requested rewrite checks pass. The independent audit does not import or call the submitted rewrite logic to derive expected replacements. `git blame --line-porcelain 73214fc97 -- FILE` gives each original note line's author commit and subject; the ledger's own lane tags determine ledger part ownership.

Unit tests:

```sh
TMPDIR="$P/rewrite" PYTHONDONTWRITEBYTECODE=1 python3 -W ignore::ResourceWarning scripts/test/family/test_register_draft_rewrite.py -v
```

Exit 0; final exact output:

```text
Ran 8 tests in 0.008s

OK
```

Independent audit:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 "$P/rewrite/audit_rewrite.py"
```

Exit 0, exact output:

```text
note_files_scanned: 308
changed_note_files: 86
unit_id_rewrites: 113
unit_rewrites_by_lane: {"R4BS": 61, "R4RI": 52}
unit_remaining_r4mv: 19
ledger_rows: 770
ledger_changed_rows: 14
ledger_id_rewrites: 16
ledger_rewrites_by_lane: {"R4BS": 9, "R4RI": 7}
ledger_remaining_r4mv: 1
provenance_sections: 43
provenance_historical_draft_mentions: 77
diff_files: 95
errors: []
```

| Scope / owner | Replacement | Count | Independent attribution |
|---|---|---:|---|
| Unit / R4BS | KRD-30 → KRD-34 | 61 | Parent blame subjects residual-closure(R4BS). |
| Unit / R4RI | CBL-42 → CBL-44 | 26 | Parent blame subject residual-closure(R4RI). |
| Unit / R4RI | KRD-30 → KRD-31 | 26 | Same. |
| Ledger / R4BS | KRD-30 → KRD-34 | 9 | R4BS tag on each affected note part. |
| Ledger / R4RI | KRD-30 → KRD-31 | 7 | R4RI tag on each affected note part. |

Parent blame commits for rewritten unit citations are `f2de06aa009b267a201baa42bbb2bad13296d028` (23), `58bd09612eeecf760fab41f1cee8725665f316a5` (23), `b6e5f3484940c936f06e712da835a6cb80cb283d` (14), `8b0aea8e304b714259373945ea2462ac228a47ac` (1), all R4BS, and `57d40682ac22dc7c5e5d95c36dc30057f7f64f9b` (52), R4RI. Every surviving ordinary unit citation belongs to R4MV commit `9f1986c60020d4d3225a93fee799eadcfa61b9e5` (19). The one surviving ordinary ledger citation is on `coverage.jsonl:49` in its R4MV-tagged part. Every location, ID, parent commit and subject is recorded in `rewrite/audit_results.json`.

A literal search also finds 77 intentionally historical draft-ID mentions in the new provenance sections, authored by the rewrite application rather than R4MV. These document old → final pairs and are not lingering operational citations. Therefore the literal claim “every remaining draft-number string is R4MV” is false if provenance is included; the intended ownership check on ordinary citations passes completely. The distinction is necessary to report the required provenance truthfully.

All 43 touched units have exactly one `## R4 register numbering provenance` section in VERIFICATION.md, with correct date, lane and actual ordered unique substitution pairs. Removing those exact appended sections makes every remaining note line equal its parent line after only the blame-derived ID substitutions. No other note text or bytes changed.

All 770 ledger rows retain order and identity. Fourteen rows changed. Masking only the exact JSON string value of `note` makes each parent/HEAD changed line byte-identical; every non-note parsed field also matches. The unchanged rows are byte-identical, and changed note strings equal only the independently expected ID substitutions. This checks raw JSON bytes and key order, not merely reserialized JSON equality.

Idempotence:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 "$P/rewrite/check_idempotence.py"
```

It copies all 308 HEAD note files plus the ledger into `rewrite/head-copy`, uses read-only original Git metadata for blame, and runs the actual CLI twice:

```sh
python3 scripts/test/family/register_draft_rewrite.py --root "$P/rewrite/head-copy" --apply --yes
```

Both runs exit 0 and report exactly:

```text
summary: 20 occurrences, 0 to write, 0 undecidable, 0 ledger rows
sha256-changed-files: []
```

Every one of the 309 copied files remains byte-identical. Aggregate snapshot SHA256: `319b37e29b50565252898ac4379073066947044edfc04110b21f5491759fa35f`.

The commit diff has exactly the 95 authorized implementation files. No lane report, dispositions file, prior dossier or artifact was changed. Each parent register is an exact byte prefix of its new register, proving all earlier-wave entries are untouched. No rewrite-tool change is required.

## findings with severity and exact required changes

### F1 — blocking: CLG-29 promises deduplication that the library does not perform

Location: `cardalog.md:1560–1570`. The per-policy builder at `src/cardalog/cardano_relations.ml:2640–2664` counts filtered keys directly; it never applies the distinct function used by the whole-mint count at lines 2615–2624. The fresh library execution above proves count 2 for one distinct decoded token name. `test/cardalog/test_minting_boundary.ml:739–754` itself expects count 2 for case-equivalent beef rows; it does not establish distinctness.

Replace the current first sentence:

> The CLG-26 minting family gains the per-policy census at the checked level: `pred mint_policy_asset_count(currency_symbol::in, integer::out) is semidet.` — for a GROUND policy key, the number of distinct token names the transaction's mint map carries under it (a burn entry counts; a policy absent from the mint map has NO row — the clause fails closed, never a default 0 row; an absent mint fixture materializes zero rows).

with exactly:

> The CLG-26 minting family gains the per-policy census at the checked level: `pred mint_policy_asset_count(currency_symbol::in, integer::out) is semidet.` — for a GROUND policy key, the number of mint-fixture rows under that decoded policy key (a burn entry counts; a policy absent from the mint fixture has NO row — the clause fails closed, never a default 0 row; an absent mint fixture materializes zero rows).

Replace the current next sentence:

> The In-keyed policy column follows the `tx_mint_asset` law (CLG-26: call only with a bound key — `CLOG-E2301` otherwise); the count is computed from the shared mint fixture (the same rows `tx_mint/3` enumerates), deduplicated on the canonicalized decoded atoms — a repeated hex spelling is one asset, never an inflated count.

with exactly (also makes F3's operand law explicit):

> The In-keyed policy column follows the `tx_mint_asset` law (CLG-26: call only with a bound key and a fresh output variable — `CLOG-E2301` otherwise); the count is computed from the shared mint fixture (the same rows `tx_mint/3` enumerates), counting every row under the queried decoded policy key — repeated decoded token names are not deduplicated and increase the count.

These are truthful corrections to the register for the current implementation, not authorization to change the compiler or historical lane report. Record them in provenance as specified in F6.

### F2 — blocking: CLG-29 names the wrong reserved-definition diagnostic

Location: `cardalog.md:1570–1571`. The fresh library probe produces CLOG-E2508; source enforcement is `cardano_relations.ml:951–960,1002–1007,3268–3272`. E2980…E2984 concern declaration signatures; E2985 concerns a duplicate checked declaration registry, not source definition.

Current text:

```text
Reserved definition (defining it in source is `CLOG-E2980..E2984`/`-E2985`);
```

Required text:

```text
Reserved definition (defining it in source is `CLOG-E2508`);
```

Keep the existing accurate accepted-pending-route status sentence. Record the correction in provenance (F6).

### F3 — blocking: CLG-29's DO example fails its own checked library seam

Location: `cardalog.md:1578`. A literal in the Out column is not fresh; the actual library checker rejects it with CLOG-E2301. Current exact line:

```prolog
one_name :- mint_policy_asset_count("3c3c…(56 hex)", 1).
```

Required exact line:

```prolog
one_name :- mint_policy_asset_count("3c3c…(56 hex)", N), N >= 1, N <= 1.
```

The corrected line checks and returns one solution for one fixture row, no solution for two rows or an absent fixture, through the actual library checker/reference executor. The existing declarations remain. Record the fresh-output correction in provenance (F6).

### F4 — blocking: KRD-34's example permits the empty body its caption excludes

Location: `karda.md:1466–1475`. Own emitted-validator evaluation on AuctionDatum with asset_policy beginning #01020304 and asset_name exactly #01020304 returns exit 0 and `(program 1.1.0 (con unit ()))`. Four bytes contain only the label, no body. Five-byte #0102030405 also accepts; a three-byte name rejects. Exact commands and complete context terms are in `main/value-results.json`.

The caption currently says:

> DO (the CIP-68 token-name census leg, end-to-end on declared bytes: the 4-byte CIP-68 label must match the policy's own label field and the body must be non-empty):

Keep that stated policy and correct the exact guard line instead. Current:

```q
  require["named"; bytes[`len(datum`asset_name)] >= 4];
```

Required:

```q
  require["named"; bytes[`len(datum`asset_name)] > 4];
```

This fix was tested only in scratch: `krd34_nonempty.karda` check exits 0 (`ok: krd34_nonempty.karda`), compile exits 0 (`stamp=[RESIDUAL-SC] ok`); the fresh emitted artifact rejects the four-byte empty-body datum (`krd34_nonempty.karda.uplc:120:491: Evaluation error: Encountered error term`) and accepts the five-byte datum (unit). Three-byte input still rejects. Exact command/output: `main/krd34-fix-validation.json`. No worktree example was changed. Name this application-time example correction in provenance (F6).

### F5 — medium: editorial differences exceed the stated verbatim allowance until recorded

The title/layout changes at `cardalog.md:1558,1588`, `cabol.md:1783`, `karda.md:1335`, `adabasic.md:1443`, `pascard.md:1448`, `cardalog.md:1603` are harmless in meaning but not number substitutions or removal of report-local pointers. The added full dispositions paths at `adabasic.md:1445`, `pascard.md:1457`, `cardalog.md:1610` point to the correct existing R4BS file, but they are additions, not pointer removals. None is named as an application-time correction today. This is a fidelity/provenance defect, not a compiler defect.

Retain these sensible register-format edits and the correct pointer expansions, but add the exact sentences below to the corresponding provenance lines. Currently each indicated sentence is absent; the required state is its presence after the existing provenance sentence. This names every difference rather than changing history or requiring unnecessary presentation churn:

| Provenance line | Exact sentence to append |
|---|---|
| `cardalog.md:1556` (CLG-29) | `Application-time presentation correction: the proposal's bold title is rendered as a register heading, with a blank line before the body.` |
| `cabol.md:1781` (CBL-44) | `Application-time presentation correction: the proposal's two heading lines are joined into one bold register title.` |
| `karda.md:1333` (KRD-31) | `Application-time presentation correction: the proposal's two heading lines are joined into one bold register title.` |
| `cardalog.md:1586` (CLG-30) | `Application-time presentation correction: the proposal's bold title is rendered as a register heading and DO is placed in its own paragraph.` |
| `adabasic.md:1441` (ABA-39) | `Application-time editorial corrections: the proposal title is rendered as a bold register title without the report's language label, and the report-local R4BS census-record pointer is expanded to lode/language-family/residual-closure-2026-10-05/lanes/R4BS-dispositions.json.` |
| `pascard.md:1446` (PAS-29) | `Application-time editorial corrections: the proposal title is rendered as a bold register title without the report's language label, and the report-local R4BS census-record pointer is expanded to lode/language-family/residual-closure-2026-10-05/lanes/R4BS-dispositions.json with sentence rewrapping.` |
| `cardalog.md:1601` (CLG-31) | `Application-time editorial corrections: the report's language label is removed from the proposal title, and the report-local R4BS census-record pointer is expanded to lode/language-family/residual-closure-2026-10-05/lanes/R4BS-dispositions.json with sentence rewrapping.` |

CBL-43's `(as drafted)` removal is acceptable final-ID application and requires no extra correction sentence. The KRD-33 report-internal `see Fix round 2` removal is allowed and already named.

### F6 — medium: name the new corrections and refresh line targets in the same fix round

After F1–F3, append exactly this new sentence to CLG-29's existing provenance line (alongside F5's presentation sentence):

> Application-time semantic corrections: the checked/reference implementation counts mint-fixture rows without token-name deduplication, source definitions refuse CLOG-E2508, and the DO example binds a fresh output variable before comparing the count.

After F4, append exactly this new sentence to KRD-34's existing provenance line:

> Application-time example correction: the named guard uses > 4 rather than >= 4 so that a four-byte label with an empty body rejects, as the caption requires.

These sentences are currently absent; no original lane/date/reviewer/merged/draft/final provenance should be removed. Refresh only the 20 `Register file and line` cells of `R4-CENSUS-REGISTER-NUMBERS.md` if their target lines move. Do not alter historical reports, dispositions, prior dossiers, artifacts, previous-wave entries or the passing rewrite result. A focused rerun of the corrected CardaLog library examples and Karda boundary discriminator, plus entry diff/provenance/table checks, is sufficient to close this fix round; no build or unrelated full gate is requested.

## what you did not check

No dune/lake/build or full campaign suite was run. No existing OUnit binary was rebuilt or represented as freshly executed. Most examples establish parse/check/compile behaviour; value-level probes were added for the changed Karda reduction descriptions, the KRD-34 body boundary, and CardaLog's claimed checked/reference census. This review does not claim all 20 entries' complete runtime matrices or on-chain production qualification. CardaLog's pending public census lowering route was not invented or treated as shipped capability.

Historical accepted corpus artifacts were not requalified. `git show -s --format='%h %ad %s' --date=short cd0eadb06` returned `cd0eadb06 2026-06-15 Align bytes function aliases`, confirming the catalogue's cited commit/date; this review did not replay that historical commit. Provenance fields were checked against the user's required identities/mapping and the stored application, not by rerunning historical GLM reviews. No cost/performance claim is made from evaluator counters. No push, publication, deployment, commit or worktree fix was performed. Scratch evidence is local, with decisive commands and output preserved in this dossier.
