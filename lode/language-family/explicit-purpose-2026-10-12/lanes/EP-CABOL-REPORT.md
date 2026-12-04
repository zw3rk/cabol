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

## Fix-up (Claude Sonnet 5.5, 2026-10-13)

Mode: BUILD. Base for the fix-up: `4d68e6934`. One signed commit per defect
(C-2 `8592a1005`, C-1 `2a91790d8`, C-4 `9a6897450`, C-3 `c5fecf273`,
C-5 `ebde17cd4`). Eight tests added to `test/test_ep_purpose.ml` (32 to 40).

### C-2 older-text non-spending bytes

- `src/cps/transform.ml`, `generate_v3_preamble`: new local
  `bind_payload_if_read`; the five untagged arms (minting, certifying,
  rewarding, voting, proposing) emit the `PHeadList`/`PTailList` payload bind
  only if `Optimize.free_vars_cps body` holds `datum_var`.
- `bytes-check.sh` after the change: 116 files `same=116 differ=0`;
  r1 list `same=6 differ=0`; same-files list `same=373 differ=2` (see C-1:
  `nested_fields_test.cabol`, `optimization_test.cabol` changed for C-1, not C-2).
- Test `c2-untagged-payload-read`: cu201 symbol twin with the purpose tag
  removed reads `POLICY-SYMBOL` on the untagged route; accepts the minting
  context, rejects spending and quantity 2 (same as the tagged original).
- Artifacts: the 23 example `.uplc` pairs regenerate to the base bytes
  (23 of 23 `.uplc` byte-identical to base). 12 of the 23 `.uplc.map` files
  differ from base in the `names` list only (counter suffixes, e.g. `nil_180`
  vs `nil_182`): the checked-in base maps were already stale against the base
  compiler (the base compiler `cabol-integ.exe` writes the same map as the
  fixed compiler). I restored all 46 files from `5fe1d6bcd`, so
  `git diff 5fe1d6bcd -- <file>` is empty for every one of them.
- Golden UPLC: the six minting files (cip68_mint_policy, iusd_policy,
  lp_token_policy, nft-mint, vaa_nullifier_policy, vote_receipt_policy)
  re-pinned from the fixed compiler with `CABOL_GOLDEN_UPDATE=1`; the other
  files that run rewrote were reset. They are not base bytes: the base files
  were older drift (they failed at base) and the lane had re-pinned them to
  current output; they now differ from the lane pin only by the removed bind.
  `check_golden_uplc.sh` before (lane exe): 9 passed / 88 failed / 18 skipped;
  after: 9 / 88 / 18; per-file PASS/FAIL/SKIP set identical (diff empty), also
  after C-1 to C-5.
- Sourcemap fixture `nft-mint` (4 files) re-pinned. `test_golden_sourcemaps.sh`
  before: 10 pass / 76 fail; after: 10 / 76; identical per-variant set.

### C-1 qualified read of a script-info descendant

- Cause: qualified names whose base is not a 01 record fell back to the bare
  identifier, but call sites classify a LINKAGE read by whether
  `Field_resolver.resolve_qualified_field` returns `Some`. The `None` made the
  compare skip `unBData`, so a Data value reached `equalsByteString`.
- `src/cps/field_resolver.ml`: `resolve_qualified_field` keeps the exact chain
  first, then accepts any ancestors of one declaration, in order, with levels
  skipped. Declarations are searched in record order (exploded roots first) and
  get their full ancestors from the declared tree, so the result is the path the
  bare name resolves to. New `linkage_declarations`, `qualifiers_match`,
  `linkage_name_exists` (the last is exported in the `.mli`; signature of the
  existing function unchanged; no other language uses `Field_resolver`).
- `src/cps/transform_expr.ml`: a qualified name that names a LINKAGE item but
  resolves to no declaration is a located error `Field not found in linkage
  records: X OF Y ...` (new `qualification_unresolved`); the existing
  `FieldNotFound` is kept (pinned by `reg_WOB_hygiene`) with the source
  position appended (`field_not_found_located`).
- pluc on probes (standard spending context): p41 and p42 `late spe=ACCEPT`,
  all datum-row cells equal p44/p51 (bare); p43 rejects all; p44 accepts;
  p50, p52 reject; p55 accepts. Compile errors located at 48:11 for
  `TX-ID OF VESTING-DATUM`, `TX-ID OF TX-INFO`, and
  `TX-ID OF SPENDING-REF OF VESTING-DATUM`.
- Tests `c1-qualified-leaf-reads` (7 forms of `TX-ID` and 7 of `TX-INDEX`,
  match accepts and no-match rejects, by the command-line steps) and
  `c1-unresolved-qualification` (4 forms, compile error).
- CU-050 and CU-056 now compile (before: `TX-ID OF SPENDING-INFO` error).
  CU-132 compiled for the first time too. I did not evaluate them.
- Side effect, two older-text files change bytes:
  `test/contracts/nested_fields_test.cabol` and `optimization_test.cabol`.
  Their qualified reads of nested LINKAGE items (`AMOUNT OF BACKUP`,
  `MAX-VALUE OF CONFIG-DATA`) were classified as non-LINKAGE: no `unIData`
  before the compare (ill-typed at run time), and `AMOUNT OF BACKUP` read the
  first `AMOUNT` (PRIMARY). Now correct. Both still compile. No golden or
  example pins these two files.

### C-4 malformed Nothing

- `src/cps/transform_si_walker.ml`, `walk_optional`: the Nothing branch checks
  `nullList` of the Maybe fields, else `S-02A: invalid <purpose> Nothing arity`.
- p60 `datum` row: `nothing=ACCEPT nothing+1=reject`. Fixture copy: all 14 rows
  of `pluc_probe.py all` equal the pre-change rows (diff empty).
- Test `c4-malformed-nothing` (Nothing with one and two fields rejects even
  with an accepting ELSE; clean Nothing reaches ELSE; Just still accepts).

### C-3 lone child

- `src/cps/transform_si_walker.ml`, `positioned_children`: a group with a
  purpose-word tag always maps child i to field i; the lone-child payload rule
  stays only for groups without a word tag.
- `src/validation/validator.ml`: new `PURP006` at the tag, raised when a
  word-tagged script-info group has at least one child and the count is not 2
  (spending, certifying, proposing) or 1 (minting, rewarding, voting). The
  message names the group, declared count, needed count, and `FILLER USAGE DATA.`.
- p03 and p04 now give `PURP006` (1 and 3 children). `cabol parse` on the
  locked fixture exits 0.
- Tests `c3-child-count-is-arity` and `c3-child-i-is-field-i` (`[REF, FILLER]`
  checks position 0 and ignores the datum; `[FILLER, VESTING-DATUM]` reads the
  datum at field 1 and ignores the ref).
- Existing tests edited (added the `FILLER USAGE DATA.` line, no assertion
  touched, no line pin moved): `co_88_omitted_source` in `test/test_features.ml`
  and `qr_omission_source` in `test/test_qr_route_landing.ml`. The other tagged
  groups in tests and fixtures already have the right count.
- Corpus (153 files, CU-229 skipped): compile exit code equal to
  `rows-head.txt` for 150; CU-050, CU-056, CU-132 changed from 1 to 0 (C-1).
  No corpus file triggers `PURP006`.

### C-5 no-purpose raw read

- `src/cps/transform_expr.ml`, `r1_ledger_shaped_name`: also `CTX` and any name
  that starts with `V3`. A declared data item of that name is still readable
  (the known-names table is checked first).
- `r1live-ctx.cabol` now: `11:4 ... CTX is not declared, and this program
  declares no SCRIPT-PURPOSE and no LINKAGE context (R1) ...`.
- Tests `c5-r1-raw-argument-unreadable` (`ctx`, `CTX`, `v3txInfo`, `V3TXINFO`,
  `v3redeemer`, `v3datum`, `v3_scriptInfo`) and `c5-r1-declared-item-readable`.

### Gates at the end

- `dune build -j 1 src/cabol.exe` and `dune build -j 1 ./src`: clean.
- `OUNIT_RUNNER=sequential dune build -j 1 @@test/runtest --force`: 62 suites OK,
  1 FAILED (`test_blaster_theorem_keywords:2`, the Lean source pin, as before),
  2,337 tests (2,329 + 8).
- `GIT_OPTIONAL_LOCKS=0 git status --short` empty; all five commits show `G`.

### Not done or not confirmed

- CU-229 skipped (takes more than ten minutes on this host).
- CU-050, CU-056, CU-132 compile now; I did not evaluate their scripts.
- The 12 stale example maps stay as at base (not regenerated).
- The six golden files are re-pinned to current output, not to base bytes.
- C-1 picks the first matching declaration when a qualification is still
  ambiguous (same rule as the bare name); no ambiguity diagnostic.
- Not touched: exact arity below the script-info group, leaf length checks,
  and the `IS NOT OMITTED` dominance rule (listed by the controller).

## Fix-up verified (controller: Claude Opus 5.5, 2026-10-13, at `e982fe014`)

Mode: HARDEN for this review. Result: all five defects are fixed. I found no
new defect. The branch has 42 commits on `5fe1d6bcd`, all signed; the
worktree is clean. Not merged.

Evidence is mine unless marked. Compiler: the lane build at `ebde17cd4` (the
last code commit). Verdicts: the `pluc` evaluator.

| Defect | Check | Result |
|---|---|---|
| C-1 | `TX-ID` / `TX-INDEX` qualified by `SPENDING-REF`, `SPENDING-INFO`, `SCRIPT-CONTEXT` or the full chain | same bytes as the bare name; accept on a match, reject on no match |
| C-1 | `TX-ID OF VESTING-DATUM`, `DEADLINE OF SPENDING-REF` | compile error with file, line and column |
| C-2 | 116 older-text non-spending programs against the base compiler | 116 same bytes, 0 differ |
| C-2 | 23 example pairs, `git diff 5fe1d6bcd` | empty |
| C-3 | one or three children under `TAG SPENDING`; two under `TAG MINTING` | `PURP006` at the tag |
| C-3 | `FILLER` + optional datum; one child under `TAG MINTING`; no children | compile; verdicts as the design states |
| C-4 | `Constr 1 [I 0]` as the datum Maybe, at `-O 0`, default and `-O 3`, item read or not read | reject (before: accept) |
| C-5 | `ctx`, `CTX`, `v3txInfo`, `v3redeemer` in a no-purpose program | compile error with file, line and column |
| C-5 | a no-purpose program that declares its own `CTX` and `V3-LIMIT` | compiles; verdict follows its own values |

No regression found:

- Fixture copy: all verdict rows (6 purposes, 13 malformed envelopes per
  purpose, 14 datum and reference shapes) equal the rows before the fix-up.
  Cost on the accepting path is unchanged (25,030,723 CPU, 89,504 mem).
- 375 programs that had base bytes at the lane head: 373 still have them. The
  other two are `test/contracts/nested_fields_test.cabol` and
  `optimization_test.cabol` (see below). The 6 no-purpose programs: same
  bytes as at the lane head.
- Corpus (153 files; CU-229 not run): no file went from compiling to failing.
  137 compile (134 before): CU-050, CU-056 and CU-132 are new. 96 files
  changed bytes: 95 have `OPTIONAL` under a purpose tag (C-4), and CU-063 has
  qualified reads (C-1). On 18 contexts per changed file, lane head against
  fix: 1,726 of 1,728 pairs are equal in verdict and in cost. The two that
  differ are CU-011 on a malformed Nothing (accept to reject, as C-4 wants)
  and its cost on a valid Nothing (+390,482 CPU, +1,533 mem). Limit: the
  standard context reaches an accepting path in only 7 of the 96 files.
- Golden UPLC gate: 9 pass, 88 fail, 18 skip; the same result per file as at
  the lane head. Locked fixture: `cabol parse` exit 0, `cabol compile` gives
  `PURP001` and `PURP002` as before.
- Tests: I ran `test_ep_purpose` (40 tests), `test_features` (44) and
  `test_qr_route_landing` (26): all OK. The two edited existing tests gained
  one `FILLER` line each; no assertion changed. Full suite: from the agent's
  dune log of 02:40, after the last code commit: 62 suites OK, 1 FAILED (the
  Blaster Lean source pin, which predates the lane), 2,337 tests. I did not
  run the full suite again.

For the user (new with the fix-up):

- **C-1 also corrects older text.** A read such as `AMOUNT OF BACKUP`, where
  `BACKUP` is a group below the 01 level, did not resolve at base.
  `nested_fields_test.cabol` from the base compiler rejects every datum; from
  the fixed compiler it gives the right verdict on four datums. I did not
  evaluate `optimization_test.cabol`. CU-063 rejects every input by design.
- **`PURP006` is a new diagnostic code** (child count of a purpose-tagged
  script-info group). It follows the locked design; no corpus file triggers it.
- CU-050, CU-056 and CU-132 compile now. Nobody evaluated their scripts.
- An ambiguous qualification takes the first matching declaration without a
  diagnostic. The bare name has the same rule.
- An undeclared name in a no-purpose program that is not ledger-shaped gives
  `[BE-CPS-WF] Free variable in CPS (compiler bug)`. The base compiler gives
  the same message.
