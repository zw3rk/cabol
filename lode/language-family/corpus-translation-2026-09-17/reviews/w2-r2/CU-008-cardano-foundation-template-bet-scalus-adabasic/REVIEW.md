# VERDICT: ACCEPT — CU-008-cardano-foundation-template-bet-scalus × adabasic (W2 round 2, final)

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md)
- date: 2026-09-26
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (re-verified:
  `git cat-file -e 2c2700dcc…` OK)
- repo HEAD at review time: `811403f2302c007aac0c33f40d6bf8dfb0af1e23` ("corpus-idiomatic: W2
  revise round 1 (L-5) — 39 artifacts corrected per Kimi reviewer dossiers, gates re-run"),
  branch `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.abas`
  sha256 `d26e50262aefb01c57cada26a47cd8f1cc408e7a5e2c1b73eb127266b614d426` — **verified by my
  own `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl row**
- round-1 dossier: `reviews/w2-r1/CU-008-cardano-foundation-template-bet-scalus-adabasic/REVIEW.md`
  (verdict REVISE; two class-5 header findings F-1/F-2 + one companion-edit requirement +
  optional non-blocking observations N-1/N-2)
- a6_confirmed: **true** — every locked-surface form in the artifact is fixture/Phase-8/style-guide
  sanctioned (§2 below), and the route parse failure is reproduced by me this session and logged in
  VERIFICATION.md (§6 below). Per rubric §5 the artifact stands as **accepted-pending-route**.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w2-r2/CU-008-cardano-foundation-template-bet-scalus-adabasic/`, created with
  `mkdir -p`). No campaign ledger, `src/`, `test/`, `Makefile`, `examples/` file, or
  locked-surface-migration file was created, modified, or staged; the artifact was not modified;
  no corpus code executed (corpus files read and hashed only); git used read-only
  (`log`, `cat-file`, `show`, `diff`); no builds run (the pre-existing
  `_build/install/default/bin/adabasic` binary was invoked for the prescribed parse gate only).
  The campaign ledger (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`) was **read** only,
  to audit header↔ledger consistency per ABA-24(2).

## 0. Verdict in one paragraph

All three round-1 prescriptions are applied exactly and nothing else in the artifact changed:
`git diff c7aa7641c -- <unit>` (round-1 integration commit → working tree) shows the `.abas`
delta is exactly two comment tokens — line 10 `' date: 2026-09-24` → `' date: 2026-09-26`
(F-2) and line 11 `' lane: w2-cu-0008-adabasic` → `' lane: w2-cu-008-adabasic` (F-1) — and the
round-1 blob re-hashes to the round-1 SHA256SUMS pin `f98330ab…cc0733`, so the policy body
(lines 57–132) is byte-identical to what round 1 judged correct-as-written. The required
companion edit landed in LIMITATIONS.md line 23 (the stale "pinned by the work order"
justification for 2026-09-24 is struck and replaced by a sentence recording the correction and
explicitly marking the earlier justification superseded — the rewrite form ABA-21's
stale-justification law permits). Both optional observations were also picked up in LIMITATIONS
(:176-179 added to the AnnounceWinner payout-leg cites, entry at line 12; the
PubKeyHash→PaymentKeyHash nominal coarsening now recorded explicitly, line 21). The re-gated
parse reproduces the recorded diagnostic byte-for-byte at the same line 58 (§6), so the A6
confirmation round 1 conditionally conferred carries over: every form is sanctioned and the
failure is the documented pre-lock-route baseline, not an artifact defect. All six rubric classes
pass. Per L-5 this is the final round; the artifact is ACCEPT, coverage `accepted-pending-route`.

## 1. Round-1 correction verification (blocking gate for this round)

Round-1 prescribed exactly four items (its "Exact corrections" section). Each verified against
the revised bytes:

| # | Prescription | Verification | Result |
|---|---|---|---|
| 1 (F-2) | artifact line 10 → `' date: 2026-09-26` | `git diff c7aa7641c -- <path>.abas` hunk `@@ -7,8 +7,8 @@`: `- ' date: 2026-09-24` / `+ ' date: 2026-09-26`; Read of the revised artifact confirms line 10. Matches SOURCE.md:12 ("Translation date: 2026-09-26"), VERIFICATION.md:3 ("date: 2026-09-26 (regenerated after W2 revise round 1)"), coverage.jsonl row `"date": "2026-09-26"`. | **APPLIED EXACTLY** |
| 2 (F-1) | artifact line 11 → `' lane: w2-cu-008-adabasic` | same diff hunk: `- ' lane: w2-cu-0008-adabasic` / `+ ' lane: w2-cu-008-adabasic`; revised artifact line 11 confirmed. Matches coverage.jsonl row `"lane": "w2-cu-008-adabasic"` (ABA-24(2): lane ids match coverage.jsonl). | **APPLIED EXACTLY** |
| 3 (companion) | LIMITATIONS.md adabasic "Lane uncertainties": strike or rewrite the "Header date 2026-09-24 was pinned by the work order (today is 2026-09-26)" sentence | LIMITATIONS.md line 23 now: "Header date and lane id corrected in the W2-r1 revise (2026-09-24 -> 2026-09-26; w2-cu-0008-adabasic -> w2-cu-008-adabasic) to match coverage.jsonl / SOURCE.md (ABA-24(2), reviewer findings F-1/F-2); the earlier work-order-pin justification for 2026-09-24 is superseded." — the stale justification is gone; the record now matches the artifact's bytes (ABA-21's law that a stale justification contradicted by the bytes is review-blocking is satisfied). Round-1 SHA256SUMS pin for LIMITATIONS.md was `d77b9334…`; current is `c09397ee…` — changed as required. | **APPLIED (rewrite form, as permitted)** |
| 4 | Do NOT change the policy body (lines 57–132); re-gate must reproduce `:58:1 [ABAS-E2101]` exit 1 | diff shows no other `.abas` change; round-1 blob re-hash from `git show c7aa7641c:<path>` = `f98330ab…cc0733` = round-1 SHA256SUMS pin, so exactly lines 10–11 differ; re-gate reproduced byte-for-byte (§6). | **HONORED** |

Optional, explicitly non-blocking items from round 1: N-1 (`:176-179` cite) was added to
LIMITATIONS entry 4 (line 12 now reads "indexed payout output and >= bet value (:161-167,
176-179, 180-184)") and deliberately not to the in-body artifact comment — consistent with
prescription 4 (no body change); N-2 (PubKeyHash→PaymentKeyHash coarsening note) was added as
LIMITATIONS line 21. Both were optional; their partial uptake is correct, not a finding.

The `.cabol` sibling artifact in the same unit directory also changed in the revise commit
(`git diff c7aa7641c -- <unit dir>`) — that is the cabol cell's own round-1 revise, out of scope
for this cell (this review is the adabasic artifact only).

## 2. Re-score of the six rubric classes on the revised artifact

### Class 1 — Fidelity (blocking): PASS

Body byte-identical to the round-1-reviewed body (§1, item 4); round 1's full trace stood. I
independently re-spot-checked the fidelity-critical claims against the source of record
(`…/cardano-templates/cbc86fc5d5a2/bet/fullstack/scalus/BettingValidator.scala`, sha256
`1f4d9ab4…a7322` — my own `shasum -a 256` this session, matching header line 6 and SOURCE.md:9):

- `sed -n '88,93p'`: `:88` `currentDatum.to[Config]`, `:89` `fail("Initial bet datum must be
  inline")`, `:91` `redeemer.to[Action] match` — rendered as `DIM BetConfig AS Config =
  Ctx.Datum` (artifact:66), `SELECT CASE REDEEMER` (:68), and `CASE ELSE REJECT "unsupported
  redeemer"` (:126-129). ✓
- `sed -n '185,192p'`: AnnounceWinner `txInfo.isSignedBy(oracle)` (:185-188) →
  `REQUIRE BetConfig.Oracle IN Ctx.Signers` (artifact:92); `validRange.isEntirelyAfter(expiration)`
  (:189-192) → `REQUIRE Ctx.ValidityStart > BetConfig.Expiration` (artifact:93). ✓
- `sed -n '203,211p'`: Timeout `isEntirelyAfter(expiration)` (:203-206) → artifact:112;
  `isSignedBy(player1) || isSignedBy(player2)` (:207-211) → the IF/ELSE-OR at
  artifact:120-125 (logically exact disjunction encoding). ✓
- `sed -n '156,158p'`: Join's `isEntirelyBefore(newExpiration)` fence — inside the fail-closed
  Join leg (`REJECT "join cannot be verified"`, artifact:84, ABA-22 rung b; every Join
  obligation enumerated in-artifact at lines 70-83 and in LIMITATIONS line 11). ✓
- `sed -n '261,262p'`: `inline override def mint(` — the mint arm is real and is recorded as a
  purpose capability gap (header lines 26-29; LIMITATIONS line 9), per the dual-purpose campaign
  rule. ✓
- Strictness grounding re-verified against the pinned Scalus library copy
  (`scalus3/scalus/ea3f939bdc3b`): v1 `Contexts.scala:253-259` is exactly `def isEntirelyAfter`
  (Finite lower bound; inclusive → `time < fromTime`; exclusive → `time <= fromTime`;
  non-finite → `false`); v3 `Contexts.scala:15` is exactly
  `import scalus.cardano.onchain.plutus.v1.*`; v3 `Contexts.scala:1093-1094` is exactly
  `def isSignedBy(pubKeyHash) = self.signatories.contains(pubKeyHash)`; tree-wide grep confirms
  exactly ONE `def isEntirelyAfter` in the pinned tree (count 1). Under LD-A3's `Ctx.ValidityStart`
  (closed t′→t′, open t′→t′+1 ms, non-finite rejects — verified verbatim in the LD-A3 block),
  every finite arm reduces to `F > t`, so the artifact's `>` (not `>=`) is exact — the ABA-21
  pinned-helper law. ✓

No missing/altered/inverted policy-bearing element without a limitations entry. **No class-1
finding.**

### Class 2 — Surface legality (blocking): PASS (A6 forms all sanctioned)

The revise touched only apostrophe comment lines 10-11, so the sanctioned-form set is unchanged;
I re-verified the sanctions against the authorities myself rather than inheriting them:

- Fixture `test/family/locked_fc01/family_vesting_claim.abas` (sha256 `964b9604…f649d9`, my own
  hash this session, matching sections/adabasic.md's pin and round 1's): `CONTRACT … END
  CONTRACT` (fixture:1,15), `TARGET PlutusV3` (fixture:2 — the exact locked spelling), `USES
  <Module>V1` (fixture:3), `VALIDATOR … / SPENDING CONTEXT Ctx / END VALIDATOR` (fixture:5-6,14),
  `DIM … AS … = Ctx.Datum` (fixture:7), apostrophe comments (fixture:9), `REQUIRE … IN
  Ctx.Signers` (fixture:10), `REQUIRE Ctx.ValidityStart <cmp> …` (fixture:11), `ACCEPT`
  (fixture:13). Every fixture-derived form in the artifact matches.
- LD-A3 (extracted verbatim from `PHASE8-DESIGN-ACTIONS.html` `id="ld-a3"` via python
  html-unescape this session): `TARGET PlutusV3` selects the V3 ABI; `USES` one module per line;
  `DIM … AS … = …` is the general typed-local form; `Ctx.Signers` is `LIST OF PaymentKeyHash`
  with `IN` the ordinary typed membership operator; `Ctx.ValidityStart` checked PosixTime
  semantics as cited above; comments apostrophe or REM.
- LD-A4 (same extraction, `id="ld-a4"`): the supplemental example contains exactly `SELECT CASE
  REDEEMER / CASE Claim / ACCEPT / CASE Refund / REJECT "refund is unavailable" / CASE ELSE /
  REJECT "unsupported redeemer" / END SELECT` and `IF … THEN / ACCEPT / END IF` with ELSE
  optional and END IF mandatory — the artifact's `SELECT CASE REDEEMER` ladder (:68-130, bare
  REDEEMER selection, PascalCase constructor labels `Join`/`AnnounceWinner`/`Timeout`, literal
  `REJECT "unsupported redeemer"` message) and the `IF/ELSE/END IF` at :120-125 are this
  sanctioned shape.
- `USES ConfigV1` stand-in: disclosed in header lines 49-55 and LIMITATIONS line 20 (no schema
  products resolve at base `2c2700d`; CU-042/CU-005/CU-007 precedent) — a disclosed convention,
  not an invented form.

No invented syntax, no pre-lock/locked mixing, no cross-language leakage. **No class-2 finding.**

### Class 3 — Idiomaticity (quality): PASS

Unchanged from round 1's PASS and re-confirmed on the revised bytes: `FamilyBet` follows the
`Family<Unit><Phrase>` fixture pattern; PascalCase datum/redeemer names and uppercase keywords
per ABA-17; four-space indent ladder (validator body 4 / CASE 8 / statements 12 / IF branches
16) and one statement per line with apostrophe rationale comments per ABA-18; one `REQUIRE` per
policy condition in policy order (ABA-10); ABA-22 posture mix with explicit rung citations
(Join rung b fail-closed; AnnounceWinner/Timeout rung a with in-artifact "accepts some
transactions the source would reject" disclosures). The two corrected header lines keep the
campaign header convention (same key order/casing as every accepted campaign artifact).
**No class-3 finding.**

### Class 4 — Honesty (blocking): PASS

- The round-1 blocking-adjacent risk (ABA-21 stale-justification law) is cured: LIMITATIONS.md:23
  no longer justifies the superseded date; it records the correction and marks the earlier
  justification superseded. The record now agrees with the artifact's bytes.
- SOURCE.md provenance quintuple re-verified: repo `cardano-foundation/cardano-templates`, pin
  `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path `bet/fullstack/scalus/BettingValidator.scala`,
  sha256 `1f4d9ab4…a7322` (my own hash of the corpus file matches); license claim MIT **true**
  (`head -5` of the pinned-tree LICENSE: "MIT License / Copyright (c) 2025 Cardano Foundation").
- VERIFICATION.md (regenerated 2026-09-26) records exactly the diagnostic and exit I reproduced
  (§6) — no fake verification data; the recorded mechanical state `parse-rejected-route-prelock`
  matches reality.
- Net acceptance relations remain stated per leg in both the artifact comments (lines 102-103,
  113-119) and LIMITATIONS (lines 11-13), satisfying ABA-22's net-relation law.
- The lane-uncertainty paragraph still flags the rung-(a) posture judgment for review — the
  disclosure mechanism working as intended; round 1 adjudicated the posture correct and nothing
  in the revise disturbs that adjudication.

**No class-4 finding.**

### Class 5 — License/provenance (blocking): PASS

Both round-1 findings cured exactly (§1 items 1-2). Full header re-check on the revised bytes:
unit id, corpus row, repo, pin, path, source sha256 (verified against the corpus file), license
MIT (verified against the pinned LICENSE; hygienic per A8 — no GPL/AGPL), purpose spending
(accurate for the expressed purpose; mint gap recorded), base commit `2c2700dcc…` (exists;
`git cat-file -e` OK), date 2026-09-26 (now consistent with SOURCE.md/VERIFICATION.md/ledger),
lane `w2-cu-008-adabasic` (now matches coverage.jsonl per ABA-24(2)), `reviewer: queued`
(correct per ABA-24(1) — controller fills after ACCEPT). The coverage.jsonl row for this cell
now pins `"artifact_sha256": "d26e5026…d426"` — the revised bytes — with `"gate_verdict": "OK"`.
**No class-5 finding.**

### Class 6 — Parse evidence (blocking): PASS (A6 confirmed)

VERIFICATION.md adabasic section (lines 11-14) records: command `dune exec adabasic -- parse
<artifact>` (executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `…abas:58:1: [ABAS-E2101] TARGET requires a dotted
target name`.

My own reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.abas:58:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical diagnostic and exit to VERIFICATION.md and to the dispatch-recorded state; the
diagnostic still lands at line 58 (the comment-line token edits at lines 10-11 do not move line
numbers). The rejecting form is the locked-surface `TARGET PlutusV3` spelling (fixture:2;
LD-A3-sanctioned) refused by the pre-lock route at base `2c2700d` — the documented baseline
(sections/adabasic.md lines 29-33: the route "rejects the locked fixture"; locked-surface
artifacts verify per A5/A6, never by weakening the artifact). Combined with §2's sanction of
every form, **A6 is confirmed: a6_confirmed = true**; per rubric §5 and the round-2 verdict law
the coverage disposition is **accepted-pending-route**.

## 3. Checks run (this session)

1. `shasum -a 256` revised artifact → `d26e5026…d426` ✓ matches dispatch + coverage.jsonl row.
2. `git show c7aa7641c:<artifact> | shasum -a 256` → `f98330ab…cc0733` ✓ matches round-1
   SHA256SUMS pin (round-1 bytes authenticated).
3. `git diff c7aa7641c -- <unit dir>` → `.abas` delta is exactly lines 10-11 (two comment
   tokens); policy body untouched; `.cabol` sibling revised separately (out of scope).
4. Read round-1 dossier REVIEW.md + SHA256SUMS in full; revised artifact in full (132 lines);
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full.
5. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic
   `…:58:1: [ABAS-E2101] TARGET requires a dotted target name` (reproduced byte-for-byte; §6).
6. coverage.jsonl (READ ONLY): CU-008 × adabasic row — lane `w2-cu-008-adabasic`, date
   2026-09-26, artifact sha256 = revised bytes, `gate_verdict: OK` (header↔ledger consistency
   now holds per ABA-24(2)).
7. `shasum -a 256` companions: SOURCE.md `8980672a…` (unchanged, matches round-1 pin),
   LIMITATIONS.md `c09397ee…` (changed — companion edit landed), VERIFICATION.md `4c4d3f1a…`
   (changed — regenerated 2026-09-26).
8. `shasum -a 256` corpus source BettingValidator.scala → `1f4d9ab4…a7322` ✓ matches header/SOURCE.md;
   `head -5` pinned-tree LICENSE → MIT, Copyright (c) 2025 Cardano Foundation.
9. `shasum -a 256` style authorities: fixture `964b9604…`, sections/adabasic.md `a7f5bde4…`,
   REVIEW-RUBRIC.md `cf881b7a…`, PHASE8-DESIGN-ACTIONS.html `454ed2ab…` — all unchanged from
   round-1 pins; fixture read in full; LD-A3/LD-A4 extracted verbatim via python html-unescape;
   ABA-21/ABA-22/ABA-24 and the route-baseline lines (29-33) read in sections/adabasic.md.
10. Scalus grounding re-verification at pin `ea3f939bdc3b`: `sed -n '253,270p'` v1
    Contexts.scala (isEntirelyAfter :253-259 with the exact inclusive/exclusive/non-finite arms;
    isEntirelyBefore :264-270 on the upper bound); `sed -n '15p;1090,1096p'` v3 Contexts.scala
    (:15 v1 wildcard import; :1093-1094 isSignedBy = signatories.contains); tree-wide grep
    `def isEntirelyAfter` → exactly 1 hit; v1/v3 file hashes match round-1 pins.
11. Source line-cite spot-check: `sed -n '88,93p;156,158p;185,192p;203,211p;261,262p'`
    BettingValidator.scala — every artifact citation verified (§1/§2 of this dossier).
12. `git cat-file -e 2c2700dcc…` → base commit exists; `git log -1` → HEAD `811403f23`.

## 4. What I did NOT check

- I did not run `dune exec adabasic -- parse` itself (the `_build/install/default/bin/adabasic`
  binary it would dispatch to was invoked directly — same executable, per VERIFICATION.md's own
  parenthetical); no builds of any kind (`dune build`/`make` prohibited and not needed — the
  binary was present and reproduced the recorded gate).
- I did not execute or compile any corpus code (read/hash only, per law); the Scalus library
  files were read at the pinned commit, not compiled.
- The other four languages' artifacts of this unit are out of scope (this review is the adabasic
  cell only); the `.cabol` diff in the same unit directory was noted but not reviewed.
- The FC00–FC07 canonical examples were relied on through the style guide's verbatim citations
  (tier-3 authorities for naming/layout only); no artifact form rests solely on an FC precedent.
- coverage.jsonl drift since round 1 (pin `e4607637…` → current `a2c67859…`) is the expected
  post-review integration rewrite the round-1 SHA256SUMS anticipated; the current row was audited
  read-only for this cell only.
- No GLM/Qwen/Astra dispatch was made or needed; reviewer identity is as stated in the header.

## 5. Disposition

ACCEPT — final round (L-5: round 2 of ≤2). All round-1 corrections applied exactly; all six
rubric classes pass on the revised bytes; A6 confirmed; coverage disposition
**accepted-pending-route** (route rejects the sanctioned locked-surface `TARGET PlutusV3`
spelling at the pre-lock base; failure reproduced and logged).
