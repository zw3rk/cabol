# W7 round-1 senior review — CU-129-muesliswap-myield-contracts x adabasic

- **Verdict: ACCEPT** (accepted-pending-route: a6_confirmed = true and the pre-lock route rejects)
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md);
  date of review 2026-09-30 (wave-pinned; session clock 2026-10-02).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Review round: W7 r1 (T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-129-muesliswap-myield-contracts/CU-129-muesliswap-myield-contracts.abas`
  (97 lines; sha256 `db396a60b36e61d766803975a5b5b4d6bee88e2b22bd887a220e4a9445cc0d55`, verified).
- **Corpus source of record:** `MuesliSwapTeam/muesliswap-myield-contracts` @ `ece98ab609a9…`,
  `src/MuesliSwapMYield/Minting.hs` (105 lines; sha256 `0a376b47…3cf616`, verified — matches pin).
- **Bias control:** translator self-report neither requested nor reconstructed; SOURCE.md and
  LIMITATIONS.md treated as controller-assembled claims and audited, not credited as proof.

## Verdict header line

`CU-129-muesliswap-myield-contracts adabasic w7-r1: ACCEPT (accepted-pending-route; a6_confirmed=true)`

## The artifact in one paragraph

A fail-closed spending stand-in for an inexpressible minting policy: a 12-key lowercase provenance
header (lines 1–12), a 68-line apostrophe banner recording the full MYIELD policy and its
expressibility analysis (lines 14–81), then `CONTRACT FamilyMuesliSwapMYield` / `TARGET PlutusV3` /
`VALIDATOR Mint` / `SPENDING CONTEXT Ctx` / one `REJECT "myield mint policy cannot be verified on
this surface"` / `END VALIDATOR` / `END CONTRACT` (lines 83–97). No USES, no DIM, no REQUIRE —
nothing of the source policy is expressible on the locked surface, and the artifact says so.

## Class 1 — Fidelity (blocking): PASS

Source read in full (`Minting.hs`, 105 lines). Every policy-bearing element is traceable with
accurate value and line cite:

| Source element | Source lines | Artifact record | My verification |
|---|---|---|---|
| Token name `MYIELD`, hex `4d5949454c44` | :57–59 | banner :23 | `echo 4d5949454c44 \| xxd -r -p` → `MYIELD`; README "Asset name: MYIELD (4d5949454c44)" |
| Owner PKH `a3f48e…274` | :79 | banner :24–25 | 56 hex chars = 28 bytes; byte-identical to source :79 and README item 1 |
| Deadline `POSIXTime 1661612400000` | :80 | banner :26 | `python3` conversion → `2022-08-27T15:00:00+00:00`; README "August 27, 2022, 15:00:00 GMT" |
| Gate: mint map for own symbol must be exactly `{(MYIELD, n)}` | :97–102 | banner :31–35 | matches source `Map.lookup ownSymbol (getValue mintValue) == Just (Map.fromList [(mpTokenName, n)])` incl. the absent-key error case |
| Burn leg (n < 0 → owner signed) | :86 | banner :36 | matches `\| nOfMYield < 0 = if signedByOwner then () else error ()` |
| Mint leg (n >= 0 → owner signed AND after deadline) | :87–90 | banner :37–43 | `otherwise` = n >= 0 — artifact's "mint (n >= 0)" is exact; conjuncts exact |
| `after` semantics (range ends strictly before deadline; mint window closed since 2022-08-27T15:00:00Z; burn open) | :88 | banner :38–43 | vendored corpus `IntersectMBO/plutus/c3077e3665ff/plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs:429–431`: doc "Check if a value is later than the end of an 'Interval'"; `after h (Interval _ t) = upperBound h > t` — the banner quotes this equation and these lines accurately; README items 1–2 corroborate the direction verbatim |
| Redeemer unused, no datum, params lifted at compile time | :72–74, :84–85, :49–55 | banner :22–29, :77–81 | matches source (second pattern arg is `_`; `MintingParams` lifted via `applyCode/liftCode`) |

No silent simplification: the surface can express none of the legs' operands (mint value, own
policy id, per-token-name quantity, map-shape equality, interval upper bound, PKH constant —
ABA-08/ABA-16/ABA-20), so there was no expressible subset to translate and the fail-closed posture
(ABA-22 rung b) with full recording is the correct treatment. Purpose gap (minting → SPENDING
stand-in) is honestly recorded in banner :45–49 and LIMITATIONS adabasic bullet 1 — judged as a
recording, and the recording is complete and accurate.

## Class 2 — Surface legality (blocking): PASS

Full read of the artifact. Forms used, each with sanction:

- `CONTRACT …` / `TARGET PlutusV3` / `VALIDATOR …` / `SPENDING CONTEXT Ctx` / `END VALIDATOR` /
  `END CONTRACT` — locked fixture verbatim (`test/family/locked_fc01/family_vesting_claim.abas:1–15`;
  ABA-01/03/04; Phase 8 action ledger actions[12]: "The locked AdaBasic fixture is the normative
  spelling… TARGET PlutusV3 Select the versioned V3 ABI").
- Apostrophe comments only (LD-A3; ABA-02/18). No `*>`, no `{…}`/`(*…*)`, no `%`, no `//`.
- `REJECT "…"` with quoted message (ABA-06; LD-A4 supplemental `REJECT "refund is unavailable"`
  [action ledger actions[13]]; `FC05-vault-claim-cancel/adabasic/port.abas:25`).
- No USES / no DIM — the source defines no datum schema (params are compile-time-lifted), so there
  is nothing for ABA-07 to decode; identical posture in accepted precedent CU-108 (`.abas:46–49`).
- No `MINTING CONTEXT` written by analogy (ABA-20 row 1 required action obeyed), no `CONST`, no
  builtins, no `WITH`, no `MATCH/WHEN`, no loops, no cross-language leakage of any kind.

The parse rejection is at `TARGET` (line 84) — the sanctioned locked spelling `PlutusV3` is
exactly what the pre-lock route rejects ("requires a dotted", i.e. the old `Cardano.PlutusV3`
register that ABA-03 lists as DON'T). Rejection stems from a sanctioned form: evidence, not a
defect (rubric §5 / A6-a).

## Class 3 — Idiomaticity (quality): PASS — no non-idiomatic legal constructs found

- Naming/layout per ABA-17/18: `FamilyMuesliSwapMYield` (Family+Unit+Phrase, upstream
  capitalization preserved), `Mint` (PascalCase action), `Ctx`; uppercase keywords; 4-space body
  indent; one statement per line. Hygiene checked by script: 0 tabs, 0 CR, longest line 81 chars
  (line 6 — the `source-sha256` comment; a 64-hex digest cannot be shorter).
- Layout (keys 1–12 → banner 14–81 → `CONTRACT` at 83) matches the accepted campaign convention,
  not just the CU-108 in-body-banner variant: surveyed 44 `accepted-pending-route` adabasic
  artifacts with pre-CONTRACT banners (e.g. CU-027 keys end 12 / CONTRACT 85; CU-143 12/116;
  CU-169 12/99). No deviation without justification.
- Lowercase provenance keys (`unit-id`, `corpus-row`, …) are the accepted convention — identical
  in CU-005, CU-041 (r1 ACCEPT), CU-108 (r1 ACCEPT), CU-128.
- `REJECT` message idiom matches CU-108's accepted "nft mint policy cannot be verified on this
  surface" one-for-one ("myield mint policy cannot be verified on this surface").
- Lane id `w7-cu-0129-adabasic` matches the unit's coverage.jsonl row (ABA-24(2)'s controlling
  clause is "matching coverage.jsonl"; the pilot-era `wave-`/`pilot-` prefixes are what retired).
- ABA-22's net-relation sentence is present in both artifact banner (:70–75) and LIMITATIONS
  (bullet 6) with the correct relation (accepts nothing; strictly stronger than the source).

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md (adabasic section) audited:

- Provenance: source sha256 re-verified independently (`0a376b47…3cf616`, match); repo, commit,
  path, base pin match the ask and the corpus checkout.
- License: "empty corpus record — user promotion 2026-09-30" verified against the corpus
  catalogue: the CC-0129 row (`catalogue/raw-sheets/contract_catalogue.csv`; JSON mirror in
  `catalogue/tables`) carries **no license field at all**. `license: unknown` is recorded
  verbatim, never upgraded, and correctly not inferred from the GPL-3.0 sibling pool repo
  (CU-128 is a different repository).
- The adabasic LIMITATIONS' derivation caveat is accurate and honest: the repo's own pin is
  plutus-apps `5ffdb6362b9b…` (read from its `cabal.project`), while the corpus-vendored
  IntersectMBO/plutus-apps checkout is `dbafa0ffdc1b` and contains no Ledger `Interval.hs` (find
  returned nothing) — so "the source actually imports Ledger.after … whose Interval.hs is absent
  from the corpus checkout … a corroborated inference, not a direct read" is exactly true, and
  the inference is separately corroborated (vendored PlutusLedgerApi equation + README plain
  English + my own reproduction of both).
- Date claim (2026-09-30 pinned, session 2026-10-02) disclosed in LIMITATIONS; consistent with
  the ask.
- "This lane is first on the unit: no sibling-language CU-129 artifacts exist" — temporally
  corroborated: the karda and cardalog LIMITATIONS sections both describe the `.abas` as a
  parallel lane's output that existed by their authoring time. Not an overstatement.
- Net-relation claim ("accepts nothing … strictly stronger") is true by construction (REJECT-all
  accepts the empty set; the source accepts a nonempty set — e.g. owner burns).
- Parse gate: LIMITATIONS says the lane ran nothing; VERIFICATION.md attributes the run to the
  controller via `_build/install/default/bin/adabasic` — consistent with coverage.jsonl
  (`gate_verdict: OK`, `parse_exit: 1`, state `authored-pending-review`). No fabricated data.
- Reviewer field `queued (a senior review is pending; you never self-accept)` — correct for a
  first-round artifact (per the ask); no self-acceptance.

## Class 5 — License/provenance (blocking): PASS

Header (lines 1–12) and SOURCE.md carry all required fields: row id (CC-0129), repo, pin
(`ece98ab…`), path (`src/MuesliSwapMYield/Minting.hs`), source sha256 (verified), license
(`unknown`, verbatim, matches the empty catalogue record and the user's settled W7 framing),
base commit (`2c2700dcc…`), date (2026-09-30), lane (`w7-cu-0129-adabasic`, matches
coverage.jsonl). Reviewer field `queued` — correct: this is the artifact's first review round.
The W7 user-ruling promotion is disclosed in SOURCE.md ("empty corpus record — user promotion
2026-09-30") and in the LIMITATIONS uncertainties; judged as disclosure, it is accurate and
complete.

## Class 6 — Parse evidence (blocking): PASS (one cosmetic note)

- VERIFICATION.md (adabasic section) records: command `dune exec adabasic -- parse <artifact>`
  (executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
  `parse-rejected-route-prelock`, diagnostic at `…abas:84:1: [ABAS-E2101]`.
- **Reproduced by me** from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-129-muesliswap-myield-contracts/CU-129-muesliswap-myield-contracts.abas`
  → exit 1, first diagnostic:
  `…CU-129-muesliswap-myield-contracts.abas:84:1: [ABAS-E2101] TARGET requires a dotted target name`.
- Cosmetic note (non-blocking): the logged diagnostic truncates the message after "dotted",
  dropping "target name". Code, file, line, column, exit and state all match exactly; nothing is
  hidden or fabricated. Same truncation appears in coverage.jsonl.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is authority-sanctioned
(locked fixture; Phase 8 LD-A3/LD-A4 via `phase8-action-ledger.json` actions[12]/[13]; style guide
ABA-01…ABA-06, ABA-17/18) — enumerated in Class 2. (b) The parse failure is reproduced (my run
above) and logged (VERIFICATION.md + coverage.jsonl). The rejection stems from the sanctioned
`TARGET PlutusV3` spelling, so the artifact qualifies for accepted-pending-route; per the rubric
it must not be weakened to satisfy the pre-lock route.

## Findings (all non-blocking; none requires a revise round)

1. **[Class 6, cosmetic]** VERIFICATION.md's adabasic diagnostic is truncated after "dotted";
   full message ends "…requires a dotted target name". Evidence: my reproduction (command and
   output above) vs `VERIFICATION.md:33`. No data hidden; exit/code/position identical.
2. **[Class 4, note]** The banner's "(CU-128 posture)" citation (:57) points at a same-wave
   sibling still `queued (W7 r1)` (coverage.jsonl), i.e. not an accepted precedent. The decision
   it supports (setting datum relocation aside) is independently grounded in ABA-24(3) ("where
   datum relocation would change the policy, record the gap") and ABA-16, and the artifact
   discloses the full reasoning (:56–60), so nothing rests on the citation.
3. **[Unit-level reconciliation item for the controller, not a per-cell defect]** The unit's five
   languages tell different posture stories: adabasic fail-closed/strictly-stronger (this
   artifact), cabol fail-closed with corner deltas, karda comment-only (no entry), pascard and
   cardalog documented fail-open/strictly-weaker. Per the W7 review framing this is a
   controller reconciliation item (ABA-23 cross-language consistency), not a defect of this cell.
   The karda section additionally flags a CU-128 fence-direction reconciliation, likewise outside
   this cell.
4. **[For the record, supports the artifact]** The corpus catalogue's row-level label for CC-0129
   says "Script purpose: Spending", but the pinned file is a minting policy; the artifact's
   `purpose: minting` correctly follows the pinned file of record (the ask's source of record),
   and the catalogue's coarse row label is not a subject-selection ambiguity for this cell.

## Checks run (all executed this session)

1. `shasum -a 256` artifact → `db396a60…cc0d55` (matches ask and coverage.jsonl).
2. `shasum -a 256` corpus `Minting.hs` → `0a376b47…3cf616` (matches pin).
3. Full read of `Minting.hs` (105 lines) — all line cites in the artifact audited.
4. Full read of the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
5. Parse gate reproduction (see Class 6) — exact command, exit 1, diagnostic captured.
6. `python3` epoch conversion of 1661612400 → 2022-08-27T15:00:00+00:00.
7. Hex decode of `4d5949454c44` → `MYIELD`; PKH length 56 hex chars (28 bytes).
8. Corpus repo README read — items 1–2 and asset-name line quoted by the banner verified verbatim.
9. Vendored Plutus `after` check: `Interval.hs:429–431` doc + equation grep; plutus-apps vendoring
   check (checkout `dbafa0ffdc1b`, no Ledger Interval.hs; repo pin `5ffdb6362b9b` from cabal.project).
10. `coverage.jsonl` CU-129 rows read (all five languages): lane ids, shas, exits, states.
11. CU-108 artifact + coverage state (accepted-pending-route, ACCEPT W3 r1) — precedent verified.
12. CU-128 sibling artifact head read (W7, queued) — posture citation checked.
13. Banner-placement survey: 44 accepted-pending-route adabasic artifacts with pre-CONTRACT banners
    (script over coverage.jsonl + artifact files).
14. Phase 8 action-ledger JSON spot check (actions[1]/[9]/[12]/[13] — LD-A3/LD-A4/FAM-2).
15. `ls examples/family/contracts/` — FC00–FC07 all present.
16. Artifact hygiene script: 0 tabs, 0 CR, max line 81 chars.
17. Corpus catalogue CC-0129 row read (raw-sheets CSV + tables JSON) — no license field.
18. CU-005/CU-041 header key spelling check — lowercase convention confirmed.

## What I did NOT check

- Did not run `dune build` or `make` (prohibited); the `adabasic` binary used was the pre-existing
  `_build/install/default/bin/adabasic` (symlink to `src/adabasic/adabasic_main.exe`, built
  Sep 29) — no staleness or missing-binary event occurred during my run.
- Did not execute any corpus code (read-only law).
- Did not review the unit's other four language artifacts as cells (their own reviews own them);
  their LIMITATIONS text was used only to corroborate this lane's temporal claim and to note the
  posture-divergence reconciliation item.
- Did not re-derive the Plutus `after` bound-closure corner cases at bounds landing exactly on the
  deadline (irrelevant to a fail-closed artifact that accepts nothing; direction pinned by the
  vendored equation, the README, and my reproduction of both).
- Did not verify the user's 2026-09-30 license ruling record itself — the ask states the user
  settled it; I judged the disclosure only (and verified the corpus record is in fact empty).
- Did not check `units.jsonl`, `campaign.lock.json`, `review-log.jsonl`, or STATUS.md (not needed;
  campaign ledgers untouched for writes, per law).
