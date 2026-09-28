# REVIEW — CU-141-plutus-apps-use-case-game x cardalog (W4 round 1)

**VERDICT: ACCEPT** (accepted-pending-route — a6_confirmed = true and the base-commit
`cardalog check` route rejects the locked surface, reproduced below).

- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  (fourth substitution, after the Kimi allowance was exhausted; CLAUDE.md). Reviewer is
  not the author lane.
- Date: 2026-09-28. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified present: `git log --oneline -1 2c2700dcc` → "review(stage0): accept finite
  R4 exit correction"). Round: W4 review round 1 (campaign plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes). Style authority: `sections/cardalog.md` (CLG-01..CLG-19), locked fixture
  `test/family/locked_fc01/family_vesting_claim.clog`, FC00–FC07 canonicals, Phase 8
  authority LD-D1..LD-D4.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-141-plutus-apps-use-case-game/CU-141-plutus-apps-use-case-game.clog`
(128 lines: 97-line `%` header, blank, 30 code lines) — sha256 recomputed this session:

```
825ffa3774faad31f3e4cc8028d4c9a31c1a5500882b3fcd9f854627646d8b2f  (matches the ask)
```

## 0. Shape under review

Code (`.clog:99-128`), in full:

```prolog
:- module(cu141_plutus_apps_use_case_game, [game_guess/1]).   % :99
:- use_module(cardano_plutus_v3).                              % :100

:- plutus(v3).                                                 % :102
:- export_validator(game_guess/1).                             % :103

:- predicate(guess_verified/1).                                % :112
:- argument(guess_verified/1, 1, tx_info, in).                 % :113
:- determinism(guess_verified/1, semidet).                     % :114

game_guess(                                                    % :123
    script_context(TxInfo,
                   _Redeemer,
                   spending_script(_TxOutRef, _Datum))
) :-
    guess_verified(TxInfo).                                    % :128
```

The source's entire on-chain policy is `mkValidator _ hs cs _ = isGoodGuess hs cs`
with `isGoodGuess (HashedString actual) (ClearString guess') = actual == sha2_256 guess'`
(Alonzo.hs:119-125). Both halves of that single check are inexpressible on the locked
surface, so the artifact takes the CLG-17 rung-(b) whole-policy fail-closed posture via
a declared, clauseless carrier — the accepted CU-123/CU-135 carrier pattern.

## 1. Fidelity (blocking) — PASS

Source read IN FULL (202 lines, no trailing newline; entire file read this session)
and hash-verified (§6). Every header/LIMITATIONS line citation was audited
individually against the source:

- `mkValidator` ignores GameParam and ScriptContext (`mkValidator _ hs cs _`,
  Alonzo.hs:121) ✓; policy = `isGoodGuess` only (123-125) ✓. "The GameParam parameter
  is not used in the validation" is the source's own comment (115-118) ✓.
- The one policy leg — digest equality against `sha2_256` of the redeemer — is
  recorded as inexpressible twice, with rule grounding: hash relation gap
  (`sha256_eq/2` pre-lock FC06 only — verified: FC06 `dispatch.clog:12` declares it,
  `:23` uses it, and repo-wide grep shows `sha256_eq` in NO corpus `.clog` code line,
  only in `%` comments of CU-001/012/020/021/022/023/024/026/047/051/086/117/141/142/149)
  and redeemer-payload gap (CLG-15 redeemer-pattern row; ClearString is a newtype over
  BuiltinByteString with `deriving newtype (PlutusTx.ToData, …)`, Alonzo.hs:87-88 —
  no Constr tag, so unlike CU-021's GUESS there is correctly NO fabricated tag fact).
- Datum treatment: HashedString is likewise a bare newtype bytestring (Alonzo.hs:82-83);
  no compound schema exists to import, the datum slot rides as the named ignore
  `_Datum` (schema-checked, LD-D1/CLG-05) — the accepted CU-148 pilot and CU-001 (W1)
  precedent spelling for a datum with no decodable compound form. Wrapping the digest
  in an invented one-field datum compound would have asserted a Constr wire shape the
  source lacks (the pascard/karda siblings reshaped and disclosed; this surface chose
  the no-claim spelling, which is stricter, not looser). Verified consistent.
- Purpose preserved and never swapped: corpus row CC-0141 script purpose "Spending"
  (catalogue/tables/contract_catalogue.csv:142, read this session); header purpose
  `spending` (`.clog:8,28`); head states it structurally via `spending_script/2`.
  The header's "a full read of the pinned file found no minting policy" is accurate —
  no minting policy exists in Alonzo.hs.
- Posture per CLG-17 rung (b) with the net-relation sentence required by CLG-17:
  "net acceptance strictly stronger than the source" (`LIMITATIONS.md:65`, header
  `.clog:63-67`). Verified correct: the artifact's empty acceptance set is a strict
  subset of the source's (source accepts exactly correct-guess spends; artifact
  accepts nothing, rejects nothing extra-legally). Rung (c) fail-open correctly ruled
  out (the source leg is preimage knowledge, not a no-op accept). The carrier
  `guess_verified/1` has declarations but no clauses → no solutions → the single
  clause never succeeds → the exported entry rejects every context (LD-D1 semantics).
- GameParam (payeePkh, startTime) dropped, not relocated, no literal fabricated:
  faithful, because the source validator never reads it (121) and its documented role
  is script-address parameterization (115-118); datum relocation would alter the
  bare-bytestring datum ABI (would change policy). CLG-19.3 honored; consistent with
  the unit's pascard/adabasic/karda siblings (their LIMITATIONS sections state the
  same reading).
- Off-chain remainder (lock/guess endpoints 166-186 with `yieldUnbalancedTx` and
  `fundsAtAddressGeq`, `hashString`/`clearString` 135-141, `findSecretWordValue`/
  `secretWordValue` 189-197, `selectList` loop 199-202, `covIdx` 129-131, address/
  instance helpers 101-113) — all correctly out of artifact scope (CU-148 convention).
  The header's off-chain hash computation note (digest precomputed at lock time,
  `LIMITATIONS.md:69`) is accurate (hashString 135-136, mustPayToTheScriptWithDatumInTx
  170).
- No `traversal_bound/2` declared, justified: no clause enumerates signatories (unused
  bounds are located errors, LD-D2/CLG-13) — same as accepted CU-123/CU-135/CU-137.
- Every source line number cited in the header was checked: 21-29, 72-77, 80, 82-83,
  87-88, 96-99, 101-113, 115-121, 123-125, 129-131, 135-141, 144-163, 151, 166-171,
  170, 174-186, 183, 189-197, 199-202 — all accurate.

## 2. Surface legality (blocking) — PASS

Every code form is authority-sanctioned; none invented:

- `module/2` with `[Entry/1]` export list — fixture:1 (identical shape).
- `use_module(cardano_plutus_v3)` — fixture:2.
- `plutus(v3)` — fixture:5. `export_validator(game_guess/1)` — fixture:6 shape
  (LD-D1: one ground V3 context argument, semidet, solution=accept/no-solution=reject).
- Directive order matches CLG-02's locked skeleton exactly (module → schema module →
  [datum module] → plutus → export → [bounds]); datum module and traversal_bound each
  omitted WITH rule-grounded justification in the header (`.clog:89-93, 77-79`).
- `:- predicate/1`, `:- argument/3`, `:- determinism/2` — LD-D3's own example forms
  (authority HTML :815-845); type atom `tx_info` appears in LD-D3's example itself;
  CLG-12 sanctions them as authority-supplemental. Mode `in` is consistent with the
  call site `guess_verified(TxInfo)` where TxInfo is bound by the head — the exact
  error class CU-123 r1 F-1 caught (declaration `in` called unbound) is NOT present.
- Head pattern `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))`
  — fixture:10-15 shape; `_Datum` named-ignore on the datum slot is the accepted
  CU-148 (pilot r1 ACCEPT) / CU-001 (W1 r1 ACCEPT) spelling; all three ignores are
  used once each, never rebound (CLG-05).
- Clauseless declared carrier — accepted precedent CU-123 r2 / CU-135 r2 (both
  `payout_settlement_honoured/1` with `tx_info, in` + `semidet`, no clauses).
- `%` comments only (97 lines, all `%`-prefixed); no `/* */`, `#`, or q-forms; no
  cut/`;`/`->`/negation/aggregates/`findall`; no Mercury syntax; no host-language
  imports; no inline schema declarations; no cross-language leakage; single module.
- Wave-relevant mint-forms check: the artifact uses the v3 pragma and ZERO mint forms
  (no `Context.Tx.MintsExactlyOne`/`AuthoritySpent` analogues) — the known
  v3-pragma-plus-mint-forms grammar-failure composition cannot arise.

## 3. Idiomaticity (quality) — PASS

Reads like the accepted same-repo family (CU-135/CU-137/CU-148) and the FC canonicals:
snake_case module from the unit slug (`cu141_plutus_apps_use_case_game`, matching
CU-135's `cu135_…` pattern), policy-descriptive entry (`game_guess/1`) and carrier
(`guess_verified/1`) names (CLG-14), header technical summary in the FC05
`dispatch.clog:1-3` style with rule ids throughout (CLG-01), CLG-17 net-relation
sentence present, lane id `w4-cu-0141-cardalog` matches the wave-wide spelling
(CU-142/144/145/146/150/153/157/225 identical pattern; W3's accepted CU-137 used
`w3-cu-0137-cardalog`). The single-clause simplicity is faithful to the source's
single-check policy.

One informational note, not REVISE-grade:

- **N-1 (informational):** CLG-12 says of the LD-D3 directive forms "note that in
  `LIMITATIONS.md` when used". CU-141 carries that note in the artifact header
  (`.clog:91-93`: "the one helper carries LD-D3 directive declarations (CLG-12:
  authority-sanctioned supplemental forms, not fixture-attested)") but the cardalog
  section of `LIMITATIONS.md` does not repeat it (its `:67` names the carrier and
  `:70` records the unit-wide accepted-pending-route status). Accepted precedent is
  mixed: CU-123 (`LIMITATIONS.md:56`) and CU-135 (`:48`) and same-wave CU-142
  (`:90`) carry the note in LIMITATIONS.md, while the accepted pilot CU-148 carried
  it nowhere. The substance is on the record inside the unit, so no correction is
  required for acceptance; if the controller wants uniformity, fold this sentence
  into the cardalog section: "LD-D3 directive forms are authority-sanctioned
  supplemental, not fixture-attested (CLG-12)."

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited; none
overstated, none fabricated:

- Source sha256 recomputed → `7f54f265ffa2d2837913421ac50fc6d7699d041064537edcac34962e8dd9e044`,
  exact match to SOURCE.md:9, header `.clog:6`, and the corpus pin. Artifact sha256
  recomputed → matches the ask (`825ffa37…d8b2f`).
- All header line-citations verified (§1). The V2-source-on-v3-schema-path rendering
  is disclosed as a lane uncertainty (`LIMITATIONS.md:72`) with the same-repo
  precedent chain (CU-135/CU-137/CU-148) — accurate; ScriptContextV2 is at
  Alonzo.hs:59.
- The newtype-encoding reading ("bare bytestring from PlutusTx newtype-derived
  ToData", `LIMITATIONS.md:72`) is flagged by the unit itself as a reading; I
  verified the underlying facts: `deriving newtype (PlutusTx.ToData, …)` at
  Alonzo.hs:82-83 and 87-88. Newtype-derived ToData delegates to the underlying
  BuiltinByteString encoding — standard consequence of the deriving clause; and the
  unit correctly notes the fail-closed posture is invariant to that reading.
- No verification data fabricated: VERIFICATION.md records the parse gate honestly,
  including "per the work order this lane ran no builds, parsers, or compilers" being
  stated in the artifact header — while VERIFICATION.md records the run "(executed
  via _build/install/default/bin/cardalog, snapshot copy)". That pairing matches the
  W2/W3 convention (controller-side mechanical run recorded separately from the
  lane's no-build posture) and the diagnostic matches my own reproduction exactly
  (§6).
- Net-relation claim ("strictly stronger") verified true (§1).
- Reviewer field reads `queued (a senior review is pending; you never self-accept)`
  (`.clog:12`) — first-round artifact, `queued` base token correct per the ask; the
  parenthetical spelling is used by 55 corpus `.clog` headers including accepted
  CU-021/CU-014 (not a self-accept).

## 5. License / provenance (blocking) — PASS

Header block complete per A1/CLG-01: unit-id CU-141-plutus-apps-use-case-game,
corpus-row CC-0141, repo IntersectMBO/plutus-apps, pin dbafa0ffdc1b, source path
`plutus-use-cases/src/Plutus/Contracts/Game/Alonzo.hs`, source sha256 (verified),
license Apache-2.0, purpose spending, base commit 2c2700dcc (verified in git), date
2026-09-28, lane w4-cu-0141-cardalog, reviewer queued. SOURCE.md:3-12 consistent.
License verified against the pinned checkout: `repositories/IntersectMBO/plutus-apps/
dbafa0ffdc1b/LICENSE` is the Apache License Version 2.0 text; Apache-2.0 is
permissive — no GPL/AGPL hygiene issue, no user decision needed. Corpus row CC-0141
metadata (contract "plutus-apps use case — Game", use case "State-machine game",
purpose Spending) matches the catalogue (contract_catalogue.csv:142) and W4-selection
row 141.

## 6. Parse evidence (blocking) — PASS, reproduced

VERIFICATION.md `:37-43` records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and first diagnostic. I reproduced it myself from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-141-plutus-apps-use-case-game/CU-141-plutus-apps-use-case-game.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-141-plutus-apps-use-case-game/CU-141-plutus-apps-use-case-game.clog:99:44-99:44: invalid character '['
EXIT=1
```

Identical to the recorded diagnostic (the ask's quoted span `99:44-99:4` is one
character short of both VERIFICATION.md and my reproduction — a transcription
truncation in the ask, not in the artifact's record). The failing token is the `[`
of the `module/2` export list on the file's first code line (col 44 = the `[` after
`cu141_plutus_apps_use_case_game, `) — the identical locked form the byte-locked
fixture itself fails on, reproduced:

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1
```

(fixture sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`,
matches the style guide's pin at sections/cardalog.md:7.) HARNESS.md baseline
(:25,:42,:74) records exactly this route behavior dated 2026-09-22. The rejection is
the pre-lock route rejecting the locked module surface itself — evidence under A6,
not a defect.

## A6 determination

- (a) Every locked-surface form used is authority-sanctioned: module/2 + export list
  (fixture:1), use_module (fixture:2), plutus(v3) (fixture:5), export_validator/1
  (fixture:6), % comments (fixture:9 / CLG-01), LD-D3 directive declarations with
  `tx_info` type atom (authority LD-D3 example; CLG-12), script_context/3 +
  spending_script/2 + named-ignore head (fixture:10-15; CLG-04/CLG-05; CU-148/CU-001
  accepted `_Datum` precedent), clauseless carrier (CU-123 r2 / CU-135 r2 accepted
  precedent). Nothing else appears in the file.
- (b) The parse failure is logged in VERIFICATION.md and independently reproduced
  above, including the fixture cross-check.

**a6_confirmed = true** → verdict recorded as ACCEPT with the route still rejecting
⇒ accepted-pending-route per the verdict law.

## Checks run (this session, by me)

1. `shasum -a 256` on the artifact (`825ffa37…d8b2f`, matches ask), the pinned corpus
   source (`7f54f265…9e044`, matches SOURCE.md/ask), the locked fixture
   (`a806be07…2ff5`, matches style-guide pin) — plus dossier SHA256SUMS for all
   companions.
2. Read the corpus source `Alonzo.hs` IN FULL and audited every header/LIMITATIONS
   line citation individually.
3. `_build/install/default/bin/cardalog check <CU-141 artifact>` → exit 1,
   `CLOG-LC2-E-PARSE … :99:44-99:44: invalid character '['` (exact reproduction).
4. `_build/install/default/bin/cardalog check <locked fixture>` → exit 1,
   `CLOG-LC2-E-PARSE … :1:33-1:33: invalid character '['`.
5. Repo-wide greps over `.clog` corpus + family contracts + fixture: `sha256_eq`
   (comment-only everywhere in corpus code), `_Datum` spending heads (11 accepted
   precedents), `tx_info, in` argument usage (23 artifacts), reviewer-field and
   lane-id spellings, LD-D3/CLG-12 note placement (CU-123/135/142 vs CU-148/141).
6. Read in full: REVIEW-RUBRIC.md, sections/cardalog.md, locked fixture, this unit's
   SOURCE.md/LIMITATIONS.md/VERIFICATION.md; code+prose of precedents CU-001, CU-021,
   CU-123, CU-135, CU-137, CU-148 (and CU-142/CU-144 spot checks); Phase 8 authority
   LD-D1..LD-D4 sections; HARNESS.md cardalog baseline; W4-selection row 141; corpus
   catalogue row CC-0141; plutus-apps LICENSE at the pin; `git log -1` of the base
   commit.
7. Prior-wave verdict confirmations for every cited precedent: CU-001 cardalog
   (w1-r1 ACCEPT), CU-021 cardalog (w1-r2 ACCEPT), CU-123 cardalog (w2-r2 ACCEPT),
   CU-135 cardalog (w2-r2 ACCEPT), CU-137 cardalog (w3-r1 ACCEPT), CU-148 cardalog
   (pilot-r1 ACCEPT, zero findings).

## What I did NOT check

- The other four language cells of this unit (cabol/pascard/adabasic/karda artifacts
  and their VERIFICATION entries) — out of scope for this cardalog review; their
  recorded exits were not re-run. (Their LIMITATIONS sections were read only where
  cited for cross-sibling consistency of the GameParam reading.)
- The checker's post-parse semantic passes (mode/determinism/bound validation on a
  clauseless carrier) — unreachable today: the pre-lock route rejects at the module
  `[` before any semantic analysis; I built nothing (dune build/make prohibited).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — never touched; none are present in
  this working tree to read, so precedent acceptance was confirmed from the review
  dossiers under `reviews/` instead.
- The `dune exec cardalog -- check` spelling itself (VERIFICATION's nominal command)
  — I ran the installed binary `_build/install/default/bin/cardalog` directly, the
  same execution path VERIFICATION.md records for its snapshot run; no dune.
- The future locked-surface question of whether an eventual hash relation would take
  bytes or string operands — explicitly undecided in LIMITATIONS.md:72 and not
  policy-bearing today (the carrier declares no operand typing).
- The translator's self-report — not in the repo, not requested, not reconstructed
  (plan §9 bias control). SOURCE.md/LIMITATIONS.md claims were audited against
  reality, not credited.

## Findings

None blocking. Informational only: N-1 — CLG-12's "note that in LIMITATIONS.md when
used" is satisfied in the artifact header (`.clog:91-93`) rather than in
LIMITATIONS.md's cardalog section; accepted precedent is mixed (CU-123/135/142 have
it in LIMITATIONS.md, accepted pilot CU-148 has it nowhere); one optional sentence
supplied in §3. No corrections required.
