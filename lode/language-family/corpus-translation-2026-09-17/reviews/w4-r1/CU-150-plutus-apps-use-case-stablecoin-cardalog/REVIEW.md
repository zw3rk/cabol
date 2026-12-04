# Senior review — W4 r1 — CU-150-plutus-apps-use-case-stablecoin × cardalog

**Verdict: ACCEPT** — accepted-pending-route per A6 (a6_confirmed = true: every
locked-surface form the artifact uses is authority-sanctioned, and the parse
failure is reproduced by this reviewer and logged in the unit's VERIFICATION.md).

- **Unit:** CU-150-plutus-apps-use-case-stablecoin (corpus row CC-0150, DeFi / stablecoin)
- **Language / lane:** cardalog / `w4-cu-0150-cardalog`
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- **Review date:** 2026-09-28 (W4 review round 1, campaign plan T-21)
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.clog`
  — sha256 `a349902c722710b2313645a91853e89a97f655816f0dffa65c337cf61a04cbd5`
  (recomputed, matches the ask)
- **Corpus source:** `repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Stablecoin.hs`
  — sha256 `3569f4eb7b4d023dba310f7cf44bd61fca82522f274b9d87ce0d89f89481273c`
  (recomputed, matches expected; read IN FULL, 445 lines). The header's cross-file
  Oracle.hs citations were verified against the pinned tree (read-only; never executed).

## Checks run (all executed this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on artifact + pinned source → both match the ask's expected
   hashes (values above).
2. Read the pinned source IN FULL (445 lines) and the sibling pinned file
   `plutus-contract/src/Plutus/Contract/Oracle.hs` (lines 95–120, 136–182) —
   corpus tree read-only, never executed.
3. Mechanical parse gate reproduced:
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.clog`
   → **exit 1**, diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.clog:186:50-186:50: invalid character '['`
   — byte-identical to the VERIFICATION.md cardalog entry. Line 186 col 50 is
   the `[` of the `module/2` export list (verified by counting the column) —
   the same locked form whose rejection is the recorded baseline for the locked
   fixture itself (HARNESS.md:74, `1:33 invalid character '['`; fixture
   `test/family/locked_fc01/family_vesting_claim.clog:1` sha256 recomputed
   `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`, matches
   the style guide).
4. Syntax scans on the artifact: no `;`, `->`, `!`, `/*…*/`, no Mercury
   `pred … is …` forms, no `pkh/`, `sha256_eq`, aggregates, `findall/forall/once`
   outside `%` comments (grep sweep, empty); 0 non-ASCII bytes
   (`LC_ALL=C grep -c '[^ -~]'` → 0); 270 lines, file ends on the final period
   of the second clause (`tail`/`od` check); exactly 2 `use_module` lines in
   fixture order.
5. Style authorities read: `sections/cardalog.md` (CLG-01..CLG-19, full), the
   locked fixture (full, 20 lines), `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog`
   (full — the `selected_`/tag-fact idiom the artifact declines, and why),
   Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` LD-D1..LD-D4 text extracted
   and read (LD-D3 sanctions the `:- predicate/argument/determinism` Prolog-shaped
   directives the artifact uses; LD-D1 fixes clause failure as the rejection path).
6. Precedent verification (read, not assumed): CU-117 cardalog artifact (W1,
   full read — same carrier pattern `oracle_info_exceeds/2` clauseless, same
   header conventions, same LD-D3 declarations) and its review-log entry
   (`w1-r1-CU-117-…-cardalog`, verdict ACCEPT, a6_confirmed=true); CU-137
   cardalog (W3-r1 ACCEPT — whole-policy reject-all posture, its LIMITATIONS
   net-relation sentence read); CU-017 cardalog `.clog:52-57` (kept-unselected
   tag fact — the exact posture CLG-17 sanctions and this artifact re-uses);
   CU-019 cardalog (deployment-relation posture — see finding N-3).
7. Campaign-convention surveys (mine, scripted): all 94 cardalog LIMITATIONS
   sections checked for the CLG-17 net-relation sentence and the CLG-12 LD-D3
   note (distribution reported under N-1/N-2); lane-id convention
   (`grep '^% lane:'` over CU-14x `.clog`s → `w4-cu-0141/0142/0145/0146-cardalog`;
   `w4-cu-0150-cardalog` is the consistent W4 form).
8. Source-side verification of every auditable header/limitations claim: the
   constraint inventory (`Constraints.*` occurrences in Stablecoin.hs are exactly
   `mustMintCurrency` at :298 and :304 plus `mustValidateInTimeRange` at :305 —
   read from the full source), `isFinal _ = False` at :365 (grep-pinned), the
   Oracle.hs ranges (Observation = value-then-time ~:96-101; SignedMessage =
   signature/hash/datum ~:111-117; `checkSignature`→`verifyEd25519Signature`
   ~:138-153; `checkHashConstraints`→`mustIncludeDatumInTxWithHash` ~:156-170;
   `verifySignedMessageConstraints` ~:171-182), and every Stablecoin.hs line
   citation in the artifact header (144-150, 155-162, 167-190, 193-203, 207-243,
   246-250, 252-260, 263-267, 271-282, 284-314, 332-349, 361-365, 367-372,
   374-380, 382-399, 403-429, 436, 441, 443, 444) — all accurate.
9. Companions audited: SOURCE.md, LIMITATIONS.md, VERIFICATION.md (full reads).

## Six rubric classes

### 1. Fidelity (blocking) — pass

- **Subject/purpose:** the source file compiles exactly one on-chain script —
  `typedValidator` (:367-372), a V2 spending state-machine validator over the
  bank-state UTXO; the minting half is the plutus-script-utils *library*
  forwarder (`V2.forwardingMintingPolicyHash`, imported :99, stored as a datum
  field :149/:161 — no minting policy is defined in this file, verified on the
  full read). The artifact's `purpose: spending` (`.clog:8`) with the forwarding
  rationale in the header (`.clog:36-48`) is therefore not a purpose swap but
  the correct single-purpose reading, honestly recorded (A9).
- **Both source legs present:** MintStablecoin (:293-298) and MintReserveCoin
  (:299-304) are two clauses (`.clog:237-249`, `.clog:258-270`). The heads
  coincide because `Input` is a single constructor whose SCAction tag is nested
  in field 0 — `tx_redeemer_constr/1` reads only the top-level tag (constantly
  0), the attested FC05/FC06 reading, so no clause can discriminate the legs
  (`.clog:50-63`, CLG-15). Spelling the FC05 `selected_` idiom would select
  BOTH legs on the constant wrapper tag — a false discriminator; declining it
  is correct, and the SCAction tags 0/1 are kept as unselected facts in source
  declaration order (`.clog:224-225`, source :443) — the CU-017 kept-tag
  posture verified at `CU-017…clog:52-57`.
- **Datum ABI:** `bank_state/4` mirrors BankState in source field order
  (reserves, stablecoins, reservecoins, minting-policy hash; source :144-150),
  all four as named ignores because every consumer is gapped (`.clog:242-245`,
  CLG-05/LD-D1 — schema validates ignored positions completely).
- **Every inexpressible leg recorded, none silently simplified:** oracle
  verification (:290, :312; Oracle.hs checkSignature/checkHashConstraints —
  verified), the `mustValidateInTimeRange (Interval.from obsTime)` fence (:305,
  inclusive per CLG-16's family but bound is signed-message payload, unreachable),
  the Rational fee/price/liabilities/equity/min-max-reserve math (:167-190,
  :207-260), the state update + `mustMintCurrency` mints (:295-304, :298, :304)
  and continuation value (:271-276 applied at :281), and the post-state guard
  `checkValidState` (:332-349 via `isValidState` :328-330 at :313) — each is a
  LIMITATIONS cardalog bullet or header record, each rides a declared
  clauseless carrier (`oracle_rate_verified/1`, `stablecoin_mint_settled/1`,
  `reservecoin_mint_settled/1`, `new_state_invariants_held/1`, `.clog:211-222`).
  Notably the artifact correctly declines to spell the non-negativity/band
  checks over the SPENT state's fields — the source checks the computed NEW
  state only (:313); checking the old state would enforce a different policy
  (`.clog:102-115`). That is the right fidelity call, not a dodge.
- **Deployment parameters** (the `Stablecoin` record :193-203, lifted :436,
  applied :369): not relocated into the datum (BankState is rewritten by every
  transition — relocation would make deployment parameters transition-writable,
  a trust-model change) and no literal fabricated; recorded at `.clog:127-140`
  and in LIMITATIONS. Consistent with accepted CU-117's posture of not
  declaring schemas whose only consumers are gapped legs.
- **Net acceptance relation:** the header claims "stronger than the source —
  every carrier has no facts … nothing is accepted where the source rejects"
  (`.clog:117-125`). I verified this independently: all four carriers are
  declared with zero defining clauses (verified by reading the whole 270-line
  file — the only facts are the two tag facts), so both entry clauses fail on
  every context: acceptance set empty, a strict subset of the source's. The
  claim is true. CLG-17(b) fail-closed is the faithful posture here: head-only
  acceptance would authorize draining the reserves-bearing state UTXO with no
  oracle proof, no mint, no state update, no invariants.
- **Off-chain scope** (initialState :155-162, stableCoins/reserveCoins :317-326,
  machineClient :374-380, schema/error :382-399, endpoints :403-409,
  checkTransition :413-429) dropped and recorded — correct, no on-chain
  counterpart. `isFinal _ = False` (:365) disclosed as nothing-to-translate.

### 2. Surface legality (blocking) — pass

Every non-comment form is sanctioned: `:- module/2` with export list
(fixture:1), `use_module(cardano_plutus_v3)` + `use_module(stablecoin_state_v1)`
in fixture order (fixture:2-3; the per-contract datum module is the CLG-15
named-import stratum, pending resolvable products, recorded in LIMITATIONS),
`:- plutus(v3)` (fixture:5), `:- export_validator(stablecoin_step/1)`
(fixture:6), `:- predicate/2` + `:- argument/3` + `:- determinism/2` directives
(LD-D3, authority-sanctioned supplemental — text extracted and read this
session), integer tag facts (FC05 dispatch `claim_tag(0).` etc.), the nested
head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(bank_state(…))))`
(fixture:10-17 shape), conjunction bodies, final periods, percent comments only
(CLG-01). No `traversal_bound/2` — correct omission: no enumeration goal exists
(no `tx_signer/2` or output scan), and LD-D2 makes an unused bound a located
error; the omission is explicitly reasoned (`.clog:148-150`). No minting forms
are used, so the known v3-pragma-plus-FC04-mint-forms grammar failure does not
apply. No cross-language leakage (sweep under check 4 was empty).

### 3. Idiomaticity (quality) — pass

Reads like the accepted cardalog line: module name `cu150_plutus_apps_use_case_stablecoin`
(CU-117's `cu117_…` convention), entry name `stablecoin_step/1` policy-descriptive
(the source's own on-chain step function), carrier names descriptive, header
structure and declaration layout mirror CU-117 nearly form-for-form, source line
citations throughout. The identical-head two-clause shape is forced by the
nested-tag gap and is transparently commented (`.clog:251-257`). No idiomaticity
finding. Two non-blocking consistency notes below (N-1, N-2).

### 4. Honesty (blocking) — pass

Every claim I could test held: provenance hashes recomputed and matching; the
VERIFICATION.md cardalog diagnostic byte-identical to my own run; the "grepped
over the source this session" constraint-inventory claim true (check 8); all
Oracle.hs and Stablecoin.hs line citations accurate; the `tx_redeemer_constr/1`
top-level-tag reading matches the attested FC05/FC06 idiom and the locked
surface census; the net-relation claim independently verified true (class 1).
No overstated fidelity, no missing limitation entry for any policy leg, no
fabricated verification data. One citation-precision nit recorded as N-3
(non-blocking): the header cites "the CU-019/CU-137/CU-142/CU-145 no-call-site
posture" for declaring no deployment relations, but CU-019's `factory_owner/1`
does have a call site (`CU-019…clog:95`) — CU-019 is the CLG-19.3 DO for the
*clauseless deployment fact*, not for no-declaration. The decision itself is
supported directly by accepted CU-117 (PublishParams "not declared as a schema;
its only consumer is the gapped oracle leg") and by CU-137's accepted
no-parameter-declaration reject-all cell, so the posture stands on accepted
precedent regardless of the mislabelled citation.

### 5. License/provenance (blocking) — pass

Header block complete: unit id, corpus row CC-0150, repo, pin
`dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`, path, source sha256 (verified),
license Apache-2.0 (matches the corpus row; no GPL/AGPL exposure, A8), base
commit `2c2700dcc…` (matches campaign pin), date 2026-09-28, lane
`w4-cu-0150-cardalog` (matches the W4 lane-id convention verified across
CU-141/142/145/146), purpose spending, reviewer `queued` — correct for a
round-1 artifact (the queued-plus-reviewer-id form is for later rounds).
SOURCE.md agrees on every field.

### 6. Parse evidence (blocking) — pass

VERIFICATION.md records the cardalog gate (command via
`_build/install/default/bin/cardalog`, exit 1, mechanical state
`parse-rejected-route-prelock`, full first diagnostic). I re-ran the exact
binary on the exact path and got exit 1 with the byte-identical diagnostic
(check 3). The rejected form is the sanctioned `module/2` export-list bracket —
the same rejection the locked fixture itself suffers at the baseline
(HARNESS.md:74). A5 and A6 are both satisfied; no unlogged failure.

## Non-blocking notes (for the controller's record; no revise round required)

- **N-1** The cardalog section of LIMITATIONS.md omits the CLG-17
  net-acceptance-relation sentence, while the unit's four sibling sections
  (cabol :18, pascard :32, adabasic :50, karda :59) carry it. The sentence IS
  present and correct in the artifact header (`.clog:117-125`). Campaign
  practice is split: accepted CU-117/CU-137 carry it in LIMITATIONS, while
  accepted CU-019/CU-041/CU-112 (the style guide's own ACCEPT citations at
  CLG-16/CLG-19.3) carry it nowhere at all (verified by scripted survey of all
  94 cardalog sections plus artifact greps). Within that accepted distribution
  this is a consistency note, not a deviation requiring revision.
- **N-2** Same placement note for the CLG-12 LD-D3 "authority-sanctioned
  supplemental, not fixture-attested" remark: present in the artifact header
  (`.clog:177-179`), absent from the LIMITATIONS cardalog section (CU-117's
  LIMITATIONS carries it; ~40 of 94 sections do). Same non-blocking status.
- **N-3** The CU-019 citation imprecision described under class 4. If a future
  revise lane touches this artifact for other reasons, relabel that citation to
  CU-117/CU-137; on its own it changes nothing.

## What I did NOT check

- No `dune build` / `make` (ask law); `_build/install/default/bin/cardalog` was
  used as found and ran. No other cardalog subcommand was run (`check` is the
  gate the ask names).
- Did not execute any corpus code; corpus tree touched read-only.
- The other four language artifacts of this unit (cabol/pascard/adabasic/karda)
  and their VERIFICATION.md entries — out of scope for this ask; only the
  cardalog gate was named for reproduction.
- The translator's self-report is not in the repo and was neither requested nor
  reconstructed (bias control, plan §9); SOURCE.md/LIMITATIONS.md were treated
  as controller-assembled claims under audit, and none was credited as proof.
- Could not independently pin the `PlutusTx.Ratio` on-chain serialization or
  the `unstableMakeIsData` newtype encoding (BC/SC/RC bare integer vs wrapped
  constr): plutus-tx is not in the pinned corpus tree. The artifact's own
  LIMITATIONS flags the same uncertainty and correctly notes it is immaterial
  here — all four BankState fields are schema-checked named ignores consumed
  by nothing. I agree it is immaterial to this artifact's policy.
- Did not verify the future resolvability of `stablecoin_state_v1` /
  `cardano_plutus_v3` as product schema libraries (no product build exists at
  the base commit) — that is the recorded A6 pending-route condition itself,
  not something a review can retire.
