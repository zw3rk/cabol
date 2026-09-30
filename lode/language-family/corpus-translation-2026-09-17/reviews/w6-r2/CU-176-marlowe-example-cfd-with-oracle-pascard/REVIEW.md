# REVIEW — CU-176-marlowe-example-cfd-with-oracle x pascard (W6 round 2, FINAL)

**Verdict: ACCEPT** (plain accept-track: the route parses the artifact clean; final at this
round per L-5 — zero findings across all six rubric classes; the single round-1 correction
verified applied exactly; the revision introduced no new defects).

- unit: CU-176-marlowe-example-cfd-with-oracle
- language: pascard
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.pascard`
- reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted; date 2026-09-30; W6 review round 2
  (campaign plan T-21/L-5); campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- a6_confirmed: **true** (see §6).
- round-1 dossier: `reviews/w6-r1/CU-176-marlowe-example-cfd-with-oracle-pascard/REVIEW.md`
  (REVISE, one finding F-1).

---

## 0. Round-1 corrections verified on the current bytes

Round 1 had exactly one finding (F-1): the provenance header's gap (1) misattributed three
of the four dropped upper-bound fences to the wrong source when-blocks; the prescribed
correction (comment-only) was the verified per-fence attribution list.

**corrections_verified: F-1 applied-exactly.** Evidence:

1. Continuity of the reviewed object: `git show a7cf7f6bd^:…/CU-176-….pascard | shasum -a 256`
   → `d8259257a4ab3799c306f185bbf8ebd1ffecaa4d35844a04436cce76b9a29ebd` — exactly the sha
   the round-1 review recorded for the bytes it reviewed; the working-tree bytes hash to
   `7752f03cb5a1ef95934cc0cc6f594e2f08b7929a814dff152a88a9d083067fea` (matches this ask).
2. The revision diff (`git diff a7cf7f6bd^ a7cf7f6bd -- <artifact>`) is ONE hunk,
   `@@ -117,9 +117,10 @@`, confined to the header gap (1): the old parentheticals
   ("closing the first wait" / "closing the ADA/USD choice stage" / "closing the second
   wait") are replaced by the round-1 prescribed attributions. Comment-only; the code body
   (lines 172-204) is untouched — exactly what round 1 required ("no code change").
3. Current header text (`.pascard:118-123`) reads: `1929587625000 (:190-191, closing the
   party-margin deposit when :50), 1961123625000 (:188-189, closing the counterparty-margin
   deposit when :62), 2024195625000 (:186-187, closing the ADA/USD choice when :77) and
   2087267625000 (:184-185, closing the USD/ADA choice when :90)` — the prescribed content
   verbatim (line-wrap differs; round 1's prescription said "e.g.", so content identity is
   the test).
4. Independent re-derivation (not crediting round 1's mapping): I ran a mechanical
   indent-ownership mapping over the pinned yaml (a `timeout:` at indent N belongs to the
   `when:` at indent N). Output: `when:` blocks at :50/:62/:74/:77/:87/:90 (indents
   12/16/20/22/26/28); timeout 1929587625000 at :190 → when :50; 1961123625000 at :188 →
   when :62; 2024195625000 at :186 → when :77; 2087267625000 at :184 → when :90;
   1645590825000 at :75 → the `when: []` at :74; 1645590885000 at :88 → the `when: []` at
   :87. Every corrected attribution in the header is right, and the block contents match the
   labels (party-margin deposit case :51-60, counterparty-margin deposit :63-72, ADA/USD
   choice :78-85, USD/ADA choice :91-98 — read directly).
5. Round 1's secondary controller note (LIMITATIONS.md:29's "tightened … each fence cited
   with the when-block it closes" was falsified by the header as shipped) was applied as
   "correct it": LIMITATIONS.md:29 now records the history honestly — "the header as first
   shipped misattributed three of the four fences — corrected in W6 review round 1 to the
   indent-verified attributions (1929587625000/1961123625000 close the deposit whens
   :50/:62, 2024195625000/2087267625000 the choice whens :77/:90)" — which my mapping
   confirms true. The remaining claim "each fence cited with the when-block it closes" is
   now delivered by the corrected header.

The rest of the review scores the artifact AFRESH under all six classes.

## 1. Fidelity (blocking) — PASS

Corpus source read IN FULL (345 lines, sha verified mine: §5): the pinned
`marlowe-cli/test/inline/role-based/cli/contract-for-differences-with-oracle.yaml`.
Subject selection (PAS-20): the row's on-chain policy is the Marlowe CFD-with-oracle
contract inlined in the Initialize `source:` block (:41-191); the driver operations
(:3-32, :193-343) are wallet/harness effects. Consistent across the unit's five languages
per SOURCE.md's per-language purpose lines — one policy story. Judged against the pinned
Marlowe V1 semantics the artifact cites and the declared subject, per the ask's W6
model-translation-track framing.

Every policy-bearing element of the expressible subset traced, source line by source line:

- Window consts exact: `const firstWindowOpens: Integer = 1645590825000;` = yaml :75;
  `const secondWindowOpens: Integer = 1645590885000;` = yaml :88 (read directly).
- Inclusive lower-bound direction: I read the pinned `Semantics.hs` at the row pin myself.
  :620-630 `When _ timeout cont` reduction: :623 `if endTime < timeout` → NotReduced;
  :627 `if timeout <= startTime` → reduce to timeout continuation; :630
  `AmbiguousTimeIntervalReductionError`. Since endTime ≥ startTime always holds, the
  when-continuation is reachable exactly when startTime ≥ timeout — an INCLUSIVE lower
  bound, so `StartsAtOrAfter` is the right spelling and the header's "weaken nothing the
  source allows" claim is sound (PAS-16 principle: the source helper decides — here the
  source construct is Marlowe's own `when []` timeout, and its semantics give ≥).
- Second-window subsumption: the path to the USD/ADA choice crosses BOTH waits (:74-75 and
  :87-88); start ≥ 1645590885000 implies start ≥ 1645590825000 (1645590825000 <
  1645590885000, literal comparison) — the single `StartsAtOrAfter(secondWindowOpens)`
  carries both. Sound, as the header states.
- Redeemer ABI (PAS-18): four constructors in when-arm order — party deposit :51-60,
  counterparty deposit :63-72, ADA/USD choice :78-85, USD/ADA choice :91-98 →
  PartyMarginDeposit, CounterpartyMarginDeposit, FirstPriceReport, SecondPriceReport.
  Verified the contract has exactly these four input-consuming cases and NO others (the two
  `when: []` blocks at :74 and :87 carry zero cases — no INotify arm exists to protect), so
  no constructor was dropped and none was invented. Choice names distinct (ADA/USD :83,
  USD/ADA :96) — the header's no-disambiguation-needed claim is true.
- SignedBy owners: party :53 (PartyRoleToken), counterparty :65 (CounterpartyRoleToken),
  oracle :85 and :98 (OracleRoleToken) — match per arm.
- Header line citations spot-checked ALL against my full yaml read: margins/notional
  (:41-42, :44-45, :47-48), deposits (:51-60, :63-72), waits (:74-75, :87-88), choice
  windows and bounds (:78-85 with 0..100000000000 at :80-81, :91-98 with :93-94),
  revaluation let (:100-116, divide(multiply(ADA asset, ADA/USD × USD/ADA) by
  1000000000000)), three-way branch (:118-122 gt, :151-155 lt, :183 `else: close`),
  decrease/increase lets (:124-129, :157-162), min caps (:132-140, :165-173),
  loser-to-winner pays (:131-149, :164-182), role-token mint (:25-32), wallets (:5-21),
  Withdraw (:323, :335), scenario quotes 1200000 (:281) and 700000 (:305), ADA token
  identity ''/'' (:57-58, :69-70, :142-143, :175-176), role-appearance order :53/:65/:85.
  Every citation correct.
- All Semantics.hs citations re-verified by my own read at the pin: :607 (`paidAmount =
  min balance amountToPay`), :612 (`ReducePartialPay`), :620-630, :623, :627, :630,
  :631-632 (Let evaluated at reduction), :685 (`if accId1 == accId2 && party1 == party2 &&
  tok1 == tok2 && amount == evalValue env state val` — the EQUAL-deposit match),
  :696 (`if choId1 == choId2 && inBounds choice bounds`).
- Dropped legs all recorded (header gaps (1)-(5) + LIMITATIONS.md pascard §): four upper
  fences (now with correct attributions, §0), settlement arithmetic/branch/min-caps/pays,
  deposit EQUAL+into-account legs (fail-open on amount, CU-170 posture), state threading
  (arms fireable in any order), payout-validator/Withdraw, driver ops + scenario numbers
  (PAS-15(14)). No silent simplification found. Net acceptance relation ("weaker, with one
  incommensurable axis": role-token possession vs datum-named key signature, with the
  two-sided example spelled out) is accurate per PAS-19.

## 2. Surface legality (blocking) — PASS

Judge by sanction, not route acceptance — and here the route also accepts, consistently
with the register:

- Shell = PAS-17 shell 2 exactly: `program MarloweExampleCfdWithOracle;` / `params
  Context` / `purpose spending` / consts / type record / type enum / `begin … end.` — no
  era clause, no `uses` (those belong to other shells). I diffed the clause sequence
  against the canonical and corpus precedents: byte-pattern identical to accepted CU-205
  (w2-r2 ACCEPT, review-log:403; `program/params/purpose/const×4/type record/type enum/
  begin`) and accepted CU-171 (w6-r1 ACCEPT, review-log:766; `const×2/type record/type
  enum` — the identical arrangement).
- `const firstWindowOpens: Integer = …;` — typed Integer const (PAS-14 "typed scalar
  consts"; CU-205:77 `const minAda: Integer = 1000000;`, accepted).
- `type CfdWithOracleDatum record … end;` (PAS-04, FC01 `claim.pascard:3-6` shape) and
  `type CfdWithOracleInput = (…);` (PAS-04, FC05:13/FC06:14 shape).
- `case Context.Redeemer of` bare-label dispatch with `begin…end` branches (PAS-06). I read
  `examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard` in full this
  session: punctuation matches exactly — non-final branches close `end;`, final branch
  bare `end`, case bare `end`, program `end.` (artifact :188, :192, :196, :202-204).
- `require Context.Tx.SignedBy(Datum.party);` — PAS-08 route register (FC01-claim:8);
  implicit `Datum.<field>` per PAS-05 route register.
- `require Context.Validity.StartsAtOrAfter(firstWindowOpens);` — PAS-10 route form
  (FC05:18). Const-in-argument position precedented by accepted CU-205:86
  (`ValuePaidToAtLeast(donor, minAda)`); the specific `StartsAtOrAfter(<const>)`
  composition now also has same-round accepted precedent (CU-171:176,181, w6-r1 ACCEPT) —
  my grep across ALL corpus-idiomatic pascard artifacts finds the composition only in
  CU-171/CU-176. Justified in-header ("the CU-205 minAda const form"; the timeouts are
  contract-fixed literals, not per-instance datum). Sanctioned composition.
- Phase 8 authority (PHASE8-DESIGN-ACTIONS.html): LD-P2 one Pascal type section /
  declarations never select a route — respected (one type section, declarations are
  inert); LD-P3 typed PaymentKeyHash literals — not applicable (the artifact invents no
  key literals, correctly); no LD-P4 subrange forms used.
- No `if`, no loops, no `and/or`, no `reject`, no arithmetic, no `PosixTime`, no second
  program (PAS-15 clean). No cross-language leakage anywhere.

## 3. Idiomaticity (quality) — PASS

Naming per PAS-14: PascalCase program name derived from the unit slug
(`MarloweExampleCfdWithOracle`, same derivation as accepted CU-171
`MarloweExampleContractForDifference`); PascalCase types; lowercase fields
(party/counterparty/oracle) and consts (firstWindowOpens/secondWindowOpens); lowercase
keywords. Layout and guard style match FC05/FC06 and the accepted CU-205/CU-171 bodies;
single-require arms precedented (FC05 Cancel:22-24). Reads like the canonical examples.
No non-idiomatic-but-legal constructs to flag. (Three lines exceed 80 columns — :6, :7 in
the provenance header and :182, the 4-constructor enum declaration; no pascard width rule
exists in the style guide, and same-round accepted CU-171:163 is identical in kind. Not a
finding.)

## 4. Honesty (blocking) — PASS

Every auditable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md tested, all TRUE:

- Source sha256 recomputed by me: `b9d709dd…ce956` ✓ (SOURCE.md:26's "verified this
  session" claim reproduces).
- Artifact sha256: `7752f03c…67fea` ✓ matches the ask.
- All yaml and Semantics.hs line citations verified (§1) ✓.
- Fence attributions — corrected, and independently re-derived correct (§0) ✓.
- "No INotify arms" / "distinct choice names" / "no key literals invented" (source fixes
  no keys; wallets created at test time :5-21) — all verified against the yaml ✓.
- LIMITATIONS.md pascard § records the same gaps as the header, with correct values and
  lines; the net-relation sentence required by PAS-19 is present and accurate ✓.
- "Parse gate NOT run by lane" (LIMITATIONS.md:29) is consistent with VERIFICATION.md,
  which records the controller's own run — and my reproduction matches it (§6) ✓.
- CU-171 precedent status: LIMITATIONS.md:29 says the lane authored against CU-171 "with
  reviewer queued", relying on PAS-17(2) DOs rather than a CU-171 acceptance verdict —
  accurate as a statement of the lane's authoring-time basis (CU-171 x pascard has since
  been ACCEPTed in w6-r1, review-log:766, which only strengthens the precedent the lane
  used; nothing in the artifact or companions claims CU-171 was accepted, so no
  misrepresentation either way). The CU-138 (:340 w2-r1 ACCEPT), CU-142 (:661 w4-r2
  ACCEPT), CU-170 (:761 w6-r1 ACCEPT) and CU-205 (:403 w2-r2 ACCEPT) precedents cited in
  the header are all genuinely accepted per the review log ✓.
- No overstated fidelity claim found; no missing limitation; no fabricated verification
  data.

## 5. License/provenance (blocking) — PASS

Header (`.pascard:1-13`) carries all A1 fields with values verified this session: unit-id
✓; corpus-row CC-0176 (present at `waves/W6-selection.md:39`, Apache-2.0) ✓; repo
marlowe-lang/marlowe-cardano ✓; pin 99f432d8ef9dbd1b52b7fa089254de15913b490f ✓; path —
matches the local pinned file I read in full ✓; source-sha256 recomputed ✓; license
Apache-2.0 (permissive; no A8 issue) ✓; purpose spending ✓ (matches both the PAS-03
clause and the subject's nature — a spending state machine); base-commit 2c2700dcc… ✓;
date 2026-09-30 ✓; lane `wave-cu-0176-pascard` (PAS-21(2) unit-based format) ✓;
`reviewer: queued` — correct for an unaccepted artifact per the ask's round-2 convention
(only the controller fills it after ACCEPT, PAS-21(1)). Header form `(** … *)` per
PAS-02 ✓.

## 6. Parse evidence (blocking) — PASS; a6_confirmed = true

Reproduced myself, exactly as the ask names it, run from /Users/angerman/Projects/zw3rk/cabol:

```
_build/install/default/bin/pascard parse \
  /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.pascard
→ name: MarloweExampleCfdWithOracle
  params: [Context]
  body: [case]
EXIT=0
```

Matches VERIFICATION.md's pascard entry (exit 0, mechanical state parsed-clean, first
diagnostic line `name: MarloweExampleCfdWithOracle`) — honest verification data. There is
no parse failure to log: the artifact is route-register (no era clause) and today's route
accepts route-register forms — exactly the style guide's parse-gate note ("Route-register
artifacts … are expected to parse"). A6 determination: every locked-surface form the
artifact uses is authority-sanctioned (§2) AND the gate is reproduced and consistent
(exit 0) — **a6_confirmed true**. Since the route accepts, this is a plain accept-track
ACCEPT, not accepted-pending-route.

---

## Checks run (all executed this session)

1. `shasum -a 256` artifact → `7752f03cb5a1ef95934cc0cc6f594e2f08b7929a814dff152a88a9d083067fea` (matches ask).
2. `shasum -a 256` pinned source yaml → `b9d709ddef4d11ed03f0fed5e66951ec918f167cc66d2a321eb7d295776ce956` (matches ask/header/SOURCE.md).
3. Read the corpus source yaml IN FULL (345 lines).
4. Parse gate reproduction (command + output in §6): exit 0, first diagnostic `name: MarloweExampleCfdWithOracle`.
5. Read pinned `Semantics.hs` :600-635 and :678-700; verified every cited line (:607, :612, :620-630, :623, :627, :630, :631-632, :685, :696).
6. Python indent-ownership mapping of all six yaml timeouts to their owning when-blocks (mechanical; output in §0) — independent re-derivation of the round-1 mapping.
7. `git show a7cf7f6bd^:<artifact> | shasum -a 256` → `d8259257…9ebd` (round-1's recorded sha — continuity); `git diff a7cf7f6bd^ a7cf7f6bd -- <artifact>` → one comment-only hunk; `git status` clean for the unit directory (working tree = HEAD).
8. Read the locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` and canonical `FC05-vault-claim-cancel/pascard/vault.pascard` in full; read the style guide `sections/pascard.md` in full (535 lines).
9. Clause-sequence comparison (grep of program/params/purpose/const/type/begin lines) across CU-176, CU-171, CU-205, CU-112; grep of `StartsAtOrAfter(` and `StartsAfter(` across ALL corpus-idiomatic pascard artifacts (const-arg composition found only in CU-171/CU-176; datum-arg form widespread); read CU-205:77,86 and CU-019:37-44 const/shell forms.
10. review-log.jsonl (read-only): w6-r1 verdicts — CU-171 pascard ACCEPT (:766), CU-170 pascard ACCEPT (:761), CU-176 pascard REVISE (:786, this cell's round 1); precedent accepts CU-138 (:340, w2-r1), CU-142 (:661, w4-r2), CU-205 pascard (:403, w2-r2).
11. `grep CC-0176 waves/W6-selection.md` → row present at :39, Apache-2.0.
12. File hygiene: pure ASCII, zero CR bytes; lines >80 cols only at :6, :7 (provenance header) and :182 (4-constructor enum) — no pascard width rule; same-round accepted CU-171 identical in kind.
13. Phase 8 authority grep (LD-P2/P3/P4, PaymentKeyHash literal table) — nothing contradicts the artifact.

## What I did NOT check

- No dune build, no make (forbidden by the ask; the parse binary already existed and ran).
- No other language routes and no sibling-language artifacts of this unit (cabol/adabasic/
  karda/cardalog are separate review cells); SOURCE.md's summaries of those four lanes were
  read only as subject-selection consistency evidence, not credited as proof.
- No corpus code executed (read-only); no network fetch (upstream repo/commit existence
  rests on the local pinned checkout whose sha256 matches the ask).
- coverage.jsonl / units.jsonl / campaign.lock.json not located/read in this tree; accept
  statuses rest on `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` (read-only).
- The Marlowe role-payout-validator architecture claim (gap (4)) is taken from the
  artifact's disclosure plus the driver's `Withdraw:` ops (:323, :335); I did not read the
  Marlowe runtime code to confirm it independently.
- The translator's and reviser's self-reports were not requested and not reconstructed
  (bias control, plan §9); the round-1 reviewer's findings were used only to verify the
  corrections, then the artifact was re-scored from the sources.
- CU-142/CU-170/CU-205/CU-171 internal header texts beyond the lines cited above; their
  ACCEPT status is from the review log.

## Verdict

**ACCEPT** — zero findings across all six rubric classes. The single round-1 finding (F-1)
was applied exactly (comment-only, byte-verified by diff, content verified by independent
mechanical re-derivation of every fence→when-block attribution), and the revision
introduced no new defects (one hunk, header-only; code body untouched). Fidelity of the
expressible subset, surface legality, idiomaticity, honesty, license/provenance, and parse
evidence all verified clean with fresh eyes. a6_confirmed true; the route parses the
artifact clean (exit 0), so the recorded state is `accepted` (plain accept-track), FINAL at
this round.
