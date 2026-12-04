# Lane C2 report — cabol PARSE-041 ×10 (record-level family residuals)

RESIDUAL-CLOSURE-2026-10-05, stage R1. Worktree
`/Users/angerman/Projects/zw3rk/cabol-c2-res01`, branch `family/c2-res01`,
base = R0 baseline `c28eeb4ee`. Lane commits: `3dacbf5a5` (10 artifacts +
10 provenance notes) and the report/dispositions commit. No compiler source
was touched (ACL: artifact re-expression only).

## Summary

All 10 rows ended `accepted`. Every artifact's LINKAGE `SCRIPT-CONTEXT`
record mixed the integer level family `01/02/03/04` (depths 1–4) with
`05`/`06` spellings (depths 5–6). Integer-spelled levels desugar to the
nearest deeper token level (`src/parser/parser.mly`, `qr_int_level_non_01`:
2→Level05, 3→Level10, 4→Level15, **5→Level05, 6→Level10**), so a depth-5
`05` child maps back onto the same numeric family as its depth-2
grandparent's children and the source-expressed nesting (a 04 group
parenting a 05 child) is not representable — `qr_check_level_shape`
(parser.mly:260-300) refuses with a located PARSE-041 instead of building a
silently mis-nested tree. That refusal is correct register behavior
(CBL-33: "the level-number family must stay internally consistent"); the
fix is artifact-side re-expression, which is exactly what this lane did.

## Per-class verdict — CABOL-PARSE-041 (10 rows, parser phase)

All 10 rows `accepted`, none `recorded-gap`. Per row (failing line from the
class card in `lode/language-family/gap-closure-2026-10-03/
residuals-report.html`), all confirmed at the baseline before any edit:

| unit | first PARSE-041 line | re-leveled family | after-route |
|------|----------------------|-------------------|-------------|
| CU-011-cardano-foundation-template-crowdfund-ai | 189 (`05 DONATION`) | 01/05/10/15/20/25 | exit 0 |
| CU-063-zklogin-aiken | 181 (`05 PROOF-PI-A`) | 01/05/10/15/20 | exit 0 |
| CU-085-merkleized-validator | 173 (`05 PAIR-PURPOSE`) | 01/05/10/15/20 | exit 0 |
| CU-094-mesh-marketplace | 121 (`05 SELLER-CREDENTIAL`) | 01/05/10/15/20/25 | exit 0 |
| CU-103-opshin-example-liquidity-pool | 256 (`05 TOKEN-A`) | 01/05/10/15/20/25 | exit 0 |
| CU-105-opshin-example-marketplace | 123 (`05 VENDOR-CREDENTIAL`) | 01/05/10/15/20 | exit 0 |
| CU-118-smart-contracts-for-ai-inference-payments | 243 (`05 NEXT-PAY-TIME`) | 01/05/10/15/20 | exit 0 |
| CU-127-muesliswap-order-book-contracts | 210 (`05 O-CREATOR`) | 01/05/10/15/20 | exit 0 |
| CU-132-cardano-options-catalyst-milestone | 302 (`05 OD-REF-TXID`) | 01/05/10/15/20 | exit 0 |
| CU-234-hebi-example-contracts | 152 (`05 VENDOR-CREDENTIAL`) | 01/05/10/15/20 | exit 0 |

Method (identical for every row): depth-preserving renumber into the
canonical identity family — depth 1→`01`, 2→`05`, 3→`10`, 4→`15`, 5→`20`,
6→`25`. Token levels are identity-mapped (`qr_level_to_int` is the
identity on Level01/05/10/15/20/25), so source level = mapped level for
every entry and the PARSE-041 precondition (source parent ≠ mapped parent)
cannot arise. WORKING-STORAGE records (`01`/`05`) were already canonical
and are untouched; no other record in any of the 10 files uses `02..06`.

### Why this preserves meaning (semantics)

No new surface form was introduced and no grammar or checker was changed —
this lane is artifact re-expression only, so there is no semantics table
for a new form and no new refusal to give a located-diagnostic test. The
meaning-preservation evidence is mechanical instead:

- Byte check: exactly 318 lines changed across the 10 files, and every one
  is a pure level-number rename plus an optional dedent (script-verified
  against `git show HEAD:<artifact>`: old level ∈ 02..06 → new =
  depth-mapped token spelling, remainder of the line byte-identical, new
  indent a prefix of the old). "ALL-OK (total 318)".
- Tree check: for each rewritten SCRIPT-CONTEXT record the parent
  structure (nearest preceding strictly-smaller level, the COBOL rule the
  parser implements) computed from the OLD integer sequence equals the
  parent structure from the NEW canonical sequence, and the entry-name
  sequences are identical. "TREES-IDENTICAL" for all 10 records
  (31/32/30/31/38/29/36/29/43/29 entries). The ADT tree — hence the Data
  nesting the compiler will build — is exactly the tree the source
  integers expressed.
- Column constraint: level numbers only lex as level tokens when they
  START before column 20 (`src/parser/lexer.mll` "01"/"05"/"10"/"15"/
  "20"/"25" rules); past col 19 the lexeme is INTEGER_LITERAL and only
  integers 2..6 are accepted (`qr_int_level_non_01`, else PARSE-042).
  Depth-5 entries already sat at column 20 (offset 19) and tokenize as
  `20`; depth-6 entries sat at offset 22, where a renumbered `25` would
  have become INTEGER_LITERAL 25 and PARSE-042 — those lines were
  dedented to offset 19, and their depth-5 parents to offset 17, keeping
  every level lexeme tokenizable and the visual nesting monotonic.

## Route evidence (real commands, this worktree)

Before (baseline, all 10 rows refused at the class-card lines), e.g.:

```
$ dune exec cabol -- parse examples/corpus-idiomatic/cardano-2026-08-29/CU-011-.../CU-011-....cabol
exit=1
 189 |                    05 DONATION   USAGE DATA TAG 0. *> pair Constr 0
     |                      ^
```

After (all 10 rows):

```
$ dune exec cabol -- parse <artifact>   # ×10
CU-011 exit=0 ... CU-234 exit=0          (all ten exit=0)
```

Full before/after transcripts are in the session log; the sweep JSONL
records the same exits (`current_exit: 0`, verdict IMPROVE for all ten
under worktree-rebased paths — see Sweep).

## Fixture pin check

Before AND after (identical; five locked fixtures byte-frozen):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  test/family/locked_fc01/family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  test/family/locked_fc01/family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  test/family/locked_fc01/family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  test/family/locked_fc01/family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  test/family/locked_fc01/family_vesting_claim.clog
```

Locked-fixture route exits, recorded AFTER (installed binaries; the route
is a pure function of binary × fixture bytes, and neither changed — no
`src/` commit, pins above identical — so the before-state exits are the
same by construction): `cabol parse` 0, `pascard parse` 0, `adabasic
parse` 0, `karda check` 0, `cardalog check` 0 — matching the QR-wave
record in COMMON-LAWS. (First attempt at recording these used a zsh loop
with `set -- $pair`, which does not word-split in zsh and produced bogus
exit 1s; re-run with direct binary invocations as shown. The bogus run was
my harness bug, not route behavior.)

## Sweep

`python3 scripts/test/family/route_sweep.py --langs cabol` (this worktree):

```
sweep: 154 rows  HOLD 147  IMPROVE 7  REGRESS 0
  cabol     HOLD 147  IMPROVE   7  REGRESS   0
```

REGRESS 0 — the lane gate passes. The 7 IMPROVEs are 7 of my 10 rows; the
other 3 (CU-118, CU-127, CU-234) show HOLD because
`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (controller-owned,
not editable in any worktree) records those rows' artifacts with ABSOLUTE
paths into the controller repo `/Users/angerman/Projects/zw3rk/cabol/...`,
so a sweep run anywhere else routes the controller's still-mixed copies.
Re-run with the identical ledger re-based to worktree-relative paths
(temp copy in /tmp; controller ledger untouched):

```
sweep: 154 rows  HOLD 144  IMPROVE 10  REGRESS 0
```

All ten of my rows IMPROVE; the three absolute-path rows parse clean from
this worktree (`current_exit: 0`). After the controller's serial merge the
absolute paths resolve to the fixed content and the plain sweep should
show the same IMPROVE 10.

## Build & test discipline

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` — exit 0 at baseline.
- `DUNE_CACHE=enabled direnv exec . dune test -j 1` — exit 1 with the
  campaign's known-failure set; gate comparison (the lane-merge.sh
  extraction: `^Error: ([^:]+:\d+):` signatures) against
  `base-test-failures.txt`:

```
my run: 17 failing signatures; base set: 17; new: 0
all failing signatures are in the recorded base set
```

  No NEW failing signature → gate passes; no rerun needed (that path only
  triggers on new signatures). Real tail: `Ran: 10 tests in: 0.14 seconds.
  FAILED: Cases: 10 Tried: 10 Errors: 0 Failures: 2 ...` (the `constant
  provenance:6` signature is one of the recorded base failures).

## Uncertainties / findings

1. **Coverage-ledger absolute paths (controller action, not mine).**
   `coverage.jsonl` rows for CU-118 / CU-127 / CU-234 (all five languages)
   carry absolute controller-repo artifact paths; every other row is
   worktree-relative. Effect: any sweep outside the controller repo
   mis-routes those rows to the controller's copies. My dispositions note
   this per row; the controller may want to normalize those paths to
   relative (controller-owned file — I did not touch it).
2. **`05`/`06` are a trap the register only half-pins.** CBL-33 pins
   one-consistent-family (`01/02/03/04` or `01/05/10/15`) and names the
   04-parent/05-child PARSE-041 example, but does not say how a record
   DEEPER than 4 levels must be spelled, nor that integer spellings can
   never extend the 01/02/03/04 family past depth 4 (05/06 desugar
   backwards). This lane's 10 rows are exactly that shape. REGISTER
   PROPOSAL below pins both the deep-family continuation and the col-20
   lexeme rule.
3. **No value-level compile evidence for the rewritten rows.** The lane
   route (per WO + HARNESS) is `parse` exit 0; compilation/lowering of
   these artifacts is R2's business (e.g. CBL-33(a)'s `IS [NOT] OMITTED`
   fail-closed boundary). Tree-identity evidence above shows the parse
   tree is unchanged from the author-expressed shape; I did not run the
   compiler backend on these artifacts and do not claim compile-level
   results.

## REGISTER PROPOSAL (controller applies; numbering assumes races)

**CBL-36 — Deep records continue the canonical family; level numbers are
column-sensitive.** A record deeper than four levels MUST spell its levels
in the canonical identity family continued past 15: `01/05/10/15/20/25`
(depths 1–6; `20`/`25` are real level tokens). The integer spellings
`02..06` cannot express depth ≥ 5: `05`/`06` desugar back onto Level05/
Level10 (the 02/03 token values), so a 04-parented 05 child is refused
with PARSE-041 (CBL-33 stands) and the fix is re-leveling the whole record
into the identity family, never re-nesting. Separately, a level number
lexes as a level token only when it STARTS before column 20 of its line;
past col 19 the lexeme falls through to INTEGER_LITERAL, where only
2–6 are legal (anything else — including `20`/`25` — is refused with a
located PARSE-042). Indent deep records so every level number starts
before col 20 (e.g. cols 17/19 for depth 5/6).

DO (parses exit 0 at HEAD; shape from CU-103 after this lane):

```cobol
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          05 TX-INFO           USAGE DATA TAG 0.
             10 POOL-DATUM     USAGE DATA TAG 0 OPTIONAL.
                15 IM-POOL-PARAMS USAGE DATA TAG 0.
                   20 TOKEN-A     USAGE DATA. *> opaque
                   20 POOL-LP-TOKEN USAGE DATA TAG 0.
                      25 LP-POLICY PIC X(28) USAGE BYTE-STRING.
```

DON'T: extend the 01/02/03/04 integer family with `05`/`06` for deeper
levels (04 parent, 05 child — PARSE-041, located); park a deep level
number at column 20 or beyond (`25` there is INTEGER_LITERAL 25 —
PARSE-042, located); or "fix" either refusal by re-nesting the record —
the tree the source integers express is the contract.

## Deliverables

- `lode/language-family/residual-closure-2026-10-05/lanes/C2-REPORT.md` (this file)
- `lode/language-family/residual-closure-2026-10-05/lanes/C2-dispositions.json`
  (10 rows: 10 accepted, 0 recorded-gap)
- Commit `3dacbf5a5`: the 10 artifacts + 10 `## R1 C2 provenance` notes.
