# Senior review — W3 round 2 (FINAL) — CU-147-plutus-apps-use-case-prism x cardalog

- **Verdict: `ACCEPT`** (accepted-pending-route: a6_confirmed true and the pre-lock
  route rejects — per rubric §5/A6 this is the recorded-acceptance form; FINAL at
  this round per L-5)
- **a6_confirmed: true** — every locked-surface form the artifact uses is
  authority-sanctioned (Class 2 below) AND the parse failure is reproduced and
  matches VERIFICATION.md byte-for-byte (Class 6 below)
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (CLAUDE.md "Fourth
  review-provider substitution"). Date 2026-09-28. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 review round 2 (plan T-21/L-5;
  second and final revise round).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-147-plutus-apps-use-case-prism/CU-147-plutus-apps-use-case-prism.clog`
  (sha256 `189e4c47b068082899e56f7867343e54a8b2c7d8be9d0b10374e909b053daa14`,
  verified this session)
- **Corpus source of record:** IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a,
  `plutus-use-cases/src/Plutus/Contracts/Prism/StateMachine.hs` (CC-0147,
  Apache-2.0; sha256 `56a0a897726e37bab67686c628b63f75f7aafe683874c6c4ce87828b3c726523`,
  verified this session, file read in full — 120 lines)

## Round-1 corrections — verification on the current bytes

- **F-1 (artifact header net-relation reword): applied-exactly.**
  `git diff fca30f675 b91113cfa -- <artifact>` shows the old "PresentCredential
  is neither weaker nor stronger (the holder signature is its only transition
  constraint)" replaced by the exact requested text; current header lines 98-106
  read "PresentCredential is weaker (the holder signature is the transition's
  only expressible constraint; the framework's S5 continuation re-lock —
  OnChain.hs:137-139 — is the recorded framework-mechanics gap, so a
  holder-signed present-tagged spend that does not re-lock Active passes here
  and fails in the source); RevokeCredential stays fail-closed — it rejects even
  the source's valid revocations — until the surface grows a mint relation for
  the carrier." — verbatim per the round-1 exact correction, modulo line wrap.
- **F-1 (LIMITATIONS.md cardalog bullet): applied-exactly.** LIMITATIONS.md:70
  now reads "per leg, PresentCredential is weaker once deployment values are
  filled (… OnChain.hs:137-139 … passes here and fails in the source),
  RevokeCredential stays fail-closed", with the required "stronger than the
  source today" sentence retained ahead of it.
- **F-2 (OnChain.hs pointer :129 → :140): applied-exactly.** Artifact line 71
  reads `OnChain.hs:140 "S6"`; verified against the pinned tree —
  OnChain.hs:140 is `Nothing -> trace "S6" … False`; line 129 is the
  `isFinal newData` guard, as round-1 said.
- The diff between the r1 artifact and the current bytes contains **exactly
  these two hunks and nothing else** (`git diff fca30f675 b91113cfa --`, full
  diff inspected): no policy text, clauses, directives, or provenance fields
  were touched. `git status --porcelain` on the unit directory is empty; the
  artifact's entire history is two commits (fca30f675 authoring, b91113cfa
  revise).
- VERIFICATION.md's cardalog entry was honestly re-gated post-revision
  (`re-gated post w3-r1-revise 2026-09-28`): the diagnostic position moved
  131:45 → 134:45 with the three header lines the F-1 reword added, and my own
  reproduction (below) matches the updated record byte-for-byte. (The ask's
  quoted `131:45-…` is the stale pre-revision position; the current record
  tracks the current bytes, which is the correct behavior.)

## Checks run (all executed this session, from the repo root)

1. `shasum -a 256` artifact → `189e4c47b068082899e56f7867343e54a8b2c7d8be9d0b10374e909b053daa14`
   (matches the ask); `shasum -a 256` pinned `StateMachine.hs` →
   `56a0a897726e37bab67686c628b63f75f7aafe683874c6c4ce87828b3c726523` (matches
   the row). Source read in full (120 lines).
2. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-147-plutus-apps-use-case-prism/CU-147-plutus-apps-use-case-prism.clog`
   → exit **1**, diagnostic `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-147-plutus-apps-use-case-prism/CU-147-plutus-apps-use-case-prism.clog:134:45-134:45: invalid character '['`
   — byte-identical to VERIFICATION.md:42. Binary pre-existed
   (`_build/install/default/bin/cardalog` → `src/cardalog/cardalog_main.exe`
   symlink, no build run; none needed).
3. Same gate on the locked fixture: `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit **1**, `…family_vesting_claim.clog:1:33-1:33: invalid character '['` —
   the artifact's failing `[` (module export list, artifact line 134) is the
   same form at the fixture's own line 1: the rejection class is the fixture's,
   i.e. A6 evidence, not a defect.
4. Read in full: `sections/cardalog.md` (CLG-01..CLG-19), locked fixture
   `test/family/locked_fc01/family_vesting_claim.clog`, canonical
   `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog`,
   rubric `REVIEW-RUBRIC.md`, round-1 dossier REVIEW.md, unit SOURCE.md /
   LIMITATIONS.md / VERIFICATION.md.
5. Pinned-tree siblings read: `OnChain.hs` (lines 60-142),
   `ThreadToken.hs` (checkThreadToken, lines 97-101), `Credential.hs` (in
   full, 85 lines), `TokenAccount.hs` (header + spend-rule region, line 14).
6. `git log` / `git diff` on the artifact (history = 2 commits; r1→r2 diff =
   exactly the two corrections; no unstaged changes in the unit directory).
7. Precedent verification (greps + targeted reads): CU-135 (deployment relation
   `auction_end_time/1`, clauseless `payout_settlement_honoured/1` carrier,
   unstableMakeIsData declaration-order tags, `argument(…, integer, …)`), CU-138
   (`escrow_deadline/1`, "neither weaker nor stronger (complete)" earned by a
   fully expressible leg), CU-019 (`factory_owner/1`, CLG-10/CLG-19.3 pattern),
   CU-020 and CU-084 and CU-014 and CU-016 (mint/burn gap records), CU-123
   (clauseless carrier convention), CU-024 (`lottery_state_empty/0` /
   `status_idle` zero-ary enum datum convention, header lines 35-38), CU-040
   (`just(vault_datum(Owner, …))`), CU-152 (unit exists; source rule verified —
   see Class 4).
8. Mint-relation absence on the locked cardalog surface: `grep -in "mint"`
   over `sections/cardalog.md`, the locked fixture, and all
   `examples/family/contracts/FC0*/cardalog/*.clog` — only FC04 pre-lock
   residuals (`mints_exactly_one`, `authority_spent/2` facts); no TxInfo mint
   relation attested anywhere. W3 lane-id convention confirmed against sibling
   artifacts (`% lane: w3-cu-00NN-cardalog` family).

## Class 1 — Fidelity: PASS

Every policy-bearing literal, branch, operator, and state transition traces to
the source, and both gapped legs carry the CLG-17 rung with a truthful net
relation:

- Both transition legs are separate clauses (source 66-70 → artifact 189-198;
  source 71-76 → artifact 206-216). Present conjunct = holder signature
  (`mustBeSignedBy ucAddress` :68 → `tx_signer(TxInfo, Holder)`); Revoke
  conjuncts = authority signature (:73, `unCredentialAuthority` unwraps to the
  pkh → `tx_signer(TxInfo, Authority)`) **and** the burn (:74
  `mustMintValue (inv ucToken)`) carried conjunctively by the clauseless
  `credential_token_burned/1` — rung CLG-17(b), and conjunctive placement means
  the clause can never succeed: no signature-only revoke is ever accepted.
- Tag ABI correct: `unstableMakeIsData ''IDState`/:118 and `''IDAction`/:119
  assign declaration order (source 36-38, 42-44) — Active=0/Revoked=1,
  Present=0/Revoke=1 — spelled `present_tag(0). revoke_tag(1).` (artifact
  171-172) and `credential_state_active` = Constr 0 in both heads.
- Rejection paths: catch-all `Nothing` (:77) and `isFinal Revoked` (:84-85,
  framework S6 at OnChain.hs:140 — verified) are both spelled as
  head-matches-Active-only + ordinary clause failure (LD-D1); header 69-76 says
  exactly this.
- `mkStateMachine Nothing` (:83): S2 vacuous for no thread token — verified
  directly (`checkThreadToken Nothing _ _ _ = True`, ThreadToken.hs:99;
  `threadTokenValueInner = maybe (const mempty) …`, OnChain.hs:73-75) and
  smCheck trivially True (OnChain.hs:94). Header claim true.
- No validity constraint invented (source read in full: none exists); no
  fabricated key-hash literal (CLG-19.3 clauseless deployment relations
  `credential_holder/1`/`credential_authority/1`; the source fixes no value —
  both are function arguments throughout).
- Purpose preserved: spending, the file's only on-chain script (87-94); the
  sibling mint policy (Credential.hs:52-63) honestly excluded as another
  module/unit.
- Net-relation paragraph (header 93-106, the revised text) — all three
  directions verified true by clause reading: (i) "stronger than the source
  today" (both clauses consume fact-less relations → accepts ∅); (ii)
  "PresentCredential is weaker once deployment values are filled" — the Present
  clause (196-198: `selected_present`, `credential_holder`, `tx_signer`) imposes
  no output condition, while the source's S5 (OnChain.hs:137-139:
  `mustPayToTheScriptWithInlineDatum newData valueWithToken`, checked at :139)
  forces the Active re-lock with conserved value, so a holder-signed
  present-tagged spend that does not re-lock passes here and fails in the
  source — a strict superset on that leg; (iii) "RevokeCredential stays
  fail-closed" — `credential_token_burned/1` has no defining clauses. This is
  the round-1 F-1 repair, and it is now correct.
- Every StateMachine.hs line citation in the header re-checked against the
  file: 36-40, 42-46, 49-60, 51, 53, 55, 62-77, 66-70, 68, 69, 71-76, 73, 74,
  77, 83, 84-85, 87-94, 91, 92, 93, 94, 96-102, 104-113, 115, 118, 119 — all
  accurate.

## Class 2 — Surface legality: PASS

Skeleton is the locked fixture's exact directive set and order (fixture:1-7 ↔
artifact 134-140): `module/2` (snake_case unit name, CLG-02),
`use_module(cardano_plutus_v3)`, `use_module(credential_state_v1)` (datum
module lane-declared per the CLG-15 product-schema row — the recorded A6
posture), `plutus(v3)`, `export_validator(credential_transition/1)`,
`traversal_bound(tx_signer/2, signatories_of(1))` — the bound is *used* (both
clauses call `tx_signer/2` at 198/215; LD-D2). LD-D3
`:- predicate/argument/determinism` directives throughout (149-169) are
CLG-12-sanctioned supplemental forms and are noted as such in LIMITATIONS.md:68.
Tag facts + `selected_*` dispatch over `tx_redeemer_constr/1` are the FC05
idiom (dispatch.clog:17-21 ↔ artifact 171-181). Head shape
`script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(…)))` is the
fixture's (fixture:10-17) with CLG-05 named ignores. `just(credential_state_active)`
puts a zero-ary datum constructor atom inside `just/1` — within the
schema-tag/arity-checked datum-term grammar (CLG-04), consistent with the
CU-024 (`lottery_state_empty/0`, `status_idle`) / CU-040 datum-constructor
convention, disclosed in header 116-122 and LIMITATIONS.md:69. Type atoms
`integer`, `payment_key_hash`, `tx_info` all attested (CLG-12's own example,
lines 280-282 of the style guide; wave usage CU-135:146/CU-019:71). No FC04
mint forms appear, so the W3 v3-pragma+mint composition hazard is moot. Grep
confirmed no `->`, `;`, `!`, `once`, `findall`, negation, aggregates, Mercury
declarations, or foreign-language forms anywhere in the artifact.

## Class 3 — Idiomaticity: PASS

Reads like the accepted CU-135/CU-138 family: same skeleton and comment voice,
deployment relations `out, semidet` (CU-135 `auction_end_time/1` mode), burn
carrier `in, semidet` consuming TxInfo (CU-135 `payout_settlement_honoured/1`
mode), tag tests `in, semidet` (FC05), policy-descriptive snake_case naming
throughout (CLG-14), percent-only comments with the FC05-style technical header
(CLG-01), CU-019 no-call-site treatment of `credName`/`ucToken` (header 89-91).
No non-idiomatic-but-legal construct to flag.

## Class 4 — Honesty: PASS

Audited every testable claim in SOURCE.md/LIMITATIONS.md (cardalog section) and
the artifact header; none credited as proof — all re-derived:

- All line citations verified true (Class 1 list; Credential.hs 35-49, 52-63
  [authority signs at :57], 66-73 [token = singleton of the authority's policy
  symbol under credName, n=1], 75-79 [tokenAccount]; OnChain.hs 73-75, 94,
  137-139, 140; ThreadToken.hs:99; TokenAccount.hs:14 — "Whoever owns the token
  can spend the outputs locked by the contract" — verifies the header's
  CU-152 "whoever-owns-the-token" reading directly in the pinned tree).
- Precedent citations verified: CU-135:137/CU-138:34,131 record the same
  unstableMakeIsData declaration-order assumption; CU-019/CU-020/CU-084
  (LIMITATIONS:10-16 — "value/mint predicates are pre-lock only")/CU-014
  (LIMITATIONS:14-15)/CU-016 (LIMITATIONS:12) burn/mint-gap records all exist;
  CU-123's clauseless-carrier convention exists (CU-123 .clog:62).
- The S5/S3 framework-mechanics gap is disclosed in both header (43-50, 98-106)
  and LIMITATIONS.md:66, and the round-1 wording contradiction (false
  "neither weaker nor stronger") is repaired in both places — the disclosure and
  the summary now agree.
- VERIFICATION.md's cardalog entry matches my reproduction byte-for-byte
  (command class, exit 1, `parse-rejected-route-prelock`, diagnostic), and the
  entry carries the honest post-revision re-gate annotation.
- Two minor non-blocking observations (recorded as findings below); neither is
  an overstated fidelity claim, a missing limitation, or fake verification
  data, so neither is a class-4 REJECT matter.

### Finding R2-1 (minor, non-blocking) — wrong precedent units named for `payment_key_hash` wave usage

LIMITATIONS.md:73 (cardalog, lane-uncertainties paragraph): "The
'payment_key_hash' type atom in :argument directives is attested by the CLG-12
sanctioned example and wave usage (CU-014/CU-138)…". Neither CU-014 nor CU-138
uses the atom — `grep -rn "payment_key_hash"` over both units' `.clog` and
LIMITATIONS.md returns zero hits (run this session). The claim's substance is
independently true — CLG-12's sanctioned example (style guide line 281) and
wave usage at CU-136:144, CU-139:173, CU-144:82,89, CU-019:71 and 8 more units
— so this is a citation slip in a controller-assembled reviewer note, not a
fabrication; the artifact itself makes no such citation and is unaffected.
Does not block acceptance; noted for the controller's records.

### Finding R2-2 (observation, non-blocking) — imprecise mechanism attribution for S2 vacuity

Header 32-34 says the S2 thread-token gate "is vacuous for Nothing via
threadTokenValueInner = mempty at 73-75". The operative vacuity is
`checkThreadToken Nothing _ _ _ = True` (ThreadToken.hs:99 — the S2 call at
OnChain.hs:121); OnChain.hs:73-75 is the companion fact that keeps the value
bookkeeping clean (stateValue at :125, valueWithToken at :134). The conclusion
(S2 vacuous for this machine) is true and verified; the named mechanism is the
companion truth rather than the direct cause. Prose precision only, no policy
impact; does not block. (Present in round 1 as well; not part of the r1
corrections.)

## Class 5 — License/provenance: PASS

Header (artifact 1-12) carries every required field: unit-id, corpus-row
CC-0147, source repo, pin, path, source sha256 (verified myself), Apache-2.0
(no user decision required), base commit `2c2700dcc4b…`, date 2026-09-27
(translation date, consistent with SOURCE.md; the 2026-09-28 revision is
separately and honestly dated in VERIFICATION.md's re-gate note), lane
`w3-cu-0147-cardalog` (matches the W3 lane-id convention — sibling W3 lanes
`w3-cu-00NN-cardalog` verified), reviewer `queued (a senior review is pending;
you never self-accept)` — correct for an unaccepted artifact at this round per
CLG-19.1 and the ask. SOURCE.md's cardalog section matches the artifact path
and purpose. No license hygiene issue (Apache-2.0, permissive).

## Class 6 — Parse evidence: PASS; a6_confirmed true

VERIFICATION.md:37-42 records the cardalog gate: command `cardalog check`
(via the installed binary), exit 1, `parse-rejected-route-prelock`
(re-gated post w3-r1-revise 2026-09-28), first diagnostic
`cardalog check: CLOG-LC2-E-PARSE: …CU-147…clog:134:45-134:45: invalid character '['`.
I reproduced it exactly (check 2): exit 1, identical diagnostic. The failing
character is the `[` of the `module/2` export list — the locked fixture's own
line-1 form (the fixture itself rejects at 1:33 with the same class, check 3;
same class as the HARNESS.md 2026-09-22 baseline quoted in the style guide's
read-first item 1). A6 condition (a): every locked-surface form used is
authority-sanctioned (Class 2). A6 condition (b): failure reproduced and
logged. → **a6_confirmed = true**, artifact records as accepted-pending-route.

## What I did NOT check

- VERIFICATION.md's cabol/pascard/adabasic/karda entries — other lanes' gates,
  out of this cardalog review's scope (only the cardalog entry was reproduced).
- The CU-152 TokenAccount artifact itself — only the underlying source rule
  (TokenAccount.hs:14) was verified in the pinned tree.
- CU-014/CU-016/CU-084 gap records were confirmed to exist and say what
  LIMITATIONS claims at grep/targeted-read level, not read in full.
- No dune/make builds were run (per the ask); the `cardalog` binary pre-existed
  as an intact symlink. No other route was run (`parse` is not a cardalog
  subcommand per the style guide's correction record; `check` is the route the
  ask names).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — out of bounds, read-only law.
- The round-1 reviewer's claim that the r1-era diagnostic read `131:45` was
  taken from the r1 dossier's own record; I verified only the current-bytes
  position (134:45) by reproduction.
