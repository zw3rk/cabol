# VERDICT: ACCEPT — CU-138-plutus-apps-use-case-escrow × adabasic (W2 RE-REVIEW round 2, final)

- reviewer: **moonshot-kimi/k3** (Kimi K3, `moonshot-kimi` provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (workspace instructions); review-round
  label per the ask: W2-r2 (campaign plan L-5: revise round 1 of ≤2 — this is the final round for
  these bytes); checks executed and dossier written 2026-09-26.
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- repo HEAD at review: `811403f2302c007aac0c33f40d6bf8dfb0af1e23` ("corpus-idiomatic: W2 revise
  round 1 (L-5) — 39 artifacts corrected per Kimi reviewer dossiers, gates re-run", 2026-09-26
  18:09:58 +0900 — the revise-round commit itself), branch
  `integration/corpus-idiomatic-translation-20260917`; no branch switch, git read-only only
  (`git log -1`, `git status --porcelain` — the latter shows no uncommitted modification to the
  artifact or its companions).
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.abas`
  sha256 `5482b379c4e1c138620c999f7afef98017df1782d6dc358307e2d93c59f85262` — **verified by my own
  `shasum -a 256` this session; matches the ask's pin, the round-1 dossier pin, and the
  `coverage.jsonl` row for this cell (my read-only grep).**
- **a6_confirmed: true** (§6): every locked-surface form the artifact uses is fixture/authority
  sanctioned, and the pre-lock route rejection is reproduced byte-for-byte and logged. Recommended
  coverage disposition per the verdict law: **accepted-pending-route**.
- round-1 dossier audited:
  `lode/language-family/corpus-translation-2026-09-17/reviews/w2-r1/CU-138-plutus-apps-use-case-escrow-adabasic/REVIEW.md`
  (sha256 `a000e73faf48a878b1f1f376b56f5289ac91d3ac1e69793ada806cd64743dc94`, my hash — matches the
  round-1 SHA256SUMS self-pin, so the dossier I audited is the dossier the round-1 reviewer wrote).
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory
  (`reviews/w2-r2/CU-138-plutus-apps-use-case-escrow-adabasic/`, created with `mkdir -p`). No campaign
  ledger was modified — `coverage.jsonl` was read once, read-only, to test ledger/verification
  consistency. No `src/`, `test/`, `Makefile`, `examples/` (beyond reading), or
  locked-surface-migration file was created, modified, or staged. The artifact and its unit
  companions were not modified. No corpus code was executed (corpus files read and hashed only).
  No `dune build` / `make` was run; the parse check used the pre-existing
  `_build/install/default/bin/adabasic` exactly as the ask prescribed.
- bias control: the translator's self-report was not requested and is not in the repo.
  `SOURCE.md`/`LIMITATIONS.md`/`VERIFICATION.md` were treated as controller-assembled claims to
  audit; **none was credited as proof** — every load-bearing claim below was either re-executed this
  session (hashes, parse, greps, reads) or is explicitly attributed to the round-1 dossier for
  byte-identical inputs (§1).

## 0. Verdict in one paragraph

**ACCEPT.** Round 1 returned exactly one blocking finding (F-1, class 3/ABA-22: the LIMITATIONS.md
adabasic section lacked the mandated net-acceptance-relation sentence) and prescribed a one-sentence
correction with the sentence text given in full. The revise lane applied that correction **verbatim**
(LIMITATIONS.md:10, §1 below) and changed nothing else in the unit: the artifact bytes are identical
to the round-1-audited bytes (hash match), SOURCE.md is untouched (hash match), and VERIFICATION.md
was regenerated 2026-09-26 carrying the same parse state I reproduce byte-for-byte this session (§6).
Re-scoring all six classes on the revised unit: fidelity PASS, surface legality PASS, idiomaticity
PASS (F-1 closed), honesty PASS, license/provenance PASS (two carried systemic controller-level
observations, non-blocking), parse evidence PASS with a6_confirmed true. Disposition:
**accepted-pending-route** — the route rejection falls on the fixture's own `TARGET PlutusV3`
spelling; the artifact must never be weakened to satisfy the pre-lock route.

## 1. Round-1 correction verification (procedure step 1)

Round 1 recorded one blocking finding and two non-blocking systemic observations. Each disposition:

### F-1 (class 3, ABA-22) — the only blocking correction: **APPLIED EXACTLY**

Round-1 §3 prescribed: in the adabasic section of `LIMITATIONS.md`, add one sentence —

> "Net acceptance relation: neither weaker nor stronger in general. On deposits whose datum deadline
> equals the instance deadline the artifact is strictly stronger than the source (every Redeem is
> rejected; the source's Refund runs are accepted modulo the PosInf/empty-range tick); it is weaker
> only through the disclosed relocation — a contributor self-declaring an early datum deadline can
> refund before the instance deadline."

The revised `LIMITATIONS.md:10` reads (my full read this session):

> "- Net acceptance relation: neither weaker nor stronger in general. On deposits whose datum
> deadline equals the instance deadline the artifact is strictly stronger than the source (every
> Redeem is rejected; the source's Refund runs are accepted modulo the PosInf/empty-range tick); it
> is weaker only through the disclosed relocation — a contributor self-declaring an early datum
> deadline can refund before the instance deadline."

Character-for-character identical to the prescription after the bullet marker. Placement conforms
(directly after the :9 Redeem bullet, one of the two placements round-1 offered). The sentence also
mirrors the artifact banner (.abas:76-83), so the unit is now internally consistent — the exact
defect round-1 named ("the unit is internally inconsistent and the adabasic section is the outlier")
is closed: all five language sections of the file now carry a net-relation statement (adabasic:10;
siblings confirmed in my read at cabol:23, cardalog:39, karda:53, pascard:70 — line numbers shifted
+1 from round-1's citations by the inserted bullet, content unchanged from round-1's quotes).

**Scope discipline of the revise (verified by hash + full read):**

| File | Round-1 pin | Current hash (my `shasum -a 256`) | Delta |
|---|---|---|---|
| `.abas` artifact | `5482b379…f85262` | `5482b379…f85262` | **none** — as prescribed ("The artifact bytes require no change") |
| `LIMITATIONS.md` | `36237a20…9b566` | `1acf123b…c15643` | the F-1 sentence; the other eight adabasic bullets (now :9, :11–:17) read as round-1 described them at :9–:16; sibling sections match round-1's quoted content |
| `SOURCE.md` | `8aa23a67…4adb6` | `8aa23a67…4adb6` | none |
| `VERIFICATION.md` | `dded3bff…fba3` | `e3bd8dcc…7ff1` | regenerated ("date: 2026-09-26 (regenerated after W2 revise round 1)", :3); the adabasic parse record (:11-14) is unchanged in substance and is reproduced by me byte-for-byte (§6) |

### O-1 / O-2 (systemic, controller-level, non-blocking): carried, unchanged

Round-1 O-1 (header :11 `lane: w2-cu-0138-adabasic` vs ledger `"w2-cu-138-adabasic"` — zero-padding
only, wave-uniform, identical drift present in accepted ledger-pinned bytes) and O-2 (header :10
`date: 2026-09-24` lane-authoring date vs 2026-09-26 controller gate date) were explicitly
dispositioned "NOT a cell correction." The header bytes are unchanged (artifact hash identical), the
ledger row I read still carries `"lane": "w2-cu-138-adabasic"` and `"date": "2026-09-26"` — the
recorded state matches round-1's description exactly. No per-cell action owed; carried as
observations, not findings.

## 2. Class 1 — fidelity (blocking): PASS

The artifact bytes are identical to the bytes round-1 audited with a 381-line full source read; its
fidelity table (round-1 §1) therefore stands. Per re-review honesty I re-derived the load-bearing
citations myself this session rather than crediting them transitively (all from my own `sed -n` /
reads of the pinned corpus source, sha256 `90e45685…ff371` — matches ask/SOURCE.md/header):

- `data Action = Redeem | Refund` at Escrow.hs:175 ✓; `DatumType Escrow = PaymentPubKeyHash` :180 ✓;
  `unstableMakeIsData ''Action` :182 ✓ (tags 0/1 by declaration order — the artifact's
  `CASE Redeem`/`CASE Refund`/`CASE ELSE` totality matches the source's IsData decode failure on any
  other shape).
- `validate` two-arm body ✓: Redeem arm = `escrowDeadline \`after\` txInfoValidRange` +
  `all (meetsTarget …) escrowTargets`; Refund arm = `(escrowDeadline - 1) \`before\`
  txInfoValidRange` + `txSignedBy … (unPaymentPubKeyHash contributor)` — exactly the artifact's
  split: Refund legs spelled (.abas:113 REQUIRE fence, :116 REQUIRE signer), Redeem arm failing
  closed (.abas:108) with the inexpressibility grounding in the banner (.abas:36-53).
- `meetsTarget` legs ✓ (pubkey `valuePaidTo … \`geq\` vl`; script singleton `scriptOutputsAt` +
  `OutputDatumHash` equality + `geq`) — all unsanctioned constructs (ABA-13/ABA-20), all recorded in
  LIMITATIONS.md:9.
- Pinned-helper citations in the banner, spot-checked at the corpus-pinned plutus checkout
  `c3077e3665ff` (Interval.hs sha256 `9e3da7bc…b35`, matches the round-1 pin):
  `lowerBound a = LowerBound (Finite a) True` ✓; `before h (Interval f _) = lowerBound h < f` ✓;
  `after h (Interval _ t) = upperBound h > t` ✓. The Refund-fence equivalence derivation (round-1
  §1.1, exact on both finite bound classes, disclosed PosInf/empty-range tick) stands unrebutted;
  the input bytes and helper bytes are unchanged, and the lane's disclosed uncertainty
  (LIMITATIONS.md:19) was the request to confirm exactly that derivation, which round-1 did.

No policy-bearing literal, branch, operator, or state transition missing/altered/inverted without a
limitations entry. Purpose spending → `SPENDING CONTEXT` (.abas:96), never swapped (A9).

## 3. Class 2 — surface legality (blocking): PASS

Artifact bytes unchanged; round-1 §2's full form inventory stands. My own re-verification against
the authorities this session:

- Locked fixture `test/family/locked_fc01/family_vesting_claim.abas` (sha256 `964b9604…f649d9`,
  matches the style-guide pin and round-1's pin) sanctions, line for line: `CONTRACT`/`END CONTRACT`
  (:1/:15), `TARGET PlutusV3` (:2 — the exact spelling the pre-lock route rejects, §6), `USES
  <Name>V1` (:3), `VALIDATOR` + `SPENDING CONTEXT Ctx` (:5-6), `DIM <x> AS <Type> = Ctx.Datum` (:7),
  `REQUIRE <datum field> IN Ctx.Signers` (:10), `REQUIRE Ctx.ValidityStart >= <datum field>` (:11),
  `ACCEPT` (:13). Every artifact body form (.abas:91-124) is on this list or is the LD-A4
  supplemental below.
- `SELECT CASE REDEEMER` ladder: sanctioned verbatim by the Phase 8 authority
  `PHASE8-DESIGN-ACTIONS.html:753-760` (my `grep -n` this session: `SELECT CASE REDEEMER` /
  `CASE Claim` / `ACCEPT` / `CASE Refund` / `REJECT "refund is unavailable"` / `CASE ELSE` /
  `REJECT "unsupported redeemer"` / `END SELECT`) — including the exact `REJECT "unsupported
  redeemer"` CASE-ELSE message the artifact uses at :121.
- `USES EscrowDatumV1` campaign datum-module stand-in: disclosed at .abas:85-89 and
  LIMITATIONS.md:14; the accepted CU-148/CU-154 pattern (round-1 §2, bytes hash-verified there).
- Apostrophe comments only; no invented syntax, no pre-lock/locked mixing, no pseudo-imports, no
  embedded UPLC (my full read of the 124-line artifact).

Route behavior is not the legality test (rubric §5); sanction is, and every form is sanctioned.

## 4. Class 3 — idiomaticity (quality): PASS — F-1 closed

The round-1 finding was a **records** finding (ABA-22's "Every LIMITATIONS language section must
state the net acceptance relation"), not an artifact-form finding; it is now applied verbatim (§1).
The artifact proper remains the fixture idiom plus the LD-A4 SELECT CASE ladder: naming per ABA-17
(`FamilyPlutusAppsEscrow`, `Escrow`, `Ctx`, `DepositDatum`, PascalCase fields, UPPERCASE keywords),
layout per ABA-18 (4/8/12 indent through the ladder, one statement per line, apostrophe rationale
comments), one REQUIRE per policy condition in source order (ABA-10), and the campaign-accepted long
header analysis block. Zero open findings.

## 5. Class 4 — honesty (blocking): PASS

- The new net-relation sentence (LIMITATIONS.md:10) is **true of the bytes**: stronger on Redeem
  (every Redeem rejected, .abas:108), Refund equal modulo the disclosed PosInf/empty-range tick
  (.abas:66-68, LIMITATIONS.md:15) and the disclosed datum-deadline relocation (.abas:25-34,
  LIMITATIONS.md:11) — the same content as the banner at .abas:76-83, which round-1 §4 independently
  re-derived and found accurate.
- VERIFICATION.md's regenerated adabasic record is accurate: my own parse reproduction this session
  matches it byte-for-byte (§6). No fake verification data; the "regenerated after W2 revise
  round 1" dating is consistent with HEAD being the revise-round commit.
- The lane-uncertainty paragraph (LIMITATIONS.md:19) remains a genuine disclosure, not a concealed
  claim; round-1 resolved both flagged items (fence derivation §1.1 there; bare-REJECT style choice
  sanctioned §1.2 there) and nothing in the revise reopens them.
- SOURCE.md unchanged; its claims (row CC-0138, pin, path, source hash, Apache-2.0, base commit)
  were verified in round 1 against the pinned checkout and remain true of the same bytes (hashes
  match).
- No overstated fidelity, no missing limitation I could identify.

## 6. Class 5+6 — license/provenance (PASS) and parse evidence (PASS; a6_confirmed = true)

**Class 5:** header block (.abas:1-12) unchanged and complete (A1: unit-id, corpus-row, source-repo,
source-commit, source-path, source-sha256 — my hash of the pinned source matches — license
Apache-2.0, purpose spending, base-commit, lane/date — O-1/O-2 carried systemic observations, §1 —
reviewer: queued). A8 clean: Apache-2.0, no GPL/AGPL question (round-1 verified the pinned LICENSE
bytes; the pinned checkout is unchanged).

**Class 6 — my reproduction (exact command run from `/Users/angerman/Projects/zw3rk/cabol`,
pre-existing binary, no build):**

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.abas:92:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Exit 1; the diagnostic is byte-identical to VERIFICATION.md:14, to the ask's recorded mechanical
state, and to the `coverage.jsonl` row for these bytes (my read-only grep: `"parse_exit": 1`,
`"parse_state": "parse-rejected-route-prelock"`, same diagnostic string, `"artifact_sha256":
"5482b379…f85262"`, `"review": "REVISE (W2 round 1) — corrections applied; round-2 re-review
queued"`). A6 determination (rubric §5): (a) every locked-surface form is fixture/authority
sanctioned (§3 — the rejecting line :92 `TARGET PlutusV3` is the fixture's own :2 spelling; the
rejection stems from the pre-lock route's dotted-name demand, not from any unsanctioned construct);
(b) the parse failure is reproduced and logged (VERIFICATION.md:11-14 + this dossier).
**a6_confirmed: true.** Never weaken the artifact to satisfy the pre-lock route.

## 7. Checks run (all this session; each passed unless stated)

1. `shasum -a 256` artifact → `5482b379…f85262` = ask pin = round-1 pin = coverage.jsonl row ✓
2. `shasum -a 256` unit companions → LIMITATIONS.md changed (F-1) `1acf123b…c15643`;
   SOURCE.md unchanged `8aa23a67…4adb6`; VERIFICATION.md regenerated `e3bd8dcc…7ff1` ✓ (§1 table)
3. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic reproduced
   byte-for-byte ✓ (§6)
4. Full reads: artifact (124 lines), LIMITATIONS.md (73 lines, all five language sections),
   SOURCE.md, VERIFICATION.md, round-1 REVIEW.md + SHA256SUMS, REVIEW-RUBRIC.md, locked fixture
   `test/family/locked_fc01/family_vesting_claim.abas` (hash `964b9604…f649d9` = style-guide pin)
5. Corpus source spot-check (`sed -n '170,215p'` pinned Escrow.hs): Action :175, DatumType :180,
   unstableMakeIsData :182, meetsTarget legs, validate two-arm body ✓; source hash
   `90e45685…ff371` = ask/header/SOURCE.md ✓
6. Pinned-helper spot-check (`sed -n` pinned Interval.hs `c3077e3665ff`, hash `9e3da7bc…b35` =
   round-1 pin): `lowerBound` ✓, `before` ✓, `after` ✓ — the banner's fence citations are accurate ✓
7. Phase 8 authority: `grep -n "SELECT CASE REDEEMER" -A 12 PHASE8-DESIGN-ACTIONS.html` → LD-A4
   supplemental form at html:753-760 incl. `REJECT "unsupported redeemer"` ✓; file hash
   `454ed2ab…9bf4` = round-1 pin
8. Style guide: `grep -n "ABA-22" -A 12 sections/adabasic.md` → the posture ladder + "Every
   LIMITATIONS language section must state the net acceptance relation against the source"
   (adabasic.md:368-380) — the rule F-1 enforced; file hash `a7f5bde4…ba59` = round-1 pin ✓
9. Ledger consistency (read-only grep): coverage.jsonl CU-138×adabasic row — sha/parse_exit/
   parse_state/diagnostic all match my reproduction; review field names this round-2 re-review ✓
10. `git log -1` → HEAD `811403f23` (the W2 revise-round-1 commit); `git status --porcelain` on the
    artifact/companion paths → clean (read-only; no branch switch, no staging) ✓

## 8. Not checked / not done

- The full 381-line source re-read and the from-first-principles Refund-fence re-derivation were
  executed in round 1 on **byte-identical** artifact, source, and helper inputs (all hashes
  re-verified by me this session); I audited that dossier (its self-pin matches my hash of it) and
  re-derived the load-bearing citations by spot-check (§2) rather than redoing every line. Nothing
  in the revise touched those inputs.
- No `dune build` / `make` (forbidden by the ask); the parse used the pre-existing installed binary
  exactly as prescribed.
- No corpus code executed (read/hash only); the corpus checkout is a directory snapshot — git-object
  provenance of the pin dirs not independently confirmed (same scope as round 1).
- Sibling-language artifacts of this unit (cabol/cardalog/karda/pascard) are out of scope for this
  per-artifact review; their LIMITATIONS.md sections were read only to confirm the cross-section
  net-relation consistency that F-1 cited (holds: each section carries its net-relation statement,
  per-surface postures differ by capability as their sections state).
- L-5 authorship-process provenance (which lane instance authored the bytes) is not recorded in the
  repo — bias control honored by construction.

## 9. Verdict law application (final round)

All round-1 corrections are applied (F-1 verbatim; O-1/O-2 explicitly not cell corrections), and the
six classes pass with zero findings: class 1 PASS, class 2 PASS, class 3 PASS (F-1 closed), class 4
PASS, class 5 PASS, class 6 PASS with **a6_confirmed true**. Verdict: **ACCEPT**; recommended
coverage recording per the ask's verdict law: **accepted-pending-route** (route rejects the
fixture-sanctioned `TARGET PlutusV3` spelling; the failure is reproduced and logged). This is the
final round for these bytes (plan L-5); no REVISE correction is outstanding and no class-4 trigger
exists, so neither REVISE nor REJECT is on the table.
