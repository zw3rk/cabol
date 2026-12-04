# REVIEW — CU-048-nebula x cabol (W3 round 1)

**Verdict: ACCEPT (accepted-pending-route; a6_confirmed = true).**

- unit_id: CU-048-nebula
- language: cabol
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.cabol
- artifact sha256 (recomputed this session): a4d19ddb2a552948f6f44046f04d261fd74224d512443017e556db066454a2dc — matches the ask's pin and the coverage.jsonl row (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, state authored-pending-review, lane w3-cu-0048-cabol, reviewer queued).
- corpus row: CC-0048 (Nebula, Marketplace / NFT, MIT) — cross-checked against `lode/language-family/corpus-translation-2026-09-17/waves/W3-selection.md:95` (row 20: repo spacebudz/nebula, path contract/src/nebula/validators/nebula.ak, split names nebula.ak main).
- source of record: repo spacebudz/nebula @ 4226eae252f35288e2f082ebff72e1573f72f7e1, path contract/src/nebula/validators/nebula.ak, sha256 090b3485706847ffa842e8031dbda413bc6bfba516cbbeb1fd2f79afd20338ae — recomputed this session on the local corpus checkout (`.../repositories/spacebudz/nebula/4226eae252f3/contract/src/nebula/validators/nebula.ak`), matches; source read IN FULL (58 lines) plus helpers types.ak / utils.ak / validation.ak / (constants.ak existence) for policy context.
- campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f — `git merge-base --is-ancestor` confirms it is an ancestor of HEAD.
- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max; review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review date 2026-09-27; W3 review round 1 (campaign plan T-21). Reviewer is not the author lane (lane w3-cu-0048-cabol).
- bias control: the translator's self-report was not requested or reconstructed; SOURCE.md/LIMITATIONS.md claims were audited against reality and credited as proof of nothing (rubric section 3).

## Class 1 — Fidelity (blocking): PASS

Source policy (nebula.ak, 58 lines, single-purpose `validator spend(protocol_key, royalty_token)` — no purpose swap; artifact banner `* purpose: spending`, line 8, plus TAG 1 SPENDING-INFO, lines 159-162 — A9 preserved):

- **Redeemer dispatch** (nebula.ak:20 `when action is`; TradeAction Sell|Buy|Cancel at types.ak:76-80, declaration-order Constr 0/1/2): artifact lines 176-186 `EVALUATE MATCHING REDEEMER / WHEN CONSTR 0 () / WHEN CONSTR 1 () / WHEN CONSTR 2 () / WHEN OTHER REJECT`. Totality guard per CBL-14 (the source match is total; out-of-range constrs fail decode there, reject here — sanctioned CU-017 shape).
- **Datum required** (spend fn datum: TradeDatum): artifact lines 175/189-190 `IF TRADE-DATUM IS NOT OMITTED ... ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` — LOCK:47-55 shape.
- **Sell** (nebula.ak:21-31: `expect Bid(bidding_details) = datum`; accepted_lovelace = lovelace of own input; paid_fee/paid_protocol/paid_buyer): artifact VALIDATE-SELL lines 202-208 keeps the datum-shape expect (`WHEN CONSTR 1 (BD-OWNER, BD-REQUESTED-OPTION)` — Bid = Constr 1 per types.ak:71-74 declaration order, verified) then fails closed (`REJECT BECAUSE "SELL PAYMENT VERIFICATION NOT EXPRESSIBLE"`); WHEN OTHER rejects with the expect message. The four inexpressible legs (get_own_input lovelace_of, paid_fee reference-input royalty scan, paid_protocol, paid_buyer) are recorded in the banner (lines 47-50, 61-74, 80-88) and LIMITATIONS.md cabol entry 1 — verified present in source (nebula.ak:16,23,25-30; validation.ak:57-74,76-102,168-258 read this session).
- **Buy** (nebula.ak:32-47: `expect Listing`; fee basis requested_lovelace; private-listing signer gate; paid_protocol/paid_seller): artifact VALIDATE-BUY lines 220-227 keeps the expect (`WHEN CONSTR 0` — Listing = Constr 0, verified) then fails closed; all consuming legs recorded (banner lines 50-55, 100-101; LIMITATIONS entries 1, 5). The private_listing gate rides on the fail-closed arm; net acceptance unchanged (Buy rejects all) — disclosed, not silent.
- **Cancel** (nebula.ak:48-54; utils.ak:43-49 tx_signed_by_address): VerificationKey branch (list.has over tx.extra_signatories = TxInfo field 8) expressed as `VALIDATE SIGNATURE OF LD-OWNER` / `OF BD-OWNER` over both datum shapes (artifact lines 240-248) — CBL-17; LOCK's SIGNATORY field sits at the same position 8 (LOCK:12-22). ScriptCredential branch (utils.ak:47,51-66 same-script input scan) dropped and recorded (banner lines 56-61, 105-114; LIMITATIONS entry 4) — CBL-25 input-traversal gap, verified in source.
- **Constr tags / field layouts**: TradeDatum Listing=0/Bid=1 (types.ak:71-74), TradeAction 0/1/2 (types.ak:76-80), BidOption 0/1 (types.ak:57-64), ListingDetails 3 fields / BiddingDetails 2 fields (types.ak:16-25) — banner lines 31-43 all verified against types.ak this session; banner line citations of utils.ak 43-49/51-66/91-107/153-187 and validation.ak 57-74/76-102/168-258/332-341 all verified (paid_protocol:57, paid_fee:76, paid_buyer:168, paid_seller:332 located by grep; bodies read). Fee formula `accepted_lovelace * 10 / fee` clamped [min_fee, max_fee] verified at validation.ak:28-33.
- **Instance-shape change disclosed**: datum owner fields are full Addresses in source (types.ak:17,23); artifact models 28-byte payment-key hashes (artifact lines 126-132; banner lines 93-101; LIMITATIONS entry 3) — CU-017 precedent (CU-017 cabol:54-56, 66-76, ACCEPTED pilot-r2).
- **Parameters not declared**: protocol_key (Option<PublicKeyHash>) and royalty_token (RoyaltyToken, types.ak:66-69) feed only fail-closed legs; non-declaration disclosed with reasoning (banner lines 89-92; LIMITATIONS entry 2) — CU-094 precedent verified (CU-094 cabol:62-66, ACCEPTED w2-r1, coverage state accepted-pending-route).
- **Net acceptance relation stated and accurate** (banner lines 105-114; LIMITATIONS): strictly stronger than source modulo the disclosed owner-encoding change — every accept here (VK-owner Cancel with owner key among signatories) is inside the source's VK branch; all Sell/Buy and script-credential-owner Cancels reject. CBL-28(b) posture with the required net-relation sentence.
- No policy-bearing literal, branch, or operator found missing, altered, or inverted without a limitations entry. The pre-`when` get_own_input/payment_datum evaluation (nebula.ak:16-18) is covered by the recorded get_own_input gap and is acceptance-neutral on-chain (the spending input always exists).

## Class 2 — Surface legality (blocking): PASS

Every form is sanctioned by LOCK / Phase 8 / style guide / accepted precedent:

- Tagged positional LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` / 16 positional TxInfo slots with `FILLER USAGE DATA. *>` skip comments (artifact lines 136-155) — LOCK:10-29 byte-identical layout including field order (validity range as FILLER at position 7, SIGNATORY at 8); CBL-09; Phase 8 LD-C3.
- `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` (lines 146-148) — LOCK:20-22. `SPENDING-INFO USAGE DATA TAG 1` with `SPENDING-REF TAG 0`, `TX-ID PIC X(32) USAGE BYTE-STRING`, `TX-INDEX USAGE INTEGER` (lines 159-162) — LOCK:34-37.
- `TRADE-DATUM USAGE DATA OPTIONAL.` with NO TAG for the sum-type payload (line 166, explained lines 163-165) — accepted CU-017:106-109 precedent (LOCK's TAG 0 OPTIONAL is for single-record datums only).
- `IF ... IS NOT OMITTED` (LOCK:47), `EVALUATE MATCHING ... WHEN CONSTR n (binds) / WHEN OTHER` (FC05:68-88; CU-017:118-128), empty bind list `()` for fieldless redeemer constrs (CU-017:121-124), `PERFORM <paragraph>` (CBL-16), unqualified `VALIDATE SIGNATURE OF <WS-bind>` (FC07:37; CU-017:156), `REJECT BECAUSE "..."` / `ACCEPT` (CBL-07).
- No SCRIPT-PURPOSE on the tagged-linkage artifact, purpose stated in the A1 banner (CBL-04 correction-record shape — LOCK:1-5 carries none).
- Four divisions in fixed order + `END CONTRACT CU-048-NEBULA.` (CBL-01); ENVIRONMENT with `COMPILER-TARGET. CARDANO-UPLC-V3.` (CBL-05); WORKING-STORAGE `WS-` 01-groups (CBL-21); `PIC X(28)` key-hash binds (CBL-22, CU-017:67-76 form); fixed columns Area A/B with column-7 `*` and `*>` comments (CBL-02/CBL-23 — spot-verified lines 1-12, 126-132, 138-155).
- Single self-contained file; no imports, no embedded UPLC, no host-language code (CBL-24/A7). Foreign-syntax scan this session: `grep -nE '==|&&|\|\||when .* is|expect |->|\{|\}|//|#|--|/\*'` on the artifact with comment lines excluded → zero hits.
- W3-specific minting-shell rule: not applicable — spending artifact, no FC04 mint forms, no v3-pragma-plus-mint composition.
- Parse rejection is at line 136 (`USAGE DATA TAG 0`) — the LOCK-identical locked-surface boundary line; LOCK itself fails the same route with the same `Unknown keyword '0'` diagnostic (reproduced this session, see Class 6). Rejection stems only from authority-sanctioned locked-surface forms → A6 evidence, not a defect.

## Class 3 — Idiomaticity (quality): PASS

- Reads like the accepted escrow/marketplace idiom: banner documents datum shapes and Constr tags (CBL-15, FC05 long form); per-arm bind targets in WORKING-STORAGE (FC05 pattern via CU-017:66-76); seven distinct REJECT reason literals, one per policy failure (CBL-07, FC04:53/62/68); verb-noun paragraphs VALIDATE-NEBULA/VALIDATE-SELL/VALIDATE-BUY/VALIDATE-CANCEL (CBL-20); gap bullets cite CBL-25 constructs by name (CBL-26); posture ladder (b) fail-closed with net-relation sentence (CBL-28).
- Conventions consistent with accepted same-language precedents: CU-094 (W2, fail-closed Buy with the identical "BUY PAYMENT VERIFICATION NOT EXPRESSIBLE" literal shape, parameters not declared), CU-047 (W2, same FILLER layout, bare `queued` reviewer token, net-relation banner), CU-017 (pilot-r2, no-TAG OPTIONAL sum datum, Address->PKH modeling, unqualified VALIDATE SIGNATURE of WS binds).
- Lane token `w3-cu-0048-cabol` matches the coverage.jsonl-registered lane for this unit (CBL-30(2) pins "matching coverage.jsonl"); the zero-padded numeric form differs from W2's unpadded tokens but is the registered W3 form across all five languages of CU-048 — a controller-side registration, not an artifact deviation. No finding.
- No non-idiomatic-but-legal constructs found.

## Class 4 — Honesty (blocking): PASS

Bias control observed: no translator self-report consulted; every testable companion claim audited against reality:

- SOURCE.md: row CC-0048 / Nebula / Marketplace-NFT / W3 ✓ (W3-selection.md:95); repo, pinned commit, path ✓ (local checkout exists at that pin path); source sha256 ✓ (recomputed, matches); license MIT ✓ (repo LICENSE file: "MIT License, Copyright (c) 2026 Rightstuff Innovations"); base commit ✓ (ancestor of HEAD); translation date 2026-09-27 ✓; cabol artifact path and "Purpose (header): spending" ✓ (banner line 8); "Provenance verified by lane: yes" — consistent with my independent recomputation.
- LIMITATIONS.md cabol entries 1-7: each verified against source and artifact (fail-closed Sell/Buy arms present at lines 202-208/220-227; parameters absent; owner modeling at 126-132; ScriptCredential branch absent; LD-PRIVATE-LISTING/BD-REQUESTED-OPTION opaque `USAGE DATA` at 129/132; no PaymentDatum representation; "No parse/compile run by this lane" consistent with VERIFICATION.md recording the controller-side run).
- Lane uncertainties are disclosed, not hidden (decode-level caveat on PIC-driven binds, field-8 reading per CU-094, declaration-order Constr tags) — each is a genuine semantic subtlety flagged for review; the banner's net-acceptance claim is correctly scoped policy-level.
- VERIFICATION.md cabol entry reproduces exactly (Class 6) — no fake verification data.
- No overstated fidelity claim found: the banner's "Net acceptance relation" and "strictly stronger modulo the disclosed owner-encoding instance change" wording matches what the code does.

## Class 5 — License/provenance (blocking): PASS

- A1 header block complete (lines 1-12): unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer. All values verified (Class 4). `CONTRACT-ID. CU-048-NEBULA.` traces to the unit id (CBL-20); `AUTHOR. "W3-CU-0048-CABOL".` / `DATE-WRITTEN. "2026-09-27".` (CBL-03).
- Reviewer token `queued` — correct for a first-round artifact (CBL-30(1): lanes write `queued`, controller fills after ACCEPT); matches the coverage row.
- License MIT — permissive, no GPL/AGPL decision needed (A8).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records command (`dune exec cabol -- parse <artifact>` via `_build/install/default/bin/cabol`), exit 1, mechanical state `parse-rejected-route-prelock`, and the first diagnostic line. Reproduced this session from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.cabol:136:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.cabol:136:36: Syntax error
 136 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
EXIT=1
```

First diagnostic line identical to VERIFICATION.md's record. Same session, LOCK itself: `_build/install/default/bin/cabol parse test/family/locked_fc01/family_vesting_claim.cabol` → exit 1, `Unknown keyword '0'` at 10:36 (the identical boundary line); LOCK sha256 e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c recomputed, matches the style-guide pin.

**A6 determination: a6_confirmed = true** — (a) every locked-surface form the artifact uses is sanctioned by LOCK / Phase 8 LD-C3 / CBL-09 / accepted CU-017+CU-094 precedent (Class 2 enumeration), and (b) the parse failure is reproduced and logged in VERIFICATION.md. The artifact is recordable as accepted-pending-route.

## Checks run (this session)

1. `shasum -a 256 <artifact> <corpus nebula.ak>` → a4d19ddb… and 090b3485…, both match the ask's pins (and coverage.jsonl for the artifact).
2. Read in full: artifact (251 lines), corpus nebula.ak (58 lines), types.ak (85), utils.ak (224), validation.ak:1-110 + 168-262 + 332-343 (paid_protocol/paid_fee/paid_buyer/paid_seller bodies), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK fixture, CU-017/CU-094/CU-047 cabol artifacts.
3. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic reproduced verbatim (above).
4. `_build/install/default/bin/cabol parse test/family/locked_fc01/family_vesting_claim.cabol` → exit 1, `Unknown keyword '0'` at 10:36.
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.cabol` → e04afa5e…, matches style-guide pin.
6. Foreign-syntax scan: `grep -nE '==|&&|\|\||when .* is|expect |->|\{|\}|//|#|--|/\*' <artifact>` excluding comment lines → zero hits.
7. `grep -n "pub fn paid_" validation.ak` → 57/76/168/332, matching the banner's line citations; `head -3 LICENSE` → MIT.
8. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true; `git log --oneline -1 2c2700dcc` → "review(stage0): accept finite R4 exit correction".
9. coverage.jsonl (read-only): CU-048-nebula cabol row — lane w3-cu-0048-cabol, state authored-pending-review, reviewer queued, artifact sha256 a4d19ddb…; CU-094 cabol row — state accepted-pending-route.
10. Precedent dossier headers read: pilot-r2 CU-017 cabol (ACCEPT, accepted-pending-route), w2-r1 CU-094 cabol (ACCEPT, accepted-pending-route), w2-r1 CU-047 cabol (ACCEPT, a6_confirmed).
11. Phase 8 authority spot-check: LD-C1..C5/C7 and FAM-1/2 action ids present in PHASE8-DESIGN-ACTIONS.html (content distillation relied on via sections/cabol.md, whose 2026-09-22 checks I reproduced at items 4-5).
12. W3-selection.md:95 row 20 — CC-0048 metadata (category, license, repo, path, split note naming nebula.ak main).

## What I did NOT check

- No compile/run of the artifact beyond the named parse gate (no `dune build`, no make — per ask); decode-level behavior of the pre-lock parser on real Address-shaped datum fields is unverifiable at the base commit (the lane's own uncertainty 2) — judged at policy level only, as the banner scopes it.
- The other four languages of CU-048 (pascard/adabasic/karda/cardalog) — separate review lanes; their LIMITATIONS sections were read only as unit context.
- Aiken stdlib source for tx.extra_signatories = TxInfo field 8 — relied on LOCK's positional layout (SIGNATORY at slot 8) and the accepted CU-094/CU-047 banner readings, consistent here.
- constants.ak contents (CIP-67 labels) — not policy-bearing for the expressible subset; existence confirmed via find, contents not read.
- Campaign ledgers were read, never written; my only writes are this REVIEW.md and SHA256SUMS in this dossier directory.

## Reviewer identity

model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max; review provider per the user's 2026-09-24 third substitution (CLAUDE.md); date 2026-09-27; W3 review round 1 (campaign plan T-21); reviewer is a different agent instance than the author lane w3-cu-0048-cabol.
