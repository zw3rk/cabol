# T-31 final independent senior review — cross-language story consistency (leg: consistency)

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md).
- **Date:** 2026-09-30. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c36f`
  (recorded pins all read `…c1dbac81fb2b9c91c36f`; working tree at final HEAD past base,
  per the ask's HEAD-binaries instruction).
- **Task:** T-31 closure review, consistency leg — three units spanning the campaign:
  CU-232 (W6), CU-031 (W1), CU-214 (W5). For each: all five artifacts + unit docs read;
  purpose token, net-acceptance directions, posture/subject selection, and capability-gap
  coverage checked across languages.
- **Verdict: REVISE** — two findings (F-1 CU-214, F-2 CU-031), both remediable by
  controller-owned reconciliation records (or, for F-1's sharpest half, a re-render);
  no honesty fabrication found anywhere, and CU-232 is clean.

## 0. What was read and run (all this session)

- 15 artifacts: `examples/corpus-idiomatic/cardano-2026-08-29/{CU-232-purus-example-contracts,CU-031-cardano-foundation-template-simple-walle,CU-214-reward-governance-votes}/<unit>.{cabol,pascard,abas,karda,clog}` — full reads.
- 9 unit docs: each unit's `SOURCE.md`, `VERIFICATION.md`, `LIMITATIONS.md` — full reads.
- Rubric `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` and the
  style-guide posture/subject/parameter rules: ABA-22/23/24 (STYLE-GUIDE.md:374-421),
  CBL-28/29/30 (:755-799), CLG-17/18/19 (:1194-1247), KRD-17/18/19 (:1543-1588),
  PAS-19/20/21 (:2075-2127).
- The three pinned sources, read in full from the read-only corpus (never executed):
  `repositories/mlabs-haskell/purus/f4d50126eccc/tests/purus/passing/CoreFn/Validator/Validator.purs`,
  `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-wallet/onchain/aiken/validators/funds.ak`,
  `repositories/HarmonicLabs/reward-gov-votes/84b7c677d4c7/src/index.pebble`.
- Prior reviews as context only (no credit taken): w1-r1 CU-031 (cabol/pascard/adabasic/
  karda/cardalog), w5-r1 + w5-r2 CU-214 cardalog, w6-r1 CU-232 (all five);
  `corpus-idiomatic/cardano-2026-08-29/STATUS.md`; `coverage.jsonl`; `dispositions.jsonl`
  (113 records); `reviews/dispositions-t27/`.

Checks executed:

1. **Parse-state reproduction at HEAD (15/15).** Invoked the HEAD binaries directly
   (never `dune exec`, never a build): `_build/install/default/bin/{cabol,pascard,adabasic}`
   `parse <artifact>` and `_build/install/default/bin/{karda,cardalog}` `check <artifact>`.
   Every exit and every diagnostic position matches the unit `VERIFICATION.md` records:
   pascard exit 0 parsed-clean (all three units: `name: PurusExampleContracts` /
   `CardanoFoundationTemplateSimpleWallet` / `RewardGovernanceVotes`); cabol exit 1 at
   138:36 / 111:36 / 193:36; adabasic exit 1 `[ABAS-E2101]` at 61:1 / 70:1 / 85:1; karda
   exit 1 `unexpected character` line 1 col 1 (all three); cardalog exit 1
   `CLOG-LC2-E-PARSE` at 95:42 / 64:59 / 151:42. No mismatches — consistent with the
   T-30 closure matrix claim (STATUS.md:354-356).
2. **Artifact integrity.** `shasum -a 256` of all 15 artifacts vs `coverage.jsonl`
   `artifact_sha256`: 15/15 MATCH.
3. **Source integrity.** `shasum -a 256` of the three pinned corpus sources vs SOURCE.md
   pins: `c11d9354…80b7d` (Validator.purs), `1bd109ca…9f019` (funds.ak),
   `6871382b…a4a00` (index.pebble) — 3/3 MATCH. The same sha256 is carried identically
   in all five artifact headers of each unit.
4. **Purpose-token consistency.** `purpose:` compared across all 15 headers: `spending`
   ×15. CU-214 adabasic annotates `spending (dual spend entries; rendered as redeemer
   selection)` (.abas:8), disclosed also in SOURCE.md:32 — consistent, not a divergence.
5. **Net-acceptance / posture / gap matrices** — per unit below, each claim re-derived
   against the artifact text and the source.

## 1. CU-232-purus-example-contracts (W6) — CONSISTENT (no finding)

Source ground truth (Validator.purs:39-53): one signer leg, `anyList (equalsPKH pkh)
signatories`, `pkh = PubKeyHash (Builtin.encodeUtf8 "woop")` (:53), datum/redeemer `_ _`
(:42), commented-out block :6-38.

- **Purpose:** `spending` ×5, each disclosing the inference from the three-positional
  BuiltinData entry shape (.cabol:32-39 citing CU-111; .pascard:32-34, .karda:32-34,
  .clog:27-30, .abas:19-21 citing CU-148). Same conclusion, inference disclosed in all
  five (citation spread noted as N-1, non-blocking).
- **Subject:** the single signer leg in all five; W6 r1 reviewers independently confirmed
  unit-consistency (w6-r1 adabasic REVIEW.md:52 "ABA-23 subject consistency holds";
  cabol :217 "CBL-29's subject-consistency requirement is satisfied"; karda :72
  "unit-consistent").
- **Key-carrier divergence — disclosed and reconciled.** cabol: `WS-PKH PIC X(28)
  VALUE SPACES` deployment placeholder, datum relocation explicitly rejected with
  reasoning (.cabol:62-80); pascard: 56-zero const `owner` (PAS-21(3)) with datum
  relocation rejected as policy-changing (.pascard:36-47); adabasic: key relocated into
  datum `RequiredSigner` (ABA-24(3), .abas:36-50); karda: datum field `owner`
  (KRD-19(3), .karda:45-61); cardalog: 56-zero `pkh(...)` placeholder (CLG-19.3 carve-out
  explained, .clog:32-49). Crucially, the split is cross-referenced *between* siblings
  (.clog:41-49 names both the pascard and adabasic dispositions and why cardalog follows
  pascard) and reconciled in LIMITATIONS (karda :50 "Unit posture note for the controller
  (KRD-18): … the key carrier differs by language law … each discloses its own
  trust-model change"; cardalog :60). This is language-law-forced (adabasic/karda have no
  key-literal spelling at all, STYLE-GUIDE ABA-24(3)/KRD-19(3); pascard/cardalog do) —
  the acceptable kind of divergence.
- **Net-acceptance directions:** cabol "neither weaker nor stronger as shipped … both
  accept nothing on real-ledger inputs; disjoint in hand-built Data; filled with a real
  key K, weaker" (.cabol:88-102, LIMITATIONS :11); pascard/cardalog "neither weaker nor
  stronger modulo the disclosed placeholder key" (.pascard:61-68, .clog:77-85);
  adabasic/karda "neither weaker nor stronger … accept sets do not coincide and neither
  contains the other" (.abas:44-48, .karda:81-92). No pairwise contradiction: each
  describes its own artifact accurately, the placeholder-vs-relocation instantiation
  difference is disclosed in each, and cabol's extra "weaker when filled" clause is a
  state the others' carriers do not have. Posture: all five fail-closed on the signature
  leg — one story.
- **Gap coverage:** all five record the same source constructs — named helpers /
  where-bindings with no surface form (.cabol:48-50 + LIMITATIONS :13; .pascard:49-53 +
  LIMITATIONS :20; .abas LIMITATIONS :32; .karda LIMITATIONS :46; .clog:64-68 +
  LIMITATIONS :55), deserialize/destructure subsumption (each), the 4-byte "woop"
  unspellability (.cabol:63-75,104-112; .pascard:36-44; .abas:48-50 + LIMITATIONS :31;
  .karda:56-61; .clog:32-45), and the commented-out block :6-38 untranslated (all five).
  No construct is silent in one language and recorded in its siblings.

## 2. CU-031-cardano-foundation-template-simple-walle (W1) — FINDING F-2

Source ground truth (funds.ak): two redeemer paths; ExecuteTx :34-71 (intent-input
selection :35-36, inline datum decode :37-38, marker re-bind :41-48, exact payment
:49-67, burn :62-63, owner co-signature :67-70); Withdraw :75 unconditional owner sweep;
`else(_) fail` :79-81; params owner/wallet_script_hash :20; datum `_datum_opt` ignored
:22.

- **Purpose:** `spending` ×5 — consistent. Subject: funds.ak in all five (the row's
  pinned source-path); each artifact's description of the source matches the file byte
  for byte. Sibling validators intent.ak/wallet.ak consistently out of scope
  (adabasic LIMITATIONS :18; cabol banner :20-21).
- **Gap coverage:** consistent. The five inexpressible ExecuteTx legs are recorded in
  every language (cabol banner :62-80 + LIMITATIONS :27-31; pascard LIMITATIONS :73-76;
  adabasic LIMITATIONS :9-13; karda header deviations 2-3 + LIMITATIONS :59-63; cardalog
  header :43-56 + LIMITATIONS :41-46). PasCard's exact-payment surrogate
  (`ValuePaidToAtLeast`, overpayment accepted) is disclosed as a weakening
  (.pascard:16-19, LIMITATIONS :77) where the others record a pure gap — a disclosed
  divergence of treatment, not a silence.
- **Net-acceptance directions — no contradiction, but granularity and posture diverge.**
  cabol: ExecuteTx arm keyed fail-closed, "strictly stronger than the source" (.cabol:62-87,
  LIMITATIONS :32). adabasic: per-redeemer ExecuteTx weaker / Withdraw stronger;
  whole-contract equal modulo datum presence (.abas:53-60, LIMITATIONS :17). karda:
  existential-over-redeemers "neither weaker nor stronger" (.karda:77-86, LIMITATIONS :66).
  pascard: "neither" via added datum shape vs dropped intent constraints (.pascard:40-45,
  LIMITATIONS :82). cardalog: "weaker than the source" scoped per-leg in the same sentence
  (.clog:58-62; LIMITATIONS :47 scopes it "on the ExecuteTx leg"). I re-derived each:
  all five are true at their stated granularity (the w1-r1 cabol reviewer's O-6 reached
  the same conclusion and called a canonical-granularity convention an integration-gate
  wording pass, w1-r1 CU-031-cabol REVIEW.md:111-113). So: no *silent* contradiction.
- **F-2 (blocking for this leg): the ExecuteTx posture split was never reconciled at unit
  level, and neither was the owner-carrier split.** The same source arm is rendered with
  materially opposite acceptance behavior: cabol's Constr-0 arm always rejects
  (.cabol:149-157 — `VALIDATE SIGNATURE` then unconditional `REJECT BECAUSE "EXECUTE
  CONTINUATION CANNOT BE VERIFIED"`, CBL-28(b)), while pascard/adabasic/karda/cardalog
  accept on the owner signature alone (.pascard:71-75; .abas:77-86; .karda:91-94;
  .clog:108-117 clause 1). Likewise the owner parameter travels as a deployment
  placeholder in cabol (`WS-OWNER … VALUE SPACES`, .cabol:39-45,105) and cardalog
  (`funds_owner/1` clauseless deployment relation, relocation declined as policy-changing,
  .clog:25-36) but as a datum field in pascard/adabasic/karda (.pascard:20-26;
  .abas:43-51; .karda:58-68) — each side disclosing its own reasoning (cabol and cardalog
  both argue relocation "would add a shape constraint the source lacks"; the three
  relocating languages disclose the same shape-addition as their trust-model change).
  Every individual disclosure is present and accurate; what is missing is the controller's
  unit-level reconciliation that each language's rule text prescribes ("keep the choice
  consistent across the unit's languages (the controller reconciles per unit)",
  STYLE-GUIDE.md:400-401/777-778/1222-1223/1566-1567/2101-2102) and that the campaign
  performed for CU-232 (LIMITATIONS karda :50, cardalog :60). No W1 review flagged the
  posture split (w1-r1 cabol O-6 covers only net-relation granularity), and no
  STATUS.md/coverage.jsonl/LIMITATIONS record reconciles it. At closure the unit tells
  two ExecuteTx policy stories (accept-nothing vs owner-accepts) with the divergence
  disclosed only per-cell.
  **Exact correction (controller-owned, no artifact bytes need change):** add the unit
  reconciliation note to CU-031's LIMITATIONS.md (controller-assembled document, plan
  A2/A10) stating that the ExecuteTx rung split (CBL-28(b) fail-closed in cabol vs
  rung-(a) owner-root acceptance in pascard/adabasic/karda/cardalog) and the owner-carrier
  split (placeholder in cabol/cardalog vs datum relocation in pascard/adabasic/karda) are
  endorsed as reviewer-sanctioned discretionary per-ladder choices — or order
  harmonization. Record the same in STATUS.md's W1 section. (If harmonization is chosen
  instead, the fail-closed direction is the one consistent with CU-214's four-language
  majority and with cabol's CBL-28(b) reasoning; that is a controller decision to make
  explicitly, not silently.)

## 3. CU-214-reward-governance-votes (W5) — FINDING F-1 (the verdict driver)

Source ground truth (index.pebble, 26 lines): params :4-6; `spend rewardVote()` :8-16 —
Some(Voter) datum :11, votes double lookup :14-15; `spend recoverExpired()` :18-24 —
finite strict fence :21, exactly one output :22, owner credential pin :23.

- **Purpose:** `spending` ×5; adabasic's "dual spend entries; rendered as redeemer
  selection" (.abas:8) is a disclosed rendering note, mirrored in SOURCE.md:32. Consistent.
- **Subject/ABI:** both endpoints rendered in all five; redeemer tags Constr 0/1 pinned
  by the repo's drivers in all five. Consistent. The one-tick open-lower-bound divergence
  class is disclosed identically in all five (.cabol:112-115; .pascard:61-68;
  .abas:60-66; .karda:52-56; .clog:104-106) — a model of consistent divergence
  disclosure.
- **Parameter dispositions — disclosed spread.** cabol: expiry VALUE 0 / ownerPkh VALUE
  SPACES placeholders, govActionId undeclared per the no-consumer law (.cabol:31-52);
  cardalog: clauseless `expiry/1`/`owner_pkh/1`, govActionId no call site (.clog:30-47);
  pascard: expiry/ownerPkh relocated into datum, govActionId not carried as a recorded
  gap (.pascard:26-36); adabasic/karda: all three relocated as datum fields
  (.abas:36-47; .karda:93-106). Each is within its language's relocation/placeholder
  rules and disclosed; the cabol/cardalog "declined relocation" reasoning (datum wire
  shape pinned by the repo's own drivers) vs the relocating languages' CU-212-consequence
  disclosures (drivers' own funding datums no longer decode) are both on the record.
  Acceptable divergence (N-3).
- **Gap coverage:** consistent. The votes-map double lookup is recorded in all five
  (.cabol:82-92; .pascard:37-55; .abas:49-55; .karda:72-78; .clog:68-89); the
  output-count and owner-payout legs are recorded as gaps in cabol/pascard/adabasic/karda
  and are *expressed* (count ≤ 1 + owner payee) in cardalog (.clog:107-119) — a
  surface-expressiveness difference, disclosed. No silent gap.
- **F-1 (blocking for this leg): the unit ships two opposite policy stories on the same
  gapped legs, and the controller reconciliation that the review chain explicitly left
  open (O-2) was never recorded through closure.**
  - *rewardVote leg:* cabol fail-closes ("Accepting would pay a reward with no on-chain
    vote evidence, so every claim rejects", .cabol:80-92, REJECT :254-255, CBL-28(b));
    pascard fail-closes on the unclaimable const ("accepting without it would authorize
    claiming the reward without voting: the branch fails closed (PAS-19(b)…)", .pascard:48-55,
    LIMITATIONS :21); adabasic fail-closes (ABA-22 rung b, .abas:49-55, 97-101);
    karda fail-closes (KRD-17(b), 0b, .karda:108-113). Cardalog **accepts**: the reward
    clause is tag-gate + present-datum only (`reward_votes_spend(… just(_ExpectedVoter)) :-
    selected_reward_vote(Action).`, .clog:201-208), its header labels this "CLG-17(a)
    expressible subset" (.clog:68), and its own net sentence concedes the consequence:
    "Unauthenticated movement of the lock is impossible in the source only via the
    votes/expiry/output checks — of which the recover leg's three survive here and the
    reward leg's single check does not" (.clog:133-135); LIMITATIONS :63 records "any
    datum-bearing reward-tagged spend passes". Since the deployment relations are
    clauseless as shipped, this fail-open reward claim is the artifact's *only* accepting
    path pre-deployment (.clog:158-179, LIMITATIONS :68).
  - *recoverExpired output legs:* cabol fail-closes on the count gap (.cabol:93-102,
    283-290); adabasic fail-closes ("accepting would let anyone sweep the expired deposit
    to any address", .abas:66-73); karda fail-closes with an explicit unsoundness argument
    for the accepting alternative (.karda:62-70). PasCard **fails open**: "The recover
    residual is therefore fail-open in its output class after expiry" (.pascard:68-77,
    LIMITATIONS :24) — after expiry it accepts any decode-compatible spend with no owner
    or output-shape evidence. (Cardalog expresses both legs exactly, .clog:107-119 — no
    issue there.)
  - *Net-acceptance directions:* cabol/adabasic/karda "strictly stronger … accepts
    nothing" (.cabol:129-134; .abas:75-82; .karda:111-113) vs pascard "neither weaker
    nor stronger overall" (.pascard:80-86) vs cardalog "weaker — a strict superset"
    (.clog:125-135). Each is accurate for its own artifact (cardalog's superset claim is
    scoped to the deployment-instantiated program, with as-shipped recover
    unsatisfiability disclosed, .clog:42-44 — verified by the w5-r1 reviewer and by me);
    the directions diverge because the artifacts diverge, which is exactly the
    two-policy-story pattern the campaign's own near-miss record names (CU-032,
    "individually disclosed, but the unit told two policy stories", STYLE-GUIDE.md:401-405
    and parallels at :779-782/:1223-1227/:1567-1572/:2103-2107).
  - *Adjudication trail:* w5-r1 CU-214-cardalog O-2 flagged precisely this
    (reviews/w5-r1/CU-214-reward-governance-votes-cardalog/REVIEW.md:123-133: "the
    controller should reconcile the unit's two policy stories (pilot-t17 §4b thread (b)
    concern) when recording coverage", following the CU-107 w3-r1 controller-owned
    precedent); w5-r2 carried it open (reviews/w5-r2/…/REVIEW.md:255-256, 279-280
    "O-2 unit posture reconciliation across the five languages … remains open for the
    controller"). I searched every controller record for the reconciliation:
    STATUS.md (zero CU-214 mentions; the W5 notes at STATUS.md:233 flag posture ladders
    only for CU-027/028), coverage.jsonl (five accepted rows, no posture note),
    dispositions.jsonl (no CU-214 record), reviews/dispositions-t27/ (CU-214 appears
    only in the duplicate-class review), and the unit's controller-assembled
    LIMITATIONS.md (per-language sections only; no reconciliation sentence, unlike
    CU-232's). The reconciliation was never performed. Coverage was recorded
    (gate_verdict OK ×5) without it, so the open item died silently between W5 and
    closure — at the final gate before user acceptance, that is an unreconciled
    cross-language contradiction in the shipped story.
  - *Why this cannot rest on language law (unlike CU-232's carrier split):* CLG-17(b)
    provides cardalog a fail-closed form for exactly this case ("a clause head no
    admissible context matches … when the leg cannot be expressed and accepting would
    authorize unverified state transitions", STYLE-GUIDE.md:1197-1203, with the CU-017
    tag-fact ladder as the DO shape), and PAS-19(b) provides pascard one ("guard every
    accepting path with the evidence the source demands" — the very
    `require … unclaimable` idiom its rewardVote arm already uses, .pascard:113-115).
    Both languages chose rung (a) where four siblings judged rung (b) mandatory on the
    same leg. The per-artifact reviews accepted those choices per the CU-107 precedent
    (posture reconciliation is controller-owned, not a per-artifact finding) — which is
    precisely why the missing controller reconciliation is the defect here.
  **Exact correction:** the controller performs and records the owed O-2 unit
  reconciliation for CU-214 before user acceptance: either (a) a unit reconciliation
  note in CU-214's LIMITATIONS.md + STATUS.md that explicitly endorses the split — naming
  the rewardVote leg (cardalog fail-open vs four fail-closed) and the recoverExpired
  residual (pascard fail-open vs three fail-closed) and accepting the liveness/security
  trade-off on the record — or (b) a revise order bringing the cardalog rewardVote clause
  and the pascard recoverExpired arm to the fail-closed rung their own ladders spell for
  "accepting would authorize unverified state transitions". Option (b) is the
  story-consistent one; option (a) is only honest if the user-facing closure record
  actually names the split. Doing neither — the current state — leaves the campaign's
  final registry asserting one reviewed unit where in fact one language pays rewards
  without vote evidence and another sweeps expired deposits without owner evidence,
  while the other three accept nothing.

## 4. Non-blocking notes (recorded for the controller)

- **N-1 (CU-232):** purpose-inference precedent citation spread — cabol cites CU-111
  (.cabol:36), the other four cite CU-148 (.pascard:32-34, .abas:19-21 — inference
  implied, .karda:32-34, .clog:27-30). Same conclusion, both disclosed; harmonizing the
  citation is optional polish.
- **N-2 (CU-232):** adabasic's "the two coincide when the datum carries the source's own
  key" (.abas:47-48) is a vacuous counterfactual by its own parenthetical (:48-50, the
  source key is not a well-formed 28-byte hash), which karda states outright ("no datum
  on this surface can name it", .karda:60-61, LIMITATIONS :43). Both disclose the
  underlying fact; a one-line LIMITATIONS clarification in the adabasic section would
  remove the apparent friction.
- **N-3 (CU-214, CU-031):** parameter-disposition spreads (CU-214 govActionId: undeclared
  / not-carried / relocated-by-language; CU-031 wallet_script_hash: placeholder vs
  dropped-as-dead) are each within their language's rules and disclosed per-cell;
  folding them into the F-1/F-2 reconciliation sentences would make the unit records
  self-contained.
- **N-4 (CU-031):** net-relation granularity spread across the five sections — already
  ruled a non-defect wording item by w1-r1 O-6; recorded here so the closure record
  carries it.

## 5. Honesty audit of the controller-assembled records (bias control)

SOURCE.md/VERIFICATION.md/LIMITATIONS.md claims were audited against reality, not
credited: all 15 parse states reproduced at HEAD with identical diagnostics (§0.1); all
15 artifact hashes match coverage.jsonl (§0.2); all 3 source hashes match the pinned
corpus (§0.3); every net-acceptance sentence re-derived against artifact text and source
(§§1-3) — none overstates. The one place the assembled record falls short of reality is
the missing CU-214/CU-031 unit reconciliations (F-1/F-2): the per-language sections are
faithful, but the unit-level story the registry implies ("one reviewed unit") does not
exist for the posture axis.
