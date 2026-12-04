# RESIDUAL-CLOSURE 2026-10-05 — Lane MP report (pascard minting — era-clause mint-view forms per PAS-11)

Lane: MP · worktree `cabol-mp-res01` · branch `family/mp-res01` · base =
controller HEAD at dispatch `b23ed9314` (>= the R2-exit `5fde2b05d`,
includes WO-R3-MP). Common laws (`work-orders/COMMON-LAWS.md`) +
WO-R3-MP followed; every check below was run in this worktree at the
recorded commits during this lane. No coverage rows are owned this wave
— per the WO the dispositions file is N/A.

## Summary

Pascard's MINTING purpose closes to a terminal state on the compiler
surface: the era-clause (locked-grammar, Menhir) route now carries the
register's mint-view legs — the no-operand dotted require
`Context.Tx.MintsExactlyOne();` (a production shape the route did not
have at all: P1's finding 3) and the dotted pinned-input twin
`Context.Tx.AuthoritySpent("<64-hex>", <index>);` — each per-form gated
fail-closed on the declared purpose (PASC-E2330, located), with the
exactly-64-hex TxId decode law enforced at parse (PASC-P5-E010,
located — the same law the Canonical_v2 route already enforced). The
lowering reuses the proven backend minting fragments
(`Residual_sc_fragment.minting_exactly_one_token` /
`minting_authority_input_spent`), so identity stays context-only
(FAM-2): both legs read the own policy id from ScriptInfo's Minting
variant (`Constr 0 [PolicyId]`) and the minted Value from `TxInfo`
field 4; the artifact embeds no policy bytes (pinned by test). A
spending-purpose (or any foreign/absent purpose) program using a mint
view refuses located; a minting program using `SignedBy` stays
lattice-sanctioned (the plan-level purpose gate governs compilability
exactly as before).

One evidenced defect-fix flip is included (see "Evidenced flip"): the
Minting-plan purpose law. Before this lane, a DECLARED `purpose
minting` program with the legacy `require-mints-one` legs was refused
by the generic plan gate (`canonical residual Cardano predicates
require effective purpose Some Spending` — written for spending-shaped
plans) while the SAME legs with NO purpose line compiled — the wrong
way round for a minting validator. The gate is now Minting-plan-aware;
no test pinned the old refusal (grepped; the pinned datum-bound case is
untouched and still refuses).

## Routes and spans of the change (root-cause trace)

- Route owner selection: `src/pascard/product_compile.ml:619-664`
  (`select_current_route` — `plutus v3` / `with…as…do` /
  `params … : ScriptContext` tokens → `Route_script_record` = the Menhir
  locked-grammar owner; everything else → Canonical_v2). P1 measured the
  split live: FC04 (no era clause) exit 0, CU-201 (era clause) exit 1.
- The era-clause hole: `src/pascard/parser.mly` dotted require
  productions all demanded operands (`Context.Tx.SignedBy(<op>)`,
  `Context.Validity.StartsAtOrAfter(<int>)`,
  `Context.Tx.ValuePaidToAtLeast(<ident>,<int>)`,
  `Context.Tx.SignerCountAtLeast(<int>,<idents>)`,
  `<Ctx>.Datum.<field>` twin); there was no no-operand dotted
  production and no quoted-TxId production, so the register's PAS-11
  legs refused `[PASC-E2001]` at parse (CU-201 at 36:39/37:37).
- Lowering target: `Ast.cardano_predicate` → `Lower.cardano_plan` →
  `Lower.Minting { authority; mints_one }`
  (`src/pascard/lower.ml:1030-1040` region — "minting predicates
  compose with each other only") →
  `Cabol_backend.Residual_sc_pred.compile_minting_legs`
  (`src/backend/residual_sc_pred.ml:1283`) → the S-02 Guard_minting
  fragments. The fragments already implement the whole policy leg
  (own-policy walk, exactly-one token, quantity 1, authority input
  spent exactly once at the pinned index) — the missing piece was
  purely the surface (grammar + gating), so no backend/fragment code
  changed.
- Purpose gate hole: `product_compile.ml` planned-purpose gate
  (`canonical residual Cardano predicates require effective purpose
  Some Spending`) refused the declared-minting Minting plan while the
  fragment guard is Guard_minting — measured live at base:
  `plutus v3 / purpose minting / require-mints-one` → exit 1
  `[PC-LOWER]`; the same source without the purpose line → exit 0.

## New surface forms (semantics table)

| Form (era-clause route, Menhir owner) | Gate | Lowers to | Concrete semantics (value-level, V3 fixtures) |
|---|---|---|---|
| `require Context.Tx.MintsExactlyOne();` | `purpose minting` declared, else located `PASC-E2330` at the leg; record surface refuses located (shell 4 is the minting shell) | `Cardano_mints_one` → `Lower.Minting{mints_one=true}` | Accepts iff ScriptInfo's own policy mints exactly one token of quantity 1; rejects qty 2, two token names, absent own policy; foreign policies alongside do not constrain the own policy; Spending ScriptInfo fails the Guard_minting at runtime |
| `require Context.Tx.AuthoritySpent("<64-hex>", <index>);` | same purpose gate; TxId decodes at parse — exactly 64 hex (32 bytes) else located `PASC-P5-E010` at the literal | `Cardano_authority_txid { tx_id = decoded 32 bytes; index }` → `Lower.Minting{authority=Some …}` | Accepts iff the pinned `TxOutRef(txid, index)` is among `TxInfo.inputs` exactly once; rejects wrong index, missing input; composes with MintsExactlyOne (the FC04 one-shot idiom) |
| unknown dotted no-operand path `Context.Tx.<Other>()` | located `PASC-E2308` naming the sanctioned form | — | refused (fail-closed; the route has exactly one sanctioned no-operand form) |
| unknown dotted quoted-TxId path `Context.Tx.<Other>("…", n)` | located `PASC-E2308` | — | refused |

Grammar additive-only proof: menhir conflict census at base vs change —
`16 states / 26 shift-reduce conflicts` BOTH; the `.conflicts` files are
byte-identical modulo state renumbering (`diff` normalized on
`state [0-9]*` → empty). The new productions match only token sequences
that previously failed (`LPAREN RPAREN`, `LPAREN STRING COMMA INT
RPAREN` — disjoint first sets from every existing dotted production),
so no existing program's parse shape moved (the sweep agrees: 154 rows,
0 REGRESS).

## Evidenced flip (recorded honestly, reviewable)

`plutus v3 / purpose minting / params Context / require-mints-one` (the
legacy spelling of the same legs):

- at base: `pascard compile` → exit 1, `[PC-LOWER] PasCard lower:
  canonical residual Cardano predicates require effective purpose Some
  Spending` (probed live before the change; no test pins it — grep over
  `test/` for the message and for `purpose minting` + Minting-plan
  mixes found only the datum-bound case, which is a different plan and
  still refuses);
- at HEAD: compiles to the same Minting-guarded artifact the undeclared
  spelling always produced, and `test_r3_mint_views` pins the flip with
  value-level evals (accept singleton / reject qty 2).

Rationale: the WO's law is "wrong-purpose rejects located" — the
declared-minting refusal was the wrong-purpose law inverted (it refused
the sanctioned direction). The undeclared-purpose teaching posture
(pinned by `test_adv0821_s2` on the line-oriented route) is unchanged
and re-pinned on this route: no purpose line + mints-one still compiles.

*(R3 fix-round correction — the sentence this replaces, "Declared
non-minting purposes keep refusing — now by the minting law with the
minting message (same direction, sharper text; pinned)", was FALSE for
the Spending case; corrected per the round-1 review,
`lode/critical-review/residual-closure-r3/mp/REVIEW.md` finding 1.)*
Declared non-minting purposes are a SECOND capability flip, the OPPOSITE
direction (a hole closed, not a refusal kept): at base `b23ed9314` the
declared-SPENDING legacy spelling (`purpose spending` +
`require-mints-one`) COMPILED — exit 0, an 11159-byte artifact
byte-identical to the undeclared spelling's (measured at base by the
round-1 reviewer, dossier finding 1 + check 13) — because the base
planned-purpose gate refused only non-Spending effective purposes and
passed a Spending declaration straight through: a wrong-purpose
acceptance hole (a Spending-declared source shipped a Minting-guarded
validator). This lane CLOSES the hole: the same source now refuses with
the minting-law message (PC-LOWER, pinned by
`test_declared_spending_legacy_mints_refused`), and the new dotted
mint-view forms refuse at parse with located `PASC-E2330` (pinned by
`test_wrong_purpose_located`). The closure is the WO-mandated
fail-closed direction (`WO-R3-MP.md:23-24`).

## Value-level test evidence (new `test/pascard/test_r3_mint_views.ml`)

12 OUnit cases, all through the public route
(`Cabol_pascard.Pascard.compile_source` → Menhir owner) and evaluated on
concrete `Cabol_kernel.Sc_fixture` V3 contexts (`Eval_reference`), plus
located-diagnostic pins:

```
$ OUNIT_RUNNER=sequential ./_build/default/test/pascard/test_r3_mint_views.exe
Ran: 12 tests in: 0.01 seconds.
OK
```

- `era mints-one value-level` — shell-4 (`plutus v3 / purpose minting /
  params Context`) program: own-policy singleton accept; qty-2 reject;
  two-token reject; absent own policy reject; foreign-policy-extra
  accept; alternate ScriptInfo policy accept (FAM-2 — identity from
  context); artifact embeds NO current/alternate policy digest; spending
  context runtime-rejects (Guard_minting).
- `era authority+mints idiom value-level` — the full FC04 idiom under
  the era clause: accept at (txid, 0); wrong index reject; missing
  input reject; spending context reject; artifact embeds the decoded
  TxId payload.
- Located pins: E2330 at the leg for `purpose spending` (line 6) and
  for no purpose line (line 5); E2330 for the record-surface spelling
  (`params Context: ScriptContext`, line 7) naming shell 4; E2308 for
  unknown no-operand and quoted-TxId dotted paths; PASC-P5-E010 at the
  literal for the short TxId (the exact CU-201 class) and a non-hex 64.
- Lattice stability: `SignedBy` under `purpose minting` produces NO
  parse-class refusal (lattice-sanctioned) and the unchanged PC-LOWER
  Spending-gate message is the refusal; undeclared legacy mints-one
  still compiles (adv0821 posture re-pinned on this route); declared
  spending + legacy mints-one refuses with the minting-law message
  — *(R3 fix-round correction: not "still refuses" — at base this
  COMPILED (the wrong-purpose acceptance hole this lane closed); see the
  "Evidenced flip" correction and the fix-round section below)*.

Live CLI route probes at HEAD (real commands):

```
$ dune exec -- pascard parse /tmp/mp-probe-mint-shell4.pascard     # shell 4 + MintsExactlyOne()
params: [Context] / body: [require-cardano; accept]  → exit 0
$ dune exec -- pascard compile /tmp/mp-probe-mint-shell4.pascard -o /tmp/mp-mint.uplc
stamp=[RESIDUAL-SC] ok  → exit 0 (11159-byte artifact)
$ dune exec -- pascard parse /tmp/mp-probe-wrong-purpose.pascard   # purpose spending + MintsExactlyOne()
:6:11: error: [PASC-E2330] Context.Tx.MintsExactlyOne() states a minting policy leg,
but the declared purpose is Spending; mint views are minting-only …  → exit 1
$ dune exec -- pascard parse examples/.../CU-201-nft-mint.pascard
:37:37: error: [PASC-P5-E010] quoted authority TxId must be exactly 64 hexadecimal
characters (32 bytes)  → exit 1
```

## Test gates (real tails, this worktree)

- Build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- Forced pascard subtree: `OUNIT_RUNNER=sequential DUNE_CACHE=enabled
  direnv exec . dune build -j 1 '@test/pascard/runtest' --force` →
  **64 runners, 61 OK**; the only failures are exactly the 3 recorded
  pascard base signatures (`flagship-envelope:5`, `threshold-v2:15`,
  `pascard-pc03-installed-api:0`) — 0 NEW. The runner count moved 63→64
  because the new test suite joined the subtree (VP-lane precedent).
  `pascard-pc03-installed-api:0` (the PC-03 CMI-digest pin) is a
  PRE-EXISTING base signature; this lane's interface addition
  (`Cardano_authority_txid`) changes the digest it reports but the
  signature set is unchanged.
- Full-suite failure-set gate: `DUNE_CACHE=enabled direnv exec . dune
  test -j 1 --force` (everything re-ran live — the cache-mask class
  does not apply to a forced run) → **394 runners, 385 OK**, 19
  captured failure signatures. 17 are exactly the
  `base-test-failures.txt` record (`comm`-clean: no signature outside
  base besides the two below). The two extra signatures,
  `driver-d2:36` ("release identity and residue guards") and
  `driver-d2:37` ("unsafe outputs fail closed"), are route-timeout
  flakes — the log shows `route-timeout: r000: route exceeded 1.000
  seconds` under full-suite forced load, and neither test body relates
  to pascard. One-rerun discrimination per the gate law: the smallest
  affected gate re-ran alone,
  `OUNIT_RUNNER=sequential DUNE_CACHE=enabled direnv exec . dune build
  -j 1 '@test/family_driver/runtest' --force` → **27/27 OK, exit 0,
  zero failure signatures** (and visibly faster: 16.41s vs 30.99s under
  load). No assertion was weakened; the timing bound re-ran as-is.
  Final failure set = the 17 base signatures, **0 NEW**.

## Route sweep

`python3 scripts/test/family/route_sweep.py --langs pascard` →
**154 rows, HOLD 154, IMPROVE 0, REGRESS 0, sweep exit 0.**

Posture notes: CU-201-nft-mint (pascard) stays exit 1 → HOLD
(recorded-gap; its second blocker — the 3-byte source TxId — is now
named precisely by the PASC-P5-E010 decode refusal at 37:37 instead of
the syntax class E2001; the row's own recorded posture (preserve
verbatim, never pad) keeps it refused, per PAS-11's amendment). The
154-row denominator is expected HOLD (0 REGRESS): shell-2 minting rows
(CU-108/CU-104/CU-095) route to Canonical_v2 and are untouched; CU-084
is `purpose spending` shell 4 and spells no mint view.

## Fixture pin check

Before == after, byte-identical (`diff` of the two `shasum -a 256`
captures is empty):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Five locked-fixture route exits **0 before and 0 after**
(pascard/cabol/adabasic `parse`, karda/cardalog `check`), and the
route-register control FC04 port (Canonical_v2) still parses exit 0.

## Uncertainties / findings

1. **Whole-suite scope of this lane's surface change:** the grammar and
   the plan-purpose gate live under `src/pascard/` only. The full-suite
   forced gate (every language's tests re-ran) reproduces exactly the
   base failure set — no sibling-language behavior moved.
2. Menhir S/R conflicts: the grammar already carried 16
   conflict-states / 26 arbitrarily-resolved conflicts at base; my
   productions add none (conflict files identical modulo state
   renumbering). Pre-existing, owned by the grammar's history — not
   touched per additive-only.
2. `MintsAssetAtLeast` is NOT carried to the era-clause route this
   wave. The register's PAS-23 spelling (`Context.Tx.MintsAssetAtLeast(
   Context.OwnHash, Datum.tokenName, 1)`) is a Canonical_v2-route form;
   the era route's fragment family has no at-least-quantity fragment
   and its operand lattice (OwnHash / datum reads) has no era-route
   carrier. Recorded posture: not sanctioned there; the sanctioned
   era-route minting policy is the FC04 one-shot idiom. If R4's
   census classes want it here, it is a new fragment + production pair
   (the plan slot and gating pattern this lane established are the
   template).
3. The era-route Minting plan still refuses composition with
   signer/validity/datum legs at LOWER time (pre-existing
   "minting predicates compose with each other only" law,
   `lower.ml`). The record surface + declared minting purpose with a
   mint view refuses located at parse instead (E2330, names shell 4).
   A minting policy needing a signer leg beyond the authority pin
   remains a recorded gap (the Canonical_v2 route's
   OwnHash/MintsAssetAtLeast family is the sanctioned expresser there).
4. Wrong-purpose location caveat: the parse-time gate reads the
   purpose as soon as the header folds (sanctioned shells state
   `purpose` before the body — PAS-17 fixes the clause order), so the
   refusal is located at the leg. A hybrid file spelling a mint view
   BEFORE its purpose line would dodge the eager gate at parse and be
   caught at the plan gate instead (PC-LOWER, unlocated, same
   direction) — such an order is a PAS-17 hybrid (no sanctioned shell
   spells it).
5. Process note recorded honestly: the eager purpose ref's first
   placement reset it inside `apply_headers`' pre-scan block, which
   runs between the header actions and the body scan — the first live
   probe of a declared-minting program therefore refused with the
   missing-purpose message. Caught immediately by that probe (before
   any gate ran), fixed by moving the reset to `program_prep`'s
   post-header fold (commit `2a629a8b9`). Every gate number in this
   report was measured on the fixed tree; the commit sequence keeps the
   intermediate for review.
6. The dune `test <name>` selector did not recognize the new stanza
   name in isolation (`does not match any known test`); the suite runs
   via the subtree alias (`@test/pascard/runtest`), the direct exe, and
   the full-suite gate. Recorded for whoever writes the next focused
   command.

## REGISTER PROPOSAL

Amendment text for
`lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`
(existing PAS-11 row, superseding the 2026-10-07 amendment's route
split; controller applies — numbering assumes same-stage siblings may
race):

### PAS-11 (amended — mint views on both routes, purpose-gated)

**DO** — spell the FC04 mint idiom (`require
Context.Tx.AuthoritySpent("<64-hex>", <index>);` +
`require Context.Tx.MintsExactlyOne();`) in a `purpose minting` shell
on EITHER route: the no-era Canonical_v2 shells (PAS-17 shells 1–2,
FC04's own shape), or the era-clause shell 4 (`plutus v3` /
`purpose minting` / `params Context`), where both legs now parse and
compile. On the era route `MintsExactlyOne()` is the ONLY no-operand
dotted require, and the quoted TxId decodes at parse (exactly 64 hex =
32 bytes, PASC-P5-E010 — same law as the Canonical_v2 route). Identity
is context-only (FAM-2): both legs read the own policy id from
ScriptInfo's Minting variant and the mint Value from TxInfo; an
artifact carries no policy bytes. A mint view under a declared
non-minting purpose, or with no declared purpose, refuses located
(`PASC-E2330`) at the leg; on the script-argument record surface
(`params <Name>: ScriptContext`) a mint view refuses located too —
shell 4 is the era route's minting shell. A minting program using
`SignedBy` stays lattice-sanctioned; compilability stays with the
plan-level purpose gates.

**DON'T** — a mint view under a foreign or absent `purpose` (E2330);
`Context.Tx.MintsAssetAtLeast(...)` on the era-clause route (recorded:
the era route carries the FC04 idiom only; the at-least family stays
Canonical_v2/PAS-23); and never pad or fabricate the `AuthoritySpent`
TxId to satisfy the exactly-64-hex decode — a source TxId that is not
32 bytes has no honest spelling: preserve it verbatim in the provenance
header, keep the leg spelled, record the gap (the row stays refused —
the refusal now names PASC-P5-E010 at the literal instead of the
PASC-E2001 syntax class).

DO example (era route, shell 4 — parses and compiles):

```pascard
  program FamilyOneShotMint;
  plutus v3
  purpose minting
  params Context
  begin
    require Context.Tx.AuthoritySpent("1111111111111111111111111111111111111111111111111111111111111111", 0);
    require Context.Tx.MintsExactlyOne();
    accept
  end.
```

DON'T counter-example: the same legs under `purpose spending` (or with
the purpose line dropped) refuse `PASC-E2330` at the leg; a short
source TxId (`AuthoritySpent("abc123", 0)`) refuses `PASC-P5-E010` at
the literal — both recorded, never written around.

## R3 FIX ROUND — disclosure corrections per the round-1 review (2026-10-08)

The round-1 review (`lode/critical-review/residual-closure-r3/mp/REVIEW.md`,
verdict **REVISE**, reviewer GLM-5.3, fresh context, 2026-10-08) required
one fix: finding 1, the undisclosed second flip. The round-1 text above
is kept as written; the two spots that carried the false continuity
claim for declared non-minting purposes ("keep refusing" in the
Evidenced-flip section; "still refuses" in the value-level evidence
bullet) are corrected in place with markers. This fix round is
DISCLOSURE-ONLY: no source behavior, test logic/assertion, pin, gate
number, or fixture byte changed — the shipped code was already the
WO-mandated fail-closed direction and is untouched.

**The second flip (dossier finding 1 + check 13; measured at base
`b23ed9314` in a scratch base worktree by the round-1 reviewer):**
`plutus v3 / purpose spending / params Context / require-mints-one` →
**exit 0 at base**, an 11159-byte artifact byte-identical (`cmp` clean
both ways) to the undeclared spelling's artifact and to HEAD's
declared-minting artifact. The base planned-purpose gate
(`effective_purpose ?purpose prog <> Some Spending → refuse`) passed the
Spending declaration straight through, so a Spending-declared source
shipped a Minting-guarded validator — a wrong-purpose acceptance hole.
At HEAD the same source refuses (PC-LOWER, the minting-law message;
pinned by `test_declared_spending_legacy_mints_refused`), and the new
dotted mint-view forms refuse at parse with located `PASC-E2330` (pinned
by `test_wrong_purpose_located`). The lane therefore CLOSED a hole: the
correct record is flip-shaped (accept at base → refuse at HEAD), not
continuity-shaped. The doc comment over
`test_declared_spending_legacy_mints_refused` is corrected the same way
(comment text only; no assertion touched).

Fix-round suite re-run on the final tree (the ask's exact command, this
worktree, serialized):

```
$ DUNE_CACHE=enabled direnv exec . dune test -j 1 test/pascard/
Error: flagship-envelope:5:native artifact and sizes.
Ran: 16 tests in: 6.41 seconds.
FAILED: Cases: 16 Tried: 16 Errors: 0 Failures: 1 Skip:  0 Todo: 0 Timeouts: 0.
Error: threshold-v2:15:v2 size and cost envelopes.
Ran: 19 tests in: 0.48 seconds.
FAILED: Cases: 19 Tried: 19 Errors: 0 Failures: 1 Skip:  0 Todo: 0 Timeouts: 0.
Error: pascard-pc03-installed-api:0:Lower and Pascard CMI digests match approved PC-03.
Ran: 3 tests in: 0.75 seconds.
FAILED: Cases: 3 Tried: 3 Errors: 0 Failures: 1 Skip:  0 Todo: 0 Timeouts: 0.
Ran: 12 tests in: 0.01 seconds.
OK
```

Tail read: the failure set is EXACTLY the 3 recorded pascard base
signatures (`flagship-envelope:5`, `threshold-v2:15`,
`pascard-pc03-installed-api:0`) — 0 NEW, none missing; the
`r3-mint-views` suite is `Ran: 12 tests … OK` (suite exit 1 is those
recorded base failures, unchanged).
