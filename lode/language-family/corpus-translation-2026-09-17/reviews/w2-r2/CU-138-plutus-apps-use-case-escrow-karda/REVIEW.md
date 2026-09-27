# Senior re-review — CU-138-plutus-apps-use-case-escrow × karda (W2 round 2, L-5 final round)

**VERDICT: ACCEPT** — coverage **accepted-pending-route**. Both round-1
blocking findings (F-1 lane token, F-2 date token) are corrected exactly as
prescribed, and the git record proves the revise touched nothing else. All six
rubric classes pass on the revised bytes. **a6_confirmed: true** — every
locked-surface form is authority-sanctioned and the pre-lock route rejection is
reproduced and logged (exit 1, `karda syntax line 1, column 1-line 1, column 1:
unexpected character`), so the route rejection is evidence, not a defect.

- Revise rounds used by this artifact: 1 of 2 (this is round 2, the final
  round; no further revise is possible).

## 0. Reviewer identity and independence

- Reviewer model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh
  context, reasoning max. Review provider per the user's 2026-09-24 third
  substitution (CLAUDE.md). Reviewer is not the author lane.
- Review date: 2026-09-26. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified ancestor of HEAD
  (`git merge-base --is-ancestor 2c2700dcc… HEAD` → exit 0; HEAD = `811403f23`,
  the W2 revise-round-1 commit, 2026-09-26 18:09:58 +0900).
- Bias control (plan §9): the translator's self-report is not in the repo and
  was not requested. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited
  as claims only; every testable claim I relied on was checked against the
  pinned corpus source, the campaign ledger, the style authorities, or my own
  command runs in this session.
- Writes: only this REVIEW.md and the sibling SHA256SUMS, inside
  `lode/language-family/corpus-translation-2026-09-17/reviews/w2-r2/CU-138-plutus-apps-use-case-escrow-karda/`.
  No ledger, src/, test/, Makefile, examples/ writes; no dune build / make; no
  corpus code executed.

## 1. Hash verification

| Item | Expected | Actual (my `shasum -a 256`) | ✓ |
|---|---|---|---|
| Revised artifact `.karda` | `2df10442…ff0b7e` (per ask) | `2df10442de62ad17d3f230dc404472ed05d6a4d3df945dd61a8a43bd21ff0b7e` | ✓ |
| Corpus source `Escrow.hs` | `90e45685…ff371` (round-1 pin) | `90e4568558ca3669da822dabb467b2da2a15c4d6881485a87e231025282ff371` | ✓ |

`git status --porcelain` on the unit directory is empty — the reviewed bytes are
the committed revise-round-1 bytes (`811403f23`).

## 2. Round-1 correction verification (both blocking findings)

Round-1 verdict was REVISE with exactly two class-5 findings and zero findings
elsewhere. Diff of the artifact between the authoring commit (`908fdbacc`) and
the revise commit (`811403f23`):

```
-/ date: 2026-09-24
-/ lane: w2-cu-0138-karda
+/ date: 2026-09-26
+/ lane: w2-cu-138-karda
```

That is the entire diff — two lines, no other byte changed.

- **F-1 (lane token) — CORRECTED EXACTLY.** `…karda:11` now reads
  `/ lane: w2-cu-138-karda`, matching the round-1 prescription and the ledger
  (`coverage.jsonl` CU-138 × karda row: `"lane": "w2-cu-138-karda"`). This
  satisfies KRD-19(2) ("Lane ids are unit-based, `wave-<unit-slug>-karda`,
  matching coverage.jsonl" — verified in `sections/karda.md` :326–327).
- **F-2 (date token) — CORRECTED EXACTLY.** `…karda:10` now reads
  `/ date: 2026-09-26`, matching the round-1 prescription, SOURCE.md :12
  ("Translation date: 2026-09-26"), and the ledger (`"date": "2026-09-26"`).

The ledger row itself was updated by the controller and is internally
consistent with the revised artifact: `"artifact_sha256":
"2df10442…ff0b7e"`, `"review": "REVISE (W2 round 1) — corrections applied;
round-2 re-review queued"`, `"parse_state": "parse-rejected-route-prelock"`,
`"gate_verdict": "OK"` (row read in full in this session).

## 3. Re-score of the six rubric classes on the revised bytes

### Class 1 — Fidelity (blocking): PASS, no finding

The revise changed only header tokens :10–11 (§2), so the round-1 fidelity
analysis carries over byte-for-byte. I independently re-verified the load-
bearing source citations against the pinned corpus in this session
(`…/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Escrow.hs`):
:175 `data Action = Redeem | Refund`; :179 `RedeemerType Escrow = Action`;
:180 `DatumType Escrow = PaymentPubKeyHash`; :207–215 `validate` with the
Redeem fence `escrowDeadline \`after\` txInfoValidRange` (:211, message
"escrowDeadline-after"), `all (meetsTarget …) escrowTargets` (:212), the
Refund fence `(escrowDeadline - 1) \`before\` …` (:214) and
`txSignedBy … contributor` (:215); :217–222 `typedValidator` via
`V2.mkTypedValidatorParam`. Every policy-bearing element is represented or
recorded (redeemer dispatch, both fences, meetsTarget traversal, parameter
record, datum ABI deviation, off-chain machinery) — none silently dropped;
the fail-closed posture with the mandatory "strictly stronger — rejects every
transaction" net-relation sentence is stated in the header (:96–98) and
LIMITATIONS (karda bullet 5). Purpose preserved: spending (A9).

### Class 2 — Surface legality (blocking): PASS, no finding

Forms unchanged by the revise; re-checked against the locked fixture
(`test/family/locked_fc01/family_vesting_claim.karda`, sha256 `ad279f33…` —
byte-identical to the round-1 pin, re-read in this session): slash-comment
header; `imports:\`PlutusV3\`EscrowDatumV1;` (:128, fixture :2 shape; datum
module disclosed header :100–110 per the fixture-convention precedent);
named policy lambda `escrowLogic:{[tx;datum] … 0b };` (:134–141, fixture
:3–7; `0b` reject per Phase 8, pin `454ed2ab…` unchanged);
`compiledValidator:PlutusV3.spendingValidator[EscrowDatumV1.EscrowDatum;
escrowLogic];` (:145–148, fixture :10–13);
`PlutusV3.exportValidator[\`compiledValidator;compiledValidator];` (:151,
fixture :16). No invented syntax, no pseudo-imports, no embedded UPLC (A7
clean).

### Class 3 — Idiomaticity (quality): PASS, no finding

Unchanged skeleton and comment voice; mirrors the fixture's four-part shape
and standing remarks (artifact :143–144 / fixture :9; artifact :150 /
fixture :15). Nothing non-idiomatic introduced by the revise.

### Class 4 — Honesty (blocking): PASS, no finding

Companion docs re-read in this session. SOURCE.md is byte-identical to the
round-1-pinned bytes (`8aa23a67…`) and every field checks out: row CC-0138
(catalogue: "plutus-apps use case — Escrow", canonical "Escrow", purpose
"Spending" — row read in this session), pin `dbafa0ffdc1b…`, path, sha256
(§1), license Apache-2.0 (`LICENSE` head: "Apache License / Version 2.0,
January 2004", sha256 `69ce9460…`), translation date 2026-09-26. VERIFICATION.md
(regenerated 2026-09-26, `e3bd8dcc…`) karda section (:32–35) records exit 1,
`parse-rejected-route-prelock`, and the exact diagnostic — reproduced
byte-exact by my own run (§4). LIMITATIONS.md (updated, `1acf123b…`) karda
bullets 1–9 match the artifact's recorded dispositions; lane uncertainties
are openly flagged; no overstatement anywhere (the artifact claims the weakest
possible fidelity: strictly stronger, accepts nothing). No fabricated
verification data.

### Class 5 — License/provenance (blocking): PASS, no finding

Full header re-audited (:1–12): unit-id ✓, corpus-row CC-0138 ✓,
source-repo/commit/path/sha256 ✓ (verified against the pinned tree), license
Apache-2.0 ✓, purpose spending ✓, base-commit ✓ (ancestor of HEAD), date
2026-09-26 ✓ (F-2 corrected; agrees with SOURCE.md and the ledger), lane
w2-cu-138-karda ✓ (F-1 corrected; agrees with the ledger per KRD-19(2)),
reviewer `queued` ✓ (correct pre-ACCEPT per KRD-19(1): "filled ONLY by the
controller … after ACCEPT" — `sections/karda.md` :324–325).

### Class 6 — Parse evidence (blocking): PASS, no finding; A6 confirmed

My own reproduction, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.karda; echo "EXIT: $?"
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT: 1
```

Byte-identical to VERIFICATION.md :35 and to the ask's stated first diagnostic
line. The style guide's verification note (`sections/karda.md` :239–252)
records that the base-commit route speaks the pre-lock surface and rejects the
locked fixture itself with this exact diagnostic, so the rejection is recorded
evidence (A5/A6), not a defect. Every form the artifact uses is
authority-sanctioned (class 2), the failure is reproduced (above) and logged
(VERIFICATION.md) — **a6_confirmed = true**, coverage accepted-pending-route.
The artifact must not be weakened to please the pre-lock route (rubric §5).

## 4. Checks run (all executed by me in this review)

1. `shasum -a 256 <artifact>` → `2df10442…ff0b7e`, matches the ask (§1).
2. `shasum -a 256 <corpus Escrow.hs>` → `90e45685…ff371`, matches the round-1
   pin (§1); `sed -n` of :175, :179, :180, :207–215, :217–222 → all citations
   verbatim (§3 class 1).
3. `git diff 908fdbacc 811403f23 -- <artifact>` → exactly the two prescribed
   header-token corrections, nothing else (§2).
4. `git status --porcelain` on the unit directory → empty; reviewed bytes are
   the committed revise bytes (§1).
5. `git merge-base --is-ancestor 2c2700dcc… HEAD` → exit 0; `git log -1` →
   HEAD = `811403f23` (W2 revise round 1) (§0).
6. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic
   `karda syntax line 1, column 1-line 1, column 1: unexpected character` (§3
   class 6). (The named gate; no build performed or needed — the installed
   binary ran.)
7. `grep` of `coverage.jsonl` for the CU-138 × karda row → lane
   `w2-cu-138-karda`, date `2026-09-26`, artifact_sha256 `2df10442…ff0b7e`,
   review field "corrections applied; round-2 re-review queued" (§2).
8. Read in full: revised artifact (152 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, round-1 REVIEW.md + SHA256SUMS, locked fixture
   `family_vesting_claim.karda`; `sed`/`grep` reads of `sections/karda.md`
   (KRD-19 :323–340; verification note :239–252).
9. `grep 'CC-0138' contract_catalogue.jsonl` → category/purpose row verified;
   `head` of pinned-tree `LICENSE` → Apache-2.0 verified (§3 class 4/5).
10. `shasum -a 256` of authorities and companions → fixture, Phase 8, rubric,
    karda section, SOURCE.md all byte-identical to the round-1 pins;
    LIMITATIONS.md/VERIFICATION.md/coverage.jsonl re-hashed at their updated
    values (all recorded in my SHA256SUMS).

## 5. What I did NOT check

- No `dune build` / `make` (forbidden by the ask; the installed `karda` binary
  was present and ran).
- No execution of any corpus code (read-only tree).
- The sibling `.abas`/`.cabol`/`.clog`/`.pascard` artifacts of this unit beyond
  what LIMITATIONS/VERIFICATION cross-claim — per-unit reconciliation is
  controller-owned.
- The external `plutus-ledger-api` `Interval.hs` helper definitions — not
  pinned in the corpus; the artifact's readings rest on the pinned drivers and
  test model, and the residual risk is disclosed and posture-irrelevant
  (round-1 §5, unchanged by the revise).
- The translator's self-report — not in the repo; not requested (bias control).

## 6. Evidence hashes

See `SHA256SUMS` beside this file: the revised artifact, its unit companions,
the authorities (locked fixture, Phase 8, rubric, karda style section), the
campaign coverage ledger at its post-revise value, the round-1 dossier, and
the corpus-side evidence (source, LICENSE, catalogue).
