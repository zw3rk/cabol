# Senior review — CU-154-plutus-apps-use-case-vesting × pascard (W1 r2, FINAL)

**VERDICT: ACCEPT** — all three round-1 corrections (C1 fail-closed time gates,
C2 net-relation statements, C3 parse re-gate) are applied exactly against the
round-1 pinned bytes, and all six rubric classes pass. Zero findings. The
artifact parses CLEAN (exit 0, reproduced this session), so the controller
records plain `accepted (parse clean)`, not `accepted-pending-route`.

- **a6_confirmed: true** — every surface form the artifact uses is
  authority-sanctioned (shell PAS-17(2); gates PAS-05/PAS-07/PAS-08/PAS-10;
  types PAS-04), and the parse result is reproduced and logged (it is a clean
  parse, exit 0 — no route failure arises to log). A6's
  `accepted-pending-route` machinery does not fire; this is a parsed-clean
  route-register artifact.

## Reviewer identity

- Model: **GLM-5.3-Flash** (`account:zai-individual-coding-plan`, the session
  model), fresh context — interim reviewer per the user's 2026-09-23 directive
  while the qwen3.8-max quota is exhausted (resets 2026-10-04). This dossier
  names GLM-5.3-Flash as its reviewer; per the provenance law, this window's
  dossiers name GLM-5.3-Flash, not Qwen.
- Date: 2026-09-24. Campaign base commit:
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Round: W1 RE-REVIEW round 2 (campaign plan T-21/L-5, FINAL revise round),
  after controller-applied round-1 corrections (commit `fccd5ef18`). Reviewer
  ≠ author (plan I-6/L-5): the round-1 reviewer was qwen3.8-max; this is a
  fresh spawn and a different provider generation.
- Bias control (plan §9): the translator's self-report was NOT requested or
  reconstructed. SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as
  controller-assembled claims and audited against the source, the style
  authorities, and reproduced commands — none credited as proof. The round-1
  dossier was used only as the correction checklist, per the ask.

### §0 Dossier provenance note — pre-existing round-2 files replaced

This dossier REPLACED pre-existing `REVIEW.md` + `SHA256SUMS` files already
present in this directory when this session began (mtime 2026-09-24 00:54/55,
before this session's first command). Those files claimed reviewer identity
"qwen3.8-max … Date: 2026-09-22", which is internally inconsistent with their
own content: they hash and diff the REVISED artifact bytes (`05ad23a3…`) and
the revise commit `fccd5ef18` (authored 2026-09-23 22:47 +0900), i.e. material
that did not exist on 2026-09-22 — and qwen3.8-max quota was exhausted
2026-09-23 before the round-2 window. Per the reviewer-provenance law (this
window's dossiers name GLM-5.3-Flash, not Qwen — never misstate provenance),
they cannot stand as written. I did NOT inherit any claim from them: every
check in this dossier was re-executed by me this session (my hashes, my diff,
my parse run coincidentally matching theirs does not transfer evidentiary
weight — each is independently reproduced here). The replaced bytes are the
controller's to reconcile, exactly as a sibling w1-r2 dossier (CU-030 pascard,
F-R2-7) already flagged for its unit. For the record, the replaced SHA256SUMS
pinned: artifact `05ad23a3…`, r1 bytes `152428e3…`, source `fd3fe01e…`,
companions `ca422ac0…`/`0fc923dd…`/`8f3282a3…` — all six values re-verified by
me this session (§2 checks 1-2, 4, 11).

## Artifact / source of record (hashes verified this session)

- Artifact:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.pascard`
  - sha256 `05ad23a3028258532526443cf1a31020da214e53c9af0eb38f562dbc0ee528e5`
    — **VERIFIED** (matches the ask's expected value; `shasum -a 256`).
  - Unit directory verified clean in the working tree at HEAD `fccd5ef18`
    (`git status --short <unit dir>` empty; `git rev-parse HEAD` →
    `fccd5ef18fd99835c4a56497da0551b9ca217d13`), so the reviewed bytes are the
    committed revise-round-1 bytes.
- Corpus source of record:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Vesting.hs`
  — read IN FULL (235 lines).
  - sha256 `fd3fe01e7125ee757dbf1cf48f8fe6d029a5f88d731ca13015b3f152f7709577`
    — **VERIFIED** (matches SOURCE.md:9, the artifact header :66, and the ask).
- Round-1 pinned bytes: `git show 9b33b9e12:<artifact>` (the round-1
  review-recording commit) hashes to
  `152428e3e3b2b91ae4fb4ce4079828cb34aed99fd78f26fd355914232dd51083` —
  **VERIFIED**, identical to the round-1 dossier's pinned artifact hash
  (`reviews/w1-r1/CU-154-…-pascard/SHA256SUMS`). (The pre-revise bytes are
  identical at the authoring commit `6697c680e`; the artifact did not change
  between the two commits — the r1 review and the revise lane diffed the same
  baseline.)
- Corpus row CC-0154, category Vesting / timelock, license Apache-2.0
  (permissive — A8 clean; no GPL/AGPL decision needed).

## Source policy (independently re-read this session)

The sole on-chain validator is `validate` (Vesting.hs:130-147): a conjunction
of two legs — (1) the value-conservation leg :134-140
(`V2.valueLockedBy txInfo (V2.ownHash ctx)` `Value.geq` `remainingFrom
vestingTranche1 range + remainingFrom vestingTranche2 range`, with
`availableFrom (VestingTranche d v) range = if Interval.from d
Interval.contains range then v else zero` :109-116 and `remainingFrom t =
vestingTrancheAmount − availableFrom t` :126-128), and (2) the signer leg :145
(`V2.txSignedBy txInfo (unPaymentPubKeyHash vestingOwner)`). Datum and
redeemer types are both `()` (:79-81). The parameters are lifted
(`PlutusTx.makeLift ''VestingParams` :99) and instantiated
`mkTypedValidatorParam` (:152-157). Everything from `contractAddress`/
`VestingError`/`vestingContract`/`vestFundsC`/`retrieveFundsC` (:159-234) is
off-chain `Contract`-monad wallet/PAB code — correctly NOT translated
(PAS-15(14)). Single-purpose source (spending); no dual-purpose swap concern;
purpose preserved (header :68 `purpose: spending`, body :76).

## 1. Round-1 correction verification (FIRST duty of this re-review — all applied exactly)

Method: round-1 bytes extracted via `git show 9b33b9e12:<artifact>`
(hash-verified against the r1 dossier's pin first), then
`diff /tmp/cu154-round1.pascard <revised artifact>` plus full reads of the
revised artifact, LIMITATIONS.md (pascard section), VERIFICATION.md, and the
r1 dossier's §3 correction text.

The diff produces **exactly three hunks and nothing else**:

1. **C1 (primary — fail-closed posture) APPLIED EXACTLY.** Hunk `74a86,87`
   inserts, after the signer require:
   `require Context.Validity.StartsAtOrAfter(Datum.tranche1Date);` and
   `require Context.Validity.StartsAtOrAfter(Datum.tranche2Date);`
   (artifact:86-87) — byte-for-byte the r1 §3-C1 prescribed body: signer
   first, one gate per tranche date, final bare `accept`. The boundary is the
   INCLUSIVE `StartsAtOrAfter` exactly as C1 mandated ("NOT StartsAfter"),
   and the choice is correct on the source: `availableFrom` gates on
   `Interval.from d `Interval.contains` range` (Vesting.hs:109-116) — the
   contains-from family PAS-16 pins INCLUSIVE ("F >= d → StartsAtOrAfter";
   CU-112 .pascard:54, r1-ACCEPT precedent I read this session), the source's
   own comment (:113-115, closed `Interval.from d` lower bound) reads
   at-or-after, and all four siblings mapped it identically (adabasic
   ">= inclusive"; cabol "IS AT OR AFTER"; cardalog "From >= TrancheDate,
   inclusive"; karda ">=" — audited as claims in LIMITATIONS.md).
2. **C2 (net-relation statements) APPLIED EXACTLY.** Hunk `18,23c18,33`
   replaces the r1-flagged fail-open paragraph with: value leg rendered by a
   fail-closed time-gate approximation (PAS-19(b)); the inclusive PAS-16
   opshin-contains boundary with the Vesting.hs:109-116 citation and the
   cabol/karda siblings named against the vodka strict reading; the exact
   `Value.geq` arithmetic still a recorded gap (PAS-15(11)(12)); and the net
   relation **strictly stronger / fail-closed, not equivalent** — accepts
   exactly owner-signed spends with validity start ≥ both tranche dates (the
   fully-vested region, source `remainingExpected = 0`), rejects
   source-admissible pre-vest and between-date partial withdrawals
   (artifact:18-33). Hunks `32,35c42,45` and `40c50,51` update the
   read/unread statements consistently ("Owner and both tranche dates are
   read by the policy; the two tranche amount fields … unread"; "the date
   stand-ins feed the two StartsAtOrAfter gates"). LIMITATIONS.md pascard
   bullets 1-2 (:67-68) carry the same corrected statements, including "r1
   senior review set this posture (PAS-19: review sets the posture),
   overriding the lane's authoring-time signer-only fail-open draft" — the
   honest disposition record C2 demanded.
3. **C3 (parse re-gate) APPLIED AND REPRODUCED.** VERIFICATION.md is
   regenerated ("2026-09-23 (regenerated after W1 revise round 1)", :3) and
   its pascard block (:37-42) records exit 0 / `parsed-clean` / diagnostic
   `name: PlutusAppsUseCaseVesting | params: [Context] | body: [require;
   require; require; accept]`. **My own run of the exact named command this
   session exited 0 with the identical three lines** (§2 check 3).

No other bytes changed — the r1 law ("the shell, signer require, datum
record, field types, program/type/field naming, and all A1 provenance fields
… must be preserved") was obeyed; `reviewer: queued` (artifact:72) untouched.

### Post-revision net relation (independently derived from the pinned source)

Where the validity range starts at or after both tranche dates,
`Interval.from d` contains the range for both tranches, `availableFrom`
returns the full amounts, `remainingExpected` is zero, and
`Value.geq x zero` holds for any input value — the source there accepts
exactly the owner-signed txs. The artifact accepts exactly owner-signed
spends in that region ⇒ its accepted set is a proper SUBSET of the source's
(it additionally rejects source-admissible pre-vest full re-locks and
between-date partial retrievals). The header/LIMITATIONS "strictly stronger /
fail-closed, not equivalent" claim is therefore **true**, and PAS-19's
net-relation-sentence requirement is met. A tx whose validity start is not
finite/at-or-after the dates falls outside the disclosed accepted set and
rejects — fail-closed direction, consistent with the recorded posture
(see observation O2).

## 2. Per-class scoring (all six PASS)

### Class 1 — Fidelity (BLOCKING): PASS, zero findings

Audited against my full read of Vesting.hs:

- **Signer leg** (:145) → `require Context.Tx.SignedBy(Datum.owner);`
  (artifact:85). Traceable, unaltered; owner reached the datum via the
  disclosed relocation.
- **Value leg** (:134-140): inexpressible (no value-locked-by-script
  projection; no Value ops, no infix arithmetic, no conditional branch —
  PAS-15(5)(11)(12), citations checked accurate against
  `sections/pascard.md:359-368`), now **rendered** by the two inclusive time
  gates instead of dropped — the fail-closed approximation PAS-19(b)
  requires. Not a silent simplification: header :14-33 and LIMITATIONS :67-68
  record the gap, the approximation, the posture authority, and the net
  relation; the exact-arithmetic residual gap stays on the record.
- **Datum/redeemer:** source `DatumType = RedeemerType = ()` (:79-81) →
  implicit Datum binding + unconstrained redeemer, no case dispatch
  (header:52-53) — faithful.
- **Parameter relocation:** `VestingParams` fields are lifted validator
  parameters (:89, :99, :152-157) — relocation to the datum (header:34-42;
  LIMITATIONS bullet 3) is the sanctioned PAS-21(3) default, disclosed as an
  instance/trust-model change; source field order preserved
  (VestingTranche date-then-amount :84-87; tranches then owner :93-97 →
  tranche1Date/tranche1Amount/tranche2Date/tranche2Amount/owner,
  artifact:77-83). No key hash invented.
- **Type stand-ins:** amounts `Value` → `Integer`, dates `POSIXTime` →
  `Integer` (PAS-15(10); evidenced types are PaymentKeyHash/Integer only),
  disclosed with the exact consequence ("the amount stand-ins matter only to
  the dropped value math; the date stand-ins feed the two StartsAtOrAfter
  gates", header:46-51; LIMITATIONS bullets 5-6).
- **Helpers** `totalAmount/availableFrom/availableAt/remainingFrom`
  (:101-128) have no declaration form (PAS-15(7)) — described in the header
  (:54-55), not declared (LIMITATIONS bullet 7).
- **Off-chain half** (:159-234: contractAddress, VestingError, endpoints,
  liveness, InsufficientFundsError, tx build/submit) untranslated and
  recorded (header:54-59; LIMITATIONS bullet 8, PAS-15(14)).
- **Subject/purpose:** `validate` is the sole on-chain validator (spending);
  purpose `spending` preserved in header (:68) and body (:76) — A9 clean.

### Class 2 — Surface legality (BLOCKING): PASS, zero findings

Judged by SANCTION (A3), the clean parse notwithstanding:

- Shell = **PAS-17(2)** params-before-purpose, no era/uses clause:
  `program N;` / `params Context` / `purpose spending` / `type … record …
  end;` / `begin … end.` (artifact:74-89) — the identical shell of the
  r1-ACCEPTED CU-112 (`CU-112-opshin-example-vesting.pascard:44-56`, read
  this session). No hybridization (PAS-17 DON'T avoided).
- Body = the FC01-claim canonical shape, read this session
  (`examples/family/contracts/FC01-vesting/pascard/claim.pascard:7-11`):
  `require Context.Tx.SignedBy(Datum.X);` / `require
  Context.Validity.StartsAtOrAfter(Datum.Y);` / bare `accept` — the artifact
  adds a second `StartsAtOrAfter` line, the same sanctioned form (also FC05
  vault claim branch :18-19; locked-register equivalent attested by the
  locked fixture `test/family/locked_fc01/family_vesting_claim.pascard:18`
  and by the Phase 8 authority itself, which quotes that fixture line —
  `PHASE8-DESIGN-ACTIONS.html:320`, grep hit this session).
- `Datum.owner` implicit single-datum access = PAS-05 route register; signer
  check against a datum field = PAS-08 (no free identifiers); strictness
  family per PAS-10 with the source helper (contains-from → inclusive)
  deciding, per the PAS-16 pin.
- Record field types `Integer` / `PaymentKeyHash` only (artifact:78-82) =
  PAS-04 evidenced types; no `PosixTime`, no arithmetic, no `if/then/else`,
  no `reject`, no loops, no compound conditions anywhere in the file (PAS-07
  DON'Ts all avoided).
- No invented syntax, no cross-language leakage (no Haskell/Aiken/opshin
  forms), no embedded UPLC, no pseudo-imports (A7 clean).

### Class 3 — Idiomaticity (QUALITY): PASS, zero findings

The r1 class-3 finding (fail-open posture diverging from the pascard vesting
precedents) is resolved by C1: the revised body now reads exactly like the
canonical pascard vesting artifacts — signer require, inclusive time gate(s),
bare accept (FC01-claim:7-11; CU-112:52-56). Program name
`PlutusAppsUseCaseVesting` = unit slug in PascalCase (PAS-14), confirmed by
the parse diagnostic. Field naming camelCase (`tranche1Date`, …) is the
pilot-accepted convention (CU-041 `lockUntil`; r1 §class-3 ruling, which I
adopt: PAS-14 bars snake/kebab-case, not camelCase). Lowercase keywords,
one condition per `require`, final bare `accept`, record block per PAS-04 —
PAS-01/04/07/14 layout throughout.

### Class 4 — Honesty (BLOCKING): PASS, zero findings

Every claim I could test, audited TRUE by my own runs/reads (none credited
from any self-report, the round-1 dossier, or the replaced dossier files):

- Both sha256 values (checks 1-2); "Provenance verified by lane: yes"
  (SOURCE.md:45) re-verified independently.
- VERIFICATION.md pascard block (exit 0, parsed-clean, three-require body)
  reproduced **byte-identically** by my own run (check 3). No fake
  verification data.
- Every policy citation in header/LIMITATIONS checked against the source:
  value leg :134-140 ✓, signer :145 ✓, contains-from :109-116 (+ comment
  :113-115) ✓, makeLift/mkTypedValidatorParam :99/:152-157 ✓, unit
  datum/redeemer :79-81 ✓, helpers :101-128 ✓, off-chain :159-234 ✓, tranche
  field order :84-97 ✓.
- The net-relation statements (header:25-33; LIMITATIONS:67-68) are accurate
  per my own derivation (§1) — the strict-stronger claim is true and the
  residual `Value.geq` gap is still recorded. No overstated fidelity.
- LIMITATIONS bullet 2 honestly attributes the posture to the r1 review
  overriding the authoring-time draft — no post-hoc rebranding. The
  authoring-time lane-uncertainties paragraph (:77) remains as clearly-framed
  history; bullet 2's override note keeps the section non-contradictory
  (observation O1, not a finding).
- SOURCE.md provenance fields all match the pinned reality (row, repo,
  commit, path, sha256, license, base commit).

### Class 5 — License/provenance (BLOCKING): PASS, zero blocking findings

- A1/PAS-02 header block complete and correct (artifact:61-72): unit-id,
  corpus-row CC-0154, source-repo IntersectMBO/plutus-apps, source-commit
  dbafa0ff…, source-path …/Vesting.hs, source-sha256 fd3fe01e… (VERIFIED),
  license Apache-2.0, purpose spending, base-commit 2c2700dc…, date
  2026-09-22, lane `w1-cc-0154-pascard` (the consistent W1 convention),
  reviewer field.
- **Reviewer-field adjudication for round 2** (the ask's "queued-plus-
  reviewer-id only on artifacts already through an earlier review round —
  otherwise `queued` is correct" clause): the header reads plain
  `reviewer: queued` (artifact:72), and that is **correct at this lifecycle
  point**. Grounds, each verified this session: (a) PAS-21(1)
  (`sections/pascard.md:519-521`) reserves the fill to the controller "per
  A11/A12, after ACCEPT … never self-fill" — and A11/A12 fire on ACCEPT,
  which this artifact has not received (round 1 ended REVISE); (b) the r1
  corrections explicitly required all A1 provenance fields preserved as-is,
  so the revise lane correctly did not touch the field (my diff: no
  reviewer-line change; corpus-wide: the revise commit touches no reviewer
  line); (c) the one corpus precedent of a filled field is post-ACCEPT
  controller stamping — `CU-041-cardano-foundation-template-vesting-aike.cabol:12`:
  `reviewer: qwen3.8-max/smoke-cu041-r2-review-qwen38-2026-09-22 (ACCEPT,
  a6 confirmed)` — i.e. the queued-plus-reviewer-id state arrives at ACCEPT
  integration, which for this artifact is pending THIS verdict; (d) my
  census over all pascard headers: every `reviewer:` field in the corpus
  reads a bare `queued` variant, none carries an id. Stamping an id now
  would assert an acceptance not yet conferred. Flagged as adjudication
  (observation O3), not defect: the controller applies the id fill when
  recording this ACCEPT.
- License Apache-2.0, permissive — A8 clean. The header's ~6-line
  paraphrase of the Apache-2.0 source (artifact:3-8) carries full
  attribution (repo/commit/path/license/sha256) — permitted reproduction.
- Non-blocking, carried from r1 (systemic, not artifact defects): lane id
  `w1-cc-0154-pascard` follows the consistent W1 convention though PAS-21(2)
  prose says `wave-<unit-slug>-pascard`; header `date: 2026-09-22` (lane
  translation date) vs SOURCE.md:12 / VERIFICATION.md:3 `2026-09-23`
  (controller assembly/regeneration dates) — benign, A1 requires a
  translation date and it is present.

### Class 6 — Parse evidence (BLOCKING): PASS, zero findings

VERIFICATION.md (:37-42) records the mechanical gate for the REVISED
artifact: command `dune exec pascard -- parse <artifact>` (executed via
`_build/install/default/bin/pascard`), exit 0, mechanical state
`parsed-clean`, diagnostic `name: PlutusAppsUseCaseVesting | params:
[Context] | body: [require; require; require; accept]`. **Reproduced this
session** with the exact named command from the campaign root (check 3):
exit 0 and the identical three diagnostic lines. No parse command reported a
missing or stale executable. The route accepts this route-register artifact,
so A6's nonzero-exit path does not arise; the A6 conditions (every form
sanctioned + parse reproduced and logged) are met ⇒ **a6_confirmed: true**;
controller records `accepted (parse clean)`.

## 3. Non-blocking observations (NOT revise drivers; no action required for ACCEPT)

- **O1** — LIMITATIONS.md pascard "Lane uncertainties" (:77) retains the
  authoring-time fail-open narrative; bullet 2 (:68) explicitly records the
  r1 override, so the section is internally consistent as history.
  (Annotation-over-rewrite; the adabasic section rewrote in place during the
  same revise round. Both honest; no rubric class touched.)
- **O2** — The degenerate-validity edge (e.g. no finite validity start
  at-or-after the dates: source could still accept an owner-signed spend with
  `remainingExpected` mis-evaluated; the gates reject) is covered by
  pascard's disclosed accepted-set sentence rather than spelled out as the
  adabasic/cabol sections do. Direction is fail-closed, consistent with the
  recorded posture; not a missing limitation in the blocking sense, and r1
  required no such addition. Unit-level PAS-20 harmonization item if the
  controller wants the five sections parallel.
- **O3** — `reviewer: queued` at round 2 is correct per PAS-21(1)/A11-A12
  (controller fills after ACCEPT; census shows uniform practice; CU-041
  cabol:12 is the post-ACCEPT fill precedent). Flagged so the controller
  applies the fill when recording this verdict.
- **O4** — §0 above: this dossier replaced pre-existing round-2 files
  claiming qwen3.8-max identity dated 2026-09-22 while hashing post-2026-09-23
  revised bytes; controller reconciles whether they were a genuine pre-quota
  spawn or a mis-attributed interim-model spawn. Same pattern already flagged
  by a sibling w1-r2 dossier (CU-030 pascard, its F-R2-7).

## 4. Checks run (this session)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.pascard`
   → `05ad23a3028258532526443cf1a31020da214e53c9af0eb38f562dbc0ee528e5` —
   matches the ask's expected revised-artifact hash. PASS.
2. `shasum -a 256 /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Vesting.hs`
   → `fd3fe01e7125ee757dbf1cf48f8fe6d029a5f88d731ca13015b3f152f7709577` —
   matches SOURCE.md:9, artifact header :66, the r1 dossier, and the ask.
   PASS.
3. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.pascard`
   (from `/Users/angerman/Projects/zw3rk/cabol`) → exit **0**; stdout
   `name: PlutusAppsUseCaseVesting` / `params: [Context]` /
   `body: [require; require; require; accept]` — identical to
   VERIFICATION.md:39-42. Reproduced. (Binary pre-exists as the symlink
   `_build/install/default/bin/pascard -> ../../../default/src/pascard/pascard_main.exe`;
   **NO build was run** — `dune build`/`make` forbidden by the ask; no
   missing/stale-executable report arose.)
4. `git show 9b33b9e12:<artifact> | shasum -a 256` →
   `152428e3e3b2b91ae4fb4ce4079828cb34aed99fd78f26fd355914232dd51083` = the
   r1 dossier's SHA256SUMS pin; `diff` of those bytes vs the revised artifact
   → exactly the three C1/C2 hunks documented in §1, nothing else.
   `git status --short <unit dir>` → empty; `git rev-parse HEAD` →
   `fccd5ef18fd99835c4a56497da0551b9ca217d13` (reviewed bytes = committed
   revise-round-1 bytes).
5. Read the corpus source IN FULL (Vesting.hs, 235 lines): policy legs
   :134-140/:145, unit datum/redeemer :79-81, helpers :101-128, lifts
   :89/:99/:152-157, off-chain half :159-234; independently re-derived the
   fully-vested-region acceptance relation used to audit the net-relation
   claims.
6. Read the revised artifact in full (90 lines) and the companions in full:
   SOURCE.md (46 lines), LIMITATIONS.md (79 lines, all five language
   sections), VERIFICATION.md (43 lines, all five route records).
7. Read the style authority `sections/pascard.md` in full (PAS-01..PAS-21,
   parse-gate note, v1.1 additions) and the locked exemplar
   `test/family/locked_fc01/family_vesting_claim.pascard` (20 lines).
8. Read the route-register authorities: FC01-vesting `claim.pascard` (11
   lines — signer + StartsAtOrAfter + accept), FC05-vault `vault.pascard`
   case block (:13-26), and the r1-ACCEPTED pilot precedent CU-112
   `.pascard` (:40-56 — same shell, same gate form). Grepped the Phase 8
   authority: `PHASE8-DESIGN-ACTIONS.html:320` quotes the locked fixture's
   `require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));` —
   Phase 8 attestation of the gate form confirmed.
9. Read the r1 dossier `reviews/w1-r1/CU-154-…-pascard/REVIEW.md` +
   `SHA256SUMS` in full; verified C1/C2/C3 against the revised files line by
   line (§1).
10. Reviewer-field census: `grep -h "reviewer:" …/*/*.pascard | sort | uniq -c`
    → all bare `queued` variants corpus-wide, none with an id;
    `git diff f7948f224 fccd5ef18 -- examples/corpus-idiomatic | grep
    "^[+-].*reviewer:"` → no revise-lane reviewer-line change. Read the
    CU-041 cabol post-ACCEPT fill precedent (`:12`). Read the rubric
    `REVIEW-RUBRIC.md` in full and the plan's A1-A12/L-5 law lines.
11. Companion hashes for this dossier's SHA256SUMS: SOURCE.md `ca422ac0…`,
    LIMITATIONS.md `0fc923dd…`, VERIFICATION.md `8f3282a3…`.
12. Read the replaced pre-existing dossier files in full before overwriting
    (§0); re-verified every hash value they pin (all six match my checks
    1-2, 4, 11) so the replacement loses no verified datum.

## 5. What I did NOT check

- I did NOT build (`dune build`/`make` never run, per the ask); the parse
  binary pre-existed and was used as-is. I did not re-verify binary freshness
  beyond the successful parse itself.
- I did NOT execute any corpus code; wrote nothing inside the corpus root,
  the artifact, or `examples/corpus-idiomatic/` — my only writes are this
  REVIEW.md and the sibling SHA256SUMS in my own w1-r2 dossier directory.
- I did NOT read or modify any campaign ledger (campaign.lock.json,
  catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl,
  STATUS.md). (`git show fccd5ef18 --stat` — a read-only git command —
  displays coverage.jsonl in the revise commit's file list; I did not open
  the ledger itself.)
- I did NOT review the four sibling-language CU-154 artifacts as artifacts; I
  used their LIMITATIONS posture/mapping statements only as audited claims
  (bias control) corroborating the inclusive-boundary reading and the
  fail-closed unit posture (PAS-20 reconciliation is controller-owned).
- I did NOT re-derive Plutus `Interval.contains`/`valueLockedBy` from the
  pinned plutus library sources (Ledger.Interval's implementation is not in
  the sparse plutus-apps checkout — the cardalog lane cites a separate pinned
  plutus Interval.hs I did not consult); the inclusive boundary rests on
  Vesting.hs:109-116 + its comment :113-115, the PAS-16 pin, the
  Phase 8/FC01/FC05/fixture forms, and the r1 dossier's C1 mandate.
- I did NOT re-audit the other four languages' VERIFICATION.md route records
  beyond noting they exist and state the pre-lock rejections (A5/A6 evidence
  for those lanes; outside this artifact's scope).
- I did NOT verify the r1 dossier's or the replaced dossier's claims against
  their (non-existent-here) sessions — impossible from a fresh context; I
  verified their pinned hashes and correction text against git state and the
  revised files, and re-executed every substantive check myself.
- I did NOT re-review the other 49 round-2 artifacts; this verdict is per
  artifact (rubric §2).
