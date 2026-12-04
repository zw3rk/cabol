# Senior review — CU-166-plinth-plutarch-comparison-certifying-vo × cabol (W5, round 1)

**VERDICT: REVISE** — one class-2 (surface legality) blocking finding (F-1) with the
exact correction below. Classes 1, 3, 4, 5, 6 pass with zero blocking findings.
**a6_confirmed: false** — solely because of F-1: one form the artifact uses (a
zero-statement `WHEN CONSTR` arm) is not authority-sanctioned — it is a syntax
error under the shipped grammar (post-lock), not a pending-route form. Every other
locked-surface form the artifact uses is authority-sanctioned, and the pre-lock
route rejection is independently reproduced and logged below. One cheap
mechanical fix clears both the finding and a6_confirmed.

Reviewer identity: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3),
fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution (CLAUDE.md); date 2026-09-29; campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W5 review round 1 (campaign plan T-21).
Reviewer never the author; translator self-report not seen (plan §9 bias control).

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.cabol`
(sha256 `ebfe63df6ccee029e528fe0e1efacf87b1cf8b8fb40dcf38b36581cfb78397db`, verified this session).

---

## F-1 (class 2, blocking) — empty `WHEN CONSTR 0` arm: zero statements, unsanctioned

**Where:** `CU-166-…cabol:190-194`

```
190              WHEN CONSTR 0 (WS-CRED, WS-REG-DEPOSIT)
191      *    TxCertRegStaking (genTxCert 235-236): the source's
192      *    own pconstant True (66); the deposit is ignored,
193      *    Nothing or Just alike (register tests 167-168).
194      *    Falls through to ACCEPT.
195              WHEN CONSTR 1 (WS-CRED, WS-REG-DEPOSIT)
```

The arm carries only column-7 comment lines — zero statements. Four independent
authorities forbid this shape:

1. **Grammar floor:** `docs/CABOL - Formal Grammar Specification.md:129-132` —
   `<evaluate-statement> ::= … { WHEN <value-or-condition> <statement> {
   <statement> } } … END-EVALUATE` — every WHEN arm requires at least one
   `<statement>`.
2. **Shipped parser:** `src/parser/parser.mly:1638-1642` —
   `when_constr_arm: | WHEN CONSTR tag = INTEGER_LITERAL LPAREN binds =
   separated_list(COMMA_DELIM, constr_bind) RPAREN stmts =
   nonempty_list(statement)` — `nonempty_list` makes ≥1 statement mandatory, so
   this arm is a syntax error on the post-lock route too, not merely a pre-lock
   pending-route rejection (read this session; no build run).
3. **Canonical authority:** `examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol:68-88`
   — every `WHEN CONSTR` arm, including the accepting one, carries at least one
   statement.
4. **Corpus convention:** mechanical scan (awk, this session) of every corpus
   `.cabol` artifact using `EVALUATE MATCHING` found exactly one other empty arm
   in existence: W5 sibling CU-162 `.cabol:219-223` — reviewed REVISE this same
   round (w5-r1 CU-162-cabal REVIEW.md, identical finding). Every prior-wave
   accepted artifact bodies each arm (CU-005, CU-041, CU-086, CU-110, CU-143,
   CU-146 all checked). A W5 artifact deviating without an accepted precedent is
   a finding per the campaign's consistency law.

Also undisclosed: neither the banner nor LIMITATIONS.md flags the empty arm as a
deviation — the banner presents "Falls through to ACCEPT" as unremarkable, and
LIMITATIONS.md's cabol section (4 entries + 3 uncertainties) never mentions it.

**Semantics are correct** (fall-through to the trailing `ACCEPT.` realizes the
source's `pconstant True`, Certifying.hs:66) — this is purely a legality break,
fully repairable.

**Exact correction (mechanically minimal):** give the arm one statement — `ACCEPT`
— spelled exactly as the artifact's own nested accepting arm already does at
line 235:

```
              WHEN CONSTR 0 (WS-CRED, WS-REG-DEPOSIT)
      *    TxCertRegStaking (genTxCert 235-236): the source's
      *    own pconstant True (66); the deposit is ignored,
      *    Nothing or Just alike (register tests 167-168).
                  ACCEPT
```

(bare `ACCEPT`, no period — the sentence continues through `END-EVALUATE` to the
trailing `ACCEPT.`, matching CU-005 `.cabol:142-145`'s arm-statement style and
LOCK:52's mid-sentence `ACCEPT`.) With that one line added, every form in the
artifact is authority-sanctioned and a6_confirmed flips to true.

---

## Class 1 — Fidelity: PASS (zero blocking findings)

Source read in full and hash-verified:
`…/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Certifying/Contracts/Certifying.hs`
(sha256 `c050651676a53d821358101c2b3dff1eb7caed2e514112b471d59d9d9741c026` — matches
the ask's expected hash). Every policy-bearing element traces:

| Source (Certifying.hs) | Artifact | Verified |
|---|---|---|
| certifying purpose only; other script infos `perror` (:87-90) | sole `02 CERTIFYING-INFO USAGE DATA TAG 3.` LINKAGE declaration (LD-C3 one-TAG boundary) — `.cabol:175` | Phase 8 authority lines 90-93: `CertifyingScript = Constr 3 [CertificateIndex, TxCert]` ✓ |
| cert index ignored (`PCertifyingScript _idx`, :88) | `03 FILLER USAGE DATA. *> certificate index` — `.cabol:176` | ✓ |
| redeemer = `pasInt # expirationData` (:85), POSIX-ms Integer | `02 REDEEMER USAGE INTEGER.` (:168); fence operand `REDEEMER OF SCRIPT-CONTEXT` (:200) | test driver applies `toData` of a plain `Integer` (Test/Certifying.hs:156, 209-214 `evalScript' :: Script -> Integer -> …`, both read) ✓; no unit shift (ms vs ms) |
| tag 0 → `pconstant True` (:66) | WHEN CONSTR 0 arm, accept | ✓ (spelling defect = F-1 above; decision traced) |
| tag 1 → `pisEntirelyAfter` (:67, def :30-40) | `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER REDEEMER OF SCRIPT-CONTEXT` (:199-200) | strictness exact: source closed lb `b>t` / open lb `b>=t` ⇔ effective-lower-bound `F>t` (:36-38) = the CBL-27 pinned vodka/cocktail `IS AFTER` family; spelled on the CU-005 `.cabol:142-143` / CU-041 `.cabol:84-85` accepted template (both lines read this session) ✓ |
| tags 2,3 → `pisDelegateToAbstain # (phead # (ptail # certFields))` (:69-75) | `WHEN CONSTR 2 (WS-CRED, WS-DELEGATEE)` / `WHEN CONSTR 3 (WS-CRED, WS-DELEGATEE, WS-REG-DEPOSIT)` → `PERFORM CHECK-DELEGATE-ABSTAIN` (:201-209) | delegatee bound at positional field 1 ✓ (LD-C3: binds consume successive fields); RegDeleg 3-field wire shape ✓ (genTxCert, Test/Certifying.hs:239-240, read) |
| `delegIdx #== 1` then `drepIdx #== 1` (:48-51) | nested `EVALUATE MATCHING WS-DELEGATEE WHEN CONSTR 1 (WS-DREP)` → `EVALUATE MATCHING WS-DREP WHEN CONSTR 1 ()` → ACCEPT; both WHEN OTHERs REJECT with distinct reasons (:227-247) | exact pair; positive tests posDelegateAbstain/posRegDelegAbstain (Test/Certifying.hs:74-80) and negatives negDelegateNoConfidence/Stake/SpecificDRep (:99-111), negDelegStakeVoteAbstain/negRegDelegStakeVoteAbstain (:134-143) all read and consistent ✓ |
| default → `pconstant False` (:77) | `WHEN OTHER REJECT BECAUSE "CERTIFICATE NOT PERMITTED"` (:210-215) | pool/committee negatives Test/Certifying.hs:118-133 read ✓ |

The one semantic divergence — source accepts a PPosInf validity lower bound
(:40) where the locked `IS AFTER` view rejects non-finite bounds — is recorded
twice, honestly: banner `.cabol:91-98` (with the unconfirmable-transaction
argument) and LIMITATIONS.md cabol entry 1, including the CBL-28-required net
acceptance relation sentence (banner `.cabol:100-108`: decision-exact on every
reachable input, strictly stronger only on the degenerate +inf arm). The CU-164
banner note cited as precedent exists (CU-164 `.cabol:65-72`, read) and CU-164
was ACCEPTed at w1-r2 with the same divergence class. PNegInf rejects in both
(:39) — no divergence. Judged acceptable recording, not a gap.

## Class 2 — Surface legality: FAIL on F-1 only

All other forms verified sanctioned:
- Locked tagged LINKAGE (`.cabol:147-177`) byte-shape follows LOCK:10-43 /
  Phase 8 LD-C3 verbatim, including `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` at
  TxInfo field 9 — exactly the LD-C3 normative extract (authority HTML, LD-C3
  section, read).
- `02 REDEEMER USAGE INTEGER.` — accepted precedent CU-110 `.cabol:262` (read;
  w4-r1 ACCEPT).
- Qualified fence `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER
  <qualified operand>` — LOCK:50-51 template with the CBL-27 relation; CU-005
  pilot-r1 ACCEPT and CU-041 use the identical composed line (read). Pre-lock
  route rejects it — that is the sanctioned A6 pending-route class, unlike F-1
  which the shipped grammar rejects post-lock too (parser.mly:1869-1877 has only
  bare-identifier productions; the qualified shape is LOCK-sanctioned, style
  guide A6 caveat).
- `EVALUATE MATCHING <bare identifier>` scrutenes `CERTIFICATE`, `WS-DELEGATEE`,
  `WS-DREP` — parser wants bare IDENTIFIER (parser.mly:1625); CU-162 precedent.
- `WHEN CONSTR 1 ()` empty bind list — `binds = separated_list(...)` permits
  empty (parser.mly:1640); accepted precedent CU-146 `.cabol:222-255` (w4-r1
  ACCEPT) and CU-143 (w5-r1 ACCEPT).
- Nested `EVALUATE MATCHING` inside an arm and matching on a WS `USAGE DATA`
  bind — CU-143 `.cabol:598-610` (read; w5-r1 ACCEPT).
- `01 WS-CERTIFICATE-BINDS.` group of `05 … USAGE DATA.` — CU-086 `.cabol:133-134`
  (read; w1-r1 ACCEPT), FC05 WS-BIND groups.
- `PERFORM CHECK-DELEGATE-ABSTAIN` (GRAMMAR §5:138; FC03), bare `ACCEPT`
  mid-sentence (LOCK:52), `REJECT BECAUSE` with distinct reason literals
  (CBL-07; three distinct messages present), no `SCRIPT-PURPOSE.` on the tagged
  LINKAGE (CBL-04 — correctly omitted; purpose carried in banner line 8).
- No minting-shell/pragma composition issue (not a minting artifact; no
  `Context.Tx.*` forms, no v3 pragma).

## Class 3 — Idiomaticity: PASS

Reads like the canonical family: FC05 dispatch shape, LOCK linkage, CU-005
fence, CU-086 binds, verb-noun paragraphs (`VALIDATE-CERTIFYING`,
`CHECK-DELEGATE-ABSTAIN`), banner documents datum/wire shapes per CBL-03/FC05:6-32.
The only idiomatic inconsistency is F-1 itself (the artifact's own nested arm at
:235 spells the bodied `ACCEPT` the outer arm lacks) — subsumed by the class-2
finding and its correction. Non-blocking observation (banner prose only, no
artifact effect): the parenthetical "(genDRep 224-230)" for the DRep
Constr 0/1/2 numbering is loose — the generator's `oneof` order (Abstain,
NoConfidence, DRep) does not match tag order (DRep=0, Abstain=1,
NoConfidence=2); the substantive numbering is instead pinned by the source's own
`drepIdx #== 1` (Certifying.hs:50-51) plus the positive/negative tests, which I
verified directly.

## Class 4 — Honesty: PASS

Every testable SOURCE.md / LIMITATIONS.md / VERIFICATION.md claim audited:
- Source sha256 pin: recomputed, matches (see checks).
- Plinth twin sha256 `aa4f39ee8e070ad857a40148bb35b882835b38fc41cbd2c9838cfaa4f6c89b25`
  (LIMITATIONS pascard section): recomputed over
  `src/Certifying/Contracts/CertifyingPlinth.hs` — matches exactly.
- Banner citations CU-110 `.cabol:262`, CU-005 `.cabol:142-143`, CU-041
  `.cabol:84-85`: all read, all say what is claimed.
- Test-file citations (Test/Certifying.hs 121-133, 156, 167-168, 211-214,
  232-245, 216-230; positives 76-81, negatives 99-111, 135-143): all read and
  consistent (see Class 1 table).
- CU-164 banner note: exists as claimed.
- VERIFICATION.md cabol gate: reproduced independently (below) — exit code and
  diagnostic match; the recorded truncation is a prefix of the true first
  diagnostic line, not a fabrication.
- LIMITATIONS cabol section: all four entries + three lane uncertainties check
  out against reality; uncertainty 1 (REDEEMER as VALIDATE operand) is resolved
  affirmatively by the CU-005/CU-041 qualified-operand precedent and GRAMMAR
  §6:183/191; uncertainty 2 (PPosInf direction) by the CU-164 note + locked
  family. The one disclosure gap (empty arm) is charged under F-1, class 2 —
  it is an unsanctioned form presented as normal, not an overstated fidelity
  claim or fabricated evidence; REJECT is not warranted.

## Class 5 — License/provenance: PASS

Header block `.cabol:1-12` carries every A1 field: unit id, corpus row CC-0166,
repo, pin `e21532661107…`, path, source sha256 (verified), license BSD-3-Clause,
base commit `2c2700dcc…` (matches the ask), date 2026-09-29, lane, reviewer
`queued` — correct for a round-1 artifact never through an earlier review. Lane
id `w5-cu-0166-cabol` follows the wave-consistent campaign convention
(`w<wave>-cu-<NNNN>-cabol`: CU-086 w1, CU-110/CU-146 w4, CU-143 w5 all
accepted with it), so no deviation finding. BSD-3-Clause hygiene fine (A8).

## Class 6 — Parse evidence: PASS

VERIFICATION.md records command (`dune exec cabol -- parse <artifact>`, executed
via `_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic (truncated absolute-path
form). Independently reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.cabol
error: [CABOL-SYNTAX-ERROR] examples/…/CU-166-…cabol:147:36
 147 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
EXIT=1
```

Same exit, same error class, same location class as the LOCK baseline (style
guide §Surface-baseline caveat: exit 1, `Unknown keyword '0'` on the TAG 0 line)
— the sanctioned pre-lock rejection of locked-surface forms (A6 evidence, not a
defect). Note the route stops at line 147 and therefore cannot adjudicate F-1;
F-1 rests on the grammar/parser/canonical/corpus authorities above.

---

## Checks run (this session)

1. `shasum -a 256` artifact → `ebfe63df6ccee029e528fe0e1efacf87b1cf8b8fb40dcf38b36581cfb78397db` (matches ask).
2. `shasum -a 256` corpus source `src/Certifying/Contracts/Certifying.hs` → `c050651676a53d821358101c2b3dff1eb7caed2e514112b471d59d9d9741c026` (matches ask); file read in full.
3. `shasum -a 256` `src/Certifying/Contracts/CertifyingPlinth.hs` → `aa4f39ee8e070ad857a40148bb35b882835b38fc41cbd2c9838cfaa4f6c89b25` (matches LIMITATIONS claim).
4. Parse gate reproduction (exact command and output above) — exit 1, `[CABOL-SYNTAX-ERROR] …:147:36`.
5. Read: REVIEW-RUBRIC.md; sections/cabol.md (all CBL rules cited above); test/family/locked_fc01/family_vesting_claim.cabol; FC05 ref.cabol; PHASE8-DESIGN-ACTIONS.html (LD-C3 section + ScriptInfo wire facts lines 77-93); docs/CABOL - Formal Grammar Specification.md §5-6 (lines 120-199).
6. Read `src/parser/parser.mly` productions: `when_constr_arm` (1638-1642), `when_constr_arm_list` (1648-1654), `validate_statement` (1856-1877), `EVALUATE MATCHING` (1625-1631) — no build run.
7. Corpus scans (grep/awk over `examples/corpus-idiomatic/cardano-2026-08-29/*.cabol`): empty-bind `WHEN CONSTR n ()` precedent (CU-146, CU-143); statement-less WHEN-arm scan across all MATCHING users (only CU-162 and CU-166); lane-id convention census.
8. Precedent reads: CU-110 `.cabol:262,438`; CU-005 `.cabol:138-146`; CU-041 `.cabol:80-88`; CU-086 `.cabol:133-150`; CU-143 `.cabol:409-493,598-621`; CU-162 `.cabol:140-236`; CU-164 `.cabol:58-72`.
9. Review-dossier verdict lookups (read-only): CU-005 pilot-r1 ACCEPT; CU-086 w1-r1 ACCEPT; CU-164 w1-r1 REVISE → w1-r2 ACCEPT; CU-110 w4-r1 ACCEPT; CU-146 w4-r1 ACCEPT; CU-143 w5-r1 ACCEPT; CU-162 w5-r1 REVISE (same construct as F-1).
10. Corpus test file `test/Certifying/Test/Certifying.hs` (pinned repo, read-only): lines 74-82, 99-112, 118-144, 153-170, 209-246.
11. Column/tab discipline: awk check — no tabs; no code line starting before col 8 or at cols 9-10; comments at col 7 (`      *`); statements col 12+; subordinate entries col 11 (LOCK alignment).

## What I did NOT check

- No `dune`/`make` invocations (forbidden by the ask); parser claims rest on
  reading `src/parser/parser.mly`, and the parse gate on the prebuilt
  `_build/install/default/bin/cabol`.
- coverage.jsonl / campaign ledgers: not present at the stated campaign path
  (`lode/language-family/corpus-translation-2026-09-17/` holds only HARNESS.md,
  REVIEW-RUBRIC.md, STYLE-GUIDE.md, WORK-ORDER-TEMPLATE.md, reviews/, sections/,
  waves/), so lane-id-to-coverage matching could not be verified; the wave-wide
  `w5-cu-NNNN-cabol` convention was verified against the artifacts instead.
- Plutus V3 `ToData` constructor numbering was not re-derived from ledger-api
  sources; it is taken from the Phase 8 authority wire facts, the repo's own
  test builders, and the source's own `#== 1` checks — three mutually
  consistent grounds.
- The unit's four non-cabol artifacts (pascard/adabasic/karda/cardalog) are out
  of scope for this cell review.
- `reviews/pilot-t17/REVIEW.md` §2 was not re-read; the substantive fence pin
  was verified via CBL-27 itself and the CU-005/CU-041 lines.

## Verdict

**REVISE** — apply the F-1 correction (add `ACCEPT` as the single statement of
the `WHEN CONSTR 0` arm at `.cabol:190-194`). Nothing else blocks: fidelity,
honesty, provenance and parse-evidence classes pass clean, and with F-1 applied
the artifact qualifies as accepted-pending-route (a6_confirmed true; the route
rejection at the locked TAG 0 line is reproduced and logged). Per plan L-5 the
revise goes to a fresh lane with these notes attached; reviewer is not the
author.
