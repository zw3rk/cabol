# Senior review — CU-159-cardano-open-oracle-protocol x cardalog (W5 round 1)

**Verdict: ACCEPT** (record as accepted-pending-route per A6: every locked-surface form
authority-sanctioned and the route failure reproduced and logged)
**a6_confirmed: true**

- **Reviewer:** model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-29.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-159-cardano-open-oracle-protocol/CU-159-cardano-open-oracle-protocol.clog
- **Source of record:** mlabs-haskell/cardano-open-oracle-protocol @ 5f8f97e1b8ba35f60e0dae44d0bd79560c96aacf, coop-plutus/src/Coop/Plutus.hs (read in full, 682 lines)

---

## 1. Fidelity (blocking) — PASS

The source is a six-script Plutarch module. Every component and every policy-bearing
literal was checked against the artifact or its recorded gap inventory:

- **Component census** (artifact header `.clog:38-94`) verified line-by-line against
  Plutus.hs: fsV 39-43, mkFsMp 46-53, fsMpBurn 66-97, fsMpMint 105-139,
  fsMintParseOutputWithFs 148-206, phashInput 212-220, validateAuthInputs 233-263,
  parseInputWithAuth 270-309, parseCertReferences 311-331, parseRefWithCert 339-368,
  certV 396-400, mkCertMp 403-410, certMpBurn 423-470, certMpMint 482-504, mkAuthMp
  507-514, authMpMint 522-536, authMpBurn 542-555, pmustSpendAtLeastAa fold 568-587,
  exampleConsumer 608-682. All spans and all described behaviors match my full read.
- **Policy literals carried**: the six redeemer tag facts `.clog:238-243`
  (fs_mp_burn_tag(0), fs_mp_mint_tag(1), cert_mp_burn/mint 0/1, auth_mp_burn/mint 0/1).
  Verified against Types.hs at the pinned commit: PFsMpRedeemer 64-66, PAuthMpRedeemer
  149-151, PCertMpRedeemer 179-181 — each is a two-constructor sum with an empty
  `PDataRecord '[]` payload, Burn declared first, Mint second, derived via
  `PlutusTypeData` (Types.hs:70, 155, 185) — so tag-only with Burn=0/Mint=1 in
  declaration order. Correct.
- **Gap inventory** (header `.clog:96-150`, nine enumerated capability classes):
  each was verified as genuinely required by the source and genuinely absent from the
  locked surface. Input/output/reference-input enumeration and value reads
  (pfoldTxInputs/Outputs/Refs, phasCurrency, pcurrencyValue, pvalueOf at the cited
  lines); datum reads off other outputs (pdatumFromTxOut at 79/164/353/435/625 — never
  the spent datum; the locked head binds only the spent datum, fixture:14-15); the
  mint field (Aux.hs:246-255, 419-453); blake2b_256 token-name construction
  (Plutus.hs:212-220, 579/591 — only sha256_eq/2 is pre-lock hash-adjacent, FC06);
  value algebra (inv/psingleton/pnormalize/passertPositive); datum-borne interval
  containment (pcontains at 366 — the header's CU-117 distinction is sound: an
  arbitrary datum interval admits no reduction to the lower bound); address equality
  and pay-with-datum (170-172, 497-503); token names/map keys as values (291/359,
  631-678); the fact-statement assertions (636-678 — all eight literals
  "[1,2,3]", true, Constr 2 [], 123, Constr 3 [12300000000000000000000000, 0],
  Constr 3 [123123, -3], Constr 3 [12300000000000000000000000123, -3],
  "Hello World" verified at the cited source lines).
- **Aux.hs citations verified**: pmustBurnOwnSingletonValue 419-453 with the
  `pnegate # q #== pvalueOf # txInfo.mint` equality at Aux.hs:447; pfindOwnInput at
  Aux.hs:425; pmustMintCurrency 246-255; pmustValidateAfter 258-268 building the
  [after,+inf) containment.
- **No silent simplification**: the artifact is a clauseless declared entry — it
  accepts nothing — and says so in the header (`.clog:152-169`, 245-253) and in
  LIMITATIONS.md (`:59`). The net-acceptance sentence required by CLG-17 is present
  and correct: strictly stronger than the source (the source conditionally accepts
  burn-gated sinkhole spends, AUTH-validated $FS mints, AA-gated mints, expired-cert
  collections, trusted-oracle reads; the artifact accepts nothing anywhere).
- **Purpose** (`.clog:8`, 33-36): `minting+spending`, neither swapped nor narrowed —
  matches the source's three PMintingPolicy (46, 403, 507) and three PValidator
  (39, 396, 608) exports. A clauseless entry is purpose-symmetric (rejects all
  contexts of any purpose), and the posture choice (refusing the spending_script
  shell that would accept every well-formed spending context, and refusing the
  CU-201 _ScriptInfo stand-in with the CU-014 widening reason) is recorded at
  `.clog:136-150` — the same refusal the accepted CU-103/CU-110/CU-113/CU-130
  precedents made.

## 2. Surface legality (blocking) — PASS

Every form in the artifact body (`.clog:207-253`) is sanctioned:

- `:- module(cu159_cardano_open_oracle_protocol, [coop_validator/1]).` — fixture:1;
  snake_case unit identifier per CLG-02 (matches accepted CU-103's
  `cu103_opshin_example_liquidity_pool`).
- `:- use_module(cardano_plutus_v3).` — fixture:2. No datum module import — same
  skeleton as accepted CU-103 (schema module only), justified because no clause
  references a datum shape (header `.clog:195-197`); the datum contracts are recorded
  in the header (`.clog:24-31`) instead of a fabricated module.
- `:- plutus(v3).` / `:- export_validator(coop_validator/1).` — fixture:5-6.
- Six `:- predicate/1` + `:- argument/3` (`integer, in`) + `:- determinism/1`
  (`semidet`) directive triples (`.clog:219-236`) — the LD-D3 authority-sanctioned
  supplemental forms (CLG-12; Phase 8 authority contains exactly these directive
  forms), used identically in the accepted CU-017 (pilot) and CU-103 (w4) headers.
- Six integer tag facts (`.clog:238-243`) — the CLG-08 dispatch-fact form
  (FC05 dispatch.clog:17-18 `claim_tag(0).`/`cancel_tag(1).`).
- Clauseless exported entry — CLG-17 rung (b) ("reject-all as the entry relation with
  a tag-fact ladder and no satisfying clause"); accepted precedent: CU-103, CU-110,
  CU-113, CU-130 cardalog all declare an entry with no clause (verified by grep —
  no non-comment clause for the exported entry in any of the four).
- No traversal_bound — correct, not missing: no clause enumerates anything, and LD-D2
  makes unused bounds located errors (header `.clog:197-200`; CU-103 identical).
- Comments are `%`-only (CLG-01); no `/* */`, `#`, or foreign markers. No `;`, `->`,
  `!`, `once/1`, `findall/3`, negation, or any CLG-15-excluded form. No cross-language
  leakage (no PasCard `PaymentKeyHash('…')`, no BASIC/COBOL forms, no q brackets
  outside the module export list, which is the fixture's own form). No FC04 minting
  forms are used anywhere, so the wave-relevant v3-pragma+mint-forms grammar trap does
  not apply — the only pragma composition is the fixture's own skeleton.

## 3. Idiomaticity (quality) — PASS

The artifact reads exactly like the accepted reject-all family (CU-103/CU-110/
CU-113/CU-130): provenance block, fixture-order directive skeleton, tag-declaration
triples, tag facts, trailing explanatory comment. Naming is policy-descriptive
snake_case (CLG-14); the tag facts carry the source redeemer ABI (the only
policy-bearing literals expressible here). One disclosed convention deviation, not a
finding: lane id `w5-cu-0159-cardalog` (`.clog:11`) against CLG-19.2's literal
`wave-<unit-slug>-cardalog` — the dominant accepted pattern is `wN-cu-NNNN-cardalog`
(CU-103 header line 11 reads `w4-cu-0103-cardalog`), and LIMITATIONS.md:63 discloses
the deviation for the controller. Consistent with accepted precedent.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md and LIMITATIONS.md (cardalog sections) audited:

- LIMITATIONS:58 "Parse gate NOT run by this lane … Controller re-verifies at the r1
  gate" — VERIFICATION.md:37-42 records the controller run; I reproduced it exactly
  (see §6). Not fabricated.
- LIMITATIONS:59 "Zero expressible policy legs … declared entry + six unreferenced
  tag facts, no clauses … net acceptance strictly stronger" — verified against the
  artifact body and independently re-derived (see §1). True.
- LIMITATIONS:63 uncertainty (1): units.jsonl reason reads "blake2b_256 + assoc-map
  logic expressible" — verified verbatim in corpus-idiomatic/cardano-2026-08-29/
  units.jsonl (CU-159 row: "…on-chain, blake2b_256 + assoc-map logic expressible");
  the lane honestly records that this selection-time optimism does not hold on the
  cardalog locked surface (CLG-15 table: neither exists). Honest.
- LIMITATIONS:63 uncertainty (3): tags 0/1 "assume Plutarch PlutusTypeData
  declaration-order tags … not executed" — verified against Types.hs; and the tags
  are semantically inert in a clauseless artifact, so the disclosure is conservative,
  not load-bearing. Honest.
- SOURCE.md:43-45 cardalog section: purpose `minting+spending` matches artifact
  header line 8; "Provenance verified by lane: yes" — I re-verified both sha256s
  myself; the cardalog-relevant claim holds.
- SOURCE.md:14 "Wave W5 (T-19 selection: waves/W5-selection.md)" — CU-159 appears in
  lode/language-family/corpus-translation-2026-09-17/waves/W5-selection.md:29,50,64
  (CC-0159, Apache-2.0). Verified.
- No overstated fidelity: nothing anywhere claims a leg was translated; the artifact
  and companions uniformly state the opposite.

## 5. License/provenance (blocking) — PASS

Artifact header `.clog:1-12` carries all required fields: unit-id, corpus-row CC-0159,
source-repo, pinned commit 5f8f97e1b8ba…, source-path, source-sha256, license
Apache-2.0 (permissive — no GPL/AGPL hygiene issue), purpose, base commit
2c2700dcc4b9…, date 2026-09-29, lane, reviewer. Reviewer field reads `queued (a senior
review is pending; you never self-accept)` — correct for a round-1 artifact (the
queued-plus-reviewer-id form belongs only to artifacts already through an earlier
round). SOURCE.md mirrors the same fields per language.

## 6. Parse evidence (blocking) — PASS

Reproduced myself, from /Users/angerman/Projects/zw3rk/cabol, no build (existing
executable used):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-159-cardano-open-oracle-protocol/CU-159-cardano-open-oracle-protocol.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-159-cardano-open-oracle-protocol/CU-159-cardano-open-oracle-protocol.clog:207:47-207:47: invalid character '['
exit 1
```

- Line 207 col 47 is the `[` of the `module/2` export list — the first locked-form
  character the pre-lock route cannot lex.
- VERIFICATION.md:37-42 records exactly this: exit 1, mechanical state
  parse-rejected-route-prelock, diagnostic `…clog:207:47-207:47: invalid character '['`.
  Faithful, first diagnostic line matches the expected prefix from the tasking.
- A6 cross-check: the byte-locked fixture itself fails the same route the same way —
  `cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
  `…family_vesting_claim.clog:1:33-1:33: invalid character '['` (HARNESS.md baseline
  2026-09-22, CLG §Read-first). The artifact's rejection is therefore the route's
  pre-lock limitation at a fixture-sanctioned directive, not an unsanctioned construct.

**A6 determination: confirmed.** Every locked-surface form used is
fixture-/authority-/style-guide-sanctioned (§2) and the parse failure is reproduced
and logged (VERIFICATION.md + this review). The artifact is accepted-pending-route;
it must NOT be weakened to satisfy the pre-lock route.

## Checks run (this session)

1. `shasum -a 256` on the artifact and the pinned Plutus.hs — both match the tasking
   (8e416e94f2ff0641189fe00520aea37bc613075c7f095cb5e55c1762966d5d29 /
   48299956a86a7e0ca8df5723c032f6edf5ee794582f88a35761c41e15f4aa344).
2. Full read of the pinned Plutus.hs (682 lines), Types.hs (204 lines), Aux.hs
   (cited span 230-463) — corpus files, read only, never executed.
3. `_build/install/default/bin/cardalog check <artifact>` — exit 1, diagnostic above.
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   — exit 1, `1:33 … invalid character '['` (fixture baseline for A6).
5. Read of the locked fixture, FC05 dispatch.clog, style guide sections/cardalog.md,
   REVIEW-RUBRIC.md; grep of the Phase 8 authority for the LD-D3 directive forms.
6. Read-only greps of corpus-idiomatic/cardano-2026-08-29/{review-log.jsonl,units.jsonl}
   and the four precedent cardalog artifacts (CU-103/110/113/130): all four precedents
   are recorded ACCEPT with the identical declared-entry/tag-facts/no-clause posture.

## Not checked

- The four sibling-language artifacts of CU-159 (cabol/pascard/adabasic/karda) — out of
  scope for this one-artifact review.
- SOURCE.md:14's "70/70 provenance_ok" controller count — only the cardalog cell was
  re-verified (by me, directly); the count across all W5 lanes is controller-asserted.
- The parenthetical "V3 MintingScript = Constr 0 [CurrencySymbol]"
  (`.clog:144-145`) was not independently verified against the Plutus ledger API —
  it is rationale for refusing an unattested head, not a rendered form; the refusal
  itself stands on fixture attestation (fixture:14 attests only spending_script).
- The pilot CU-017 verdict was not pulled from review-log.jsonl (earlier log format);
  its artifact shape was read directly instead. Blocking nothing.
- No dune build/make was run (forbidden by the tasking); the pre-existing
  `_build/install/default/bin/cardalog` was used as-is.
