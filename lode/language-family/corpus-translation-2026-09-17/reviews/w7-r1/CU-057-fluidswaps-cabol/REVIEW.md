# REVIEW — CU-057-fluidswaps x cabol (W7 r1)

- **Verdict: ACCEPT** (zero blocking findings across the six rubric classes; non-blocking
  observations O-1..O-4 below are record-keeping notes for the controller, none requiring an
  artifact revise round)
- **a6_confirmed: true** — every locked-surface form the artifact uses is authority-sanctioned
  (verified form-by-form against LOCK, the GRAMMAR §6 catalogue, the LD-C4 registry in
  `src/cps/transform.ml`, and accepted-corpus precedents), and the parse failure is reproduced
  by me and logged in VERIFICATION.md. Recordable as **accepted-pending-route**.
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md, after the Kimi allowance was exhausted); date 2026-09-30. W7 review
  round 1 (campaign plan T-21). Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
  (verified present: `git log --oneline -1 2c2700dcc…` → "review(stage0): accept finite R4 exit
  correction"). Reviewer ≠ author lane; the translator self-report was neither requested nor
  reconstructed; SOURCE.md/LIMITATIONS.md claims were audited, none credited as proof.
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.cabol
  (290 lines; sha256 2756bb0b8bf987a18ace73bd49dab8c102baaa4d891dfe5bc7f96bf7bb04cf67 — verified
  by me, matches the ask; committed clean by 0851e64b7, no working-tree modifications)
- **Source of record:** FluidTokens/ft-cardano-fluidswaps-sc @ cf50edf86ffce037a2337ea834bc7d11a7079b56,
  validators/swap.ak — read in full (131 lines); sha256 3cb668dd57883bc25e18d34813eaf66beb68388b281878b0e359f351dd3c6f02
  verified by me (exact match). Supporting corpus files also read in full: lib/constants.ak
  (5 lines), lib/redeemer.ak (20 lines).

---

## Per-class findings

### 1. Fidelity — PASS (no findings)

Every policy-bearing literal, branch, operator and state transition of the source traced:

| Source (swap.ak) | Artifact | Verdict |
|---|---|---|
| Param `hashed_password` (13) | `WS-HASHED-PASSWORD PIC X(32) VALUE SPACES` (:171), consumed at the password leg (:265-271) | traced; placeholder posture disclosed (CBL-30(3)) |
| Param `owner_ada_pubkey_hash` (14) | `WS-OWNER-PKH PIC X(28) VALUE SPACES` (:172), consumed at Cancel (:285) | traced |
| Param `_owner_external_chain_pubkey` (15, underscore-unused) | `WS-EXT-OWNER-PUBKEY PIC X(33)` (:173) declared, **0 references in PROCEDURE DIVISION** (verified by awk count) | traced, recorded |
| Param `deadline` (16) | `WS-DEADLINE PIC S9(18) USAGE COMP-5 VALUE 0` (:174), consumed at Cancel (:283-284) | traced |
| Param `external_user_chain_pubkey` (17) | `WS-EXT-PUBKEY PIC X(33) VALUE SPACES` (:175), consumed at the ECDSA leg (:274-276) | traced |
| Redeemer `Claim(preimage, signature)` / `Cancel` (redeemer.ak 16-19) | `WHEN CONSTR 0 (CLAIM-PREIMAGE, CLAIM-SIGNATURE)` / `WHEN CONSTR 1 ()` (:249, :280) | tags verified against redeemer.ak (Claim declared first → 0, Cancel → 1) |
| `get_hash_from_bytearray_btc` (65-81): `0x18 ‖ magic_btc ‖ from_int_big_endian(len,1) ‖ preimage`, double sha2_256 | `WS-MAGIC-BTC` x-literal (:184) **byte-verified by me**: x"18426974636f696e…" = 0x18‖"Bitcoin Signed Message:\n" = exactly `#"18" ++ constants.magic_btc` (constants.ak 1-2), 25 bytes = PIC X(25); `CALL "cons-bytestring" USING WS-PRE-LEN CLAIM-PREIMAGE` (:255-257) = 1-byte length prefix (exact for lengths 0..255; preimage binds PIC X(32) so ≤ 32); `APPEND-BYTES(WS-MAGIC-BTC, WS-MSG-CORE)` (:258-259) preserves order `magic ‖ len ‖ preimage`; two `CALL "sha256"` (:260-263) = double hash | exact |
| `get_hash_from_bytearray_eth` (83-97) | not restated — **recorded** (banner :100-113, LIMITATIONS cabol line 9) as the CU-095 decimal-ASCII gap class (CU-095 LIMITATIONS:12 records exactly this gap class; CU-095 cabol ACCEPT w3-r1) | honest gap; net effect strictly stronger on Claim |
| `expect sha2_256(preimage) == hashed_password` (29) | `CALL "sha256"` on CLAIM-PREIMAGE then `IF WS-PW-HASH IS NOT EQUAL TO WS-HASHED-PASSWORD REJECT` (:265-271) | traced |
| `or { verify(btc), verify(eth) }` (30-41), `validate_signature_key` = `verify_ecdsa_secp256k1_signature(pubkey, msg, sig)` (99-101) | `MOVE FUNCTION VERIFY-ECDSA-SECP256K1-SIGNATURE(WS-EXT-PUBKEY, WS-MSG-HASH-BTC, WS-CLAIM-SIGNATURE) TO WS-SIG-OK` + `IF WS-SIG-OK IS NOT EQUAL TO 1 REJECT` (:274-279); argument order (pubkey, msg, sig) matches the source; the or collapses to its BTC arm — **recorded** | traced with recorded gap |
| `validate_swap_expired` (57-63): raw `Finite(begin) -> begin > deadline`, `_ -> False` | `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER WS-DEADLINE` (:283-284) — strict spelling per CBL-27; the open-bound one-tick corner is **recorded** (banner :121-129, LIMITATIONS cabol line 11); non-finite rejects on both sides (CU-089 view) | traced with recorded corner (see O-3) |
| `list.has(extra_signatories, owner_ada_pubkey_hash)` (47) | `VALIDATE SIGNATURE OF WS-OWNER-PKH` (:285) — the CBL-17 mapping | traced |
| `else(_) { fail }` (52-54) | no SCRIPT-PURPOSE + `SPENDING-INFO USAGE DATA TAG 1` boundary (:235) — recorded (banner :39-48, LIMITATIONS line 15, LD-C3/CBL-04) | traced |
| `_datum` ignored (20), `_own_ref` ignored (22) | `03 FILLER USAGE DATA. *> the ignored Option datum` (:239); SPENDING-REF declared for shape, never consumed | traced |
| Test module + pinned consts (103-130) | not translated — recorded (banner :130-136, LIMITATIONS line 14); the recorded cross-check `sha2_256(preimage) == hashed_password` is **TRUE — verified by me**: sha256 of bytes 31..39 ("123456789") = 15e2b0d3c33891ebb0f1ef609ec419420c20e320ce94c65fbc8c3312448eb225, exactly the pinned const | honest |

Net acceptance relation stated per CBL-28 (banner :147-155): Claim strictly stronger (ETH-framed
signatures reject), Cancel exact except the recorded one-tick open-bound corner, as-shipped
placeholders fail-closed. Purpose preserved (spending, TAG 1; header `* purpose: spending` :8);
no purpose swap. No silent simplification found.

### 2. Surface legality — PASS (no findings)

Every construct sanctioned. Full-form audit:

- Four divisions in order, `END CONTRACT CU-057-FLUIDSWAPS.` (:13-290) — CBL-01.
- Fixed columns: scripted check (Area A cols 8-11 / Area B col 12+, comments at col 7,
  zero tab characters) → **0 violations**, under a test the LOCK fixture also passes — CBL-02.
- Provenance banner complete (unit id, row id, repo, pin, path, sha256, license, purpose,
  base commit, date, lane, reviewer) :1-12 — CBL-03.
- No `SCRIPT-PURPOSE.` with the tagged LINKAGE (the only occurrence is the banner comment
  explaining its absence, :42) — CBL-04, LOCK-conform.
- `COMPILER-TARGET. CARDANO-UPLC-V3.` (:158-160) — CBL-05.
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + named paragraph `VALIDATE-SWAP.` (:241-242) — CBL-06.
- Every path ends ACCEPT (:289); three distinct REJECT reasons (:269-270, :278, :287) — CBL-07.
- One `01 SCRIPT-CONTEXT` in LINKAGE (:206) — CBL-08.
- Locked tagged positional layout byte-matches LOCK (:206-239): FILLER runs inputs→withdrawals,
  `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` (:215), `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH
  OCCURS DYNAMIC.` (:216-218), REDEEMER `USAGE DATA` (:229), `SPENDING-INFO USAGE DATA TAG 1`
  with `SPENDING-REF USAGE DATA TAG 0` / `TX-ID PIC X(32) USAGE BYTE-STRING` / `TX-INDEX USAGE
  INTEGER` (:235-238), datum slot as FILLER (source ignores it) — CBL-09.
- `EVALUATE MATCHING REDEEMER` with `WHEN CONSTR n (binds)` and `WHEN OTHER` — CBL-15; the
  empty-parens `WHEN CONSTR 1 ()` has accepted precedent (CU-146 cabol ACCEPT w4-r1, lines
  222/228/230). Bind targets declared in DATA DIVISION (:200-202) per CBL-15.
- Word relationals `IS NOT EQUAL TO` (:267, :277) — CBL-13; no C-family operators (scripted
  scan for `==` `!=` `&&` `||` `::` `txInfo` `fn ` `let ` `expect ` outside comments: none).
- `VALIDATE SIGNATURE OF WS-OWNER-PKH` (:285) — CBL-17; FC07:37/CU-129:263 form.
- `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER WS-DEADLINE` (:283-284) — CBL-18
  qualified form + CBL-27 strict `IS AFTER`; a WORKING-STORAGE deadline has accepted precedent
  (CU-214 cabol ACCEPT w5-r1, lines 266-267: `IS AFTER WS-EXPIRY`).
- CALL/FUNCTION spellings all registry/catalogue-documented:
  - `CALL "sha256"` — FC06:48 canonical (LD-C4 registered pair).
  - `CALL "cons-bytestring"` — LD-C4 registry entry `src/cps/transform.ml:3604`
    (`"cons-bytestring", binary_primop PConsByteString`); accepted precedent CU-113 cabol
    (ACCEPT w3-r2) :210; two-operand `USING int bytes RETURNING` shape = CU-043:663 (pending
    sibling, but the form stands on CU-113 + the registry).
  - `FUNCTION LENGTH-BYTES` — GRAMMAR §6 catalogue line 209; alias at
    `src/cps/transform_expr.ml:1144-1145`; accepted precedent CU-024 (ACCEPT w2-r1) :312.
  - `FUNCTION APPEND-BYTES` — GRAMMAR §6 line 209; alias at `transform_expr.ml:1138-1139`;
    accepted precedent CU-228 (ACCEPT w5-r2) :269,272.
  - `FUNCTION VERIFY-ECDSA-SECP256K1-SIGNATURE` — GRAMMAR §6 line 206; alias at
    `transform_expr.ml:1129`; the verdict-flag MOVE+IF spelling is the accepted CU-051
    (ACCEPT w3-r2, :277-280) / CU-060 (ACCEPT w5-r1, :292) pattern for VERIFY-*. First corpus
    use of the ECDSA variant — honestly flagged in the banner (:142-145); my campaign-wide grep
    confirms CU-057 is the only cabol artifact using it.
- No banned constructs (CBL-25): no PROGRAM-ID, FILE SECTION, TRANSACTION SECTION, REMARKS,
  GO TO, STRING/UNSTRING, floating point, pseudo-imports, embedded UPLC, host-language code.
  Single self-contained file — CBL-24.
- Scratch arithmetic widths coherent: WS-MSG-CORE X(33) = 1+32, WS-FINALIZED X(58) = 25+33,
  digest fields X(32), WS-SIG-OK PIC 9 — CBL-21/CBL-22 conventions.

Route note (A6): the parse rejection at :206:36 is the LOCK-identical failure (`01
SCRIPT-CONTEXT USAGE DATA TAG 0.` — same form, same `Unknown keyword '0'`, same column 36 as
LOCK's 10:36 per the style guide's baseline record). It is evidence, not a defect.

### 3. Idiomaticity — PASS (no findings)

Reads like the canonical FC set and LOCK: long-form FC05-style banner documenting datum/redeemer
shapes (:17-155), numbered policy comments in source order (:250-284), verb-noun paragraph
(VALIDATE-SWAP, CBL-20), WS- scratch prefix (CBL-21), distinct reject literals (CBL-07),
source-order legs within each arm, EVALUATE MATCHING dispatch per CBL-15. No
non-idiomatic-but-legal construct found; no accepted-precedent deviation found (the WS-deadline
spelling, empty-parens WHEN, verdict-flag IF, VALUE SPACES placeholders all follow accepted
artifacts cited above).

### 4. Honesty — PASS (no findings; observations O-1..O-4 below)

Every testable claim in SOURCE.md/LIMITATIONS.md (cabol section) audited:

- Source sha256 re-verified → exact match (claim "ran this ask" is true in substance).
- Magic literals byte-verified against constants.ak → exact (banner :30-32, :54-56).
- Redeemer tag claim (banner :28-29) verified against redeemer.ak 16-19 → exact.
- sha256 cross-check claim (LIMITATIONS line 14) → TRUE (verified by me, see class 1).
- "first secp256k1 verification in a corpus artifact" (banner :142-145) → TRUE
  (campaign-wide grep: only CU-057 uses VERIFY-ECDSA).
- "WS-EXT-OWNER-PUBKEY declared for provenance only, never consumed" (LIMITATIONS line 13) →
  TRUE (0 PROCEDURE references).
- "WS-MAGIC-ETH declared unconsumed" (LIMITATIONS line 18) → TRUE (0 PROCEDURE references);
  its x-literal byte-verified = 0x19‖"Ethereum Signed Message:\n" (26 bytes = PIC X(26)).
- "as shipped every path rejects fail-closed … deadline-0 corner unreachable behind the
  owner-signature leg" (banner :92-96, LIMITATIONS line 12) → sound: SPACES-filled 28-byte
  owner key hash can match no tx signatory, so Cancel's conjunction fails regardless of the
  VALUE 0 deadline; Claim's password leg compares a sha256 against SPACES bytes and the
  signature leg sees a SPACES key.
- DER secp256k1 signatures ≤ 72 bytes (LIMITATIONS line 10) → true; PIC X(72) covers.
- Parse gate claims (VERIFICATION.md cabol block) → reproduced by me exactly (see class 6).
- No overstated fidelity claim found; no missing limitation found (the four real gaps — ETH
  arm, fixed-width binds, open-bound corner, placeholder instantiation — are all recorded;
  A10 satisfied).

### 5. License / provenance — PASS (no findings)

Header (:1-12) carries all required fields: unit-id CU-057-fluidswaps, corpus-row CC-0057,
source-repo, source-commit cf50edf…, source-path validators/swap.ak, source-sha256 (matches my
verification), `license: unknown` recorded verbatim (the W7 user-ruling promotion over an empty
corpus record, settled by the user 2026-09-30 — judged as disclosure, which is complete and
never upgrades the value; SOURCE.md line 6/11 disclose the promotion explicitly), base-commit
2c2700dcc (verified present), date 2026-09-30, lane `w7-cu-0057-cabol` (unit-based, CBL-30(2)),
reviewer `queued` — correct for a first-round artifact (no earlier review round on this cell).

### 6. Parse evidence — PASS (no findings)

VERIFICATION.md cabol block records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. Reproduction (my own run):

```
$ _build/install/default/bin/cabol parse \
    /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.cabol
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.cabol:206:36
… Error: Unknown keyword '0'
exit=1
```

First diagnostic line matches VERIFICATION.md byte-for-byte; the rejected line is the LOCK-form
tagged LINKAGE declaration (same form and failure mode as LOCK's 10:36 baseline). A6 satisfied
on both prongs.

---

## Non-blocking observations (record corrections for the controller; no revise round)

- **O-1 (companion citation accuracy):** LIMITATIONS.md cabol line 20 says
  "cons-bytestring/APPEND-BYTES/LENGTH-BYTES carry accepted-corpus precedent
  (CU-043/CU-228/CU-024)". CU-228 ✓ (ACCEPT w5-r2) and CU-024 ✓ (ACCEPT w2-r1) are accepted,
  but **CU-043 cabol is `authored-pending-review`** (coverage.jsonl row,
  `CU-043-sundaeswap-v3-contracts.cabol | authored-pending-review`) — a W7 co-wave sibling
  (W7-makeup-selection.md row 43), not accepted precedent. The substance is true via another
  route: CU-113 cabol (ACCEPT w3-r2) uses `CALL "cons-bytestring"` at its line 210. The
  artifact itself makes no accepted-status claim (banner :59-60 says only "the CU-043 cons
  spelling", which is factually a spelling CU-043 uses), and the form is registry-sanctioned
  independently (transform.ml:3604), so legality is unaffected. The artifact banner also cites
  "the CU-226 provenance-constant shape" (:111-113) and "the CU-062/CU-226 convention" (:134)
  — both also pending W7 siblings; the judgments they support (declared-unused constant;
  untranslated test fixtures) stand on their own merits and on grammar/COBOL ordinariness.
  Recommended controller fix: repoint the cons-bytestring precedent at CU-113 in the
  companions.
- **O-2 (banner precedent understatement, conservative direction):** banner :141-143 flags
  "the 25-byte x-literal magic (prior x-literals were 1-4 bytes, CU-060/CU-095)". CU-060's
  x-literal is 4 bytes ✓, but CU-095's cabol contains no x-literal at all (it is the
  decimal-ASCII gap-class cite), and accepted CU-213 cabol (ACCEPT w3-r2) already shipped a
  23-byte x-literal at its line 254 (`VALUE x"5468652043617264616E6F204D61737465727069656365"`),
  so "1-4 bytes" understates the accepted precedent. The flag over-warns rather than
  under-warns; no action required.
- **O-3 (relation label precision):** banner :127-129 and LIMITATIONS line 11 label the
  open-bound corner "neither weaker nor stronger (CU-040 corner class)". Derived exactly:
  on closed finite and non-finite lower bounds the two readings coincide; on an open finite
  bound b == deadline the source rejects and the artifact accepts; on every other open bound
  they coincide — so the corner is a strict one-tick widening of Cancel (artifact ⊇ source on
  that leg). The plain-words direction IS fully disclosed in both records ("the source
  rejects … and this artifact accepts", banner :125-127), so there is no honesty breach; the
  borrowed CU-040 class label is just coarser than the derivation. Suggest future records say
  "one-tick fail-open on the open-bound class" for this shape.
- **O-4 (unverifiable sub-claim, immaterial):** banner :58-60 "…and both fail above one byte"
  (cons-bytestring vs Aiken `bytearray.from_int_big_endian(size, 1)` at size ≥ 256) could not
  be verified — Aiken's library sources are not vendored in the corpus (only aiken.lock), and
  I did not fetch the upstream Aiken repo. Immaterial to policy: the preimage binds PIC X(32)
  so pre_len ≤ 32 always, and longer preimages are already the recorded fixed-width-bind gap.

---

## Checks run (all executed this session)

1. `shasum -a 256` on the artifact and the pinned swap.ak → 2756bb0b…cf67 and 3cb668dd…3c6f02,
   both exact matches to the ask.
2. Read in full: swap.ak (131 lines), lib/constants.ak, lib/redeemer.ak, the artifact (290
   lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, the rubric, sections/cabol.md, the LOCK
   fixture.
3. Python byte-verification: WS-MAGIC-BTC literal == 0x18‖"Bitcoin Signed Message:\n" (25
   bytes); WS-MAGIC-ETH literal == 0x19‖"Ethereum Signed Message:\n" (26 bytes); both equal
   `#"18"/#"19" ++ constants.magic_*`; sha256(x"313233343536373839") ==
   15e2b0d3c33891ebb0f1ef609ec419420c20e320ce94c65fbc8c3312448eb225 == pinned hashed_password.
4. Parse reproduction (exact command and output in class 6).
5. Registry/catalogue greps: GRAMMAR §6 lines 206/209; src/cps/transform.ml:3604;
   src/cps/transform_expr.ml:1125-1145.
6. Precedent status audit (read-only greps of corpus-idiomatic/cardano-2026-08-29/
   review-log.jsonl and coverage.jsonl): CU-024 ACCEPT w2-r1; CU-040 ACCEPT w1-r2; CU-051
   ACCEPT w3-r2; CU-060 ACCEPT w5-r1; CU-084 ACCEPT pilot-r2; CU-089 ACCEPT w1-r2; CU-095
   ACCEPT w3-r1; CU-113 ACCEPT w3-r2; CU-146 ACCEPT w4-r1; CU-214 ACCEPT w5-r1; CU-228 ACCEPT
   w5-r2; CU-213 ACCEPT w3-r2; CU-043/062/226 cabol authored-pending-review.
7. Scripted column/tabs/comment-column check (0 violations, LOCK-calibrated).
8. awk PROCEDURE-division reference counts for WS-EXT-OWNER-PUBKEY and WS-MAGIC-ETH (0/0).
9. Cross-language-leakage grep outside comments (none).
10. `git log --oneline -1 2c2700dcc…` (base commit present) and `git status`/`git log` on the
    unit path (artifact committed by 0851e64b7, clean).

## What I did NOT check

- The `dune exec cabol -- parse` command string via dune itself (the ask forbids running
  dune/make); I ran the underlying binary `_build/install/default/bin/cabol` directly, which
  exists and reproduces the recorded diagnostic exactly. Binary staleness relative to the base
  pin was not assessed beyond that reproduction.
- Aiken `from_int_big_endian` overflow semantics at size ≥ 256 (O-4 — sources not vendored).
- The other four language artifacts of CU-057 (out of scope for this cell); cross-language
  unit posture reconciliation is the controller's per the W7 wave note.
- The campaign lock/catalogue ledgers beyond the read-only precedent-status greps above; no
  ledger was written.
- No builds, no corpus-code execution, no edits outside this dossier.
