# T-31 final closure spot-audit — sample-pilot (2 cells)

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md). Reviewer is not any artifact's author lane.
- **Date:** 2026-09-30. **Campaign base commit:** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
  Working tree at final HEAD (controller bookkeeping commits past base, per task brief;
  parse reproduction deliberately at HEAD binaries).
- **Task:** T-31 Stage-4 closure spot-audit of two deterministically sampled accepted
  pilot artifacts. Fresh six-class re-scores per `REVIEW-RUBRIC.md`; prior verdicts and
  the controller-assembled unit docs were treated as context/audited claims, not credit.
- **Leg verdict: REVISE** (one finding, CU-112 × karda, with exact corrections below;
  CU-084 × pascard holds on all six classes).

## Gates reproduced (HEAD binaries, this session)

| Cell | Command | Result | Recorded state | Match |
|---|---|---|---|---|
| CU-112 karda | `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.karda` | exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` | parse-rejected-route-prelock, same first diagnostic | ✓ |
| CU-084 pascard | `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.pascard` | exit 0, `name: TransactionLevelMinting` / `params: [Context]` / `body: [accept]` | parsed-clean, same diagnostic | ✓ |

Route evidence (A6(a)): the locked fixture itself
`test/family/locked_fc01/family_vesting_claim.karda` (sha256 `ad279f33…`, verified
against `sections/karda.md:5`) fails identically at HEAD (`karda check` → exit 1, same
1:1 unexpected-character diagnostic). The CU-112 rejection is therefore pre-lock route
behavior on fixture-sanctioned forms, not an artifact defect.

## Provenance (both cells)

- CU-112 artifact sha256 `a6dd6fec2182d32c24ecde7d8f09eab94660703fbfc44405a5696dcf48392c16`
  and CU-084 artifact sha256 `ecf528ee4c2b0e90ca1caf4ce8174c5f2c0a36e19938224bc32ada266f47d2db`
  — both reproduced with `shasum -a 256`, both match the task values and the
  `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` rows.
- Sources of record re-hashed: `vesting.py` → `9bff7695d586b202fd1828810d35f957fbfc0c6b1f062bf8eb8dc5c0b33a2885`;
  `tx-level-minter.ak` → `b586a84bf08958e6316f0e8b756d07d5ee4112c33bb65c8405f5b46544d371e2`
  — both match. Catalogue rows `CC-0112`/`CC-0084` (`catalogue-map.jsonl`) confirm repo,
  commit, path, sha, license MIT for both; corpus license records exist and are MIT
  (`licenses/OpShin/opshin/870817746fec/LICENSE.txt`,
  `licenses/Anastasia-Labs/aiken-design-patterns/dab059406035/LICENSE`). No corpus code
  was executed; corpus files were only read.

---

## Cell 1 — CU-112-opshin-example-vesting × karda — verdict REVISE (one finding)

Artifact read in full (52 lines). Source read in full (39 lines,
`repositories/OpShin/opshin/870817746fec/examples/smart_contracts/vesting.py`).

**Class 5 license/provenance — PASS.** Header block `.karda:1-12` carries every A1
field (unit-id, corpus-row CC-0112, repo, commit, path, source-sha256, license MIT,
purpose spending, base-commit, date, lane, `reviewer: queued` per KRD-19(1)); every
value re-verified above. Lane id `pilot-cu-0112-karda` is the unit-based pilot form —
not the retired `pilot-cc-NNNN-karda` shape (S-9) and predates the `wave-*` convention;
observation only, not a finding.

**Class 6 parse evidence — PASS.** `VERIFICATION.md` (karda section) records command,
exit 1, state, and first diagnostic; reproduced byte-for-byte at HEAD. State
`accepted-pending-route` is correctly conferred (A6: locked-surface forms + reproduced
rejection + fixture-parallel failure, all confirmed here).

**Class 2 surface legality — PASS.** Every form is locked-register and
fixture-sanctioned: `/` comment headers (KRD-02), `imports:`PlutusV3`VestingDatumV1;`
(fixture:2 shape, KRD-03(1)), named policy lambda `vestingLogic:{[tx;datum] … };`
(KRD-03(2), lowerCamelCase KRD-11), two `require["msg";cond];` guards with distinct
messages ending `1b` (KRD-07), `(datum`beneficiary) in tx`signatories` parenthesized
left of infix (KRD-06/KRD-10, fixture:4 shape), `tx[`validity;`from]>=datum`deadline`
(KRD-06/KRD-09, fixture:5 shape), qualified datum reference
`VestingDatumV1.VestingDatum` (KRD-14), `PlutusV3.spendingValidator[…];` and
`PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (KRD-03(3)(4),
KRD-05, fixture:10-16 shapes). No pre-lock mixing (KRD-01): no `plutus: v3`, no percent
comments, no dossier algebra (KRD-13). The apostrophe inside the require message
`"beneficiary's signature missing"` is legal in a q double-quoted character vector;
unattested in locked sources — the lane flagged it, prior review adjudicated it; noted,
not a finding.

**Class 3 idiomaticity — PASS.** The file mirrors `family_vesting_claim.karda` line
for line in structure, naming, comment voice, and multi-line combinator layout; it
reads exactly like the FC01 canonical for this surface.

**Class 1 fidelity — REVISE (one finding, F1).** Both policy legs are present with the
source's assert messages verbatim (`.karda:38` vs `vesting.py:36`; `.karda:39` vs
`vesting.py:37`); boundary work (purpose assertion, own-utxo/datum resolution,
required-Just datum) is correctly the combinator's per KRD-03/KRD-04 and the authority;
the datum shape claim checks out (authority `PHASE8-DESIGN-ACTIONS.html` §Karda
`module VestingDatumV1` — `constrType[0; `beneficiary`deadline!(PlutusV3.PubKeyHash;
PlutusV3.POSIXTime)]`, single-constructor, matching `VestingParams`); the `>=`
spelling on `.karda:39` is character-identical to the KRD-16-pinned DO example for the
opshin `contains(make_from(d), r)` helper. **The finding is the equivalence claim, not
the spelling.** I derived the source's semantics from the pinned corpus itself
(`opshin/ledger/interval.py:8-18,32-44,67-83,99-104`, read-only):
`contains(make_from(d), r)` accepts iff `r`'s lower-bound **limit** `t >= d`
(the limit comparison dominates — at `t = d−1` it returns −1 and rejects regardless of
closedness; at `t = d` both closedness arms accept; a NegInf lower bound rejects). The
karda checked view (authority lines ~977-981, quoted in `sections/karda.md` KRD-09)
maps closed `t→t`, **open `t→t+1`**, and rejects infinite bounds. Therefore
`tx[`validity;`from]>=datum`deadline` and `contains(make_from(deadline), valid_range)`
diverge in exactly two corners: (a) validity range with an **open lower bound whose
limit is exactly `deadline−1`** — the view yields `F = deadline`, `F >= deadline`
accepts, while opshin rejects (`limit < deadline`) — a one-tick fail-open; (b) a
degenerate `+∞` lower bound — the view rejects on access while opshin's `contains`
returns True (`compare_extended` PosInf arm). So the artifact's mapping comment
(`.karda:27-29` "which is verdict-equivalent to that containment") and the karda
LIMITATIONS entry ("verdict-equivalent … including open/closed and infinite-bound
cases") are overstated: the relation is *not* verdict-equivalent in those corners.
This unit's own sibling records disclose exactly corner (a) — adabasic: "for an open
lower bound t, LD-A3 yields t+1ms — a 1 ms boundary slack"; cardalog: "for an open
lower bound at deadline-1 the translation also accepts where contains() rejects …
translation more permissive"; pascard: "the source's compare_lower_bound closedness
tie-break (interval.py:65-76) rejects when deadline = t+1, so a 1 ms boundary slack is
possible" — the karda record is the outlier. Not class-4 REJECT: the lane did not
silently assert — it flagged the claim as its own reading and asked senior review to
confirm (LIMITATIONS karda uncertainties §2), nothing is fabricated, and the spelled
guard is the campaign-pinned rendering (KRD-16). This is a repairable
record-accuracy defect in a policy-bearing operator's disclosed semantics.

**Class 4 honesty — PASS otherwise.** VERIFICATION data reproduced exactly; the
bytes→PubKeyHash datum typing, helper inlining, and datum-module mapping are all
disclosed; no overstatement beyond F1; `SOURCE.md` claims check out.

**Exact corrections (F1):**
1. `examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/LIMITATIONS.md`,
   karda section: replace uncertainty bullet 2's verdict-equivalence claim with the
   precise net relation, mirroring the sibling entries (cardalog's wording is the
   model): exact for closed finite lower bounds and for open bounds with limit ≥
   deadline; **accepts where the source rejects** when the validity range's lower
   bound is open at exactly `deadline−1` (one-tick fail-open; interval.py:67-83 limit
   comparison dominates the closedness tie-break); the checked view also rejects a
   degenerate `+∞` lower bound where opshin's `contains` returns True. State the net
   relation sentence per KRD-17.
2. `CU-112-opshin-example-vesting.karda` mapping comment (lines 26-29): replace
   "which is verdict-equivalent to that containment" with the same precise relation
   (one clause suffices: "exact for closed bounds; one tick permissive at an open
   lower bound of deadline−1, recorded in LIMITATIONS"). If the artifact is edited,
   re-stamp its sha256 in `coverage.jsonl` (the t22-normalization precedent covers
   this); if artifact hash stability is preferred, LIMITATIONS must explicitly
   supersede the comment. **Do not change the guard itself** — `.karda:39` is the
   KRD-16-pinned spelling for this helper.

---

## Cell 2 — CU-084-transaction-level-minting × pascard — verdict ACCEPT

Artifact read in full (54 lines). Source read in full (47 lines,
`repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/tx-level-minter.ak`).

**Class 5 license/provenance — PASS.** A1 block complete inside the `(** … *)` header
(`.pascard:35-46`); all values re-verified (hashes, catalogue row CC-0084, MIT license
record on disk). `reviewer: queued` per PAS-21(1); lane id observation as above.

**Class 6 parse evidence — PASS.** VERIFICATION records command/exit 0/state/
diagnostic; reproduced exactly at HEAD (`parsed-clean`). Coverage row matches disk.

**Class 2 surface legality — PASS.** The file is exactly PAS-17 shell 4 ("Bare
era+purpose minimal": `program` / `plutus v3` / `purpose spending` / `params Context` /
`begin accept end.`), and PAS-17 cites **this artifact** (`.pascard:48-54`) as the DO
example for that shell — clause order exact, no hybridization, no dossier-only forms.
Header comment form per PAS-02. No invented mint accessors (PAS-11), no operators
beyond the evidenced set.

**Class 1 fidelity — PASS.** The source is a parameterized Aiken library, not a
validator; every policy-bearing element — the mint-field token lookup and non-empty
check (`tx-level-minter.ak:45-47`), the positional redeemer lookup with
`expect Some` (`:33`), the ScriptPurpose construction/equality (`:31,35`), and the
higher-order `mint_validator` callback (`:29`) — is recorded in LIMITATIONS with
accurate PAS-15 item citations (I verified each cited item exists and says what is
claimed: (4),(6),(7),(8),(9),(11),(12), and PAS-11's accessor ban). The header's
refusal to reuse FC04's `MintsExactlyOne`/`AuthoritySpent` is sound and verified:
`examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard:3` is
`purpose minting` (the forms are attested only there) and `MintsExactlyOne` would
overconstrain a source that admits any non-zero mint *or* burn. Purpose `spending`
correctly follows the source's documented primary use (`:18` "primarily meant to be
used in your spending validator" — verbatim in the source); no policy id fabricated;
no signers/deadlines/datum invented. The bare-accept fail-open posture is the
PAS-19(c) sanctioned rung — PAS-19 cites this exact artifact as the DO case — and is
disclosed in both the header ("fails OPEN … a recorded deviation, not a silence") and
LIMITATIONS, with the net acceptance direction stated (strictly weaker than the
source's spend-side rejection). Redeemer unconstrained, matching a source that
defines no redeemer variants for the spend side.

**Class 3 idiomaticity — PASS.** FC00-minimal body under the FC07-shaped preamble is
precisely the sanctioned shell-4 idiom; program name `TransactionLevelMinting` is the
unit-slug PascalCase per PAS-14.

**Class 4 honesty — PASS.** Every checkable header claim traces to the source
verbatim (`:18`, `:29`, `:31`, `:33`, `:35`, `:45-47`); the "library, not a
validator" characterization is accurate; VERIFICATION data reproduced exactly. No
overstated fidelity or fabricated evidence found.

---

## Checks run (exact commands, this session)

1. `shasum -a 256` on both artifacts and both corpus sources (all four match).
2. `_build/install/default/bin/karda check <CU-112 .karda>` → exit 1, 1:1 unexpected
   character (matches record).
3. `_build/install/default/bin/pascard parse <CU-084 .pascard>` → exit 0,
   name/params/body diagnostic (matches record).
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, identical diagnostic (A6(a) route evidence); fixture sha256 matches
   `sections/karda.md:5`.
5. Read (never executed) `opshin/ledger/interval.py` from the pinned corpus;
   hand-derived `contains`/`compare_lower_bound`/`compare_extended` semantics.
6. Read `PHASE8-DESIGN-ACTIONS.html` — VestingDatumV1 `constrType` module (~944-956)
   and the `tx[`validity;`from]` checked-view definition (~977-981).
7. Read `sections/karda.md`, `sections/pascard.md`, `REVIEW-RUBRIC.md`,
   `test/family/locked_fc01/family_vesting_claim.karda`,
   `examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard`.
8. Read catalogue-map/coverage/review-log rows for CC-0112, CC-0084, CU-112, CU-084
   (read-only; prior verdicts treated as context only).

**Not run:** `dune build` / `make` (forbidden by the task; both gate binaries existed
and executed). The open-bound corner was **not** machine-verified by executing
`interval.py` — corpus execution is forbidden; the derivation is by reading the pinned
source and is stated as such. Gates for the three sibling languages of these units
were not rerun (outside the sampled cells).

## Verdict summary

- CU-112 × karda: **REVISE** — F1 (class 1, record accuracy): deadline-guard
  "verdict-equivalent" claim overstated; exact corrections above; pinned spelling
  unchanged.
- CU-084 × pascard: **ACCEPT** — zero findings across all six classes on fresh scoring.
- **Leg sample-pilot: REVISE** (one of two sampled cells carries a finding; this opens
  the campaign-level revise sweep per the task's closure rule). No REJECT-grade
  (fabrication/dishonest-evidence) finding in either cell.
