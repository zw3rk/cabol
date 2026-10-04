# REVIEW — W7 r1 — CU-114-steak-protocol × pascard

**Verdict: ACCEPT** (a6_confirmed = true; route parses clean, so accepted outright, not
accepted-pending-route)

- Reviewed artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.pascard`
  (sha256 `0203b5ce6711ba609badf08392a47d816fd4f549c28e73a5e8a38cad04c354ca`, verified by me)
- Corpus source of record: `repositories/STEAKProtocol/STEAKProtocol/aee5976e2fd2/steak_protocol/onchain/stakechain/stakechain_v1.py`
  (sha256 `31b9aaabf08d4847dad92a9e94d1a389c4f81ade488e70c0b9a7bb7cc998fdd5`, verified by me; read in full, 731 lines)
- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md), date 2026-09-30, campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`, W7 review round 1 (campaign plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes).
  Style authorities: `sections/pascard.md` (PAS-01..PAS-21),
  `test/family/locked_fc01/family_vesting_claim.pascard`, `examples/family/contracts/FC00-FC07`,
  Phase 8 authority.
- Bias control honoured: no translator self-report was requested or reconstructed; SOURCE.md /
  LIMITATIONS.md / VERIFICATION.md were treated as claims to audit, not proof, and every
  testable claim I could reach was tested below.

---

## 1. Six rubric classes

### Class 1 — Fidelity: PASS

The source has exactly one leg expressible on this surface, and it is expressed faithfully;
every other policy leg is recorded. Traced leg by leg against the pinned file:

- **Expressed leg.** Source `validator` `isinstance(redeemer, UpgradeProtocol)` arm
  (stakechain_v1.py:538-541) is exactly `check_owner_signed_tx(state.params.upgrade_approval, tx_info)`
  → `owner_signed_tx` PubKeyCredential arm `owner.credential_hash in tx_info.signatories`
  (util.py:144-145, read and verified). Artifact renders it
  `require Context.Tx.SignedBy(Datum.upgrade_approval);` (`.pascard:179`) — the FC01/CU-112
  idiom (FC01-claim.pascard:8, CU-112 `.pascard:53`). Faithful.
- **Purpose.** `get_spending_purpose(context)` (:543) is the only purpose fetch; spending is
  preserved structurally (`purpose spending`, `.pascard:146`) — the CU-112/CU-103 reading,
  stated in the header. No swap.
- **Redeemer ABI.** Source pins CONSTR_ID 2/3/4/5/6 (:16, :24, :33, :43, :58 — all verified)
  with positions 0/1 assigned to no member of the union (:61-67). Artifact enum
  `(Reserved0, Reserved1, RegisterStake, DeregisterStake, UpdateStake, MineBlockUpdateStake,
  UpgradeProtocol)` (`.pascard:151`) binds the five source constructors to exactly their
  source wire positions 2..6 under this surface's first-declared→Constr 0 rule (PAS-18).
  Source relative order preserved; no constructor dropped. The two fillers hold the source's
  unassigned 0/1 and fail closed, matching the source's rejection of non-members
  (`assert False`, :729-730, verified).
- **Posture.** The four stake branches are load-bearing, so PAS-19(c) bare-accept is barred;
  each fails closed via `require Context.Tx.SignedBy(nobody)` on the typed 56-zero const
  (`.pascard:147`, literal length 56 — counted) — the PAS-21(3)/CU-019/CU-103 mechanism,
  disclosed as an instantiation placeholder, not a source value.
- **Recording completeness.** I walked every policy-bearing element of the source and found
  each either expressed or recorded in LIMITATIONS.md (pascard section) / the header:
  linear state thread + datum resolution + output size (:546-:558, PAS-12/PAS-13/15(3)(11));
  slot gate and exclusive-bounded window (:70-108, PAS-10); block-hash chain and slot-number
  gates (:163-182); weighted_sample election (:185-211, random.py:21-31 verified); producer
  commit-reveal (util.py:181-185 verified — sha2_256(secret)==committed and
  sha2_256(message+secret)==sig, exactly as recorded); value/fraction accounting
  (:266-311); holder-list surgery incl. id≤5, max_holders, ≥5 hashes, 32-byte lengths, deque
  rotation (:314-452, :588-595, :713-720); auth-NFT mint gates (:506-530) — with the correct
  refusal to reuse FC04's `MintsExactlyOne()` (FC04 is `purpose minting`, verified at
  FC04/port.pascard:3,6; reusing it under spending would fabricate conditions); stake-holder
  spend counters (:481-503); holder validity (:111-132); aux length gate (:455-456);
  assert-message strings (PAS-07/PAS-15(4)); dead `check_integrity` import (:6 — grep-verified
  single hit, never called).
- **Net acceptance relation** is stated per PAS-19 with both directions (LIMITATIONS pascard
  bullet 2), and I checked both directions are true: strictly stronger on positions 0-5
  (all reject here; source conditionally accepts 2-5, rejects 0-1); strictly weaker on the
  upgrade leg for forged flattened datums (no state-equality/thread check exists to pin the
  datum). The ScriptCredential arm of `owner_signed_tx` (util.py:146-147, verified) is
  recorded as dropped fail-closed — an honest arm-drop, not a silence.

### Class 2 — Surface legality: PASS

Every form is authority-sanctioned; nothing invented; no cross-language leakage.

- Shell = **PAS-17 shell 2** exactly: `program SteakProtocol;` / `params Context` /
  `purpose spending` / `const` + `type` declarations / `begin … end.` (`.pascard:144-152,183`).
  Matches the accepted CU-112 (`.pascard:45-52`) and CU-103 (`.pascard:134-139`) shapes
  byte-for-byte in structure; no era clause, no hybridization.
- `const nobody: PaymentKeyHash = "<56 zeros>";` — PAS-21(3) DO form verbatim
  (CU-019 `.pascard:40`; CU-103 `.pascard:137` identical).
- `type StakeChainDatum record upgrade_approval: PaymentKeyHash; end;` — PAS-04 (FC01-claim:3-6);
  `type StateRedeemer = (…7 ctors…);` — PAS-04 (FC05:13, FC06:14).
- `case Context.Redeemer of` with bare labels, `begin…end` per branch, non-final `end;`,
  final bare `end`, case bare `end`, program `end.` — PAS-06 punctuation exact
  (`.pascard:153-183`; 7 constructors = 7 branches, exhaustive).
- `require Context.Tx.SignedBy(…);` + final bare `accept` — PAS-07/PAS-08 (FC01-claim:8-10).
  `Datum.upgrade_approval` with untyped `params Context` — PAS-05 route register
  (FC01-claim:8 `Datum.beneficiary`, same shape).
- Mechanical negatives: exactly one `(**` at :1 and one `*)` at :142; grep for
  `reject|if|then|else|for|while|function|procedure|unit|validator|data record|data variant|
  and|or|+|-|*|div|mod` over the code section returns nothing (only the comment delimiters).
  No `uses`, no `plutus v3`, no Aiken/PlutusTx forms, no `PosixTime` (PAS-04 DON'T),
  no invented accessors.
- The `Reserved0`/`Reserved1` fillers are ordinary enum labels in the sanctioned
  `type A = (…)` form — not invented syntax. They are a **campaign first** (grep over all
  `CU-*/*.pascard`: CU-114 is the only unit with filler constructors), i.e. a deviation from
  the CU-103 literal no-pad precedent — but the ask's rule is that a deviation without
  recorded justification is a finding, and the justification **is** recorded, in both the
  header (`.pascard:54-66`, `.pascard:124-126`) and LIMITATIONS (pascard bullet 1 + the
  lane-uncertainties paragraph, which names the CU-103 alternative and its cost). On the
  merits the padding is strictly better than the no-pad form: without it UpgradeProtocol
  would bind Constr 4 and a source `UpdateStake(4)` redeemer would land on the upgrade
  branch — acceptant on an unpinned flattened datum, a real loosening; with it, positions
  2..6 are exact and that cross-wiring cannot occur.

### Class 3 — Idiomaticity: PASS (no findings)

Reads exactly like the accepted CU-103 (const nobody + action enum + case dispatch +
fail-closed branches) composed with the accepted CU-112 (datum record + `Datum.field`
signer). Naming per PAS-14: PascalCase program/type names, lowercase const, lowercase field,
lowercase keywords. The snake_case field `upgrade_approval` preserves the source name and is
campaign-settled convention — 22 accepted pre-W7 pascard artifacts carry snake_case datum
fields (CU-005 `highest_bidder`, CU-024 `player_one_secret`, CU-061 `fund_policy_id`,
CU-142 `secret_hash`, …), so it is not a PAS-14 deviation in practice.

### Class 4 — Honesty: PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md that I could reach was
tested and held:

- Source sha256 re-verified by my own run (matches the pin).
- Sibling-file shas logged in LIMITATIONS (`d1de041e`/`68978a0a`) re-verified exactly
  (types.py `d1de041e7af4…`, util.py `68978a0a13e2…`).
- Every util.py/types.py line citation checked out: `owner_signed_tx` :143-149 (pubkey arm
  :144-145, script arm :146-147), `check_owner_signed_tx` :166-167,
  `verify_commited_signature` :181-185, `resolve_linear_input` :78-91 /
  `resolve_linear_output` :94-108, `StakeChainV1State` types.py:140-150,
  `StakeChainV1Params` :35-60 with `upgrade_approval: Owner` at :54.
- Source line citations spot-checked en masse (:16/:24/:33/:43/:58 CONSTR_IDs; :61-67 union;
  :70-80 make_ex_range with FalseData on both bounds; :101-108 window + contains;
  :163-169 slot gates; :176-181 block hash; :343/:384/:421/:477 state equalities;
  :455-456 aux bound; :481-503 counters; :506-530 mint gates; :538-543; :546-558;
  :588-595; :713-717; :729-730) — all exact.
- License disclosure is faithful: the corpus license record for STEAKProtocol is genuinely
  empty (0 files under `licenses/STEAKProtocol/`, no root LICENSE in the pinned tree, no
  license field in pyproject.toml) and the header records `license: unknown` verbatim with
  the W7 user-ruling promotion disclosed in LIMITATIONS. Per the ask I judged the disclosure,
  not the settled license question.
- VERIFICATION.md's pascard record (exit 0 / parsed-clean / `name: SteakProtocol`)
  reproduced exactly by my own run.
- No overstated fidelity: the one expressible leg is claimed as partial (ScriptCredential
  arm dropped) and the datum flattening is disclosed as a coarsening with its weaker
  direction spelled out.

Two non-blocking accuracy observations (recorded as findings F-1/F-2 below; neither is an
overstated-fidelity / missing-limitation / fabricated-data case, so neither triggers the
class-4 REJECT law nor, in my judgement, a revise round).

### Class 5 — License / provenance: PASS

All 12 header keys present and verified against the record of record
(`corpus-idiomatic/cardano-2026-08-29/units.jsonl`, CU-114 row, and coverage.jsonl line 692):
unit-id `CU-114-steak-protocol`, corpus-row `CC-0114`, source-repo
`STEAKProtocol/STEAKProtocol`, source-commit `aee5976e2fd2301854dfeac1c910e897de3df17d`,
source-path `steak_protocol/onchain/stakechain/stakechain_v1.py`, source-sha256 `31b9aaab…fdd5`,
license `unknown`, purpose `spending`, base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`,
date `2026-09-30`, lane `w7-cu-0114-pascard`, reviewer `queued`. The `reviewer` field is
correct: this artifact is in its first review round (W7 r1), so `queued` is right; the
parenthetical gloss matches the accepted W4 precedent (CU-103 `.pascard:131`) and the
coverage row's `reviewer: queued`. SOURCE.md carries the same row id / repo / pin / path /
sha / license / base commit / date and lists all five unit artifacts (all present on disk).

### Class 6 — Parse evidence: PASS

- VERIFICATION.md records the mechanical gate for pascard: command, exit 0, mechanical state
  `parsed-clean`, first diagnostic `name: SteakProtocol`.
- I reproduced it myself from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.pascard`
  → output `name: SteakProtocol` / `params: [Context]` / `body: [case]`, **exit 0**. Exact match.
- A clean parse is *expected* here, not suspicious: the artifact is pure route-register
  (PAS-17 shell 2, no `uses`, no era clause), the register the style guide says "are expected
  to parse". Per the ask I judged A3 by sanction and confirmed every form is sanctioned, so
  the clean route is not old-register leakage.

**A6 determination: a6_confirmed = true** — every form the artifact uses is
authority-sanctioned (locked fixture + Phase 8 + style guide, itemised in Class 2), and the
parse outcome (here: clean, exit 0, no failure to log) is reproduced and logged.

---

## 2. Controller gate fix — independent audit of the final bytes

The disclosed fix moved the lane's 12-key provenance block from after the prose banner to
the file top of the leading `(** … *)` comment, in canonical order, relocating the terminator
to the prose end. Verified independently on the final bytes:

- Digest on disk `0203b5ce…` equals the coverage row's `artifact_sha256` (coverage.jsonl:692),
  i.e. the bytes I audited are the post-fix bytes of record.
- The 12 keys sit at `.pascard:2-13` in canonical order; **all 12 values match units.jsonl
  exactly** (checked key by key, Class 5). Nothing was altered, dropped or masked by the move.
- Comment structure is well formed: single `(**` at :1, single `*)` at :142 after the prose;
  the parse gate re-gates clean on exactly these bytes (my run above), so the edit introduced
  no syntax breakage.
- The resulting shape is the W7 wave-wide convention, not a one-off: W7 siblings carry the
  same key-block-at-top layout (CU-043 `.pascard:2-13`, CU-045 `.pascard:2-13`,
  CU-057 `.pascard:2-13`, 4-space indent there vs CU-114/CU-043's 3-space — cosmetic only,
  both parse clean).
- No finding in this review was introduced or masked by the edit: the only prose defect I
  found (F-1, a line citation) is inside the prose body the fix merely relocated, and the
  fix itself touched no record the lane expressed.

---

## 3. Findings

- **F-1 (non-blocking, prose citation erratum).** Header states the `Owner` union is at
  "types.py:11-12"; it is actually `types.py:4` (`Owner = Union[PubKeyCredential,
  ScriptCredential]`, read and verified). The accompanying field citation `:54` is correct
  (`upgrade_approval: Owner` in StakeChainV1Params). The substantive claim — Owner is a
  two-arm credential union, pubkey arm exact onto SignedBy, script arm dropped — is true and
  correctly recorded as a limitation, so this is a pointer slip, not an honesty or provenance
  break. Recorded for the controller; no artifact change required.
- **F-2 (non-blocking, precision observation).** Header net-relation clause "against a
  genuine protocol-state datum with a PubKeyCredential upgrade_approval the branch accepts
  exactly what the source accepts" presumes the flattened one-field record decodes against a
  genuine six-field `StakeChainV1State` Constr datum; whether it does is decode semantics the
  locked surface does not define (no route executes a datum binding at this base). The two
  material directions — strictly weaker on forged flattened datums, strictly stronger on
  positions 0-5 — are correct and prominently disclosed, so the relation statement is not
  overstated in a way that bears on policy. Noted, not a defect.
- **F-3 (reconciliation item for the controller, explicitly not a per-cell defect per the
  W7 review law).** Unit-level posture divergence inside CU-114: cabol is reject-all and
  karda renders the upgrade signer as contract-only (redeemer-blind), while pascard /
  adabasic / cardalog each express the UpgradeProtocol pubkey arm. Each cell discloses its
  own posture; the controller reconciles the unit story.
- **F-4 (controller-fix audit result).** No issue found — see §2.

No blocking findings in any of the six classes.

---

## 4. Checks run (all executed in this review session)

1. `shasum -a 256` artifact → `0203b5ce6711ba609badf08392a47d816fd4f549c28e73a5e8a38cad04c354ca` (matches ask + coverage row).
2. `shasum -a 256` pinned source → `31b9aaabf08d4847dad92a9e94d1a389c4f81ade488e70c0b9a7bb7cc998fdd5` (matches ask + units.jsonl).
3. Read the pinned source in full (731 lines) and traced every policy leg.
4. `_build/install/default/bin/pascard parse <artifact>` from the repo root → `name: SteakProtocol` / `params: [Context]` / `body: [case]`, exit 0 (A5/A6 reproduction).
5. Read the style guide `sections/pascard.md`, the locked fixture, and FC01/FC02/FC03/FC04/FC05/FC06/FC07 pascard examples in full.
6. Compared against accepted precedents CU-112 (pilot) and CU-103 (W4) in full.
7. Verified the CU-114 units.jsonl record and the coverage.jsonl row (lane, sha, controller_fix, gate verdict) — read-only.
8. Verified sibling-source claims by reading util.py (:78-108, :143-149, :166-167, :181-185), types.py (:4, :35-60, :140-150), utils/random.py (:21-31), and re-hashed types.py/util.py (`d1de041e…`/`68978a0a…`).
9. Verified the license-record emptiness (`licenses/STEAKProtocol` 0 files; no root LICENSE; no pyproject license field).
10. Mechanical form checks: 56-zero const length; single balanced `(** … *)`; 7 ctors = 7 case branches; PAS-06 punctuation; forbidden-vocabulary grep clean.
11. Precedent greps: snake_case datum fields across 22 accepted pre-W7 units; filler-constructor grep (CU-114 unique, justification recorded).

## 5. What I did NOT check

- I did not execute any corpus code (campaign law) and did not run opshin, so the header's
  claim that "opshin rejects such redeemer constructors at deserialization" for wire
  positions 0/1 is unverified mechanically. Its conclusion is independently secured by the
  source's own `else: assert False` (:729-730) and by the fillers failing closed, so nothing
  rests on it.
- I did not run `dune build` / `make` (forbidden by the ask); the parse binary at
  `_build/install/default/bin/pascard` was present and current enough to run, so no
  stale-executable finding arises.
- I did not review the four sibling-language artifacts of this unit (out of scope for this
  cell) beyond reading their LIMITATIONS sections for the reconciliation note F-3.
- I did not attempt to reconstruct or obtain the translator self-report (bias control).
- Decode/runtime semantics of the locked surface (datum binding strictness behind F-2) are
  undefined at this base commit and were not executed.
