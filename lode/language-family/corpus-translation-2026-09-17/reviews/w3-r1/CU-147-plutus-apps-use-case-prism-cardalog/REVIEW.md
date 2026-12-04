# Senior review — W3 round 1 — CU-147-plutus-apps-use-case-prism x cardalog

- **Verdict: `REVISE`** (two exact corrections below; second revise round available per L-5)
- **a6_confirmed: true** (rejection reproduced; every locked-surface form used is
  authority-sanctioned — detail under "Parse evidence")
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (CLAUDE.md "Fourth
  review-provider substitution"; fallback law packet §2). Date 2026-09-27.
  Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 round 1
  (plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-147-plutus-apps-use-case-prism/CU-147-plutus-apps-use-case-prism.clog`
- **Corpus source of record:** IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a,
  `plutus-use-cases/src/Plutus/Contracts/Prism/StateMachine.hs` (CC-0147, Apache-2.0)

## Checks run (all executed this session, from the repo root)

1. `shasum -a 256` on the artifact → `42772b8051fc36e8879e1e9b8d687fd546cf0ac780d74c4efd1837ae2d5a1623` — matches the ask's expected digest.
2. `shasum -a 256` on the pinned `StateMachine.hs` → `56a0a897726e37bab67686c628b63f75f7aafe683874c6c4ce87828b3c726523` — matches the row's expected digest. Read the file in full (120 lines).
3. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-147-plutus-apps-use-case-prism/CU-147-plutus-apps-use-case-prism.clog` →
   exit **1**, diagnostic `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-147-plutus-apps-use-case-prism/CU-147-plutus-apps-use-case-prism.clog:131:45-131:45: invalid character '['` — byte-identical to VERIFICATION.md's cardalog entry. The binary resolved via `_build/install/default/bin/cardalog` symlink (no build run; none needed — it existed).
4. Read in full: `sections/cardalog.md` (style rules CLG-01..CLG-19), locked fixture `test/family/locked_fc01/family_vesting_claim.clog`, canonical `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog`, rubric `REVIEW-RUBRIC.md`.
5. Sibling-source verification at the same pinned commit (read in full): `Plutus/Contracts/Prism/Credential.hs` and `plutus-contract/src/Plutus/Contract/StateMachine/OnChain.hs`.
6. `grep -n -E "mustValidateIn|Interval|validity" src/Plutus/Contracts/Prism/StateMachine.hs` (run in the pinned tree) → no matches (exit 1), confirming the header's "no validity-interval constraint" claim.
7. Precedent reads: CU-135 `.clog` (full), CU-138 `.clog` (net-relation + bound sections), CU-019 `.clog` (factory_owner convention), CU-024 `.clog` (qualified enum constructors), plus repo-wide greps of reviewer/lane header lines and head `just(...)` spellings across all `.clog` corpus artifacts.

## Class 1 — Fidelity: one REPAIRABLE finding (→ REVISE)

Everything policy-bearing traces to the source:

- Both transition legs present as separate clauses (source 66-70, 71-76 → artifact 186-195, 203-213); conjuncts correct: Present = holder signature (`mustBeSignedBy ucAddress` :68 → `tx_signer(TxInfo, Holder)`), Revoke = authority signature (:73 → `tx_signer(TxInfo, Authority)`) **and** the burn (:74 `mustMintValue (inv ucToken)`) carried conjunctively by clauseless `credential_token_burned/1` — fail-closed rung CLG-17(b), the honest treatment of the mint-field gap.
- Tag ABI correct: `unstableMakeIsData ''IDState`/:118 and `''IDAction`/:119 give declaration order — Active=0/Revoked=1, Present=0/Revoke=1 — spelled `present_tag(0). revoke_tag(1).` (artifact 168-169) and `credential_state_active` = Constr 0 in the head. Verified against source lines 36-46, 118-119.
- Rejection paths: catch-all `Nothing` (:77) and `isFinal Revoked` (:84-85, framework S6) both spelled as head-matches-Active-only + selector failure (LD-D1) — correct, and the header says exactly this (artifact 69-76).
- No validity constraint invented (check 6 above), no fabricated key-hash literal (CLG-19.3 clauseless deployment relations — the source fixes no value; verified `ucAddress`/`credAuthority` are function arguments throughout).
- Purpose preserved: spending (source's only on-chain script is the mkValidator spending validator, 87-94; the sibling mint policy Credential.hs:52-63 honestly excluded as "a different module and unit").
- Every StateMachine.hs line citation in the header checked against the file: 36-40, 42-46, 49-60, 51, 53, 55, 62-77, 66-70, 68, 69, 71-76, 73, 74, 77, 83, 84-85, 87-94, 91-94, 96-102, 104-113, 115, 118-119 — all accurate.

### Finding F-1 (blocking, repairable) — false per-leg net-relation direction for PresentCredential

Artifact header (lines 98-100): *"Per leg, once deployment values are filled: PresentCredential is neither weaker nor stronger (the holder signature is its only transition constraint)"* — repeated in LIMITATIONS.md cardalog § ("PresentCredential is neither weaker nor stronger").

This is false at the acceptance-relation level CLG-17 governs. The source's compiled Present acceptance includes the framework's S5 continuation check (OnChain.hs:137-139: the transaction must `mustPayToTheScriptWithInlineDatum` the new Active state with the conserved value; a Present spend that does not re-lock fails S5). The artifact's Present clause (186-195) has goals `selected_present/credential_holder/tx_signer` only, so once deployment facts are filled it **accepts holder-signed present-tagged spends of the Active UTxO that do not re-lock** — a strict superset of the source's Present acceptances, i.e. strictly **weaker** on that leg. The gap itself is disclosed (header 46-50; LIMITATIONS "State-machine continuation/value write-back (pinned OnChain.hs S3/S5) has no per-clause counterpart"), so nothing is concealed — but the summary direction word is wrong, and CLG-17's own history (pilot-t17 §5: a false fail-closed net-relation claim was a round-1 blocking finding) makes this exactly that class of defect. The same unit's adabasic section spells the truthful direction ("weaker on Present (holder-signed UTxO-closure spends accepted)"); CU-138's accepted "neither weaker nor stronger (complete)" wording was earned by a *fully expressible* leg — CU-147 copied the sentence shape without the completeness that justified it.

**Exact correction (both locations):**
- Artifact header lines 98-101, reword to: *"Per leg, once deployment values are filled: PresentCredential is weaker (the holder signature is the transition's only expressible constraint; the framework's S5 continuation re-lock — OnChain.hs:137-139 — is the recorded framework-mechanics gap, so a holder-signed present-tagged spend that does not re-lock Active passes here and fails in the source); RevokeCredential stays fail-closed — it rejects even the source's valid revocations — until the surface grows a mint relation for the carrier."*
- LIMITATIONS.md cardalog net-relation bullet, same direction change ("PresentCredential is weaker once deployment values are filled" for the per-leg clause; the "stronger than the source today" sentence is correct and stays).

### Finding F-2 (minor, fix alongside F-1) — wrong OnChain.hs line pointer for S6

Artifact header line 71: *"the framework fails the spend at OnChain.hs:129 'S6'"* — the `trace "S6"` is at OnChain.hs:140; line 129 is `| isFinal newData ->`. Substance correct (invalid transitions fail via S6); pointer wrong. Change `:129` → `:140`.

## Class 2 — Surface legality: PASS

Every form is sanctioned: locked fixture skeleton exactly (`module/2`, `use_module(cardano_plutus_v3)`, datum-module `use_module`, `plutus(v3)`, `export_validator/1`, `traversal_bound(tx_signer/2, signatories_of(1))` — fixture:1-7; the bound is *used* since both clauses call `tx_signer/2`, satisfying LD-D2); LD-D3 `:- predicate/argument/determinism` directives (CLG-12; noted in LIMITATIONS as sanctioned-not-fixture-attested); FC05 tag-fact + `selected_*` dispatch idiom (dispatch.clog:17-21); fixture head shape `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(...)))` with CLG-05 named ignores; `tx_signer/2` fixture spelling. `just(credential_state_active)` is the first zero-ary datum constructor in an accepted `.clog` head, but it is the source-faithful spelling of the bare `IDState` enum and is consistent with the CU-024/CU-040 qualified-enum-constructor datum-module convention (`lottery_state_empty/0`, `status_idle`) — no new surface form introduced (an atom inside `just/1`, schema tag/arity-checked per CLG-04), recorded in header + LIMITATIONS. No FC04 mint forms appear, so the W3 v3-pragma+mint composition hazard is moot. No cross-language leakage, no invented syntax, no Mercury declarations.

## Class 3 — Idiomaticity: PASS

Reads like the accepted CU-135/CU-138 family: same skeleton, same deployment-relation mode (`out, semidet` — CU-149/CU-135 convention), same carrier mode (`tx_info, in, semidet` — CU-135 `payout_settlement_honoured`), same tag-test modes as FC05 (`in, semidet`), policy-descriptive naming, snake_case module, CU-019 no-call-site treatment of `credName`/`ucToken`. The `queued (a senior review is pending; …)` reviewer-field parenthetical is a campaign-wide variant (12+ artifacts incl. CU-124/131/137/149/203), not a deviation.

## Class 4 — Honesty: PASS with F-1 recorded as a wording defect, not fabrication

The S5 gap is disclosed in both header and LIMITATIONS; the net-relation summary word contradicts the disclosure (F-1) — pilot-t17 precedent treats this as REVISE, not REJECT. VERIFICATION.md's cardalog entry matches my reproduction byte-for-byte (command, exit 1, state, diagnostic). The lane's "no parsers run by this lane" disclosure is proper and consistent with the work order. All auditable header cross-references verified true: Credential.hs:35-49/52-63/66-73/75-79 (read in full), OnChain.hs:73-75/94/136-144 region, CU-135/CU-138/CU-019/CU-020/CU-152 precedents all exist and say what the header claims (CU-020's burn gap spot-checked; CU-152 unit exists).

## Class 5 — License/provenance: PASS

Header carries all required fields (unit id, CC-0147, repo, pin, path, source sha256 — verified myself, Apache-2.0, base commit, date 2026-09-27, lane `w3-cu-0147-cardalog` matching the W3 lane-id convention, reviewer `queued` — correct for a first-round artifact; the queued-plus-reviewer-id spelling is for post-review rounds only). Apache-2.0 needs no user decision. SOURCE.md's cardalog section matches the artifact path and header purpose.

## Class 6 — Parse evidence: PASS; a6_confirmed true

VERIFICATION.md records the mechanical gate for cardalog: command `cardalog check`, exit 1, `parse-rejected-route-prelock`, first diagnostic `...clog:131:45-131:45: invalid character '['`. I reproduced it exactly (check 3). The failing character is the `[` of the module export list — the locked fixture's own line-1 form (`test/family/locked_fc01/family_vesting_claim.clog:1`, same rejection class as the HARNESS.md 2026-09-22 baseline `1:33: invalid character '['`), so the rejection stems from a sanctioned locked form, not an unsanctioned construct: that is A6 evidence, not a defect. With F-1 corrected the artifact is `accepted-pending-route` material; per the rubric it returns as REVISE now.

## What I did NOT check

- VERIFICATION.md's cabol/pascard/adabasic/karda entries (other lanes' gates; only the cardalog gate is in this review's scope — the cardalog entry is the one I reproduced).
- The CU-152 TokenAccount "whoever-owns-the-token" reading (header rationale footnote; unit exists, source not re-derived here).
- The CU-014/CU-016 burn-gap cross-references beyond confirming the gaps exist in those units' records (CU-020 spot-checked in full).
- No dune/make builds were run (per the ask); the `cardalog` binary pre-existed at `_build/install/default/bin/cardalog` (symlink intact, 2026-09-28 02:10).
- did not verify the campaign ledgers (out of bounds; read-only law).
