# REVIEW — CU-115-teddyswap-uada × cabol (W7 round 2 — FINAL)

- **Verdict: ACCEPT** (recorded accepted-pending-route: `a6_confirmed: true`
  and the pre-lock route rejects the artifact — plan §8 A6). All three
  round-1 corrections verified on the current bytes; a fresh six-class pass
  over the revised artifact finds no blocking defect and no defect newly
  introduced by the revision. Non-blocking observations are recorded in §4.
- **a6_confirmed: true** — every locked-surface form the artifact uses is
  authority-sanctioned (including the round-1 break, now fixed with the
  CU-124-attested arm shape), and the parse failure is reproduced and logged
  (§3 check 4; the recorded diagnostic's line shift is the anticipated
  comment-growth effect and the state/reason are identical).

**Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28
fourth substitution direction (CLAUDE.md), date 2026-09-30 (review executed
2026-10-02); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
W7 review round 2 (campaign plan T-21/L-5 — second and final revise round).
Reviewer is not the author lane. The translator's, reviser's and controller's
notes were not credited as proof; SOURCE.md/LIMITATIONS.md claims were audited
against reality (the pinned source, the pinned opshin copy, the compiler
sources, git history, and my own tool runs).

Artifact under review: `examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.cabol`,
sha256 `514d10681dc3c0632d53f5aed3c8c6913ca8bc6fee021089fcb6335df59f144d`
(round-1 artifact was `858ea66d…99ed`; the revision is commit `0a6db8879`
over the authored `0851e64b7`).

---

## 1. Round-1 corrections — verification on current bytes

- **F-1 (division-semantics claim; class 1/4): applied-with-deviation.** The
  lane took prescribed option (b) — keep the spelling, record the deviation.
  All prescribed elements are present: banner records "COMPUTE / truncates
  toward zero since 2436e9356 (DEF-A-01, after the base pin) … can overshoot
  the true ceil by 1 for negative numerators or negative denominators;
  direction strictly fail-closed (fee >= source fee: accepts a subset)"
  (`.cabol:132-138`); the net-relation paragraph's "the fee arithmetic …
  exact" was deleted and replaced with the prescribed "exact for non-negative
  fractions; fail-closed overshoot otherwise (COMPUTE / truncates toward
  zero since 2436e9356, DEF-A-01 …)" (`.cabol:217-222`); the LIMITATIONS
  cabol section gained the entry (LIMITATIONS.md:19). **Deviation:**
  LIMITATIONS.md:19 adds a qualifier the prescription did not contain — "for
  a negative numerator or negative denominator **with an inexact quotient**".
  I verified the qualifier's accuracy: the overshoot occurs exactly when the
  division the spelled form itself performs (`WS-CEIL-NUM / WS-PCT-DEN`,
  `.cabol:492-493`) has a negative and not-exactly-divisible numerator, so
  the qualifier is correct under that reading (e.g. den=2, num·vol=−5 →
  `(−5+2−1)/2 = −2` exact, no overshoot; den=2, num·vol=−4 → `(−4+2−1)/2 =
  trunc(−1.5) = −1` vs true ceil(−2) = −2, overshoot); under the alternative
  reading (the true quotient num·vol/den being inexact) it would
  under-describe, because the exact-quotient case den=2, num·vol=−4 does
  overshoot. The in-artifact banner — the primary disclosure — carries no
  qualifier and is accurate under every reading, and the safety-bearing
  claims are unconditional and true (verified by arithmetic: trunc(x) ≥
  floor(x) for all x, and opshin's `(num + den − sign(den)) // den` computes
  the exact ceil under floor — `opshin/std/fractions.py:247-248` in the
  pinned corpus copy — so the spelled fee is ≥ the source fee in every case,
  never below). The stale-premise facts were independently re-verified:
  `git show 2436e9356` (2026-09-27, "PDiv -> QuotientInteger (was
  DivideInteger)", self-described breaking semantic change);
  `git merge-base --is-ancestor 2436e9356 2c2700dcc…` → NOT in base;
  `src/uplc/codegen_textual.ml:119` at HEAD → `| PDiv -> QuotientInteger`.
  The deviation is a wording addition, not an omission or an overstatement;
  no acceptance-safety conclusion changes under any reading. Not blocking.
- **F-2 (EVALUATE MATCHING matched arm with empty body; class 2/3):
  applied-exactly.** The whole numbered procedure (steps 3–11) now sits
  inside the `WHEN CONSTR 2 (WS-AUTH-REF-IDX, WS-PAYOUT-IDX)` arm
  (`.cabol:393-579`), `WHEN OTHER` follows at `.cabol:580-582`, END-EVALUATE
  at `.cabol:583` — exactly the prescribed CU-124 shape ("fold the numbered
  steps 3–11 into the arm as CU-124 does"), verified against
  CU-124 `.cabol:217-229` (EVALUATE MATCHING REDEEMER / WHEN CONSTR 0
  (binds) / numbered steps with CALL + IF/REJECT inside the arm) and
  FC05 `ref.cabol:68-88` (multi-statement arms with nested IF/REJECT).
  IF/END-IF balance traced by hand through the new nesting: pairs at
  422-425, 456-464, 479-497 (nested 485-491, 494-496), 503-579 (the step-8
  gate containing 514-516, 526-535 (nested 527-534), 537-540, 555-557,
  561-563, 575-578) — balanced. Control flow is unchanged in substance:
  non-CONSTR-2 redeemers hit WHEN OTHER's REJECT either way.
  **Zero collateral code change, verified mechanically:** the
  whitespace-stripped, non-comment statement multisets of the round-1
  artifact (`git show 0851e64b7:<artifact>`) and the current artifact are
  IDENTICAL (`diff` empty) — the revision moved and re-indented statements
  and edited comments only.
- **F-3 (CBL-28 net-acceptance-relation sentence in LIMITATIONS cabol
  section; class 4): applied-exactly.** LIMITATIONS.md:21 now carries "Net
  acceptance relation (deployed, hash filled): weaker than the source on the
  recorded fail-open corners (mint cardinality, zero-diff missing mint
  entry, payout-amount positionality, auth-NFT gate), stronger on negative
  payout indices, hash-resolved fee datums, and the fee-ceiling overshoot
  for negative fractions (fail-closed COMPUTE / truncation since
  2436e9356); as shipped it accepts nothing" — the prescribed sentence with
  the fee-overshoot direction folded in exactly as the prescription's
  parenthetical directed for an option-(b) F-1 resolution.

## 2. Fresh six-class scoring

**Class 1 — Fidelity (blocking): PASS.** The corpus source of record was
read in full this session (`uada.py`, 216 lines, sha256 verified
`2045e5ea…8791a`, matching the ask; plus `util.py` 180 lines and
`ext_fraction.py`). Every policy-bearing element of the declared rewarding
subject (uada.py:163-215) traces into the artifact or is recorded:
redeemer guard CONSTR 2 with both index binds vs the isinstance dispatch
(163-165 → `.cabol:393-394, 580-582`); identity unwrap = get_script_hash's
`staking_credential.value.credential_hash` (util.py:28-31 → `.cabol:383-386`,
two field-0 unwraps; TxOut/wire shapes confirmed in `src/common/plutus_v3.ml`
and pinned opshin `api_v3.py`); census locked/unlocked over the (b"",b"")
lovelace entry at the own script credential (172-177 → `.cabol:403-410`,
probes registered `src/cps/transform.ml:3611-3644`); expected_diff
subtraction (178 → `.cabol:409-410`); mint quantity equality
(179-181, util.py:144 → `.cabol:419-425`) with the cardinality leg
(util.py:145) and the dict-subscript key-existence leg recorded as gaps
(banner `.cabol:157-167`, LIMITATIONS.md:10-11); the six UAdaFeeParams
fields in source field order (18-31 → `.cabol:435-449`) with the
redeemer-indexed→first-at-hash addressing change, the unrenderable auth-NFT
gate, the unconsumed `parameter_auth_nft_policy_id`, and the
hash-resolved-datum narrowing all recorded (LIMITATIONS.md:12-14;
`resolve_datum_unsafe`'s hash leg confirmed in pinned `opshin/prelude.py`);
fee selection diff<0 → |diff| + withdrawal fields, else diff + mint fields
(194-213 → `.cabol:456-464`); compute_fee's Nothing→min and Fraction→ceil
max (83-96 → `.cabol:477-497`; `mul_fraction_int` = `Fraction(num*b, den)`
confirmed in `ext_fraction.py:4-6`; Fraction CONSTR 1 / Nothing CONSTR 6
confirmed in pinned opshin) with the truncation deviation recorded (F-1);
the 1_000_000 gate (110 → `.cabol:503`); negative-index and short-list
verdicts (111 → `.cabol:514-540`, IndexError-equivalent, wrap deviation
recorded LIMITATIONS.md:16); address and datum structural equality
(112-113 → `.cabol:548-563`, data-equals registered transform.ml:3644); the
amount leg `value[b""][b""] >= expected_fee` (114-116 →
`.cabol:572-578` — the source IS `>=` (uada.py:115), so the probe's
at-least direction is exact and only the positionality is weakened, exactly
as recorded LIMITATIONS.md:15). The dropped minting/spending subjects and
the else-assert are honestly recorded (banner `.cabol:70-89, 200-203`,
LIMITATIONS.md:9, 18) per CBL-29/LD-C3 and the ask's multi-boundary rule.
No silent simplification found; purpose not swapped.

**Class 2 — Surface legality (blocking): PASS.** Locked tagged LINKAGE
field-for-field per LOCK:10-31 (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.`,
`02 TX-INFO USAGE DATA TAG 0.` with the 16 TxInfo slots in order — outputs
3rd — as FILLER `USAGE DATA.` + `*>` tails, `02 REDEEMER USAGE DATA.`,
plus `02 REWARDING-INFO USAGE DATA TAG 2` = Withdrawing CONSTR 2, the
CU-060:229 precedent). EVALUATE MATCHING + WHEN CONSTR 2 (binds) + WHEN
OTHER per CBL-14/15 and FC05; arms now carry statement bodies per CU-124.
Bounded `PERFORM VARYING … UNTIL … IS GREATER THAN <field>` (CBL-16,
CU-060:247-249); FUNCTION SERIALISE-DATA / INDEX-BYTES / HEAD-LIST /
TAIL-LIST and the 128 nil-sentinel (CU-060:250-315); `IS GREATER THAN OR
EQUAL TO` attested by prior-wave accepted CU-011/CU-089/CU-110/CU-114/
CU-159; `PIC X(4) VALUE "uADA"` attested by CU-062:209, CU-116:145,
CU-128:213, CU-165:189, CU-169:236; `PIC X(1) VALUE x""` (CU-008);
`PIC X(28) VALUE SPACES` placeholder (CBL-30(3); CU-084:50, CU-086:126);
all eleven CALL spellings registered in the probe table
(src/cps/transform.ml:3611-3644, grep this session). No SCRIPT-PURPOSE on
the tagged linkage (CBL-04); four divisions, named paragraph, USING
SCRIPT-CONTEXT, distinct REJECT literals, ACCEPT last (CBL-01/06/07); no
CBL-25 construct, no cross-language leakage.

**Class 3 — Idiomaticity (quality): PASS.** Numbered steps in source order
with per-step banner citations (CBL-23), WS- carriers (CBL-21), PIC
conventions (CBL-22), CU-124-shaped decode-then-steps procedure. The deeper
nesting (payout walk inside the fee-gate IF inside the matched arm) is the
honest consequence of the F-2 correction and is attested composition. One
prose nit recorded in §4-O1, no rewrite demanded.

**Class 4 — Honesty (blocking): PASS.** Every companion claim I could test
verified true (see §3). The F-1 recording is substantively accurate: the
fail-closed direction is unconditional (trunc ≥ floor always — the spelling
never undershoots), the +1 magnitude is correct, and "exact for all
non-negative fractions" is correct (num ≥ 0 ∧ den ≥ 0 ⇒ adjusted numerator
≥ 0 ⇒ trunc = floor). No overstated fidelity remains — the round-1
"exact" overstatement was deleted as prescribed. No fake verification data:
VERIFICATION.md's gate record matches my own reproduction in state, exit
and rejection reason (line shift only, §3 check 4).

**Class 5 — License/provenance (blocking): PASS.** Header A1 complete and
correct (`.cabol:1-12`): unit id, row CC-0115, repo, pin
`b961f5e9b2516d8aff3956af0bdb610c6e33a5a8`, path, source sha256 (matches my
shasum of the local source), `license: unknown` verbatim per the W7
user-ruling promotion (disclosure judged: LIMITATIONS.md:25 discloses the
empty corpus license record and never upgrades it), purpose, base commit
(matching the ask), date 2026-09-30, lane `w7-cu-0115-cabol` (recorded in
`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, 1 occurrence, grep
read-only; W7 sibling convention CU-062/CU-083 identical; row present in
`waves/W7-makeup-selection.md:49`), reviewer token queued-plus-prose —
correct for an unaccepted artifact at this round per the ask.

**Class 6 — Parse evidence (blocking): PASS.** VERIFICATION.md records the
mechanical gate (command, exit 1, mechanical state
parse-rejected-route-prelock, diagnostic). Reproduced this session with the
ask's exact command — see §3 check 4. The rejected form is LOCK:10-verbatim
and the rejection reason matches the style guide's baseline (LOCK 10:36,
"Unknown keyword '0'") — evidence, not a defect.

## 3. Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `514d10681dc3c0632d53f5aed3c8c6913ca8bc6fee021089fcb6335df59f144d`
   (matches the ask); on the corpus source → `2045e5ea34cd48842308f7c4b1b4cd5a729a32d88f5ef0035a9ad2189ed8791a`
   (matches the ask).
2. Read the corpus source in full: `uada.py` (216 lines), `util.py`
   (180), `ext_fraction.py` (7). Verified get_script_hash 21-33,
   check_withdrawal_invoked 70-80, compute_fee 83-96,
   check_pays_fee_to_treasury 99-116 (amount leg is `>=` at 115),
   validator 119-215 (dispatch 138-145 / 147-162 / 163-213 / else
   214-215; the rewarding branch checks purpose+redeemer only — no datum
   check exists to render), UAdaStakingPosition CONSTR 1 (util.py:42),
   check_mint_exactly_n_with_name (util.py:137-145: quantity 144,
   cardinality 145), token_present_in_output (util.py:158-167).
3. Read the pinned corpus opshin copy (read-only,
   `repositories/OpShin/opshin/870817746fec`): `Nothing CONSTR_ID = 6`
   (prelude, CONSTR_ID line 10); `resolve_datum_unsafe` hash-resolving via
   `tx_info.datums`; `Fraction CONSTR_ID = 1 (numerator, denominator)` and
   `ceil_fraction` = `(a.numerator + a.denominator - sign(a.denominator)) //
   a.denominator` (std/fractions.py); api_v3 wire: PubKey/ScriptCredential
   CONSTR 0/1 field 0 = credential_hash, StakingHash CONSTR 0 /
   StakingPtr CONSTR 1, Withdrawing CONSTR 2 [staking_credential], TxInfo
   CONSTR 0 with 16 fields (outputs 3rd), ScriptContext CONSTR 0
   [TxInfo, Redeemer, ScriptInfo].
4. **Parse gate (the ask's exact command):**
   `_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.cabol`
   → **exit 1**; first diagnostic line: `error: [CABOL-SYNTAX-ERROR]
   /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.cabol:343:36`
   with `Error: Unknown keyword '0'` on
   `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` — byte-identical to the
   ask's expected diagnostic (343:36) and to VERIFICATION.md's record
   except the line number (332 → 343), which is the anticipated
   comment-growth shift; the rejected form is LOCK:10-verbatim with the
   same rejection reason as the style-guide baseline.
5. Git (read-only): artifact history `0851e64b7` (authored) → `0a6db8879`
   (revise r1 applied); `git show 2436e9356` confirms DEF-A-01 ("PDiv ->
   QuotientInteger (was DivideInteger)", 2026-09-27); ancestry runs:
   `git merge-base --is-ancestor 2436e9356 2c2700dcc…` → DEF-A-01 NOT in
   base; `git merge-base --is-ancestor 2c2700dcc… HEAD` → base IS ancestor
   of HEAD; `src/uplc/codegen_textual.ml:119` at HEAD shows
   `| PDiv -> QuotientInteger`.
6. Revision-diff audit: `git diff 0851e64b7 HEAD -- <artifact>` (255 ±
   lines); whitespace-stripped non-comment statement multisets of old vs
   new → **IDENTICAL** (`diff` empty) — the code change is purely the F-2
   restructure; all other deltas are banner/LIMITATIONS comments.
7. Style authorities re-read: `sections/cabol.md` in full (CBL-01..CBL-30);
   `test/family/locked_fc01/family_vesting_claim.cabol` in full;
   FC05 `ref.cabol:60-95` (EVALUATE MATCHING); CU-124 `.cabol:217-229`
   (arm-body precedent); CU-060 `.cabol:229, 247-315` (REWARDING-INFO TAG
   2; counted walk with SERIALISE-DATA/INDEX-BYTES/HEAD-LIST/TAIL-LIST and
   the 128 sentinel).
8. Attestation greps (read-only): `IS GREATER THAN OR EQUAL TO` → CU-011,
   CU-089, CU-110, CU-114, CU-159 (prior-wave accepted); `PIC X(n) VALUE
   "<string>"` → CU-062:209, CU-116:145, CU-128:213, CU-165:189, CU-169:236;
   `VALUE SPACES` → CU-084:50, CU-086:126.
9. Probe legality: all eleven CALL names the artifact uses are registered
   (`src/cps/transform.ml:3611-3644` — value-of-mint-asset 3611,
   sum-input-value-at-script 3617, count-tx-outputs-at-address-with-
   lovelace-at-least 3619, sum-output-value-at-script 3625,
   read-reference-input-datum-field-int/-data 3629/3631, data-constr-tag
   3640, data-constr-field-int 3641, data-constr-field-bytes 3642,
   data-constr-field-data 3643, data-equals 3644); `value_of_asset_lookup`
   at `src/cps/transform_v3_helpers.ml:582-610` (the LIMITATIONS.md:25
   lane-uncertainties citation names it plus the "lovelace path in
   transform.ml:3240-3271" — that region is `sum_output_value_at_script`'s
   implementation, i.e. the census probe's lovelace lookup; accurate);
   TxOut = Constr 0 [address, value, datum, referenceScript] with
   address=0/datum=2 at `src/common/plutus_v3.ml:142-149` — the artifact's
   field reads (`.cabol:548-551`) are exact.
10. Provenance: lane id `w7-cu-0115-cabol` present in
    `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (1 hit, grep
    read-only); W7 selection row at `waves/W7-makeup-selection.md:49`;
    header fields cross-checked against SOURCE.md and the ask.

## 4. Non-blocking observations (recorded; no verdict impact)

- **O1 (persists from round-1 O-3, prose only):** the flag-list phrase
  "nested IF inside the counted payout walk with REJECT inside both"
  (`.cabol:236-238`; LIMITATIONS.md:22 similarly) slightly over-describes
  the code — no REJECT sits inside the PERFORM walk body itself
  (`.cabol:519-536`); the REJECTs are inside the outer fee-gate IF at
  `.cabol:514-516, 537-540, 555-578`. CU-060's own walk does carry an
  in-walk REJECT (CU-060:261-264), so the composition class is attested
  regardless; no policy claim is affected.
- **O2 (persists from round-1 O-1, consistency commentary):** the banner
  leaves the staking-wrapper/inner-credential wire tags unpinned citing the
  no-in-repo-pin no-fabrication rule (`.cabol:91-104`) while pinning
  Fraction CONSTR 1 and Nothing CONSTR 6 from the pinned corpus opshin
  copy, where `StakingHash CONSTR_ID = 0` is equally available
  (api_v3.py). The choice is disclosed and behaviorally equivalent (same
  reject verdict on a StakingPtr payload, via evaluation error vs assert).
- **O3:** VERIFICATION.md's recorded diagnostic line (332:36) is stale
  against the current bytes (343:36) — the exact effect the ask anticipates
  for comment-bearing revisions; state, exit and reason are identical. The
  controller's integration gate re-records the current diagnostic.

## 5. What I did NOT check

- No compilation, route acceptance, or UPLC evaluation was run (forbidden:
  no dune/make). The parse command in §3.4 is the only tool execution.
- The CBOR nil-sentinel derivation (empty list ⇒ serialised byte 0 == 128)
  was not re-derived; it is CU-060's attested idiom, accepted at w5-r1,
  and I relied on that attestation.
- opshin's runtime cast behavior on a wrongly-tagged UAdaFeeParams datum
  was not traced through the opshin compiler; the artifact reads fields
  0-5 of whatever constr sits at the probe's input — an error-vs-error
  corner I judge immaterial (field positions match the source's accesses
  exactly).
- The unit's other four languages (pascard/adabasic/karda/cardalog) are
  not under review here; the unit-level posture divergence (cabol
  rewarding, pascard spending, adabasic built-as-spending, karda no entry,
  cardalog spending) is a controller reconciliation item per the ask, not a
  per-cell defect. Their LIMITATIONS sections were read only where they
  bore on the cabol cell's claims.
- Whether the controller's integration gate will evaluate at HEAD or at
  the base pin: the recorded fee-arithmetic deviation is stated so as to
  be honest under either (floor at base ⇒ exact; truncation at HEAD ⇒ the
  recorded fail-closed overshoot) — I verified the recording against both
  readings rather than resolving the question.
- The opshin `sign` helper body was not read beyond its use in
  `ceil_fraction`; the artifact folds sign(den) into its two arithmetic
  arms, which is the same function at the only value where it matters
  (den ≠ 0), and the den = 0 corner errors on the division in both source
  and artifact.

## 6. Verdict restated

**ACCEPT** — accepted-pending-route per A6 (`a6_confirmed: true`, route
rejects on the sanctioned LOCK:10 form, reproduced and logged). All three
round-1 corrections are applied (F-2, F-3 exactly; F-1 with one
scrutinized, non-blocking wording addition); the fresh six-class pass finds
zero blocking findings; the revision introduced no code change beyond the
sanctioned restructure (verified by normalized multiset diff). This is the
final round per L-5; the controller records the verdict and sets the
coverage row.
