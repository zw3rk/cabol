verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review, round 1, 2026-10-15. Reviewer assignment: user, 2026-10-13.
Author: grok-4.7. Controller: Claude. Scope is exactly
`git diff 965e9d0d7..4fb335b015fbe96825e87258c41f2777e23f718e`
(`family/register-renumber`). This includes `eddb16ad9`, the tool/note fixes,
and `4fb335b01`. The worktree was clean before this review.

The mapping, headings, provenance placement, Python gate, and CLI safeguards
pass. Seven rewritten occurrences need correction: two point to the wrong
rule, and five alter historical numbering checks. Two clear citations in the
current registers also need updating. No compiler behavior or diagnostic text
changed in this diff.

## Findings

### F1 — Two later campaign lane names cause wrong entry attribution

- `lode/language-family/residual-closure-2026-10-05/lanes/MA-REPORT.md:308`:
  restore `ABA-47` to **ABA-25**. This sentence specifies absent-asset quantity
  zero and the non-negative AT_LEAST bound law, documented by the keeper at
  `lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md:450`
  (especially :461–463), not the COMPUTE arithmetic rule at :717.
  Base blame and `git log -S ABA-25` identify `b6a781990796`, whose subject is
  `residual-closure(R3/MA): lane report — minting boundary shipped ...`,
  not the earlier gap-closure M-A arithmetic lane. The current register's
  corresponding sentence at `sections/adabasic.md:1072` correctly keeps ABA-25.
- `lode/language-family/residual-closure-2026-10-05/lanes/MK-REPORT.md:261`:
  restore `KRD-42` to **KRD-21**. The sentence describes spending own-reference
  resolution for `derive_own_policy`, exactly the own-script identity rule at
  `lode/language-family/corpus-translation-2026-09-17/sections/karda.md:554`
  (especially :568–576). KRD-42 at :733 governs integer arithmetic.
  Base blame and `git log -S KRD-21` identify `385b6127c053`, subject
  `residual-closure(R3-MK): lane report — minting policy leg + combinator ...`.

`scripts/test/family/register_collision_renumber.py:480`–498 accepts these
later campaign subject tokens as ownership evidence for the earlier entries.
The author's report records `subject=M-A` and `subject=M-K`; the independent
base reproduction produces both incorrect writes. Commit lane spelling alone
is not certain attribution when campaigns reuse the spelling.

Required tool correction: these two original citations must remain ABA-25 and
KRD-21, or be reported undecidable without being rewritten. Add focused
regressions using these original sentences and actual blame subjects. This is
a correction to the one-shot tool's existing attribution, not a request for a
new attribution framework.

### F2 — Preserve the literal numbers in five historical verification claims

These occurrences describe what a reviewer checked in an old register, rather
than directing a reader to today's renamed entry. Restore only the altered
number at each location:

| HEAD file:line | Current → original literal | Base blame commit |
| --- | --- | --- |
| lode/critical-review/gap-closure-w2/sc/REVIEW.md:47 | CBL-54 → CBL-31 | 2393f705e971 |
| lode/critical-review/gap-closure-w2/ma/REVIEW.md:173 | ABA-47 → ABA-25 | a49a5aef2566 |
| lode/critical-review/gap-closure-w2/da/REVIEW.md:135 | ABA-45 → ABA-25 | eadcc42f93fb |
| lode/critical-review/gap-closure-w2/mc/REVIEW.md:170 | CBL-53 → CBL-31 | 02e78c033d85 |
| lode/critical-review/gap-closure-w2/ta/REVIEW.md:154 | ABA-46 → ABA-25 | fae2b259d0c9 |

The three AdaBasic reviews explicitly say the checked register ends at ABA-24
and justify the proposed number from that fact. The M-C review checks numbering
after CBL-30 against its old last heading. Those checks cannot establish that
45/46/47 or 53 was the next number. The S-C review specifically verified the
absence of CBL-31 at `ac04a625e`; substituting CBL-54 changes the recorded check
and disconnects it from the following CBL-31 collision discussion. It does not
establish that the original reviewer checked CBL-54.

I read the base versions and their blamed commits. Independently reading the
registers at `ac04a625e` confirms highest headings CBL-30 and ABA-24. All four
M-A/D-A/M-C/T-A dossiers name that review base. Evidence is in
`historical-literal-checks.txt` and `historical-bases.txt` in the probe directory.
Prevent the one-shot tool from reapplying these five changes; add focused
regressions for these historical numeric checks. This restores assertions
modified by this lane. It does not ask to renumber unchanged historical records.

### F3 — Two reported undecidables are clear references in current registers

| HEAD file:line | Required replacement | Meaning and history |
| --- | --- | --- |
| lode/language-family/corpus-translation-2026-09-17/sections/pascard.md:752 | PAS-22 → PAS-33 | Typed `Context.Redeemer.Tag` / `IntField(n)` / `BytesField(n)` reads, not value/token predicates. Base :750 is blamed to `0c8c3dc17a56`; the incorporated R-P proposal at `gap-closure-2026-10-03/lanes/RP-REPORT.md:433`, introduced by `2e068b6f5cc0`, has the same sentence and was correctly rewritten to PAS-33. |
| lode/language-family/corpus-translation-2026-09-17/sections/karda.md:827 | KRD-21 → KRD-42 | The sentence explicitly contrasts q-surface addition with the canonical-route **arithmetic** law. Base blame is `23cf25885d6c`; the corresponding Q-R report at `gap-closure-2026-10-03/lanes/QRkarda-REPORT.md:263`, introduced by `ca172cc13263`, explicitly names M-K and was correctly rewritten to KRD-42. |

A reader following the remaining old numbers now reaches the value predicate
rule or own-script identity rule, respectively. These are current style-guide
rules despite their dated campaign directory. Hand-correct the two citations;
no broader historical rewrite is requested.

## Exact revision list

1. Restore the two keeper references in F1.
2. Restore the five original historical numeric literals in F2.
3. Update the two current register citations in F3.
4. Correct the one-shot attribution so it does not reproduce the seven wrong
   writes, with focused regression cases for those original lines/subjects.
5. Run `make test-register-numbers` and demonstrate the corrected dry run/apply
   remains idempotent on a clean copy. Do not rerun compiler builds for these
   citation-only corrections.

No new numbering scheme, historical citation sweep, or general-purpose tool
features are required. The original applying-run counts in DEBT may remain as
historical counts; a new applying run must not be described with invented counts.

## Mapping and heading checks — PASS

I independently enumerated the base headings and compared their full heading
text against HEAD, allowing only the number and the following provenance note
to differ. The keeper is the first physical entry in each collision set.
The base maxima are CBL-50, ABA-44, KRD-39, PAS-32, CLG-38; every fresh id was
absent from that register's base primary headings. The final Python uniqueness
check passes, including the entries landed before this lane.

All register paths below are under
`lode/language-family/corpus-translation-2026-09-17/sections/`.

| Register | Keeper, HEAD heading line | Renumbered entries, HEAD heading lines |
| --- | --- | --- |
| cabol.md | VC CBL-31:409 | I-C CBL-51:533; T-C CBL-52:594; M-C CBL-53:648; S-C CBL-54:704; D-S CBL-55:746 |
| adabasic.md | VA ABA-25:450 | D-A ABA-45:603; T-A ABA-46:667; M-A ABA-47:717 |
| karda.md, old KRD-20 | VK KRD-20:382 | D-K KRD-40:612; T-K KRD-41:683 |
| karda.md, old KRD-21 | I-K KRD-21:554 | M-K KRD-42:733 |
| pascard.md | VP PAS-22:558 | R-P PAS-33:691; M-P PAS-34:976 |

All 13 headings retain their complete original heading text. Each has exactly
one note. Bold headings place
` (renumbered from ID on 2026-10-14, ruling 12)` after their closing `**`,
including wrapped and quoted headings. PAS-33's ATX heading uses a separate
italic paragraph, `*Renumbered from PAS-22 on 2026-10-14 (ruling 12).*`.
The two forms are consistent with the controller's requested placement.
Every collision-note lane/title pointer names the actual heading line at HEAD,
including PAS-34:976. The notes remain explicitly dated collision catalogues;
their old catalogue numbers are intentionally unchanged.
`mapping_check.py` / `mapping-independent.txt` contain the independent probe.

## Rewritten citation/history sample

I read the text and base blame for 34 distinct rewritten occurrences, including
six in `src/` or `test/`, across all five old numbers. I used
`git log -S <old-number> 965e9d0d7 -- <file>` to cross-check their history;
a merge subject alone was not treated as proof of meaning. I also inspected
the complete 129-write inventory and the expanded JSON citation contexts.
The table records my decisions. File lines are HEAD lines; the PAS arithmetic
amendment moved from base :968 to HEAD :970. Evidence:
`sample-history.txt`, `pickaxe-history.txt`, `samples.json`,
`all-rewrite-context.txt`, and the F2 history files.

| # | HEAD file:line | Base blame | Independent decision |
| --- | --- | --- | --- |
| W1 | lode/critical-review/gap-closure-w2/sc/REVIEW.md:47 | 2393f705e971 | F2: literal check of old CBL-31; restore it |
| W2 | lode/language-family/residual-closure-2026-10-05/lanes/MA-REPORT.md:308 | b6a781990796 | F1: ABA-25 absent-asset/non-negative bound law; restore keeper |
| W3 | lode/language-family/residual-closure-2026-10-05/lanes/MK-REPORT.md:261 | 385b6127c053 | F1: KRD-21 own-reference resolution; restore keeper |
| W4 | lode/language-family/residual-closure-2026-10-05/lanes/K2-REPORT.md:50 | 2831b088ba82 | PASS: KRD-41, validity endpoint views and upper fences |
| W5 | lode/language-family/residual-closure-2026-10-05/lanes/K2-REPORT.md:81 | 2831b088ba82 | PASS: KRD-41, validity endpoint views and upper fences |
| W6 | lode/language-family/gap-closure-2026-10-03/lanes/MP-REPORT.md:273 | fc0abd17465d | PASS: PAS-34, integer arithmetic in >= operands |
| W7 | lode/language-family/gap-closure-2026-10-03/lanes/MC-REPORT.md:358 | ba11a0ecc6a5 | PASS: CBL-53, COMPUTE / multiply / MOD law |
| W8 | lode/language-family/gap-closure-2026-10-03/lanes/DA-REPORT.md:272 | 8740c1f5b14c | PASS: ABA-45, continuation output-datum reads |
| W9 | lode/language-family/gap-closure-2026-10-03/lanes/TC-REPORT.md:270 | ff9936a4fc2b | PASS: CBL-52, upper-bound fences |
| W10 | lode/language-family/gap-closure-2026-10-03/lanes/TC-REPORT.md:349 | ff9936a4fc2b | PASS: CBL-52, upper-bound fences |
| W11 | lode/language-family/gap-closure-2026-10-03/lanes/DK-REPORT.md:329 | 168dd6f9fd48 | PASS: KRD-40, datum_tag_at / datum_field_at |
| W12 | lode/language-family/gap-closure-2026-10-03/lanes/DS-REPORT.md:401 | 7eb1f2b5b855 | PASS: CBL-55, datum-schema module resolution |
| W13 | lode/language-family/gap-closure-2026-10-03/lanes/IC-REPORT.md:251 | 3ca1546a4b09 | PASS: CBL-51, own-script identity |
| W14 | lode/language-family/gap-closure-2026-10-03/lanes/IC-REPORT.md:257 | 3ca1546a4b09 | PASS: CBL-51, own-script identity |
| W15 | lode/language-family/gap-closure-2026-10-03/lanes/IC-REPORT.md:264 | 3ca1546a4b09 | PASS: CBL-51, own-script identity |
| W16 | lode/language-family/gap-closure-2026-10-03/lanes/TK-REPORT.md:15 | 71c00213face | PASS: KRD-41, validity endpoint views and upper fences |
| W17 | lode/language-family/gap-closure-2026-10-03/lanes/TK-REPORT.md:68 | 71c00213face | PASS: KRD-41, validity endpoint views and upper fences |
| W18 | lode/language-family/gap-closure-2026-10-03/lanes/RP-REPORT.md:51 | 47df2b947ac7 | PASS: PAS-33, typed redeemer payload reads |
| W19 | lode/language-family/gap-closure-2026-10-03/lanes/RP-REPORT.md:433 | 2e068b6f5cc0 | PASS: PAS-33, typed redeemer payload reads |
| W20 | lode/language-family/gap-closure-2026-10-03/lanes/MA-REPORT.md:457 | 4f43dc6a805a | PASS: ABA-47, typed COMPUTE arithmetic |
| W21 | lode/language-family/gap-closure-2026-10-03/lanes/MK-REPORT.md:495 | 0aaaf64fd262 | PASS: KRD-42, canonical integer arithmetic |
| W22 | lode/language-family/gap-closure-2026-10-03/lanes/QRkarda-REPORT.md:263 | ca172cc13263 | PASS: KRD-42, canonical integer arithmetic |
| W23 | lode/language-family/gap-closure-2026-10-03/lanes/TA-REPORT.md:310 | b57254bd977f | PASS: ABA-46, ValidityEnd upper fences |
| W24 | lode/language-family/corpus-translation-2026-09-17/sections/pascard.md:970 | 996b18dc7077 | PASS: PAS-34, integer arithmetic in >= operands |
| W25 | test/test_qr_route_landing.ml:725 | a766d15b423b | PASS: CBL-52, upper-bound fences |
| W26 | test/test_qr_route_landing.ml:873 | 79f0a5e4866a | PASS: CBL-53, COMPUTE / multiply / MOD law |
| W27 | test/karda/test_karda_count_route.ml:295 | 470c742fd506 | PASS: KRD-41, validity endpoint views and upper fences |
| W28 | src/parser/lexer.mll:219 | 70bf57bc0477 | PASS: CBL-53, COMPUTE / multiply / MOD law |
| W29 | src/parser/parser.mly:2727 | a766d15b423b | PASS: CBL-52, upper-bound fences |
| W30 | lode/critical-review/gap-closure-w2/ma/REVIEW.md:173 | a49a5aef2566 | F2: old-register next-number check; restore literal ABA-25 |
| W31 | lode/critical-review/gap-closure-w2/da/REVIEW.md:135 | eadcc42f93fb | F2: old-register next-number check; restore literal ABA-25 |
| W32 | lode/critical-review/gap-closure-w2/mc/REVIEW.md:170 | 02e78c033d85 | F2: old-register next-number check; restore literal CBL-31 |
| W33 | lode/critical-review/gap-closure-w2/ta/REVIEW.md:154 | fae2b259d0c9 | F2: old-register next-number check; restore literal ABA-25 |
| W34 | src/karda/value_view.ml:1357 | 7bcd84d3f944 | PASS: controller hand rewrite to KRD-41; NegInf upper endpoint makes every fence FALSE |

For `test/karda/test_karda_count_route.ml:295`, I inspected the actual body:
it counts `tx[`validity;`from]`, not `to`. KRD-41 explicitly describes the
checked-view idiom for **both** validity endpoints, with lower-endpoint
references to KRD-06/KRD-09 (:684–690). The new citation is a valid reference
to that endpoint-view description; the test still asserts scalar traversal
refusal. It does not assert the upper-endpoint infinity law for `from`.

## Fifteen kept citations — PASS

These are samples from the author's 42 explicit KEEP decisions, separate from
the ten live undecidable hand decisions below. Their text still means the
keeper. Base blame and pickaxe evidence were independently collected.

| # | File:line (unchanged) | Base blame | Independent meaning |
| --- | --- | --- | --- |
| K1 | lode/language-family/residual-closure-2026-10-05/lanes/R4MO-REPORT.md:96 | e59ebbb48d52 | KRD-20: TxInfo value views; reads, absent quantities, value-domain traversals |
| K2 | lode/language-family/residual-closure-2026-10-05/lanes/R4RI-REPORT.md:377 | 7ce6963e5eab | CBL-31: CALL value/presence/count probes |
| K3 | lode/language-family/residual-closure-2026-10-05/lanes/R4PI-REPORT.md:22 | 4cd0b2c403bb | CBL-31: CALL value/presence/count probes |
| K4 | lode/language-family/gap-closure-2026-10-03/lanes/VC-REPORT.md:453 | 7f9879c59c2d | CBL-31: CALL value/presence/count probes |
| K5 | lode/language-family/gap-closure-2026-10-03/lanes/IA-REPORT.md:338 | cc22fc928888 | ABA-25: typed value predicate operands and REQUIRE placement |
| K6 | lode/language-family/gap-closure-2026-10-03/lanes/IA-REPORT.md:358 | cc22fc928888 | ABA-25: typed value predicate operands and REQUIRE placement |
| K7 | lode/language-family/gap-closure-2026-10-03/lanes/VP-REPORT.md:351 | 89ce904e9477 | PAS-22: Value/token predicate family |
| K8 | lode/language-family/gap-closure-2026-10-03/lanes/IK-REPORT.md:365 | 76c2974a869b | KRD-21: context-derived own-script identity in value views |
| K9 | lode/language-family/gap-closure-2026-10-03/lanes/IK-REPORT.md:371 | 76c2974a869b | KRD-21: context-derived own-script identity in value views |
| K10 | lode/language-family/gap-closure-2026-10-03/lanes/VA-REPORT.md:260 | 90203619c6c2 | ABA-25: typed value predicate operands and REQUIRE placement |
| K11 | lode/language-family/gap-closure-2026-10-03/lanes/QRkarda-REPORT.md:234 | ca172cc13263 | KRD-20: TxInfo value views; reads, absent quantities, value-domain traversals |
| K12 | lode/language-family/gap-closure-2026-10-03/lanes/VK-REPORT.md:311 | 241fc2611920 | KRD-20: TxInfo value views; reads, absent quantities, value-domain traversals |
| K13 | lode/language-family/corpus-translation-2026-09-17/sections/pascard.md:558 | 0c8c3dc17a56 | PAS-22: Value/token predicate family |
| K14 | lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md:446 | 0c8c3dc17a56 | ABA-25: typed value predicate operands and REQUIRE placement |
| K15 | lode/language-family/corpus-translation-2026-09-17/sections/cabol.md:1893 | 9a899e465bdf | CBL-31: CALL value/presence/count probes |

## Ten live src/test undecidable decisions — PASS

Nine correctly retain the keeper. The tenth is the controller's correct
KRD-41 hand rewrite in `eddb16ad9`. I read each sentence, its surrounding code
or test, the keeper/new rule text, and its base blame/history.

| File:line | Base blame | Decision and meaning |
| --- | --- | --- |
| test/test_call_cps.ml:9231 | c25e3ef7f4bd | Keep CBL-31: empty-policy/empty-name lovelace convention for positional CALL probes |
| test/karda/test_karda_mint_view_route.ml:337 | c665e67e6930 | Keep KRD-20: an integer value view is a read, not a fold |
| test/karda/test_karda_mint_view_route.ml:361 | c665e67e6930 | Keep KRD-20: absent minted asset reads zero |
| src/cps/transform.ml:3563 | d111dfd9be92 | Keep CBL-31: contrast keyed entry-count probes with total list counts |
| src/cps/transform.ml:3633 | befcaf40ff9e | Keep CBL-31: presence-before-amount CALL probe convention |
| src/karda/locked_check.ml:236 | dea5ffdc9394 | Keep KRD-20: even-length hex token-name identity law |
| src/karda/locked_check.ml:265 | dea5ffdc9394 | Keep KRD-20: the same token-name law in a diagnostic string; string unchanged |
| src/karda/value_view.ml:1357 | 7bcd84d3f944 | Change KRD-20 to KRD-41: NegInf upper endpoint FALSE arm, review F2 |
| src/karda/locked_emit.ml:906 | dea5ffdc9394 | Keep KRD-20: absent assets read zero in mint value lookup |
| src/karda/locked_surface.ml:38 | c665e67e6930 | Keep KRD-20: absent assets read zero; integer value view |

## Remaining undecidables and DEBT

The applying report really contains 230 undecidable occurrences: 207 under
`lode/`, 13 under corpus examples, seven in `src/`, and three in `test/`.
These are applying-run classifications, not 230 inherently unknowable meanings.
After the controller's KRD-41 hand correction, **229 of those original
occurrences remain on their old number**. A new scan has different KEEP counts
because blame/heading evidence changes after applying; it is not a recount of
the original run.

Leaving genuinely uncertain citations untouched obeys ruling 12. Dated review,
lane-report, proposal-staging and disposition records may keep the original
numbers. Several remaining value-law references are clear and already point
to their keepers, including the examples' CBL-31 probes and the current
registers' ABA-25/PAS-22 value families and KRD-20 value views. Collision
catalogues and old next-number preparations are historical descriptions, not
instructions to substitute a single new rule number. The stage ledger's
`lode/language-family/RESIDUAL-CLOSURE-STATUS.md:268` describes the prior N-3
merge and its then-recorded collisions; I do not request a rewrite of that
historical stage result. The two misleading **current rule** references found
among the undecidables are listed exhaustively in F3. I checked the current
register context for all 42 of their reported undecidable occurrences.

`lode/DEBT.md:921`–925 accurately records that the heading collisions were
removed and the original applying run counted 401/129/230/42. I reproduced
those counts from base. The dated CLOSED item is true about register-number
uniqueness. It must not be used as evidence that all rewritten citations are
correct; F1–F3 prevent accepting the complete renumbering lane. Its counts
explicitly refer to the applying run and need not be falsified to describe
later hand corrections. No independent DEBT count correction is required.

## Tool, tests, and source text

- `make test-register-numbers`, with `PYTHONDONTWRITEBYTECODE=1` and the
  temporary directory placed under the probes: **PASS**, 24 unit tests,
  all five registers free of duplicate primary rule numbers.
- `NotePlacement` tests at
  `scripts/test/family/test_register_collision_renumber.py:448` cover a
  three-line bold heading, a wrapped blockquote, an ATX italic paragraph,
  and a citation after an inline note. The existing single-line bold tests
  and checker restatement test also pass. Scanner exemptions at
  `scripts/test/family/register_collision_renumber.py:639`–650 exclude
  the note paragraph/span rather than suppressing other citations on the line.
- `reproduce.py` copies the 103 affected citation/register files from
  `965e9d0d7` into the allowed probe directory and uses a separate probe git
  repository with read-only access to the original objects/history. Actual CLI
  default: no writes. `--apply` without `--yes`: exit 1, no writes.
  `--apply --yes`: exit 0 and the expected changes. A second apply: exit 0,
  **all 103 files byte-identical**, rewritten=0. First apply independently
  reproduced found=401, rewritten=129, undecidable=230, kept=42.
- The reproduced final five register files match HEAD byte-for-byte. Across
  the 103 files, only DEBT's later closure edit and the controller's
  `src/karda/value_view.ml:1357` hand edit differ from that reproduction.
- A direct HEAD dry run stopped with exit 1 when `git blame` encountered
  untracked `_build/default/src/cps/transform.ml` (blame exit 128), matching
  the author's recorded environment limitation. I did not remove generated
  files or change the tool. `head_check.py` instead ran the actual CLI on a
  clean HEAD copy of the same 103 files: dry run and `--apply --yes` both
  passed with no byte changes, found=271, rewritten=0, undecidable=228,
  kept=43. No broader untracked-file feature is requested for this one-shot tool.
- The complete `src/` diff changes only comments at `src/parser/lexer.mll:219`,
  `src/parser/parser.mly:2727`, and `src/karda/value_view.ml:1357`.
  **Changed diagnostics/strings: none. Changed executable behavior: none.**
  The two edited test files also change only comments. A separate nested
  OCaml-comment stripping comparison confirms every one of the five changed
  src/test files is identical outside comments. The KRD-20 diagnostic at
  `src/karda/locked_check.ml:265` is unchanged and correctly means the keeper;
  there is no changed diagnostic text requiring a test-pin decision.

## Evidence and limits

Probe directory:
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/renumber-probes/`.
The Python probe entry points are `reproduce.py`, `head_check.py`,
`mapping_check.py`, and `history_samples.py`; their text/JSON/stdout files
retain the results and exact git-history contexts. `exact.diff` retains the
reviewed diff. Each Python entry point was run with
`PYTHONDONTWRITEBYTECODE=1 python3 <probe-directory>/<entry-point>` from this
worktree. History queries used `git blame --line-porcelain -L N,N 965e9d0d7
-- FILE` and `git log --format='%h %s' -S OLD_ID 965e9d0d7 -- FILE`.

I read the author evidence (`mapping.md`, `apply.txt`, `undecidable.txt`,
`sweep.stdout`, and coverage outputs) and the ends of `renumber-run.log` and
`renumber-fix1-run.log`. The author sweep records 775 HOLD / 0 REGRESS and the
coverage audit/generated checks record PASS; these are **author evidence**,
not rerun runtime qualification by this reviewer.

I did not run dune, lake, a compiler build, an evaluator, a corpus sweep,
or full semantic suites, as instructed. I did not independently blame every
one of the 129 rewritten occurrences; the 34-case history sample above is the
explicit attribution check. No claim is made that leaving a historical
citation unchanged proves its original semantics. No compiler/runtime
conformance claim is inferred merely from the sweep's HOLD status.
Only this dossier and probe files were written. No implementation, status,
source, test, or author-evidence files were modified. No commit or push.
