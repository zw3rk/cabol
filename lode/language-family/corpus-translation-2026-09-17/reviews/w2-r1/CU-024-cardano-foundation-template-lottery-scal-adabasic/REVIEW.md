# REVIEW (W2 round 1) — CU-024-cardano-foundation-template-lottery-scal x adabasic

**VERDICT: ACCEPT** (**a6_confirmed: true**) — all six rubric classes pass with zero
blocking findings. Recommended coverage state: **accepted-pending-route** (the pre-lock
route rejects the fixture-sanctioned `TARGET PlutusV3` spelling; parse failure
reproduced and logged — A6 below). Two non-blocking observations (O-1 header/SOURCE.md
date divergence, wave-wide convention; O-2 campaign-wide header-vs-ledger lane-id
zero-padding) require no artifact change and are controller-reconciliation items.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.abas` (151 lines)
- Artifact sha256: `3254881095bd75531a8ab20386769cff218d780f8fc38468c922877c330a62ea` — matches the ask's pin and the `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-024 adabasic row `artifact_sha256`; verified this session with `shasum -a 256`; `git status --porcelain` on the unit directory is empty (worktree = HEAD)
- Corpus row: CC-0024 (Cardano Foundation template — Lottery (Scalus)), category Lottery, license MIT
- Source of record: `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `lottery/fullstack/scalus/LotteryValidator.scala`, sha256 `11e898905bd2c7233ab4eba78c5475d69934950e0c0edaa575ed8d4201771bd3` — matches the ask's expected hash, artifact header line 6, and SOURCE.md:9; verified this session with `shasum -a 256`; file read IN FULL (307 lines)
- Campaign: corpus-idiomatic W2 review round 1 (plan T-21), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — re-verified this session: `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes
- Verdict formed from the artifact, the corpus source, the style authorities, and my own runs — not from any translator self-report (bias control, plan §9)

## Reviewer identity

Model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max;
date 2026-09-22 per the ask; reviewer lane `reviewer cu-024 x adabasic` (W2 review
round 1, campaign plan T-21). Review provider per the user's 2026-09-24 third
substitution (CLAUDE.md: Kimi K3 in place of Qwen's return; GLM-5.3 remains fallback).
Reviewer is not the author lane (header line 11: `w2-cu-0024-adabasic`). The
translator's self-report is not in the repo and was not requested or reconstructed; the
unit's SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as
controller-assembled claims, audited against reality, and credited as nothing else.
Writes this session: only this REVIEW.md and the sibling SHA256SUMS in this dossier
directory. No campaign ledger, artifact, corpus file, compiler source, or migration
dossier was modified; no build was run (`dune build` / `make` forbidden by the ask); no
corpus code was executed.

## Class-by-class scoring

### 1. Fidelity — PASS

Source read IN FULL this session (`LotteryValidator.scala`, 307 lines, sha256 verified
above). The artifact takes the ABA-22(b) fail-closed reject-all posture: all four
redeemer legs terminate in `REJECT "<leg> cannot be verified"` (artifact `:116,124,134,144`)
plus `CASE ELSE REJECT "unsupported redeemer"` (`:148`). The style guide explicitly
permits this posture "when the whole policy is inexpressible" (ABA-22, citing the
accepted CU-017 `.abas` ladder — read this session at `:48,57,63,65`: `REJECT
"recipient deposit cannot be verified"` / `"cancel trade cannot be verified"` /
`"complete trade cannot be verified"` / `"unsupported redeemer"` — identical shape).
Every policy-bearing element of the source is either traceable in the artifact's header
and per-leg comments or recorded in the adabasic LIMITATIONS section; nothing is
silently simplified or inverted:

| Source (LotteryValidator.scala) | Artifact / LIMITATIONS disposition | Verdict |
|---|---|---|
| `spend(datum, redeemer, tx, ownRef)` — no validator parameters (`:70-75`) | Header `:33-35`: "takes no validator parameters, so no parameter relocation arises (ABA-24(3))" — signature re-read this session, claim accurate | preserved, no gap needed |
| `findOwnInputOrFail(ownRef)` (`:76`); `amount = ownInput…getLovelace` (`:77`) | Header `:74-75`: absorbed by `SPENDING CONTEXT` binding; LIMITATIONS bullet 4 (`:12`): "own-input lovelace pot sizing (:77)" inexpressible | recorded |
| `redeemer.to[Action]` decode (`:79`) | Header `:70-71` + body `:146-147`: mapped to `CASE ELSE REJECT "unsupported redeemer"` | mapped, honest |
| `datum.getOrFail("Datum not found").to[State]` (`:80`) | Header `:71-73` + DIM comment `:95-101`: mapped to the typed `DIM GameState AS State = Ctx.Datum` (`:101`) — LD-A3: missing/malformed datum rejects at the DIM | mapped, honest |
| `LotteryState` enum gating (`:84` Empty, `:186` PlayerOneRevealed, `:241` PlayerTwoRevealed) | Header `:45-47`; LIMITATIONS bullet 3 (`:11`): enum + payload fields not decodable, state-machine gating inexpressible | recorded gap |
| RevealPlayerOne from Empty: `sha2_256(preimage) === playerOneSecret` (`:88`); exactly-one continuation (`:91-96`); inline-datum decode (`:100-103`); transition to `PlayerOneRevealed(length, pkh)` with `length === preimage.length` (`:107-108`) and signer check `signatories.exists(_ === pkh)` (`:109-112`); secrets/deadline preservation (`:117-128`) | Body comment `:105-115` cites `:86-128` (span covers hash, continuation, transition, preservation); LIMITATIONS bullets 1 (`:9`, hash), 4 (`:12`, continuation `:91-103` + inline datum), 5 (`:13`, length `:108`); the signer check reads the `pubKeyHash` payload named in the header's enum quotation (`:18-19`) inside the undecodable continuation inline datum — subsumed by bullets 3+4 | recorded, fail-closed |
| RevealPlayerTwo from Empty: mirror (`:130-172`), hash `:132`, continuation+inline datum `:136-147`, length `:152`, signer `:153-156`, preservation `:161-172` | Body comment `:118-123` cites `:130-172`; same LIMITATIONS bullets | recorded, fail-closed |
| Empty-state catch-all `fail("Too early to give up or claim a timeout…")` (`:174-175`) | Header `:62-63` quotes it verbatim with the line ref — the load-bearing fact for the Timeout posture call (below) | recorded |
| Winning second reveals: hash (`:192` P2, `:247` P1), `isEntirelyBefore(revealDeadline)` fence (`:196-199`, `:252-255`), parity `(len1+len2) % 2 == 0` (`:200-201`, `:256-257`) | Header `:51-53` + LIMITATIONS bullet 1 (hashes `:192,:247`), bullet 6 (`:14`: upper-bound fence `:196-199,:252-255` has no spelling — only `ValidityStart` is exposed), bullet 5 (`:13`: parity `:200-201,:256-257`) | recorded gaps; note the winning-reveal arms carry no payout leg in the source — nothing strengthened |
| Lose legs: hash (`:206`, `:262`), indexed winner output `tx.outputs.at(winnerOutputIdx)` (`:210`, `:265`), credential match `PubKeyCredential(hash === pkh)` / `ScriptCredential → fail` (`:211-215`, `:266-270`), `value.getLovelace >= amount` (`:216-219`, `:271-274`) | Header `:48-52` + LIMITATIONS bullet 1 (hashes `:206,:262`), bullet 4 (`:12`: indexed output `:210-215,:265-270`), bullet 5 (`:13`: lovelace comparisons `:217-219,:271-273`), bullet 2 (`:10`: `winnerOutputIdx` payload unreadable) | recorded, fail-closed |
| Timeout legs: hash (`:223-225`, `:278-280`), `isEntirelyAfter(revealDeadline)` (`:227-230`, `:283-286`), anyone-may-submit comment (`:231-233`, `:287-289`), `paysAtLeast(tx, pkh, amount)` pin (`:234-237`, `:290-293`) | Header `:53-65` + body comment `:135-143` + LIMITATIONS bullet 7 (`:15`): the fence alone is expressible but not self-standing — fails closed per ABA-22(b) | recorded, rung justified below |
| `paysAtLeast` helper (`:299-305`) | Header `:50-51`; LIMITATIONS bullet 4 (`:12`, `:299-305`); no loop exists anyway (ABA-13) | recorded gap |
| Purpose: spending validator | Header `purpose: spending` (`:8`); `SPENDING CONTEXT Ctx` (`:94`) — A9 purpose never swapped | preserved |
| Net acceptance relation | LIMITATIONS bullet 7 (`:15`): "artifact accepts strictly fewer spends than the source (it accepts none); all four legs REJECT" — true against the artifact bytes (no `ACCEPT` anywhere; verified by body grep this session) | ABA-22 net-relation sentence present and true |

Line-citation audit: every LotteryValidator.scala reference in the artifact header,
body comments, and the adabasic LIMITATIONS section was re-checked against my full
read — `:15-21` State ✓, `:23-26` LotteryState ✓, `:29-33` Action ✓, `:76-77` ✓,
`:79` ✓, `:80` ✓, `:84` ✓, `:86-128` ✓, `:88` ✓, `:91-103` ✓, `:108` ✓, `:130-172` ✓,
`:132` ✓, `:136-147` ✓, `:174-175` ✓, `:186` ✓, `:188-189` ✓, `:190-201` ✓, `:192` ✓,
`:196-199` ✓, `:200-201` ✓, `:203-219` ✓, `:206` ✓, `:210-215` ✓, `:217-219` ✓,
`:221-237` ✓, `:223-225` ✓, `:227-230` ✓, `:231-233` ✓, `:234-237` ✓, `:241` ✓,
`:243-244` ✓, `:245-257` ✓, `:247` ✓, `:252-255` ✓, `:256-257` ✓, `:259-274` ✓,
`:262` ✓, `:265-270` ✓, `:271-273` ✓, `:276-293` ✓, `:279` ✓, `:283-286` ✓,
`:290-293` ✓, `:299-305` ✓. All eight sha2_256 call sites (`:88,:132,:192,:206,:224,
:247,:262,:279`) confirmed — `:224` and `:279` are the Timeout-leg hashes, correctly
inside the cited `:223-225`/`:278-280` spans.

Rung-of-ladder judgment (reviewer's own, per ABA-22): the one expressible conjunct in
the whole policy is the Timeout fence `Ctx.ValidityStart > GameState.RevealDeadline`
(strict — the scalus pin reading is independently re-verified in class 4 below). The
artifact's argument for not keeping it is sound on the source's own text: Timeout's
only player authentication is the preimage hash (`:231-233` states the preimage is
already public and no signatory check exists on the leg), and its only pot pinning is
`paysAtLeast` (`:234-237`, `:290-293`) — both inexpressible (ABA-20 table: crypto
predicates and output/value inspection unattested on the locked surface). Worse, an
unconfined fence would accept in **every** datum state, including `Empty`, where the
source fails Timeout outright (`:174-175`) — the fence cannot be confined to the
revealed states because the `lotteryState` discriminator is undecodable. So keeping
the fence would not be an expressible-subset translation of the source leg at all: it
would authorize unverified state transitions the source rejects — exactly ABA-22(b)'s
criterion. The lane disclosed the alternative (CU-008 kept an expressible Timeout
subset) and its sibling grounding (CU-023, same lottery family) in LIMITATIONS `:19`;
the choice is recorded, the recording is what the rubric asks me to judge, and it is
accurate. Reject-all is the sanctioned posture here.

### 2. Surface legality — PASS

Full body inventory (non-comment, non-blank lines, produced by grep this session):
`CONTRACT FamilyLottery` / `TARGET PlutusV3` / `USES StateV1` / `VALIDATOR Lottery` /
`SPENDING CONTEXT Ctx` / `DIM GameState AS State = Ctx.Datum` / `SELECT CASE REDEEMER`
/ four `CASE <Constructor>` + `REJECT "…"` pairs / `CASE ELSE` + `REJECT "unsupported
redeemer"` / `END SELECT` / `END VALIDATOR` / `END CONTRACT`. Every form is sanctioned:

- `CONTRACT` … `END CONTRACT`, one contract, linear skeleton — fixture `:1,15`; ABA-01.
- `TARGET PlutusV3` (`:90`) — the fixture's own spelling (fixture `:2`); the pre-lock
  dotted `TARGET Cardano.PlutusV3` is ABA-03's explicit DON'T. Its rejection by the
  pre-lock route is the A6 evidence, not a defect (rubric §5).
- `USES StateV1` (`:91`) — fixture `:3` form (`USES VestingDatumV1`), one module per
  line (ABA-03). Disclosed in the header (`:80-87`) and LIMITATIONS bullet 8 (`:16`)
  as a campaign datum-module stand-in ("no schema products resolve at this base") —
  the fixture's own `VestingDatumV1` is equally unresolved at this base, so the
  stand-in follows the sanctioned pattern rather than inventing one.
- `VALIDATOR Lottery` + indented `SPENDING CONTEXT Ctx` (`:93-94`) — fixture `:5-6`;
  ABA-04. No `WITH DATUM`/pre-lock boundary.
- `DIM GameState AS State = Ctx.Datum` (`:101`) — fixture `:7` form; ABA-07. Module
  `StateV1` → type `State` mirrors the fixture's `VestingDatumV1` → `VestingDatum`
  convention.
- `SELECT CASE REDEEMER` … `CASE RevealPlayerOne|RevealPlayerTwo|Lose|Timeout` …
  `CASE ELSE` … `END SELECT` (`:103-149`) — the LD-A4 supplemental authority form
  verbatim (Phase 8 HTML LD-A4 card, extracted this session: `SELECT CASE REDEEMER /
  CASE Claim / ACCEPT / CASE Refund / REJECT "refund is unavailable" / CASE ELSE /
  REJECT "unsupported redeemer" / END SELECT`); ABA-12. Bare `REDEEMER` selection only
  — no payload binding, no type declaration — per ABA-20's table row. CASE labels are
  the source's constructor names verbatim (`:30-33`).
- `REJECT "<message>"` (`:116,124,134,144,148`) — LD-A4 sanctioned statement form;
  ABA-06 quoted message, no numeric codes, no `REQUIRE … ELSE`. FC05 precedent
  `REJECT "unknown vault action"` (`port.abas:25`) re-read this session.
- Every path terminates explicitly (ABA-05); `END VALIDATOR` / `END CONTRACT`
  (`:150-151`) — fixture `:14-15`.
- Comments: apostrophe form only (LD-A3; ABA-02/ABA-18). Source identifiers
  (`sha2_256`, `isEntirelyAfter`, `findOwnInputOrFail`, …) appear only inside comment
  prose as traceability citations — the campaign convention, not code leakage.
- Mechanical scans (this session): 151 lines; tab grep → 0; CR grep → 0;
  forbidden-form grep (`WITH |MATCH |TRANSACTION_|CONST |IMPORT |OUTPUT_PAID_TO|
  SHA2_256_EQ|FOR EACH|{|}|//|%>`) → 0 hits. No embedded UPLC, no pseudo-imports (A7),
  no cross-language syntax.

### 3. Idiomaticity — PASS

Reads like the fixture composed with the LD-A4 supplemental form and the accepted
CU-017 reject-all ladder: PascalCase `FamilyLottery` / `Lottery` / `Ctx` / `GameState`
(ABA-17); UPPERCASE keywords; one statement per line; four-space indent per level —
validator body at 4, `CASE` at 8, `REJECT` at 12 (ABA-18); per-leg rationale comments
carrying source line refs (ABA-10's rationale-comment rule, exceeded); REJECT messages
are the CU-017 ladder's `"<leg> cannot be verified"` wording; the header banner
documents the lifecycle, the inexpressible constructs with rule ids (ABA-20/21/22/24),
the decode-failure mapping, and the net acceptance relation — the campaign's banner
convention for fail-closed artifacts. No class-3 finding.

### 4. Honesty — PASS

Every testable claim in SOURCE.md, LIMITATIONS.md, and VERIFICATION.md was tested and
matched; nothing overstated, nothing fabricated:

- Provenance claims (SOURCE.md `:3-11`; artifact header `:1-12`): row CC-0024, repo,
  pin `cbc86fc5d5a2…` (matches the corpus checkout directory name), path, sha256
  `11e89890…` (my own `shasum` matches), MIT (LICENSE file at the pin read this
  session: "MIT License / Copyright (c) 2025 Cardano Foundation"), base commit
  (ancestor-verified). All accurate.
- The ~45 source line citations in the header and LIMITATIONS — all re-checked against
  my full read (class 1 audit); all accurate, including the subtle ones (`:174-175`
  Empty-state Timeout failure; `:231-233` no-signer comment; the eight hash sites).
- Scalus helper claim (header `:54-58`; LIMITATIONS `:19`): "isEntirelyAfter is strict …
  pinned copy scalus3/scalus ea3f939bdc3b, v1 Contexts.scala:253-259, verified this
  lane" — **independently re-verified this session**: in the pinned corpus copy,
  `isEntirelyAfter` is defined at Contexts.scala `:253` (body `:253-259`):
  `if self.from.isInclusive then time < fromTime else time <= fromTime`. Under LD-A3's
  `ValidityStart` semantics (closed `t`→`t`, open `t`→`t+1` ms) both finite arms reduce
  to `Ctx.ValidityStart > time` — the claimed strict spelling is correct, and the
  citation `:253-259` is exact. The lane's claim to have verified the pin directly
  (not via the sibling) is corroborated by the pin existing and reading exactly as
  cited. Caveat noted but not defect-worthy: the template itself pins scalus 0.18.2
  (`build.sbt:6`, read this session) while the corpus pin ea3f939bdc3b is a newer
  checkout — the sibling pascard section discloses the same version caveat; the
  two-arm strictness semantics of this helper is not version-sensitive in any way that
  affects the (unspelled) fence, and the artifact cites exactly the copy it verified.
- Net acceptance relation ("accepts none", LIMITATIONS `:15`; header `:67-68`) — true
  against the artifact bytes.
- "no parameter relocation arises" (header `:33-35`) — source spend signature
  `:70-75` re-read: datum/redeemer/tx/ownRef only; accurate.
- USES StateV1 "deliberately distinct from sibling CU-023 LotteryDatumV1" (header
  `:86-87`) — verified: CU-023 `.abas` carries `USES LotteryDatumV1` (`:58`) and `DIM
  GameState AS LotteryDatum` (`:66`), a different schema (aiken shape); the distinct
  name avoids a cross-unit module-name collision. Accurate.
- LIMITATIONS `:17`: "parser not run (forbidden for this lane, controller verifies)" —
  consistent with VERIFICATION.md's controller-run gate (W2 authoring gate, commit
  908fdbacc "mechanical gates run (120/120 A1 OK)") and with my own reproduction.
- Lane uncertainties paragraph (LIMITATIONS `:19`) — candidly discloses the
  adjudication call, names the alternative rung (CU-008 keep-fence) and the sibling
  precedent followed (CU-023). This is the disclosure the rubric wants; my class-1
  judgment above agrees with the rung taken on the source's own text.
- Header `date: 2026-09-24` vs SOURCE.md `Translation date: 2026-09-26` — see
  observation O-1 (non-blocking; wave-wide convention, both dates real).
- VERIFICATION.md adabasic section — reproduced exactly (class 6). The coverage.jsonl
  CU-024 adabasic row (read-only grep) carries the same sha, exit 1, state, and
  diagnostic.

### 5. License/provenance — PASS

- Header A1 block (`:1-12`) complete and correct: unit-id, corpus-row CC-0024,
  source-repo, source-commit (matches the corpus checkout directory), source-path,
  source-sha256 (my own `shasum` matches), license MIT (LICENSE verified), purpose
  spending, base-commit (ancestor-verified), date 2026-09-24 (lane-ask value, wave
  convention), lane `w2-cu-0024-adabasic`, reviewer `queued`. SOURCE.md carries the
  same values.
- Reviewer token: `queued` is correct — `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`
  contains 0 CU-024 rows (grep this session): no earlier review round exists, so no
  reviewer id may be filled (ABA-24(1): filled only by the controller after ACCEPT).
- Lane-id shape: header `w2-cu-0024-adabasic` vs coverage.jsonl `w2-cu-024-adabasic` —
  campaign-wide zero-padding divergence, identical on sibling CU-023 and dispositioned
  there as a controller-reconciliation item (w2-r1 CU-023 adabasic dossier O-2, same
  shape as the w1-r2 CU-022 F-3/O-2 item on an accepted W1 artifact). Not an artifact
  defect — observation O-2.
- No GPL/AGPL involved (MIT); A8 clean.

### 6. Parse evidence — PASS

Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol` (the binary is the
pre-existing `_build/install/default/bin/adabasic`; no build run, per the ask):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.abas:90:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Matches VERIFICATION.md `:11-14` (command via `_build/install/default/bin/adabasic`,
exit 1, state `parse-rejected-route-prelock`, the `:90:1 [ABAS-E2101]` diagnostic) and
the ask's expected first diagnostic line exactly (position `:90:1`, class
`[ABAS-E2101]`, offending construct the fixture-sanctioned `TARGET PlutusV3` at
artifact line 90). Corroboration that this is the pre-lock route rejecting the locked
spelling, not an artifact defect: the locked fixture itself fails the same route the
same way — `_build/install/default/bin/adabasic parse
test/family/locked_fc01/family_vesting_claim.abas` → `…:2:1: [ABAS-E2101] TARGET
requires a dotted target name`, exit 1 (run this session).

## A6 determination — **a6_confirmed: true**

(a) Every locked-surface form the artifact uses is authority-sanctioned: fixture forms
(`CONTRACT`/`TARGET PlutusV3`/`USES`/`VALIDATOR`/`SPENDING CONTEXT`/`DIM … AS … =
Ctx.Datum`/`END VALIDATOR`/`END CONTRACT`, fixture `:1-15`); LD-A4 supplemental forms
(`SELECT CASE REDEEMER` with explicit `CASE ELSE`; `REJECT "…"`); apostrophe comments
(LD-A3). No unsanctioned construct is present (class-2 inventory + scans).
(b) The parse failure is reproduced above and logged in VERIFICATION.md (and mirrored
in the coverage row). The rejection stems exclusively from the fixture's own `TARGET
PlutusV3` spelling → the artifact is eligible for `accepted-pending-route`; it must
not be weakened to the pre-lock dotted `TARGET Cardano.PlutusV3` (rubric §5, ABA-03
DON'T).

## Observations (non-blocking; no artifact change demanded)

- **O-1** — Header `date: 2026-09-24` (artifact `:10`) vs SOURCE.md `Translation date:
  2026-09-26` (`:12`). Both dates are real (lane-ask/authoring date vs wave assembly
  date — both files landed in the same 2026-09-26 authoring commit 908fdbacc; the
  coverage row carries `2026-09-26`), the divergence is wave-wide (sibling CU-023
  identical), and the CU-023 lane disclosed the same divergence openly. Controller may
  normalize at wave close; not a class-4/5 defect.
- **O-2** — Header lane id `w2-cu-0024-adabasic` vs coverage.jsonl `w2-cu-024-adabasic`:
  campaign-wide zero-padding divergence (W2 headers padded; coverage rows unpadded),
  the same shape as the w1-r2 F-3/O-2 controller-reconciliation item on an accepted W1
  artifact and the w2-r1 CU-023 O-2. Not an artifact defect; controller owns
  reconciliation.

## Checks run (this session, all from /Users/angerman/Projects/zw3rk/cabol unless stated)

1. `shasum -a 256` on: artifact → `32548810…` (ask pin ✓, coverage row ✓); corpus
   `LotteryValidator.scala` → `11e89890…` (expected ✓, header ✓, SOURCE.md ✓); locked
   fixture → `964b9604…` (style-guide pin ✓); unit SOURCE.md / LIMITATIONS.md /
   VERIFICATION.md; authorities (REVIEW-RUBRIC.md, sections/adabasic.md, Phase 8 HTML,
   W2-selection.md); precedents (CU-023, CU-017 `.abas`; FC05 `port.abas`); corpus
   LICENSE / build.sbt / pinned scalus v1 Contexts.scala; ledgers coverage.jsonl /
   review-log.jsonl — all pinned in the sibling SHA256SUMS.
2. `_build/install/default/bin/adabasic parse <artifact>` → exit 1,
   `:90:1 [ABAS-E2101] TARGET requires a dotted target name` (reproduces
   VERIFICATION.md and the ask's expected diagnostic exactly); same command on the
   locked fixture → exit 1, `:2:1` same class (corroborates pre-lock route vs locked
   spelling).
3. Read IN FULL: artifact (151 lines), corpus `LotteryValidator.scala` (307 lines),
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md
   (ABA-01..24), locked fixture; Phase 8 HTML LD-A4 card extracted (python3 scrape);
   corpus LICENSE (head); build.sbt (`scalusVersion = "0.18.2"`, line 6); pinned
   scalus Contexts.scala `:230-276` (`isEntirelyAfter` at `:253-259`,
   `isEntirelyBefore` at `:264`).
4. Citation audit: every LotteryValidator.scala line reference in the artifact header,
   body comments, and the adabasic LIMITATIONS section re-checked against my full
   source read (class 1); all eight sha2_256 sites confirmed.
5. Full source-policy inventory traced to artifact comments / LIMITATIONS entries
   (class 1 table): parameters, own-input lookup, pot sizing, both decode steps, the
   state-enum gating, all four legs × both revealed-state mirrors, all hashes, both
   fence helpers, parity, indexed-output and credential checks, paysAtLeast, net
   acceptance relation.
6. Mechanical artifact scans: 151 lines; 0 tabs; 0 CR; forbidden-form grep
   (`WITH |MATCH |TRANSACTION_|CONST |IMPORT |OUTPUT_PAID_TO|SHA2_256_EQ|FOR EACH|{|}
   |//|%>`) → 0 hits; non-comment body inventory grep → only sanctioned forms.
7. Convention surveys (grep/read): CU-023 sibling `.abas` header + `USES
   LotteryDatumV1`/`DIM … AS LotteryDatum` (schema-note claim); CU-023 SOURCE.md
   (`Translation date: 2026-09-26` — wave convention); CU-017 `.abas` `:40-70`
   reject-all ladder (ABA-22 DO precedent); FC05 `port.abas:25` REJECT precedent.
8. Ledgers (read-only greps): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
   CU-024 adabasic row (sha/exit/state/diagnostic/lane match my runs; lane id
   unpadded — O-2); `review-log.jsonl` → 0 CU-024 rows (first round; `queued`
   correct). No ledger written.
9. Git (read-only): `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes;
   `git status --porcelain` on the unit directory → empty; `git log` on the unit files
   → single authoring commit 908fdbacc (2026-09-26).

## Not checked / not run

- No compilation or execution of the artifact (pre-lock route rejects the locked
  surface by design; `dune build`/`make` forbidden by the ask). No UPLC /
  execution-unit measurement.
- The controller-owned datum-schema registry content for `StateV1`: no registry file
  exists in the campaign tree; verified only that the stand-in follows the fixture's
  module→type convention and is disclosed (header `:80-87`, LIMITATIONS `:16`). Module
  resolution is pending-route regardless (the route rejects at TARGET first).
- The other four language artifacts of CU-024 and their VERIFICATION.md /
  LIMITATIONS.md sections — out of scope for this review; not audited (their
  consistency is the controller's per-unit reconciliation).
- The `_build/install/default/bin/adabasic` binary was used as found; it produced
  exactly the logged diagnostic. Freshness beyond that behavior not audited — per the
  ask, a missing/stale executable would have been recorded as a finding; it was
  present and behaved as the gate log describes.
- The w2-r1 CU-023-adabasic sibling dossier was read for dossier format and the
  O-1/O-2 dispositions only; my class scores and the verdict were formed from my own
  runs (checks 1-9) before that read.
- Campaign ledgers beyond the read-only greps above; nothing ledger-side written.
- The translator's self-report (not in the repo; bias control) — not requested, not
  reconstructed.

## Evidence hashes

All files relied on are pinned in the sibling `SHA256SUMS` (repo-relative paths from
`/Users/angerman/Projects/zw3rk/cabol`; corpus paths absolute under
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`,
which was opened read-only and never written).
