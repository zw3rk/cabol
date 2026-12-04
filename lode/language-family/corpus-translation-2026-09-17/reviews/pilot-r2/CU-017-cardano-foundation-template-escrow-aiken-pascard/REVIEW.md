# Senior re-review (round 2, FINAL) — CU-017-cardano-foundation-template-escrow-aiken × pascard

**VERDICT: ACCEPT** — both round-1 corrections applied exactly; all six rubric
classes pass; parse reproduced clean (EXIT=0). Coverage: plain **`accepted`**
(parse clean; A6 does not arise). `a6_confirmed: false`. `parse_clean_confirmed: true`.

- **unit_id:** CU-017-cardano-foundation-template-escrow-aiken
- **language:** pascard
- **corpus row:** CC-0017 — Cardano Foundation template, Escrow (Aiken); category Escrow; license MIT
- **artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.pascard`
- **artifact sha256 (verified this session):** `2826834803b71e0a49c9cd20654a3fc4a3b23f9643dc70a935586b0c1d62d55a` — matches the ask's recorded post-revise hash.
- **review round:** pilot RE-REVIEW round 2 (campaign plan L-5, revise round 1 of ≤2 consumed); final round for this artifact.
- **round-1 dossier:** `lode/language-family/corpus-translation-2026-09-17/reviews/pilot-r1/CU-017-cardano-foundation-template-escrow-aiken-pascard/REVIEW.md` (REVISE; blocking F-1 + one minor).

## Reviewer identity

- Model `qwen3.8-max` (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date 2026-09-23. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Independent senior reviewer; not the author or revise lane. Bias control honored:
  the translator's self-report was not available, not requested, not reconstructed.
  `SOURCE.md` / `LIMITATIONS.md` / `VERIFICATION.md` were audited as claims against
  the corpus source and my own runs; none credited as proof.

---

## Part 1 — Round-1 corrections verified

Round 1 prescribed exactly two changes (dossier pilot-r1, Class 2 F-1 + minor).
Byte-level provenance chain established this session:

```
$ git show be17e1b92:…pascard | shasum -a 256   → 8306c2bf…  (= round-1 SHA256SUMS pin, the as-then-reviewed bytes)
$ git show 2a316f449:…pascard | shasum -a 256   → 28268348…  (= ask's recorded post-revise hash = working-tree bytes today)
$ git diff 50f071f9d 2a316f449 -- …pascard      → exactly two hunks (below); no other commit touched the file
```

**Correction 1 (blocking F-1) — APPLIED EXACTLY.** The two unsanctioned clause
lines `plutus v3` and `purpose spending` (round-0 lines 33–34) are removed; the
header is now `program CardanoFoundationTemplateEscrowAiken;` / `params Context`
(artifact lines 33–34) — verbatim the round-1 prescribed correction. The
spending purpose stays recorded in the provenance header (`purpose: spending`,
line 27) per PAS-03/A9, as prescribed.

**Correction 2 (minor) — APPLIED EXACTLY.** Header comment lines 2–4 now read
"One artifact over the route-register PasCard surface (the attested
FC05-vault/FC06-port header arrangement)" — the round-0 "locked PasCard surface"
mislabel is gone (git diff hunk 1).

**Nothing else changed.** The git diff shows only these two hunks; the body
(lines 42–59), provenance fields, and record/enum declarations are untouched.
No differently-but-equivalently applied corrections to weigh; no unprescribed
edits smuggled in. Round-1's imprecise VERIFICATION.md label
(`parse-rejected-route-prelock` for pascard) is also resolved by the controller's
2026-09-23 regeneration: the pascard entry now reads `parsed-clean` (see Part 3,
Class 6).

## Part 2 — Attestation of the corrected header

The corrected arrangement matches the attested route-register exemplars line for
line (both read this session):

```
FC05 vault.pascard:5-15                      artifact:33-43
program VaultClaimCancelV2;                  program CardanoFoundationTemplateEscrowAiken;
params Context                               params Context
type VaultDatum record                       type EscrowDatum record
  beneficiary: PaymentKeyHash; …               initiator: PaymentKeyHash; …
end;                                         end;
type RecoveryAction = (Claim, Cancel);       type EscrowAction = (Cancel, Complete);
begin                                        begin
  case Context.Redeemer of                     case Context.Redeemer of
```

FC06 `port.pascard:6-16` shows the identical shell. Route confirmation (ran this
session): FC01-claim, FC05-vault, FC06-port all parse EXIT=0, and the artifact
itself parses EXIT=0 (Part 3, Class 6). The locked fixture still rejects at 2:5
`[PASC-E2001]` (reproduced) — the style-guide parse-gate baseline — so the
artifact's clean parse is attributable to its sanctioned route-register forms,
exactly as `sections/pascard.md:383-384` expects ("Route-register artifacts …
are expected to parse").

---

## Part 3 — Six-class re-score on the revised artifact

### Class 1 — Fidelity (blocking): PASS

The body is byte-identical to the round-1-audited body; I nevertheless re-traced
the full source in this fresh context (`escrow.ak`, 170 lines, read in full;
sha256 `b18ccbec…` re-verified against SOURCE.md and artifact header line 25):

| Source element | escrow.ak | Artifact | Recorded (LIMITATIONS pascard) |
|---|---|---|---|
| Two-constructor datum Initiation/ActiveEscrow | 19–27 | one flat record `[initiator, initiatorMinimum, recipient, recipientMinimum]` | bullet 1 (PAS-15(3)) ✓ |
| Initiation cancel regime (initiator sig alone) | 101–104 | unrepresentable after collapse | bullet 1 ✓ |
| RecipientDeposit branch (no sig, value_geq deposit, datum continuation) | 50–87 | dropped; redeemer ABI 2 vs 3 | bullet 2 ✓ |
| MValue bundles / from_asset_list equality / merge | 16–17, 64–85 | one `Integer` minimum per party | bullet 3 (PAS-15(12)) ✓ |
| CancelTrade either-party signature | 124–130 | both `SignedBy` — strictly stricter, fail-closed | bullet 4 (PAS-15(11)) ✓ |
| inputs_at/outputs_at count checks | 51–52, 96–97, 139–140 | untranslated | bullet 5 ✓ |
| Address parties via address_pub_key | 102, 124–125 | narrowed to `PaymentKeyHash` | bullet 6 (PAS-15(10)) ✓ |
| `expect InlineDatum(…)` guards | 53–54, 98, 141 | implicit `Datum` binding | bullet 7 (PAS-05) ✓ |
| `else(_) { fail }` non-spend rejection | 166–168 | `purpose: spending` declaration; no body clause | bullet 8 (NEW — closes round-1's completeness note) ✓ |
| value_geq looseness; no validity interval | 80–85, 112–123, 148–153 | `ValuePaidToAtLeast` (AtLeast, not tightened); no interval added | header comment 15–18 ✓ |

Crossed-swap semantics preserved: `Complete` pays initiator ≥ `recipientMinimum`
and recipient ≥ `initiatorMinimum` (artifact 54–55) ↔ source 148–153. `Cancel`
repays each party ≥ its own minimum (47–48) ↔ source 112–123. `Complete`
both-signatures exactly matches source `all_key_signed` (156–161). Purpose
preserved (A9): source `spend(…)` → header `purpose: spending`. Every reduction
maps to a PAS-15 gap and is recorded; deviations are fail-closed or recorded
loosenesses; no acceptance silently manufactured, no branch silently dropped.
All LIMITATIONS line citations spot-checked against the source — accurate.

### Class 2 — Surface legality (blocking): PASS (round-1 F-1 resolved)

Every construct is now attested in the route register (A3 judged by sanction):
PAS-01 minimal shell (FC00/FC05/FC06), untyped `params Context` (FC01/FC05/FC06),
multi-line record (FC01:3-6, FC05:7-12), action enum (FC05:13, FC06:14),
bare-label exhaustive `case` over `Context.Redeemer` (FC05:15-26, FC06), implicit
`Datum.x` (PAS-05 route register, FC01:8), `Context.Tx.SignedBy` (PAS-08,
FC01/FC05), `Context.Tx.ValuePaidToAtLeast` (PAS-12, FC05:19), bare final
`accept` (PAS-07). No locked-only form (no `uses`, no typed params, no `as`
downcast, no `require(…)` parens), no invented syntax, no cross-language forms,
no pseudo-imports, no host code, no embedded UPLC (A7 clean). PAS-03 satisfied:
era/purpose clauses appear "when the fixture does" — the attested shell for a
route-register spending validator (FC01/FC05/FC06) carries none, and the purpose
is stated in the provenance header (A9). The grafted hybrid flagged in round 1
is gone.

### Class 3 — Idiomaticity (quality): PASS

Reads exactly like FC05-vault: same shell, same dispatch idiom, PAS-06
punctuation exact (non-final branch `end;` line 50, final branch bare `end`
line 57, case-closing `end` line 58, program `end.` line 59), one `require` per
line ending `;`, final bare `accept` (PAS-07), no compound conditions (the
source's disjunction correctly split/recorded), PAS-02 header block in FC05/FC06
form with the full A1 field set. Naming PAS-14: program PascalCase from unit
slug, `EscrowDatum`/`EscrowAction` PascalCase, fields lowercase-first. Carried
note from round 1 (still non-blocking): multi-word camelCase fields
(`initiatorMinimum`, `recipientMinimum`) are unattested in FC examples (all
single-word) but are neither snake_case nor kebab-case, so PAS-14 permits them.

### Class 4 — Honesty (blocking): PASS — no REJECT ground

Every testable claim re-audited in this fresh context:
- LIMITATIONS pascard hash claim ("shasum -a 256 … printed b18ccbec… exactly") — re-ran; TRUE.
- LIMITATIONS line 81 (round-1 F-1 record: clause lines removed, round-0 EXIT=1 at 36:1 `[PC-PARSE]`, attested FC05/FC06 arrangement adopted, purpose kept in provenance header per PAS-03/A9) — matches the git diff and my own runs exactly.
- LIMITATIONS line 83 lane uncertainties (parse gate not run by lanes per L-4; `ValuePaidToAtLeast` aggregation unexercised beyond FC05; implicit-`Datum` type-check unverified; "Reviewer value is `queued` … no self-acceptance") — honest and accurate; the note that the round-1 reviewer certified by FC05 equivalence "but could not author/parse the fix directly" is truthful.
- VERIFICATION.md pascard (exit 0, parsed-clean, diagnostic `name: CardanoFoundationTemplateEscrowAiken | params: [Context] | body: [case]`) — I reproduced all three fields exactly.
- The round-1 mislabel concern is resolved: pascard's mechanical state is now `parsed-clean`, not `parse-rejected-route-prelock` (that label remains only on the four sibling languages, outside this review's scope).
- One minor characterization note (non-blocking): LIMITATIONS line 80 says the non-Spending rejection is "realized by the provenance-header `purpose: spending` declaration" — a header comment is metadata, not enforcement; the operative mechanism is the route register's spending-validator compilation default (FC01/FC05/FC06 are spending validators with no purpose clause). The statement records the treatment accurately and overstates nothing; noted only.
- No fabricated verification, no overstated fidelity claim, no missing limitation. A10 satisfied.

### Class 5 — License/provenance (blocking): PASS

A1 fields complete and accurate (artifact lines 20–31): unit-id, corpus-row
CC-0017, source-repo `cardano-foundation/cardano-templates`, source-commit
`cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, source-path
`escrow/onchain/aiken/validators/escrow.ak`, source-sha256 `b18ccbec…`
(re-verified against the real corpus file), license **MIT** — verified this
session against the pinned snapshot's `LICENSE` ("MIT License / Copyright (c)
2025 Cardano Foundation"); A8 clean (no GPL/AGPL). Purpose spending (A9),
base-commit `2c2700dcc4b9…` (matches the ask), date 2026-09-22 (consistent with
the revised siblings CU-019/CU-041 — the original translation date is kept; the
revise is recorded in LIMITATIONS and git), lane `pilot-cc-0017-pascard`,
`reviewer: queued`. SOURCE.md carries the same row/repo/pin/path/sha256/license/
base-commit data — accurate.
Observation for the controller (not an artifact defect): `reviewer: queued` is
uniform across all ten pilot pascard artifacts, including round-1 ACCEPTs — the
reviewer-id stamp is an integration-time step (A11/A12) the verdict processor
should complete when recording this ACCEPT.

### Class 6 — Parse evidence (blocking): PASS — A5 clean; A6 not applicable

VERIFICATION.md (regenerated 2026-09-23, baseline pin recorded) logs command,
exit 0, mechanical state `parsed-clean`, and the full diagnostic. My own
reproduction, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.pascard
name: CardanoFoundationTemplateEscrowAiken
params: [Context]
body: [case]
EXIT=0
```

Matches the ask's recorded mechanical state (first diagnostic line
`name: CardanoFoundationTemplateEscrowAiken`) and VERIFICATION.md exactly. The
binary is present and current (`_build/install/default/bin/pascard →
../../../default/src/pascard/pascard_main.exe`); exemplar parses (FC01/FC05/FC06
EXIT=0) and the locked-fixture baseline rejection (EXIT=1 at 2:5
`[PASC-E2001]`) confirm the route behaves as the style guide documents.

**A6 determination — `a6_confirmed: false`.** A6 is the sanctioned-form-rejected-
by-a-pre-lock-route caveat; it does not arise here because the parse is clean.
No form in the artifact requires pending-route credit, and none of the artifact's
forms is locked-register-only. Coverage is plain **`accepted`** per the ask's
verdict law (clean parse + all six classes pass + all round-1 corrections applied).

---

## Verdict

**ACCEPT** (final round; no further revise owed). Round-1 F-1 and the minor
wording correction applied exactly and verifiably; fidelity, surface legality,
idiomaticity, honesty, license/provenance, and parse evidence all pass on the
revised bytes `28268348…`. Coverage row: `accepted` (not accepted-pending-route).

## Checks run (this session)

1. `shasum -a 256` artifact → `28268348…` (matches ask).
2. `git show be17e1b92:…pascard | shasum -a 256` → `8306c2bf…` (matches round-1 SHA256SUMS pin); `git show 2a316f449:…pascard | shasum -a 256` → `28268348…`; `git log --oneline -- <artifact>` → only those two commits touched the file; `git diff 50f071f9d 2a316f449 -- <artifact>` → exactly the two prescribed corrections.
3. `shasum -a 256` corpus source `escrow.ak` → `b18ccbec…` (matches SOURCE.md + header line 25); source read IN FULL (170 lines); every branch/operator re-traced against the artifact and LIMITATIONS citations.
4. `_build/install/default/bin/pascard parse <artifact>` → EXIT=0, `name: CardanoFoundationTemplateEscrowAiken | params: [Context] | body: [case]` (reproduces VERIFICATION.md and the ask's recorded state).
5. `pascard parse` FC01-claim, FC05-vault, FC06-port → all EXIT=0; FC05/FC06 headers read and compared line-for-line against the artifact's corrected header.
6. `pascard parse` locked fixture → EXIT=1 at 2:5 `[PASC-E2001]` (style-guide parse-gate baseline reproduced); binary symlink inspected (`→ src/pascard/pascard_main.exe`).
7. Read rubric `REVIEW-RUBRIC.md`, style guide `sections/pascard.md` (PAS-01…PAS-15 + parse-gate note), plan §7–§8 (L-5, A1–A12, reviewer-id/A11 conventions).
8. Grepped Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html:305`, `:1212`) — the PasCard boundary spec defines locked-register clauses; nothing mandates a body `purpose` clause for route-register spending validators (FC01/FC05/FC06 carry none).
9. Read SOURCE.md, LIMITATIONS.md (all sections; pascard audited claim-by-claim), VERIFICATION.md (regenerated 2026-09-23); audited every testable claim against my own runs.
10. Corpus snapshot `LICENSE` read → MIT, Cardano Foundation (A8).
11. Header-date/reviewer-field convention spot-checked across revised siblings (CU-019, CU-041) and all ten pilot pascard artifacts (`grep -rn reviewer …*.pascard`).

## What I did NOT check / could not verify

- **No build.** Per the ask I ran no `dune build`/`make`; I used the already-installed `_build/install/default/bin/pascard` (present and functioning — four successful parses plus the fixture baseline this session).
- **Beyond-parse semantics.** Route type-checking of the implicit `Datum` against the declared record, `ValuePaidToAtLeast` aggregation semantics (one output vs sum-over-payee, source uses `get_all_value_to`), and redeemer-Constr mapping for the 2-constructor enum are unexercised beyond what FC05/FC06 attest; the lanes flagged both and LIMITATIONS records them — honestly out of reach of a parse-only gate.
- **Sibling languages.** I reviewed only the pascard artifact; the `.abas`/`.cabol`/`.clog`/`.karda` siblings and all campaign ledgers were out of scope and untouched (their `parse-rejected-route-prelock` states in VERIFICATION.md were not audited).
- **Corpus code was never executed** (read + hash only), per the ask's hard law.
