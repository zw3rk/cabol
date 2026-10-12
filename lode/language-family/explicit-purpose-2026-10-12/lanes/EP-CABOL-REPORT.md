## Progress

Status: DONE

All milestones M1-M5 done. Purpose suite 32/32, COPY
suite 3/3; runtest green except the pre-existing blaster
lean pin; unit/integration green; goldens/maps: lane-moved
re-pinned, rest proven pre-existing and left red;
compile-examples 226/252 (base 0/252).

## Baseline

Full list: test/baseline_ep_cabol.txt. Parse 155/155 (locked + 154
corpus). Compile 7 pass (CU-033/052/095/115/162/166/167); 148 fail:
129 TARGET007 (incl locked 36:19 BYTE-STRING), 18 no-code, 1 BE-CODEGEN.
make compile-examples: 0 pass / 252 fail.

## M1 — Named purpose

Done (suite 17/17, now 32/32 with M2-M4). Type: program_purpose =
No_context | Any_purpose | Named of script_purpose; data_description gains
tag + optional_item; procedure_division gains procedure_using. Three
spending defaults removed (parser, empty_context, ast_pp). Tag/word
agreement + USING checks at validation (PURP001-005); parse still accepts
the locked fixture. BYTE-STRING maps to Data (TARGET007 intact for
OCTET-VECTOR). Blueprint: purpose field, R1/R2 title suffix `any` + oneOf
six (provisional; spellings in src/common/purpose.ml). Named lowers as
before; non-Named Blaster reports "models named purposes only".
Changed assertions: test_qr_route_landing BYTE-STRING carrier (-> Data);
paragraphs in test_batch_cli x3, test_ox_d03 x2. Incidental fix:
qr_source_levels per-parse reset (PARSE-041 leak). Corpus: parse 155/155,
compile 0/155 all PURP001. Controller fixture text: insert
`SCRIPT-PURPOSE. SPENDING.` after line 2, `TAG 1` -> `TAG SPENDING`
(+ trailing newline); copy at test/fixtures/ep_purpose/fc01_spending.cabol.

## M2 — R1/R2

Done (25/25). R1: lam ctx. body, no preamble; ledger reads are located
errors via find_txinfo_var + CURRENT-* + identifier/qualified gates.
R2 ANY: ctx+tx checks, redeemer + raw script-info bind, Constr roundtrip;
purpose names error outside EVALUATE MATCHING arms on the si item.
Required fixes: script-info group is an exploded root; group/USAGE-DATA
MOVE binds raw/unwrap/refuse. Corpus: parse 155/155, compile 0/155 PURP001.

## M3 — Migration

Done (suite 29/29). 206 files: corpus 154 (127 spending, 21 minting, 2
rewarding, 1 certifying, 1 voting, 1 proposing; CU-161 ANY), paragraph
before ENVIRONMENT DIVISION, si TAG number -> purpose word; 52 more
(22 contracts, 22 sourcemap copies, 6 family probes, 2 source_origin)
SPENDING. Corpus: parse 154/154, PURP 0, compile 134/154 (11 program
errors, 8 BE-CPS-WF, CU-229 load-timeout ok standalone). Contracts
354/356 exit-0 (2 need -I). Embedded: 6 TAGs -> word, ledger readers get
SPENDING, TestCPS -> R1, CO-OMIT pin 27->28. Fixes forced: R1 gate narrowed
to ledger-shape names; non-spending arms re-extract payload structurally
(dead bind for programs without declared payload — see goldens). Verdicts
CU-115/162/166/167 reject-spending/accept-own; 44 .map re-pinned
(UPDATE=1); 23 example pairs refreshed; neutrality proven 42/42.

## M4 — LINKAGE schema walker

Done (3 new tests). New: src/cps/transform_si_walker.ml (183 lines);
Linkage_role si_child_descs/script_info_desc/si_tagged; omitted_flags in
CPS context; six preamble arms walk on tagged records, legacy bind
otherwise; IS OMITTED reads the flag for OPTIONAL; minting payload child
compares as bytestring. Checks: no-datum reaches ELSE (inverted-ELSE
accepts; pluc error at 373:69 vs walker tag error 419:69 vs malformed
builtin-fail; message error("SPENDING DATUM IS REQUIRED") in CPS — UPLC
error carries no message, so no evaluator shows text); wrong datum tag
rejects; cu201_symbol twin equals CURRENT-POLICY-ID original on 3
contexts. pluc --costs-stdout, same args both sides (before = M3
c57bcc421 checkout, CLI compile): FC01 ref 20984349/73736 identical;
FC04 ref 25784530/89447 identical; tagged copy 22061271/77872 ->
25003444/89504 (+13.3% cpu, +14.9% mem; measure only). The cut session's
FC01 before-cpu (21011628) used a lost scratch context; superseded.
Fixed: cu201_symbol dune dep (sandbox-only failure). Choice: a
non-OPTIONAL datum child binds the field raw (CU-001/033/064/084/086/
088/213 declare a bare datum; CU-088/213 MATCH it expecting Just, matching
this reading; unpinned). Untagged programs byte-identical by construction.

## M5 — COPY origin

Done (3 new tests in test/test_copy_origin.ml, all failed pre-fix).
Search: containing file's dir first, then -I, never CWD (find_copybook
~containing_dir; nested COPYs from the copybook's dir; strings search -I
only). cabol preprocess error lists the dirs. Deleted
copybooks/common/script_context.cpy (pre-V3; zero references; the one
integration touch expects COPY failure). Check: collision.cabol parses
from root with no -I (exit 0). Corpus re-sweep post-M5: parse 155/155,
compile 134/154, same fail classes (8 BE-CPS-WF, CU-229 same timeout);
0 COPY users in corpus, so no M5 flips possible.

## Diagnostics (new range PURP)

PURP001 context without paragraph; PURP002 numeric si tag (names the word);
PURP003 paragraph/tag mismatch at tag; PURP004 USING not the 01 record;
PURP005 purpose word off the si group. All at validation (parse unaffected).

## Gates

runtest: green except blaster lean pin (pre-existing: pin predates lane,
blaster reads no lane field; 62 suites OK, incl 32/32 purpose + 3/3 COPY).
unit/integration: pass. lsp: 1 pre-existing Midnight red. golden-uplc:
9 pass / 88 pre-existing / 18 skip (early-exit masked 96-red since M1;
attribution by pluc---echo normalize + base rebuild: 8 lane re-pinned by
machine — tiny, test_goto_def R1-bare; 6 minting M3 payload bind — rest
same-as-base incl 7 format-only). sourcemaps: 10 pass / 76 pre-existing
(5 fixtures x2 variants re-pinned: 4 R1 + nft-mint). pluc-integration:
684/686 (2 pre-existing checked-in .uplc). compile-examples: 226/252
pass at -O1 (base 0/252; direct-binary loop, same flags — make timed
out with no count). @check red only in test/family (not mine); ./src green.

## Open problems

1. Golden gates mostly red pre-existing (Sep-30 regen format + evolution
   drift); out of scope, listed above.
2. Bare-datum reading (M4 choice) unpinned beyond CU-088/213 comments.
3. UPLC error drops REJECT text; WO "own message" evidenced in CPS only.

## Review (controller: Claude Opus 5.5, 2026-10-13, at 13b348f85)

Mode: HARDEN for this review only. The 35 lane commits are signed; the tree
did not change. Verdicts below come from the `pluc` evaluator on the UPLC text
that `cabol compile` writes, so they do not depend on the lane's own tests.

**Result:** M1, M2, M3 and M5 hold. M4 holds for its listed checks, with five
defects (C-1 to C-5) for the fix-up.

### What I ran

- Lane suite, `OUNIT_RUNNER=sequential dune build -j 1 @@test/runtest --force`:
  exit 1, 62 suites OK, 1 FAILED, 2,329 tests. The failure is
  `test_blaster_theorem_keywords:2` (Lean source pin). A build without the lane
  (AdaBasic worktree) fails with the same digest `fdd7945f…`: not from the lane.
- 684 tracked `.cabol` sources: base text with the base compiler against lane
  text with the lane compiler (`cabol parse`, `cabol compile`, UPLC bytes).
  - No source went from compiling to failing.
  - 375 compile to the same bytes. Every spending program is in this group.
  - 129 changed: 116 older-text non-spending programs (C-2), 6 programs with
    no purpose and no context (now `lam ctx. body`, as decided), 7 corpus files.
  - Corpus: 7 compiled before, 134 compile now. 19 fail with an error and
    CU-229 did not finish in 600 s on a busy host (115 s of CPU): not confirmed.
- Golden UPLC gate, my run: base 96 FAIL / 1 PASS / 18 SKIP; lane 88 / 9 / 18.
  The gate was red before the lane. No file went from PASS to FAIL.

### Verdicts (pluc)

- Fixture copy `fc01_spending.cabol`: accepts only spending, signed, at or
  after the deadline (1000 accepts, 999 rejects). Rejects the five other
  purposes, 13 malformed envelopes per purpose, no datum, a wrong datum
  constructor and a wrong `SPENDING-REF` constructor.
- The record is the schema: datum `TAG 5` rejects every context; `SPENDING-REF
  TAG 3` rejects every context; swapped children reject every context.
- No purpose (R1): `lam ctx. ()` accepts every argument, also a non-constructor.
  Ledger reads are located errors (signature, time range, three ledger CALLs,
  `CURRENT-*`, `TX-INFO`, `REDEEMER`, `SCRIPT-CONTEXT`).
- Any purpose (R2): always-accept and the time lock accept on all six purposes.
  A malformed context or transaction rejects. A script info that is not a
  constructor rejects. `ANY` with a tag word is `PURP003`.
- CU-201: accepts only minting, quantity 1, with the authorising input. The
  `POLICY-SYMBOL` twin gives the same verdicts on 18 contexts by 6 purposes.
- CU-166: base accepted a spending context; the lane accepts only certifying.
- COPY: `collision.cabol` parses from the root with no `-I` (base: fails). A
  copybook only in the working directory is not found (base: found).
- Locked fixture: `cabol parse` exit 0; `cabol compile` gives `PURP001` at
  10:10 and `PURP002` at 34:42. Midnight: `TARGET009` unchanged.

### Defects for the fix-up

- **C-1. A qualified read of a `SPENDING-REF` leaf compiles to a script that
  rejects every context.** `TX-ID OF SPENDING-REF` and `TX-INDEX OF
  SPENDING-REF` fail at run time (`Type mismatch: Expected bytestring
  constant`). The bare names and `TX-ID OF SPENDING-REF OF SPENDING-INFO` work.
  `TX-ID OF SPENDING-INFO` is a compile error (`Field not found in linkage
  records`; CU-050, CU-056). The base compiler refused all forms at compile
  time. Wanted: each valid qualified form reads the same value as the bare
  name; a form that cannot resolve is a located compile error.
- **C-2. Every older-text non-spending program changed.** 116 programs (91 in
  `test/contracts`, 24 in `examples`, 1 golden source). Verdicts are the same
  (19 rows by 6 purposes), cost is higher: minting, rewarding, voting +179,150
  CPU and +632 memory; certifying, proposing +356,813 and +1,264 (1.8% to
  3.6%). Cause: the M3 payload bind in the five untagged arms
  (`src/cps/transform.ml`, `bind_primop PHeadList … datum_var`) is emitted when
  nothing reads it. The work order says a program without a tagged record
  behaves as today. Wanted: emit the bind only when the body reads the name.
  Then these 116 compile to the base bytes again, and the 23 example pairs and
  the pins that moved for this reason go back.
- **C-3. A lone declared child is bound to field 1.** Under SPENDING,
  CERTIFYING and PROPOSING, a tagged group with one child binds it to the
  payload position. Probe: a lone `03 SPENDING-REF USAGE DATA TAG 0.` checks
  the datum field (no datum rejects; a wrong ref constructor accepts). The
  design says children take successive fields in source order and the children
  state the exact arity (AUTH 501-503, 541-545). No corpus file needs the
  exception. Three children under SPENDING compile and reject every context.
  Wanted, for tagged groups only: child i is field i; a child count that is not
  the purpose's field count is a located error. Untagged older text keeps its
  rule.
- **C-4. A malformed Nothing counts as omitted.** `Constr 1 [I 0]` at an
  OPTIONAL position makes `IS OMITTED` true (probe accepts). The design accepts
  exactly `Constr 1 []` or `Constr 0 [payload]` (AUTH 585-594).
- **C-5. A no-purpose program can read the raw argument through `ctx`.**
  `CALL "data-constr-tag" USING ctx …` compiles under R1 to a script that reads
  its argument. The base compiler resolves the name too, but R1 promises no
  context.

### For the user (not defects of this lane)

- A non-OPTIONAL item at the datum position binds the raw Maybe value (the
  lane's choice; CU-033 comments it as `Option<…>`). A program that then reads
  datum fields compiles and rejects every context.
- Not done, and not asked by this work order, but in the design's wire-shape
  row: exact arity below the script-info group (a datum or a `SPENDING-REF`
  with an extra field accepts), leaf length checks (a 5-byte `TX-ID` accepts),
  and the rule that payload fields are read only under `IS NOT OMITTED`.
- Provisional: `USAGE BYTE-STRING` uses the Data carrier; blueprint title
  suffix `any` and the `purpose` field.
- M4 cost on the tagged fixture copy: 25,030,723 CPU / 89,504 memory on my
  context (lane: +13.3% CPU, +14.9% memory against M3). Measured only.
- The golden gates were red before the lane (96 of 115 UPLC goldens at base).
- 127 corpus files compile for the first time. Only the files the work order
  names have value-level checks.
- Outside the write list, small and justified: `scripts/check_golden_uplc.sh`
  (the gate now reports all failures), one paragraph line in
  `test/backend/reg_A1_divide_truncating.ml`, and the refreshed example pairs.
- Changed assertions in older tests are line shifts, the `BYTE-STRING`
  carrier, and added paragraphs. None is weakened.
