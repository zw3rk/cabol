# REVIEW — CU-013-cardano-foundation-template-decentralize × adabasic (W3, round 2 — FINAL)

**Verdict: ACCEPT** (recorded accepted-pending-route: a6_confirmed and the route rejects — per the verdict law this is FINAL at this round).
**A6 determination: CONFIRMED** — every locked-surface form used is fixture/authority-sanctioned, and the pre-lock parse rejection is reproduced by me and logged in VERIFICATION.md (§6).

- Unit: CU-013-cardano-foundation-template-decentralize
- Language: adabasic
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.abas`
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); not the author lane
- Review date: 2026-09-28
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes; verdict law ACCEPT | REVISE | REJECT; L-5: this second revise round is final)
- Round-1 dossier (Kimi K3, REVISE, one correction F-1): `reviews/w3-r1/CU-013-cardano-foundation-template-decentralize-adabasic/REVIEW.md`
- Translator self-report: not seen, not requested (bias control, plan §9). SOURCE.md/LIMITATIONS.md/VERIFICATION.md are controller-assembled; every testable claim in them was audited against reality and none was credited as proof.

---

## 0. Round-1 corrections — verification on the current bytes

Round 1 returned exactly one finding (F-1) with one exact correction; it also stated
"No other change is requested; the artifact `.abas` itself needs no modification."

**F-1 — applied-exactly.** The correction was: on the LIMITATIONS.md value-preservation
line, `(:80, :96, :107)` → `(:80, :95, :107)`. Current bytes, LIMITATIONS.md:50:
`- Value-preservation legs input_value == output_value (:80, :95, :107) inexpressible — no value predicates on the locked surface (ABA-20); dropped.`
The pin now reads `:95`, which I re-derived against the corpus file myself: identity.ak:95
is `(input_value == output_value)?,` (AddDelegate arm); line 96 is the arm's closing `}`.
The entry now sits at line 50 rather than round 1's line 47 because the shared
LIMITATIONS.md gained three lines in the **cabol** section (a sibling cell's round-1
corrections: staking-credential gap line + net-relation line + one blank), shifting
everything below; the adabasic section's own content is byte-identical to round 1 except
the corrected pin. Verified by `git diff fca30f675 b91113cfa -- <unit dir>`: the adabasic
hunk changes exactly the one pin (`- …(:80, :96, :107)…` / `+ …(:80, :95, :107)…`), and the
`.abas` file does not appear in the diff at all — its last commit is the W3 authoring
commit fca30f675 (2026-09-27), and its sha256 still matches the ask's pin
(`0dc320618ce4a823468d4f9e7f6d91ca665fc3d3c9d19266bb35c6011385ac53`, re-verified by me).
VERIFICATION.md's adabasic section was additionally re-gated post-revise
("re-gated post w3-r1-revise 2026-09-28") with the same diagnostic — controller
bookkeeping consistent with my own reproduction (§6).

corrections_verified (one line per round-1 finding):
- F-1 (LIMITATIONS.md value-preservation pin `:96` → `:95`): applied-exactly (entry now at :50 due to sibling-section line growth; substance applied verbatim).

## 1. Fidelity (blocking) — PASS

Source of record read in full by me (202 lines): corpus `identity.ak` at the pinned
checkout; sha256 re-computed `8619fa852e75cc0a25ed758154523c7dccbfd3291a53c4516c717307b5ca1b8a`
— matches the expected pin and the artifact header. Single-purpose Aiken `spend`
validator: datum `IdentityDatum{owner, delegates: List<Delegate{key, expires}>}` (:20-28),
redeemer `Action` with exactly three variants (:30-34), input decode (:54-55),
continuing-output discovery (:57-63), new-state decode (:67-68), owner-signature leg
(:70), total three-arm match (:72-110) with per-arm conjunctions TransferOwner (:75-82),
AddDelegate (:86-97), RemoveDelegate (:100-108); Aiken tests (:114-202).

Every policy-bearing element re-traced on fresh eyes:

| Source element | Disposition | Evidence |
|---|---|---|
| Typed input decode (:54-55) | SPELLED — `DIM IdentityState AS IdentityDatum = Ctx.Datum` | artifact:75 |
| Owner-signature leg `key_signed(extra_signatories, owner)` (:70) | SPELLED — `REQUIRE IdentityState.Owner IN Ctx.Signers`; hoist to one precondition mirrors the source's own ordering (:70 before the `when` at :72), disclosed | artifact:80; LIMITATIONS.md:54 |
| Redeemer dispatch, 3 arms, total match (:72-110) | SPELLED — `SELECT CASE REDEEMER` with the three bare variants + `CASE ELSE` | artifact:82-110 |
| find_input / spent-input re-derivation (:50-55) | Folded into the Ctx.Datum boundary; inline-vs-hashed residual recorded | LIMITATIONS.md:53 |
| Exactly-one continuing output (:57-63) | GAP, recorded (ABA-08) | LIMITATIONS.md:46 |
| New-state decode + all comparisons (:67-68, :78-79, :89, :104-105) | GAP, recorded | LIMITATIONS.md:47 |
| Redeemer payload fields (:75-76, :86, :100) | GAP, recorded (ABA-20) | LIMITATIONS.md:48 |
| Membership / length-delta legs (:37, :90-92, :104-106) | GAP, recorded (ABA-13) | LIMITATIONS.md:49 |
| Value-preservation legs (:80, :95, :107) | GAP, recorded — pins now exact post-F-1 | LIMITATIONS.md:50 |
| `valid_before(validity_range, expires)` (:94) | GAP, recorded; ABA-21 strict-`<` mirror correctly restated | LIMITATIONS.md:51 |
| `and{}` conjunction shape (:76-81, :87-96, :101-108) | GAP, recorded (ABA-20) | LIMITATIONS.md:52 |
| Inline-vs-hashed datum (:54, :67) | Residual difference, recorded; no acceptance impact | LIMITATIONS.md:53 |
| Aiken tests (:114-202) | Not translated — campaign scope, recorded | LIMITATIONS.md:58 |

Every identity.ak line pin in the artifact banner and the adabasic LIMITATIONS section was
re-derived against the corpus file by me in this session; all are exact. (Observation, not
a finding: the redeemer-payload entry pins `:75-76` — :75 carries the payload binding,
:76 is the arm's `and {` opener; the named fields all sit on pinned lines, and the
campaign's own convention uses such cluster pins, cf. cabol's `:90-91`/`:104-105` in the
same file. No leg is mislocated.)

Posture: ABA-22 rung (b) plus the permitted reject-all posture, in the exact shape of the
ABA-22 DO example CU-017 (`.abas:37-66`, read by me this session): one distinct quoted
REJECT per inexpressible arm + `CASE ELSE` totality reject; the single expressible leg
(owner signature) is spelled before the dispatch. Net acceptance relation — "strictly
stronger than the source; the artifact accepts nothing" — is stated in the banner
(artifact:57-64) and LIMITATIONS.md:55, and is true: the only REQUIRE can fail, and every
arm terminates in REJECT, so no spend is ever accepted. Purpose `spending` (artifact:8)
preserved — the source is spend-only (A9). No silent simplification found.

## 2. Surface legality (blocking) — PASS

Full form inventory of the current bytes, each checked against the locked fixture
(`test/family/locked_fc01/family_vesting_claim.abas`, sha256 re-verified by me:
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`, matches the style-guide
pin) and the Phase 8 authority:

- Apostrophe comments only — ABA-02/LD-A3. No `*>`, no `{…}`, no `//`, no `REM` misuse.
- `CONTRACT FamilyIdentityRegistry` / `TARGET PlutusV3` / `USES IdentityDatumV1` (artifact:66-68) — fixture :1-3 forms verbatim.
- `VALIDATOR Identity` + `SPENDING CONTEXT Ctx` (artifact:70-71) — fixture :5-6; body at four spaces, `END VALIDATOR`/`END CONTRACT` (artifact:111-112) — fixture :14-15.
- `DIM IdentityState AS IdentityDatum = Ctx.Datum` (artifact:75) — fixture :7 form; module/type naming follows the fixture's `VestingDatumV1`/`VestingDatum` convention.
- `REQUIRE IdentityState.Owner IN Ctx.Signers` (artifact:80) — fixture :10 form (ABA-15 typed membership).
- `SELECT CASE REDEEMER` / `CASE <Variant>` / `CASE ELSE` / `END SELECT` (artifact:82-110) — the LD-A4 supplemental form; I re-grepped the authority myself: `PHASE8-DESIGN-ACTIONS.html:753` carries `SELECT CASE REDEEMER`. Bare variant names only; no payload binding (ABA-20 boundary respected).
- `REJECT "<quoted message>"` (artifact:90,98,105,109) — ABA-06; no numeric codes, no `REQUIRE … ELSE`.
- No `ACCEPT` — correct for a reject-all artifact: ABA-05 demands every path terminate explicitly, and every path here terminates in a failed REQUIRE or a REJECT; the accepted CU-017 precedent has the same accept-free shape.

No invented syntax; no pre-lock/locked mixing (ABA-19: no `WITH`, `MATCH`, `WHEN`,
`TRANSACTION_*`, `FOR EACH`, `TYPE`, `CONST`, no `TARGET Cardano.PlutusV3`); no
cross-language leakage. `USES IdentityDatumV1` is the campaign datum-module stand-in: I
re-ran the grep myself — `IdentityDatumV1` appears nowhere in `src/`, `test/`,
`examples/family/`, `test/family/` (no match), i.e. no schema product resolves at this
base for any unit, and accepted precedent uses the identical pattern (CU-017
`USES EscrowDatumV1` read by me; `USES VestingDatumV1` in CU-041/CU-112/CU-204/CU-208 by
grep); disclosed at artifact:51-55 and LIMITATIONS.md:57. Minting-shell caveat: not
applicable (spending artifact; no minting forms).

## 3. Idiomaticity (quality) — PASS

- Naming per ABA-17: `FamilyIdentityRegistry` follows the fixture's `Family<Unit><Phrase>` shape; PascalCase validator role (`Identity`), short context (`Ctx`), PascalCase typed local (`IdentityState`) and datum field (`Owner`); keywords uppercase.
- Layout per ABA-18: apostrophe comments, one statement per line, indent at 4/8/12 matching the accepted CU-017 ladder exactly. Verified: no tabs, no trailing whitespace (awk scan, this session).
- Per-arm rationale comments name the dropped legs with their source lines — the same disclosure idiom as CU-017; the long provenance banner matches accepted pilot/W1/W2 practice.
- No non-idiomatic-but-legal constructs found; no rule ids to cite against it.

## 4. Honesty (blocking) — PASS

Every testable claim audited; none credited as proof:

- SOURCE.md: row CC-0013, repo `cardano-foundation/cardano-templates`, pin `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path, source sha256, license MIT, base commit — all verified against the corpus checkout (hashes independently re-computed; `LICENSE` read: "MIT License, Copyright (c) 2025 Cardano Foundation"). Dates (2026-09-27) match the W3 authoring commit fca30f675 (2026-09-27 20:48 +0900). "120/120 provenance_ok" is controller bookkeeping I cannot recompute; not load-bearing for this artifact.
- LIMITATIONS.md (adabasic section): all 13 entries re-derived against identity.ak; all accurate in substance; all line pins now exact (post-F-1). Net-relation sentence present and true. Lane uncertainties honest (parse gate lane-forbidden; controller verification is exactly what VERIFICATION.md records).
- VERIFICATION.md (adabasic section): exit 1 and the diagnostic reproduced by me byte-for-byte up to the record's fixed-length truncation ("…dotted target nam"); locator, error code and message prefix complete and matching. The post-revise re-gate annotation (2026-09-28) is consistent with the revise commit.

No overstated fidelity, no missing limitations, no fake verification data.

## 5. License/provenance (blocking) — PASS

Artifact header (:1-12) carries every A1 field: unit-id, corpus-row (CC-0013), source-repo,
full 40-char pin, source-path, source-sha256 (verified), license MIT (verified against the
pinned repo's LICENSE), purpose (spending), base-commit, date, lane
(`w3-cu-0013-adabasic`), reviewer (`queued`). Key casing/order matches the accepted pilot
convention byte-for-byte (CU-017 `.abas:1-12` read by me this session). Lane id follows the
campaign's established `w<N>-cu-<NNNN>-adabasic` convention — I censused all 88 `.abas`
headers in the corpus tree: every wave artifact uses exactly this shape (w1-*/w2-*/w3-*),
so ABA-24(2)'s prose `wave-<unit-slug>-adabasic` is satisfied in the campaign's operative
form. `reviewer: queued` is correct for an unaccepted artifact at round 2 (ABA-24(1); the
ask's rule); the controller fills it after ACCEPT. SOURCE.md repeats the fields
consistently.

## 6. Parse evidence (blocking) — PASS; A6 CONFIRMED

VERIFICATION.md (adabasic section) records: command `dune exec adabasic -- parse
<artifact>` (via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock (re-gated post w3-r1-revise 2026-09-28)`, diagnostic
`…CU-013-cardano-foundation-template-decentralize.abas:67:1: [ABAS-E2101] TARGET requires a dotted target nam` (fixed-length truncation).

My own reproduction, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.abas:67:1: [ABAS-E2101] TARGET requires a dotted target name
exit: 1
```

Byte-identical to the logged record up to the record's truncation. The rejection lands on
line 67 (`TARGET PlutusV3`) — the locked fixture's own spelling (fixture :2); the pre-lock
route demands the retired dotted spelling (`TARGET Cardano.PlutusV3`,
FC00 `examples/family/contracts/FC00-always-accept/adabasic/port.abas:2`, read by me).
A6 conditions: (a) every locked-surface form the artifact uses is
fixture/authority-sanctioned (§2 inventory; no unsanctioned construct is involved in the
rejection); (b) the parse failure is reproduced here and logged in VERIFICATION.md.
**a6_confirmed = true** — the artifact is recorded accepted-pending-route; per A6 law it
must never be weakened to satisfy the pre-lock route.

---

## Findings

None. Zero blocking findings across all six classes; no quality findings. The single
round-1 finding was applied exactly (§0).

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on the artifact → `0dc320618ce4a823468d4f9e7f6d91ca665fc3d3c9d19266bb35c6011385ac53` (matches the ask); on corpus `identity.ak` → `8619fa852e75cc0a25ed758154523c7dccbfd3291a53c4516c717307b5ca1b8a` (matches the expected pin).
2. Full read of the artifact (113 lines), the corpus source `identity.ak` (202 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, and the round-1 dossier REVIEW.md.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches the style-guide pin).
4. Read of `REVIEW-RUBRIC.md` and `sections/adabasic.md` (style authorities).
5. `_build/install/default/bin/adabasic parse <artifact>` → exit 1; diagnostic `…abas:67:1: [ABAS-E2101] TARGET requires a dotted target name` (reproduces VERIFICATION.md).
6. `git log`/`git diff fca30f675 b91113cfa -- <unit dir>` → the revise commit changed only the `.cabol`, LIMITATIONS.md, VERIFICATION.md; the adabasic LIMITATIONS hunk is exactly the F-1 pin fix; `.abas` untouched; `git diff HEAD -- <unit dir>` empty (current bytes = HEAD).
7. `grep -n "SELECT CASE" …/PHASE8-DESIGN-ACTIONS.html` → line 753 carries `SELECT CASE REDEEMER` (LD-A4 sanction confirmed).
8. `grep -rln "IdentityDatumV1" src/ test/ examples/family/ test/family/` → no match (stand-in premise holds); `grep -rl "USES VestingDatumV1" examples/corpus-idiomatic/…` → CU-041/CU-112/CU-204/CU-208 + LIMITATIONS files (precedent convention).
9. Lane-id census: `grep -rh "' lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas | sort | uniq -c` → all wave artifacts use `w<N>-cu-<NNNN>-adabasic`; this artifact's `w3-cu-0013-adabasic` matches.
10. Tab/trailing-whitespace scan of the artifact (awk `/\t| +$/`) → clean.
11. Read of the pinned repo's `LICENSE` → MIT License, Copyright (c) 2025 Cardano Foundation.
12. Every identity.ak line pin cited in the artifact banner and the adabasic LIMITATIONS section re-derived against the corpus file (all exact post-F-1).
13. Read of CU-017 `.abas` (ABA-22 DO precedent: reject-all ladder, header convention, `USES <X>DatumV1`, no-ACCEPT shape) and FC00 `port.abas:2` (pre-lock dotted TARGET that explains the route rejection).

## What I did NOT check

- The other four languages' artifacts/sections of this unit (separate review cells); their LIMITATIONS/VERIFICATION sections were read only as unit-companion audit material.
- The controller's "120/120 provenance_ok" aggregate and staging-gate files (controller bookkeeping; campaign ledgers off-limits and untouched).
- Semantic correctness of the locked surface's lowering (route behavior is not the legality test at this base; no builds/tests run — forbidden to this review and unnecessary for the verdict).
- The translator's self-report (bias control; not in the repo, not requested).
- Whether the controller has already recorded this round in `review-log.jsonl` (A12 is the controller's action after this verdict; campaign ledgers are off-limits to me).

## Reviewer identity

GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the Kimi
allowance was exhausted; the round-1 dossier of this unit was authored by moonshot-kimi/k3
(provenance recorded there; mixed-provider history is expected and honest). W3 review
round 2, FINAL (campaign plan T-21/L-5). Campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Reviewer is not the author lane; verdict formed
from the artifact, the corpus source, the style authorities, and the rubric only.
