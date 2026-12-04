# VERDICT: ACCEPT — CU-018-cardano-foundation-template-escrow-scalu × adabasic (W2 round 1)

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md)
- date: 2026-09-22 per the dispatch's reviewer-identity block; session executed 2026-09-26 host time
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified to
  exist this session (`git cat-file -e` OK; `git log -1` shows commit date 2026-09-18)
- repo HEAD at review time: `908fdbacc72c54f25a4438a6d71754546eabaf98` ("corpus-idiomatic: W2
  authoring (T-19/T-12) — 120 artifacts across 24 units, …", 2026-09-26), branch
  `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-018-cardano-foundation-template-escrow-scalu/CU-018-cardano-foundation-template-escrow-scalu.abas`
  sha256 `5e0cceaa9fb2a3953482dd35bcadff986ae88bde7e13e6203358b3b36754af78` — verified by my own
  `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl row
  (`artifact_sha256`, sha-pinned to the bytes I reviewed)
- recommended recording: **accepted-pending-route** (a6_confirmed = **true** — every locked-surface
  form the artifact uses is fixture/Phase-8/style-guide sanctioned (§2), and the parse failure is
  reproduced by me and logged in VERIFICATION.md byte-identically (§6))
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w2-r1/CU-018-cardano-foundation-template-escrow-scalu-adabasic/`, created
  with `mkdir -p`). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`), `src/`, `test/`, `Makefile`, `examples/`
  file, or locked-surface-migration file was created, modified, or staged; the artifact was not
  modified; no corpus code executed (corpus files read and hashed only); git used read-only
  (`log`, `cat-file`); no builds run (the pre-existing `_build/install/default/bin/adabasic`
  binary was invoked for the prescribed parse gate only). Campaign ledgers were **read** only,
  to audit header↔ledger consistency per ABA-24(2) and the W1-r1/W2-r1 precedent.

## 0. Verdict in one paragraph

The artifact is a correct, honest, fully sanctioned locked-surface translation of the Cardano
Foundation Scalus escrow template's spending validator: the datum decode is carried by the
fixture-shaped `DIM` (ABA-07), the three-arm redeemer dispatch with total `CASE ELSE` is the
LD-A4 sanctioned supplemental form, and every arm fails closed (ABA-22 rung b) with each source
leg enumerated in per-arm comments with exact `EscrowValidator.scala` line citations and recorded
again in LIMITATIONS.md — the accepted CU-017 reject-all ladder shape (ABA-22's own DO example)
applied to a source whose only expressible legs (the two signature checks) would, if spelled
alone, authorize the signing party to drain the escrow. Every testable claim in the header
banner, SOURCE.md, LIMITATIONS.md and VERIFICATION.md re-derived true this session, including the
pinned-scalus boundary groundings (verified line-exact) and the parse diagnostic (reproduced
byte-for-byte). The only blemishes are two wave-wide, ask-pinned header-token drifts (lane-id
zero-padding, header date) that the campaign's accepted W1 bytes carry identically and that the
W1-r2 CU-040 final dossier ruled controller-level carry-forwards, not cell defects; I record them
as systemic observations (§5, S-1/O-1) and score ACCEPT.

## 1. Fidelity (blocking) — PASS

Source of record read IN FULL this session (185 lines):
`…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/escrow/fullstack/scalus/EscrowValidator.scala`,
sha256 `0f01f2ac3e639e613358d014a935a594b116d748376edb8d837932c27f66ca1a` — my own
`shasum -a 256` matches the dispatch value, the artifact header (`.abas:6`), SOURCE.md (:9) and
the units.jsonl row (`source_sha256`).

Every policy-bearing element of the source is either traceable in the artifact or recorded in
LIMITATIONS.md; nothing is silently simplified:

| Source element (EscrowValidator.scala line) | Disposition | Evidence |
|---|---|---|
| Datum `Config(seller, buyer, escrowAmount, initializationAmount)` (:14-20) | rendered as the decoded datum type | `DIM EscrowConfig AS Config = Ctx.Datum` (`.abas:73`) + schema note (`.abas:56-62`) naming the source's own type and shape; LIMITATIONS adabasic entry (:16) |
| Redeemer `enum Action: Deposit/Pay/Refund` (:28-31) + total decode `redeemer.to[Action]` (:53) | rendered | `SELECT CASE REDEEMER` (`.abas:75`) with `CASE Deposit/Pay/Refund` (:76,:90,:102) and `CASE ELSE REJECT "unsupported redeemer"` (:114-117, comment cites :53) |
| Missing-datum `datum.getOrFail("Datum not found")` + typed decode `receivedData.to[Config]` (:51-52) | carried by the surface boundary | `.abas:70-73` comment; LD-A3/ABA-07 DIM semantics (missing/malformed datum rejects at the DIM); LIMITATIONS implicitly via boundary (header `.abas:52-53`) |
| Own-input/address/inputs/balance boundary machinery `findOwnInputOrFail`, `findOwnInputsByCredential`, `Utils.getAdaFromInputs` (:54-57) | recorded gap | LIMITATIONS :12-13 (ABA-08/ABA-13/ABA-20); header banner `.abas:30-32` ("sums this surface cannot spell") |
| Deposit: `isSignedBy(buyer)` (:76-79) | expressible leg, documented not spelled | comment `.abas:77-80` ("expressible as EscrowConfig.Buyer IN Ctx.Signers"); spelling omission justified at LIMITATIONS :17 (dead policy before unconditional REJECT; CU-040 precedent — verified, see §4) |
| Deposit: exactly one contract output (:85-86), exactly one buyer output (:88) | recorded gap | comment `.abas:80-81` cites :85-88; LIMITATIONS :9 |
| Deposit: `contractBalance === initializationAmount` (:90-93) | recorded gap | comment `.abas:81-83` cites :90-93; LIMITATIONS :9 |
| Deposit: contract output = `escrowAmount + initializationAmount` (:95-100) | recorded gap | comment `.abas:83-85` cites :95-100; LIMITATIONS :9, :15 |
| Deposit: inline datum preserved byte-identical (`inlineData === receivedData`, else fail) (:102-109) | recorded gap | comment `.abas:85-88` cites :102-109; LIMITATIONS :14 |
| Deposit arm outcome | fail-closed `REJECT "deposit cannot be verified"` (`.abas:89`) — ABA-22 rung b | net relation "strictly stronger" stated in header `.abas:44-50` and LIMITATIONS :9 — accurate: artifact accepts no Deposit, source accepts well-formed deposits |
| Pay: `contractBalance === escrowAmount + initializationAmount` (:117-120) | recorded gap | comment `.abas:93-94` cites :117-120; LIMITATIONS :10 |
| Pay: `sellerOutputs.nonEmpty`, `buyerOutputs.nonEmpty` (:122-135) | recorded gap | comment `.abas:94-95` cites :122-135; LIMITATIONS :10 |
| Pay: `isSignedBy(buyer)` (:137-140) | expressible leg, documented not spelled | comment `.abas:96-97`; LIMITATIONS :10, :17 |
| Pay: seller outputs total exactly `escrowAmount + initializationAmount` (:142-147) | recorded gap | comment `.abas:97-100` cites :142-147; LIMITATIONS :10, :15 |
| Pay arm outcome | fail-closed `REJECT "payment cannot be verified"` (`.abas:101`) | LIMITATIONS :10 ("strictly stronger") — accurate |
| Refund: `contractBalance === escrowAmount + initializationAmount` (:155-158) | recorded gap | comment `.abas:105-106` cites :155-158; LIMITATIONS :11 |
| Refund: non-empty seller/buyer outputs (:160-173) | recorded gap | comment `.abas:106-107` cites :160-173; LIMITATIONS :11 |
| Refund: `isSignedBy(seller)` (:175-178) | expressible leg, documented not spelled | comment `.abas:107-108`; LIMITATIONS :11, :17 |
| Refund: buyer outputs total exactly `escrowAmount` (:180-183) | recorded gap | comment `.abas:109-110` cites :180-183; LIMITATIONS :11 |
| Refund arm outcome | fail-closed `REJECT "refund cannot be verified"` (`.abas:113`) | LIMITATIONS :11 ("strictly stronger") — accurate |
| Purpose: `spend` override only (spending) | preserved, never swapped | `SPENDING CONTEXT Ctx` (`.abas:69`); header `.abas:53-54` (non-spend purposes reject at the purpose constraint); catalogue row CC-0018 "Script purpose: Spending" (my grep of contract_catalogue.jsonl) |

Posture adjudication (ABA-22): rung (b) fail-closed is the sanctioned choice here — the only
expressible legs are the two signature memberships, and accepting on a signature alone would let
that signer consume the escrow while keeping the funds the arm must move (header `.abas:41-48`
makes exactly this argument; the rung-(a) alternative is discussed and rejected in LIMITATIONS
:20 with reasoning). Whole-policy reject-all with one message per arm is ABA-22's own DO example
(sections/adabasic.md:374-379, citing CU-017). The CU-017 accepted bytes (hash-pinned in
SHA256SUMS) are the same ladder shape. Net acceptance relation is stated in both required places
(header `.abas:44-50`; LIMITATIONS :9-11) per ABA-22's mandatory sentence, and is accurate:
artifact accepts no spends; source accepts its three action shapes under preconditions; empty ⊂
source-accepted — strictly stronger.

Line-citation spot-checks (all verified against my full read of the source): :14-20 Config ✓,
:28-31 Action ✓, :51-52 getOrFail/to ✓, :53 redeemer decode ✓, :54-57 boundary ✓, :69-110
handleDeposit span ✓, :112-148 handlePay ✓, :150-184 handleRefund ✓, per-leg cites :76-79,
:85-88, :90-93, :95-100, :102-109, :117-120, :122-135, :137-140, :142-147, :155-158, :160-173,
:175-178, :180-183 ✓ — each matches the require/val it names. Header remark
"EscrowValidator.spend, EscrowValidator.scala:43-67" spans the `@Compile object` opener (:43-44)
plus the `spend` body (:45-67); substance correct, non-blocking citation width.

## 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned by the locked fixture, the Phase 8 authority, or the
style guide; no invented syntax, no pre-lock forms, no cross-language leakage (ABA-19 clean):

| Artifact form (line) | Sanction |
|---|---|
| `CONTRACT FamilyEscrow` / `END CONTRACT` (:64, :120) | fixture `family_vesting_claim.abas:1,15`; ABA-01 skeleton |
| `TARGET PlutusV3` (:65) | fixture :2; ABA-03 DO (the pre-lock route's demand for the dotted spelling is precisely the A6 evidence, §6) |
| `USES ConfigV1` (:66) | fixture :3 form (`USES VestingDatumV1`); campaign datum-module stand-in convention disclosed in schema note `.abas:56-62` and LIMITATIONS :16 (no schema products resolve at base `2c2700dcc`); same convention as accepted sibling cells |
| `VALIDATOR Escrow` + `SPENDING CONTEXT Ctx` (:68-69) | fixture :5-6; ABA-04 |
| `DIM EscrowConfig AS Config = Ctx.Datum` (:73) | fixture :7; ABA-07; LD-A3 typed-local decode |
| `SELECT CASE REDEEMER` / `CASE Deposit` / `CASE ELSE` / `END SELECT` (:75-118) | LD-A4 supplemental form, verified verbatim at PHASE8-DESIGN-ACTIONS.html (`id="ld-a4"`, HTML lines 753-760: `SELECT CASE REDEEMER … CASE Claim … CASE Refund … CASE ELSE … END SELECT`); ABA-12 |
| `REJECT "…"` quoted messages (:89, :101, :113, :117) | LD-A4 example `REJECT "refund is unavailable"` / `REJECT "unsupported redeemer"`; ABA-06 DO (`REJECT "unknown vault action"`, FC05 `port.abas:25` — my grep) |
| apostrophe comments throughout (:1-62, :70-72, …) | LD-A3 comment form; ABA-02/ABA-18; fixture :9 |
| 4-space indent per level, one statement per line, uppercase keywords | fixture layout; ABA-18 |

Forms deliberately absent and correctly so: no `WITH`/`MATCH`/`TRANSACTION_*` pre-lock forms
(ABA-04/ABA-09/ABA-12 DON'Ts), no loops (ABA-13), no invented context fields (ABA-08), no
identity literals (ABA-16/FAM-2), no `REQUIRE … ELSE` or numeric reject codes (ABA-06 DON'T), no
boolean combinators (ABA-20 row). The decoded local `EscrowConfig` is never referenced in policy
statements — that matches the accepted CU-017 bytes exactly (same shape: `DIM` then unconditional
per-arm `REJECT`s); the DIM carries the missing/malformed-datum rejection semantics.

## 3. Idiomaticity (quality) — PASS

Reads like the canonical family for this posture: fixture skeleton (ABA-01), top apostrophe
provenance block (ABA-02), `Family<Unit><Phrase>` PascalCase contract name `FamilyEscrow`
(ABA-17; direct sibling pattern: CU-017's accepted `FamilyEscrowSwap`), short context `Ctx`,
PascalCase typed local and datum fields, uppercase keywords (ABA-17/ABA-18), decode-once DIM
(ABA-07), explicit `CASE ELSE` totality (ABA-12/LD-A4), one quoted `REJECT` per arm (ABA-06).
Per-arm comments enumerate each owed source leg with exact line citations — the accepted CU-017
commenting idiom strengthened with A2 traceability detail. Nothing non-idiomatic to cite; no
rewrite suggestions.

## 4. Honesty (blocking) — PASS

Every claim I could test re-derived true this session:

- **Artifact sha256** `5e0cceaa…` — my `shasum -a 256` matches dispatch + coverage.jsonl ✓
- **Source sha256** `0f01f2ac…` (header :6, SOURCE.md :9, units.jsonl) — my own hash of the
  pinned file matches ✓
- **Boundary groundings** (header `.abas:26-32`): against the pinned library copy
  `repositories/scalus3/scalus/ea3f939bdc3b/…/v3/Contexts.scala` (exists; my read):
  `isSignedBy` at :1093-1094 is exactly `def isSignedBy(pubKeyHash: PubKeyHash): Boolean =
  self.signatories.contains(pubKeyHash)` ✓; `object Utils` opens at :1203 and holds
  `getAdaFromOutputs` (:1242-1244: `outputs.map(_.value.getLovelace).foldLeft(BigInt(0))(_ + _)`)
  and `getAdaFromInputs` (:1268-1270: `inputs.map(_.resolved.value.getLovelace).foldLeft(...)`)
  — lovelace folds exactly as characterized ("sums this surface cannot spell") ✓. This also
  resolves the sibling lanes' uncertainty (LIMITATIONS cabol/pascard sections: "no definition in
  the pinned repo tree") — the adabasic lane grounded the helpers in the pinned *library* copy,
  which is where they live.
- **Schema-note claims**: CU-017 uses `USES EscrowDatumV1` (my read of CU-017 `.abas:32`) —
  "deliberately distinct" ✓; the `ConfigV1` textual collision with CU-008 is real (CU-008
  `.abas:59` `USES ConfigV1` for the bet's Config, different shape — my grep) and is disclosed in
  LIMITATIONS :20 ✓.
- **CU-040 precedent** (LIMITATIONS :17 — signature legs documented in comments, no
  REQUIRE-before-REJECT dead policy): verified — accepted CU-040 bytes document "the owner
  signature (:112-115, expressible as …" in comments with unconditional `REJECT "… cannot be
  verified"` arms (my grep of CU-040 `.abas:96,116,131,145`) ✓.
- **"Date header 2026-09-24 and unit slug taken verbatim from the work order"** (LIMITATIONS
  :18): consistent with my wave sweep — all 24/24 W2 adabasic headers carry 4-digit lanes and
  date 2026-09-24 (my loop over every W2 `.abas`) ✓; disclosed, not hidden.
- **Net acceptance relation** ("strictly stronger", header :44-50; LIMITATIONS :9-11): accurate
  against the artifact's bytes (no ACCEPT anywhere; verified by full read) ✓.
- **VERIFICATION.md** parse record: reproduced byte-for-byte by my own run (§6) — no fake
  verification data ✓.
- No fidelity overstatement anywhere: the artifact claims to accept nothing and its bytes reject
  everything.

## 5. License/provenance (blocking) — PASS, with two systemic controller-level observations

Header inventory (`.abas:1-12`): `unit-id` ✓, `corpus-row` CC-0018 ✓ (catalogue row: "Cardano
Foundation template — Escrow (Scalus)", category Escrow, purpose Spending — my grep of
contract_catalogue.jsonl), `source-repo` ✓, `source-commit` `cbc86fc5…` ✓ (checkout path +
units.jsonl), `source-path` ✓, `source-sha256` ✓ (my hash), `license: MIT` ✓ (catalogue row +
pinned repo LICENSE is MIT, "Copyright (c) 2025 Cardano Foundation" — my read; A8 clean, no
GPL/AGPL question), `purpose: spending` ✓, `base-commit` `2c2700dcc…` ✓ (exists, my
`git cat-file -e`), `reviewer: queued` ✓ (correct for a first review round per the ask's
reviewer-field law and ABA-24(1)). Header precedes `CONTRACT` as an apostrophe block (ABA-02).
A1 complete.

**S-1 (systemic, controller-level — NOT a cell correction):** header `.abas:11` reads
`lane: w2-cu-0018-adabasic`; the coverage.jsonl row for this exact artifact (sha-pinned to the
bytes I reviewed) records `"lane": "w2-cu-018-adabasic"` — a zero-padding-only difference in the
unit number; wave prefix, `cu` namespace, unit slug and language suffix all match ABA-24(2). The
W2 wave is internally uniform (my own sweep this session: 24/24 W2 adabasic headers carry the
four-digit shape — `w2-cu-0006` … `w2-cu-0212`), so no per-cell edit could converge without
desynchronizing the wave. The identical drift sits in **accepted, ledger-pinned W1 bytes**:
CU-001 header `w1-cu-0001-adabasic` vs ledger `w1-cu-001-adabasic`, CU-040 header
`w1-cu-0040-adabasic` vs ledger `w1-cu-040-adabasic` (both verified by me this session: header
lines read directly; ledger rows read from coverage.jsonl; CU-040's current bytes hash
`bc6798de…` = the accepted pinned bytes), and the W1-r2 CU-040 final dossier ruled the analogous
conflict "systemic … NOT a cell correction" (its S-1, verified verbatim). Same disposition here:
record, reconcile wave-wide at the controller, do not revise the cell.

**O-1 (systemic, controller-level):** header `.abas:10` `date: 2026-09-24` vs SOURCE.md:12
"Translation date: 2026-09-26", VERIFICATION.md:3 "date: 2026-09-26 (W2 authoring gate)", and the
coverage row's `"date": "2026-09-26"`. LIMITATIONS :18 discloses the header tokens were taken
verbatim from the work order — 2026-09-24 is the wave's ask-pinned label; the artifact was
committed in the W2 authoring batch `908fdbacc` (2026-09-26, my `git log`). Identical drift was
carried as non-blocking in W1 (accepted CU-001/CU-040 bytes carry header 2026-09-22 vs ledger
2026-09-23 — verified as above; W1-r2 CU-040 O-2: "a wave-wide convention question for the
controller; not a cell defect", verified verbatim). Same disposition.

**Divergence note (honesty to the controller):** the sibling W2-r1 adabasic reviews split on
these two tokens — CU-007/CU-008/CU-012 scored them REVISE (class-5 header corrections);
CU-006 scored them systemic non-blocking observations, as I do here. My reasons for the CU-006
disposition: (a) the campaign's own consistency record — the identical drift is inside accepted,
sha-pinned W1 bytes, and the W1-r2 final dossier expressly ruled it controller-level; (b) the
tokens are ask-pinned, so a per-cell "correction" would order the revise lane to disobey its work
order; (c) the wave is uniform (24/24), so any fix is one mechanical controller sweep + re-gate
regardless of per-cell verdicts; (d) a REVISE burns one of the two L-5 revise rounds on
comment-line tokens while the policy body is correct as written. If the controller prefers the
CU-008 reading, the correction is exactly two comment-line tokens (`.abas:10` → `date:
2026-09-26`, `.abas:11` → `lane: w2-cu-018-adabasic`); my A6 confirmation below carries to those
bytes since the policy body (:64-120) is untouched.

## 6. Parse evidence (blocking) — PASS; a6_confirmed = true

VERIFICATION.md adabasic section (:11-14) records: command `dune exec adabasic -- parse
<artifact>` (executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`…CU-018-cardano-foundation-template-escrow-scalu.abas:65:1: [ABAS-E2101] TARGET requires a
dotted target name`.

My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-018-cardano-foundation-template-escrow-scalu/CU-018-cardano-foundation-template-escrow-scalu.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-018-cardano-foundation-template-escrow-scalu/CU-018-cardano-foundation-template-escrow-scalu.abas:65:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to VERIFICATION.md and to the dispatch's expected first diagnostic line. Line 65
is `TARGET PlutusV3` — the locked-surface spelling (fixture :2) rejected by the pre-lock route,
which still wants the dotted `TARGET Cardano.PlutusV3` (ABA-03 DON'T documents the pre-lock
spelling; the style guide's parse-route note, sections/adabasic.md:29-33, states the route at
this base rejects the locked fixture itself). This is the A6 evidence state, not a defect.
A6 determination: (a) every locked-surface form the artifact uses is fixture/Phase-8/style-guide
sanctioned (§2 table) — nothing unsanctioned contributes to the rejection; (b) the parse failure
is reproduced and logged (here and in VERIFICATION.md). **a6_confirmed = true** →
accepted-pending-route per rubric §5. No weakening of the artifact is requested or permitted.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on the artifact → `5e0cceaa…` == dispatch value == coverage.jsonl
   `artifact_sha256` ✓
2. `shasum -a 256` on the corpus source of record → `0f01f2ac…` == dispatch/header/SOURCE.md/
   units.jsonl ✓
3. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic byte-identical to
   VERIFICATION.md :14 ✓ (exact command and output in §6)
4. Full reads: artifact (120 lines), corpus source (185 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md, locked fixture
   `family_vesting_claim.abas`, CU-017/CU-040/CU-008 `.abas` precedent artifacts ✓
5. Phase 8 authority LD-A4 supplemental `SELECT CASE REDEEMER` form verified verbatim
   (PHASE8-DESIGN-ACTIONS.html `id="ld-a4"` block, HTML lines 746-764, my grep/sed) ✓
6. Pinned scalus library groundings: `sed -n` over
   `…/scalus3/scalus/ea3f939bdc3b/…/v3/Contexts.scala` — isSignedBy :1093-1094,
   getAdaFromOutputs :1242-1244, getAdaFromInputs :1268-1270, `object Utils` :1203 ✓
7. Corpus catalogue row CC-0018 via `grep` on `catalogue/tables/contract_catalogue.jsonl`
   (title, category Escrow, purpose Spending) ✓; pinned repo LICENSE read (MIT) ✓
8. coverage.jsonl row for this artifact read (lane `w2-cu-018-adabasic`, date 2026-09-26, state
   `mechanical-gate-passed`, sha match); units.jsonl row read (CC-0018, MIT, source pin/sha) ✓
9. Wave-uniformity sweep: looped `grep` over all 24 W2 `.abas` headers — all carry 4-digit
   `w2-cu-0NNN`-shape lanes and `date: 2026-09-24` ✓
10. W1 precedent verification: CU-001/CU-040 header lines vs coverage.jsonl ledger lanes/dates
    (identical drift in accepted bytes); W1-r2 CU-040 REVIEW.md S-1/O-2 dispositions read
    verbatim; W2-r1 sibling verdict lines (CU-006 ACCEPT, CU-007/CU-008/CU-012 REVISE) read ✓
11. `git cat-file -e 2c2700dcc…` + `git log -1` (base commit exists, 2026-09-18); `git log -1`
    HEAD (`908fdbacc`, 2026-09-26) — read-only ✓
12. FC05 `port.abas:25` `REJECT "unknown vault action"` idiom spot-check (my grep) ✓

## What I did NOT check

- The sibling four languages' artifacts in this unit directory (cabol/cardalog/karda/pascard) —
  out of scope for this cell review; their LIMITATIONS sections were read only where the adabasic
  lane's claims referenced them (cross-lane consistency is controller-reconciled).
- The W2 work-order document itself (the lane's "taken verbatim from the work order" claim for
  the date/slug tokens is corroborated by the 24/24 wave uniformity but I did not read the WO
  file).
- Any compile/evaluation beyond the prescribed parse gate (none is named for this route; no
  builds run, per instruction).
- The translator's self-report — not in the repo, not requested, not reconstructed (bias
  control, plan §9). SOURCE.md/LIMITATIONS.md were treated as claims under audit, none credited
  as proof.
- `dune exec adabasic -- parse` form of the command — I ran the installed binary directly, per
  VERIFICATION.md's own note "(executed via _build/install/default/bin/adabasic)" and the ask's
  named reproduction command.
