# Senior review — W7 round 2 (FINAL) — CU-163-plinth-plutarch-comparison-crowdfund-spe × pascard

- **Verdict: ACCEPT**
- **a6_confirmed: true** — every form the artifact uses is authority-sanctioned
  (route register, PAS-17(2) shell 2, all forms in FC00–FC07/style-guide
  sanction), and the parse gate was reproduced by me and logged (exit 0,
  parsed-clean — the style guide's expected outcome for route-register
  artifacts; the locked-register rejection caveat does not apply)
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  fourth substitution (CLAUDE.md); date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review round 2, campaign plan
  T-21/L-5 (final round). Reviewer is not the author lane.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-163-plinth-plutarch-comparison-crowdfund-spe/CU-163-plinth-plutarch-comparison-crowdfund-spe.pascard`
(sha256 `53328444c0b6e0fb6754513ae6b02353cb0b86da7496508d44bde6920b827117`,
verified on disk this session — matches the ask and the coverage row; the
round-1 bytes were `a69a91ea…`, so the revision was applied).

---

## 1. Round-1 corrections — verification on the current bytes

Round-1 dossier: `reviews/w7-r1/CU-163-plinth-plutarch-comparison-crowdfund-spe-pascard/REVIEW.md`
(verdict REVISE, one blocking finding F-1, one optional wording finding F-2).

1. **F-1 correction 1 — LIMITATIONS.md pascard open-bound bullet: applied-exactly.**
   The required sentence appears verbatim (modulo nothing) at LIMITATIONS.md:31,
   placed immediately after the non-finite bullet (:30), i.e. "next to the
   non-finite bullet" as required: "Open validity lower bound: the source helper
   reads the raw Finite limit t closure-blind (Crowdfund.hs:118-124), so
   Withdraw/Reclaim accept iff t >= deadline; this surface's StartsAtOrAfter
   uses the effective endpoint (open t → t+1, kernel interval semantics), so at
   an open lower bound with limit exactly deadline-1 the artifact accepts where
   the source rejects — fail-open by one tick on the open-bound class (the
   CU-112 pascard corner). Exact for closed finite lower bounds."
2. **F-1 correction 2a — header corner count: applied-exactly.** `.pascard:57`
   now reads "Two corners recorded:" (was "One corner recorded").
3. **F-1 correction 2b — header open-bound sentence: applied-exactly.**
   `.pascard:60-67` carries the same required sentence verbatim, modulo
   line-wrapping only.
4. **F-1 correction 2c — closing-claim amendment: applied-exactly.** `.pascard:98-100`
   now reads "…or starting before the deadline on a closed lower bound
   (Withdraw/Reclaim) aborts" — the round-1 review's suggested wording verbatim.
5. **F-2 (optional) — fail-closed-gate wording: applied-exactly.** Header
   `.pascard:82-83` and LIMITATIONS.md:27 both now read "…is fail-closed in the
   source and drops (fail-open past the fence)".

The revision is comment/documentation-only: the program text (`.pascard:106-130`)
is unchanged in substance from the round-1 shape (shell 2, three-branch case,
two require forms), and the header still parses as one `(** … *)` block ending
at `:104`.

## 2. Findings (fresh scoring — none blocking)

**No blocking findings in any of the six rubric classes.** One non-blocking
observation and one reconciliation item, both for the controller:

### O-1 (non-blocking, wording precision) — "strictly weaker" is not the strict global set relation

Header `.pascard:93-94` and LIMITATIONS.md:35 label the net acceptance relation
"strictly weaker". That label is exact on every finite validity-lower-bound
class (I verified: on closed bounds the fence is exact, and the dropped
goal/preamble/donor/output legs only widen acceptance; on open bounds the
artifact is one-tick wider still). But on the non-finite lower-bound class the
artifact is *stricter* (StartsAtOrAfter rejects NegInf/PosInf
— `src/backend/residual_sc_fragment.ml` `ext_check_body` errors on any non-
Finite extended tag — while the source's `pnot(pmustStartBeforeTimeout)` passes,
Crowdfund.hs:122-124), so the strict global label would be "neither weaker nor
stronger" — the label this unit's own cardalog cell uses for the same
both-direction relation. I do **not** raise this as blocking because: (a) the
stricter corner is explicitly disclosed with its correct direction in the same
two records, four sentences earlier (`.pascard:57-60`, LIMITATIONS.md:30) —
nothing is hidden and no divergence direction is misstated; (b) the sentence is
byte-identical to what round 1 reviewed and explicitly confirmed ("net relation
independently confirmed 'strictly weaker'"), and the revision did not touch it;
(c) under the rubric it is not an overstated fidelity claim, not a missing
limitation, and not fake data — the class-4 REJECT standard — and class 1 blocks
only divergences *without* a limitations entry, which this is not. Recorded so
the controller can reconcile the unit's two net-relation labels.

### Reconciliation item (per review instructions, not a per-cell defect)

Unit-level posture divergence: the pascard cell is fail-open on Donate (matches
its accepted same-subject precedent CU-011 pascard, W2 r1 ACCEPT, and CU-005
pilot ACCEPT — both re-verified this session), while the adabasic cell is
whole-policy fail-closed (ABA-22 rung b). Per the W7 review instruction this is
a controller reconciliation item across the unit's languages, not a defect in
this cell.

## 3. Checks run (all executed this session)

1. `shasum -a 256` on the artifact → `53328444c0b6e0fb6754513ae6b02353cb0b86da7496508d44bde6920b827117`
   — matches the ask's expected digest and coverage.jsonl's `artifact_sha256`.
2. `shasum -a 256` on the corpus source
   `…/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Crowdfund/Contracts/Crowdfund.hs`
   → `d0cbbcd94fc4878ec62546f0ffbb41363779bf6c8c18ad2f5939cc867067394f` — matches
   the corpus row of record. Read the file in full (373 lines).
3. Parse gate, exactly as the ask names it, from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-163-plinth-plutarch-comparison-crowdfund-spe/CU-163-plinth-plutarch-comparison-crowdfund-spe.pascard`
   → output `name: PlinthPlutarchComparisonCrowdfund` / `params: [Context]` /
   `body: [case]`, **exit 0** — reproduces VERIFICATION.md's pascard record
   exactly (exit 0, parsed-clean, first diagnostic `name: PlinthPlutarchComparisonCrowdfund`).
4. `shasum -a 256` on the sibling types file `src/Crowdfund/Types/CrowdfundState.hs`
   → `ff1a644744d585839b553ff381dcd71ae3777ace3ee4e5ab4291cdc9a705225b`, then
   read it in full and verified the header's ABI claims: datum field order
   recipient/goal/deadline/wallets (PCrowdfundDatum :91-96; lifted twin :29-34),
   `makeIsDataIndexed` Donate=0/Withdraw=1/Reclaim=2 (:50-55), `Donate Integer
   PubKeyHash` payload (:45). The artifact's enum order and datum order preserve
   them (PAS-18); the deadline-as-Integer reading is corroborated by the AsData
   twin's `cfDeadlineD :: Integer` (:66).
5. Machine-verified both fence-corner claims by reading the lowering myself
   (independently of the round-1 review): `src/backend/residual_sc_fragment.ml`
   — `validity_starts_core` (:4526): effective-endpoint comment block
   "a strict (open) lower bound t means the interval starts at t+1";
   `eff_body` computes `eff = lower` when closed else `lower + 1`; the
   non-strict comparison is `PLte [deadline; eff]` (`compare_body`, strict flag
   selects PLt); `ext_check_body` errors/rejects any non-Finite extended tag;
   `validity_starts_at_or_after_bound` (:5023-5027) is `~strict:false` vs the
   strict `validity_starts_after_bound` (:5031-5034). Route path
   `src/pascard/script_record.ml:194-206` sends datum-bound validity to
   `F.validity_starts_at_or_after_bound`. Consequences, both confirmed: at an
   open lower bound t = deadline−1, eff = deadline ⇒ artifact accepts where the
   source's raw `t < deadline` under `pnot` rejects (fail-open one tick — the
   corrected records' claim); non-finite lower bounds ⇒ artifact rejects where
   the source passes (stricter — the recorded claim); closed finite bounds ⇒
   exact.
6. Checked every source-line citation in the revised header and LIMITATIONS
   pascard section against Crowdfund.hs (:37-52, :69-81, :118-124, :170-176,
   :182-242, :194-196, :214-223, :224-226, :227-229, :230-233, :234-239,
   :248-260, :257-258, :259-260, :266-316, :281-283, :285-286, :288-316,
   :335-339, :361-372, :368-369, :371) — all accurate.
7. Style-authority cross-check: read the style guide
   `sections/pascard.md` in full (PAS-01..PAS-21), the locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard`, and FC05
   `examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard`.
   Every artifact form enumerated against a sanction: shell 2 exact clause
   order (PAS-17(2), CU-019/029/041/112 register); `(** … *)` 12-key header
   (PAS-02, plan §8-A1); `purpose spending` (PAS-03); record + action-enum
   declarations with evidenced field types (PAS-04); implicit `Datum.` binding
   (PAS-05 route register); case dispatch with exact FC05 punctuation —
   non-final `end;`, final bare `end`, case bare `end`, program `end.`
   (PAS-06); one require per line + bare final accept per branch (PAS-07);
   `Context.Tx.SignedBy(Datum.recipient)` (PAS-08); `StartsAtOrAfter` route
   form (PAS-10); inclusive spelling correct per PAS-16 (source helper
   `pnot(t < deadline)` ⇒ inclusive; contrast with CU-011's vodka-strict
   `StartsAfter` is the pinned-helper rule applied, verified against CU-011's
   own header); naming per PAS-14 (program name from slug with the disclosed
   '-spe' drop, per CU-005/CU-011/CU-161 precedent).
8. Precedent verification via `coverage.jsonl` + reading the artifacts: CU-005,
   CU-041, CU-112 (pilot r2 ACCEPT), CU-011 (W2 r1 ACCEPT, same-subject
   crowdfund: Donate bare accept / Withdraw signature+fence / Reclaim
   fence-only), CU-161 (W7 r1 ACCEPT, same-repo sibling: identical 12-key
   header order and `w7-cu-0161-pascard` lane form), CU-114 (W7 r1 ACCEPT,
   cited for the structural own-spend binding reading). CU-112 LIMITATIONS
   :52-53 carries the open-bound corner precedent text exactly as cited;
   CU-041 LIMITATIONS :145 carries the unread-field precedent.
9. Ledger cross-check (read-only): `units.jsonl` CU-163 row — all 12 header
   values match (unit id, CC-0163, repo, commit, path, source sha256,
   BSD-3-Clause, base commit, date); `reason` records the 2026-09-23 user
   license-ruling promotion (directive 'all') — judged as disclosure per the W7
   instruction, and the disclosure is present in LIMITATIONS (pascard "Lane
   uncertainties"). License independently corroborated: pinned
   `plinth-plutarch-paper-code.cabal:5` → `license: BSD-3-Clause`; no LICENSE
   file at the pinned root (ls | grep -i lic, no match). `coverage.jsonl`
   pascard row: artifact sha256 = current bytes, parse exit 0/parsed-clean,
   diagnostic matches, lane `w7-cu-0163-pascard`, r1 `controller_fix` note
   present and consistent with the on-disk header layout.
10. File hygiene: no foreign comment forms (grep for `^--`, `^#`, `///`, `/**`
    → no matches); file ends `end.` + newline (od-verified).

## 4. Per-class scoring (fresh, round-1 verdict not carried)

1. **Fidelity (blocking): PASS** — every policy-bearing element of the source
   is traced in the artifact or recorded in LIMITATIONS.md with the correct
   direction: Withdraw's signature + deadline fence expressed, goal leg dropped
   with reason; Reclaim's fence expressed, donor gate and both arms dropped
   with reasons; Donate's all eight legs enumerated as below-surface with the
   bare-accept posture per PAS-19(c) and accepted precedent; the preamble
   integrity check and own-input resolution dropped; wallets field dropped
   (no surface type); redeemer ABI preserved (PAS-18); datum-less-spend
   rejection structural; purpose spending never swapped; both fence corners
   (non-finite stricter, open-bound one-tick fail-open) recorded — and both
   corner claims machine-verified by me against the kernel lowering (check 5).
2. **Surface legality (blocking): PASS** — every form sanctioned (check 7); no
   invented syntax, no cross-language leakage, no dossier-only forms. Parses
   clean on the route, which is the style guide's expected outcome for
   route-register artifacts — judged by sanction, not route acceptance.
3. **Idiomaticity (quality): PASS** — reads like FC05 vault / CU-011; no
   non-idiomatic-but-legal constructs found.
4. **Honesty (blocking): PASS** — every testable claim audited held (hashes,
   parse record, all line citations, ABI facts, all precedent citations exist
   and are accepted, license corroboration); no overstated fidelity, no missing
   limitations beyond O-1's label nuance (which is disclosed, not missing), no
   fake data.
5. **License/provenance (blocking): PASS** — 12-key header complete and
   matching units.jsonl; BSD-3-Clause corroborated by the pinned cabal and
   recorded as a user-ruling promotion in units.jsonl with the W7 disclosure
   present; reviewer field `queued`-plus-prose correct for an unaccepted
   artifact in this round; lane id matches the W7 convention (CU-161 sibling
   identical form).
6. **Parse evidence (blocking): PASS** — VERIFICATION.md records the
   mechanical gate (exit 0, parsed-clean, first diagnostic
   `name: PlinthPlutarchComparisonCrowdfund`); reproduced exactly by me
   (check 3); controller r1 gate note present and consistent.

## 5. What I did NOT check

- I did not compile, execute, or evaluate the artifact (and did not run dune/
  make): the fence-corner confirmations rest on reading the lowering source
  (`residual_sc_fragment.ml`, `script_record.ml`), not on executing generated
  UPLC — a source-level machine-check one step short of execution, same
  evidentiary rank CU-112's record flagged.
- I did not review the four sibling-language artifacts of this unit (separate
  cells, separate reviews); the unit-level posture divergence is flagged above
  for the controller.
- I did not verify the units.jsonl `5/5 provenance_ok` lane claim beyond the
  pascard cell and my own independent hash verification of the pinned source
  and sibling types file.
- I did not re-derive the user's 2026-09-23/2026-09-30 license ruling (out of
  reviewer scope per the ask; disclosure judged, and it is present).
- I could not diff against the round-1 artifact bytes (`a69a91ea…` no longer on
  disk); correction verification is against the current bytes plus the round-1
  review's exact required texts, which is sufficient because the corrections
  were specified verbatim.
