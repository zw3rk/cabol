# Senior review — W3 r1 — CU-227-scalus-starter-hello-cardano × cabol

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
  allowance was exhausted (fallback law: CLAUDE.md, packet §2).
- **Date:** 2026-09-27 (review executed 2026-09-28 session).
- **Campaign base commit:** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (`git merge-base --is-ancestor 2c2700dcc… HEAD` → true, run this session).
- **Round:** W3 review round 1 (campaign plan T-21); first review round for this
  artifact, so the header's `reviewer: queued` is the correct lane spelling (CBL-30(1)).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-227-scalus-starter-hello-cardano/CU-227-scalus-starter-hello-cardano.cabol`
  (246 lines).
- **Source of record:** `…/cardano-smart-contract-corpus-2026-08-29/repositories/scalus3/scalus-starter/8b2a87ea971a/src/main/scala/starter/MintingPolicy.scala`
  — read IN FULL (125 lines), hash-verified this session.
- Reviewer is not the author lane (`w3-cu-0227-cabol`). No translator self-report was
  requested, reconstructed, or consulted (bias control, plan §9); SOURCE.md and
  LIMITATIONS.md were audited as claims, never credited as proof.

## VERDICT

**ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true** —
every locked-surface form used is authority-sanctioned and the pre-lock parse rejection
is reproduced and logged below).

No blocking findings in any of the six rubric classes. Four non-blocking precision
notes (N-1..N-4) are recorded for the ledger; none requires a revise round.

## Checks run (all executed in this review session)

1. `shasum -a 256` on the source of record →
   `73e74ca142ef43855c3b5b342fc723ca6e2566d925686f99bad6fb9b3c64c80a` — matches the
   ask's expected pin. Read the file IN FULL.
2. `shasum -a 256` on the artifact →
   `d62ba9555648aae555b29b487b36b0640cce7cb568cb0ba8fca764ef856c3c7e` — matches the
   ask's pin.
3. **Parse gate (A5/A6), run exactly as the ask names, from
   `/Users/angerman/Projects/zw3rk/cabol`:**
   `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-227-scalus-starter-hello-cardano/CU-227-scalus-starter-hello-cardano.cabol`
   → **exit 1**; first diagnostic line:
   `examples/corpus-idiomatic/cardano-2026-08-29/CU-227-scalus-starter-hello-cardano/CU-227-scalus-starter-hello-cardano.cabol:163:36: examples/corpus-idiomatic/car…`
   (full: `…cabol:163:36: … Syntax error` / `Error: Unknown keyword '0'` pointing at
   col 36 of artifact line 163, `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`).
   This **exactly reproduces** VERIFICATION.md:11-14 (exit 1,
   `parse-rejected-route-prelock`, diagnostic `…cabol:163:36: examples/corpus-idiomatic/car`)
   and mirrors the byte-locked fixture's own `10:36 Unknown keyword '0'` rejection
   (style-guide A6 caveat, `sections/cabol.md:21-37`). The rejected form is the locked
   tagged LINKAGE (CBL-09, LOCK:10) — rejection is evidence, not a defect.
4. **CALL-probe registry at the base pin:** `git show 2c2700dcc…:src/cps/transform.ml`
   → `value-of-mint-asset` doc at :2672 ("Returns the integer mint quantity (negative
   for burns) or 0 when absent"), definition :2676; `tx-valid-from`/`tx-valid-to` doc at
   :2690 ("Errors at runtime if the bound is NegInf / PosInf"); registry entries at
   :3568 (`value-of-mint-asset`) and :3572 (`tx-valid-to`). **All four banner line
   cites (:2672, :2676, :2690, :3568-3572) verified exact at the base commit** (they are
   shifted in the current working tree — :2715/:3611 — so the base-pin citation method
   was correct, not fabricated).
5. `sed -n '2099,2145p' src/cps/transform_v3_helpers.ml` → `bound_effective_endpoint`
   and its doc: TX-VALID-TO yields "the last POSIX millisecond it can contain (the
   finite upper bound, −1 when the bound is STRICT, unchanged when CLOSED)"; on
   NegInf/PosInf the `PUnConstrData` navigation "will error at runtime". **Both
   one-tick divergence claims in LIMITATIONS.md:11-12 verified against this
   implementation.**
6. `grep -n` over the whole artifact for the source's policy literals → all traced (see
   Class 1).
7. Fixed-column layout audit (python3): division/section headers and `01` items at
   col 8, `02` at col 11, `03` at col 14 (LOCK:10-22 layout exactly), sentences at
   col 12+, comments `*` at col 7, no tabs, no non-comment line > 72 columns — **PASS**
   (CBL-02).
8. Precedent verification runs: FC04 `ref.cabol` (MINTING-POLICY-OF :5, canonical
   minting shell); LOCK (tagged LINKAGE, VALIDATE SIGNATURE OF … USING TX-INFO OF
   SCRIPT-CONTEXT :48-49); FC05:70 (`CALL "tx-valid-from"` inside WHEN CONSTR —
   canonical validity-probe attestation); CU-201 (accepted pilot) :71/:89-90/:100-117/
   :127-128; CU-203 :107-111/:133/:160-161/:188-190/:198-200/:217-222; CU-089 (w1-r2
   ACCEPT) :113/:163-164; CU-135 :173/:312-315; CU-084 pilot-r2 REVIEW.md F4 ruling
   (MAP-OF sanctioned compiler surface); CU-007 (w2-r1 ACCEPT) :697+ (CALL lexically
   inside IF); CU-040 :387 (CALL "tx-valid-to" lexically inside a WHEN arm); CU-205:86,
   :102-104 (numeric constant spelled in full; PKH constant).
9. Phase 8 authority: `PHASE8-DESIGN-ACTIONS.html` carries LD-C3 ("One inline, tagged
   LINKAGE record with ordered positional fields. Locked replacement") and LD-C4 ("One
   documented builtin spelling for each COBOL invocation form"); both present and
   `active` in `locked-surface-migration-2026-09-14/phase8-action-ledger.json`.

## Class 1 — Fidelity (blocking): PASS

Source policy legs vs artifact (all source line refs from the full read of
`MintingPolicy.scala`):

| Source | Artifact | Verdict |
|---|---|---|
| `mintDeadline = BigInt("1893456000000")` (:50) = 2030-01-01T00:00:00Z | `WS-MINT-DEADLINE PIC S9(18) USAGE COMP-5 VALUE 1893456000000` (:150-151) | exact, spelled in full (CU-205:102 constant rule; CU-205:86 numeric-VALUE precedent); 1893456000 s = 2030-01-01T00:00:00Z re-derived (21915 days = 60·365+15 leap) |
| `mintedTokens.toList match Cons((tokName, amount), Nil)`; `case _ => fail("Multiple tokens found")` (:85-94) — 0-entry and ≥2-entry arms fail identically | census `INSPECT MINT-VALUE TALLYING WS-ASSET-COUNT FOR ANY ASSET OF CURRENT-POLICY-ID`; `IS NOT EQUAL TO 1 → REJECT BECAUSE "MULTIPLE TOKENS FOUND"` (:207-212) | faithful: covers both arms with the source's own message; CU-201:115-117 idiom |
| `require(tokName == tokenName, "Token name not found")` (:87) | `CALL "value-of-mint-asset" USING CURRENT-POLICY-ID WS-TOKEN-NAME RETURNING WS-MINT-QTY`; `IS EQUAL TO 0 → REJECT BECAUSE "TOKEN NAME NOT FOUND"` (:219-224) | faithful given census==1; registry semantics verified (check 4); zero-qty corner recorded as one-tick stronger (LIMITATIONS.md:12, verified) |
| `if amount > BigInt(0)` fence; burn (negative) skips (:88-92) | `IF WS-MINT-QTY IS GREATER THAN 0 … END-IF` wraps the deadline fence (:231-236); negative skips | exact; probe returns negative for burns (transform.ml:2673) |
| `to = tx.validRange.to.finiteOrFail(…); require(to <= mintDeadline, …)` (:91-92) | `CALL "tx-valid-to" RETURNING WS-VALID-TO; IF WS-VALID-TO IS GREATER THAN WS-MINT-DEADLINE → REJECT BECAUSE "MINTING DEADLINE PASSED"` (:232-235) | exact on closed and strict-below-deadline bounds; PosInf probe error ≈ finiteOrFail failure (verified, check 5); the single divergent corner (strict upper at deadline+1 ms: source rejects raw bound, probe yields deadline) is honestly recorded as one-tick weaker (LIMITATIONS.md:11) — I re-derived both sides and confirm it is the only divergence |
| `require(tx.isSignedBy(adminPubKeyHash), "Not signed by admin")` (:97) | `VALIDATE SIGNATURE OF WS-ADMIN-KEY USING TX-INFO OF SCRIPT-CONTEXT` (:240-241) over declared SIGNATORY view (:175-177, LOCK:20-22) | faithful; canonical form carries no message literal (LOCK:48, CU-203:217-222 precedent) — see N-5 observation below |
| `param.to[MintingConfig]` deployment baking (:24-28, :120-121) | WS VALUE SPACES deployment placeholders `WS-ADMIN-KEY PIC X(28)` / `WS-TOKEN-NAME PIC X(32)` (:144-146) | disclosed trust-model-preserving relocation (CBL-30(3)); fail-closed as shipped (LIMITATIONS.md:16) — verified sound: an all-space key matches no signatory, so every invocation rejects until deployment fills WS |
| redeemer unused (:114-119) | `02 REDEEMER USAGE DATA.` opaque (:189) | exact |
| own policy only (`tx.mint.tokens(ownPolicyId)`, :81) — foreign-policy mints not constrained | artifact likewise never rejects foreign policies | faithful subtlety, handled correctly (unlike CU-201 whose source had exact-Value equality) |

A9 purpose preserved: minting throughout (`MINTING-POLICY-OF` :133, MINTING-INFO TAG 0
:197-198, banner `* purpose: minting` :8); no SCRIPT-PURPOSE on the locked tagged
LINKAGE (CBL-04). No silent simplification found; the net acceptance relation sentence
required by CBL-28 is present (banner :101-115) and its two boundary-tick claims both
verified against the implementation.

## Class 2 — Surface legality (blocking): PASS

Every construct sanctioned; each checked against authority:

- Four divisions, `END CONTRACT CU-227-SCALUS-HELLO-CARDANO.` — CBL-01, FC04:1-5,73.
- `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` in IDENTIFICATION — FC04:5, CBL-04;
  no fabricated policy-id literal.
- No `SCRIPT-PURPOSE.` with the tagged LINKAGE — CBL-04 (LOCK omits it; LD-C3); purpose
  stated in the banner.
- `COMPILER-TARGET. CARDANO-UPLC-V3.` — CBL-05, FC04:17. (The W3-specific
  v3-pragma-plus-mint-forms grammar failure the ask warns about is the pascard
  program/params/purpose shell's issue; in cabol the FC04 composition of
  MINTING-POLICY-OF + CARDANO-UPLC-V3 is itself the canonical exemplar.)
- Locked tagged LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0` / `02 TX-INFO USAGE DATA
  TAG 0` / positional FILLERs — CBL-09, LOCK:10-29, LD-C3 (verified in the Phase 8
  HTML, check 9). TxInfo slot order matches CU-201:65-82/CU-203:127-146 exactly
  (mint at position 5, validity range 9th, signatories 10th).
- `MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA` (:171) — parser-sanctioned
  (CU-084 pilot-r2 F4 ruling: `parser.mly` `map_of`; golden map_insert_abi) and
  campaign-attested CU-201:71/CU-203:133.
- `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC` (:175-177) — LOCK:20-22.
- `TIME-RANGE USAGE POSIX-TIME-RANGE` (:174) — LOCK:19, CU-089:113 (the lane flagged
  the checker-requirement uncertainty honestly; harmless either way since the probe
  navigates the context independently — transform_v3_helpers).
- `02 MINTING-INFO USAGE DATA TAG 0 / 03 POLICY-SYMBOL USAGE DATA` (:197-198) —
  CU-201:89-90, CU-203:160-161 (MintingScript = Constr 0 [CurrencySymbol]; LD-C3 tag
  as the one purpose declaration).
- `INSPECT … TALLYING … FOR ANY ASSET OF CURRENT-POLICY-ID` (:207-209) — FC04:58-60
  canonical, CU-201:115-117, CU-203:188-190; INSPECT tallying-only per CBL-25.
- `CALL "value-of-mint-asset" USING CURRENT-POLICY-ID WS-TOKEN-NAME RETURNING
  WS-MINT-QTY` (:219-221) — registered at base pin (check 4, transform.ml:3568); exact
  shape CU-203:198-200.
- `CALL "tx-valid-to" RETURNING WS-VALID-TO` (:232) — registered at base pin
  (transform.ml:3572); canonical sibling FC05:70 (`tx-valid-from`); CU-089:164,
  CU-135:312, CU-123:295, CU-138:259, CU-040:387. Nested inside IF: statements nest in
  IF by GRAMMAR §5, and the composition is campaign-attested (CU-007:697+ CALL inside
  IF, w2-r1 ACCEPT; FC05:70/CU-040:387 CALL inside WHEN lexically).
- Word relationals (`IS NOT EQUAL TO`, `IS EQUAL TO`, `IS GREATER THAN`) — CBL-13,
  FC04:52.
- `VALIDATE SIGNATURE OF … USING TX-INFO OF SCRIPT-CONTEXT` (:240-241) — LOCK:48-49,
  CU-203:217-218.
- `REJECT BECAUSE` with three distinct reason literals, `ACCEPT.` last (:243) — CBL-07.
- No invented syntax, no pseudo-imports, no embedded UPLC, no cross-language leakage
  (no `tx.mint`, no camelCase, no C-family operators). Single self-contained file —
  CBL-24.

## Class 3 — Idiomaticity (quality): PASS (two citation-precision notes, non-blocking)

Reads like FC04 + the accepted CU-201/CU-203 minting family: numbered policy-step
comments (CBL-23, FC04:49-70), banner leg-mapping, WS- prefixed scratch (CBL-21), PIC
conventions per CBL-22 (X(28) key hash, X(32) token name = CU-092:132/CU-203:107,
S9(18) COMP-5 times/amounts), mixed alphanumeric/COMP-5 parameter group precedented
(CU-131 `WS-POLICY-CONSTANTS`, CU-137 `WS-CURRENCY-PARAM`, CU-135 `WS-INSTANCE`),
paragraph name `VALIDATE-TOKEN-MINT.` verb-noun (CBL-20), CONTRACT-ID derived from the
unit id. No deviation from accepted precedent.

## Class 4 — Honesty (blocking): PASS

Every auditable claim in SOURCE.md (cabol) and LIMITATIONS.md (cabol) was tested:
placeholder relocation, width caveat, both one-tick divergences (verified against the
shipped probe implementation, checks 4-5), finiteOrFail message non-spelling, param
decode disclosure, fail-closed-as-shipped, net-acceptance sentence, and the lane
uncertainties (Phase 8 read-depth, TIME-RANGE choice, INSPECT-over-MAP-OF F4 class,
CURRENT-POLICY-ID from wave usage). No overstated fidelity, no missing limitation of
substance, no fake verification data. VERIFICATION.md's cabol row reproduces exactly
(check 3).

## Class 5 — License/provenance (blocking): PASS

Artifact banner :1-12 carries unit-id, corpus-row CC-0227, repo, pin
`8b2a87ea971a…`, path, source sha256 `73e74ca1…4c80a` (hash re-verified, matches),
license `unknown` (corpus row says unknown — carried verbatim, no invented license),
base commit, date 2026-09-27, lane `w3-cu-0227-cabol`, reviewer `queued` (correct for a
round-1 artifact per the ask's rule). SOURCE.md mirrors all fields. A8: no GPL/AGPL
marker asserted; `unknown` honestly recorded.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (cabol) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic line — all reproduced exactly by my own
run of the named command (check 3).

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned — tagged LINKAGE (LOCK/CBL-09/LD-C3), MAP-OF clause (parser +
CU-084 F4), probes (base-pin CALL registry + canonical/corpus attestation),
MINTING-POLICY-OF (FC04:5), typed USAGEs (LOCK/CBL-09); (b) the parse failure is
reproduced (exit 1, 163:36, `Unknown keyword '0'`) and logged in VERIFICATION.md.
Recommended coverage state: `accepted-pending-route`.

## Non-blocking notes for the ledger

- **N-1 (citation precision, banner line-pointers).** Three banner/companion cites point
  at nearby-but-wrong lines; in each case the cited artifact does carry the form:
  (i) banner :122 "S9(18) COMP-5 probe receivers at WS level (CU-135:127)" — CU-135:127
  is a banner comment; the receiver is `WS-TO PIC S9(18) USAGE COMP-5` at CU-135:173
  (cleaner cite: CU-089:98-99); (ii) banner :64-65 "(the CU-203:186-192 idiom)" for the
  name-probe CALL — CU-203:186-192 is the census block; the CALL is CU-203:198-200;
  (iii) LIMITATIONS.md:18 "CU-203:102-104" for the CURRENT-POLICY-ID binding — that
  range is the WS-parameter comment; the binding text is CU-203:154-161 (CU-201:100-117
  and CU-108:37-39 in the same list are exact). No policy impact; the underlying
  attestation exists in every case.
- **N-2 (citation precision, composition attestation).** Banner :117-118 flags
  `CALL "tx-valid-to"` nested inside IF as "attested inside WHEN, CU-135:312-315" —
  CU-135:312 is lexically paragraph-level inside `VALIDATE-BID`, which is PERFORMed
  from a WHEN arm (CU-135:239): true on the execution path, loose as a lexical
  attestation. Lexical precedent exists (FC05:70 and CU-040:387 inside WHEN; CU-007:697+
  inside IF), so the flagged composition is sanctioned regardless.
- **N-3 (disclosure wording).** LIMITATIONS.md:14 says malformed config "rejects at the
  LINKAGE boundary decode" — the artifact's config is deployment-baked WS, not
  LINKAGE-decoded Data; a malformed deployment config in fact fails closed at the
  signature/probe legs (LIMITATIONS.md:16 states this correctly). The disclosed gap
  (no `param.to[MintingConfig]` counterpart) is accurate; only the mechanism phrase is
  imprecise. Suggested wording for a future companion touch-up: "…has no counterpart;
  a malformed deployment config fails closed at the signature/name legs (N-3), not at a
  decode site."
- **N-4 (systemic observation, not a CU-227 deviation).** `WS-ASSET-COUNT PIC 9(2)`
  (:154) is a modulo-100 census counter: a hypothetical mint value with exactly 101
  distinct asset names under the current policy would wrap to 1 and could pass the
  census where the source fails "Multiple tokens found". Shared verbatim with accepted
  precedents CU-201:56/CU-203:116, so under the campaign consistency law this is a
  convention-level latent issue (for the controller's backlog), not an artifact finding.
- **N-5 (observation, message literal).** The source's `"Not signed by admin"`
  diagnostic rides the messageless canonical `VALIDATE SIGNATURE` form. Campaign
  precedent (LOCK:48, CU-203:217-222, CU-205:169 — all accepted without a per-message
  limitation entry) treats signer-leg messages as non-policy diagnostics, so no
  disclosure is required; noted for completeness since LIMITATIONS.md:13 discloses the
  analogous finiteOrFail message non-spelling.

## What I did NOT check

- Did not run `dune build`/`make` (forbidden by the ask); the parse gate used the
  existing `_build/install/default/bin/cabol` binary, which was present and runnable.
- Did not audit the unit's non-cabol artifacts (pascard/adabasic/karda/cardalog) —
  other reviewers' cells; the ask's W3 minting-shell note about
  `Context.Tx.MintsExactlyOne`/`AuthoritySpent` compositions concerns those routes,
  not this cabol artifact.
- Did not execute any corpus code (corpus root read-only; only `shasum` and file reads
  against it).
- Did not re-verify the style guide's LOCK sha pin or the FC00-FC07 parse-clean census
  (re-verified by the guide itself 2026-09-22; my session verified the layout of the
  artifact against LOCK's text directly).
- Could not read the Scalus library's own `Interval`/`TxInfo` definitions (not vendored
  in the corpus); the one-tick divergence analysis rests on the source's visible
  `validRange.to.finiteOrFail` (raw bound value, closure flag unused) plus the shipped
  probe implementation — both of which I did verify. The "ledger serializers
  canonicalize zero-quantity entries out of mint values" mitigation note
  (LIMITATIONS.md:12) is plausible but was not independently verified here; it is not
  load-bearing (the corner is disclosed as stronger either way).
- Did not check the campaign ledgers (campaign.lock.json, coverage.jsonl,
  review-log.jsonl, STATUS.md) — out of scope and write-prohibited; verdict recording
  is the controller's A11/A12 action.
