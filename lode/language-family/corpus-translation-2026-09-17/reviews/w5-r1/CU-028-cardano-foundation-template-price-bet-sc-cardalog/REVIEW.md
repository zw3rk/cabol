# REVIEW — CU-028-cardano-foundation-template-price-bet-sc × cardalog (W5 round 1)

- **Verdict: REVISE** (two exact corrections to the recorded gap structure and net-relation
  token; the clause set itself is faithful and sanctioned and is NOT to be changed by the
  revise lane except as explicitly directed below)
- **a6_confirmed: true** (every locked-surface form used is authority-sanctioned; the parse
  failure is reproduced and logged below)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md); date 2026-09-29; campaign base commit
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W5 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.clog`
  (sha256 `c1c337fe80d9a5cac7619d72d86b8143304f88d074df629123e7f7d20a7c1a2b` — recomputed
  this session, matches the ask)
- **Corpus source of record:** `.../repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/pricebet/fullstack/scalus/PricebetValidator.scala`
  (sha256 `30ea79f62f3baf4f9c50fecb5bafbd25c87756a5ca72b50aa630ac467546c329` — recomputed this
  session, matches the expected pin; read in full, 165 lines)
- Bias control observed: the translator self-report was neither requested nor reconstructed;
  SOURCE.md/LIMITATIONS.md claims were audited against reality and credited as proof of
  nothing.

---

## Rubric class 1 — Fidelity (blocking): PASS with one REVISE-class recording defect (F1)

Traced every policy-bearing element of the source against the artifact:

- Datum envelope: `datum.getOrFail` (source :54) → head `just(pricebet_state(...))`
  (artifact :262-270); a Nothing datum fails the head match — correctly recorded
  (artifact :25-28).
- Datum fields in source order (:30-36 owner/player/deadline/exchangeRate) →
  `pricebet_state(Owner, _Player, Deadline, _ExchangeRate)` (artifact :267-270). 4 fields,
  source order preserved. ✓
- Redeemer: Scalus enum declaration order (:40-42 Join/Win/Timeout) → Constr 0/1/2 tag facts
  `join_tag(0). win_tag(1). timeout_tag(2).` (artifact :242-244). ✓
- Join leg (:60-99): fail-closed, tag kept, no selecting clause. Every sub-check is
  individually recorded with line cites that I verified against the source read: player
  isEmpty sentinel :62, continuation-output census :65-70, getLovelace :73, 2× doubling
  :76-79, inline new-datum decode :82-85, player-defined :88, player signature :90,
  owner/deadline unchanged :93-94, Rational equality :95-99. All line cites accurate. ✓
- Win leg (:101-145): fail-closed, tag kept. Sub-checks recorded with accurate cites:
  isDefined :103, signature :104-105, negated deadline fence :108, reference-input index
  :110, credential match :111-115 (pubkey arm at :112 correctly noted as outright failure),
  beacon quantityOf :117-126 with the "ORACLE" constant :159, oracle inline datum :128-131,
  oracle-timestamp fence :134-138, cross-multiplied rate compare :140-145. ✓ except the
  fence's unspellability claim — see F1.
- Timeout leg (:147-152): fully translated, and the source arm indeed carries exactly these
  two checks (I read :147-152 — no output/routing checks exist there; the artifact's "the
  Scalus template pays the full pot to the owner with no output/routing check to carry" is
  accurate). `tx.signatories.exists(_ === state.owner)` (:149) → `tx_signer(TxInfo, Owner)`
  (artifact :273, CLG-06). `validRange.isEntirelyAfter(state.deadline)` (:152) →
  `tx_validity_strict_after(Deadline)` (artifact :274). I verified the helper reduction
  against the vendored Scalus source the lane cites:
  `repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala:253-259`
  — `isEntirelyAfter`: inclusive arm `time < fromTime`, exclusive arm `time <= fromTime`,
  `case _ => false`; v3 re-exports the v1 Interval at `v3/Contexts.scala:31` and
  `TxInfo.validRange: Interval` at `v3/Contexts.scala:881` (both checked by me, exact lines).
  Every finite arm of the unnegated helper ⇔ effective-lower-bound > deadline, so the strict
  spelling is exact on every arm, and fails on non-finite bounds exactly where Scalus's
  `case _ => false` does. The Timeout spelling is faithful. ✓ This is a model application of
  the CLG-16 by-helper methodology extended to the Scalus helper with source-level grounding.
- Parameter `PricebetConfig(oracleScriptHash)` (:14-17): not relocated, no constant
  fabricated, both consumption sites (:114, :124) sit in the fail-closed Win leg — recorded
  with the CU-088 gapped-parameter precedent (which I verified exists:
  `CU-088-linked-list.clog:98-106` records exactly the no-relocation/no-fabrication
  treatment). Defensible, disclosed adjudication of the CLG-19.3 default. ✓
- Purpose: spending-only, exact — the pinned file's only entry is
  `DataParameterizedValidator.spend` (:47-53). ✓ Header records it (:22-24).
- OracleState support code: `OracleValidator.scala:21-25` verified — `case class
  OracleState(timestamp: PosixTime, exchangeRate: Rational)`, exactly as the header cites
  (:128-130); correctly treated as support code outside the pinned unit path. ✓
- **F1 (REVISE)** — the one fidelity-recording defect: the Win fence's recorded
  unspellability is false. See findings.

No silent simplification found: every dropped item appears in both the artifact header and
the cardalog LIMITATIONS section, with one inaccuracy (F1) and one mis-tokened summary (F2).

## Rubric class 2 — Surface legality (blocking): PASS

Every form in the artifact body (artifact :214-275) checked against the authorities:

- Skeleton :214-220 identical in shape and order to the locked fixture
  `test/family/locked_fc01/family_vesting_claim.clog:1-7` (`module/2`, `use_module`
  cardano_plutus_v3, `use_module` per-contract datum module, `plutus(v3)`,
  `export_validator/1`, `traversal_bound(tx_signer/2, signatories_of(1))`). ✓
- `:- predicate/1`, `:- argument/4`, `:- determinism/2` directives (:229-240): LD-D3
  authority-sanctioned supplemental forms per CLG-12 (the style guide's own example shape);
  modes/determinism match the FC05/FC06 declarations for the same predicates. ✓
- Tag facts + `selected_timeout(Action) :- tx_redeemer_constr(Action), timeout_tag(Action).`
  (:242-250): the FC05/FC06 dispatch idiom (FC05 dispatch.clog:17-21, FC06
  dispatch.clog:18-22). `tx_redeemer_constr/1` pre-lock attested (FC05:21, FC06:21). ✓
- Head :262-270: the fixture's nested `script_context/1 → spending_script/2 → just/1 →
  datum/4` pattern (fixture:10-17). Named ignores `_Redeemer`, `_TxOutRef`, `_Player`,
  `_ExchangeRate` each used once (CLG-05, no `_Foo` reuse). ✓
- Body relations: `tx_signer/2` (locked, fixture:18); `tx_validity_strict_after/1`
  (pre-lock attested FC06 dispatch.clog:24; CLG-07 names it a sanctioned distinct view). ✓
- No invented syntax: no `->`, `;`, `!`, `not/1`, `\+`, aggregates, accessors, Mercury
  declarations, or foreign-family spellings anywhere in the file (scanned :1-275; the only
  `/` characters are inside `name/arity` predicate indicators, a locked form). Comments are
  `%`-only (CLG-01). ✓
- No v3-pragma-plus-FC04-mint-forms composition issue (not a minting unit; no FC04 forms
  used). N/A. ✓
- A6 basis: the route's rejection point is artifact :214:59 — the `[` of the module export
  list, i.e. the locked fixture's own surface; the locked fixture rejects identically at
  1:33 (run logged below). The rejection is therefore the locked surface, not
  artifact-specific invented syntax. All locked-surface forms used are sanctioned →
  **a6_confirmed true**.

## Rubric class 3 — Idiomaticity (quality): two minor findings (F3, F4)

- **F3** CLG-12 note placement: the LD-D3 directive usage is noted in the artifact header
  (:185-187) but CLG-12 requires the note "in LIMITATIONS.md when used"; the cardalog
  section's pending-route bullet (LIMITATIONS.md:71) lists `datum module product,
  tx_redeemer_constr/1, tx_validity_strict_after/1` and omits the directive forms.
- **F4** Attestation-sweep imprecision (artifact :118-120): "only tx_signer/2,
  tx_validity_start/2, tx_validity_strict_after/1 and tx_redeemer_constr/1 are attested on
  it [the locked surface]" lumps locked and pre-lock attestation and omits the
  pre-lock-attested `tx_validity_lower/1` (FC05 claim.clog:4,15; dispatch.clog:10,22; FC06
  refund.clog:12). The operative conclusion — no reference-input relation exists — I
  independently confirmed (grep over all canonical + locked `.clog`: zero hits for
  "reference").
- Otherwise strongly idiomatic: naming conventions match the accepted corpus (module name
  `cu028_cardano_foundation_template_price_bet_sc` vs `cu008_…`, `cu017_…`, `cu027_…`,
  `cu040_…`; lane id `w5-cu-028-cardalog` vs the accepted `w2-cu-008-cardalog`), the
  fail-closed tag-kept posture matches CU-017/CU-008/CU-027/CU-040 precedent shapes I
  inspected, and the CLG-16 vendored-helper verification is exemplary.

## Rubric class 4 — Honesty (blocking): REVISE (not REJECT)

Audited every testable claim in the cardalog sections of the companions:

- Provenance claims in SOURCE.md and the artifact header: all verified (hashes above; repo,
  pin cbc86fc5d5a25daece94666a9e6f1c48368c1c72, path, MIT license, base commit, date
  2026-09-29, purpose spending). ✓
- VERIFICATION.md cardalog block: reproduced exactly (command, exit 1, state
  parse-rejected-route-prelock, diagnostic `…clog:214:59-214:59: invalid character '['`).
  ✓ The controller-ran-the-gate division of labor is disclosed in both VERIFICATION.md and
  LIMITATIONS.md:71 — no misattribution.
- LIMITATIONS cardalog section: lines 65, 66, 68, 69, 70, 71 accurate against my checks.
  Line 67 carries F1 (false unspellability, misleading grep basis `=<`); line 73 carries F2
  (net-relation token contradicting the same section's own last sentence).
- These are inaccurate recordings (overstated inexpressibility; mis-tokened summary), not
  fabricated data, overstated fidelity, or hidden limitations — every acceptance-relevant
  fact (Timeout exact; Join/Win reject-all; the payload-carrying-Constr-2 weaker corner) is
  present and accurate somewhere in the same documents. REVISE, not REJECT.

## Rubric class 5 — License/provenance (blocking): PASS

Header (:1-12) and SOURCE.md both carry unit id, corpus row CC-0028, repo, pin, path, source
sha256, MIT license, base commit, date, lane. Reviewer field reads `queued` (:12) — correct
for a round-1 artifact never through an earlier review round. ✓

## Rubric class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the mechanical gate and I reproduced it (below): exit 1,
`CLOG-LC2-E-PARSE` at 214:59, matching the ask's expected first diagnostic line and the
recorded mechanical state `parse-rejected-route-prelock`. The locked fixture rejects at its
own module directive the same way, confirming rejection-by-locked-surface. ✓

---

## Findings (exact corrections for the revise lane)

### F1 [REVISE, fidelity-recording + honesty] — Win's negated deadline fence is spellable; "no faithful spelling exists" is false

Evidence:
- Artifact :105-116 claims the inclusive-before spelling is "unattested on this surface —
  this lane's repo-wide grep of the cardalog artifacts finds no `=<` occurrence … so no
  faithful spelling exists (negation is excluded outright, CLG-15)". LIMITATIONS.md:67
  repeats it ("no `=<` spelling attested (repo grep…)").
- The lane's own reduction is correct (F <= deadline on finite lower bounds) and I verified
  it against the vendored helper (Contexts.scala:253-259): negated inclusive arm ⇔
  `deadline >= fromTime`; negated exclusive arm ⇔ `deadline > fromTime` ⇔
  `deadline >= fromTime + 1` = the effective closed lower bound that `tx_validity_start/2`
  yields (CLG-16: "open bounds normalize to t + 1 ms").
- The spelling `tx_validity_start(TxInfo, From), Deadline >= From` uses only attested
  forms: `>=` over `tx_validity_start/2` is the LOCKED FIXTURE's own form
  (test/family/locked_fc01/family_vesting_claim.clog:19-20 `From >= Deadline`), and the
  operand-swap technique is attested in CU-210 .clog:301 (`CancelWindowStart > From`) — a
  citation the artifact itself makes two lines later. Direct `<=` is likewise attested in
  code in accepted artifacts: CU-032 .clog:80 (`Required <= Count.`), CU-040 .clog:146
  (`1 <= OwnerOutputCount`), CU-018 .clog:180, CU-214 .clog:230, and canonical FC03
  port.clog:13 (`2 <= Count`, quoted in the style guide's own CLG-11).
- My greps: `grep -rn "=<" --include="*.clog" .` → sole hit is CU-028's own header comment;
  `grep -rln "<=" --include="*.clog"` → 26+ prior corpus artifacts + FC03 + a shared
  example. The lane grepped the ISO token `=<`; the corpus spells less-or-equal `<=`.
- Boundary tick: source accepts F = deadline (verified: inclusive arm `deadline < F` is
  false at equality, negated true); `Deadline >= From` accepts it too — exact. The only
  divergence is the non-finite-lower-bound corner (source vacuously accepts, the spelled
  view fails) — a disclosed strengthening of exactly the kind the cabol and adabasic
  siblings of this same unit disclose for the same fence (LIMITATIONS.md:12, :37).

Correction (documentation-only; do NOT add a selecting Win clause): in the artifact header
(:105-116) and LIMITATIONS.md:67, replace the unspellability claim with the attested
spelling `tx_validity_start(TxInfo, From), Deadline >= From` (finite arms exact including
the boundary tick; non-finite corner a disclosed strengthening), correct the grep record
(`<=`/`>=` attested; `=<` is not the corpus token), and re-ground Win's fail-closed posture
solely on the remaining gaps (Some/None joiner guard, oracle selection/credential/beacon/
datum/timestamp/rate) — the expressible residue even WITH the fence (signature + fence)
still authorizes an unverified drain, so the CLG-17(b) posture stands unchanged.

### F2 [REVISE, CLG-17 net-relation token] — "strictly stronger overall"/"proper subset" contradicts the artifact's own disclosed weaker corner

Evidence:
- Artifact :173-178: "overall the artifact's acceptance set is a proper subset of the
  source's (strictly stronger …)" immediately followed by the caveat "a payload-carrying
  Constr 2 the source's decoder rejects would still select the timeout clause here".
  LIMITATIONS.md:73 claims "Net relation claimed: strictly stronger overall" and then
  discloses the same weaker corner in its final sentence.
- A payload-carrying Constr 2 redeemer passes `tx_redeemer_constr` + `timeout_tag(2)` and,
  with owner signature and strict-after validity, is accepted by the artifact while the
  source's `Action` decoder rejects it — so the acceptance set is not a subset.
- Precedents token the identical shape correctly: accepted CU-008 .clog:92-93 and same-wave
  twin CU-027 .clog:111-117 both state "neither weaker nor stronger" with both directions
  spelled out; CLG-17's amendment history (pilot-t17 F-2/C3) exists precisely to force this
  token correction.

Correction: re-token the net relation in artifact :167-178 and LIMITATIONS.md:73 as
"neither weaker nor stronger" — strictly stronger on Join and Win (reject-all) and on the
ordinary Timeout class, strictly wider on payload-carrying Constr 2 redeemers — keeping the
existing accurate directional sentences.

### F3 [minor, idiomaticity, CLG-12] — LD-D3 usage note missing from LIMITATIONS.md

Evidence: artifact :185-187 notes the directive forms; LIMITATIONS.md:71 (cardalog A6
bullet) omits them. CLG-12: "note that in LIMITATIONS.md when used". Correction: add the
LD-D3 directive forms to that bullet.

### F4 [minor, idiomaticity] — attestation-sweep sentence lumps strata and omits tx_validity_lower/1

Evidence: artifact :118-120 vs FC05 claim.clog:4,15 / dispatch.clog:10,22 and FC06
refund.clog:12 (`tx_validity_lower` pre-lock attested); CLG-07 distinguishes locked
(`tx_validity_start/2` only) from pre-lock views. Correction: restrict the "attested on the
locked surface" list to tx_signer/2 + tx_validity_start/2 and name the others pre-lock
attested, or add tx_validity_lower/1 to the pre-lock list.

---

## Checks run (commands and outputs)

1. `shasum -a 256 <artifact> <corpus scala source>` →
   `c1c337fe80d9a5cac7619d72d86b8143304f88d074df629123e7f7d20a7c1a2b` and
   `30ea79f62f3baf4f9c50fecb5bafbd25c87756a5ca72b50aa630ac467546c329` (both match the ask).
2. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.clog`
   → exit 1, `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.clog:214:59-214:59: invalid character '['`
   (reproduces VERIFICATION.md's cardalog block and the ask's expected first diagnostic
   line).
3. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `…family_vesting_claim.clog:1:33-1:33: invalid character '['` (route baseline:
   the artifact's rejection point is the locked fixture's own module surface).
4. `grep -rn "=<" --include="*.clog" .` → only CU-028's own header comment.
   `grep -rln "<=" --include="*.clog" .` → 26+ corpus artifacts incl. CU-032/CU-040/CU-018/
   CU-214/CU-026/CU-012…, plus FC03 canonical. Code-line samples verified:
   CU-032:80 `Required <= Count.`; CU-040:146 `1 <= OwnerOutputCount`; CU-214:230
   `OutputCount <= 1`; CU-018:180 `1 <= SellerOutputCount`.
5. `sed -n '299,303p' CU-210…clog` → :301 `CancelWindowStart > From,` (operand-swap
   attestation, as the artifact cites). `sed -n '112,116p' CU-204…clog` → :114
   `From < Deadline,` (as cited).
6. Vendored Scalus: `find` located
   `repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala`;
   `grep -n "def isEntirelyAfter"` → line 253 (citation span 253-259 exact); arms read at
   :254-258 (inclusive `time < fromTime`, exclusive `time <= fromTime`, `case _ => false`);
   `sed` windows confirmed v3/Contexts.scala:31 (`export …v1.Interval`) and :881
   (`validRange: Interval = Interval.always,`).
7. `sed -n '1,40p' OracleValidator.scala` → `case class OracleState(timestamp: PosixTime,
   exchangeRate: Rational)` at :21-25 (as the artifact cites).
8. Precedent shape checks: CU-017 .clog:52-57,59,72 (deposit_tag kept, no selecting
   clause); CU-008 .clog:39-92,131-151 (payload record, timeout_tag kept, "neither weaker
   nor stronger"); CU-027 .clog:38-111,152-174 (twin, same fail-closed shape, "neither
   weaker nor stronger overall… strictly wider there"); CU-088 .clog:98-106 (gapped
   parameter, nothing relocated, no constant fabricated); CU-041 .clog:93 (`From >
   LockUntil.`); CU-006 .clog:67 ("no attested some/1 or none/0 head spelling" — citation
   accurate).
9. `grep -rn "reference" examples/family/contracts/*/cardalog/*.clog
   test/family/locked_fc01/family_vesting_claim.clog` → no hits (no attested
   reference-input relation).
10. Full reads: source Scala (165 lines), artifact .clog (275 lines), SOURCE.md,
    VERIFICATION.md, LIMITATIONS.md, sections/cardalog.md, locked fixture, FC05/FC06
    dispatch examples.

## What I did NOT check

- Did not run `dune build`/`make` (forbidden by the ask). The
  `_build/install/default/bin/cardalog` binary existed (symlink dated Sep 29 04:26) and its
  output matches VERIFICATION.md exactly; no staleness finding arises.
- Did not audit the cabol/pascard/adabasic/karda sections of LIMITATIONS.md beyond reading
  them for cross-language context — those cells have their own reviewers; my honesty
  findings concern the cardalog section and the shared provenance/verification blocks only.
- Did not verify the controller's "70/70 provenance_ok" census claim (SOURCE.md:14-15)
  beyond this unit's own hashes.
- Did not verify the vendored scalus3 checkout's content against upstream Scalus 0.18.2
  (build.sbt pin) — I treated the corpus's hash-named pin directory `ea3f939bdc3b` as
  read-only ground truth and verified only that the cited file/lines exist and say what the
  artifact claims.
- Did not execute or semantically evaluate the artifact (no product route exists at the
  base commit; A6 accepted-pending-route posture applies).
- Accepted the Rational-unspellability claim (LIMITATIONS.md:69) on authority analysis
  (CLG-07/CLG-15: no arithmetic or rational decode attested on the surface), not by
  exhaustive proof.
- Did not check the twin reconciliation items the header defers to the controller
  (CU-027 datum-shape mismatch note, artifact :193-198) — controller-owned per the header's
  own process note.
