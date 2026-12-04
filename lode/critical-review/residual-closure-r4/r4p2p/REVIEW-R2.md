verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r4 R4P2P round-2 focused re-review, fresh context)
date: 2026-10-13
lane: R4P2P — pascard parameterization re-expression, revise round
worktree: `/Users/angerman/Projects/zw3rk/cabol-r4p2p-res01`, branch
`family/r4p2p-res01`; round-1 review commit `93541194f`, fix commit
`395123f5b` (exactly one commit beyond it — verified from `git log`;
both anchors present as the ask stated).

## Verdict summary

The fix is exactly what the round-1 revision asked, at every site, and
every claim in the corrected text reproduced under my own runs. F1: the
CU-201 blocker history now states ONE standing R1 blocker (the 64-hex
TxId decoder at 37:37) plus the honest retired-at-R3 history of the
mint-view parse refusal, consistently across the dispositions JSON note,
report §2a (with an inline correction marker reversing the round-1
text), report finding 4 (rewritten), the unit LIMITATIONS bullet tail,
and a new VERIFICATION provenance line — and the corrected history
matches the ledger's own record (R1 note names two blockers; the
`diagnostic` field is `36:39: [PASC-E2001]`; the R3-exit update says
"this row's named R3 blocker is retired") and my route run (exit 1,
first-and-only error `37:37 [PASC-P5-E010]`, zero E2001 — line 36
parses). F2: the mesh-edge disclosure is in report §1 with the edge
named, both dossier quotes verified against DESIGN-REVIEW.md, the ~14
further accepted units listed and all 14 verified pascard-`accepted` in
the ledger by my own run, CU-021's quoted bullet confirmed verbatim,
materiality bounded, and the item-3 sharpening scope explicitly deferred
to the controller with a three-point justification and the bounded
follow-up list named. The diff is documentation-only (4 files: 3 .md +
the dispositions JSON; zero artifact/src/test bytes; the CU-201 artifact
diff vs the dispatch base is 0 lines), and the fix-scope gates re-ran
clean in this session: build `-j 1` exit 0, pascard sweep HOLD 154 /
IMPROVE 0 / REGRESS 0, the five fixture pins byte-identical to the §7
record, and the dispositions contract re-validated after the note edit
(read-only replication of `apply-dispositions.py`'s validation loop:
0 errors, `valid dispositions: 2 (accepted 0, recorded-gap 2)`).

## F1 — CU-201 blocker history (round-1 finding, MEDIUM): FIXED

Sites checked at the fix HEAD, each read in full:

- `lanes/R4P2P-dispositions.json:6` — the note now reads "Blocker
  history: ONE R1 blocker stands — the TxId decoder ... The other R1
  blocker, the no-operand mint-view parse refusal [PASC-E2001], was
  retired at R3 — the ledger's own R3-exit update (2026-10-12) ... 'this
  row's named R3 blocker is retired'. Route re-measured this session
  confirms it: line 36's `require Context.Tx.MintsExactlyOne();` now
  parses and the first-and-only error is PASC-P5-E010 ... at 37:37 — the
  first-error class moved past the retired blocker (R1 recorded
  PASC-E2001 at 36:39; not the same refusal class, not site drift)."
- `lanes/R4P2P-REPORT.md:191-212` (§2a) — the route quote plus an inline
  "**Correction (R4-P2 revise round, mandatory):**" block that quotes
  the round-1 text and reverses it ("that history is FALSE"), then
  states the true two-blocker/one-retired history and "ONE R1 blocker
  stands: the TxId decoder".
- `lanes/R4P2P-REPORT.md:395-405` (finding 4) — rewritten as "CU-201
  blocker history — corrected at the revise round (reverses the round-1
  text ...)": "the ledger's 36:39 record is PASC-E2001 ... not
  PASC-P5-E010 — the classes differ".
- `examples/.../CU-201-nft-mint/LIMITATIONS.md:60` — bullet tail now
  "the row remains recorded-gap on its ONE standing R1 blocker — the
  64-hex TxId decoder at 37:37 ... The other R1 blocker, the mint-view
  parse refusal (PASC-E2001 at 36:39), was retired at R3 ... (corrected
  at the R4-P2 revise round; the round-1 refresh wrongly said 'two R1
  blockers')."
- `examples/.../CU-201-nft-mint/VERIFICATION.md:51` — a new provenance
  line recording the correction and that the artifact stays untouched
  (consistent with the lane's write law).

Ground truth I verified myself:

- Ledger row (pascard, `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`):
  the R1 P1 note names exactly two blocking forms — (1) the no-operand
  mint-view `require ... MintsExactlyOne();` refusing at parse
  [PASC-E2001], (2) the TxId decoder [PASC-P5-E010]; the `diagnostic`
  field is `CU-201-nft-mint.pascard:36:39: error: [PASC-E2001] syntax
  error...`; and the row's own R3-exit update (2026-10-12) says "the
  purpose wave landed (KRD-27/KRD-28 mint+governance combinators...) —
  this row's named R3 blocker is retired". The corrected text matches
  this record at every point, including the verbatim retirement quote.
- My route run (worktree, `DUNE_CACHE=enabled direnv exec . dune exec
  pascard -- parse examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard`):
  exit 1, output exactly one error line — `37:37: error: [PASC-P5-E010]
  quoted authority TxId must be exactly 64 hexadecimal characters (32
  bytes)`; `grep -c E2001` → 0. Line 36 is `require
  Context.Tx.MintsExactlyOne();` and line 37 col 37 is the `"abc123"`
  quoted TxId (read from the artifact). The corrected note's claim is
  the actual behavior: first-and-only error P5-E010 at 37:37, line 36
  parses, class changed E2001@36:39 → P5-E010@37:37.
- No stale claim survives: grep for "Both R1 blockers | same refusal
  class | site drift" over the four fix-touched files finds matches
  only inside quoted-and-reversed correction text (REPORT.md:196-199,
  :396-399) and inside the dispositions note's explicit negation "not
  the same refusal class, not site drift".

## F2 — SS1 mesh-edge disclosure (round-1 finding, MEDIUM): FIXED

`lanes/R4P2P-REPORT.md:119-160` (§1) now carries the disclosure; the §1
headline was also softened from "exactly 6" to "6 bullets in 6 units
under this lane's datum-home sort — the narrow end of the defensible
mesh", and finding 3 (:386-394) was revised to match. I verified every
factual anchor of the disclosure:

- The edge is named precisely: bullets naming the placeholder device
  (56-zero const, 64-hex/64-zero TxId) that cite `PAS-21(3)` in parens
  form or mention relocation/datum — sorted datum-home by the lane's
  mesh, placeholder-home under the dossier's plain reading.
- Both dossier quotes are real: the homes table row "WS / const
  placeholder (VALUE SPACES, 56-zero, 64-hex) ... fail-closed until
  deployment substitutes — the class a real carrier unlocks" is at
  `R4-parameterization-design/DESIGN-REVIEW.md:88` (§1a), and the
  placeholder-as-ALTERNATIVE-branch text is at `DESIGN-REVIEW.md:39-46`
  (§0, item 5 — the "§0.5" cite): "relocate to the decoded datum by
  default; where that changes the policy, use the language's
  disclosed-placeholder alternative".
- The 14 named units (CU-021, CU-008, CU-051, CU-053, CU-061, CU-092,
  CU-103, CU-143, CU-161, CU-162, CU-165, CU-166, CU-203, CU-232) — I
  read all 14 pascard rows from the ledger myself: all 14 `accepted`
  (none non-accepted). The report's "all 14 verified pascard-accepted in
  the ledger this round" claim is TRUE.
- CU-021's quoted example is verbatim at
  `examples/.../CU-021-cardano-foundation-template-htlc-aiken/LIMITATIONS.md:89`
  ("56-zero const secret: PaymentKeyHash placeholder (PAS-21(3)/CU-019
  route) ... datum relocation was rejected"), and CU-021 is untouched by
  the lane (`git diff --name-only 483e2800d..395123f5b --
  examples/.../CU-021-cardano-foundation-template-htlc-aiken/` → 0
  files).
- The reviewer's re-derivation numbers (27/23 loose, 9/8
  relocation-cite, vs the report's 6/6) are correctly attributed to the
  round-1 review, and the materiality statement (both recorded-gap rows
  outside the class under EVERY variant; CU-201 gates zero
  parameter-subject bullets at base; CU-012's bullet is
  contract-param-remainder) matches round-1's own bounded finding.
- The deferral the round-1 instruction offered as the alternative to
  sharpening is explicit and justified: the item-3 scope question is
  handed to the controller with three reasons (the WO's derived row list
  IS the narrow reading's list, so the scope ruling belongs above the
  lane; round-1 sharpenings were per-row verified while 14 new bullet
  edits in a docs-only revise round would ship unreviewed text; the
  R1-era wording is truthful). I spot-checked reason 3 on 8 of the 14
  units: none mention PAS-26 at all (0 occurrences each), so their
  R1-era wording makes no claim about the landed channel — deferral
  records no falsehood. "If the controller rules the wide reading, the
  14 named units are the bounded follow-up list" — the follow-up list
  the ask required is present.

## Documentation-only verification

- `git diff --name-only 93541194f..395123f5b` → exactly 4 files:
  `CU-201-nft-mint/LIMITATIONS.md`, `CU-201-nft-mint/VERIFICATION.md`,
  `lanes/R4P2P-REPORT.md`, `lanes/R4P2P-dispositions.json`. The only
  non-.md file is the lane dispositions JSON.
- `git diff 93541194f..395123f5b -- src test` → 0 lines; `git diff
  483e2800d..395123f5b -- <CU-201 artifact>.pascard` → 0 lines
  (artifact untouched since the dispatch base). Zero artifact/src/test
  bytes changed by the fix.
- The dispositions JSON changed (the F1 note edit), so I re-validated
  its contract read-only (replicating `apply-dispositions.py` lines
  62-124 against the real ledger; the writer itself was NOT executed —
  the ledger is controller-owned): JSON array; 2 entries; all of
  unit_id/artifact/disposition/note/provenance non-empty; dispositions
  terminal; no bare honest-residual marker (note lengths 1865/1107);
  artifacts normalize to ledger keys; unit_ids match the ledger rows;
  both rows flippable recorded-gap (53 flippable rows corpus-wide);
  no duplicates — `valid dispositions: 2 (accepted 0, recorded-gap 2)`,
  matching the report's §5a record exactly.

## Gates re-run this session (fix scope: docs-only → build + sweep + pins)

All commands run inside the worktree (via `zsh -c 'cd <worktree> && …'`
after I found the harness shell would not change its own cwd — see
limitations). Build serialized per the scheduling law.

1. Build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` →
   ```
   ... Run 'make help' for available build targets
   build exit: 0
   ```
2. Route (the F1 subject): `DUNE_CACHE=enabled direnv exec . dune exec
   pascard -- parse examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard`
   →
   ```
   route exit: 1
   examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard:37:37: error: [PASC-P5-E010] quoted authority TxId must be exactly 64 hexadecimal characters (32 bytes)
   error lines: 1   E2001 count: 0
   ```
3. Sweep (the round-1 dossier's exact invocation):
   `DUNE_CACHE=enabled direnv exec . python3 scripts/test/family/route_sweep.py --langs pascard --out /tmp/r4p2p-r2-sweep-pascard.jsonl`
   →
   ```
   … 100/154 (HOLD 100 IMPROVE 0 REGRESS 0)
   sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
     pascard   HOLD 154  IMPROVE   0  REGRESS   0
   ```
   0 REGRESS — matches the report §5a record.
4. Fixture pins (`shasum -a 256` on the five locked_fc01 fixtures):
   ```
   e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  test/family/locked_fc01/family_vesting_claim.cabol
   3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  test/family/locked_fc01/family_vesting_claim.pascard
   964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  test/family/locked_fc01/family_vesting_claim.abas
   ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  test/family/locked_fc01/family_vesting_claim.karda
   a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  test/family/locked_fc01/family_vesting_claim.clog
   ```
   Byte-identical to the report §7 record (all five).

## Round-1 items not re-litigated

- F3/F4 (reg-c07 lexer-columns flake; Equivalence Tests:3 randomized
  flake) were ruled CONTROLLER findings at round 1 with "no lane
  action"; the fix correctly leaves them to the controller record. Not
  re-run here; nothing in the fix touches executable inputs, so the
  round-1 base-identity argument stands (the fix diff is 4 docs files).
- The full-suite failure-set gate was NOT re-run in this round: the
  revise scope for a docs-only diff is build + sweep + pins (report
  §5a, and the ask's fix-scope list), and the fix diff contains zero
  executable inputs — the round-1 forced-run record (0 NEW persistent
  signatures, 17/17 base) remains the record for the identical binary
  set. Recorded as a gap below, not as a run.

## Not run / limitations of this review

- Full-suite `--force` failure-set gate: not re-run (see above).
- The SS1 mesh re-derivation itself: not re-derived from scratch. I
  verified the disclosure's anchors (dossier quotes, 14 ledger states,
  CU-021 base text, round-1's own numbers as attributed) rather than
  re-running the classifier; round-1's re-derivation is the record.
- Shell mechanics disclosure: my first several build invocations
  accidentally executed in the controller checkout because the harness
  shell ignored my `cd` prefixes (no edits were made anywhere outside
  this dossier; the controller tree was only read/no-op-built). Every
  command whose output is cited above ran inside
  `/Users/angerman/Projects/zw3rk/cabol-r4p2p-res01` via an explicit
  nested `zsh -c 'cd … && …'`, verified by pwd inside the subshell.
- apply-dispositions.py itself was not executed (it writes the
  controller-owned ledger); its validation loop was replicated
  read-only, same posture as round 1.
