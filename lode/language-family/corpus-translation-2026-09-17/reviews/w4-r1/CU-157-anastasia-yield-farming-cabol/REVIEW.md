# REVIEW — CU-157-anastasia-yield-farming x cabol (W4 round 1)

**Verdict: REVISE** (four exact corrections; no fabrication, no dishonest evidence — REJECT not warranted)
**a6_confirmed: true** (every locked-surface form used is authority-sanctioned, and the pre-lock parse
failure was reproduced and is logged in VERIFICATION.md)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
  review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md), after the
  Kimi allowance was exhausted. Date 2026-09-28. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W4 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.cabol`
  (447 lines) — sha256 `bc0c803f8b92e21b446556346694bd179988a06146615a85da99b0bb4df6716a`,
  re-verified by me (check 1 below).
- Source of record: `repositories/Anastasia-Labs/yieldfarming/ec10ce6bbf1c/src/YieldFarming.hs`
  under the corpus root — sha256 `e088f24e9b0371e74405c21b303eb328b3789bc03225364014e77397c998db08`,
  re-verified by me, read in full (check 2).

## Six-class scoring

### 1. Fidelity (blocking) — TWO findings (repairable by recording)

The three-branch dispatch, the owner-signature legs (incl. the ScriptCredential→perror mapping),
datum continuity, census pinning, the lovelace-order restatement, the AddRewards fail-closed tail,
and the validator-parameter relocation are all faithful and traceable; the big deviations
(hash-witnessed datum, whole-Value order, unique-token cap, index plumbing, batcher-auth folding)
are recorded in LIMITATIONS.md lines 9-22 and match what the code does. Two narrower corners are
NOT recorded:

**F-1 (class 1) — Address-continuity staking-credential corner undisclosed.**
Source: `ownOutput.address #== ownInput.address` (YieldFarming.hs:153 and :172) compares full
Plutus `Address` = payment credential **and** staking credential. Artifact: continuity "rides the
census pinning" (artifact:395, banner:414); the census intrinsics match the **payment credential
only** — `src/cps/transform.ml:2799-2803` ("counting entries whose payment credential is a
ScriptCredential matching the supplied hash") and `src/cps/transform.ml:3082-3086` (same for
outputs). A Harvest continuation paid to the same script payment credential with a **different
staking credential** passes here (census 1/1, datum fields equal, owner signs) and fails the source.
LIMITATIONS.md line 12 claims the census is "stronger" with no staking exception, and the banner's
net-acceptance sentence (artifact:162-170, "accept exactly the source-accepted transitions … weaker
there") enumerates only the hash-witnessed weaker corners. Correction: add a LIMITATIONS entry
(address equality restated on the payment credential only via the census; staking-credential change
on the continuation accepts here, rejects in the source — weaker corner) and amend the
net-relation sentence accordingly. No code change required.

**F-2 (class 1) — Redeemer/datum decode-strictness corners undisclosed.**
Source: `instance PTryFrom PData PYieldFarmRedeemer` (YieldFarming.hs:104) + the PDataRecord shapes
(:94-97) enforce per-arm exact arity (Terminate [], Harvest [ownIndex], Add [ownIndex, authIndex])
and per-field types; PYieldFarmDatum likewise (:75-78). Artifact: the redeemer is dispatched by
`EVALUATE MATCHING REDEEMER` (artifact:289-310), and `transform_evaluate_matching`'s arm builder
(`src/cps/transform.ml:3955-4010`) walks N HeadList/TailList binds with **no NullList check** on
the scrutinee — `WHEN CONSTR 1 (HS-OWN-IDX)` (artifact:294) enters the Harvest arm for
`Constr 1 [i, junk]`, and `WHEN CONSTR 0 ()` (artifact:290) matches tag 0 with any arity, where the
source's decode errors. Likewise the boundary decode types lpCS/lpTN as raw `USAGE DATA`
(artifact:274-276), so a mistyped (non-bytestring) lpCS/lpTN datum passes Terminate/Harvest legs
here and fails the source's PTryFrom. The artifact discloses the analogous output-datum
trailing-fields corner (banner:145-148) but not these. Banner:44-45 ("other shapes fail the
redeemer decode (PTryFrom, 104) — WHEN OTHER rejects") is overstated for same-tag surplus shapes —
they never reach WHEN OTHER. Correction: LIMITATIONS entries for (a) same-tag surplus-arity
redeemers accepted here / decode-error in source, (b) datum field typing not restated at the
boundary (tag+arity pinned, field types raw Data), and reword banner:44-45 to "other **tags** fail
the redeemer decode; same-tag arity/typing is not checked by EVALUATE MATCHING". Recording
suffices (CBL-26/28: the surface has no arity-exact match or typed datum fields); no code change
required.

### 2. Surface legality (blocking) — PASS

Every construct is sanctioned; no invented syntax, no cross-language leakage:

- Locked LINKAGE forms verbatim from LOCK (`test/family/locked_fc01/family_vesting_claim.cabol`):
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` with 16 `FILLER USAGE DATA`
  slots (LOCK:10-29), `02 SPENDING-INFO USAGE DATA TAG 1.` + `SPENDING-REF USAGE DATA TAG 0.` +
  `TX-ID PIC X(32) USAGE BYTE-STRING` + `TX-INDEX USAGE INTEGER` (LOCK:34-37, artifact:262-265),
  `USAGE DATA TAG 0 OPTIONAL` datum with typed children (LOCK:40-43, artifact:273-276),
  `02 REDEEMER USAGE DATA.` (LOCK:31, artifact:257).
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER … END-EVALUATE` — FC05:68-88 (CBL-15);
  empty bind list `WHEN CONSTR 0 ()` — accepted artifacts CU-005/CU-007/CU-040 among 30+;
  qualified subject `EVALUATE MATCHING OWNER-ADDR OF SPENDING-DATUM` (artifact:325) — accepted
  CU-006:195, CU-024:269, CU-123:252; nested MATCHING walk — accepted CU-006/CU-024 (and the
  co-W4 CU-142:424-426 shape).
- `VALIDATE SIGNATURE OF WS-OWNER-PKH USING TX-INFO OF SCRIPT-CONTEXT` (artifact:329-330) —
  LOCK:48-49 qualified form; WS-variable signer per FC05:83 (`VALIDATE SIGNATURE OF TL-OWNER-PK`)
  and accepted CU-007:231 / CU-031:154.
- All eight CALL spellings are in the shipped dispatch table (LD-C4), verified by grep at
  `src/cps/transform.ml:3607-3644`: value-spent-of-asset, count-tx-inputs-at-script,
  count-tx-outputs-at-script, sum-input-value-at-script, sum-output-value-at-script,
  read-input-datum-field-data, read-output-datum-field-data, data-equals.
- `PIC X(1) VALUE x""` (artifact:190-191) — accepted CU-040:157-158 byte-identical block; the
  empty-operand lovelace selection is real (`is_empty_literal_operand`, `src/cps/transform.ml:37`,
  feeding `bounded_sum_output_lovelace_at_script_lookup`, transform.ml:3244-3252).
- No `SCRIPT-PURPOSE.` on the tagged LINKAGE (LD-C3 / CBL-04) — purpose declared in the banner
  (`* purpose: spending`, artifact:8) with the TAG 1 declaration. Not the FC04 minting-shell
  composition case (spending validator, no mint forms).
- Four divisions in order + `END CONTRACT CU-157-YIELD-FARMING.` (CBL-01); fixed columns clean
  (check 4); single `01 SCRIPT-CONTEXT` (CBL-06/08).

### 3. Idiomaticity (quality) — PASS (one non-blocking observation)

Reads like the FC05/LOCK family: numbered banner policy steps, WS- groups with banner tails,
verb-noun paragraphs, nine distinct REJECT reason literals (CBL-07), WS-prefixed scratch with
FC05-style per-arm bind groups `01 WS-BIND-HARVEST / 05 HS-OWN-IDX` (FC05:33-43 pattern, CBL-21),
PIC conventions per CBL-22. No rewrite suggestions. Observation (not a finding): the banner cites
"CU-103/CU-110/CU-142/CU-213" as idiom sources — those are co-W4 units with **no review-log
entry yet** (`corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` — no cabol dossier for them),
so they are not accepted precedent; every borrowed form is independently attested in LOCK, FC05
and accepted artifacts (CU-005/006/007/024/031/040/050/123 — statuses verified, check 10), which
is why this stays an observation. Future banners should cite accepted precedent or mark co-wave
citations as unreviewed.

### 4. Honesty (blocking) — ONE overstated sentence (wording-level; not fabrication → no REJECT)

Every testable companion claim audited TRUE: value-spent-of-asset folds all inputs
(transform.ml:2758-2762 doc); read-output-datum-field-* probes the FIRST output at the script hash
(transform.ml:3273-3278); indexed reads take integer literals only (transform.ml:2875-2879,
3283-3287 — the "Index plumbing" gap is real); validate_exact_list at
transform_v3_helpers.ml:26-36 pins LINKAGE arity exactly; parse evidence reproduces (check 9).

**F-3 (honesty/wording) — "every arm rejects (fail-closed)" is false for Terminate.**
LIMITATIONS.md:18 and banner artifact:91-92 claim that with WS-OWN-HASH unresolved ("VALUE
SPACES"), "the censuses read 0 and every arm rejects". The Terminate arm performs only
CHECK-OWNER-SIGNED (artifact:293, 316-341), which uses no WS-OWN-HASH — Terminate stays live with
an unsubstituted hash. (That liveness is source-faithful: the source's Terminate needs no script
hash, YieldFarming.hs:129-134 — so this is a wrong safety sentence, not a fidelity overstatement.)
Correction: reword both places to "the census-gated arms (Harvest, AddRewards) reject; Terminate
needs no hash and remains live, as in the source."

### 5. License/provenance (blocking) — PASS

Artifact header (artifact:1-12) and SOURCE.md:1-12 carry all A1 fields: unit-id, corpus-row CC-0157,
repo Anastasia-Labs/yieldfarming, pin ec10ce6bbf1c…, path src/YieldFarming.hs, source sha256
(verified, check 2), license MIT (matches the corpus row; no GPL/AGPL hygiene issue), base commit,
date 2026-09-28, lane `w4-cu-0157-cabol` (spelling matches accepted W1/W4 lanes — CU-040
`w1-cu-0040-cabol`, CU-103/110/142 `w4-cu-…`; the retired form was `pilot-cc-NNNN-cabol`,
CBL-30(2)). Reviewer token `queued` is correct for a first-round artifact (CBL-30(1)).

### 6. Parse evidence (blocking) — PASS, one recording blemish (F-4, fix in the same revise)

**F-4** — VERIFICATION.md:14 records the first diagnostic line truncated mid-path
("…CU-157-anastasia-yield-farming/CU-"); the true first line continues
"…CU-157-anastasia-yield-farming.cabol:235:36: Syntax error" with `Error: Unknown keyword '0'`
(full text in check 9). Exit, location and mechanical state are accurate. Correction: record the
complete first diagnostic line (and ideally the `Error:` line) verbatim.

## Verdict rationale

- ACCEPT requires zero findings; F-1/F-2 are class-1 (policy-bearing source branches — full-Address
  equality :153/:172, decode exactness :104/:75-97 — missing from the translation record without a
  limitations entry), F-3 is an overstated companion claim, F-4 a class-6 recording gap → **REVISE**
  with the exact corrections above. All four are recording/wording fixes; none requires weakening
  the artifact, and none is fabrication → REJECT is not warranted.
- a6_confirmed: the artifact uses only authority-sanctioned forms (class 2 above) and the parse
  failure is reproduced (check 9) and logged in VERIFICATION.md — the A6 conditions hold, so after
  a clean revise round the artifact is eligible for accepted-pending-route.

## Checks run (all in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `bc0c803f8b92e21b446556346694bd179988a06146615a85da99b0bb4df6716a` (matches the ask).
2. `shasum -a 256` on the corpus source → `e088f24e9b0371e74405c21b303eb328b3789bc03225364014e77397c998db08` (matches the ask); read YieldFarming.hs in full (190 lines).
3. Read REVIEW-RUBRIC.md, sections/cabol.md, LOCK exemplar, FC05 ref.cabol in full; FC00-FC07 directory listing.
4. Column-discipline awk scan over the artifact (tabs / col<7 / comment marker) → clean.
5. `grep` the CALL dispatch table `src/cps/transform.ml:3607-3644` → all eight used spellings present.
6. Read intrinsic docs: transform.ml:2755-2790 (value-spent-of-asset), 2799-2830 (count-tx-inputs-at-script), 2865-2905 (read-input-datum-field-data), 3082-3105 (count-tx-outputs-at-script), 3233-3300 (sum-output-value-at-script + read-output-datum-field-int); transform.ml:30-60 (`is_empty_literal_operand`); transform_v3_helpers.ml:20-40 (`validate_exact_list`); transform.ml:3936-4010 (`transform_evaluate_matching`).
7. Header/lane/reviewer comparison against accepted CU-005/CU-040 headers.
8. `shasum -a 256` on PHASE8-DESIGN-ACTIONS.html → `454ed2ab…f9bf4` (matches the style-guide pin); LD-C3 present.
9. Parse gate: `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.cabol` → **exit 1**; first diagnostic line:
   `examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.cabol:235:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.cabol:235:36: Syntax error` with `Error: Unknown keyword '0'` at 235:36 on `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` — the same locked-surface pre-lock rejection as LOCK's 10:36 (style-guide A6 caveat). Matches VERIFICATION.md's recorded exit (1), state (parse-rejected-route-prelock) and location (235:36).
10. Precedent-status check via `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` (read-only): CU-005/007/024/031 ACCEPT; CU-006/040/050/123 ACCEPT after one REVISE; CU-103/110/142 no entry (co-W4, this round). Precedent greps: `WHEN CONSTR 0 ()` (30+ artifacts incl. accepted), `EVALUATE MATCHING … OF …` (CU-006:195, CU-024:269, CU-123:252), `VALUE x""` + WS-ADA block (CU-040:156-158), `VALIDATE SIGNATURE OF WS-` (CU-007:231, CU-031:154), `read-*-datum-field-data` (accepted CU-024/040/050), census+`data-equals` (accepted CU-007:205-321).

## What I did NOT check

- The unit's four sibling artifacts (pascard/adabasic/karda/cardalog) and their VERIFICATION.md
  parse rows — out of scope for this cabol review; not re-run.
- Any route beyond the single `cabol parse` command the ask names (no compile/CEK/golden run —
  builds and makes are forbidden to me; nothing was built).
- The corpus catalogue row CC-0157 file itself: license MIT is corroborated by the ask, SOURCE.md
  and the artifact header agreeing; I did not open the row JSON.
- CU-213's existence/acceptance (banner citation) — immaterial: the census-then-probe idiom it is
  cited for is grounded in accepted CU-007/CU-040, which I verified directly.
- The translator's self-report (not in the repo; per bias control it must not be requested or
  reconstructed — it was not).
