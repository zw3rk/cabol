## Progress

Status: IN PROGRESS

Steps done: brief read; base builds; baseline recorded; M1 tests+impl done,
test_ep_purpose 17/17 green, affected libs build clean.
Step in work: M1 lane test commands (@@test/runtest running).
Next: M1 report + corpus re-record; M2 tests (written) + impl (R1/R2
preamble, gates, in-arm flag); M3; M4; M5.

## Baseline (spec: parse/compile locked fixture + 154 corpus)

Full list: test/baseline_ep_cabol.txt (exit + first error code per file).
Parse: 155/155 pass (locked + 154 corpus). Compile: 7 pass (CU-033, CU-052,
CU-095, CU-115, CU-162, CU-166, CU-167), 148 fail: 129 TARGET007 (incl locked
fixture 36:19 BYTE-STRING), 18 no-code (CPS/transform errors, incl CU-201
wrong-purpose gate), 1 BE-CODEGEN. `make compile-examples`: 0 pass / 252 fail.

## M1 — Named purpose on the locked text

Done. Fixture copy + CU-201 copy in test/fixtures/ep_purpose/; 17/17
test_ep_purpose M1 tests green (CLI steps + 6-purpose matrix +
malformed + ref.cabol verdict parity).

- Type: `program_purpose = No_context | Any_purpose | Named of
  script_purpose` (ast.mli/ml); 6-way matches stay valid.
  `data_description` gains `tag : (tag_clause * loc) option` and
  `optional_item`; `procedure_division` gains `procedure_using`.
- Defaults removed: parser (None -> No_context), empty_context
  (No_context), ast_pp (prints paragraph iff not No_context).
- Tag kept+checked at validation: PURP001 (context, no paragraph),
  PURP002 (number on script-info tag, names the word), PURP003
  (paragraph/tag mismatch, at the tag), PURP004 (USING not the 01
  record), PURP005 (purpose word off the script-info group).
  `cabol parse` still accepts the locked fixture.
- USING name captured; BYTE-STRING maps to Data (Cardano leaf;
  TARGET007 untouched for OCTET-VECTOR, everywhere incl LINKAGE).
- Blueprint: new `purpose` field (single value, or oneOf six for
  R1/R2 with title suffix `any`). Provisional spellings in
  src/common/purpose.ml.
- Transform: Named identical to before; No_context+context keeps
  the legacy spending preamble for direct (validation-bypassing)
  callers only — CLI rejects via PURP001; Any_purpose fails closed
  until M2. Blaster: `named_contract_purpose`, non-Named reports
  "models named script purposes only".
- Changed assertions: test_qr_route_landing BYTE-STRING carrier
  (-> Data); paragraphs added to CLI-path fixtures
  (test_batch_cli x3, test_ox_d03 x2). Pre-existing red (not mine,
  proven byte-identical at base): blaster_theorem_keywords lean pin.
- Corpus after M1: parse 155/155; compile 0/155, all PURP001 (the 7
  previously passing fail WO-mandated until M3; listed per file in
  /tmp/baseline_m1.txt vs test/baseline_ep_cabol.txt).
- Incidental fix: qr_source_levels moved to Syntax_helper, cleared
  per parse (structural-hashtable leak across parses misfired
  PARSE-041; my suite exposed it).
- Exact new fixture text for the controller: copy at
  test/fixtures/ep_purpose/fc01_spending.cabol; diff vs the locked
  fixture is exactly: insert `       SCRIPT-PURPOSE. SPENDING.`
  after line 2, and line 34 `TAG 1` -> `TAG SPENDING` (plus a
  trailing newline the locked file lacks).

## M1 gates

runtest: green except 8 M2-designed fails + blaster lean pin
(pre-existing, byte-identical output at base). unit/integration:
pass. lsp: parity fixed; 1 pre-existing (midnight evidence
blockedRowCount, same fail at base; src/midnight not mine).
golden-uplc: amm_demo + always_accept stale at base (preamble +
quotientInteger predate goldens). golden-sourcemaps: 22 sources
PURP001 (M3 migrates), 42 differs pre-existing (preamble
evolution). pluc: 682/686, 4 pre-existing (checked-in .uplc +
pluc output format, untouched by me).

## M2 — R1/R2

Done, 25/25 (R1 matrix incl non-Constr arg; R2 time-lock matrix;
CU-161 TransferAct accepts only rewarding).

- R1: no preamble (body only); R2: ctx+tx checks, redeemer bind,
  script-info raw + Constr roundtrip (rejects malformed info).
- Gates: find_txinfo_var, CURRENT-* (R1 always; ANY only outside
  MATCHING arms on the script-info item via ctx flag), identifier
  fallback + qualified/linkage resolution — all located, "(R1"/ANY.
- Required fixes: script-info group is now an exploded root (bare
  item/child reads previously BE-CODEGEN under every purpose);
  MOVE from a group/USAGE-DATA leaf binds raw into DATA dests,
  unwraps by dest PIC into scalars, refuses group-to-scalar.
- Corpus: parse 155/155; compile 0/155 all PURP001 (same as M1;
  M3 migrates).

## M3 — Migration

TBD.

## M4 — LINKAGE schema

TBD.

## M5 — COPY

TBD.

## Diagnostics

TBD (one new code range).

## Open problems

None yet.
