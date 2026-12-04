# Senior review — CU-092-mesh-gift-card × cabol (W3 round 1)

**VERDICT: REVISE** — one exact correction (F-1); every rubric-blocking class otherwise
passes; `a6_confirmed = true` (artifact eligible for accepted-pending-route once F-1 lands).

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction after
  the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet §2); date 2026-09-27
  (review executed 2026-09-28); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W3 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/CU-092-mesh-gift-card.cabol`
  (243 lines, sha256 verified below).
- **Source of record:** `repositories/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/giftcard/aiken-workspace-v2/validators/oneshot.ak`
  (164 lines, read in full, sha256 verified below).
- Bias control honored: no translator self-report seen or reconstructed; SOURCE.md /
  LIMITATIONS.md treated as claims to audit, not proof.

---

## Findings

### F-1 (REVISE — exact correction; accuracy defect in the artifact's own banner, echoed in LIMITATIONS)

The artifact banner says the dropped Aiken test module carries **seven** tests:

- `CU-092-mesh-gift-card.cabol:85-87` — "The Aiken test module (52-164, the mocktail
  harness **and its seven tests**) is test harness, not on-chain policy; not translated."
- `LIMITATIONS.md:12` — "Aiken test module (oneshot.ak 52-164, mocktail harness,
  **seven tests**) is not translated".

The pinned source contains **six** `test` blocks, verified by
`grep -n "^test " oneshot.ak` → `74: success_mint`, `83: fail_mint_with_more_than_1_mint`,
`92: fail_mint_without_param_name_minted`, `121: success_redeem`,
`136: fail_redeem_without_correct_name`, `151: fail_redeem_without_correct_mint_info`.
No seventh test exists anywhere in the pinned file (the cited range 52-164 is this file);
the workspace's v1 sibling also has six, and the only other `test` hit
(`aiken-workspace-v2/readme.md:26: test foo()`) is a documentation snippet outside the
file of record. The adabasic section of the same LIMITATIONS.md correctly says
"Six mocktail tests" (`LIMITATIONS.md:39`).

**Correction (exact):** "seven tests" → "six tests" at `.cabol:86` and `LIMITATIONS.md:12`.

**Why REVISE and not REJECT:** the miscount describes the *dropped* off-chain scaffolding;
it overstates no rendered fidelity (the same six tests are dropped either way), silences no
limitation, and is not verification data — VERIFICATION.md's parse evidence reproduced
exactly (see checks). It is none of the rubric's three honesty-REJECT triggers, but it is
an incorrect factual statement inside the reviewed artifact, so the artifact does not meet
"zero findings in all six classes" and cannot be ACCEPTed as-is.

### F-2 (observation only — no action required)

CBL-28's net-acceptance-relation sentence lives in the artifact banner
("Net acceptance relation (CBL-28)", `.cabol:101-108`) rather than verbatim inside the
cabol section of LIMITATIONS.md. The pascard section of the same file uses the same
header-statement pattern ("net acceptance relation (stated in header per PAS-19)",
`LIMITATIONS.md:26`), so this is a unit-wide convention, and the relation itself is
accurate (verified in the class-1 audit below). Recorded as an observation, not a finding.

### F-3 (resolved by probe — disclosure stands, no action)

The self-flagged unattested form `UTXO-REFERENCE "TO_BE_FILLED_BY_COMPILER"`
(`.cabol:120-121`) — flagged in the banner (".cabol:73-75: unattested verbatim in prior
artifacts — flagged for review") and `LIMITATIONS.md:11` — was verified mechanically:
an isolation probe (byte-exact FC04 `ref.cabol` content with only that literal swapped,
fed via seekable stdin heredoc) parses **exit 0** on the pre-lock route, and a grep across
all 84 corpus cabol artifacts confirms CU-092 is the only one spelling the placeholder in
the SELECT literal position (the disclosure "unattested verbatim" is factually exact).
The form is the FC04:21-22 sanctioned construct with the CBL-30(3) placeholder convention
in its literal slot — not invented syntax.

---

## Six-class scores

### 1. Fidelity — PASS (with F-1 in the dropped-module description only)

Every policy-bearing element of the rendered subject (the `gift_card` minting policy,
`oneshot.ak:30-50`) traces exactly:

| Source leg | Artifact | Verdict |
|---|---|---|
| `expect [Pair(asset_name, amount)]` over `mint \|> assets.tokens(policy_id) \|> dict.to_pairs()` (33-36) — exactly one token entry under this policy, common to both arms | `INSPECT MINT-VALUE TALLYING WS-ASSET-COUNT FOR ANY ASSET OF CURRENT-POLICY-ID` with `IS LESS THAN 1` / `IS GREATER THAN 1` rejections (`.cabol:183-191`) | exact (0-entry and ≥2-entry both reject, matching the failed `expect`) |
| `when rdmr is { Mint … Burn … }` (37-44); `Action { Mint, Burn }` (25-28) → Mint = Constr 0, Burn = Constr 1; malformed redeemer fails Aiken's enum decode | `EVALUATE MATCHING REDEEMER / WHEN CONSTR 0 () PERFORM VALIDATE-MINT / WHEN CONSTR 1 () PERFORM VALIDATE-BURN / WHEN OTHER REJECT` (`.cabol:195-202`) | exact, including the reject-on-malformed semantics |
| Mint arm: `expect Some(_input) = list.find(inputs, … == utxo_ref)` (39-40) — at least one consumed authorising UTxO | `INSPECT TX-INPUT TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO`, `IS LESS THAN 1` reject (`.cabol:212-216`) | exact (find/expect-Some ⇔ tally ≥ 1) |
| Mint arm: `amount == 1 && asset_name == token_name` (41) | census + `CALL "value-of-mint-asset" USING CURRENT-POLICY-ID WS-CARD-NAME RETURNING WS-MINT-QTY`, `IS NOT EQUAL TO 1` reject (`.cabol:223-228`) | exact given the census (single entry), as the banner argues (`.cabol:89-99`) |
| Burn arm: `amount == -1 && asset_name == token_name` (43), no UTxO check | same probe, `IS NOT EQUAL TO -1` reject (`.cabol:235-240`) | exact, including the no-UTxO-check asymmetry |
| `else(_) { fail }` (47-49) — non-mint purposes fail | `MINTING-INFO TAG 0` boundary; spending invocation "rejects at the boundary decode" (`.cabol:39-48`) | grounded: phase8-action-ledger LD-C3 — "TAG 1 on SPENDING-INFO is the one purpose declaration … Any constructor, arity, field, or leaf mismatch rejects the validator atomically" |
| Parameters: `token_name` (variable-length ByteArray), `utxo_ref` (OutputReference), `policy_id` (own policy hash, line 31) | `WS-CARD-NAME PIC X(32) VALUE SPACES` disclosed placeholder (CBL-30(3), fail-closed: probe reads 0 → every arm rejects); `SELECT … UTXO-REFERENCE` literal placeholder (F-3); `CURRENT-POLICY-ID` compiler binding | all disclosed (banner 56-75, LIMITATIONS 10-11); the policy_id reading is the standard Aiken mint-handler convention, same as accepted CU-201:85-90 and CU-020:52,188 |
| Dual purpose: `redeem` spending validator (10-23) dropped | recorded, not silenced: banner `.cabol:29-48` (including the redeem leg's exact condition, 13-17) and `LIMITATIONS.md:9` | honest and complete recording; judged on the recording per the review ask — passes. Same subject choice as W3 sibling CU-020 (consistent precedent) |
| Test module (52-164) dropped | recorded (with the F-1 count error) | off-chain scaffolding; consistent with all four sibling lanes' dispositions |

No silent simplification found; no policy-bearing literal, branch, or operator missing,
altered, or inverted. Minting under other policies is unconstrained in both source
(`assets.tokens(policy_id)` filter) and artifact — banner records this (`.cabol:92-95`).

### 2. Surface legality — PASS

Every form is sanctioned; the parse rejection is the locked-surface rejection (A6), not a
defect:

- Locked tagged LINKAGE, 16 V3 TxInfo positions in order, `FILLER USAGE DATA` skips,
  `TX-INPUT … OCCURS DYNAMIC`, ordered children only — `test/family/locked_fc01/family_vesting_claim.cabol:10-29`
  and accepted CU-201:63-82 verbatim; CBL-09; LD-C3 ledger ("Plutus V3 TxInfo has sixteen
  fields. All sixteen positions appear above … Within one tagged group, a contract uses
  either ordered children or explicit FIELD-INDEX clauses, never both").
- `02 MINTING-INFO USAGE DATA TAG 0 / 03 POLICY-SYMBOL USAGE DATA.` — the one purpose
  declaration; **no `SCRIPT-PURPOSE.` emitted** (correct under CBL-04's locked-surface
  exception and LD-C3's "SCRIPT-PURPOSE cannot accompany this linkage description");
  purpose stated in the banner (`* purpose: minting+spending`, `.cabol:8`) — CU-201:89-90
  and CU-020:189 identical shape.
- `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` — FC04:5, CU-201:17.
- `ON-CHAIN-IO SECTION. / REFERENCE-INPUT-CONTROL. / SELECT MINT-AUTH-UTXO ASSIGN TO
  UTXO-REFERENCE "…"` — FC04:18-22, CU-201:44-49; the placeholder literal probed clean (F-3).
- `MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA` — CU-201:71 verbatim; MAP-OF used by
  9 accepted artifacts (CU-020/051/084/104/108/137/201/203/213).
- `INSPECT … TALLYING … FOR ANY ASSET OF CURRENT-POLICY-ID` / `FOR MINT-AUTH-UTXO` —
  FC04:37-39, CU-201:115-117 and 137-138 (GAP-H8 note in `docs/DEPLOYMENT.md:681-686`,
  resolution recorded `lode/GAPS.md:7208`; CU-201 attestation cited and verified).
- `CALL "value-of-mint-asset" USING <policy> <name field> RETURNING <qty>` — builtin in
  the compiler dispatch table (`src/cps/transform.ml:3611`, doc at 2715); field-argument
  CALL shape attested in accepted CU-012:277-279 and CU-023:436-438.
- `EVALUATE MATCHING REDEEMER / WHEN CONSTR n () / WHEN OTHER` on the opaque
  `02 REDEEMER USAGE DATA.` — CBL-14/CBL-15; CU-005:95+118 (pilot r1-ACCEPT) identical.
- `IS NOT EQUAL TO -1` — CU-023:439, CU-053:367.
- Word relationals, distinct REJECT reasons ×6, ACCEPT last, named verb-shaped paragraphs,
  `WS-` scratch, PIC conventions, four divisions + `END CONTRACT`, column-7 `*` banner —
  CBL-01/02/03/07/13/20/21/22/23 all satisfied.
- W3 minting-shell note: the known grammar failure is the v3-pragma-plus-mint-forms
  composition in the teaching-route languages; the cabol analogue (SCRIPT-PURPOSE on a
  tagged-linkage artifact) is absent here. The artifact matches the sanctioned
  CU-020/CU-137/CU-203/CU-051/CU-227 minting-shell family (verified against CU-201 and
  CU-020 directly).
- No cross-language leakage, no invented syntax, no pseudo-imports, no embedded UPLC (A7).

### 3. Idiomaticity — PASS

Reads like FC04/CU-201/CU-020: same minting shell, banner-narrated policy, guard-per-comment
structure. The census split into `IS LESS THAN 1` / `IS GREATER THAN 1` (vs FC04:43's single
`IS NOT EQUAL TO 1`) yields two distinct reason literals (CBL-07 preference) and both
spellings are in campaign use (CU-201 uses `NOT EQUAL TO 1` for census, `LESS THAN 1` for
auth). No non-idiomatic-but-legal construct found.

### 4. Honesty — PASS except F-1 (which is not a REJECT trigger)

Audited every testable claim:

- VERIFICATION.md cabol section reproduced **exactly** (exit 1, `143:36`, `Unknown keyword '0'`
  — see checks). Not fabricated.
- All source line citations in the banner verified correct: 10-23, 12, 13-17, 25-28, 30-32,
  33-36, 37-44, 39-41, 43, 47-49, 52-164, 121-134.
- `DEPLOYMENT.md GAP-H8` citation verified (`docs/DEPLOYMENT.md:681-686`); CU-201:137-141
  attestation verified; FC04:21-22 SELECT citation verified (FC04 lines 21-22 are exactly the
  SELECT/UTXO-REFERENCE block); FC04 `SCR-MINTED-NAME PIC X(32)` verified.
- "placeholder-in-literal spelling unattested verbatim in prior artifacts" verified TRUE
  (grep: only CU-092 among 85 corpus cabol artifacts).
- Net acceptance relation (banner 101-108) verified accurate: exact on the rendered
  gift_card policy; weaker only on the dropped redeem endpoint; stronger (fail-closed)
  while placeholders are unresolved.
- The single failed claim is F-1 ("seven tests" vs six). It is not an overstated-fidelity
  claim, not a missing limitation, not fake verification data — hence REVISE, not REJECT.

### 5. License/provenance — PASS

Header (`.cabol:1-12`) carries every A1 field and all match the corpus row and SOURCE.md:
unit-id CU-092-mesh-gift-card, corpus-row CC-0092, repo MeshJS/mesh, pin
`bb18f6138413b74a575ab71928e32afc2dd334dc`, path, source sha256
`59abdd35…7d81d9` (verified against the actual file), license Apache-2.0 (permissive —
no GPL/AGPL hygiene issue), base commit `2c2700dcc…`, date 2026-09-27, lane
`w3-cu-0092-cabol` (CBL-30(2) unit-based form). Reviewer field reads
`queued (a senior review is pending; you never self-accept)` — this is round 1, so
`queued` is correct (the parenthetical matches W3 sibling CU-020's form; no reviewer id
self-filled). AUTHOR/DATE-WRITTEN present (CBL-03).

### 6. Parse evidence — PASS

VERIFICATION.md records the mechanical gate: command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic
`…CU-092-mesh-gift-card.cabol:143:36: examples/…CU-092-mesh-`. I reproduced it byte-for-byte
(same binary path, same exit, same position, same error). The rejection is the locked-surface
rejection: the locked fixture itself rejects identically at its own
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line (10:36), and all eight FC canonicals parse
exit 0 on the same binary — evidence, not a defect (A6).

---

## A6 determination

`a6_confirmed = true`:

1. Every locked-surface form the artifact uses is authority-sanctioned (class-2 table
   above; the one unattested-verbatim form was probed clean and is disclosed).
2. The parse failure is reproduced and logged (my run matches VERIFICATION.md exactly;
   rejection point and error identical to the locked fixture's own rejection).

---

## Checks run (all executed 2026-09-28 from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/CU-092-mesh-gift-card.cabol`
   → `f7d1d2187435ba893b052ec71b91a1eab402b38342bb222352a71b42a7e7e170` — matches the ask's pin.
2. `shasum -a 256 /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/giftcard/aiken-workspace-v2/validators/oneshot.ak`
   → `59abdd35d8549ef468239d11f154d0758f70af311951f048912aeaf22c7d81d9` — matches; file read
   in full (164 lines).
3. `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/CU-092-mesh-gift-card.cabol`
   → **exit 1**; diagnostic `…cabol:143:36: … Syntax error / Error: Unknown keyword '0'`
   pointing at line 143 `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — reproduces VERIFICATION.md
   exactly.
4. Control: same command on `test/family/locked_fc01/family_vesting_claim.cabol` →
   **exit 1**, `10:36`, same `Unknown keyword '0'` on the same line shape — the artifact's
   rejection is the locked-surface rejection.
5. Control: `cabol parse` on all eight `examples/family/contracts/FC0{0..7}-*/cabol/ref.cabol`
   → **exit 0 ×8** — the route is healthy; rejection is locked-form-specific.
6. Isolation probe (no file writes; seekable stdin heredoc): byte-exact FC04 content with
   only `UTXO-REFERENCE "a1b2…#0"` swapped to `UTXO-REFERENCE "TO_BE_FILLED_BY_COMPILER"`
   → `Successfully parsed: /dev/stdin`, **exit 0**. Probe-methodology controls: FC04 via
   `/dev/stdin` redirect → exit 0; FC04 content via heredoc → exit 0; a pipe (sed |) fails
   with `File error: Illegal seek` (parser requires seekable input — heredoc used).
7. Sanction greps across the 85 corpus cabol artifacts: `WHEN CONSTR n ()` (CU-005/006/007/
   008/011/014/017/018 …), `EVALUATE MATCHING REDEEMER` (CU-005:118 … CU-017:118),
   `CALL "value-of-mint-asset"` (CU-012:277, CU-023:436, CU-050:418,439, CU-201:127),
   `IS NOT EQUAL TO -1` (CU-023:439, CU-053:367), `MAP-OF` (9 artifacts),
   `TO_BE_FILLED_BY_COMPILER` in literal positions (CU-029:52 VALUE clause; CU-092:121 is
   the only UTXO-REFERENCE-literal case).
8. `grep -rn "value-of-mint-asset" src/` → dispatch entry `src/cps/transform.ml:3611`,
   implementation/doc at 2715-2730, helper note `src/cps/transform_v3_helpers.ml:570`.
9. Phase 8 authority: `phase8-action-ledger.json` action 4 (LD-C3) read in full — one
   purpose declaration, "SCRIPT-PURPOSE cannot accompany this linkage description",
   boundary atomicity, sixteen TxInfo positions, ordered-children rule confirmed;
   `PHASE8-DESIGN-ACTIONS.html` carries LD-C3 "One inline, tagged LINKAGE record with
   ordered positional fields. Locked replacement".
10. `grep -n "GAP-H8" docs/DEPLOYMENT.md` → lines 681-686 (TxInInfo/TxOutRef tally note),
    as cited; `lode/GAPS.md:7208` records the resolution.
11. `grep -n "^test " oneshot.ak` → six blocks (74, 83, 92, 121, 136, 151); workspace-wide
    `^test ` survey (v1 file: six; readme.md: one doc snippet) — basis of F-1.

## What I did NOT check

- No compile/execution of the artifact (no `cabol compile`, no UPLC run, no pluc) — the ask
  names parse only; semantic equivalence is judged statically against the source.
- No post-lock/migration route exists at this pin; I did not (and could not) test the
  locked surface against a route that speaks it.
- Forms after line 143 were not mechanically parsed by the route (it stops at the first
  locked TAG form); their sanction was judged statically plus the F-3 isolation probe for
  the one unattested-verbatim form.
- The controller's campaign-level "120/120 provenance_ok" claim (SOURCE.md:14-15) was not
  re-verified; I verified this unit's two hashes only.
- CU-040's banner was not read in full for the "CU-023/CU-040 recorded posture" citation
  (CU-023 was verified verbatim; CU-040's placeholder idiom confirmed via grep hit at
  CU-040:103).
- The sibling `.pascard` / `.abas` / `.karda` / `.clog` artifacts are separate review
  cells — not reviewed here; their LIMITATIONS sections were read only as context.
- External Aiken documentation was not consulted for the mint-handler `policy_id`
  convention; the reading is judged from the source signature, the sibling-lane notes,
  and the accepted CU-201/CU-020 precedent.
- SOURCE.md's `dune exec … (snapshot copy)` provenance of the controller's parse run was
  not independently confirmed beyond reproducing the identical result with the same
  `_build/install/default/bin/cabol` binary.
