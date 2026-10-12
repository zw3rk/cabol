## Progress

Status: IN PROGRESS

Steps done: M1, M2, M3; M4 code verified (purpose suite
32/32; runtest: only 2 known reds — M4 deps gap now fixed,
blaster pin pre-existing; ./src green).
Step in work: M4 pluc before/after. Worktree WILL BE at
detached c57bcc421 (M3 tip) for the before-compile; recovery
is `git checkout family/ep-cabol` then rebuild.
Next: before-compile; back to tip; pluc numbers + M4
report; delete scratch; goldens; M5 COPY; final report.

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

Done. 206 files + embedded programs; suite 29/29.

- Corpus (154): paragraph from the script-info tag — 127
  spending, 21 minting, 2 rewarding, 1 certifying, 1 voting,
  1 proposing; CU-161 (untagged) gets ANY. Paragraph sits
  before ENVIRONMENT DIVISION (grammar orders it last); the
  script-info TAG number becomes the purpose word, every
  other TAG untouched. Commits: one per directory.
- Rest (52): 22 test/contracts, 22 test/golden/sourcemaps
  copies, 6 test/family/cabol probes, 2
  test/fixtures/source_origin — all untagged contexts, so
  SPENDING (the legacy default; direct-helper codegen
  unchanged). blockchain_types_test already had its
  paragraph. Locked fixture untouched (forbidden).
- Corpus now: parse 154/154, PURP 0, compile 134/154
  (was 7 at base; 11 fail with program-side errors, 8 with
  BE-CPS-WF, CU-229 timed out under load but compiles
  standalone). contracts: 333/356 -> 354/356 exit-0, PURP 0
  (2 need -I for COPY, proven clean with it).
- Embedded: 6 script-info TAGs -> TAG SPENDING (the 7th is
  the PURP002 negative and stays numeric); ledger-reading
  embeds get SPENDING; TestCPS (reads nothing) loses its
  incidental LINKAGE and becomes R1; CO-OMIT pins 27->28.
  Left as-is: all Midnight embeds (WO), parser negatives
  (pinned malformed positions), LSP fragments (parse-only),
  property renderer/model fixtures (never compiled).
- Two compiler fixes the migration forced. (1) The M2 R1
  unknown-identifier gate fired on SEARCH indexes (never
  declared as data); it now fires only on canonical
  ledger-shape names (TX-INFO/TXINFO/REDEEMER/SCRIPT-INFO/
  SCRIPT-CONTEXT/*-INFO). (2) CU-115/162/166 failed with
  free datum variables: the M2 exploded root resolves
  declared grandchildren through the datum var, which only
  the spending arm bound (non-spending arms were
  unreachable before named purposes). Each arm now
  re-extracts the positional payload structurally (an
  alias TLet would inline into TSelect roots the backend
  cannot resolve); M4 generalizes this to all children.
- M3 check verdicts (new suite tests): CU-167 voting,
  CU-166 certifying, CU-162 proposing, CU-115 rewarding
  each reject a spending context and accept under their
  own purpose (crafted registration certificate,
  treasury-withdrawal proposal, committee NFT spend,
  zero-fee withdrawal). UPLC `error` carries no message,
  so "reach the body" is proven by accepts, not messages.
- Goldens. test-golden-uplc: only always_accept differs —
  proven pre-existing (base output == current output !=
  golden; the golden predates the base compiler).
  Migration-neutrality proof: base-compiler(base-source)
  == current-compiler(current-source), byte-identical, on
  all 42 migrated fixtures that compile. 44 .map.golden
  files re-pinned by machine (UPDATE=1, no hand edits) for
  the 22 migrated sourcemap fixtures; gate 172 -> 128
  failures, the rest pre-existing drift. No .uplc.golden
  re-pinned. test-example-sourcemaps: 1 stale
  (examples/aiken/multisig.uplc, proven stale at base).
  23 non-spending examples/*.uplc pairs refreshed
  (machine-regenerated, pluc-green) for the payload
  binding; their .maps regenerated in place.
- Gates: test-lsp needed one pin update (inlay 19->20 for
  the M2 exploded script-info root; the doc already
  describes it). Remaining reds proven pre-existing at
  base: 1 Midnight LSP evidence, 3 pluc-integration
  (2 checked-in .uplc, 1 pluc output format).

## M4 — LINKAGE schema

In progress. pluc budgets (accepting contexts, `--costs-stdout`):

| contract | before (M3) | after (M4) |
| FC01-vesting | cpu 21,011,628 mem 73,736 | TBD |
| FC04-nft-mint-one-shot | cpu 25,784,530 mem 89,447 | TBD |

## M5 — COPY

TBD.

## Diagnostics

TBD (one new code range).

## Open problems

None yet.
