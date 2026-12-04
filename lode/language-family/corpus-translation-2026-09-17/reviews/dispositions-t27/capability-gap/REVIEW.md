# T-27 Disposition-Set Review — blocker class `capability gap`

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max.
  Review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md). Reviewer is not
  the author of any disposition record.
- **Date:** 2026-09-30. **Campaign base commit:** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (matches `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` `campaign_base_commit`).
- **Scope:** all 3 records with `blocker_class: "capability gap"` in
  `corpus-idiomatic/cardano-2026-08-29/dispositions.jsonl` (CC-0100, CC-0125, CC-0238 — filtered
  myself from the full registry).
- **Corpus:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`
  (read-only; no corpus code executed, per interlock I-5). The five pinned corpus digests in
  `campaign.lock.json` were recomputed this session — **all match**, so the audited corpus is the
  pinned one.

## Verdict table

| contract_id | title | verdict |
|---|---|---|
| CC-0100 | OpShin example — Bitwise operations | **UPHOLD** (one evidence imprecision recorded below) |
| CC-0125 | Hydra on-chain scripts | **UPHOLD** |
| CC-0238 | Glow DApp examples | **UPHOLD** |

## Per-verdict evidence

### CC-0100 — OpShin example — Bitwise operations — UPHOLD

**Blocking content verified against the pinned source.**
`extracted-contracts/GH-0083/examples/smart_contracts/bitwise.py` (26 lines, read in full):

- line 20–21: `bytes_big_from_unsigned_int(datum)` / `(redeemer)` — the Plutus bitwise int→bytes
  builtins the note names;
- line 23: `and_bytes = xor_byte_string(True, datum_bytes, redeemer_bytes)` — the policy core;
- line 25: `assert and_int == 0, f"Expected bitwise XOR to be zero…"`.

The row's catalogue identity is "Builtin / bitwise demonstration" (category "Language feature",
`manifest/contracts.jsonl` CC-0100: "Demonstrates bitwise builtins") — the bitwise builtin usage
**is** the row's content, not incidental. Provenance chain verified: sha256 of the file =
`7e1a661b1328ce12b10bdaeff03b4cdfaf742ec4d7f2946ff8b8cf9553c31895` (matches
`catalogue-map.jsonl` row 100 `source_sha256`); pinned commit `870817746fec…` matches
`manifest/pins.lock.json` GH-0083; license MIT verified
(`licenses/OpShin/opshin/870817746fec/LICENSE.txt` is the MIT permission text — the standard
text without a title line, hence a bare `grep 'MIT License'` misses it; content read).

**Evidence imprecision (recorded, not verdict-changing):** the note and `t26_missing_feature`
say "bitwise **AND/OR**". The source actually computes bitwise **XOR** (`xor_byte_string`,
line 23; comment line 22 and assert line 25 both say XOR). The source's own docstring (line 9)
stale-says "bitwise AND" — the disposition followed the docstring, not the code. Substance
unaffected: the missing-feature family is "bitwise logical builtins on integers/bytes", and no
member of that family (AND, OR, or XOR) is exposed by any locked surface, so the §4.3
expressibility failure stands as recorded.

**t26 grep reproduced.** `grep -rn -i 'bitwise'` over the five style guides
(`lode/language-family/corpus-translation-2026-09-17/sections/{cabol,pascard,adabasic,karda,cardalog}.md`)
→ **zero hits** (exit 1), matching the claimed 2026-09-30 zero-hit result. I additionally ran a
deliberately broader grep (`bitwise|bit.?wise|xor|and_byte|or_byte|bytes_big|unsigned_int_from`)
to stress the claim: the only hit is `pascard.md:365`, gap-register item 11, which lists infix
*boolean* operators `+ - * div mod and or xor not` (dossier §9.1) — Pascal-style boolean
operators, themselves marked unevidenced in the locked fixture — **not** bitwise integer/byte
builtins. So the claim "no style-guide gap register records any bitwise construct" is accurate
as worded. Also checked the capability lists the note cites: dossiers 06–10 contain no bitwise
builtin (the only `xor` is dossier 07's boolean operator block, line 328); `lode/STATE.md:34`
mentions "bitwise/bytes/hash builtins" only for the internal **reference evaluator**
(`eval_reference`) — compiler substrate, not the locked *source* surface, so it does not
contradict the disposition. Consistent with plan §3 ("no new language features to make a
contract fit").

**Backlog path honest.** `t26_backlog` = "expose bitwise integer/byte builtins in ≥1 family
language; re-triage CC-0100 then"; catalogue-map notes add "re-triage at wave selection if any
family language exposes bitwise builtins by then". This matches T-26's design (near-miss feeds
the family backlog without claiming anything).

**Not-convenience check.** One could observe that for unsigned ints in minimal big-endian
encoding, `xor(a,b) == 0 ⟺ a == b`, so the *assert predicate* is semantically expressible as
integer equality (see "did NOT check" — this is my reasoning, not a corpus-verified fact). But
the row is a bitwise-builtin *demonstration*; translating it as an equality check would
silently replace the very feature the row exists to demonstrate, which plan §3's "never
silently drops policy / records the gap" regime handles via deferral + T-26 record. Deferral
under §4.3 is the plan-conformant path; nothing was hidden.

### CC-0125 — Hydra on-chain scripts — UPHOLD

**Every specific factual claim in the note verified line-exact against the pinned source:**

- `hydra-plutus/src/Hydra/Contract/Head.hs` is 43,241 bytes ("43KB" ✓);
- line 38 is exactly `import Hydra.Contract.KZGTrustedSetup qualified as KZG` ✓;
- line 586 is exactly `-- | Verify a fanout transaction using a KZG membership proof.` ✓;
  `headIsFinalizedWith` (lines 585–648) calls `checkMembershipPairing accumulatorCommitment
  proof crsData subsetScalars` at Head.hs:636;
- `checkMembershipPairing` (`hydra-plutus/src/Hydra/Contract/CRS.hs:56-70`) computes
  `bls12_381_finalVerify (bls12_381_millerLoop commitment g2) (bls12_381_millerLoop proof …)` —
  genuine BLS12-381 pairing-based KZG membership-proof verification, not merely signature
  checking;
- the L2 state machine claim matches Head.hs:94-109 (Initial/Open + Increment/Decrement/Close,
  Closed + Contest/Fanout/PartialFanout, FanoutProgress).

Provenance: sha256 `7d4164d51572f224d323e0dbd9171d749e7d2fdfe9a2106776bc0f8ed12bed7a` ✓
matches catalogue-map row 125; pinned commit `59737ae5…` matches pins.lock.json GH-0023;
Apache-2.0 ✓ (`licenses/cardano-scaling/hydra/59737ae56946/LICENSE`); "189 files retained" ✓ —
`manifest/contract-files.jsonl` contains exactly 189 rows listing CC-0125 in `contract_ids`.

**t26 grep reproduced.** `grep -rn -iE 'kzg|polynomial'` over the five style guides → **zero
hits** (exit 1); broader terms (`pairing`, `trusted.setup`, `membership.proof`, `blst`) also
zero. The note's own honesty holds: CABOL exposes BLS12-381 **signature** primitives
(`lode/STATE.md:25`, and `sections/cabol.md:179` shows `VERIFY-ED25519-SIGNATURE`-style
FUNCTION syntax) — signature verification and KZG pairing verification are different builtins,
and the disposition says exactly that rather than claiming BLS coverage closes the gap.

**Backlog path honest and verified.** `t26_backlog` offers "expose KZG proof verification **or**
carve the deposit.ak subset". The carve claim is real: `hydra-plutus/validators/deposit.ak`
exists at 7,691 bytes ("7.7KB" ✓). The disposition does not claim the subset was translated —
it defers the row under §4.3 (the row's feature set as catalogued includes Head's KZG fanout)
while advertising the honest carve option for a later wave. No convenience exclusion: the
blocker is the row's headline validator, named with line-exact evidence.

### CC-0238 — Glow DApp examples — UPHOLD

**Blocking content verified against the pinned source.**
`extracted-contracts/GH-0041/cardano/haskell/lib/Glow/Contract.hs` (293 lines):

- line 56: `transition :: GlowConfig -> SM.State GlowDatum -> GlowRedeemer -> Maybe (…)` —
  the generic state-machine transition;
- line 60: `(GlowDatum contract variableMap functionMap datatypeMap executionPoint timeout)` —
  the three maps **are** carried in the datum, as claimed;
- line 74: `case runExcept $ execStateT (mapM (evaluateStatement inputVariables) code)
  initialState of` — statements **are** interpreted at validate-time;
- `evaluateStatement` (lines 85 ff.) interprets `DefineFunction name arg body -> addFunction`
  (and `DefineDatatype`, `Define`) — i.e. a function map of first-class function definitions
  living in on-chain data, exactly what `t26_missing_feature` says first-order locked surfaces
  cannot carry.

Provenance: sha256 `0b68a7160a87654f4fb44b06936858aa4d03d854048b6de05c501f837f540820` ✓;
pinned commit `47753e6…` matches pins.lock.json GH-0041 (also embedded in the license dir path
`licenses/Glow-Lang/glow/47753e6777eb/LICENSE`, Apache-2.0 ✓).

**t26 grep reproduced.** `grep -rn -iE 'interpret|higher.order|function map|variable map'` over
the five style guides → **zero hits** (exit 1). Broader stress grep (`closure|lambda`) hits
only: karda.md's "policy lambda" — a *named* policy definition (`claimLogic:{[tx;datum] …}`,
karda.md:50), not a first-class function value in data; and cardalog.md:305-306/337 — gap
register CLG-15 recording that closure forms / general recursion / meta-call `call/1` /
dynamic predicates **do not exist** on the locked CardaLog surface. Those hits *support* the
disposition rather than contradict it. The phrase "all five are first-order" is a summarizing
characterization not found verbatim in the dossiers (grep), but it is substantively supported
by the above (no style guide exposes first-class function values carried in data).

**Re-derivation path honest and verified.** The note's alternative — concrete DApp instances
from `Test/Glow/Samples.hs` params re-derived as bespoke first-order state machines — points at
a real file: `test/Test/Glow/Samples.hs` contains concrete participant/part interactions
(set-participant Buyer/Seller, participant:withdraw Seller price; lines 167–212). Critically,
the record labels this "explicit re-derivation, **NOT** a translation of this source" — it
claims no coverage and creates no unit (units.jsonl: 0 units for row 238). `t26_backlog`
("re-derivation path only; no surface change plausibly closes this") is a fair engineering
judgment: an interpreter-in-datum is not closable by a bounded surface extension.

## Checks run (all this session, from the repo root unless noted)

1. Filtered `corpus-idiomatic/cardano-2026-08-29/dispositions.jsonl` for
   `blocker_class == "capability gap"` → exactly 3 records (CC-0100, CC-0125, CC-0238).
2. Read `manifest/contracts.jsonl` + `manifest/contract-source-map.jsonl` rows for the three
   IDs (corpus catalogue identity, repo/path hints).
3. Read the three pinned sources: `bitwise.py` (full), `Head.hs` (lines 30–45, 94–109, 570–660
   + KZG/State greps), `Contract.hs` (lines 40–110 + map greps), `CRS.hs:56-70`.
4. `shasum -a 256` on all three sources → all match the `catalogue-map.jsonl` `source_sha256`.
5. Reproduced the claimed 2026-09-30 zero-hit greps on
   `sections/{cabol,pascard,adabasic,karda,cardalog}.md` with the exact terms:
   `bitwise` → 0 hits; `kzg|polynomial` → 0 hits; `interpret|higher.order|function map|variable
   map` → 0 hits (each exit 1). Plus broader stress greps (`xor`, `closure`, `lambda`, `blst`,
   `pairing`, `BLS`) — findings documented above.
6. Verified pinned commits against `manifest/pins.lock.json` (GH-0083 `870817746fec…`,
   GH-0023 `59737ae5…`, GH-0041 `47753e6…`) — all match the catalogue-map records.
7. Verified licenses in the corpus (`licenses/…`): OpShin MIT (text read), Hydra Apache-2.0,
   Glow Apache-2.0.
8. `units.jsonl` → 0 units; `coverage.jsonl` → 0 rows for these three contract rows (consistent
   with deferred, unit_id empty).
9. `campaign.lock.json` base commit matches the ask (`2c2700dcc…`); recomputed the five pinned
   corpus digests (STATUS.md, pins.lock.json, bundle-state.json, contract-source-map.jsonl,
   contract-file-summary.json) — all five match.
10. Counted CC-0125 retained files: 189 rows in `manifest/contract-files.jsonl` (matches the
    catalogue-map note); `deposit.ak` = 7,691 bytes (matches "7.7KB").
11. Capability-list cross-checks: `lode/STATE.md:25` (BLS12-381 signature primitives —
    consistent with the CC-0125 note), `lode/STATE.md:34` (bitwise builtins in the reference
    evaluator — substrate, not locked surface), dossiers 06–10 (no bitwise/KZG builtin),
    `sections/cabol.md:179` (ed25519 signature FUNCTION), `sections/pascard.md:365` (boolean
    `and or xor not` gap-register item), `sections/cardalog.md` CLG-15 (closures/meta-call
    excluded).
12. Read campaign STATUS.md Stage 8 section (T-25/T-26/T-27 context; 3 capability-gap rows
    named).

## What I did NOT check

- The other 110 disposition records (other blocker classes) — out of my class; other T-27
  reviewers cover them.
- Whether the controller's grep was *historically* run on 2026-09-30 as claimed:
  `dispositions.jsonl` is untracked in git (no history to inspect). I verified only that the
  claims **reproduce** today (they do, exactly, for the stated terms).
- The `xor_byte_string`/`bytes_big_from_unsigned_int` builtin semantics against the Plutus spec:
  the AND-vs-XOR finding is read from the pinned source text itself; the observation that
  `xor(a,b)==0 ⟺ a==b` for minimal big-endian unsigned encodings is my reasoning, not a
  corpus- or spec-verified fact.
- The wave-selection documents W0–W6 for counter-evidence that these rows were ever
  wave-considered and silently dropped; registry evidence (units.jsonl 0, `wave: "none"`) is
  what I relied on.
- No corpus code was executed (interlock I-5); no dune/make builds were run.

## Class summary

The `capability gap` class is honest. All three rows name, with line-exact and hash-exact
evidence, features that are genuinely the blocking content of their pinned corpus sources; the
claimed absence from all five locked surfaces reproduces exactly for the stated grep terms
(and survives broader stress greps); provenance (commits, hashes, licenses, file counts, sizes)
checks out against the corpus; no shadow units or coverage rows exist; and the backlog /
re-derivation paths are recorded without claiming any unearned coverage. Two precision nits —
CC-0100's "AND/OR" vs the source's actual XOR, and CC-0238's "all five are first-order" being a
characterization rather than a verbatim dossier quote — are recorded above and change no
verdict. No row is excluded for convenience; no row should have been translated under the
locked surfaces.
