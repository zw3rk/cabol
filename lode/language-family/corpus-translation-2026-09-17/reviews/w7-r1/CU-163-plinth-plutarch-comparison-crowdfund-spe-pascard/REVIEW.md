# Senior review — W7 round 1 — CU-163-plinth-plutarch-comparison-crowdfund-spe × pascard

- **Verdict: REVISE** (one blocking finding, class 1; exact corrections below)
- **a6_confirmed: true** (every form authority-sanctioned; parse reproduced and
  logged — this artifact parses clean on the route, as the style guide expects
  for its shell)
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  fourth substitution (CLAUDE.md); date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review round 1 (campaign plan
  T-21). Reviewer is not the author lane.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-163-plinth-plutarch-comparison-crowdfund-spe/CU-163-plinth-plutarch-comparison-crowdfund-spe.pascard`
(sha256 `a69a91ea800c05a77c1c4d6943f09492af41da70e241cc702c3a99125f8c2874`, verified on disk this session).

---

## Findings

### F-1 (BLOCKING, class 1 fidelity / class 4 honesty face) — the fence's open-lower-bound corner is unrecorded, and the header overclaims fence exactness

The source's Withdraw/Reclaim fence is `pnot (pmustStartBeforeTimeout validRange deadline)`
(Crowdfund.hs:257-258, :285-286), where the helper
`pmustStartBeforeTimeout` (Crowdfund.hs:118-124) matches the validity lower
bound's `PLowerBound ext _` and reads **only** the Finite limit `t`, ignoring
the closure boolean — a raw-bound, closure-blind reading. Acceptance is
`t >= deadline` on every finite bound, open or closed.

The artifact spells `require Context.Validity.StartsAtOrAfter(Datum.deadline);`
(.pascard:114, :118) — the correct PAS-16 inclusive spelling, and I confirm it
is exact for closed finite lower bounds. But the surface's
`StartsAtOrAfter` is lowered with kernel interval effective-endpoint semantics:
an **open** lower bound `t` is normalized to `t+1`
(`src/backend/residual_sc_fragment.ml:4595-4598` "a strict (open) lower bound
t means the interval starts at t+1, so the deadline comparison uses t+1",
implemented at :4615-4621), and `StartsAtOrAfter` is the `~strict:false` form
`deadline <= eff` (:4608-4613). Therefore at an open lower bound with limit
exactly `deadline-1`: eff = deadline, the artifact **accepts** Withdraw/Reclaim,
while the source's raw `deadline-1 < deadline` helper under `pnot` **rejects**.
One-tick fail-open on the open-bound class. (The non-finite corner the lane did
record is real and correctly directed — machine-confirmed at
`residual_sc_fragment.ml:4590-4593`: NegInf/PosInf lower bounds reject, source
passes.)

Why this is a finding and not granularity noise:

- The accepted pascard precedent records this exact corner for this exact
  surface form: CU-112 pascard LIMITATIONS.md:52-53 — "for an *open* ledger
  lower bound at t the source's compare_lower_bound closedness tie-break
  rejects when deadline = t+1, so a 1 ms boundary slack is possible depending
  on how the route lowers StartsAtOrAfter — not machine-checked at this pin
  (senior review pilot-r1 F3)". I have now machine-checked it; the slack is
  real and in the fail-open direction for this source.
- This unit's own sibling lanes recorded the identical corner for their
  artifacts: cabol LIMITATIONS.md:11 ("at open lower bound t=deadline-1 the
  artifact accepts where the source rejects (fail-open by 1ms)"), karda
  LIMITATIONS.md:61 ("normalizes open t to t+1, admitting an open-bound
  Withdraw at deadline-1 that the source rejects"). The pascard section alone
  omits it.
- The header compounds the omission with two overclaims: "One corner recorded"
  (.pascard:57) — there are two; and "The guards that remain are fail-closed:
  a spend missing the recipient signature (Withdraw) or starting before the
  deadline (Withdraw/Reclaim) aborts" (.pascard:90-92) — false for an open
  lower bound at deadline-1, which starts before the deadline and is accepted.

The net-relation sentence ("strictly weaker", .pascard:85-90, LIMITATIONS
pascard bullet 12) does correctly subsume the corner's direction, and the
lane's fence analysis is otherwise genuinely careful (the non-finite corner is
recorded with the right direction, and the CU-011 `StartsAfter` vs
`StartsAtOrAfter` contrast is the correct PAS-16 application — different
helper, different fence). This is an incomplete corner disclosure, not
fabricated evidence → REVISE, not REJECT.

**Exact corrections for the revise lane** (documentation-only; the artifact's
spelling is the sanctioned one and must not change):

1. Add to LIMITATIONS.md pascard section, next to the non-finite bullet:
   "Open validity lower bound: the source helper reads the raw Finite limit t
   closure-blind (Crowdfund.hs:118-124), so Withdraw/Reclaim accept iff
   t >= deadline; this surface's StartsAtOrAfter uses the effective endpoint
   (open t → t+1, kernel interval semantics), so at an open lower bound with
   limit exactly deadline-1 the artifact accepts where the source rejects —
   fail-open by one tick on the open-bound class (the CU-112 pascard
   corner). Exact for closed finite lower bounds."
2. Header fence paragraph (.pascard:49-60): replace "One corner recorded" with
   "Two corners recorded" and add the open-bound sentence above; and amend the
   closing claim (.pascard:90-92) to "…or starting before the deadline on a
   closed lower bound (Withdraw/Reclaim) aborts" (or equivalent corner-accurate
   wording).

### F-2 (non-blocking, wording) — "drops fail-closed" phrase reads ambiguously

LIMITATIONS pascard bullet 4 and header .pascard:75-76 say Reclaim's
signer-must-be-a-donor gate "drops fail-closed". The source gate
(`plookup … PNothing -> pconstant False`, Crowdfund.hs:282-283) is fail-closed
in the source; **dropping** it makes the artifact's Reclaim fail-open past the
fence. The surrounding net-relation sentences state the direction correctly
(.pascard:87-90, LIMITATIONS bullet 12: "past the fence any Reclaim-labeled
spend passes"), so nothing operative is misstated, but the phrase can be
misread. Optional correction in the same revise pass: "the source's fail-closed
signer-must-be-a-donor gate … drops (fail-open past the fence)".

### Reconciliation item (per review instructions, not a per-cell defect)

Unit-level posture divergence: the pascard cell is fail-open on Donate (matches
its accepted same-subject precedent CU-011 pascard, W2 r1 ACCEPT, and CU-005
pilot ACCEPT), while the adabasic cell is whole-policy fail-closed (ABA-22
rung b). Per the W7 review instruction this is a controller reconciliation
item across the unit's languages, not a defect in this cell; the pascard
posture itself is precedent-consistent and fully disclosed.

---

## Checks run (all executed this session)

1. `shasum -a 256` on the artifact → `a69a91ea800c05a77c1c4d6943f09492af41da70e241cc702c3a99125f8c2874` — matches the ask's expected digest.
2. `shasum -a 256` on the corpus source
   `…/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Crowdfund/Contracts/Crowdfund.hs`
   → `d0cbbcd94fc4878ec62546f0ffbb41363779bf6c8c18ad2f5939cc867067394f` — matches the corpus row of record. Read the file in full (373 lines).
3. Parse gate, exactly as the ask names it:
   `_build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-163-plinth-plutarch-comparison-crowdfund-spe/CU-163-plinth-plutarch-comparison-crowdfund-spe.pascard`
   from `/Users/angerman/Projects/zw3rk/cabol` → output begins
   `name: PlinthPlutarchComparisonCrowdfund` / `params: [Context]` /
   `body: [case]`, **exit 0** — reproduces VERIFICATION.md's pascard record
   (exit 0, parsed-clean, first diagnostic `name: PlinthPlutarchComparisonCrowdfund`).
4. Read and verified the sibling types file
   `src/Crowdfund/Types/CrowdfundState.hs` (sha256
   `ff1a644744d585839b553ff381dcd71ae3777ace3ee4e5ab4291cdc9a705225b`):
   datum field order recipient/goal/deadline/wallets (PCrowdfundDatum :91-96,
   lifted twin :29-34) and `makeIsDataIndexed` Donate=0/Withdraw=1/Reclaim=2
   (:50-55) — the header's ABI claims are accurate; artifact enum order and
   datum order preserve them (PAS-18).
5. Checked every source line citation in the header against Crowdfund.hs
   (:37-52, :69-81, :118-124, :170-176, :182-242, :194-196, :214-223,
   :224-226, :227-229, :230-233, :234-239, :248-260, :257-260, :266-316,
   :281-283, :285-288, :335-339, :361-372, :368-371) — all accurate.
6. Machine-verified the surface's validity-fence semantics by reading the
   lowering: `src/backend/residual_sc_fragment.ml:4526-4654`
   (`validity_starts_core`: effective-endpoint open→+1 at :4595-4598/:4615-4621;
   non-finite reject at :4590-4593; `StartsAtOrAfter` = `~strict:false`
   `PLte deadline eff` at :4608-4613, :5014-5027) and the route path
   `src/pascard/script_record.ml:194-206` (datum-bound validity →
   `F.validity_starts_at_or_after_bound`). Basis of F-1.
7. Style-authority cross-check: read the locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard`, FC05 vault, FC01
   claim, and the style guide `sections/pascard.md` (PAS-01..PAS-21). Every
   artifact form enumerated against a sanction (see class-2 note below).
8. Precedent verification (all cited precedents exist and are accepted):
   CU-005 pascard (bare-accept case branch, pilot round-2 ACCEPT per
   coverage.jsonl), CU-011 pascard (same-subject crowdfund: Donate bare
   accept / Withdraw fence+signature / Reclaim fence-only, shell 2, W2 r1
   ACCEPT; `StartsAfter` there vs `StartsAtOrAfter` here is the correct
   PAS-16 helper-decided contrast), CU-041 pascard LIMITATIONS:145
   (unread-field precedent — matches this artifact's `goal`), CU-112 pascard
   LIMITATIONS:52-53 (the StartsAtOrAfter open-bound corner precedent),
   CU-161 pascard (same-repo W7 sibling: identical header key order, lane id
   form `w7-cu-0161-pascard`, reviewer parenthetical, program name drops the
   slug's truncation artifact).
9. Ledger cross-check (read-only): `corpus-idiomatic/cardano-2026-08-29/units.jsonl`
   CU-163 row — all 12 header values match (unit id, CC-0163, repo, commit,
   path, source sha256, license BSD-3-Clause, base commit, date, wave); the
   row's `reason` records the user license-ruling promotion (2026-09-23,
   directive 'all') — the W7 disclosure situation, judged as disclosure: the
   pascard LIMITATIONS discloses its non-corroboration honestly. License
   independently corroborated: pinned
   `plinth-plutarch-paper-code.cabal:5` → `license: BSD-3-Clause`; no LICENSE
   file at the pinned root (ls).
   `coverage.jsonl` pascard row: artifact sha256, parse exit 0/parsed-clean,
   diagnostic, lane `w7-cu-0163-pascard`, and the `controller_fix` field match
   what I verified on disk and in VERIFICATION.md.
10. Controller gate-fix audit: verified the FINAL bytes independently — the
    12-key block sits at .pascard:2-13 at the file top, in the same canonical
    order as sibling W7 artifact CU-161 (.pascard:2-13), values equal to the
    units.jsonl row, prose banner follows, comment terminator `*)` at
    .pascard:96 at the prose end (PAS-02). The fix is comment-position only,
    preserves the lane's expressed records, and introduced/masked nothing I
    can find — every header claim audited above holds against the final bytes.
11. File hygiene: no foreign comment forms (`--` only inside slug strings, no
    `#`, no Javadoc), file ends `end.` + newline.

## Per-class scoring

1. **Fidelity (blocking): REVISE** — every source policy element is traced or
   recorded (integrity preamble, own-input resolution, all eight Donate legs,
   Withdraw goal leg, Reclaim donor gate + both arms, wallets field, POSIXTime,
   datum-less spend, redeemer ABI, purpose spending never swapped; net
   relation independently confirmed "strictly weaker") **except** the fence's
   open-lower-bound corner (F-1).
2. **Surface legality (blocking): PASS** — every form sanctioned: shell 2
   exactly (PAS-17(2), CU-019/029/041/112 register), record + enum decls
   (PAS-04), case dispatch with exact FC05 punctuation (PAS-06), one require
   per line + bare final accept (PAS-07), SignedBy + StartsAtOrAfter route
   forms (PAS-08/PAS-10), bare-accept branch (CU-005 accepted precedent),
   `(** *)` header (PAS-02). No invented syntax, no cross-language leakage.
   Parses clean as the style guide expects for this shell — judged by
   sanction, not route acceptance.
3. **Idiomaticity (quality): PASS** — reads like FC05 vault / CU-011; no
   non-idiomatic-but-legal constructs found.
4. **Honesty (blocking): REVISE** (F-1's honesty face only) — every testable
   claim audited held (hashes, parse record, ABI facts, all line citations,
   all precedent citations, license disclosure); no overstated net relation,
   no missing limitation other than F-1, no fake data.
5. **License/provenance (blocking): PASS** — 12-key header complete and
   correct; BSD-3-Clause corroborated by the pinned cabal and recorded as a
   user-ruling promotion in units.jsonl; reviewer field `queued` correct for
   r1; lane id matches the W7 convention.
6. **Parse evidence (blocking): PASS** — VERIFICATION.md records the gate;
   reproduced exactly (exit 0, same first diagnostic); controller fix note
   present and consistent with coverage.jsonl.

## What I did NOT check

- I did not compile, execute, or evaluate the artifact (and did not run dune/
  make): the fence-semantics claim in F-1 rests on reading the lowering source
  (`residual_sc_fragment.ml`), not on executing generated UPLC. Runtime
  confirmation of the t+1 open-bound behavior remains unexercised, exactly as
  CU-112's record flagged ("not machine-checked at this pin") — my check is a
  source-level machine-check of the lowering, one step short of execution.
- I did not review the four sibling-language artifacts of this unit (separate
  cells, separate reviews); unit-level posture reconciliation is flagged above
  for the controller.
- I did not verify the units.jsonl `5/5 provenance_ok` lane claim beyond the
  pascard cell (this review's scope) and my own independent hash verification
  of the pinned source.
- I did not re-derive the user's 2026-09-23/2026-09-30 license ruling (out of
  reviewer scope per the ask; disclosure judged, and it is present).
