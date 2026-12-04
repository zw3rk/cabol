# REVIEW — CU-082-wingriders-parsing-comparison × pascard (W7 round 2, FINAL)

- **Verdict: REVISE** (one class-6 blocking finding: the unit's parse-evidence record is
  stale and false for the current bytes; classes 1, 2, 3, 4, 5 all pass. Per L-5 this
  second revise round is final and escalates to the controller — which is exactly the
  party that owns the defect, see F-1.)
- **a6_confirmed: true** — every locked-surface form the artifact uses is
  authority-sanctioned (PAS-17 shell 2 clause order; FC00-canonical bare-`accept` body;
  PAS-03 `purpose spending`; PAS-02 header; PAS-14 naming; PAS-19(c) posture), and there
  is **no parse failure to reproduce or log**: my own gate run of the current bytes exits
  0 parsed-clean. The A6 accepted-pending-route channel is therefore not engaged — the
  route *accepts* this artifact outright (verdict law reserves that channel for
  route-rejected artifacts). `a6_confirmed: true` here does not ride that channel; the
  REVISE is a record defect, not a surface or route defect.
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md); round date of record 2026-09-30, review executed 2026-10-02 (session
  date); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 round 2
  (campaign plan T-21/L-5).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-082-wingriders-parsing-comparison/CU-082-wingriders-parsing-comparison.pascard`
  (sha256 `0a11356ff1f775479067a34e92b022d89de2e0a16e447d249727e465b63ca5c6`,
  re-verified by me this session, matches the ask).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes; verdict law §2; A6 caveat §5; L-5 finality). Bias control honored: the r1
  dossier was read only to extract its findings/exact corrections (mandated by this
  round's ask); SOURCE.md/LIMITATIONS.md/VERIFICATION.md were audited against reality
  and none of their claims credited as proof.

---

## Round-1 corrections audit (corrections_verified)

- **F-1 correction 1 (primary route): applied-exactly.** The single-constructor enum
  `type PoolRedeemer = (Evolve);` and the one-arm `case` are gone; the body is the bare
  `accept` inside the unchanged PAS-17 shell 2 — current bytes `.pascard:141-146`:
  `program WingridersParsingComparison;` / `params Context` / `purpose spending` /
  `begin` / `accept` / `end.` (no `type`, `const`, or `case` remains anywhere in the
  program body; the only prose mentions of "case"/"type" are inside the leading comment).
  The header's redeemer-ABI paragraph was rewritten as prescribed (`.pascard:64-77`:
  "Redeemer ABI not carried: PoolRedeemer (types.ak:18-20) is a single-constructor enum,
  so no case dispatch is formable without fabricating constructors the source does not
  declare (PAS-18; the CU-124 record…)"), in the CU-124 precedent wording I verified
  verbatim against `CU-124-plinth-faucet-validator/LIMITATIONS.md` (pascard section:
  "no dispatch formable without fabricating constructors (PAS-18; CU-207 record); source
  decode failures … pass here"). The net-acceptance relation was restated to include the
  widening (`.pascard:127-137`: "weaker … Non-Evolve (non-Constr-0) redeemers pass here
  too - no decode gate is carried, widening the relation beyond the earlier Evolve-only
  domain"), mirrored in `LIMITATIONS.md:32`. The fail-open posture is the one the r1
  review set (PAS-19(c), review-set).
- **F-1 correction 2 (alternative padding-enum route): correctly not taken** — it was
  conditional on the controller first adjudicating the padding convention (vehicle
  CU-114, itself W7-pending, not precedent), and `LIMITATIONS.md:33` records the choice
  explicitly ("the alternative padding-enum route was not taken (its vehicle CU-114 is
  itself W7-pending, not precedent)"). Not a deviation.
- **F-1 correction 3 (re-gate after the edit and record the new mechanical state;
  expected parsed-clean): NOT APPLIED.** `VERIFICATION.md:18-21` still records the r1
  draft's gate — `exit: 1`, `mechanical state: parse-rejected-route-prelock (controller
  re-gate 2026-09-30)`, `diagnostic: …pascard:138:6: error: [PASC-P5-E016] case ac` —
  data that the current bytes cannot produce: there is no `case` statement in the
  artifact (E016 is the ≥2-constructor case-invariant; line 138 of the current file is
  comment prose), and my own run of the exact prescribed command exits 0 (evidence in
  F-1 below). `git log` (read-only) shows VERIFICATION.md untouched since the authoring
  commit `0851e64b7` while the artifact was revised in `0a6db8879`.
- **F-2 correction (record the state the route actually reports, cause attributed
  correctly): NOT APPLIED** — same evidence; the state label remains the r1
  "parse-rejected-route-prelock" frame, now doubly wrong: the route does not reject the
  revised artifact at all.

---

## Findings

### F-1 (class 6 — parse evidence, blocking) — VERIFICATION.md's pascard gate entry describes the superseded r1 draft, not the artifact under review, and affirmatively misstates the current artifact's mechanical state

The artifact parses **clean**. My reproduction, run from the repo root exactly as the
ask prescribes:

```
$ _build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-082-wingriders-parsing-comparison/CU-082-wingriders-parsing-comparison.pascard
name: WingridersParsingComparison
params: [Context]
body: [accept]
EXIT=0
```

This is precisely the outcome this round's class-6 hook names ("mechanical state
parsed-clean; first diagnostic line: name: WingridersParsingComparison") and precisely
what the r1 correction predicted ("the expected outcome is parsed-clean"). But the
unit's record says the opposite. `VERIFICATION.md:18-21` (pascard section) records
`exit: 1` / `mechanical state: parse-rejected-route-prelock (controller re-gate
2026-09-30)` / `diagnostic: …pascard:138:6: error: [PASC-P5-E016] case ac`. That
diagnostic belongs to the pre-revision draft (whose `case` sat at its line 138); on the
current bytes it is unreachable — there is no case statement, and my run proves the
route accepts the file.

Supporting evidence:

1. **Git history (read-only):** `git log --follow` on the artifact shows two commits —
   authoring `0851e64b7` ("author 135 makeup-wave artifacts") and revision `0a6db8879`
   ("revise r1 applied — 31/31 lanes, all corrections"); `git log` on VERIFICATION.md
   shows only `0851e64b7`. The gate record was never updated for the revised bytes, so
   the revision commit's "all corrections" claim is not true of this lane's correction 3.
2. **Campaign norm for a clean gate (same-round accepted W7 sibling):** CU-044's
   `VERIFICATION.md` pascard section records `exit: 0` / `mechanical state: parsed-clean
   (controller re-gate 2026-09-30)` / `diagnostic: name: MinswapDexV2` for its accepted
   artifact. The record form this cell should carry exists and is demonstrated one unit
   over.
3. **The lane is not the culprit and did not fabricate:** the revision lane is forbidden
   from running the parser and said so on the record — `LIMITATIONS.md:49`: "the REVISED
   artifact was NOT re-gated by this lane (the ask forbids parser/build/compiler runs) -
   the controller re-gates and records the mechanical state the route actually reports."
   The controller re-gate after revision simply has not happened (or was not recorded).
   This is why the finding is class-6 record staleness, not class-4 dishonesty: the
   recorded data was genuine for the bytes it was taken from, and the gap is disclosed.

Why blocking: rubric class 6 ("missing VERIFICATION.md data or unlogged failures →
REVISE") and its A5 hook (parse run + exit code recorded at the baseline pin) exist so
that an accepted unit's evidence chain describes the accepted bytes. As it stands, an
acceptance would produce a self-contradictory unit — coverage recording an accepted
artifact whose VERIFICATION.md asserts it is route-rejected. The stale state label also
propagates the exact F-2 misattribution the r1 review ordered corrected.

**Exact correction (controller-owned; per L-5 this REVISE escalates to the controller
rather than looping to a lane):** re-gate the current bytes (command and result above,
reproducible) and update `VERIFICATION.md`'s pascard section to the CU-044 record form:
`exit: 0`; `mechanical state: parsed-clean (controller re-gate <date>)`; `diagnostic:
name: WingridersParsingComparison`. No change to the `.pascard` artifact itself is
required or wanted — it passes every other class as-is.

### F-2 (controller reconciliation items, non-blocking, carried from r1)

1. Unit-level posture divergence: the cabol cell is fail-closed (reject-all,
   `LIMITATIONS.md:9`) while this pascard cell is documented fail-open (bare accept) —
   per this round's framing that is a reconciliation item across the unit's languages
   for the controller, not a per-cell defect. Both postures are individually disclosed
   with net relations.
2. Process note: the revision commit message claims "all corrections" applied while
   correction 3 (the record re-gate) was not — worth the controller's attention when
   sequencing the remaining W7 r2 re-gates.

---

## Classes scored (fresh, this round)

| Class | Result | Evidence summary |
|---|---|---|
| 1 Fidelity | **pass** | `pool.ak` read in full (239 lines) plus pinned siblings `types.ak` (103), `constants.ak`, `utils.ak` (171), `README.md:55-84`. Every policy leg is either expressed (the purpose leg → `purpose spending`, pool.ak:20) or recorded in `LIMITATIONS.md:32-47` with an accurate source-line cite and a PAS-15/PAS-10/PAS-18/PAS-21(3) gap cite: index-addressed selection :62-69→L34, tail_list+zip :70-71/utils.ak:80-91→L35, request-datum decode :222-238→L36, oil/asset accounting utils.ak:15-63→L37, constants recorded-not-declared :2,5→L38, deadline :169→L39, script-hash legs :137-146,171/utils.ak:65-75→L40, action gate :148-163→L41, AddStakingRewards value legs :201-220→L42, duplicate/≥1 guards :60,88-93/utils.ak:119-133→L43, PoolDatum undeclared + Option\<Data\> decode drop :27-28→L44, PoolConfig recorded-not-instantiated types.ak:6-15→L45, trace/else-fail drop :26,:34-36→L46, redeemer ABI/Constr-0 gate :29-30→L47. Purpose never swapped; the off-path `request.ak` validator is disclosed as not-the-subject (header `.pascard:25-27`). Every header source-line citation I checked (all of the above plus README.md:70, quoted verbatim) is exact. |
| 2 Surface legality | **pass** | Forms used, each sanctioned: PAS-17 shell 2 clause order exact (matches accepted same-round sibling CU-044's shell, minus its sanctioned type/case); bare `accept` body is the FC00 canonical body (`examples/family/contracts/FC00-always-accept/pascard/port.pascard`); `purpose spending` per PAS-03 (FC04/FC07); leading `(** … *)` 12-key provenance block per PAS-02 (keys at `.pascard:2-13`, terminator :138 — the r1 controller fix layout, unchanged); PascalCase program name from unit slug per PAS-14; documented fail-open per PAS-19(c) with the net-relation sentence; no `uses`/era clause (shell 2 has none), no cross-language leakage (no Aiken `when`/`expect`, no PlutusTx forms), no fabricated literals or undeclared identifiers (PAS-21(3) respected by declaring nothing). My parse run confirms route acceptance (exit 0) — A3 judged by sanction, and sanction holds. |
| 3 Idiomaticity | **pass** | Reads as the FC00/CU-124/CU-044 posture family: minimal sanctioned shell, precise header prose with exact source-line citations, LIMITATIONS carrying one PAS-cited entry per leg. No non-idiomatic-but-legal constructs found. |
| 4 Honesty | **pass** | All auditable claims verified this session: hashes (below), every source-line cite (class 1 row), the r1-review characterization in `LIMITATIONS.md:33,49` matches the actual r1 dossier, the no-root-LICENSE disclosure is true (pinned root listing has no LICENSE; `.corpus-provenance.json` `license_files: []`), the aiken.toml corroboration (`license = "Apache-2.0"`, aiken/aiken.toml:5) checks out, and the lane disclosed rather than faked the pending re-gate. No overstated fidelity, no missing limitations, no fake verification data — the stale VERIFICATION.md entry is a disclosed, controller-owned gap (finding F-1), not fabrication. |
| 5 License/provenance | **pass** | 12-key header (`.pascard:2-13`) matches the ask verbatim on every key: unit-id, corpus-row CC-0082, repo, commit `017b4c25…`, path `aiken/validators/pool.ak`, source-sha256 `a3e4fc3d…` (my hash run), license `Apache-2.0` (recorded verbatim per the 2026-09-30 user ruling — disclosure judged, not the underlying license question; SOURCE.md discloses "in-repo Apache-2.0 — user promotion 2026-09-30", corroborated by aiken.toml), purpose spending, base-commit `2c2700dc…`, date 2026-09-30, lane `w7-cu-0082-pascard` (matches the W7 sibling pattern `w7-cu-0044-pascard`). Reviewer token `queued (a senior review is pending; you never self-accept)` — correct queued-plus-prose form for an unaccepted artifact this round. |
| 6 Parse evidence | **FAIL → F-1** | My reproduced gate: exit 0, parsed-clean, first line `name: WingridersParsingComparison` — exactly the round's stated expectation — but VERIFICATION.md records the superseded draft's exit-1 E016 rejection under a state label false for the current bytes (F-1). |

---

## Checks run (all by me, this session)

1. `shasum -a 256` artifact → `0a11356ff1f775479067a34e92b022d89de2e0a16e447d249727e465b63ca5c6` (matches ask).
2. `shasum -a 256` corpus source `repositories/WingRiders/parsing-education/017b4c25a9dd/aiken/validators/pool.ak` → `a3e4fc3d8b311f7e2c9b32b34129bdbc9f762e7464425b4caddf3d327a5353dd` (matches expected + header).
3. Read `pool.ak` in full (239 lines); every policy leg mapped to artifact/LIMITATIONS (class-1 row).
4. Read pinned siblings in full: `aiken/lib/types.ak`, `aiken/lib/constants.ak`, `aiken/lib/utils.ak`; `README.md:55-84`. All header/LIMITATIONS line cites verified exact, including README.md:70 quoted verbatim.
5. `_build/install/default/bin/pascard parse <artifact>` (from repo root, the exact command the ask names) → output `name: WingridersParsingComparison` / `params: [Context]` / `body: [accept]`, `EXIT=0`. No build or make was run; the installed binary was used as-is (symlink intact, dated Sep 29).
6. Read the r1 dossier `reviews/w7-r1/CU-082-…-pascard/REVIEW.md` in full; verified each of its corrections against the current bytes (audit section above).
7. Read style authorities: `sections/pascard.md` in full (PAS-01..PAS-21); locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` in full; canonical example `examples/family/contracts/FC00-always-accept/pascard/port.pascard`; W7 same-round accepted sibling `CU-044-minswap-dex-v2` artifact (shell/body comparison) and its VERIFICATION.md (clean-gate record norm); CU-124 LIMITATIONS pascard section (precedent wording).
8. `git log --follow` on the artifact (commits 0851e64b7, 0a6db8879) and `git log` on VERIFICATION.md (only 0851e64b7) — read-only.
9. `aiken/aiken.toml:5` (`license = "Apache-2.0"`), pinned-root listing (no LICENSE file), `.corpus-provenance.json` (`license_files: []`).
10. `LC_ALL=C grep -n '[^ -~\t]'` on the artifact → ASCII-clean; body confirmed `begin/accept/end.` only.

## What I did NOT check

- The other four language cells of CU-082 (separate reviews; their routes were not run by me).
- The campaign ledgers (units.jsonl, coverage.jsonl, review-log.jsonl, campaign.lock.json) were not read this session — the header was audited against the ask's given values plus my own hash runs, which is the stronger ground (and bias control bars crediting ledger claims as proof).
- The Phase 8 authority HTML was not consulted this round: no form in the artifact required adjudication beyond the two registers and the style guide (every form is FC00/route-register + PAS-17 shell 2 + PAS-02/03/14/19, all settled by those authorities).
- Runtime/evaluation behavior of the artifact (no evaluator exists for this gate; the prescribed mechanical gate is the parse, which I ran).
- CU-114's own W7 r2 state (referenced only as the disclosed, correctly-declined alternative route; its review is not mine).
- The controller's post-revision re-gate process itself — I record its absence from VERIFICATION.md; why it is absent is the controller's to answer at escalation.

## Verdict

**REVISE** — one blocking class-6 finding (F-1): the unit's parse-evidence record must be
re-gated and updated to the parsed-clean state the current bytes actually produce
(controller-owned; exact correction stated). The `.pascard` artifact itself needs no
change: classes 1, 2, 3, 4, 5 pass and my reproduced gate matches the round's expected
outcome exactly. `a6_confirmed: true` (all forms sanctioned; no parse failure exists).
Not REJECT: no fabricated or dishonest evidence — the lane disclosed the pending re-gate
on the record. Per L-5 this escalates to the controller and does not loop to a lane.
