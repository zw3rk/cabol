# RESIDUAL-CLOSURE 2026-10-05 — Lane P1 report (pascard residuals ×2)

Lane: P1 · worktree `cabol-p1-res01` · branch `family/p1-res01` · base =
R0 baseline HEAD `c28eeb4ee`. Rows: CU-201-nft-mint (PASC-E2001, parser
class), CU-012-cardano-foundation-template-crowdfund-sc (PASC-P5-E010,
checker class). Common laws + WO-P1 followed; every check below was run
in this worktree at this HEAD during this lane.

## Summary

Both rows end **`recorded-gap`** with sharpened notes. Zero artifact
bytes changed, zero compiler surface changed: for each row every
sanctioned re-expression shape was measured live and refuses, and both
class cards place the fix outside a pascard lane change (E010 → R4
census classes "aggregates/arithmetic, not a pascard parser change";
E2001 → R3 mint wave plus a controller decision on non-64-hex source
TxId encoding). A forced flip (padding/fabricating the TxId, dropping a
real policy leg, or weakening the goal gate) was considered and
refused; the refusals themselves are the register enforcing itself, so
per the terminal-state law the correct posture is the sharpened
recorded gap.

## Per-row verdicts

### CU-201-nft-mint — PASC-E2001 — `recorded-gap`

Baseline confirmed live: `dune exec pascard -- parse
…/CU-201-nft-mint.pascard` → exit 1, `[PASC-E2001]` at `36:39`
(matches the ledger row exactly).

Two independent blocking forms; flipping requires fixing BOTH:

1. **Era-clause route has no mint-view forms.** The artifact is
   PAS-17 shell 4; its `plutus v3` line routes the file to the
   Menhir (locked-grammar) owner (`src/pascard/product_compile.ml:508-551`,
   `has_plutus` at 512-518). That grammar's dotted
   `require <ctx>.<X>.<Y>(…)` productions all demand operands
   (`src/pascard/parser.mly:3214-3290`), so the no-operand
   `MintsExactlyOne()` form refuses at parse (E2001), and the locked
   parenthesized lattice admits only the two-operand SignedBy /
   StartsAtOrAfter twins (`src/pascard/parser.mly:514`
   `locked_require_stmt`, unknown-locked fail at 641-647). The
   register-sanctioned mint idiom (PAS-11 DO = FC04,
   `examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard:5-6`)
   is a Canonical_v2-route form (`src/pascard/surface_ast.ml:349-365`,
   bridge parse at `src/pascard/surface_bridge.ml:634-647`); measured:
   FC04 (no era clause) **exit 0**, CU-201 (era clause) **exit 1**.
2. **Verbatim pinned TxId vs the exactly-64-hex decode.** The only
   sanctioned re-expression move (drop the era clause → shell 2, where
   `MintsExactlyOne()` is enrolled for the minting purpose —
   `src/pascard/v2_teaching_core.ml:770-780`) was built as a /tmp
   scratch and measured: exit 1,
   `[PASC-P5-E010] quoted authority TxId must be exactly 64 hexadecimal
   characters (32 bytes)` — the decode law is
   `src/pascard/surface_resolve.ml:694-698`
   (`decode_quoted_txid ~hex_len:64`; message from
   `decode_quoted_hex_literal`, ~1637-1641). The source pins a 3-byte
   placeholder `TxId #abc123`; the unit's own recorded posture keeps it
   verbatim ("bytes preserved, not padded or fabricated",
   LIMITATIONS.md pascard section). Zero-padding or otherwise
   fabricating a 64-hex value invents bytes the source does not pin;
   dropping the `AuthoritySpent` leg loses the one-shot property (a
   material weakening, not PAS-19 rung (c) — the leg is a real
   constraint, not a no-op-ish accept). Both are forced flips; not
   taken. The locked twin predicates (the class card's generic
   sanctioned form) are semantically inapplicable: the source has no
   signer, deadline, datum, or output to name.

Unblocked by: **R3 mint wave** (mint + authority views sanctioned under
the era-clause/locked route) **plus** a controller/register decision on
encoding non-64-hex source TxIds (or R4 positional-I/O reference-input
access as an alternative carrier for the pinned-ref leg).

Sharpening vs the old note: the census/class-card text "MintsExactlyOne
has no accepted form until the mint wave (R3)" is route-ambiguous — it
has an accepted form on the no-era Canonical_v2 route **today**
(FC04 measured exit 0). R3 must name its route, and even then the
TxId-encoding decision is a second, independent blocker this lane
verified live.

### CU-012-cardano-foundation-template-crowdfund-sc — PASC-P5-E010 — `recorded-gap`

Baseline confirmed live: `dune exec pascard -- parse
…/CU-012-…pascard` → exit 1, `[PASC-P5-E010] unknown v2 requirement
"Datum"` at `123:13` (matches the ledger; the ledger note field itself
was a truncated dump — the live class is as quoted here).

Blocking form: the **bare two-datum-field integer comparison require**
(`require Datum.<field> >= Datum.<field>` as a policy line). The
Canonical_v2 require-head lattice
(`src/pascard/surface_bridge.ml:532-861`: `v2_context_requirement` plus
the top-level heads and the final fall-through at :861) admits only the
Context predicate families (Tx.{SignedBy, ValuePaidToAtLeast,
AuthoritySpent, MintsExactlyOne, OutputPaysAssetAtLeast,
AssetPaidToAtLeast, OutputPaysLovelaceAtLeast, MintsAssetAtLeast,
SpendsAssetAtLeast, WithdrawsFrom, WithdrawsAtLeast},
Validity.{StartsAtOrAfter, StartsAfter, EndsBefore, EndsAtOrBefore},
Redeemer.{Message, Sha256}), OwnHashIs / RewardCredIs(/PubKey), and
CountUnique(…) >= threshold; any other head refuses. The only sanctioned
`>=` sites are Integer operand/threshold slots inside those predicates
(PAS-22; the M-P amendment sanctions `*`/`div`/`mod` inside those slots
only). Isolation probes (scratch files, this worktree): the same file
shape with a datum field as a predicate operand exits 0
(`require Context.Validity.StartsAfter(Datum.deadline);` → exit 0);
adding `require Datum.totalSum >= Datum.goal;` reproduces the exact
refusal. So the declared fields are readable — the missing capability
is the datum-view comparison itself.

Not a register violation: the W2 senior review sanctioned the line as
disclosed composition (`a6_confirmed: true`, LIMITATIONS.md pascard
section) — the row is route-capability-pending, exactly the
accepted-pending-route material its ledger state records.

Unblocked by: the **R4 census classes (aggregates/arithmetic)** — a
datum-aggregate comparison view; per the class card, "not a pascard
parser change". Dropping the line degrades Withdraw to the CU-011 shape
(the artifact header's own disclosure) — a forced weakening; not taken.

## Semantics table for new forms

None — no surface form was added or changed (the value-level-test law
binds new surface; there is none). Likewise no new refusal was
introduced, so no new located-diagnostic test is due.

## Test evidence (real commands, this worktree)

- Build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → **exit 0**.
- Full suite: `DUNE_CACHE=enabled direnv exec . dune test -j 1` → exit 1
  (expected — the base failure set reproduces); **9 distinct failure
  signatures, all within the 17-signature base record, 0 NEW**:
  `a4g-fc05-residual:12, adabasic-installed-api:{0,1,8},
  flagship-envelope:5, lsp_compile_helper:5,
  pascard-pc03-installed-api:0, test_blaster_theorem_keywords:2,
  threshold-v2:15` (comparison:
  `comm -23 <(my sigs) <(base sigs)` → empty).
  Honest caveat: with `DUNE_CACHE=enabled`, already-passed test actions
  restore from the shared stage-0 cache (cache restores successes;
  failures are never cached and all re-ran live), so the full-suite log
  carries 15 live runner blocks vs the stage-0 capture's 315. The
  language-complete check below force-runs the pascard subtree.
- Forced pascard subtree: `dune test -j 1 test/pascard/ --force` →
  **63 runners, 60 OK**, exactly the 3 recorded pascard base
  signatures (`flagship-envelope:5`, `threshold-v2:15`,
  `pascard-pc03-installed-api:0`); no new failure (VP-lane precedent
  reproduced at the current runner count).
- Row routes (before == after; bytes untouched): CU-201 exit 1
  [PASC-E2001] 36:39; CU-012 exit 1 [PASC-P5-E010] 123:13; FC04
  route-register control exit 0; scratch isolation probes as cited
  above.

## Route sweep

`python3 scripts/test/family/route_sweep.py --langs pascard` →
**154 rows, HOLD 154, IMPROVE 0, REGRESS 0, sweep exit 0**. My two rows
are HOLD (recorded `parse-rejected-route-prelock`, current exit 1 —
unchanged, as a recorded-gap posture requires).

## Fixture pin check

Before == after, byte-identical (verified both ends of the lane):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Five locked-fixture route exits **0 before and 0 after**
(cabol/pascard/adabasic `parse`, karda/cardalog `check`).

## Uncertainties / findings

1. The shared dune cache restores **passed** test actions, so a cache-warm
   `dune test` is much quieter than a cold capture; failures always
   re-run, so the failure-set gate is unaffected — but a lane wanting
   pass-count evidence should force-run its language subtree (as done
   here).
2. Register correction found (folded into the REGISTER PROPOSAL):
   "MintsExactlyOne has no accepted form until the mint wave (R3)" is
   route-ambiguous; it parses+checks on the no-era Canonical_v2 route
   today (FC04, measured exit 0).
3. Mechanically, CU-201's E2001 is also a grammar-shape fact, not only
   a "mint views unexercised" fact: the era-clause route has no
   no-operand dotted require production at all; a future sanctioned
   mint view on that route must add one.
4. Process note recorded honestly: my first locked-fixture exit loop
   mis-substituted the file extension (`family_vesting_claim.adabasic`)
   and produced two spurious exit-1 readings; discarded and re-run with
   explicit per-language commands (all five exit 0). No decision was
   based on the mis-run.

## REGISTER PROPOSAL

Amendment text for
`lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`
(existing row, no new number — avoids the PAS-23/24 numbering races;
controller applies):

### PAS-11 (amended — route split and TxId operand law)

**DO** — spell the FC04 mint idiom (`require
Context.Tx.AuthoritySpent(<64-hex>, <index>);` + `require
Context.Tx.MintsExactlyOne();`) only in files whose shell has **no era
clause** (PAS-17 shells 1–2, Canonical_v2 route, `purpose minting`).
A minting policy needs no `plutus v3` line: FC04 is the exemplar. The
era-clause (locked-grammar) route's require lattice has no mint-view
forms until the mint wave lands; a minting leg spelled there refuses at
parse.

**DON'T** — a mint-view require under an era clause; and never pad or
fabricate the `AuthoritySpent` TxId to satisfy the exactly-64-hex
decode: a source TxId that is not 32 bytes (a placeholder) has no
honest spelling on this surface — preserve it verbatim in the
provenance header, keep the leg spelled in the artifact, and record the
gap (the row stays refused rather than re-pointed at invented bytes).
The one-shot pinned-input leg is never dropped as "fail-open": it is a
real constraint, not a no-op-ish accept (PAS-19).

DO example (`examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard`,
no era clause, parses):

```pascard
  require Context.Tx.AuthoritySpent("1111111111111111111111111111111111111111111111111111111111111111", 0);
  require Context.Tx.MintsExactlyOne();
```

DON'T counter-example: the same legs in an era-clause shell refuse
(`plutus v3` routes to the locked grammar → `[PASC-E2001]`), and
zero-padding a short source TxId
(`AuthoritySpent("000…000abc123", 0)`) fabricates a value the source
does not pin — both recorded, never written.
