# GB-cabol lane review — bitwise FUNCTION carrier (CC-0100 unlock)

reviewer: GLM-5.3 (gap-closure w3 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-gb-cabol-gap01`, branch
`family/gb-cabol-gap01`, range `2dd36f6f8..HEAD` (3 commits:
`1873c5a25` implementation, `2c4d35524` tests, `66dd411d9` report).

## Verdict: ACCEPT

Two minor findings, neither blocking (details below). The lane is
correct, honest, additive-only, and confined to its ACL; every claim in
the author's report that I re-derived reproduced exactly.

## What the diff is

Four files, 898 insertions / 2 deletions' worth of context re-wrap:

- `src/cps/transform_expr.ml:1110-1222` — two new helpers
  (`gb_bitwise_length_guard`, `gb_fail_closed_bitwise`,
  `gb_check_i2bs_literals`) and three new FUNCTION spellings
  `BYTESTRING-AND/OR/XOR(flag, a, b)` (hyphen + underscore) at
  `transform_expr.ml:1318-1334`; the pre-existing
  `INTEGER-TO-BYTESTRING`/`*-BYTES` arm gains a literal pre-check gate
  (`transform_expr.ml:1341-1343`) in front of its unchanged
  `ternary_fn PIntegerToByteString` lowering.
- `test/test_gb_bitwise.ml` (new, 495 lines, 9 OUnit2 cases) and an
  additive `test/dune` stanza (`test/dune:519-527`).
- `lanes/GBcabol-REPORT.md` (the report).

The WO lives controller-side only at this branch point
(`git show integration/corpus-idiomatic-translation-20260917:…/WO-GB-cabol.md`);
the worktree's work-orders copy predates the W3 G-B WO, as the review
brief noted it might.

## A. Law compliance

- **ACL**: diff paths are exactly `src/cps/transform_expr.ml`,
  `test/test_gb_bitwise.ml`, `test/dune`, and the report — all inside
  the WO ACL (`src/cps/`, new `test/test_gb_bitwise.ml` + `test/dune`
  additively, report path). Verified mechanically:
  `git diff --name-only <base>..HEAD | grep -vE '^(src/cps/|test/test_gb_bitwise.ml$|test/dune$|…GBcabol-REPORT.md$)'`
  → empty. No kernel/uplc changes needed (primops already existed);
  no parser changes.
- **ACL amendments**: none needed and none claimed. The
  `dwfq-2d399863-1` ruling named in the review template is the Q-R
  cabol lane's substrate amendment (`WO-QR-cabol.md:52`,
  `QRcabol-REPORT.md:15` — covers `src/parser`); this lane wrote no
  parser path, so it is N/A here, the same way the Q-R reviewers
  recorded it N/A for karda/adabasic/pascard.
- **Fixture pins** (run myself, at HEAD):
  `e04afa5e…e379e3c cabol`, `3a8ae2ce…36196 pascard`,
  `964b9604…49d9 abas`, `ad279f33…6153 karda`,
  `a806be07…2ff5 clog` — identical to `fixture-pins-stage0.txt` and to
  the report's table. Route exits: **exit 0 ×5**
  (`cabol parse` "Successfully parsed", `pascard parse` prints the
  accept body, `adabasic parse` prints the validator, `karda check`
  runs CPS opts, `cardalog check` prints its locked-surface manifest
  JSON). This matches the post-Q-R banked state — the report's §4
  explains that COMMON-LAWS' "exit 1 expected" line is stale at this
  branch point because the Q-R lanes landed the routes
  (`QRcabol-REPORT.md:6,36` records exactly that flip), and the
  operative law (byte-identical before/after) holds: the diff touches
  no fixture path, so before==after is structural.
- **Commits**: full messages inspected — plain author identity, zero
  `Co-authored-by`/`Generated-by`/attribution lines (grep count 0).
  No push: no remote branch contains HEAD. No tags. Campaign ledgers,
  `corpus-idiomatic/`, `examples/corpus-idiomatic/`, `test/family/`,
  `flake.nix`: untouched (path filter, empty outside ACL).

## B. Additive-only

- **Legacy spellings byte-exact**: the `AND/OR/XOR-BYTESTRING` arms
  (`transform_expr.ml:1292-1300`) are byte-identical to base (the
  diff's only 3 deleted lines are the re-wrapped `INTEGER-TO-*` arm).
  The blaster theorem pin the report cites exists
  (`test/test_blaster_theorem.ml:17456`,
  `test_generator_lowers_bitwise_bytestring_function_theorem_operands`,
  asserting raw `andByteString true (…)`) and the whole
  `test_blaster_theorem.exe` is green at HEAD — **Ran: 476 tests … OK**
  (I ran it; the OUNIT_FILTER env did not narrow it, so this is the
  full exe, which includes that test).
- **The one tightened corner is WO-sanctioned and honestly reported**:
  `INTEGER-TO-BYTESTRING` with *both* width and value literal now
  rejects at compile time on negative width / negative value /
  value-not-fitting-width. The WO explicitly demands width-overflow
  rejection (design constraint 2); accepted programs lower
  byte-identically (pure pre-check before the unchanged `ternary_fn`),
  and the report admits the corner explicitly (§6.2) with evidence no
  existing surface exercises it. I independently grepped the corpus:
  exactly one unit uses any of these spellings
  (`CU-114-steak-protocol.cabol:663`,
  `INTEGER-TO-BYTESTRING(TRUE, 0, WS-ELECTED)` — variable value, so the
  literal gate cannot fire); CU-114 still parses exit 0.
- **Corpus spot-check** (5 units at HEAD vs the banked
  `sweep-qr-qr-cabol-merge.jsonl`): CU-001 exit 0 (IMPROVE) ✓, CU-032
  exit 0 (IMPROVE) ✓, CU-114 exit 0 (IMPROVE) ✓, CU-041 exit 1 with the
  identical recorded diagnostic position `78:65` (HOLD) ✓, CU-201 exit
  1 (HOLD) ✓. No banked row moved.
- **FC00–FC07 canonical sets**: `dune exec cabol -- parse
  examples/family/contracts/FC0*/cabol/ref.cabol` → exit 0 ×8,
  matching the report.
- **Grammar untouched**: no parser/lexer file in the diff; new surface
  is per-spelling match arms (per-form gated, no mode flag). No
  positional renumbering possible.
- **Rejections still reject located** (CLI probes I ran, all at
  `<file>:21:8` = the MOVE sentence):
  arity → `FUNCTION BYTESTRING-AND expects 3 arguments (…)` exit 1;
  literal mismatch → `operand length mismatch (2 vs 3 bytes)` exit 1
  (the byte counts are the *decoded* byte lengths — correct, see C);
  i2bs overflow → `value 300 does not fit in width 1 (1 byte(s))`
  exit 1; and an unknown FUNCTION name still hits the pre-existing
  `BE-CODEGEN Builtin … not yet mapped` path (no regression in
  unrelated rejection behavior).

## C. Implementation correctness (full diff read)

- **Guard CPS structure is right.** I checked the `TLetCont (k, vars,
  body, rest)` convention against its established uses
  (`transform_expr.ml:1060-1067` `with_unlisted_data`, the
  `HEAD-LIST`/`TAIL-LIST` arms): rest executes and jumps to k, vars
  bind in body. The guard nests `length(a) → length(b) → PEq →
  TIf(same, op | error)` in exactly that shape
  (`transform_expr.ml:1140-1155`); the result flows out through the
  identity `TLetCont (k, [r], TVar r, …)` idiom used everywhere in
  this file. Each operand is bound once (`TLet`) — no duplication;
  evaluation order left-to-right.
- **Fail-closed is real**: `mk_error = TError`
  (`src/cps/cps_ast.ml:180`) and `TError` lowers to the UPLC `Error`
  term (`src/uplc/codegen_textual.ml:489-491`). `PEq` →
  `equalsInteger` (`codegen_textual.ml:123`), the same Bool-for-TIf
  pattern as existing code (`transform_expr.ml:333,563`).
- **The literal length check measures bytes, not source text**:
  `OpLiteral` carries decoded bytes (quoted strings via `get_string()`
  — `lexer.mll:511,523`; hex `x"…"` via `hex_to_byte_string` —
  `lexer.mll:537-541`; lowered as `VByteString (Bytes.of_string s)` —
  `transform_expr.ml:236-242`), so `String.length s` is the true byte
  length. My CLI probe's "(2 vs 3 bytes)" for `x"00ff"` vs `x"0ff0ff"`
  confirms it.
- **i2bs fit check is exact where it fires**: `width <= 7 && value >=
  (1 lsl (8*width))` is exact arithmetic for widths 0–7 (width 0
  correctly rejects any value ≥ 1); for width ≥ 8 every non-negative
  OCaml int fits, so skipping is sound. Arity/signature matches the
  substrate's own table (`src/uplc/validator.ml:82-84`:
  `IntegerToByteString -> 3 (* Bool -> Integer -> Integer ->
  ByteString *)`) — the report's §2 honestly corrects the WO's
  "width+endian+signed+int" parenthetical (there is no signedness flag
  in UPLC), which is the right call and is recorded rather than
  silently followed.
- **Located diagnostics** come from
  `Error.raise_located !Utils.current_stmt_loc` → `Located (Some loc,
  msg)` printed as `file:line:col`
  (`src/cps/transform_error.ml:46-49,56`); `current_stmt_loc` is the
  per-statement location ref (`src/cps/transform_utils.ml:28,71-72`).
  Verified end-to-end at exact positions (test asserts line/col/filename;
  my CLI probes confirm).
- **No silent fallbacks, no swallowed errors, no weakened tests**: the
  test-file diff is pure addition (new file + dune stanza); the three
  deleted lines in `transform_expr.ml` are a re-wrap of the arm whose
  lowering is textually identical behind the new gate.
- **CC-0100 shape** demonstrated with concrete bytes: the test asserts
  both 64-hex-digit word constants, `integerToByteString`,
  `(con integer 32)`, all three bitwise legs, and the integer decode
  in the emitted UPLC. I additionally ran the report's CLI end-to-end
  probe myself: `compile /tmp/gbrev/pos.cabol -O 1` → exit 0,
  `/tmp/gbrev/pos.uplc` contains `xorByteString`, `#00ff`, `#0ff0`,
  and 7 guard occurrences (`lengthOfByteString`/`equalsInteger`).

## D. Test quality

`test/test_gb_bitwise.ml` meets the WO's value-level bar: concrete
operand bytes asserted in emitted UPLC text through the full pipeline
(parse → CPS → `Backend.Compile.compile_from_cps`), primop counts
against a *measured* preamble baseline (not hardcoded), located
diagnostics asserting exact message + raw line/col + filename for
arity, literal mismatch, and width overflow, the CC-0100-shape
demonstration, and an additive-only pin proving the legacy spelling
adds zero guard primops and no mismatch TError.

Commands I ran in the worktree (all `DUNE_CACHE=enabled`, serialized):

```
dune build -j 1                                    → exit 0
dune exec test/test_gb_bitwise.exe                 → "Ran: 9 tests in: 0.12 seconds." / "OK" / exit 0
dune exec test/test_blaster_theorem.exe            → "Ran: 476 tests in: 1.15 seconds." / "OK" / exit 0
```

Not run by me (report ran them, evidence in §3; the controller runs
the serialized full suite at merge): full `dune test -j 1`,
`make compile-examples`, `make test-golden-uplc`. I did verify the
report's inputs exist and match: `base-test-failures.txt` carries
exactly the 13 signatures the report names, and the corpus/ledger
state it cites is as described.

## Findings

1. **minor** — `gb_check_i2bs_literals`
   (`src/cps/transform_expr.ml:1193-1221`) does not check the literal
   `width > 8192` case (UPLC's max-width failure mode, alongside
   negative width / negative value / value-does-not-fit which *are*
   checked). Such a program still fails closed on-chain (UPLC errors),
   and report §6.1 admits the failure-mode documentation is
   spec-derived; the 8192 cap is simply not named. Defense-in-depth
   scope only — not blocking.
2. **minor (accepted with reasoning)** — no new golden `.uplc` files
   for the new forms. COMMON-LAWS' golden clause is conditional and
   the lane's ACL does not include the golden corpus's home
   (`examples/`), so goldens were not addable inside the ACL; the WO's
   definition of done names only (a)/(b)/(c) tests, all delivered, and
   the report covers golden behavior honestly (golden log byte-identical
   vs base, itself failing at base on pre-existing `always_accept`
   drift). Recording as a note for the controller, not a lane defect.
3. **note** — COMMON-LAWS' fixture-pin "exit 1 expected" line is stale
   at the post-Q-R branch point (all five fixtures accept, by the Q-R
   lanes' recorded design). The report flags this explicitly (§4) and
   verifies the operative byte-identical requirement. Process note for
   the controller; nothing for this lane to fix.

## Report honesty

Checked claim-by-claim; nothing hidden was found in the diff. The five
admitted limitations (§6.1–§6.5) are each genuinely true and scoped —
I re-verified §6.1's spec-derivation posture, §6.2's corner (grep: the
only corpus user passes a variable), §6.3's theorem pin (exists, green),
§6.4's grammar claim (`src/parser/parser.mly:2735-2741` — the operand
grammar really has no negation production), and §6.5's DCE observation
is consistent with the tests' consume-every-leg discipline. The
fixture-route deviation from COMMON-LAWS' stale line is disclosed, not
papered over. The REGISTER PROPOSAL (CBL-33 + CBL-25 annotation) is
verbatim-ready and its numbering note matches the register's staged
state (CBL-31 queued controller-side).
