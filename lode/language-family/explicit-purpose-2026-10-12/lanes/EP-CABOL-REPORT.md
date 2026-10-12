## Progress

Status: IN PROGRESS

Steps done: M1-M5 code; M4 pluc before/after; goldens
8 + maps 20 re-pinned (rest pre-existing, left red);
unit/integration green; corpus re-sweep identical to M3;
compile-examples 226/252 (base 0/252).
Step in work: final @@test/runtest re-run; then flip
this section to DONE.
Next: DONE.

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

runtest: PENDING-FINAL (was: green except cu201 dep [fixed] + blaster lean
pin [pre-existing: pin predates lane, blaster reads no lane field]).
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
