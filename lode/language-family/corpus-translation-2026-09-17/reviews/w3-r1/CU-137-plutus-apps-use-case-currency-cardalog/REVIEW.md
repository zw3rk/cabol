# REVIEW — CU-137-plutus-apps-use-case-currency x cardalog (W3 round 1)

**VERDICT: ACCEPT** (accepted-pending-route — a6_confirmed = true and the base-commit
`cardalog check` route rejects the locked surface, reproduced below).

- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2).
- Date: 2026-09-27 (review executed 2026-09-28 session).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Round: W3 review round 1 (campaign plan T-21). Reviewer is not the author lane.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes). Style authority: `sections/cardalog.md` (CLG-01..CLG-19).

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-137-plutus-apps-use-case-currency/CU-137-plutus-apps-use-case-currency.clog`
sha256 `135ee1aeedd0e5690282f1cf968817ed8c7c320c57eee87d0a0a087067203d46` —
recomputed this session, matches the ask.

## 0. Shape under review

104 lines: a 93-line `%` provenance/technical header, then exactly four code
directives and a closing comment — no clause, no fact:

```prolog
:- module(cu137_plutus_apps_use_case_currency, [one_shot_mint/1]).   % :94
:- use_module(cardano_plutus_v3).                                     % :95
:- plutus(v3).                                                        % :97
:- export_validator(one_shot_mint/1).                                 % :98
```

The source is a one-shot minting policy whose every leg is parameter-carried
(C0 mint-equality over `curAmounts`, C1 `spendsOutput` over the parameter
ref); the artifact takes the CLG-17 rung-(b) whole-policy reject-all posture.

## 1. Fidelity (blocking) — PASS

Source read IN FULL (193 lines) and hash-verified (§4 below). The on-chain
policy is `checkPolicy` (Currency.hs:86-107): leg C0 `expected == minted`
with `expected = currencyValue ownSymbol c` (73-77, 92-99, `traceIfFalse
"C0"`), leg C1 `V2.spendsOutput txinfo refHash refIdx` (103-105,
`traceIfFalse "C1"`), conjoined at 107; redeemer `()` ignored (87, second
arg `_`); parameters `curRefTransactionOutput`/`curAmounts` compile-time
applied via `PlutusTx.liftCode` (60-67, 109-113); no signer, deadline, or
spent datum is read — every one of these claims in the header
(`.clog:14-28`) was checked against the source lines and is accurate.

- Both policy legs recorded as inexpressible gaps: header `.clog:32-45`
  and `LIMITATIONS.md:62-64`. The inexpressibility is real: repo-wide grep
  of every `.clog` (corpus-idiomatic, `examples/family/contracts/`,
  `test/family/locked_fc01/`) for mint/spends/authority relations in code
  lines returns only module/predicate names and redeemer tag facts — no
  accepted artifact attests a mint-field or spends-output locked relation
  (only hits: CU-104/108/137/203 module+export names, CU-147
  `credential_authority` pkh relation, CU-131 `mint_tag`; FC04
  `authority_spent/2` is pre-lock, style guide stratum 2 / CLG-15).
- No policy-bearing literal exists in the source (all values are
  deployment parameters); none fabricated — CLG-10/CLG-19.3 honored
  (`.clog:66-71`).
- Purpose preserved: source is `MintingPolicy` (109); header purpose
  `minting` (`.clog:8`, `.clog:30`); no `spending_script` swap, no
  every-purpose `_ScriptInfo` accept (explicitly reasoned, `.clog:47-57`).
- Posture per CLG-17 rung (b): entry declared, no satisfying clause →
  rejects every context. Net relation stated and verified: "strictly
  stronger than the source" (`.clog:58-64`, `LIMITATIONS.md:65`) — the
  artifact's empty acceptance set is a subset of the source's, correct.
- Deviation from accepted precedents CU-201/CU-084 (both fail-open
  unconditional-accept heads, CU-201 `.clog:63-66`, CU-084 `.clog:73-77`)
  is justified on the record (`.clog:51-57`): those were pre-CLG-17
  postures; CLG-17(c) reserves documented fail-open for no-op-ish source
  accepts, which a real one-shot mint policy is not. Recorded
  justification ⇒ not an idiomaticity finding per the ask.
- k==0 / empty-map edge disclosed in `LIMITATIONS.md:71` ("subsumed under
  the same inexpressible C0 leg").

Non-blocking observation (no rubric class): the off-chain enumeration
(`.clog:73-81`) lists mintedValue/currencySymbol/currencyPolicyId,
CurrencyError, mintContract, SimpleMPS/CurrencySchema, mintCurrency but
not the `mkCurrency` smart constructor (Currency.hs:79-84). mkCurrency is
a pure parameter-record builder with no policy content; its two fields
ARE recorded as the parameters (`.clog:66-71`). The unit's pascard cell
did fold 73-84 together (`LIMITATIONS.md:30`). Prose completeness nit
only — not a fidelity break, no correction required for acceptance.

## 2. Surface legality (blocking) — PASS

Every code form is fixture-attested: `module/2` with export list
(fixture `family_vesting_claim.clog:1`), `use_module(cardano_plutus_v3)`
(:2), `plutus(v3)` (:5), `export_validator(claim/1)`-shaped export (:6),
`%` comments only (:9, CLG-01). Directive order matches CLG-02's locked
skeleton; datum module, `traversal_bound`, and LD-D3 directives are each
omitted WITH rule-grounded justification (`.clog:83-89`: no datum in a
minting policy; no clause enumerates — unused bounds are located errors
LD-D2/CLG-13; no user-defined relations). Phase 8 authority confirms the
locked spellings ("The exact locked module, imports, predicate
indicators, directives ... compile through Prolog grammar"; "Their public
spellings, declaration order where grammatical, module names ... are
locked"). No invented syntax (no cut/`;`/`->`/negation/aggregates/
`minting_script/1` approximation), no cross-language leakage, no foreign
comment markers. The clauseless exported entry is sanctioned by CLG-17
("reject-all as the entry relation ... and no satisfying clause") and
matches the accepted CU-095 precedent shape (export_validator + facts, no
clause; CU-095 `.clog:91,103-104`); CU-137 has no tag facts because its
source redeemer is unit `()` — nothing to keep. The W3-specific
v3-pragma-plus-mint-forms grammar-failure composition does not apply:
the artifact uses the pragma and zero mint forms.

## 3. Idiomaticity (quality) — PASS

Reads like the FC04/CU-095 minting family and the CU-104/CU-108 siblings:
snake_case module from the unit slug, policy-descriptive entry name
(`one_shot_mint` from OneShotCurrency), header technical summary in the
FC05 `dispatch.clog:1-3` style (CLG-01), rule ids cited throughout
(CLG-15/CLG-17/CLG-19.3/CLG-02/LD-D1/LD-D2/A2/A6). Two non-blocking
notes, neither REVISE-grade:

- **N-1 (informational):** lane token `w3-cu-0137-cardalog` (`.clog:11`)
  vs CLG-19.2's literal `wave-<unit-slug>-cardalog`. The `w3-` spelling is
  used wave-wide (CU-095/104/108 identically) and the identical token
  question is disclosed in this unit's own LIMITATIONS (adabasic section,
  `LIMITATIONS.md:47`, "controller reconciliation, as with W2's O-2") —
  i.e. already adjudicated for the campaign. Unit-based, matches the
  retired-`pilot-cc-NNNN` fix's intent.
- **N-2 (informational):** the header cites same-wave siblings
  CU-104/CU-108 as precedent (`.clog:51`) while their own reviews are
  concurrent with this one. Provenance nuance in prose only; the prior-
  wave anchors actually load-bearing here (CU-017 pattern, CU-095
  whole-policy, CU-019/CU-084/CU-201 dispositions) are prior-wave.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was
audited; none overstated, none fabricated:

- Source sha256: recomputed → `8583f2176221615bb54b33b6a437fd87150385b6fa8d0db8da41c893e11c3d28`,
  exact match to SOURCE.md:9, header `.clog:6,71`, and the corpus row.
- Artifact sha256: recomputed → matches the ask's `135ee1ae…3d46`.
- All source line citations checked line-by-line: 60-67, 64, 73-77, 86-107,
  87, 92, 93, 97-99, 103-105, 107, 109-113, 113, 129-136, 138-146,
  153-171, 175-184, 187-193 — all accurate (e.g. "second argument `_`"
  at :87 ✓; `mkUntypedMintingPolicy` at :111, `liftCode` at :113 ✓).
- "No signer, deadline, or spent datum is read" — verified against
  checkPolicy's body (reads only txInfoMint, spendsOutput,
  ownCurrencySymbol).
- HARNESS.md baseline claim (`.clog:90-92`) — verified:
  `HARNESS.md:74` records `cardalog check — exit 1, CLOG-LC2-E-PARSE
  ... 1:33 invalid character '['` dated 2026-09-22, and I reproduced the
  fixture's rejection itself (§6).
- "unattested in every canonical .clog" (minting narrowing, mint field,
  spendsOutput) — verified by repo-wide grep (§1); the only
  authority_spent/mints_exactly_one occurrences are the pre-lock FC04
  `port.clog:3-4` facts, exactly as the header says (`.clog:40-44`).
- Reviewer field `queued` is correct for a first-round artifact
  (`.clog:12`; ask: queued-plus-reviewer-id only after an earlier round).

## 5. License / provenance (blocking) — PASS

Header block complete per A1/CLG-01: unit-id, corpus-row CC-0137, repo
`IntersectMBO/plutus-apps`, pin `dbafa0ffdc1b`, path, source sha256,
license `Apache-2.0` (permissive — no GPL/AGPL hygiene issue), purpose,
base commit, date 2026-09-27, lane, reviewer (`SOURCE.md:3-12`
consistent). Apache-2.0 matches the corpus row.

## 6. Parse evidence (blocking) — PASS, reproduced

VERIFICATION.md (`:37-43`) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and first diagnostic. I reproduced it
myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-137-plutus-apps-use-case-currency/CU-137-plutus-apps-use-case-currency.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-137-plutus-apps-use-case-currency/CU-137-plutus-apps-use-case-currency.clog:94:48-94:48: invalid character '['
EXIT=1
```

Identical to the recorded diagnostic; the failing token is the `[` of the
`module/2` export list on the file's first code line (col 48 = the `[`
after `cu137_plutus_apps_use_case_currency, `). The locked fixture fails
the same way at its own module list — reproduced:

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1
```

(fixture sha256 `a806be07…2ff5`, matches style guide line 7.) So the
rejection is the pre-lock route rejecting the locked module surface
itself — evidence under A6, not a defect.

## A6 determination

- (a) Every locked-surface form used is authority-sanctioned: module/2
  (fixture:1), use_module (fixture:2), plutus(v3) (fixture:5),
  export_validator/1 (fixture:6), % comments (fixture:9, CLG-01);
  clauseless entry per CLG-17; nothing else appears in the file.
- (b) The parse failure is logged in VERIFICATION.md and independently
  reproduced above.

**a6_confirmed = true** → verdict recorded as ACCEPT with the route still
rejecting ⇒ accepted-pending-route per the verdict law.

## Checks run (this session, by me)

1. `shasum -a 256` on the artifact, the pinned corpus source, and (for
   the dossier) all unit companions + fixture + style guide — see
   `SHA256SUMS`.
2. Read the corpus source `plutus-use-cases/src/Plutus/Contracts/Currency.hs`
   in full (193 lines) and audited every header/LIMITATIONS line citation.
3. `_build/install/default/bin/cardalog check <CU-137 artifact>` → exit 1,
   `CLOG-LC2-E-PARSE ... :94:48-94:48: invalid character '['`.
4. `_build/install/default/bin/cardalog check <locked fixture>` → exit 1,
   `CLOG-LC2-E-PARSE ... :1:33-1:33: invalid character '['`.
5. Repo-wide grep over all `.clog` (corpus-idiomatic, family contracts,
   locked fixture) for mint/spends/authority relations in code lines.
6. Read in full: REVIEW-RUBRIC.md, sections/cardalog.md, locked fixture,
   FC04 cardalog port.clog, CU-104/108/095/201/084/017/019 cardalog cells
   (code sections + posture prose), VERIFICATION/SOURCE/LIMITATIONS of
   this unit, and the Phase 8 authority's CardaLog sections (lock scope,
   boundary gate, LD-D1/LD-D2, coverage note).
7. HARNESS.md cardalog baseline lines verified (:25, :42, :74).

## What I did NOT check

- The other four language cells of this unit (cabol/pascard/adabasic/
  karda artifacts and their VERIFICATION entries) — out of scope for this
  cardalog review; their recorded exits were not re-run.
- The checker's post-parse semantic passes (LD-D1..D-D4 gate behavior on
  a clauseless entry) — unreachable today because the pre-lock route
  rejects at the module `[` before any semantic analysis; I did not build
  or modify anything (dune build/make prohibited).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — never touched, per law;
  the CC-0137 row data was taken from the ask.
- Plutus V3 TxInfo field indices asserted in prose ("mint is field 4")
  — header prose only, no code reads any field, not policy-bearing.
- The translator's self-report — not in the repo, not requested, not
  reconstructed (plan §9 bias control).

## Findings

None blocking. Informational only: N-1 lane-token spelling (§3),
N-2 same-wave precedent citations in prose (§3), and the mkCurrency
prose-enumeration nit (§1). No corrections required.
