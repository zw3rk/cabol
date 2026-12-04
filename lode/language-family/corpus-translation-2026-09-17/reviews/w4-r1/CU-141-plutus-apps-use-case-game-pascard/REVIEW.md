# Senior review — CU-141-plutus-apps-use-case-game × pascard (W4 round 1)

**Verdict: ACCEPT** — parsed-clean; zero findings in all six rubric classes.
**a6_confirmed: true** (every form authority-sanctioned; parse gate reproduced below; no parse failure to log — the route accepts this route-register artifact, as the style guide's parse-gate note predicts).

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date 2026-09-28.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c36f → recorded correctly as `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` in header/SOURCE.md/VERIFICATION.md (matches the ask).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes), style guide `sections/pascard.md` (PAS-01..PAS-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-141-plutus-apps-use-case-game/CU-141-plutus-apps-use-case-game.pascard` (72 lines).
- Source of record: `.../repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Game/Alonzo.hs` (203 lines), read in full this session.

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `289af0e005ff41d9c5eb61f1bb34c3ae20a48c4af192aa04a304af969b77364d` — matches the ask's expected hash.
2. `shasum -a 256` on the local source → `7f54f265ffa2d2837913421ac50fc6d7699d041064537edcac34962e8dd9e044` — matches the ask, SOURCE.md:9 and the artifact header (`source-sha256:`).
3. Read `Alonzo.hs` in full (203 lines) — sha verified before reading; every line reference cited by the artifact/limitations re-checked against it (see fidelity below).
4. Read the artifact in full; read SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
5. Reproduced the parse gate exactly as the ask names it:
   `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-141-plutus-apps-use-case-game/CU-141-plutus-apps-use-case-game.pascard`
   → output `name: PlutusAppsUseCaseGame` / `params: [Context]` / `body: [require; accept]`, **exit 0**. This reproduces VERIFICATION.md's pascard entry (exit 0, mechanical state parsed-clean, first diagnostic line `name: PlutusAppsUseCaseGame`) exactly. No dune build or make was run; the installed binary was present and current enough to produce the recorded result.
6. Read the locked exemplar `test/family/locked_fc01/family_vesting_claim.pascard` and the canonical examples FC00 (`examples/family/contracts/FC00-always-accept/pascard/port.pascard`), FC01-claim, FC06-port, FC07-port in full.
7. Precedent verification (read in full or grepped): CU-135 `.pascard` (W2, shell 1, snake_case fields `end_time`/`highest_bid`/`highest_bidder`), CU-149 `.pascard` + LIMITATIONS (shell 1; `apAsset drops with the inexpressible Value legs it gates`, LIMITATIONS:16,33), CU-024 `.pascard` (`player_one_secret: PaymentKeyHash;` consumed by `require Context.Redeemer.Sha256(Datum.player_one_secret);`), CU-021:67 / CU-022:80 (`Context.Redeemer.Sha256(...)`).
8. Lane-id convention survey: `grep -h "^   lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/[A-Z]*.pascard` → W4 artifacts carry `w4-cu-NNNN-pascard` (0132/0141/0142/0146/0150/0157...), W3 `w3-cu-NNNN-pascard`, W2 `w2-cu-NNN-pascard`. The artifact's `lane: w4-cu-0141-pascard` matches its wave exactly.
9. Phase 8 authority (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`) scanned for PasCard constraints: it locks the FC01 locked-register fixture (uses/plutus v3/typed params/two `as` casts) and LD-P2/P3/P4 supplemental forms; nothing there impinges on route-register shell-1 forms. LD-P3 (PaymentKeyHash explicit typed constructor) governs key-hash **literals**; this artifact carries none.
10. `grep -n "CU-141\|CC-0141" waves/W4-selection.md` → row confirmed at :75 (`CU-141-plutus-apps-use-case-game | CC-0141 game state machine | Apache-2.0`), substantiating SOURCE.md's W4/T-19 claim for this unit.

## Class 1 — Fidelity (blocking): PASS

The source's entire on-chain policy is one leg: `mkValidator _ hs cs _ = isGoodGuess hs cs` (Alonzo.hs:120-121) with `isGoodGuess (HashedString actual) (ClearString guess') = actual == sha2_256 guess'` (:123-125). The artifact spells exactly that leg:

- `require Context.Redeemer.Sha256(Datum.secret_hash);` (artifact :70) — same hash family (sha2_256 **is** SHA-256; the `Sha256` predicate is the family's only evidenced spelling, FC06:18), same operand positions (digest in datum, guess in redeemer — typed datum `HashedString`, redeemer `ClearString` per Alonzo.hs:96-99). The source relation `actual == sha2_256 guess'` and the artifact's predicate read `sha256(redeemer) == datum digest` are the same equation.
- Nothing added: the source validator ignores the ScriptContext entirely (the fourth `_` in :121); correspondingly the artifact has no signature/interval/value/output/mint check, exactly as its header states ("The source carries no signature, validity-interval, value, output, or mint constraint; none is added") — verified true against :120-125.
- GameParam (`gameParamPayeePkh`, `gameParamStartTime`, :72-77) is dropped, not relocated. The source itself documents it as validation-unused, script-address parameterization only (:115-118 — verified verbatim). Recorded in LIMITATIONS (pascard §:21) with the PAS-21(3) reasoning (relocation would add fields absent from the source's single-field HashedString datum ABI for zero policy content) and the CU-149 precedent — which I verified: CU-149 pascard header :34 `apAsset drops with the inexpressible Value legs it gates`, and CU-149's per-language limitations record the same relocation-vs-drop split (relocate where policy content exists, drop where it does not). GameParam has no policy content at all, so the drop is the faithful analog. No key-hash or time literal invented.
- Datum wire shape: source `HashedString` newtype over `BuiltinByteString` (:82-83, verified) → one-field record `GameDatum { secret_hash }`. Recorded coarsening (LIMITATIONS :22). The surface evidences datums only as records (FC01/FC05/FC06/FC07; PAS-04) — no bare-bytestring datum form exists in either register, so this is the expressible subset, not a silent simplification.
- Redeemer wire shape: source `ClearString` bare bytestring (:87-88) → unconstrained redeemer consumed only through the Sha256 predicate. Recorded (LIMITATIONS :24) with the correct rule cite (PAS-13: "the redeemer carries operands only through these predicate checks"). No enum is declared — correct: the source redeemer is a single payload, not a constructor enum, so PAS-18 has no wire order to preserve (FC02 is the payload-without-enum precedent). No case dispatch written — matches the source having no dispatch.
- Off-chain machinery not translated, all with accurate line refs I re-verified against the source: hashString/clearString :135-141, lock/guess endpoints :166-186 (lock :166-171, guess :174-186), findSecretWordValue/secretWordValue :189-197, contract loop :199-202, covIdx :129-131. All are wallet/PAB host effects (logInfo, endpoint, fundsAtAddressGeq, yieldUnbalancedTx, selectList) with no on-chain policy — correctly out of scope under PAS-15(14)/A7, and recorded.
- Purpose: spending, preserved (typed spend validator used with mustPayToTheScriptWithDatumInTx / spendUtxosFromTheScript, :170/:183). Not swapped; no dual-purpose issue.
- Net-relation sentence present and accurate: "neither weaker nor stronger — the single source leg is the whole artifact policy, same hash family, same operand positions" (LIMITATIONS :28). On the artifact's own datum ABI the leg is identical to the source's; PAS-19's requirement for the direction sentence is met.

## Class 2 — Surface legality (blocking): PASS

Every form is in the sanctioned route register (style-guide register 2):

- Shell = PAS-17 shell 1 exactly: `program N;` / `params Context` / `type … record … end;` / `begin … end.`, NO era clause, NO purpose clause (purpose lives in the header). Clause order matches CU-005/CU-017 (the rule's own DO cites) and the same-source-family W2 siblings CU-135/CU-149, which I read in full — the header's "CU-135/CU-149 sibling shape" claim is true. No hybridization (the systematic W1 failure PAS-17 pins shut).
- `type GameDatum record … end;` multi-line with field-semicolon — FC01-claim:3-6 form; `PaymentKeyHash` is an evidenced field type (PAS-04; FC01/FC05/FC06).
- `require Context.Redeemer.Sha256(Datum.secret_hash);` — FC06-port:18 verbatim form (`require Context.Redeemer.Sha256(Datum.hashlock);`), PAS-13 DO. Implicit `Datum.<field>` access is the FC01:8 route-register form (PAS-05 DO, route register).
- Final bare `accept` then `end.` — PAS-07; body is exactly `[require; accept]` per my parse run.
- No invented syntax, no cross-language leakage, no `reject(`/`if`/loops/`and`/`or`/arithmetic, no dossier-only forms, no free identifiers, no `uses` modules. Grep-level scan of the 72 lines confirms the token inventory is exactly: program/params/type record/PaymentKeyHash/end/begin/require/Context.Redeemer.Sha256/Datum.secret_hash/accept/end.
- Route note (per the ask): the artifact parses clean (exit 0) because it is a route-register artifact — the style guide's parse-gate note says route-register artifacts "are expected to parse". A3 is judged by sanction, which holds; there is no old-register/locked-register mixing to explain the clean parse (no era clause, no `uses`, no `as` casts — nothing from the locked register appears).
- Wave-relevant minting note: not applicable — this is a spending artifact with no FC04 mint forms and no v3 pragma; the known `plutus v3` + mint-forms grammar failure cannot arise here.

## Class 3 — Idiomaticity (quality): PASS (no findings)

- Program name `PlutusAppsUseCaseGame` — PascalCase from the unit slug, matching the sibling convention (`PlutusAppsUseCaseAuction`, CU-135).
- Type `GameDatum` PascalCase; field `secret_hash` lowercase — multi-word record fields in snake_case are the established campaign convention (CU-135 `end_time`/`highest_bid`/`highest_bidder`; CU-149 `payout_time`; CU-024 `player_one_secret`), consistent with PAS-14's lowercase-fields rule as applied across accepted artifacts. No deviation from accepted precedent.
- One `require` per line, final bare `accept`, no-parens route-register `require` spelling consistent throughout the file (PAS-07's "pick the file's register and stay consistent").
- Header is the PAS-02 `(** … *)` form with strategy + datum-ABI narration, the FC05/FC06 convention.
- No non-idiomatic-but-legal constructs found; nothing to rewrite.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md and LIMITATIONS.md (pascard section) audited against reality; none overstated, none missing that I could find:

- All source line references check out exactly: :82-83 (HashedString newtype), :87-88 (ClearString), :96-99 (DatumType/RedeemerType), :115-118 (GameParam unused in validation — verbatim in the source), :120-125 (mkValidator/isGoodGuess), :129-131 (covIdx), :135-141, :166-186, :188-197, :199-202 (off-chain), :59 + :29 (ScriptContextV2 / "Alonzo version" era claim).
- "FC06 hashlock precedent; CU-024 same choice" for PaymentKeyHash-typed sha2_256 digests — verified: CU-024 `.pascard:62,70` (`player_one_secret: PaymentKeyHash;` / `Context.Redeemer.Sha256(Datum.player_one_secret)`); FC06 types `hashlock: PaymentKeyHash` while narrating an HTLC digest.
- "grounded in the FC06/CU-021/CU-022/CU-024 artifacts" for the Sha256 predicate — verified: CU-021:67, CU-022:80.
- "the CU-135/CU-149 sibling shape" — verified: both are shell-1 plutus-apps artifacts.
- "CU-149's apAsset drop is the precedent" — verified: CU-149 header :34 + LIMITATIONS :16/:33 (drop where no policy content; relocate where there is).
- "shell 1 carries no era clause on this surface" — verified against PAS-17 shell 1 and the siblings.
- The lane's "Parse gate NOT run (the ask forbids running parsers/builds)" is honest process reporting; the controller's VERIFICATION.md records the run, and my independent reproduction matches it byte-for-byte on exit code and first diagnostic line. No fake verification data.
- The wave-level "90/90 provenance_ok" (SOURCE.md:14-15) is a controller count I could not re-verify in aggregate; this cell's slice of it (source pin, path, sha256, license) is verified true by my own shasum and reads.
- LIMITATIONS.md exists with a substantive pascard section including the required net-relation sentence (A10, PAS-19).

## Class 5 — License/provenance (blocking): PASS

Artifact header (artifact :50-61) carries all A1 fields: unit-id CU-141-plutus-apps-use-case-game, corpus-row CC-0141, source-repo IntersectMBO/plutus-apps, source-commit dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a, source-path plutus-use-cases/src/Plutus/Contracts/Game/Alonzo.hs, source-sha256 7f54f265…9e044 (verified against my own shasum), license Apache-2.0 (permissive — no GPL/AGPL hygiene issue; matches W4-selection.md:75), purpose spending, base-commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (matches the campaign pin in the ask), date 2026-09-28, lane w4-cu-0141-pascard (matches the W4 convention exactly — see check 8), reviewer `queued` — correct for a first-round artifact per the ask (queued-plus-reviewer-id is only for artifacts already through an earlier round). SOURCE.md agrees on every field.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (pascard section, :17-22) records command (`dune exec pascard -- parse`, executed via `_build/install/default/bin/pascard`), exit 0, mechanical state parsed-clean, diagnostic `name: PlutusAppsUseCaseGame`. I reproduced the gate with the installed binary at the exact path the ask names, from the repo root: exit 0, first diagnostic line `name: PlutusAppsUseCaseGame`, body `[require; accept]`. Recorded result = reproduced result. A6: every locked-surface (route-register) form the artifact uses is authority-sanctioned (class 2) and the parse evidence is reproduced — **a6_confirmed = true**; since the route accepts, this is a plain ACCEPT (recorded accepted / parsed-clean), not accepted-pending-route.

## What I did NOT check

- The four sibling-language artifacts in the same unit directory (`.cabol/.abas/.karda/.clog`) — out of scope for this per-artifact review; their VERIFICATION.md entries (exit 1 pre-lock rejections) were not reproduced.
- The controller's aggregate "90/90 provenance_ok" wave count (only this cell verified).
- Semantic execution: no CEK/pluc run of compiled output — the campaign's mechanical gate is parse-level; predicate *semantics* rest on the FC06/CU-021/CU-022/CU-024 precedent chain, not on an executed checker spec.
- The campaign ledgers (coverage.jsonl, review-log.jsonl, units.jsonl, catalogue-map.jsonl, campaign.lock.json, STATUS.md) — not read, not modified; lane-convention consistency was established from sibling artifacts.
- The translator's self-report — not in the repo, not requested, not reconstructed (bias control, plan §9); SOURCE.md/LIMITATIONS.md were audited as controller-assembled claims, and none was credited as proof without independent verification.
- No dune build or make was run (per the ask); the pre-installed `_build/install/default/bin/pascard` was used as-is and worked.

## Findings

None. Zero findings across all six classes. The artifact may be recorded **accepted** (parsed-clean).
