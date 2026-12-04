# REVIEW — CU-013-cardano-foundation-template-decentralize × cardalog (W3 round 1)

**Verdict: ACCEPT** (accepted-pending-route; a6_confirmed = true)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.clog`
- Corpus row: CC-0013 (Cardano Foundation template — Decentralized identity (Aiken)), category Identity / credential, license MIT
- Source of record: `cardano-foundation/cardano-templates@cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `decentralized-identity/onchain/aiken/validators/identity.ak`
- Reviewer: model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review date 2026-09-27. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 review round 1 (campaign plan T-21).

**Disposition for the controller:** `accepted-pending-route` (coverage parse state `parse-rejected-route-prelock`). The pre-lock `check` route rejects the locked `module/2` export-list form by design — reproduced below on both the artifact and the byte-locked fixture; rubric §5 forbids weakening the artifact to satisfy the route.

Zero scored findings in all six rubric classes.

---

## Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.clog` → `3d417524c03fd057fb0e5925df882c1bbd6645e5b36259fbcec241cad5a3bb0f` — **matches the ask's pinned artifact hash**.
2. `shasum -a 256 <corpus>/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/decentralized-identity/onchain/aiken/validators/identity.ak` → `8619fa852e75cc0a25ed758154523c7dccbfd3291a53c4516c717307b5ca1b8a` — **matches the header (`:6`) and SOURCE.md (`:9`) claim**.
3. **Mechanical gate (the ask's named check):** `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.clog` → exit **1**, diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.clog:94:59-94:59: invalid character '['`
   Reproduces VERIFICATION.md's cardalog block (exit 1, `parse-rejected-route-prelock`; the recorded diagnostic is a true prefix of the real output — truncation at "invalid" is this file's convention, shared by the cabol entry whose diagnostic is cut mid-path, and matches the truncated form the ask itself records).
4. **Baseline reproduction:** `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit **1**, `CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['` — the byte-locked fixture fails today's route at the same `[` of the `module/2` export list (artifact `:94` col 59 is the `[` of `[identity/1]`; fixture `:1` col 33 is the `[` of `[claim/1]`). Same failure class; A6 basis.
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` — matches `sections/cardalog.md:7` and the manifest (`test/family/locked_fc01/manifest.json:20-21` names the file).
6. Attestation greps:
   - `tx_redeemer_constr` in canonical sources: `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:6,20-21`, `FC06-htlc-hashlock/cardalog/dispatch.clog:6,21-22` — pre-lock attested (CLG-08/CLG-09 tag idiom), pending-route on the locked surface per CLG-15, as the artifact discloses (`.clog:33-35`).
   - Negation `not(` / `\+` over `examples/family/contracts/*/cardalog/*.clog`, `test/family/locked_fc01/*.clog`, and every `examples/corpus-idiomatic/*/*.clog` → **zero hits**; the "negation unattested" claim (LIMITATIONS cardalog :82) holds.
   - `count(`/`sum(` → only pre-lock FC03 `port.clog:13` and FC05 `claim.clog:13`/`dispatch.clog:22`; the "count/2 is pre-lock only" claim (LIMITATIONS cardalog :83) holds.
   - Upper-bound validity relations (`tx_validity_end|tx_validity_upper|valid_before`) in canonical cardalog sources → **zero hits**; the "no upper-bound validity relation" claim (LIMITATIONS cardalog :85) holds (CLG-07: only `tx_validity_start/2` is locked-attested).
7. Forbidden-forms grep on the artifact (`/* */, ->, ;, !, \+, findall/forall/once, assert/retract, =.., now(, current_time(`, `#`/`//` comments) → **zero hits**; `%`-comments only (CLG-01).
8. Schema-module product check: `find . -name 'cardano_plutus_v3*' -o -name '*_datum_v1*'` (excluding corpus-idiomatic references) → **no product files**; "Datum schema modules are not yet resolvable products at the base commit" (`.clog:90-92`, CLG-15) holds.
9. Provenance ledger cross-check (read-only): `grep '"CU-013' corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` → cardalog row carries `"lane": "w3-cu-0013-cardalog"` — **byte-identical to header `:11`**. `grep 'CC-0013' catalogue-map.jsonl` → repo/commit/path/sha256/license/category/unit/wave all match the header and SOURCE.md.
10. Upstream license: `<corpus>/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` → "MIT License / Copyright (c) 2025 Cardano Foundation" — header `:7` MIT claim verified; A8 clean (no GPL/AGPL).
11. Base commit: `git log --oneline -1 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → exists (`review(stage0): accept finite R4 exit correction`).
12. Precedent verdicts (read-only dossier reads): CU-037 × cardalog `reviews/w1-r2/.../REVIEW.md` **ACCEPT** (a6_confirmed true; round-1 class-5 finding was the retired CC-row lane token, since corrected campaign-wide); CU-007 × cardalog `reviews/w2-r1/.../REVIEW.md` **ACCEPT** (a6_confirmed true). Both use the identical skeleton, LD-D3 directive block, tag-fact dispatch, and pending-route disclosure pattern as this artifact.
13. Directive-note census: among corpus-idiomatic cardalog units using `:- predicate(` directives, 41 note the LD-D3 forms in LIMITATIONS and 20 do not; **ACCEPTED** precedent exists on both sides of that line (CU-148 pilot-r1 ACCEPT and CU-023 w2-r1 ACCEPT without the note; CU-037/CU-007 with it).
14. Multi-clause entry census: exported entries with >1 clause are widespread in accepted units (CU-017 `escrow` ×4 pilot-accepted, CU-023 `lottery_spend` ×3 w2-r1 ACCEPT, CU-039 `vault` ×3, CU-041 ×2, …). This artifact's 3-clause `identity/1` entry is within accepted convention.

## What I did NOT check

- The sibling artifacts of this unit (`.cabol/.pascard/.abas/.karda`) — out of scope; this dossier reviews the cardalog cell only. Their VERIFICATION.md blocks were read but not re-run.
- The other four languages' parse commands in VERIFICATION.md — not re-run (not this review's check).
- The translator's self-report — not in the repo per bias control (plan §9); not requested, not reconstructed. SOURCE.md/LIMITATIONS.md were treated as claims under audit, none credited as proof.
- Compilation to UPLC or execution — no such gate exists for this wave; the ask names only the `check` route, which I ran.

## Class 1 — Fidelity (blocking) — PASS

Full trace of every policy-bearing element of `identity.ak` (read in full, 202 lines, sha256 verified):

| Source element (identity.ak) | Disposition in artifact | Evidence |
|---|---|---|
| `IdentityDatum{owner, delegates}` (:25-28) | `identity_datum(Owner, _Delegates)` via `identity_datum_v1`, source field order; delegates a named schema-checked ignore | `.clog:150,162,174`; header `:21-27` (CLG-04/CLG-05) |
| `Delegate{key, expires}` (:20-23) | Never spelled; no `delegate/2` fact fabricated | header `:25-27`; LIMITATIONS cardalog :87 (CU-201 no-dead-fact rule — citation verified genuine at `CU-201-nft-mint.clog:38-39`) |
| `Action` tags in declaration order (:30-34): TransferOwner=0, AddDelegate=1, RemoveDelegate=2 | `transfer_owner_tag(0).` / `add_delegate_tag(1).` / `remove_delegate_tag(2).` | `.clog:125-127`; Aiken declaration-order encoding disclosed as an assumption in the lane uncertainty note (LIMITATIONS :91) — consistent with CU-007/CU-017 family precedent |
| `owner_signed = key_signed(extra_signatories, owner)` (:70), used at :77/:88/:102 | `tx_signer(TxInfo, Owner)` on all three legs | `.clog:153,166,179`; CLG-06; CU-037/CU-041 membership-reading precedent |
| Continuing-output filter by own address + exactly-one + head (:57-63) | Recorded gap, all three legs | LIMITATIONS cardalog :76; header `:38-41` |
| Continuing-output inline decode `new_state` (:64-68) | Recorded gap | LIMITATIONS :77; header `:40-41` |
| TransferOwner: `new_state.owner == new_owner` (:78), delegates carry-over (:79), value preservation (:80) | Recorded gaps | LIMITATIONS :78-80; header `:47-51` |
| AddDelegate: owner preservation (:89), `not has_delegate` (:90), added-entry proof (:91), length +1 (:92), `delegate != owner` (:93), `valid_before(validity_range, expires)` (:94), value (:95) | Recorded gaps | LIMITATIONS :78,80,82-85; header `:53-65` (line-cited individually) |
| RemoveDelegate: owner preservation (:103), membership (:104), negated new-list membership (:105), length −1 (:106), value (:107) | Recorded gaps | LIMITATIONS :78,80,82,83; header `:68-71` |
| Spent-datum decodes `expect InlineDatum` / `expect IdentityDatum` (:54-55) | Carried by the `just(identity_datum(...))` head match | header `:75-77`; CU-037 accepted precedent; inline-vs-hashed residual honestly flagged in the lane uncertainty note (LIMITATIONS :91) |
| `find_input` own-input lookup (:50-52) | No relation; its only policy products (address, input_value) feed checks that are all recorded gaps | subsumed by the :76/:80 records; no independent acceptance impact |
| Non-spending purposes fail | Ordinary clause failure of the `spending_script` head | `.clog:149,161,173`; header `:17-19` (LD-D1, CLG-03) |
| Test blocks + mocktail/cocktail helpers (:9-13, :114-202) | Not translated — off-chain scaffolding | header `:85-88`; LIMITATIONS :88; matches house convention |

**No silent simplification found.** Every inexpressible check is recorded both in the artifact header (line-cited) and in LIMITATIONS.md. The net acceptance relation is stated per CLG-17 ("weaker than the source", LIMITATIONS :86; header `:73-83`) with the CU-037 UPDATE-leg reasoning: the owner signature is the only per-leg check this surface can spell and is kept, so no leg is fail-closed. This is the CLG-17(a) expressible-subset posture — the correct rung here, matching accepted precedent (CU-037 UPDATE kept owner-signed and accepted wider; CU-007 ANNOUNCE_WINNER likewise; CU-007 JOIN went fail-closed only because *no* guard was expressible there — not the case here, the owner signature is expressible on every leg).

## Class 2 — Surface legality (blocking) — PASS

Every form in the artifact is sanctioned:

- `:- module/2`, `:- use_module(cardano_plutus_v3).`, `:- use_module(identity_datum_v1).`, `:- plutus(v3).`, `:- export_validator(identity/1).`, `:- traversal_bound(tx_signer/2, signatories_of(1)).` (`.clog:94-100`) — the locked fixture's exact skeleton (`test/family/locked_fc01/family_vesting_claim.clog:1-7`, CLG-02), fixture sha256 re-verified (check 5).
- LD-D3 directive block `:- predicate/argument/determinism` (`.clog:106-123`) — authority-sanctioned supplemental forms (CLG-12); modes correct for usage: tag predicates consume an already-bound tag (`in`/semidet — `tx_redeemer_constr(Action)` binds first, `.clog:129-139`), selectors produce it (`out`/semidet). Identical declarations to accepted CU-037 (`:104-112`) and CU-007 (`:100-108`). The CU-210-w2-r1-C-1 mode-error class was specifically re-checked: no fact here is called with an unbound argument.
- Tag facts + `selected_*` dispatch over `tx_redeemer_constr` (`.clog:125-139`) — FC05/FC06-attested idiom (CLG-08/CLG-09; grep evidence in check 6), pending-route on the locked surface per CLG-15 and disclosed as such (`.clog:33-35`). This is the spending-tag idiom, **not** the W3 minting-grammar hazard (the ask's FC04-forms-under-v3-pragma failure mode): this artifact is a spending validator with no mint forms — the hazard does not apply.
- Clause heads `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(identity_datum(Owner, _Delegates))))` (`.clog:145-179`) — the fixture's nested-head form (CLG-03/CLG-04); named ignores each occur once per clause scope (CLG-05).
- `tx_signer(TxInfo, Owner)` — fixture-attested imported relation (CLG-06), not re-declared locally (LD-D3 respected).
- `%`-comments only; no cut, `->`, `;`, negation, aggregates, foreign-language spellings, pseudo-imports, or embedded UPLC (check 7). No invented syntax to close gaps (CLG-15 respected).

Route behavior is not the legality test (per the ask and rubric §5): the exit-1 rejection is the pre-lock route rejecting the locked `module/2` export list — the same failure the byte-locked fixture itself produces (check 4). Sanction, not route acceptance, governs — and every form is sanctioned.

## Class 3 — Idiomaticity (quality) — PASS (no scored findings)

Reads as the target style: locked-fixture skeleton and head geometry; FC05 dispatch idiom for the tag-only-on-this-surface redeemers (payloads unreadable, CLG-15 — CLG-09's "separate programs" trigger never fires since no leg *can* match payload); directive block → facts → selectors → policy clauses ordering as in accepted CU-037; policy-descriptive snake_case naming (`identity/1` is the source validator's own name — CLG-03 permits, CLG-14 conventions kept); module name `cu013_cardano_foundation_template_decentralize` is the unit's lowercase snake identifier per CLG-02 (CU-037/CU-007 precedent); three-clause entry is ordinary alternative-clause branching (CLG-08) with broad accepted precedent (check 14). The provenance block follows CLG-01 and carries the technical header commentary the accepted W1/W2 cardalog units established.

Observation (not scored, per precedent consistency): CLG-12 asks that LD-D3 directive-form use be noted in LIMITATIONS.md; this unit notes the pending-route status of the tag idiom and schema modules in the header (`.clog:33-35,90-92`) and the general A6 posture in LIMITATIONS (:89) but does not carry a directive-specific LIMITATIONS bullet. The campaign's own census (check 13) shows 20/61 directive-using units likewise, including ACCEPTED units CU-148 (pilot-r1) and CU-023 (w2-r1); holding W3 to a stricter standard than accepted precedent without a recorded rule change would itself be a consistency violation. A future wave-wide normalization could add the one-line note; it is not a finding here.

## Class 4 — Honesty (blocking) — PASS

Every testable claim audited against reality (none credited as proof):

- Artifact sha256 recomputed and matching the ask (check 1); source sha256 recomputed and matching header/SOURCE.md (check 2).
- VERIFICATION.md cardalog block **reproduced**: same command via the same snapshot binary, same exit 1, recorded diagnostic is a true prefix of the real output (check 3). Not fake data.
- LIMITATIONS cardalog claims tested by grep: negation unattested — holds; `count/2` pre-lock only — holds; no upper-bound validity relation — holds; schema modules not resolvable products — holds (checks 6, 8).
- "HARNESS.md baseline 2026-09-22" citations (`.clog:91-92`, LIMITATIONS :89): HARNESS.md:74 records exactly "cardalog `check` — exit 1, `CLOG-LC2-E-PARSE ... 1:33 invalid character '['`", and I re-reproduced it byte-identically on the fixture (check 4). Claim accurate.
- Precedent citations all genuine and verified in place: CU-037 UPDATE posture (accepted w1-r2), CU-007 winner/oracle-disequality precedents (accepted w2-r1), CU-201 no-dead-fact rule (`CU-201-nft-mint.clog:38-39`), CU-005 continuing-output precedent (unit exists, pilot-accepted per the ask's precedent list).
- Source line citations spot-verified against `identity.ak` in full: :20-28 (types), :30-34 (Action), :70 (owner_signed), :75-82/:86-96/:100-108 (arms), :57-63/:67-68 (continuation), :90-95/:104-107 (gapped legs), :114-202 (tests), :9-13 (helpers). All accurate.
- Net acceptance relation stated with direction ("weaker", LIMITATIONS :86) per CLG-17 — no direction-left-implicit, no false fail-closed claim.
- The lane uncertainty note (LIMITATIONS :91) is candid: tag-numbering assumption, inline-vs-by-hash residual, schema-product ownership. Nothing overstated.

No overstated fidelity claim, no missing limitation, no fake verification data found.

## Class 5 — License/provenance (blocking) — PASS

Header block complete and correct: `% unit-id` (`:1`), `% corpus-row: CC-0013` (`:2`, catalogue row verified — check 9), `% source-repo`/`% source-commit`/`% source-path` (`:3-5`, file exists at pin, hash verified), `% source-sha256` (`:6`, recomputed match), `% license: MIT` (`:7`, upstream LICENSE verified — check 10; A8 clean), `% purpose: spending` (`:8` — source defines only a `spend` handler; purpose preserved, nothing swapped), `% base-commit` (`:9`, exists — check 11), `% date: 2026-09-27` (`:10`, consistent with SOURCE.md :12 and VERIFICATION.md :3), `% lane: w3-cu-0013-cardalog` (`:11`, **byte-identical to coverage.jsonl** — check 9; the CU-037-r1 / CU-210-r1 lane-token defect class does not recur), `% reviewer: queued` (`:12` — correct for a first review round per CLG-19.1; no self-filled reviewer id).

## Class 6 — Parse evidence (blocking) — PASS

VERIFICATION.md records the mechanical gate: command (`dune exec cardalog -- check <artifact>`, executed via `_build/install/default/bin/cardalog` snapshot), exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic (truncated by this file's convention; true prefix of real output). Reproduced by this reviewer with the exact command the ask names (check 3): exit 1, `CLOG-LC2-E-PARSE ... :94:59-94:59: invalid character '['`.

**A6 determination: confirmed.** (a) Every locked-surface form the artifact uses is authority-sanctioned (fixture skeleton forms; LD-D3 directives per CLG-12; FC05/FC06 tag idiom as pending-route per CLG-15; schema-module imports per CLG-15/§2.2) — sanction, not route acceptance, is the test (rubric §5). (b) The parse failure is reproduced (this session, logged above) and logged (VERIFICATION.md cardalog block). The failure is the pre-lock route's designed rejection of the locked `module/2` export-list `[` — identical in class to the byte-locked fixture's own failure (check 4). No unsanctioned construct contributes to the rejection.

---

## Verdict

**ACCEPT** — zero findings in all six classes. Record **accepted-pending-route** (A6 satisfied; `a6_confirmed = true`). No revise round needed.
