# Senior review — CU-142-plutus-apps-use-case-game-state-machine × pascard (W4 round 2, FINAL)

**Verdict: ACCEPT** — a6_confirmed true, route accepts (parse exit 0), so the
artifact is recorded **accepted** (not accepted-pending-route). All three
round-1 corrections applied exactly; the fresh six-class scoring below found
no blocking defect and two new minor prose imprecisions in the rewritten
net-relation paragraph, both conservative-direction (they overstate the
fail-open delta, never fidelity), neither blocking under L-5.

**a6_confirmed: true** — every form the program body uses is
authority-sanctioned (PAS-17 shell 1 clauseless; FC00–FC07 route register;
bare-accept arm per accepted CU-005/CU-084; `Sha256(Datum.…)` per FC06:18),
and the mechanical gate was reproduced by me this session (exit 0,
parsed-clean; no parse failure to log).

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  fourth substitution after the Kimi allowance was exhausted (CLAUDE.md);
  date 2026-09-28; W4 review round 2 (campaign plan T-21/L-5 — second and
  final revise round).
- Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (matches
  artifact header :116, SOURCE.md:11, VERIFICATION.md:4).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes). Style guide: `sections/pascard.md` (PAS-01..PAS-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-142-plutus-apps-use-case-game-state-machine/CU-142-plutus-apps-use-case-game-state-machine.pascard`
  (138 lines, 120-line header + 17-line program).
- Source of record: `.../repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/GameStateMachine.hs`
  (273 lines), read in full this session, sha verified before reading.
- Round-1 dossier read: `reviews/w4-r1/CU-142-plutus-apps-use-case-game-state-machine-pascard/REVIEW.md`
  (REVISE; F-1 blocking + F-2/F-3 corrections). Bias control: translator and
  reviser self-reports not in the repo, not requested, not reconstructed;
  SOURCE.md/LIMITATIONS.md audited claim-by-claim, credited as proof for nothing.

## Round-1 corrections — verification on the current bytes

- **F-1 (blocking, class 2): applied-exactly.**
  - Guard deletion: `grep -n MintsExactlyOne` on the artifact → only :49 and
    :68, both inside the header's sanction-record prose (exactly the record
    the correction ordered); the program body (:122-138) contains no mint
    accessor; `grep -c require` → 1 (the Guess arm's Sha256).
  - Fail-open arm: artifact :130-132 `MintToken: begin accept end;` — the
    PAS-19(c) posture. Precedent verified directly: CU-005 `.pascard` case
    block has policy-less `Bid: begin accept end;` / `Withdraw: begin accept
    end;` arms; CU-084 `.pascard:48-54` is the accepted bare-accept program.
  - LIMITATIONS entry: LIMITATIONS.md pascard :27 records the mint-quantity
    leg (mustMintCurrency mph tn 1, :199) with the sanction reason (FC04
    canonical minting shell, PAS-11/FC04:3,6; PASC-P5-E022; CU-001/CU-012/
    CU-152/CU-153 convention; W4 r1 F-1). The route claims in it are true in
    the tree: `src/pascard/v2_teaching_core.ml:666-667` "[MintsExactlyOne] is
    enrolled on Minting purpose only. A default Spending program that names
    the mint primitive fail-closes (PASC-P5-E022)"; clauseless default
    purpose Spending at `src/pascard/product_compile.ml:103,177`.
  - Header update: :47-54 now states the MintToken leg is not expressed, with
    the same sanction reason and the fail-open disclosure.
  - Explicit prohibition honored: NO `purpose minting` clause was added — the
    file stays clauseless shell 1 (no era clause, no purpose clause; purpose
    only in the header per PAS-17 shell 1).
- **F-2 (class 1/4 correction): applied-exactly.** The net-relation paragraph
  is rewritten at :97-106; the unsound "own-policy singleton / satisfies
  MintsExactlyOne / rejects nothing the source accepts [under the guard]"
  reasoning is gone. The new operative claims are accurate: fail-open arm
  admits every MintToken tx including source-rejected ones; artifact accepts
  a strict superset; every source-accepted Guess tx satisfies the Sha256
  check; artifact rejects nothing the source accepts. (Two minor list
  imprecisions inside the rewritten paragraph are recorded as fresh
  non-blocking findings N-1/N-2 below — they are not failures to apply the
  ordered correction, which was to remove the unsound reasoning.)
- **F-3 (class 4 correction): applied-exactly.** LIMITATIONS.md pascard :43
  now reads "Precedent census, corrected per review F-3: the lone accepted
  artifact writing a mint accessor outside minting purpose is pilot CU-019
  (explicit `purpose spending` shell 2; .pascard:39 = `purpose spending`,
  :43 = `require Context.Tx.MintsExactlyOne();`)". I verified both line cites
  against the actual CU-019 file (cardano-foundation-template-factory-aike):
  :39 is `purpose spending`, :43 is `require Context.Tx.MintsExactlyOne();`.
  The census statement itself is true — my own register re-census (below)
  found exactly one guard-writer outside minting purpose: CU-019.

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `d60f2e25de2d9507fb62c12990d59a0543354f3c806b4d76cdee92315cca1471`
   — matches the ask's expected hash and header :113 self-pin. Also hashed
   SOURCE.md / LIMITATIONS.md / VERIFICATION.md / the corpus source (SHA256SUMS).
2. `shasum -a 256` on the local corpus source → `379c88ce361535611754df4b6a45b824497a7956f9dd7b369a417cc1decfa12a`
   — matches the ask, SOURCE.md:9, artifact header :113.
3. Read `GameStateMachine.hs` in full (273 lines). Re-checked every line cite
   the artifact header and the LIMITATIONS pascard section make: GameParam
   :72-77 ✓, unused-in-validation comment :189-190 ✓, contract/selectList
   :145-146 ✓, token helper :152-153 ✓, GameState :156-165 ✓, Eq instance
   :167-172 ✓, checkGuess :176-177 ✓, GameInput :180-187 ✓, transition legs
   :198-205 / :201-205 / :206-218 (mustMintCurrency mph tn 1 :199;
   mustPayToAddress + token :208; mustMintCurrency mph tn 0 :209;
   newValue/Ada.isZero/Finished/Locked :210-217) ✓, mkStateMachine Nothing +
   isFinal :225-227 ✓, forwarding policy :240-241 ✓, "guess" :251 ✓, lock/guess
   :247-263 ✓, covIdx :265-266 ✓.
4. Verified the header's :12-15 spending-side claim myself:
   `plutus-contract/src/Plutus/Contract/StateMachine/OnChain.hs:112-141` —
   `mkValidator` is the spending validator and evaluates the transition's
   constraints via `checkScriptContext newConstraints ptx` at S4 (:131) and
   S5 (:139); S0 findOwnInput :118, S1 check :120, S2 thread token :121
   (Nothing here), S3 zero-value-on-final :129-130. mintingPolicy at
   :240-241 is the pure forwarder (`Scripts.forwardingMintingPolicy`).
5. Reproduced the mechanical parse gate exactly as the ask names it:
   `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-142-plutus-apps-use-case-game-state-machine/CU-142-plutus-apps-use-case-game-state-machine.pascard`
   → `name: PlutusAppsUseCaseGameStateMachine` / `params: [Context]` /
   `body: [case]`, **exit 0**. Matches VERIFICATION.md's pascard entry
   (exit 0, parsed-clean "re-gated post w4-r1-revise 2026-09-28", first
   diagnostic `name: PlutusAppsUseCaseGameStateMachine`) exactly. No dune
   build or make was run; the installed binary was present.
6. Sanction census re-run on current bytes: `grep -rln MintsExactlyOne
   examples/corpus-idiomatic --include="*.pascard"` + per-file purpose/guard
   grep → every artifact that WRITES the guard carries `purpose minting`
   (CU-020, CU-053 ×2, CU-095, CU-108, CU-203, CU-051, CU-227, CU-092,
   CU-201); the single guard-writer under spending purpose is pilot CU-019
   (:39 + :43, shell 2 with explicit purpose clause); CU-001/CU-012/CU-056/
   CU-103/CU-110/CU-113/CU-150/CU-152/CU-153/CU-031/CU-213 are
   spending-purpose artifacts that declined the guard; CU-142 now writes no
   guard and carries no purpose clause.
7. Read the style authorities: `sections/pascard.md` in full (PAS-01..PAS-21);
   locked exemplar `test/family/locked_fc01/family_vesting_claim.pascard` (20
   lines); FC06 `port.pascard` in full (shell-1 clauseless, record + action
   enum, `require Context.Redeemer.Sha256(Datum.hashlock);` at :18 — this
   artifact's Guess-leg idiom and file shape verbatim); CU-005 case block;
   CU-084 shell; CU-019 :35-46.
8. Route-source reads (read-only; no build): `v2_teaching_core.ml:666-676`
   (minting-only enrollment, `mint_one_purpose_mismatch`, PASC-P5-E022),
   `product_compile.ml:100-130,170-177` (default purpose Spending).
9. Convention checks: lane ids across the register — `w4-cu-0142-pascard`
   matches the observed wave convention (`w4-cu-0103/0132/0141/0146/0150/
   0157`, `w3-cu-0124/0131/0147`, …); exactly one `.pascard` in the unit;
   underscore multi-word record fields are accepted-register convention
   (`highest_bid`, `lock_time`, `secret_hash` itself in accepted artifacts),
   so `secret_hash` is not a PAS-14 violation (the DON'T's snake_case example
   `family_vesting_claim` is a program/type identifier).

## Six-class scoring (fresh eyes)

### 1. Fidelity — PASS

- Expressed leg: (Locked, Guess) `checkGuess` (:176-177, applied :207) →
  `require Context.Redeemer.Sha256(Datum.secret_hash);` (:134) — FC06 idiom,
  hash family preserved (sha2_256 IS SHA-256), operand positions preserved
  (digest datum-side, guess redeemer-side); payload-less enum +
  redeemer-predicate is FC06's own shape (`type HashlockAction = (Claim,
  Refund);` + `Context.Redeemer.Sha256(Datum.hashlock)`).
- MintToken leg: disclosed fail-open with the sanction reason — the quantity
  constraint (:199) is recorded as a gap, not silently dropped (LIMITATIONS
  :27; header :47-54). PAS-18: constructor kept in source order as a dead
  branch, wire positions preserved (CU-005's exact accepted pattern).
- Every inexpressible element recorded with accurate line cites (check 3):
  Initialised gate + Locked continuation (:201-205), token payment (:208 +
  :152-153), zero-mint (:209), value continuation/relock (:210-217),
  nextSecret channel, isFinal (:225-227), Eq GameState (:167-172),
  thread-token/input-shape checks (real: OnChain.hs :118/:121), forwarder
  (:240-241), "guess" (:251), GameParam (:72-77, source documents it unused
  on-chain :189-190 — verified), off-chain endpoints/client/covIdx. No silent
  simplification found; A7 clean (no invented literals anywhere — the program
  carries no hash or time literal at all).
- Datum flattening (three-constructor GameState → one-field
  `secret_hash: PaymentKeyHash` record) is disclosed at :17-30 + LIMITATIONS
  :40 as nominal wire-shape coarsening at equal policy for the expressed leg;
  CU-141/CU-024 precedent. Judged acceptable as recorded.
- Purpose (A9): dual purpose disclosed (header :115, SOURCE.md:26 verbatim
  match); the rendered policy is the transition policy that the source itself
  evaluates inside the spending validator (verified, check 4); the forwarder
  is recorded as gapped, never swapped.

### 2. Surface legality — PASS (F-1 resolved)

- PAS-17 shell 1 clauseless, exact clause order: `program N;` / `params
  Context` / `type GameDatum record … end;` / `type GameInput = (MintToken,
  Guess);` / `begin … end.` — no era clause, no purpose clause (FC06's exact
  arrangement).
- Every body form FC00–FC07/accepted-register sanctioned: record with
  PaymentKeyHash field (FC01/FC06), action enum (FC05/FC06), exhaustive
  two-arm case with bare labels (PAS-06), one require (PAS-07/PAS-13), bare
  `accept` arms (CU-005 Bid/Withdraw; CU-084), final bare accept, `end;` /
  bare `end` / bare `end` / `end.` punctuation exactly per FC05/FC06.
- No minting teaching form outside the canonical minting shell —
  MintsExactlyOne no longer written (check 6 census: the artifact now sits in
  the declined-guard spending class with CU-001/CU-152/CU-153).
- No invented syntax, no cross-language leakage, no dossier-only forms
  (PAS-15 items all avoided).

### 3. Idiomaticity — PASS

PascalCase program name from the unit slug; PascalCase type names; lowercase
datum field; `(** … *)` provenance header with A1 fields (FC06 form); one
condition per require line; the CU-005-style policy-less arm in source order.
No non-idiomatic-but-legal construct worth a PAS citation.

### 4. Honesty — PASS (two minor non-blocking notes)

- VERIFICATION.md's pascard entry is accurate — reproduced exactly (check 5).
- SOURCE.md pascard claims all check out (purpose quote = artifact :115
  verbatim; provenance hashes verified).
- LIMITATIONS pascard line cites all verified (check 3); gaps candid;
  net-relation sentence present and accurate (PAS-19 requirement); lane
  honestly records "Parse gate NOT run by this lane … controller verifies" —
  and the controller's gate record is truthful.
- **N-1 (non-blocking):** header :100-101 lists "missing token payment" among
  reasons the source rejects a **MintToken** tx. Inaccurate: the MintToken
  leg's only transition constraint is `mustMintCurrency mph tn 1` (:199); the
  token payment is the Guess leg's constraint (:208). Conservative direction
  (overstates the fail-open delta); the paragraph's operative claims
  (admits every MintToken tx; strict superset; rejects nothing the source
  accepts) are unaffected.
- **N-2 (non-blocking):** header :104-105 says the artifact "additionally
  accepts Guess txs with a correct guess that … extract arbitrary value" —
  but full extraction is itself source-accepted (takenOut is redeemer-supplied;
  `newValue` zero ⇒ Finished, :210-217 + isFinal :226-227). The genuine
  Guess-leg deltas are the skipped token payment, the un-pinned zero-mint,
  and the unchecked continuation. Same conservative direction. N-1/N-2 do
  not overstate fidelity, hide a gap, or fake data — not REJECT material and
  not serious enough to block acceptance under L-5; recorded here so the
  controller may polish the prose if it ever revisits the file.

### 5. License / provenance — PASS

Header :108-119 carries all A1 fields: unit-id, corpus-row CC-0142, repo
IntersectMBO/plutus-apps, pin dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a,
path, source sha256 (verified), license Apache-2.0 (matches the corpus row
per the ask), dual-purpose disclosure, base commit, date 2026-09-28, lane
`w4-cu-0142-pascard` (wave convention, check 9), reviewer `queued` +
never-self-accept prose — correct for an unaccepted artifact per this round's
ask. A8 clean (Apache-2.0).

### 6. Parse evidence — PASS

VERIFICATION.md records the command, exit 0, mechanical state parsed-clean,
first diagnostic `name: PlutusAppsUseCaseGameStateMachine`; reproduced
exactly this session (check 5). Parsed-clean is consistent with a pure
route-register syntax read; A3 sanction was judged separately (class 2, by
sanction — and the forms are all sanctioned).

## What I did NOT check

- `dune build` / `make` — forbidden by the ask; not run. The installed
  `_build/install/default/bin/pascard` binary existed and ran.
- `pascard compile` on the artifact — not run (the campaign gate is parse;
  compiling writes beside the artifact, which my write-law forbids). The
  PASC-P5-E022 fail-close behavior remains a source-read claim (check 8),
  not an executed compile — moot for this artifact, which no longer names
  the mint primitive.
- The four sibling-language artifacts (cabol/adabasic/karda/cardalog) of
  this unit — out of scope; only the shared companions were read, and only
  their pascard-relevant claims audited.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — never opened; whether the
  ledger records this review is therefore unverified by me (the ask states
  the ledger records the review).
- Corpus catalogue row CC-0142 fields beyond the ask (license/category taken
  from the ask); no corpus code executed (read-only reads of .hs files only).
- Round-1's SHA256SUMS companion hashes for LIMITATIONS.md/VERIFICATION.md
  are stale by design (the files were revised after round 1); my SHA256SUMS
  records the current bytes.

## Verdict block

- unit-id: CU-142-plutus-apps-use-case-game-state-machine
- language: pascard
- verdict: ACCEPT (round 2 of ≤2, FINAL) — recorded accepted; a6_confirmed
  true and the route accepts (parse exit 0), so no pending-route qualifier.
- a6_confirmed: true
- corrections: F-1 applied-exactly, F-2 applied-exactly, F-3 applied-exactly
  (evidence above).
- findings: N-1, N-2 (non-blocking prose imprecisions in header :100-105,
  conservative direction, no action required for acceptance).
