# Senior review — CU-056-cardano-swaps × cabol (W4 round 1)

- **Verdict: ACCEPT** (accepted-pending-route per plan A6 — a6_confirmed, route rejects the locked forms, failure reproduced and logged)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); never the author lane
- **Date:** 2026-09-28
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (campaign plan T-21, W4 r1)
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-056-cardano-swaps/CU-056-cardano-swaps.cabol`
- **Source of record:** `repositories/fallen-icarus/cardano-swaps/5657d09c2f85/aiken/validators/two_way_swap.ak` (corpus snapshot, read in full)

## Verdict rationale by rubric class

### 1. Fidelity (blocking) — PASS

Subject: the pinned file's `swap_script` spending validator (two_way_swap.ak:18-198); the
companion `beacon_script(dapp_hash)` (200-303) with publish/mint/withdraw endpoints is recorded
in the banner, not rendered, under the LD-C3 one-purpose LINKAGE justification — the accepted
CU-050 convention (CU-050 `.cabol:43-47`: one ScriptInfo constructor, mint invocations reject at
the boundary decode). Judged as honest recording of an inherent gap, not a purpose swap.

Every policy-bearing element of the four spend arms traced:

- Redeemer ABI: `SwapRedeemer` declaration order SpendWithMint/Stake/TakeAsset1/TakeAsset2 =
  Constr 0/1/2/3 (types.ak:22-27) — matches `EVALUATE MATCHING REDEEMER` arms (artifact:337-345),
  `WHEN OTHER` rejects (CBL-14).
- Datum ABI: twelve `SwapDatum` fields in declaration order (types.ak:5-20) match the LINKAGE
  04-children (artifact:312-323); `Option` Some=Constr 0 / None=Constr 1 handled by
  `USAGE DATA TAG 0 OPTIONAL` + `data-constr-tag` (LOCK:40-43 pattern); `Rational` =
  Constr [numerator, denominator] per common/types.ak:11-14 (artifact:320-321, 629-642).
- Datum-required gate (source `expect Some(...)` at 28/50/94/160) hoisted above the dispatch —
  disclosed as conjunct reorder (artifact:335-353, LIMITATIONS:21). Sound: `RejectStmt` compiles
  to terminal `TError` (base-pin `src/cps/transform.ml:2211-2215`), so control flow is exact.
- SpendWithMint (21-41): mint leg proxied as `value-of-mint-asset(beacon_id, pair_beacon) != 0`
  (weaker proxy, disclosed, affects reject reason only), then fail-closed REJECT for the
  inexpressible staking-approval leg (artifact:376-385) — CBL-28(b) posture, disclosed
  (LIMITATIONS:10-11,13).
- SpendWithStake (43-63): total reject, both legs inexpressible (artifact:395-396;
  LIMITATIONS:12) — verified: the base-pin probe table has no address-staking-credential and no
  withdrawals-keyed probe (transform.ml dispatch table, names enumerated below).
- TakeAsset1/TakeAsset2 (67-195) render the full `valid_swap` discipline (utils.ak:480-592):
  - roles: taking_asset2 False → offer=asset1/ask=asset2/asset1_price; True → the reverse
    (utils.ak:525-530) — artifact:403-408 / 415-420 move the roles and select the price exactly.
  - expiration fence (517-522): Some-dispatch by tag, then upper <= expiration
    (artifact:440-452); the one-tick open-bound nuance (tx-valid-to effective bound vs the
    source's raw `Finite` bound, get_upper_bound utils.ak:43-48) is disclosed in banner and
    LIMITATIONS:17. The effective-bound semantics claim is true at the base pin:
    `valid_to_lookup` ends in `bound_effective_endpoint ~dir:(-1)`
    (`src/cps/transform_v3_helpers.ml:2164-2184`).
  - input sums (533-544) via `sum-input-value-at-script` ×3 (artifact:459-467); census
    == 1 stronger-than-source corner disclosed (LIMITATIONS:14).
  - corresponding output (547-560 → swap_output_value 401-477) as output census == 1 +
    first-output read probes — stronger + first-position, disclosed (LIMITATIONS:15).
  - datum continuation (500-514, 424): twelve field-wise pins, `prev_input` = Some(own ref) by
    tag 0 + TX-ID/TX-INDEX equality against SPENDING-INFO (artifact:488-599) — the CU-050
    out_ref pin idiom (CU-050 `.cabol:565,570`); unpinned output-datum root tag disclosed
    (LIMITATIONS:16).
  - ada leg (569-577): source skips when offer_id or ask_id is ada; artifact rejects
    ada-o < ada-i only when neither role policy equals the empty sentinel (artifact:619-628) —
    logically equivalent, empty-policy sentinel per CU-013/CU-050 idiom.
  - price flux (582-585): `offer_taken * num <= ask_given * den` cross-multiplied exactly
    (artifact:644-649); ask-not-taken (588-591): ask_given >= 0 (artifact:650-653).
  - value-shape expects of extract_ask_and_offer_quantity (extraneous-asset errors at
    utils.ak:141/151/160/164/179/190/197, missing-ada `expect` at 119) not restated — disclosed
    as weaker corners (LIMITATIONS:18). Accurate.

Banner/LIMITATIONS source-citation audit against the corpus snapshot: every checked line number
is correct (valid_swap 480-592, swap_output_value 401-477, valid_swap_output 215-317,
beacon_destination_check 322-396, extract 79-212, staking_credential_approves 36-59 with
None→True at 45 and Script→has_key at 53, minting execution 71-76, staking execution 78-86,
beacon hash derivations 54-74/70-74, sorted pair 61-69/267-271, price positivity 291-313,
expiration legs 256-262). One off-by-one: the pubkey branch is cited as "49" — the actual
`list.has(extra_signatories,skey)` is common/utils.ak:50 (49 is its comment line). Non-policy-
bearing citation drift; characterized semantics is accurate.

### 2. Surface legality (blocking) — PASS (A3/A7)

- Locked tagged LINKAGE (`01 SCRIPT-CONTEXT USAGE DATA TAG 0`, 15-field TX-INFO with FILLERs +
  `TIME-RANGE USAGE POSIX-TIME-RANGE` + `SIGNATORY … PAYMENT-KEY-HASH OCCURS DYNAMIC`,
  `REDEEMER USAGE DATA`, `SPENDING-INFO USAGE DATA TAG 1` + `SPENDING-REF TAG 0` +
  `TX-ID PIC X(32) USAGE BYTE-STRING` + `TX-INDEX USAGE INTEGER`, `… USAGE DATA TAG 0 OPTIONAL`
  datum with typed children) is LOCK verbatim in shape (`test/family/locked_fc01/
  family_vesting_claim.cabol:10-43`). No SCRIPT-PURPOSE emitted — correct for the locked tagged
  LINKAGE (CBL-04 correction record; LOCK carries none). No minting-shell/v3-pragma composition
  (the wave-relevant FC04 failure mode does not apply).
- Every CALL spelling exists in the base-pin dispatch table (`git show
  2c2700dcc:src/cps/transform.ml`, "V3 ScriptContext probes" table ~3565-3606):
  value-of-mint-asset, tx-valid-to, count-tx-inputs/outputs-at-script,
  sum-input/output-value-at-script, read-output-datum-field-bytes/data, data-constr-tag,
  data-constr-field-int/bytes, data-equals. Arities verified against the handler match arms
  (e.g. `tx-valid-to` takes no USING and requires RETURNING, transform.ml:2705-2713;
  `read-output-datum-field-*` requires an integer-literal field index — the artifact passes
  literals 0-11).
- `FUNCTION EQUALS-BYTES` is in the GRAMMAR §6 intrinsic catalogue
  (`docs/CABOL - Formal Grammar Specification.md:210`); `IF NOT FUNCTION EQUALS-BYTES(…)`
  precedented (CU-050:565).
- Other forms all precedented in accepted artifacts: `EVALUATE MATCHING … WHEN CONSTR n ()` +
  WHEN OTHER (CU-005/008/146…), `COMPUTE` (CU-008/132…), `PIC 9 VALUE 0` (CU-132:246-248),
  `PIC X(1) VALUE x""` ada sentinels (CU-013:139-140, CU-050:217-218), `WS-OWN-HASH PIC X(28)
  VALUE SPACES` CBL-30(3) placeholder (CU-050:212), named `USAGE DATA` WS items (CU-050:250-267),
  `PIC X(n) USAGE BYTE-STRING` datum fields (CU-005:108), `MOVE <field> OF <datum> TO WS-…`
  (CU-132:387, CU-110:319-321), qualified CALL USING operands (CU-008:257), PERFORM-paragraph
  structure with terminal REJECT then ACCEPT (CU-050:323-330; REJECT→TError at base pin).
- Columns: division/paragraph names at col 8 (33 lines), sentences at col 11+ (LOCK's own
  02-level sits at col 11), comments `*` at col 7, no tabs. The single 87-char line (line 6,
  source-sha256 banner) is campaign convention (identical length in accepted CU-050:6 and
  CU-013:6).
- Banned-token sweep (GO TO/STOP RUN/GOBACK/NEXT SENTENCE/PROGRAM-ID/REMARKS/FILE SECTION/
  TRANSACTION SECTION/INSPECT/UNSTRING/STRING/CURRENT-TIME/FUNCTION NOW/SCRIPT-PURPOSE/
  MINTING-POLICY-OF): no construct hits — the only match is the banner comment that explains
  SCRIPT-PURPOSE is deliberately absent (artifact:31).

### 3. Idiomaticity (quality) — PASS

Reads like the canonical set and the accepted CU-050 idiom: verb-shaped named paragraphs
(VALIDATE-SWAP-SCRIPT, CHECK-OWN-INPUT, SPEND-WITH-MINT, …, CHECK-SWAP-FLUX), WS- grouped
scratch with CBL-21/CBL-22 PICs, distinct reject reason literals per branch (CBL-07), qualified
OF access throughout (CBL-12), banner-documented datum/redeemer ABI and pinned helper mappings
(CBL-23, CBL-27-style per-helper pinning in the banner's expressibility basis). The header's
`purpose: spending+certifying+minting+rewarding` (rendered face first, then the unrendered
beacon faces) continues the accepted multi-purpose header convention (CU-050
`spending+minting`); the `certifying` token is new to the cabol corpus and is disclosed as a
deliberate honesty choice in LIMITATIONS — no accepted precedent contradicts it. No
non-idiomatic-but-legal constructs found.

### 4. Honesty (blocking) — PASS

- Provenance independently verified: artifact sha256 `a6b1bd08…fe1671` and source sha256
  `f3e6965e…539c9f8` both reproduced by my own `shasum -a 256` (see SHA256SUMS).
- Every expressibility claim tested against the base-pin probe table: no address
  staking-credential probe, no withdrawals-keyed probe — true; hence the fail-closed posture on
  both Spend arms is the honest consequence, and the net-acceptance-relation sentence required
  by CBL-28 is present (LIMITATIONS:22) and matches my independent audit (weaker: open-bound
  tick, value-shape corners, unpinned root tag; stronger: multi-input spends, extra swap-address
  outputs, all SpendWithMint/SpendWithStake acceptances; exact on the rest).
- No overstated fidelity, no missing limitation found; LIMITATIONS.md exists with substantial
  per-language content (A10). Lane uncertainties are recorded as uncertainties, not claims.

### 5. License/provenance (blocking) — PASS

Artifact header (lines 1-12) carries unit id, corpus row CC-0056, repo, pin, path, source
sha256, license Apache-2.0 (A8 clean — no GPL/AGPL), base commit, date 2026-09-28, lane
`w4-cu-0056-cabol` (consistent with the accepted `w3-cu-0050-cabol` convention, CBL-30(2)),
reviewer `queued` — correct for a first-round artifact per the ask. SOURCE.md carries the same
block. Note (non-blocking): SOURCE.md:5 says "Category / wave: DeFi / exchange / W2" while
SOURCE.md:14 says "Wave W4" — both are explainable (the row carries a `W2` inventory tag and was
slid to W4 per `waves/W4-selection.md:31-34`, "borderline W4"), but the two lines use "wave"
for different things; the controller may want to disambiguate. Not an artifact defect.

### 6. Parse evidence (blocking) — PASS (A5/A6)

Reproduced myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse \
  examples/corpus-idiomatic/cardano-2026-08-29/CU-056-cardano-swaps/CU-056-cardano-swaps.cabol
→ exit 1
→ CU-056-cardano-swaps.cabol:276:36: (same path) :276:36: Syntax error
  "Error: Unknown keyword '0'" pointing at the locked
  `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` line
```

This matches VERIFICATION.md's recorded gate (exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic `…cabol:276:36`) and is exactly the pre-lock
rejection the style guide documents for LOCK itself (`Unknown keyword '0'` at 10:36, A6
caveat). The rejected form is authority-sanctioned (LOCK:10), so the failure is evidence, not a
defect.

**A6 determination: confirmed.** Every locked-surface form in the artifact is
authority-sanctioned (LOCK verbatim shapes; base-pin dispatch-table CALL spellings with correct
arities; GRAMMAR-catalogue intrinsics; accepted-artifact precedents enumerated above), and the
parse failure is reproduced and logged (VERIFICATION.md plus this review).

## Findings

All findings are non-blocking observations; none drives REVISE:

1. **Banner citation off-by-one (nit).** Artifact banner cites the staking-approval pubkey
   branch as common/utils.ak "49"; the actual `list.has(extra_signatories,skey)` is line 50
   (49 is its comment). The None auto-approve (45) and script branch (53) citations are exact.
   Non-policy-bearing; characterized semantics accurate.
2. **SOURCE.md wave-token ambiguity (controller-side, not an artifact defect).** SOURCE.md:5
   ("…/ W2") vs SOURCE.md:14 ("Wave W4") — the W2 is the inventory tag, the W4 the selection
   wave (`waves/W4-selection.md:31-34`). Suggest the controller disambiguate the field name.
3. **Unused SIGNATORY declaration (observation).** LINKAGE declares
   `SIGNATORY … OCCURS DYNAMIC` (artifact:287-289) that no procedure leg reads — a consequence
   of the disclosed staking-approval gap. Mirrors LOCK's own unused TX-ID/TX-INDEX
   declarations (ABI narration); harmless and consistent with the fixture.

## Checks run (all during this review)

1. `shasum -a 256` on artifact and corpus source — both match the pins (see SHA256SUMS).
2. Full reads: `two_way_swap.ak` (304 lines), `lib/cardano_swaps/two_way_swap/utils.ak` (593),
   `lib/cardano_swaps/common/utils.ak` (87), `lib/cardano_swaps/two_way_swap/types.ak` (32),
   `lib/cardano_swaps/common/types.ak` (15), `test/family/locked_fc01/
   family_vesting_claim.cabol` (56), and the artifact (656) with SOURCE.md / LIMITATIONS.md /
   VERIFICATION.md.
3. Base-pin probe-table verification via `git show 2c2700dcc…:src/cps/transform.ml` and
   `…:src/cps/transform_v3_helpers.ml` (names, arities, tx-valid-to effective bound,
   RejectStmt→TError terminality).
4. Parse-gate reproduction with `_build/install/default/bin/cabol parse` (exit 1, 276:36,
   `Unknown keyword '0'`).
5. GRAMMAR §6 intrinsic catalogue check (`docs/CABOL - Formal Grammar Specification.md:209-210`).
6. Mechanical column/length/tab audit (awk) plus precedent comparison on CU-050/CU-013 line 6.
7. Precedent greps across `examples/corpus-idiomatic/cardano-2026-08-29/` for every construct
   family used (list above), plus the purpose-token census and lane-id convention check.
8. `waves/W4-selection.md` read for the W2/W4 slide note.

## What I did NOT check

- The Phase 8 HTML authority (`PHASE8-DESIGN-ACTIONS.html`) was not opened directly; the LD-C3 /
  LD-C4 / LD-C5 content relied on here was taken from the style guide's verbatim citations and
  verified behaviorally against LOCK and the base-pin compiler (stronger, direct evidence).
- No dune/make builds (prohibited by the ask); the parse used the existing
  `_build/install/default/bin/cabol` binary, which was present and functional (not stale).
- No on-chain/UPLC execution of the artifact (impossible at the base pin for locked forms, and
  out of review scope); no route beyond `parse` was run.
- VERIFICATION.md's 2026-09-28 controller run is not independently verifiable; I verified the
  gate reproduces today with identical exit and diagnostic.
- The unit's four sibling-language artifacts (`.pascard/.abas/.karda/.clog`) — out of scope for
  this per-artifact review.
- Campaign ledgers (`review-log.jsonl`, `coverage.jsonl`, etc.) were not read; they are
  controller-owned. The translator self-report was neither requested nor reconstructed (bias
  control, plan §9).
