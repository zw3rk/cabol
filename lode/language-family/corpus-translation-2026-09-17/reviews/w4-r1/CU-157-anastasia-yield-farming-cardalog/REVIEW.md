# VERDICT: ACCEPT (accepted-pending-route) — CU-157-anastasia-yield-farming × cardalog (W4 review round 1)

- reviewer: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md);
  date 2026-09-28; W4 review round 1 (campaign plan T-21).
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (artifact header `:9`, SOURCE.md:11, VERIFICATION.md:4).
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.clog`
  sha256 `f06c4d967bbc629142a0df9044292693664b2aeeb02e674afb6d0ec20ca9a44d` — **verified by
  my own `shasum -a 256` this session**, equals the dispatch value.
- corpus source of record: `src/YieldFarming.hs` at Anastasia-Labs/yieldfarming
  `ec10ce6bbf1c20338c6b786555319aa51fb042e4`, sha256
  `e088f24e9b0371e74405c21b303eb328b3789bc03225364014e77397c998db08` — read **in full**
  (189 lines) and hash-verified by my own run; equals the manifest row CF-0002203 sha256
  (`manifest/contract-files.jsonl:2203`) and the artifact header `:6`. Row CC-0157, category
  Yield farming / rewards, license **MIT** (verified against the pinned repo's `LICENSE`
  file, first line "MIT License"; the manifest's license field for CC-0157 is empty, so the
  repo file is the ground truth).
- verdict: **ACCEPT**, coverage **accepted-pending-route** — zero blocking findings in all
  six rubric classes; the parse route rejects the sanctioned locked `module/2` export-list
  form and the failure is reproduced by me and byte-identical to VERIFICATION.md (§6) →
  a6_confirmed **true**.
- bias control: I never saw the translator's self-report (none requested, none
  reconstructed). SOURCE.md/LIMITATIONS.md are controller-assembled from it; every testable
  claim in them was audited against the source, the corpus manifest, prior-wave artifacts
  and the authorities; none credited as proof.

---

## 1. Fidelity (class 1, blocking) — PASS

The whole on-chain policy of `YieldFarming.hs` is `pvalidateYieldFarmW` (183-189) →
`pvalidateYieldFarm` (177-182) dispatching three redeemer legs, plus the datum/redeemer
wire shapes. I traced every leg against the artifact:

| Source | Artifact | Disposition |
|---|---|---|
| Datum `YieldFarmingDatum [owner Address, lpCS, lpTN]`, Constr 0 (49-56) | head `just(yield_farming_datum(Owner, _LpCs, _LpTn))`, 3 fields in source order; stand-in module `yield_farming_datum_v1` (A6/CLG-15, header 106-108) | expressible; owner coarsened Address→payment_key_hash per the accepted CU-017 convention — exact, because both legs that read owner reduce it to its pubkey credential (133, 150-152) and script-credential datums reject on both sides (source: single-case pmatch/perror; surface: not representable). Disclosed header 28-35, LIMITATIONS:80 |
| Redeemer wire indices Terminate 0 / HarvestRewards 1 / AddRewards 2 (makeIsDataIndexed 86-91) | facts `terminate_tag(0). harvest_tag(1). add_rewards_tag(2).` (161-163) | exact — verified against source 86-91 |
| Terminate (129-134): owner pubkey credential's key hash ∈ signatories; script credential → perror | clause 1 (183-191): `selected_terminate(Action), tx_signer(TxInfo, Owner)` | exact on the surface's datum domain; "equal" claim (LIMITATIONS:87) is precisely scoped and accurate |
| Harvest (136-154): signedByOwner (149-152) ∧ correctOutput (ownOutput at outputs[ownIndex] same address, byte-identical raw datum; 144-145, 153) | clause 2 (198-206): signer conjunct only via `tx_signer/2` | expressible-subset rung CLG-17(a); the correctOutput conjunct is a recorded gap (header 37-50, clause comment 193-197, LIMITATIONS:76). Weakening is genuinely bounded by the Terminate class: the source's Terminate admits owner-signed spends with no output constraints at all, so the dropped conjunct grants no spending authority the owner does not already hold — I checked the source has no other constraint on Terminate (129-134). Non-constr redeemer and non-signer paths reject on both sides |
| AddRewards (156-175): correctIdx (171) ∧ hasAuth batcher token == 1 (173) ∧ correctOutput = datum ∧ address equality ∧ strict Value growth ∧ unique-token count ≤ 5 (172) | clause 3 (215-224): `selected_add_rewards(Action), batcher_authorization_present(TxInfo), reward_topup_invariants_honoured(TxInfo)` — both carriers declared (154-159) with **no defining clauses** | fail-closed rung CLG-17(b), correct: the source states no signer on this leg (the batcher token is the whole authorization, 173), so tag-only acceptance would be fail-open to unverified drains. Strictly stronger than the source, disclosed as a liveness loss (header 52-71, 90-92; LIMITATIONS:77) |
| Non-constr / unknown redeemer → decode failure (178-182 pmatch) | `tx_redeemer_constr/1` fails → all `selected_*` fail → reject | faithful, recorded header 92-94 |
| Nothing / malformed datum → punsafeCoerce decode error (185-188) | head requires `just(...)` → clause failure | faithful, recorded header 24-26 |
| lpCS/lpTN never dereferenced (bound at 146, never read — verified line-by-line) | named ignores `_LpCs`/`_LpTn` + shape-only datum-module fields | faithful, recorded (CLG-05; header 81-84, LIMITATIONS:83) |
| Validator params batcherCS/batcherTN (183-184); only consumer is hasAuth (173), which rides a no-clause carrier | neither relocated into the datum nor declared as a deployment relation; no hex fabricated | CU-142 no-call-site posture, an accepted precedent I re-read (`.clog:91-100`: "none is relocated to the datum … and no deployment relation is declared (no leg would consume one)"). Disclosed header 73-84, LIMITATIONS:79. The karda sibling relocated (KRD-19(3) default) — cross-language divergence disclosed for the controller to reconcile (LIMITATIONS:89), both readings precedent-backed |
| Dead code: `pheadSingleton` (124-127) defined never called (verified — no call site); `referenceInputs`/`validRange` bound at 161, never read (verified) | not translated; no validity fence invented | faithful, recorded header 97-104, LIMITATIONS:84-85; CLG-16 pins nothing (no time fence in source) |
| Purpose | `% purpose: spending` + structural `spending_script/2` head | matches the pinned file: it is a spending validator only. Corpus row metadata says "Spending + minting" (`manifest/contracts.jsonl` CC-0157), but my `grep -rin "mint"` over the pinned `src/` found nothing and `app/Main.hs` writes only the validator — no minting policy exists in the source of record, so there is no second purpose to record as a gap |

Net acceptance relation (CLG-17 requirement): stated per-leg in LIMITATIONS:87 and header
86-95 — "mixed: Terminate equal on the surface's datum domain, HarvestRewards weaker
(bounded by the Terminate class), AddRewards strictly stronger; neither uniformly weaker
nor uniformly stronger". My independent case analysis above confirms each direction. Not
a silent simplification anywhere: every dropped conjunct appears in the header, the clause
comment, and LIMITATIONS.

## 2. Surface legality (class 2, blocking) — PASS

- Directive skeleton (120-126) matches the locked fixture byte-for-byte in form and order
  (`test/family/locked_fc01/family_vesting_claim.clog:1-7`): `module/2` (name =
  `cu157_anastasia_yield_farming`, the unit's lowercase snake identifier, CU-017/CU-142
  convention), `use_module(cardano_plutus_v3)`, `use_module(yield_farming_datum_v1)`,
  `plutus(v3)`, `export_validator(yield_farm/1)`, `traversal_bound(tx_signer/2,
  signatories_of(1))`. No invented directives (`import/1`, `purpose/1`, …) — verified by my
  sweep.
- Head patterns use only fixture-attested schema constructors: `script_context/3`,
  `spending_script/2`, `just/1` plus the per-contract datum functor (A6 stand-in, CLG-15
  row "product schema modules" → accepted-pending-route; CU-017 `escrow_datum_v1` same
  convention).
- Imported relations: `tx_signer/2` (fixture:18) and `tx_redeemer_constr/1` (pre-lock
  FC05/FC06 dispatch idiom — CLG-08/CLG-09; pending-route per CLG-15, disclosed header
  109-111 and LIMITATIONS:82). No local re-declaration of imported relations.
- Local declarations use the LD-D3 Prolog-shaped directive forms (`:- predicate/1`,
  `:- argument/4`, `:- determinism/2`, 136-159) — authority-sanctioned supplemental
  (PHASE8-DESIGN-ACTIONS.html `#ld-d3` block: "Use Prolog-shaped directives. Do not import
  Mercury declaration syntax"), types `integer`/`tx_info` and modes match the LD-D3
  examples and the accepted CU-017:36-47 / CU-142:166-186 precedent; CLG-12's
  note-in-LIMITATIONS duty is met (LIMITATIONS:82).
- Illegal-form sweep (my own run): `grep -nE ';|->|!|\+|findall|forall|once\(|assert|…| is nondet|pred |import\(|purpose\(|/\*|bagof|setof|call\(|=\.\.'` over the
  artifact, comment lines excluded — **zero matches**. No cut, if-then-else, disjunction,
  negation, meta-call, Mercury syntax, or dossier draft forms; no cross-language leakage.
- The route failure at 120:42 is the `[` of the sanctioned locked `module/2` export list —
  the identical form the locked fixture itself uses and is rejected on
  (`family_vesting_claim.clog:1:33`, reproduced by me this session). Evidence, not a defect
  (A6). No v3-pragma-plus-FC04-mint-forms composition exists here (no mint forms at all).
- `traversal_bound/2` resolves to `tx_signer/2`, which clauses 1 and 2 call — not an
  unused bound (contrast CU-142:112-114, which omits it because no clause signs). Fixture
  form copied exactly.

## 3. Idiomaticity (class 3, quality) — PASS

All cited rule ids verified as followed: CLG-01 (percent comments only, provenance block
first with every A1 field), CLG-02 (locked skeleton, one module), CLG-03
(`export_validator/1` + structural purpose in head, name describes policy), CLG-04 (deep
head patterns, no invented accessors), CLG-05 (named ignores `_Redeemer`/`_TxOutRef`/
`_LpCs`/`_LpTn`/`_Owner`, each appearing exactly once per clause — no shared-underscore
hazard), CLG-06 (`tx_signer/2` membership, no hand-scanned TxInfo), CLG-08/09 (tag facts +
one clause per leg, FC05/FC06 dispatch shape re-checked against
`FC05-vault-claim-cancel/cardalog/dispatch.clog`), CLG-12/13 (directives + bound as
above), CLG-14 (snake_case policy-descriptive predicates, meaningful uppercase variables).
Header length and the `% reviewer: queued (…)` gloss are the majority wave convention
(55 of 100 cardalog artifacts use exactly that line — my own census). No
non-idiomatic-but-legal constructs to cite.

## 4. Honesty (class 4, blocking) — PASS

Every testable claim audited; none overstated, none fabricated:

- VERIFICATION.md:39-42 (command via `_build/install/default/bin/cardalog`, exit 1,
  diagnostic `…clog:120:42-120:42: invalid character '['`) — **reproduced by me
  byte-identically** (§6 below).
- Every source line citation in the header and clause comments checked against my full
  read: PSpending matches at 142/166 ✓, wire indices 86-91 ✓, datum 49-56 ✓, Terminate
  129-134 ✓, Harvest 136-154 (signedByOwner 149-152, ownInput/ownOutput 144-145,
  correctOutput 153) ✓, AddRewards 156-175 (164/166/171/172/173) ✓, wrapper/punsafeCoerce
  183-189/186-188 ✓, `pcountOfUniqueTokens` 37-47 ✓, `ptryOwnInput` 109-117 ✓,
  `pheadSingleton` 124-127 ✓, dead `validRange`/`referenceInputs` 161 ✓, lpCS/lpTN bound
  at 146 and never read ✓ (verified by my own read-through, not the self-report's grep).
- Cross-unit citations verified: "the CU-103 census, gaps 2/3/8" — CU-103
  `.clog:63-79` numbers exactly gap 2 (index-based input read + out_ref==purpose, no
  attested relation reads tx inputs), gap 3 (index-based output read), gap 8
  (unchanged-address and output-datum equalities); "the CU-142 no-consumer posture" and
  "the CU-138/CU-142 carrier framing" — CU-142 `.clog:91-100` (parameters) and
  `.clog:178-186` (clauseless `guess_*` carriers consuming `tx_info`, in, semidet)
  confirmed; "the CU-017 Address-coarsening convention" — CU-017 `.clog:29-30` confirmed.
- Direction claims are correctly scoped: "Terminate equal **on the surface's datum
  domain**", Harvest "weaker", AddRewards "strictly stronger", "neither uniformly weaker
  nor uniformly stronger" — each matches my independent analysis (§1).
- The lane honestly recorded that it ran no parse/build (forbidden to lanes); no
  fabricated execution evidence anywhere. The uncertainty block (LIMITATIONS:89)
  discloses the harvest-posture judgment call and the cross-language divergence for the
  controller to reconcile.

## 5. License / provenance (class 5, blocking) — PASS

Header (lines 1-12) carries: unit id ✓, corpus row CC-0157 ✓, repo
Anastasia-Labs/yieldfarming ✓, pin `ec10ce6bbf1c…` ✓, path `src/YieldFarming.hs` ✓,
source sha256 `e088f2…` ✓ (byte-verified by me), license MIT ✓ (verified against the
pinned repo's LICENSE file), base commit `2c2700dcc4b9…` ✓, date 2026-09-28 ✓, lane
`w4-cu-0157-cardalog` ✓ (the exact shape all 18 W4 cardalog artifacts use — my census of
`% lane:` lines), reviewer `queued` ✓ — correct, this is round 1 and the artifact has
been through no earlier review round, so no reviewer id is appended. SOURCE.md carries
the same fields plus the artifact path; the corpus manifest binds CC-0157 ↔ CF-0002203 ↔
this exact file/commit/sha256 (`manifest/contract-files.jsonl:2203`).

## 6. Parse evidence (class 6, blocking) — PASS — a6_confirmed = true

My own run, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.clog:120:42-120:42: invalid character '['
$ echo $?
1
```

Exit 1, first diagnostic line byte-identical to VERIFICATION.md:42. Line 120 column 42 is
the `[` of the `module/2` export list (verified by my awk column scan: bracket at column
42) — the same sanctioned locked form on which the locked fixture itself is rejected
(`cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
`…:1:33-1:33: invalid character '['`, my run). Mechanical state
`parse-rejected-route-prelock` is therefore correct and is A6 evidence, not a defect.
A6 determination: every locked-surface form the artifact uses is authority-sanctioned
(locked fixture skeleton + head constructors; LD-D3 directives; FC05/FC06 pre-lock
dispatch idiom, each disclosed as pending-route where the style guide requires) AND the
parse failure is reproduced and logged above → **a6_confirmed true**, coverage
**accepted-pending-route**.

## What I did NOT check

- No semantic execution of the artifact (no product route exists at this base commit —
  `check` is the only cardalog subcommand and it rejects the locked surface at parse; I
  did not build, per the ask).
- Sibling-language artifacts of this unit (.cabol/.pascard/.abas/.karda) — outside this
  cell; I read their LIMITATIONS sections only where the cardalog section references
  them, and I re-read CU-142/CU-103/CU-017 cardalog artifacts as precedent, not as proof.
- No campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) was read or touched; lane-id consistency
  was established from the artifacts' own headers.
- I did not verify the corpus's compiled `yieldFarming.json` blueprint or off-chain
  `app/Main.hs` beyond confirming no minting policy exists in the pinned tree.
- Reviewer-model dispatch provenance (which model authored the translation) — not my
  concern and not in the repo; my reviewer identity is stated above.
