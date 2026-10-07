verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r1 lane review, fresh context)

Lane L2B (cardalog CLOG-E3009 ×2, WO-L2b) reviewed at worktree
`/Users/angerman/Projects/zw3rk/cabol-l2b-res01`, branch `family/l2b-res01`,
range `c28eeb4ee044e34706779015c5a73eda0e7ca6da..HEAD` (3 commits:
4c2b861b3, c5aa66c7f, 19b1e24b1). Every check below was run by me in this
session at lane HEAD unless marked otherwise.

## Findings

No blocking findings. Three minor findings:

1. **[minor] Report's checker-law line citation is imprecise.**
   `L2B-REPORT.md:42` cites `src/cardalog/locked_surface.ml:1104-1108` for
   "a declared `::in` argument must be bound before its goal". That range is
   arity/import-signature handling inside `check_arguments`; the actual
   In-not-bound `CLOG-E3009` emission is at
   `src/cardalog/locked_surface.ml:1055-1062`, and the `LOut`-binds-variable
   behavior at `:1066`. The law itself is real and behaves exactly as the
   report describes (verified by reading the source and by the reproduced
   diagnostics below) — only the line range is off. The companion citation
   (`:1022-1119` for the first-error fold short-circuit) is accurate
   (`List.fold_left` with `let*` short-circuit at `:1038-1044`).

2. **[minor] The full-test-gate "IDENTICAL-SET" claim reproduces only after
   the COMMON-LAWS flake discriminator.** My full `DUNE_CACHE=enabled
   direnv exec . dune test -j 1` run (exit 1, as expected at this HEAD)
   produced 18 failure signatures: the 17 recorded in
   `residual-closure-2026-10-05/base-test-failures.txt` plus
   `flagship-envelope:12` ("validated Flat runner" —
   `test/pascard/test_flagship_envelope.ml:560`, log shows "validator
   timeout", a pluc timing test). A targeted rerun (`dune runtest -j 1
   test/pascard`) did NOT reproduce it (remaining signatures exactly
   `flagship-envelope:5`, `pascard-pc03-installed-api:0`, `threshold-v2:15`
   — all in the base record), so it is a discriminated flake per COMMON-LAWS
   ("one rerun discriminates flakes"), not a persistent new signature. There
   is no causal path from this lane's cardalog-artifact-only diff (zero
   source, zero pascard changes) to a pascard pluc timeout. The worker's
   claim stands; the flake is environmental and worth knowing about.

3. **[minor] Loose span phrasing in the CU-212 dispositions note.**
   `L2B-dispositions.json:13` says "refund (262) and settle
   (262/281-equivalents)". The report's own spans (`L2B-REPORT.md:24`,
   ":262 and :279/:281") are correct against the base file (base CU-212:
   `escrow_buyer(Buyer)` before `tx_signer` at 262/263 refund; 279-282
   settle — verified by grep on the base artifact). The JSON note's phrasing
   is garbled but its substance (refund and settle carried the same
   fresh-key shape behind the first error) is true.

## Dimension A — law compliance (PASS)

- Diff touches ONLY: the two owned `.clog` artifacts, their units'
  `VERIFICATION.md` (provenance under `## R1 L2B provenance` — CU-136
  VERIFICATION.md:44-47, CU-212 VERIFICATION.md:44-47), CU-136's
  `LIMITATIONS.md` (append-only R1 note resolving its own recorded
  uncertainty 3), `lanes/L2B-REPORT.md`, `lanes/L2B-dispositions.json`.
  All are WO-L2b ACL-sanctioned. Zero changes under `src/`, `test/`, any
  other unit, any controller-owned file. `git diff --stat` over the range:
  7 files, 286 insertions(+), 11 deletions(-). The 516 accepted rows are
  untouched (no other corpus artifacts appear in the diff).
- Fixture pins unchanged and routes PASS (run by me):
  `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c
  family_vesting_claim.cabol`,
  `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196
  family_vesting_claim.pascard`,
  `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9
  family_vesting_claim.abas`,
  `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153
  family_vesting_claim.karda`,
  `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5
  family_vesting_claim.clog` — identical to the report's record;
  `git status --porcelain test/family/locked_fc01/` empty. Route exits:
  `cabol parse` 0, `pascard parse` 0, `adabasic parse` 0, `karda check` 0,
  `cardalog check` 0. (One reviewer-side stumble, disclosed: my first
  adabasic invocation used a wrong executable name `abas` — "Program 'abas'
  not found" — corrected to `adabasic`, exit 0.)
- No attribution trailers: `git log --format` over the range greps clean for
  co-authored/generated-by/assisted-by. No push: the repo has no remotes
  configured and no `origin/family/l2b-res01` exists. Working tree clean.

## Dimension B — terminal-state correctness (PASS, 2/2 accepted)

Base refusals reproduced by me on `git show c28eeb4ee:<artifact>` copies
(exit 1 both), with located diagnostics matching the WO row table and the
dispositions notes verbatim:

- CU-136: `CLOG-E3009: ...cu136.clog:184:34-184:52: In argument 1 of
  \`campaign_collection_deadline\` is not bound before this goal (variable
  \`CollectionDeadline\`)`
- CU-212: `CLOG-E3009: ...cu212.clog:242:19-242:25: In argument 1 of
  \`escrow_seller\` is not bound before this goal (variable \`Seller\`)`

At HEAD, `DUNE_CACHE=enabled direnv exec . dune exec cardalog -- check`
exits 0 on both, rendering `cardalog.locked.manifest.v1` (CU-136:
clauses 6, entry_clauses 2, exports campaign_spend/1; CU-212: clauses 10,
entry_clauses 3, exports escrow_spend/1 — matching the report's manifests).

**Semantic-intent preservation (the forced-flip test):**

- CU-136: the non-comment diff is EXACTLY two declaration flips
  (`campaign_deadline/1` and `campaign_collection_deadline/1`,
  `integer, in` → `integer, out`, .clog:151 and :154); everything else is
  comment text. Both relations are clauseless (manifest clauses:6 = 2 tag
  facts + 2 dispatch clauses + 2 entry clauses — no deadline facts exist),
  so an out-producer with zero facts fails exactly as an in-test with zero
  facts: the recorded reject-all net relation is unchanged. No validation
  logic was deleted — the deadline comparisons are all retained and now
  mode-legal (`From >= CollectionDeadline` .clog:189, `From >= Deadline`
  .clog:211, `collection_window_upper_honoured(TxInfo, CollectionDeadline)`
  .clog:213 consumes the out-bound variable after its producer .clog:212,
  matching the checker's LOut-binds law at locked_surface.ml:1066).
  `campaign_owner/1` correctly stays `::in` (.clog:148), filtering the
  `tx_signer`-bound `Owner` (.clog:207-208). This is the class card's
  sanctioned producer spelling — the class card's own accepted-form example
  is literally `campaign_collection_deadline(posix_time::out)`, and CLG-21's
  DON'T names "the CU-136/CU-212 class — CLOG-E3009; declare the producer
  `::out`, LD-D3" (sections/cardalog.md, CLG-21 row, verified by reading the
  register).
- CU-212: pure conjunction reorders in three entry-clause bodies
  (accept .clog:245-246, refund .clog:265-266, settle .clog:282-285) —
  `tx_signer(TxInfo, Key)` now precedes `escrow_seller(Key)`/
  `escrow_buyer(Key)`. The file contains no `not/`, `\+`, or `->`
  constructs (grep clean), so every body is a conjunction of positive
  semidet goals and reordering is semantics-preserving both declaratively
  and procedurally. All filters and signature checks are retained — nothing
  was deleted; declared modes unchanged (::in filters at .clog:205/:208,
  matching the header's "buyer and seller facts filter a bound key (in)"
  story at .clog:176-182, which the code now agrees with). This is the
  class card's second sanctioned fix ("bind the variable from the context
  head before the goal"). Clause counts confirm the relations remain
  clauseless (10 clauses = 4 tag facts + 3 dispatch + 3 entry).

Provenance notes present under the lane-keyed heading `## R1 L2B
provenance` in both units' VERIFICATION.md. Dispositions file matches the
report and the diff exactly: 2 rows, both `accepted`, both re-expressed in
the diff, no touched row missing.

## Dimension C — implementation correctness (PASS by scope)

Artifact-only lane: no compiler surface changed (verified — zero diffs
under `src/`), so the fail-closed/diagnostic laws have no new scope, as
the report states (WO-L2b ACL: "artifact-only rows need neither"). The one
implementation claim the report makes — that the mode checker correctly
refuses In-not-bound and that both refusals were true positives — I
verified in source (`src/cardalog/locked_surface.ml:1055-1066`) and by
reproduction (base diagnostics above).

## Dimension D — test quality + honesty (PASS)

- Language-scoped suite run by me: `DUNE_CACHE=enabled direnv exec . dune
  test -j 1 test/cardalog` → exit 0 (tail: direnv banner, no failures).
- Route sweep run by me: `python3 scripts/test/family/route_sweep.py
  --langs cardalog --out /tmp/l2b-review-sweep.jsonl` → `sweep: 154 rows
  HOLD 152 IMPROVE 2 REGRESS 0; cardalog HOLD 152 IMPROVE 2 REGRESS 0`;
  the 2 IMPROVE rows verified per-row in the JSONL to be exactly CU-136 and
  CU-212. Matches the report verbatim.
- Full serialized suite run by me (see finding 2): 17/17 base signatures
  reproduce, no persistent new signature; one discriminated flake.
- Report and dispositions are present, complete, and internally consistent
  with the diff; admitted scope (no new surface → no new value-level tests)
  is genuinely true, not a hidden limitation. REGISTER PROPOSAL present
  with a route-verified DO module and a DON'T with reproduced diagnostics
  (the E3009 messages in the proposal match the checker's actual emission
  format at locked_surface.ml:1049/1059/1148).

## Checks run (commands + outcomes)

1. `git -C …cabol-l2b-res01 log --oneline c28eeb4ee..HEAD` → 3 lane commits.
2. `git diff --stat` and full `git diff` over the range → 7 ACL files only.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,
   pascard,abas,karda,clog}` → digests above, identical to report; dir clean.
4. Five fixture routes (`dune exec <lang> -- <verb> …`) → all exit 0.
5. `dune exec cardalog -- check` on both artifacts at HEAD → exit 0, both
   manifests rendered and matching the report.
6. `git show c28eeb4ee:<artifact>` + `dune exec cardalog -- check` on both
   base copies → exit 1 with the located E3009 spans quoted above.
7. `grep -n` + reads of both artifacts (declarations, call sites, clause
   bodies, header comments) → semantic-preservation analysis above.
8. `sed -n`/`grep -n E3009 src/cardalog/locked_surface.ml` → mode law at
   1046-1067; comparison-operand law at 1148-1152.
9. `awk '/### CLG-21/,/### CLG-22/' sections/cardalog.md` → DON'T names
   this exact class; class-card extraction from residuals-report.html →
   both sanctioned fixes named, accepted-form example is the ::out producer.
10. `dune test -j 1 test/cardalog` → exit 0.
11. `route_sweep.py --langs cardalog` → 154 rows, IMPROVE 2 (the lane's),
    REGRESS 0.
12. Full `dune test -j 1` → exit 1; signature extraction + `comm` vs
    base-test-failures.txt → 17/17 base, +flagship-envelope:12; rerun
    `dune runtest -j 1 test/pascard` → flake gone, 3 base signatures remain.
13. `git remote -v` / `git branch -r` → no remotes, no pushed branch;
    `git status --porcelain` → clean; base is ancestor of HEAD.

## Verdict rationale

Both rows reached the `accepted` terminal state through exactly the two
register/class-card-sanctioned re-expressions, with semantic intent
preserved (all validation logic retained, clauseless reject-all postures
unchanged, pure conjunction reorders only), all gates reproducing under my
own runs (fixtures byte-frozen and routing, sweep 0 REGRESS with exactly
the two expected IMPROVE rows, scoped tests green, full suite at the base
failure set after one flake discrimination), and honest, complete reporting.
The three minor findings above are citation/phrasing imprecision and an
environmental flake note — none affects the terminal states or the ledger
flip the controller will apply.
