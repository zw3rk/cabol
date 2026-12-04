# REVIEW — CU-106-opshin-example-micropayments × pascard (W2 round 1)

**Verdict: ACCEPT**

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-106-opshin-example-micropayments/CU-106-opshin-example-micropayments.pascard`
- Unit: CU-106-opshin-example-micropayments (corpus row CC-0106, OpShin example — Micropayments, category Micropayment channel / repeated payment, license MIT)
- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review date 2026-09-22 per ask header; W2 review round 1 (campaign plan T-21)
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified: `git log --oneline -1` → `2c2700dcc review(stage0): accept finite R4 exit correction`; `git merge-base --is-ancestor … HEAD` → ancestor)
- Bias control: the translator's self-report was not consulted (it is not in the repo); SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as claims under audit, none credited as proof.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source (`micropayments.py`, 177 lines, sha256 verified — see Checks) is either rendered in the artifact or recorded in LIMITATIONS.md with accurate line citations. No silent simplification found.

Rendered exactly:
- Purpose pinning: `assert isinstance(purpose, Spending)` (source:73) → `purpose spending` (artifact:111), matching the source's spending-only validator; non-Spending purposes reject.
- Redeemer ABI: `Micropayments` CONSTR_ID=0 (source:53), `TearDown` CONSTR_ID=1 (source:61) → `type ChannelAction = (Micropayments, TearDown);` (artifact:120), source order preserved so wire positions 0/1 keep their own policies (PAS-18); both branches present, exhaustive case over the declared enum, no default branch (PAS-06).
- Datum ABI: `PaymentChannel` field order balance_alice, pubkeyhash_alice, balance_bob, pubkeyhash_bob, nonce (source:17-21) → record in identical order (artifact:113-119); `bytes` key hashes → `PaymentKeyHash` and `int` balances/nonce → `Integer` coarsenings recorded with citations (PAS-04 evidenced-types; PAS-15(10) no PosixTime family; header lines 100-106).
- TearDown payout floors (source:92-106): outputs scanned per payment-credential hash, lovelace summed (`.get(b"", {b"": 0}).get(b"", 0)` at :98/:100 — lovelace-only reading), asserted `>=` datum balances → `require Context.Tx.ValuePaidToAtLeast(Datum.pubkeyhash_alice, Datum.balance_alice);` and the Bob pair (artifact:130-131). This is the CU-117 fee-leg form (verified by direct read: `CU-117-vesting-permissioned-oracle.pascard:88` renders the same source shape — output scan + lovelace floor — as `ValuePaidToAtLeast`), which keeps the source's at-least semantics and output-scan intent in one guard (PAS-12, FC05 `vault.pascard:19`). The Integer-minimum = lovelace reading follows the accepted CU-097 precedent (verified: `CU-097-mesh-swap.pascard:44,77`).
- Stake-credential remark (source:95, "in a real world scenario, you will want to make sure the stake key hash matches too") correctly identified as commentary, not policy — not translated, disclosed (header line 52-54).

Recorded deviations/gaps (all present in the artifact header and LIMITATIONS.md pascard section; every line citation spot-verified against the source):
- TearDown either-party authorization `pubkeyhash_alice in signatories or pubkeyhash_bob in signatories` (source:87-90) → BOTH signatures `SignedBy(Datum.pubkeyhash_alice)` + `SignedBy(Datum.pubkeyhash_bob)` (artifact:128-129), fail-closed: no disjunction on this surface (PAS-15(11): no `or`; PAS-07 bars compound conditions). The CU-017 precedent is real — verified by direct read: both CU-017 branches require `SignedBy(Datum.initiator)` AND `SignedBy(Datum.recipient)`, and its header records "source accepts either signature alone; with no disjunction on this surface it is translated fail-closed as both". Direction disclosed: unilateral single-party teardown rejected — a liveness loss, not a silencing (header lines 46-54; LIMITATIONS pascard bullet 10).
- Micropayments branch (source:108-173): every leg inexpressible and every one recorded — payload List[Micropayment] with nested MicropaymentAlice/MicropaymentBob union [amount, nonce, sig] (CONSTR 0/1, source:24-54; no constructor payloads PAS-15(3), no lists PAS-15(9)); per-payment iteration (source:114, PAS-15(6)); strictly-increasing nonce `payment.nonce > nonce` (source:115-117) and positive-amount `payment.amount > 0` (source:118-120) (no payload access, no strict inequality — only `>=` evidenced, PAS-15(11)); ed25519 verify over `str(amount)+str(nonce)` (source:123-127, 131-135; sole signature form is SignedBy over tx signatories PAS-08, no message-signature check, no int-to-string, no concatenation); balance arithmetic (source:128-129, 136-137; PAS-15(11)); invalid-payment-type `assert False` (source:138-139, inside the dropped iteration); continuing-output lookup at own address (source:141-151; PAS-12/PAS-15(6)/(8)); per-token value non-decrease (source:152-157; PAS-15(12)); inline-datum requirement (source:158-161; PAS-15(8)); continuing `check_integrity` (source:165); exact-equality datum state check (source:163-173).
- The Micropayments branch is load-bearing (authorizes the balance rewrite, sole guard of the locked value), so documented fail-open is barred (PAS-19(c)) and the branch fails closed per PAS-19(b): `require Context.Tx.SignedBy(nobody);` (artifact:124) with the 56-zero const `nobody` (artifact:112) — the CU-008 Join mechanism, verified by direct read (`CU-008-…-bet-scalus.pascard:154,165`, same shell-2 arrangement, same PAS-21(3) placeholder disclosure). No real key satisfies the all-zero hash; the branch rejects every batch — a disclosed liveness loss on the channel's fast path.
- Final `else: assert False` (source:174-176) → a redeemer outside the two declared constructors matches no case branch and rejects; disclosed (header lines 90-91). PAS-06 sanctions no-default exhaustive case (no example has one).
- `check_integrity(redeemer)`/`check_integrity(datum)` (source:71,76) absorbed into the typed datum/redeemer bindings (missing/malformed datum rejects at the binding — the CU-112 `resolve_datum_unsafe` reading, verified: CU-112 pascard header lines 7-11 record the same absorption); `resolve_datum_unsafe`/`own_spent_utxo` (source:74-75) likewise absorbed. Assert message strings dropped (no reject channel, PAS-07/PAS-15(4)); implicit off-chain setup (source:64) has no on-chain leg — all disclosed.
- `nonce` declared but never dereferenced (verified by grep: `nonce` occurs in the artifact only in the header comment and record declaration :118, never in the body) — recorded with the CU-008 `player2` precedent (verified: CU-008 header "player2 is declared but never dereferenced here"); keeping the field preserves the datum ABI.

No policy-bearing literals exist in the source (no hard-coded amounts, hashes, or signers — everything is datum- or redeemer-configured), so nothing could be altered; none were.

Net acceptance relation claim audited: header lines 83-89 and LIMITATIONS pascard bullets 9-10 claim "strictly stronger". My independent trace agrees: artifact-accepted TearDown (both signatures + both `ValuePaidToAtLeast` floors) is a strict subset of source-accepted TearDown (either signature + summed lovelace floors) — both-sigs implies either-sig, and the per-credential lovelace floor matches the source's scan-and-sum at-least check under the CU-117/CU-097 reading; the Micropayments branch accepts nothing where the source conditionally accepts verified batches. Single-signature teardowns and every source-valid payment batch are rejected — the disclosed liveness loss. Nothing the artifact accepts is source-invalid.

Source-side tension noted, adequately handled: the source conflates `pubkeyhash_alice/bob` as 28-byte payment-credential hashes (TearDown comparators, :88-89/:96-100) and as ed25519 verification keys (:124/:132). The pascard artifact types them `PaymentKeyHash` (header lines 100-102) — correct for every LIVE use (the expressible TearDown leg); the 32-byte ed25519 reading lives entirely inside the dropped, recorded batch leg, so no expressible policy depends on it. Not a missing limitation.

Lane uncertainty adjudication requested in LIMITATIONS: the OR→both-signatures choice over the CU-208/CU-008 one-arm form — ENDORSED: both parties are real datum fields with no sentinel asymmetry (the CU-008 Timeout reason for one-arm does not apply here), the symmetric form keeps both parties' teardown rights alive pairwise, and the direction is disclosed exactly. The `ValuePaidToAtLeast` lovelace-floor reading — ENDORSED per CU-117/CU-097. The parse gate was lane-skipped under the ask's prohibition and controller-verified — consistent with the campaign protocol; my reproduction is in Class 6.

## Class 2 — Surface legality (blocking): PASS

The artifact is exactly PAS-17 shell 2 (params-before-purpose, no era clause): `program` (:109) / `params Context` (:110) / `purpose spending` (:111) / `const` (:112) / `type` record (:113-119) + enum (:120) / `begin … end.` (:121-135). No hybrid splicing; no era clause, so the pre-lock `has_plutus` routing concern (`src/pascard/product_compile.ml:503,542` per PAS-17) does not arise. The arrangement — shell 2 with `const nobody` + datum record + action enum + `case` including a `SignedBy(nobody)` fail-closed branch — is identical to the accepted W2 sibling CU-008 (`CU-008-…-bet-scalus.pascard:151-179`, verified by direct read); shell-2 constituents are the accepted CU-019 (const, verified) and CU-112/CU-117 (record) set.

Every form is from the two sanctioned registers:
- `(** … *)` header with the A1 field block — PAS-02 (FC05/FC06 convention).
- `program OpshinExampleMicropayments;` — PAS-01/PAS-14 (PascalCase from the unit slug; matches the parse diagnostic and coverage.jsonl `diagnostic` field).
- `params Context` / `purpose spending` — PAS-03 + PAS-17 shell 2 order (CU-008:152-153, CU-117:72-73 identical).
- `const nobody: PaymentKeyHash = "<56 hex zeros>"` — PAS-08 typed const + PAS-21(3) disclosed placeholder; verified exactly 56 chars, all zeros (see Checks); Phase 8 authority LD-P3 sanctions `PaymentKeyHash` typed identities of 56 hexadecimal digits; header line 79-80 discloses it is an instantiation placeholder, not a source value.
- `type PaymentChannel record … end;` (multi-line, lowercase fields) — PAS-04, FC01-claim:3-6.
- `type ChannelAction = (Micropayments, TearDown);` — PAS-04, FC05:13/FC06:14 form.
- `case Context.Redeemer of` with bare labels, `begin…end` branches — PAS-06; punctuation verified exact against `FC05-vault-claim-cancel/pascard/vault.pascard:15-26`: non-final branch `end;` (artifact:126), final branch bare `end` (:133), case bare `end` (:134), program `end.` (:135).
- `require Context.Tx.SignedBy(…)` — PAS-08 route register (FC01-claim:8), against datum fields and the typed const.
- `require Context.Tx.ValuePaidToAtLeast(…)` — PAS-12, FC05:19 verbatim form.
- Final bare `accept` with no semicolon — PAS-07.
- No `reject`, no `if/then/else`, no loops, no `and`/`or`, no constructor payloads, no `uses`/era-clause locked-register forms, no invented modules, no pseudo-imports, no embedded UPLC, no cross-language forms (A7 clean by inspection of the full 135-line file; every PAS-15 register hit is recorded in LIMITATIONS, not written).

Route behavior noted but not credited as the legality test: the artifact parses clean on today's pre-lock route (Class 6); legality above rests on register sanction. The locked fixture itself fails the same route with `[PASC-E2001]` at 2:5 (reproduced — see Checks), consistent with the HARNESS.md baseline; shell 2 is a route-register shell, so a clean parse is the expected outcome, and I verified no locked-register-only or unsanctioned forms are used.

## Class 3 — Idiomaticity (quality): PASS

Reads like the canonical FC05 vault example extended by the CU-008 const idiom: PascalCase program name derived from the unit slug (`OpshinExampleMicropayments`, PAS-14), PascalCase types (`PaymentChannel`, `ChannelAction`), lowercase typed scalar const (`nobody`, per PAS-14's `owner`/`cust` convention), lowercase keywords throughout, two-space layout matching FC05/FC06, one `require` per line with final bare `accept` (PAS-07), `(** … *)` provenance header (PAS-02). Branch order follows source constructor order (PAS-18). TearDown guard order follows the source trace (signatures :87-90 then floors :101-106), matching the CU-017 accepted ordering (signatures then ValuePaidToAtLeast). Record field names keep the source's verbatim lowercase names with underscores (`balance_alice`, `pubkeyhash_alice`, …) — datum-field-name fidelity is the campaign's accepted practice (CU-117's accepted record carries `fee_address`; header line 104 discloses "Datum fields keep the source names and order"); PAS-14's snake_case DON'T targets program/type identifiers, and its record-field rule (lowercase) is satisfied. No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md / the artifact header was audited against reality:
- Source sha256 `907fc4ea…83e3` in header (:7) and SOURCE.md (:9) matches my own shasum of the pinned corpus file (see Checks); artifact sha256 `400157a6…e0d3` matches the ask's expected value and coverage.jsonl.
- All source line citations spot-checked (~25 sites across header and LIMITATIONS: 14-22, 24-46, 53/61 CONSTR ids, 64, 71, 73, 76, 85-107 with 87-90/94-100/95/101-106 sub-ranges, 108-173 with 114/115-117/118-120/122-137/138-139/141-151/152-157/158-161/163-173/165 sub-ranges, 174-176): all accurate.
- License MIT verified against the pinned repo `LICENSE.txt` (MIT grant clause, "Copyright (c) 2022 Niels Mündler") and campaign `catalogue-map.jsonl` CC-0106 row (`"license": "MIT"`; repo/commit/path/sha256/category/wave all match the header).
- VERIFICATION.md contains no fake data: its pascard section matches my reproduction exactly (Class 6).
- The net-acceptance claim "strictly stronger" was verified by my independent trace (Class 1), not credited on faith.
- Precedent citations verified by direct read: CU-008 (shell 2 + `const nobody` + record + enum + case + `SignedBy(nobody)` fail-closed Join + player2-never-dereferenced), CU-017 (either→both signatures fail-closed, per its own header), CU-019 (56-zero `const owner` placeholder with header disclosure), CU-097 (lovelace-only Integer reading of ValuePaidToAtLeast), CU-112 (resolve_datum_unsafe absorbed into typed Datum binding), CU-117 (output-scan fee leg → ValuePaidToAtLeast). Every cited precedent says what the artifact claims it says.
- Lane uncertainties are disclosed for review adjudication rather than silently chosen; both adjudications endorsed (Class 1).
- `reviewer: queued` is correct for a first-round review: `review-log.jsonl` contains zero CU-106 entries (verified by grep), so this artifact has been through no earlier review round (PAS-21(1)).

Two wave-wide systematic observations, neither authored by this lane and neither blocking (identical in kind to the accepted CU-008 sibling dossier's findings): (a) header `lane: w2-cu-0106-pascard` (4-digit unit number) vs coverage.jsonl `w2-cu-106-pascard` (3-digit) — the same spelling gap exists on accepted W1 artifacts (CU-037/CU-208 per the CU-008 dossier), the campaign's accepted convention, for controller reconciliation; (b) header `date: 2026-09-24` (work-order pin, matching sibling lanes per the cardalog lane note) vs SOURCE.md "Translation date: 2026-09-26" (controller assembly date) — consistent wave convention.

## Class 5 — License/provenance (blocking): PASS

Header block (artifact:2-13) carries all A1 fields: unit-id CU-106-opshin-example-micropayments, corpus-row CC-0106, source-repo OpShin/opshin, source-commit 870817746fecf13ac7d0bdea99ff3f35702c38ae, source-path examples/smart_contracts/micropayments.py, source-sha256 (verified), license MIT (verified), purpose spending, base-commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified present and ancestor of HEAD), date 2026-09-24, lane w2-cu-0106-pascard, reviewer queued. `purpose: spending` matches the catalogue row's "Script purpose: Spending" and the source's isinstance-Spending pinning — never swapped. SOURCE.md's pascard section (:41-46) matches the header on repo/pin/path/sha256/license/purpose and its artifact path exists with the matching hash. MIT needs no GPL/AGPL user-decision record (A8).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md pascard section (:37-42) records: command `dune exec pascard -- parse <artifact>` (executed via `_build/install/default/bin/pascard`), exit 0, mechanical state parsed-clean, diagnostic `name: OpshinExampleMicropayments | params: [Context] | body: [case]`.

Reproduced by me from /Users/angerman/Projects/zw3rk/cabol:
```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-106-opshin-example-micropayments/CU-106-opshin-example-micropayments.pascard
name: OpshinExampleMicropayments
params: [Context]
body: [case]
EXIT=0
```
Exact match: exit 0, first diagnostic line `name: OpshinExampleMicropayments`, mechanical state parsed-clean. The prebuilt executable (`_build/install/default/bin/pascard` → `../../../default/src/pascard/pascard_main.exe`) ran; no build was needed or run.

**A6 determination: confirmed.** Every form the artifact uses is authority-sanctioned (PAS-17 shell 2 route register + PAS-21(3) placeholder const, per Class 2 — no locked-register-only or unsanctioned forms are used), and the parse result (a success, not a failure) is reproduced and logged in VERIFICATION.md. The artifact is parsed-clean, so the accepted-pending-route caveat is not needed; acceptance is unconditional on route grounds.

## Checks run (all by this reviewer, this session)

1. `shasum -a 256` on the artifact → `400157a64ee3600d862d3a5cb859a690e7f26ad2c47cbc32291632161f5de0d3` — matches the expected hash from the ask and coverage.jsonl.
2. `shasum -a 256` on the corpus source `…/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/micropayments.py` → `907fc4eaa2c6dddf2410822436b8d069106fa9253521dd06b191fe59a39983e3` — matches header/SOURCE.md/ask/catalogue-map row.
3. `_build/install/default/bin/pascard parse <artifact>` from repo root → exit 0, diagnostic as above (exact VERIFICATION.md match).
4. `_build/install/default/bin/pascard parse test/family/locked_fc01/family_vesting_claim.pascard` → exit 1, `[PASC-E2001]` at 2:5 (pre-lock baseline confirmed; context for A6).
5. `grep -o 'nobody: PaymentKeyHash = "[0-9a-f]*"'` + length/character check → the `nobody` literal is exactly 56 hex chars, all zeros (PAS-14/PAS-21(3) form; Phase 8 LD-P3).
6. `grep -n 'nonce' <artifact>` → `nonce` occurs only in the header comment and record declaration :118; never dereferenced in the body (header claim verified).
7. `git log --oneline -1 2c2700dcc…` → `2c2700dcc review(stage0): accept finite R4 exit correction`; `git merge-base --is-ancestor 2c2700dcc… HEAD` → true (base commit exists and is an ancestor).
8. Corpus provenance: pinned repo `LICENSE.txt` → MIT grant clause; corpus catalogue `catalogue/tables/contract_catalogue.jsonl` CC-0106 row (title/category/purpose Spending/repo URL); campaign `catalogue-map.jsonl` CC-0106 row (repo/commit/path/sha256/license MIT/category/wave W2 all match header).
9. Campaign ledgers (read-only): coverage.jsonl lane `w2-cu-106-pascard` present with artifact sha256 `400157a6…`, parse_exit 0, parse_state parsed-clean, diagnostic `name: OpshinExampleMicropayments`, review "queued (W2 round 1)"; review-log.jsonl zero CU-106 entries (round 1; `queued` correct).
10. Full-file reads: artifact (135 lines), micropayments.py (177 lines), REVIEW-RUBRIC.md, sections/pascard.md style guide, locked fixture, FC00/FC01-claim/FC02/FC04/FC05-vault/FC06/FC07 exemplars; precedent bodies CU-008/CU-017/CU-019/CU-097/CU-112/CU-117 pascard; companions SOURCE.md/LIMITATIONS.md/VERIFICATION.md.
11. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, text-extracted): LD-P2 (PasCard type section; declarations never select a route), LD-P3 (PaymentKeyHash typed identities, constructor validates all 56 hexadecimal digits), SignedBy sanction, locked-fixture block. `ValuePaidToAtLeast` has no Phase 8 passage — its sanction is the route register (FC05 `vault.pascard:19`) and PAS-12, which is one of the two sanctioned registers.
12. Sibling dossier format read (`reviews/w2-r1/CU-008-…-pascard/REVIEW.md` + SHA256SUMS) for dossier conventions only; its verdict played no role in mine.

## Not checked

- Compiler/backend semantics of `case` dispatch, `SignedBy`, and `ValuePaidToAtLeast` runtime behavior (not surface-reviewable; the forms are register-sanctioned and the route accepts them).
- The other four languages' artifacts or their companion sections (out of scope: this review covers the pascard artifact only; companions were audited only for claims bearing on it — the pascard sections of SOURCE.md/LIMITATIONS.md and the pascard row of VERIFICATION.md; the cardalog lane note about the sibling pascard was read as a claim and independently confirmed where testable).
- No builds were run (`dune build`/`make` prohibited); the prebuilt `_build/install/default/bin/pascard` executed cleanly, so no stale-executable finding arises.
- Corpus code was read and hashed only, never executed.
