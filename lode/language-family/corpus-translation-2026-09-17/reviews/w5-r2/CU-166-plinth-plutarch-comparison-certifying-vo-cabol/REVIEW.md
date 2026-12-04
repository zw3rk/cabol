# Senior review — CU-166-plinth-plutarch-comparison-certifying-vo × cabol (W5, round 2 — FINAL)

**VERDICT: ACCEPT** (accepted-pending-route). Zero blocking findings across all
six rubric classes. **a6_confirmed: true** — every locked-surface form the
artifact uses is authority-sanctioned (list under Class 2), and the pre-lock
route rejection is reproduced twice and logged in VERIFICATION.md. Per the
verdict law this ACCEPT is FINAL at this round; the controller records it
(A11/A12) and sets the coverage row.

Reviewer identity: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3),
fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution (CLAUDE.md); date 2026-09-30; campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W5 review round 2 (campaign plan
T-21/L-5). Reviewer never the author; translator/reviser self-reports not seen
and not reconstructed (plan §9 bias control).

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.cabol`
(sha256 `2bc97a0810b3f7851d27ac25e452ce9d5a379e4579a63206a089c9450a6c28d9`,
recomputed this session — matches the ask).

---

## Round-1 corrections — verification

Round-1 dossier (`reviews/w5-r1/CU-166-…-cabol/REVIEW.md`) returned REVISE on
exactly one finding:

- **F-1 (class 2): statement-less `WHEN CONSTR 0` arm** — correction: replace
  the comment line `*    Falls through to ACCEPT.` with one bare `ACCEPT`
  statement (no period), 18-space indent, as the arm's single statement.
  **applied-exactly.** Evidence: `git diff 6d75c978b -- <artifact>` (run this
  session) shows the artifact's ONLY change since the round-1-reviewed bytes
  (sha `ebfe63df…`, recomputed from `git show 6d75c978b:<artifact>`, matching
  the round-1 dossier's recorded hash) is:

  ```
  -      *    Falls through to ACCEPT.
  +                  ACCEPT
  ```

  `sed -n '194p' | cat -A` → `                  ACCEPT$` — exactly 18 spaces,
  bare `ACCEPT`, no period, matching the round-1 correction block byte-for-byte.
  No other `.cabol` change; the arm at `.cabol:190-194` now carries one
  statement. Corpus-wide census (awk over every `examples/corpus-idiomatic/
  cardano-2026-08-29/*/*.cabol`, comment = `*` at col 7): zero statement-less
  WHEN CONSTR arms remain anywhere — this artifact's fix and the sibling
  CU-162 fix both landed.

The revision introduced no new defects: the diff is one line, and every check
below was re-run afresh on the current bytes.

---

## Class 1 — Fidelity: PASS (zero blocking findings)

Corpus source read IN FULL this session:
`…/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Certifying/Contracts/Certifying.hs`,
sha256 recomputed → `c050651676a53d821358101c2b3dff1eb7caed2e514112b471d59d9d9741c026`
(matches the ask and SOURCE.md). The repo's own test driver
(`test/Certifying/Test/Certifying.hs`, same pinned commit, read-only) was read
to pin the wire/test claims. Every policy-bearing element traces:

| Source (Certifying.hs) | Artifact | Verified this session |
|---|---|---|
| certifying purpose only; other script infos `perror` (:87-90) | sole `02 CERTIFYING-INFO USAGE DATA TAG 3.` (.cabol:175) | Phase 8 authority (read): `CertifyingScript = Constr 3 [CertificateIndex, TxCert]`; a non-certifying ScriptInfo fails the TAG 3 decode → reject ✓ |
| cert index ignored (`PCertifyingScript _idx`, :88) | `03 FILLER USAGE DATA. *> certificate index` (.cabol:176) | ✓ |
| redeemer = `pasInt # expirationData` (:85), plain Integer | `02 REDEEMER USAGE INTEGER.` (.cabol:168); fence operand `REDEEMER OF SCRIPT-CONTEXT` (.cabol:200) | test driver applies `PlutusTx.toData exp` with `exp :: Integer` (Test/Certifying.hs:156, :159, `mkCertifyingTests`; `evalScript'` :209-214 per round-1, consistent) — read; POSIX ms vs ms, no unit shift (CBL-18) ✓ |
| tag 0 → `pconstant True` (:66) | `WHEN CONSTR 0` arm → bare `ACCEPT` (.cabol:194) + trailing `ACCEPT.` (.cabol:218) | ✓ (the F-1 repair; decision traced, now legally bodied) |
| tag 1 → `pisEntirelyAfter` (:67; def :30-40) | `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER REDEEMER OF SCRIPT-CONTEXT` (.cabol:199-200) | source arms read myself: closed lb `time #> threshold`, open lb `time #>= threshold` (:38) = effective-lower-bound `F > t` — arm-for-arm the CBL-27 vodka/cocktail `valid_after` pin → `IS AFTER` is the pinned spelling; CU-005 `.cabol:142-143` and CU-041 `.cabol:84-85` read this session show the identical accepted composed line ✓ |
| tags 2,3 → `pisDelegateToAbstain # (phead # (ptail # certFields))` (:69-75) | `WHEN CONSTR 2 (WS-CRED, WS-DELEGATEE)` / `WHEN CONSTR 3 (WS-CRED, WS-DELEGATEE, WS-REG-DEPOSIT)` → `PERFORM CHECK-DELEGATE-ABSTAIN` (.cabol:201-209) | delegatee at bind position 1 = field 1 (`ptail` drops field 0) ✓; RegDeleg 3-field shape matches the repo's own builders (TxCertRegDeleg someCred delegatee lovelace, test file read) ✓ |
| `delegIdx #== 1` then `drepIdx #== 1` (:48-51) | nested `EVALUATE MATCHING WS-DELEGATEE WHEN CONSTR 1 (WS-DREP)` → `EVALUATE MATCHING WS-DREP WHEN CONSTR 1 ()` → ACCEPT; both WHEN OTHERs REJECT with distinct literals (.cabol:227-247) | exact pair ✓; pinned by the repo's tests, all read: posDelegateAbstain (:75-76) / posRegDelegAbstain pass; negDelegateNoConfidence (:99), negDelegateStake, negDelegateSpecificDRep, negDelegStakeVoteAbstain (:135-136), negRegDelegStakeVoteAbstain (:139-140) fail ✓ |
| default → `pconstant False` (:77) | `WHEN OTHER REJECT BECAUSE "CERTIFICATE NOT PERMITTED"` (.cabol:210-215) | pool/committee negatives negPoolRegister (:121-122), negPoolRetire, negAuthHotCommittee (:129-130) read ✓ |

No silent simplification found. The one semantic divergence — source accepts a
PPosInf validity lower bound (:40) where the locked lower-bound view rejects
non-finite bounds — is disclosed twice, honestly and conservatively: banner
`.cabol:91-98` (with the unconfirmable-transaction argument) and LIMITATIONS.md
cabol entry 1 (direction stated: strictly stronger on that one degenerate arm);
the CU-164 banner note cited as precedent exists (read this session, CU-164
`.cabol` banner item 5). PNegInf rejects in both (:39). CBL-28 net-relation
statement present (banner `.cabol:100-108`: decision-exact on every reachable
input; no reachable accept the source rejects and vice versa). Purpose never
swapped (A9): certifying throughout, no spending/minting drift.

## Class 2 — Surface legality: PASS

Every form the artifact uses is authority-sanctioned (A6(a)):

- Tagged LINKAGE byte-shape `.cabol:147-177` — LOCK:10-43 / Phase 8 LD-C3
  normative extract (both read this session): `01 SCRIPT-CONTEXT USAGE DATA
  TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` / sixteen positional `03 FILLER`s
  with `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` at field 9; the SIGNATORY slot
  is a FILLER (`*> signatories (no signer leg)`) — legitimate, LD-C3: "FILLER
  consumes one unused position".
- `02 CERTIFYING-INFO USAGE DATA TAG 3.` + two positional children — LD-C3
  wire facts (authority HTML, read): `CertifyingScript = Constr 3
  [CertificateIndex, TxCert]`. No `SCRIPT-PURPOSE.` emitted — CBL-04 correct
  for a tagged-linkage artifact; purpose in banner line 8.
- `02 REDEEMER USAGE INTEGER.` — accepted precedent CU-110 `.cabol:262` (read
  this session; w4-r1 ACCEPT).
- Qualified fence `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER
  <qualified operand>` — LOCK:50-51 template (read) + CBL-27 spelling; CU-005
  `.cabol:142-143` / CU-041 `.cabol:84-85` (both read) use the identical
  composed shape. The shipped parser's `validate_statement`
  (parser.mly:1860-1877, read) has only bare-identifier productions, so this
  is a LOCK-sanctioned pre-lock pending-route form — A6 class, not a defect.
- `EVALUATE MATCHING <bare identifier>` + `WHEN CONSTR n (binds)` /
  `WHEN CONSTR 1 ()` (empty bind list) / `WHEN OTHER` / `END-EVALUATE` —
  parser.mly:1625-1654 (read): `scrutinee = IDENTIFIER`,
  `binds = separated_list(...)` permits empty (CU-146 `.cabol:228,236` read;
  w4-r1 ACCEPT), `stmts = nonempty_list(statement)` — now satisfied by every
  arm including CONSTR 0 (`ACCEPT`, parser.mly:1951 statement production;
  LOCK:52 mid-sentence `ACCEPT` precedent).
- `PERFORM CHECK-DELEGATE-ABSTAIN` (CBL-16/FC03), `REJECT BECAUSE` with three
  distinct reason literals (CBL-07; .cabol:215/240/246), trailing `ACCEPT.`
  (FC05:89), no-period `END-EVALUATE` continuing the sentence to `ACCEPT.`
  (CU-005 `.cabol:144-146`, read).
- `01 WS-CERTIFICATE-BINDS.` group of `05 … USAGE DATA.` — CU-086
  `.cabol:133-134` (read; w1-r1 ACCEPT) + FC05:46-53 WS-BIND groups.
- Column discipline (awk, this session): no tabs anywhere; all comments at
  col 7; divisions/paragraph names at col 8; sentences col 12+; subordinate
  data entries at col 11 exactly as LOCK:11 (`02 TX-INFO`) and FC05:47 (`05
  TL-OWNER-PK`) — verified byte-aligned to the authorities.
- No invented syntax, no cross-language leakage (no `txInfo.`, no Haskell),
  no minting forms, no pragma. A7 clean.

## Class 3 — Idiomaticity: PASS

Reads like the canonical family: FC05 EVALUATE MATCHING dispatch shape
(.cabol:189-216 ≈ FC05:68-88), LOCK linkage, CU-005 fence spelling, CU-086
binds, verb-noun paragraphs (`VALIDATE-CERTIFYING`, `CHECK-DELEGATE-ABSTAIN`,
CBL-20), WS- prefixes (CBL-21), banner documenting wire shapes per CBL-03 /
FC05:6-32 long form, distinct reject literals per CBL-07. No non-idiomatic
legal constructs found; no rewrite suggestions. Non-blocking observation
(carried from round 1, unchanged, banner prose only — no artifact effect):
the parenthetical "(genDRep 224-230)" as a *numbering* ground is loose (the
generator's `oneof` order Abstain/NoConfidence/DRep does not match wire tag
order DRep=0/Abstain=1/NoConfidence=2), but the numbering the artifact
dispatches on is independently pinned by the source's own `drepIdx #== 1`
(Certifying.hs:50-51) plus the positive/negative test outcomes, all verified
directly this session; the artifact's semantics do not rest on the loose
citation.

## Class 4 — Honesty: PASS

Every testable SOURCE.md / LIMITATIONS.md / VERIFICATION.md claim audited
afresh on current bytes:

- Source sha256 pin: recomputed → matches (Checks 1-2).
- Plinth twin sha256 `aa4f39ee…` (LIMITATIONS pascard section): recomputed
  over `src/Certifying/Contracts/CertifyingPlinth.hs` → matches exactly.
- Banner precedent citations: CU-110 `.cabol:262` (`02 REDEEMER USAGE
  INTEGER.`), CU-005 `.cabol:142-143` (fence), CU-041 `.cabol:84-85` (fence),
  CU-164 banner note (non-finite bounds) — all read this session, all say
  what is claimed.
- Test-file citations pinned by grep -n this session: posRegister :68,
  posRegisterNoDeposit :83-84 (register tests :167-168), posDelegateAbstain
  :75-76, negDelegateNoConfidence :99, pool/committee negatives :121-133,
  stake-vote-abstain negatives :135-143, `toData exp` :156/:159 — all present
  and consistent with the banner's claims.
- LIMITATIONS cabol section: entries 1-4 and uncertainties 1-3 all check out
  against reality (uncertainty 1 resolved affirmatively by the CU-005/CU-041
  qualified-operand precedent read this session; uncertainty 2 by the CU-164
  note read this session; uncertainty 3 matches the artifact — WHEN OTHER
  covers tags ≥4, no numbering asserted).
- VERIFICATION.md cabol gate: reproduced twice this session (Checks 8-9) —
  exit 1 both times; the relative-path invocation's first diagnostic line is
  BYTE-EXACT the recorded diagnostic (same error class, same location
  147:36); the mechanical state `parse-rejected-route-prelock (re-gated post
  w5-r1-revise 2026-09-30)` matches reality on the current bytes.
- No overstated fidelity, no missing limitation for any divergence I found,
  no fabricated verification data. REJECT not warranted on any ground.

## Class 5 — License/provenance: PASS

Header `.cabol:1-12` carries every A1 field: unit id, corpus row CC-0166,
repo, pin `e21532661107…`, path, source sha256 (verified), license
BSD-3-Clause, purpose, base commit `2c2700dcc…` (matches the ask), date
2026-09-29, lane `w5-cu-0166-cabol`, reviewer `queued (a senior review is
pending; you never self-accept)` — queued-plus-prose, correct for an artifact
not yet accepted at review time; never self-filled. Lane id follows the
accepted wave-wide convention (census this session: `w1-cu-0086-cabol`,
`w4-cu-0110-cabol`, `w4-cu-0146-cabol`, `w5-cu-0143-cabol`, `w1-cu-164-cabol`
— all on accepted artifacts). BSD-3-Clause hygiene fine (A8); SOURCE.md
consistent with the header and the ask.

## Class 6 — Parse evidence: PASS

VERIFICATION.md records the command (`dune exec cabol -- parse <artifact>`,
executed via `_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock (re-gated post w5-r1-revise 2026-09-30)`, and
the first diagnostic. Reproduced independently this session from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.cabol
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/…/CU-166-…cabol:147:36
 147 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
EXIT=1
```

Exit 1, error class and location exactly as recorded; the rejection sits on
the locked `TAG 0` LINKAGE line — the same rejection LOCK itself suffers on
today's route (style-guide Surface-baseline caveat: LOCK → exit 1,
`Unknown keyword '0'` at its TAG 0 line), i.e. the sanctioned pre-lock
pending-route class, evidence not defect (A6(b)). Relative-path rerun
reproduces VERIFICATION.md's recorded diagnostic byte-exact. Note the route
stops at line 147 and so cannot adjudicate the WHEN-arm shapes; A3 legality
was judged by authority above, as the rubric requires.

---

## Checks run (this session)

1. `shasum -a 256` artifact → `2bc97a0810b3f7851d27ac25e452ce9d5a379e4579a63206a089c9450a6c28d9` (matches ask).
2. `shasum -a 256` corpus source `src/Certifying/Contracts/Certifying.hs` → `c050651676a53d821358101c2b3dff1eb7caed2e514112b471d59d9d9741c026` (matches ask); file read in full.
3. `git show 6d75c978b:<artifact> | shasum -a 256` → `ebfe63df…` (round-1 dossier's recorded hash) + `git diff 6d75c978b -- <artifact>` → exactly the one-line F-1 correction; `sed -n '194p' | cat -A` → `                  ACCEPT$`. Companions diff: `.clog` (out of scope) and VERIFICATION.md re-gate only.
4. `shasum -a 256` `src/Certifying/Contracts/CertifyingPlinth.hs` → `aa4f39ee8e070ad857a40148bb35b882835b38fc41cbd2c9838cfaa4f6c89b25` (matches LIMITATIONS claim).
5. Parse gate reproduced twice (absolute path, exit 1, `[CABOL-SYNTAX-ERROR] …:147:36`, `Unknown keyword '0'`; relative path → first diagnostic byte-exact vs VERIFICATION.md).
6. Read: REVIEW-RUBRIC.md; sections/cabol.md (CBL-01..30); test/family/locked_fc01/family_vesting_claim.cabol (full); FC05 ref.cabol (full); PHASE8-DESIGN-ACTIONS.html LD-C3 section + ScriptInfo wire facts (extracted).
7. Read `src/parser/parser.mly` productions: `EVALUATE MATCHING` (1625-1631), `when_constr_arm` (1638-1642), `when_constr_arm_list` (1648-1654), `validate_statement` (1860-1877), `REJECT`/`ACCEPT` statements (1935, 1951) — no build run.
8. Read the repo test driver `test/Certifying/Test/Certifying.hs` (positive/negative contexts, `mkCertifyingTests` toData application, genDelegatee/genDRep/genTxCert) + `grep -n` line-number pinning.
9. Corpus mechanical scans over `examples/corpus-idiomatic/cardano-2026-08-29/*/*.cabol`: statement-less WHEN-arm census (zero remaining), tab check (none), comment-column check (all col 7), lane-id census.
10. Column-discipline awk on the artifact (Area A col 8 / sentences col 12+ / subordinate entries col 11 = LOCK:11/FC05:47 alignment).
11. Precedent reads this session: CU-005 `.cabol:138-150`; CU-041 `.cabol:84-85`; CU-086 `.cabol:133-135`; CU-146 `.cabol:228,236`; CU-164 banner item 5; CU-110 `.cabol:262` (grep-verified).

## What I did NOT check

- No `dune`/`make` invocations (forbidden by the ask); parser claims rest on
  reading `src/parser/parser.mly`, and the parse gate on the prebuilt
  `_build/install/default/bin/cabol` symlink.
- Campaign ledgers (campaign.lock.json, coverage.jsonl, units.jsonl,
  review-log.jsonl, STATUS.md) are not present at
  `lode/language-family/corpus-translation-2026-09-17/` (directory listed this
  session: HARNESS.md, REVIEW-RUBRIC.md, STYLE-GUIDE.md, WORK-ORDER-TEMPLATE.md,
  reviews/, sections/, waves/), so lane-id-to-coverage matching and the A12
  ledger entry could not be verified; the lane-id convention was verified
  against the accepted artifacts instead.
- Plutus V3 `ToData` constructor numbering not re-derived from ledger-api
  sources; grounded in the Phase 8 authority wire facts + the repo's own test
  builders + the source's own `#== 1` checks (three mutually consistent
  grounds, two of them read this session).
- The locked `VALIDATE TIME-RANGE` semantics on non-finite bounds was not
  re-derived from an implementation (the locked route is not implemented);
  the CU-164 banner note is the citable precedent, and the divergence is
  disclosed in the conservative (artifact-stricter) direction.
- The unit's four non-cabol artifacts (pascard/adabasic/karda/cardalog) are
  out of scope for this cell review; the `.clog` diff seen in Check 3 was not
  audited.
- `reviews/pilot-t17/REVIEW.md` §2 not re-read; the fence pin was verified via
  CBL-27's own statement plus the CU-005/CU-041 lines and the source arms.

## Verdict

**ACCEPT — accepted-pending-route, FINAL (round 2 of 2).** The single round-1
blocking finding was applied exactly; a fresh scoring of all six classes on
the current bytes finds zero blocking findings; every locked-surface form is
authority-sanctioned and the pre-lock route rejection is reproduced and
logged (a6_confirmed true). The controller records the verdict (A12) and sets
the coverage row (A11).
