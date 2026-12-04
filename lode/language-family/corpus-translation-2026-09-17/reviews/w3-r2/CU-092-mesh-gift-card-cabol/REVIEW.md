# Senior review — CU-092-mesh-gift-card × cabol (W3 round 2, FINAL per L-5)

**VERDICT: ACCEPT** (accepted-pending-route — `a6_confirmed = true` and the pre-lock
route rejects the locked forms; reproduced and logged below). Zero findings in all six
rubric classes on a fresh scoring; the single round-1 correction was applied exactly.

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction after
  the Kimi allowance was exhausted (fourth substitution, CLAUDE.md); date 2026-09-28;
  campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W3 review round 2
  (campaign plan T-21/L-5 — this is the second and final revise round).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/CU-092-mesh-gift-card.cabol`
  (243 lines, sha256 `6884dd5f8b25d8c6efe5bcd75ea8fe95f398a34514421b15594535b8d9206888`,
  verified — matches the ask's pin).
- **Source of record:** `repositories/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/giftcard/aiken-workspace-v2/validators/oneshot.ak`
  (164 lines, read in full this session, sha256
  `59abdd35d8549ef468239d11f154d0758f70af311951f048912aeaf22c7d81d9` — verified, matches pin).
- Bias control honored: no translator self-report seen or reconstructed; SOURCE.md /
  LIMITATIONS.md treated as controller-assembled claims to audit, not proof.

---

## Round-1 corrections — verification on current bytes

- **F-1 ("seven tests" → "six tests" at `.cabol:86` and `LIMITATIONS.md:12`):**
  **applied-exactly.** Three independent confirmations:
  1. `grep -n "seven\|six"` on the current bytes → `CU-092-mesh-gift-card.cabol:86:
     "…and its six tests) is test harness…"` and `LIMITATIONS.md:12: "…mocktail harness,
     six tests) is not translated…"`; the string "seven" no longer occurs in either file.
  2. `git diff b91113cfa^ b91113cfa -- examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/`
     → the `.cabol` changes by exactly that one word on line 86 (no other artifact change);
     the correction commit also added the same fix to LIMITATIONS.md and a re-gate
     annotation to VERIFICATION.md (see below — both faithful).
  3. The corrected fact is true against the source: `oneshot.ak` has exactly six `test`
     blocks (lines 74, 83, 92, 121, 136, 151 — verified by my full read).
  - Chain of custody: `git show b91113cfa^:<artifact> | shasum -a 256` →
    `f7d1d218…7e170`, matching round-1's recorded hash, so the round-1 reviewed bytes are
    exactly the pre-correction blob; the only delta to the current bytes is the verified diff.
- **F-2 (observation only, banner-hosted net-relation sentence):** no action was required;
  nothing to apply. The banner sentence (`.cabol:101-108`) is still present and still
  accurate (verified in the class-1 audit below).
- **F-3 (observation, resolved by probe):** no action required; I re-ran the probe myself
  this session (check 7 below) — same result.
- VERIFICATION.md's added annotation `(re-gated post w3-r1-revise 2026-09-28)` is
  consistent with reality: my own run on the revised bytes reproduces the recorded exit and
  diagnostic exactly (check 5 below). The one-word banner change cannot move line 143.

---

## Six-class scores (fresh, round-1 verdict not carried)

### 1. Fidelity — PASS

Every policy-bearing element of the rendered subject (the `gift_card` minting policy,
`oneshot.ak:30-50`) traces; all line citations below verified against my full source read:

| Source leg | Artifact | Verdict |
|---|---|---|
| `expect [Pair(asset_name, amount)]` over `mint |> assets.tokens(policy_id) |> dict.to_pairs()` (33-36) — exactly one token entry under this policy, common to both arms; failed expect kills the script | `INSPECT MINT-VALUE TALLYING WS-ASSET-COUNT FOR ANY ASSET OF CURRENT-POLICY-ID` with `IS LESS THAN 1` and `IS GREATER THAN 1` rejections (`.cabol:183-191`) | exact — 0-entry and ≥2-entry both reject, matching the failed `expect` |
| `when rdmr is { Mint / Burn }` (37-44); `pub type Action { Mint, Burn }` (25-28) → Mint = Constr 0, Burn = Constr 1; a malformed redeemer fails Aiken's enum decode | `EVALUATE MATCHING REDEEMER / WHEN CONSTR 0 () PERFORM VALIDATE-MINT / WHEN CONSTR 1 () PERFORM VALIDATE-BURN / WHEN OTHER REJECT` (`.cabol:195-202`) | exact — nullary Constr 0/1 dispatch; non-Action shapes reject (decode-fail ⇔ WHEN OTHER reject: both fail the script) |
| Mint arm: `expect Some(_input) = list.find(inputs, … == utxo_ref)` (39-40) — at least one consumed authorising UTxO | `INSPECT TX-INPUT TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO`, `IS LESS THAN 1` reject (`.cabol:212-216`) | exact (find/expect-Some ⇔ tally ≥ 1) |
| Mint arm: `amount == 1 && asset_name == token_name` (41) | `CALL "value-of-mint-asset" USING CURRENT-POLICY-ID WS-CARD-NAME RETURNING WS-MINT-QTY`, `IS NOT EQUAL TO 1` reject (`.cabol:223-228`) | exact given the census (single entry): (name,1)⇔both accept; wrong name or wrong qty reads ≠1 and rejects — case-checked all four combinations |
| Burn arm: `amount == -1 && asset_name == token_name` (43), **no** UTxO check | same probe, `IS NOT EQUAL TO -1` reject (`.cabol:235-240`); VALIDATE-BURN has no UTxO guard | exact, including the no-UTxO-check asymmetry |
| `else(_) { fail }` (47-49) — non-mint purposes fail | `02 MINTING-INFO USAGE DATA TAG 0` boundary; spending invocation "rejects at the boundary decode" (banner `.cabol:39-48`) | grounded: phase8-action-ledger LD-C3 read this session — "TAG 1 on SPENDING-INFO is the one purpose declaration" (minting analogue: the TAG 0 group), boundary mismatches reject atomically |
| Parameters: `token_name` (30, variable-length ByteArray), `utxo_ref` (30, OutputReference), `policy_id` (31, own policy hash) | `WS-CARD-NAME PIC X(32) VALUE SPACES` disclosed placeholder (CBL-30(3), fail-closed: probe reads 0 → every arm rejects); `SELECT … UTXO-REFERENCE "TO_BE_FILLED_BY_COMPILER"` literal placeholder; `CURRENT-POLICY-ID` compiler binding | all disclosed (banner 56-75; LIMITATIONS 10-11); the policy_id reading is the CU-201/CU-020 accepted idiom (CU-201 `MINTING-INFO` block and CU-020:52-54 verified directly this session) |
| Dual purpose: `redeem` spending validator (10-23) dropped | recorded, not silenced: banner `.cabol:29-48`, including the redeem leg's exact condition (13-17), and `LIMITATIONS.md:9` | honest, complete recording — judged on the recording per the review ask; same subject choice as the W3 sibling lanes |
| Test module (52-164) dropped | recorded with the now-correct count (six) | off-chain scaffolding; consistent with all four sibling lanes' dispositions |

No silent simplification; no policy-bearing literal, branch, or operator missing, altered,
or inverted. Minting under other policies unconstrained in both source
(`assets.tokens(policy_id)` filter) and artifact — recorded (`.cabol:92-94`,
LIMITATIONS:14). Net acceptance relation (banner 101-108) verified accurate: exact on the
rendered policy; weaker only on the dropped redeem endpoint; fail-closed stronger while
placeholders are unresolved.

### 2. Surface legality — PASS

Every form sanctioned; the parse rejection is the locked-surface rejection (A6), not a
defect. All citations verified directly this session:

- Locked tagged LINKAGE, sixteen V3 TxInfo positions in order, `FILLER USAGE DATA` skips,
  ordered children only — `test/family/locked_fc01/family_vesting_claim.cabol:10-29`
  (read in full) and CU-201's identical block (verified); LD-C3 acceptance_rule read from
  `phase8-action-ledger.json` (sixteen positions, ordered-children, FILLER-one-position).
- `03 TX-INPUT USAGE DATA OCCURS DYNAMIC. *> inputs` — CU-201:65 verbatim;
  `OCCURS DYNAMIC` is LOCK:20-22-sanctioned on named children.
- `03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA` — CU-201:71 verbatim; `MAP-OF`
  also in CU-020/051/084/104/108/137/203/213/227 (grep this session).
- Opaque `02 REDEEMER USAGE DATA.` + `EVALUATE MATCHING REDEEMER / WHEN CONSTR n () /
  WHEN OTHER` — CU-005:95+118-119 verbatim (verified directly); CBL-14/CBL-15;
  WHEN CONSTR attested in 10+ corpus artifacts (grep).
- `02 MINTING-INFO USAGE DATA TAG 0 / 03 POLICY-SYMBOL USAGE DATA.` — CU-201 verbatim;
  LD-C3 one-purpose rule; **no `SCRIPT-PURPOSE.` emitted** — correct under CBL-04's
  locked-surface exception (LOCK itself carries none); purpose in the banner
  (`.cabol:8`).
- `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` — FC04:5 verbatim.
- `ON-CHAIN-IO SECTION. / REFERENCE-INPUT-CONTROL. / SELECT MINT-AUTH-UTXO ASSIGN TO
  UTXO-REFERENCE "…"` — FC04:18-22 and CU-201:44-49; the placeholder literal probed
  clean on the route (check 7).
- Both `INSPECT … TALLYING` idioms (`FOR MINT-AUTH-UTXO`, `FOR ANY ASSET OF
  CURRENT-POLICY-ID`) — FC04:50-51 and 58-60; GAP-H8 caveat honestly recorded
  (LIMITATIONS:13; `docs/DEPLOYMENT.md:681-686` verified).
- `CALL "value-of-mint-asset" USING <policy> <name-field> RETURNING <qty>` — builtin in
  the dispatch table (`src/cps/transform.ml:3611`, doc 2715-2730, helper note
  `src/cps/transform_v3_helpers.ml:570` — all grepped this session); field-argument CALL
  shape verbatim in CU-012:277-279 and CU-201:127.
- `IS NOT EQUAL TO -1` — CU-023:439, CU-053:374 (grep this session); word relationals
  throughout (CBL-13); six distinct REJECT reason literals, ACCEPT last (CBL-07);
  verb-shaped paragraphs, `WS-` scratch, PIC conventions (`PIC X(32)` name = FC04:38;
  `PIC 9(2)` counters = FC03:25-27 shape; `PIC S9(18) USAGE COMP-5` = FC04:39) —
  CBL-20/21/22; four divisions + `END CONTRACT` (CBL-01); column-7 `*` banner, Area A/B
  columns, no tabs (CBL-02; tab grep clean).
- No cross-language leakage, no invented syntax, no pseudo-imports, no embedded UPLC
  (A7). No teaching-form/v3-pragma mixing: this is the pure locked minting shell, byte-shape
  identical to accepted CU-201.

### 3. Idiomaticity — PASS

Reads like FC04/CU-201/CU-020: same minting shell, banner-narrated policy,
guard-per-comment structure, numbered-policy-step comments (CBL-23). The census split into
`IS LESS THAN 1` / `IS GREATER THAN 1` (vs FC04:52's single `IS NOT EQUAL TO 1`) yields
two distinct reason literals — the CBL-07 preference — and both spellings are in accepted
campaign use (CU-201 uses `NOT EQUAL TO 1` for census, `LESS THAN 1` for auth; verified
directly). No non-idiomatic-but-legal construct found; no rewrite suggestions.

### 4. Honesty — PASS

Every testable claim audited this session:

- "six tests" (banner `.cabol:86`, LIMITATIONS:12) — TRUE (six `test` blocks at
  74/83/92/121/136/151).
- All source line citations in the banner verified correct against my full read: 10-23,
  12, 13-17, 25-28, 30-32, 33-36, 37-44, 39-41, 43, 47-49, 52-164, 121-134.
- `DEPLOYMENT.md` GAP-H8 citation verified (`docs/DEPLOYMENT.md:681-686`); CU-201:137-141
  attestation verified (INSPECT TX-INPUT/TALLYING/LESS THAN 1 block); CU-201:126 padding
  note verified ("a PIC X item would pad to a space byte and compare unequal");
  FC04:21-22 SELECT citation and FC04 `SCR-MINTED-NAME PIC X(32)` (FC04:38) verified.
- "placeholder-in-literal spelling unattested verbatim in prior artifacts" (banner 74,
  LIMITATIONS:11) — TRUE: grep over all corpus cabol artifacts finds the
  `UTXO-REFERENCE "TO_BE_FILLED_BY_COMPILER"` spelling only in CU-092:121 and CU-203:96;
  CU-203 is a same-wave W3 sibling (lane `w3-cu-0203-cabal`, authored in the same
  fca30f675 wave commit) whose banner cites CU-092:121 as its precedent — downstream, not
  prior art. No pre-W3 artifact attests the spelling. (Observation O-1 below records that
  round-1's phrasing "only CU-092 among 85" was imprecise about this same-wave sibling —
  the artifact's own "prior artifacts" claim remains exact.)
- Net acceptance relation (banner 101-108) verified accurate by the class-1 audit.
- VERIFICATION.md reproduced exactly (check 5): exit 1, first diagnostic
  `…CU-092-mesh-gift-card.cabol:143:36: … Syntax error / Error: Unknown keyword '0'`,
  matching the recorded `143:36` position; the re-gate annotation is consistent with my
  reproduction on the revised bytes. Not fabricated.

### 5. License/provenance — PASS

Header (`.cabol:1-12`) carries every A1 field, all matching the corpus row, SOURCE.md,
and the actual files: unit-id CU-092-mesh-gift-card, corpus-row CC-0092, repo MeshJS/mesh,
pin `bb18f6138413b74a575ab71928e32afc2dd334dc`, path, source sha256 `59abdd35…7d81d9`
(verified against the file), license Apache-2.0 (permissive — no GPL/AGPL hygiene issue),
base commit `2c2700dcc…`, date 2026-09-27, lane `w3-cu-0092-cabol` (CBL-30(2) unit-based
form; same convention as sibling CU-203's `w3-cu-0203-cabol`). Reviewer field reads
`queued (a senior review is pending; you never self-accept)` — correct for an unaccepted
artifact at review time; the controller fills it per A11/A12 after this ACCEPT.
AUTHOR/DATE-WRITTEN present (CBL-03); CONTRACT-ID derived from the unit id (CBL-20).

### 6. Parse evidence — PASS

VERIFICATION.md records the mechanical gate: command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic at `143:36`. I reproduced it on the
current (revised) bytes: same exit, same position, same `Unknown keyword '0'` at line 143
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` Controls: the locked fixture itself rejects
identically at its own TAG line (10:36), and all eight FC canonicals parse exit 0 — the
rejection is locked-form-specific, evidence not a defect (A6).

---

## A6 determination

`a6_confirmed = true`:

1. Every locked-surface form the artifact uses is authority-sanctioned — class-2 table
   above, each verified directly this session against LOCK, FC04, LD-C3, and the accepted
   precedents CU-201/CU-005/CU-012/CU-023/CU-020; the one unattested-verbatim form (the
   placeholder in the UTXO-REFERENCE literal) is the FC04:21-22 sanctioned construct with
   the CBL-30(3) placeholder convention in its literal slot, disclosed in banner and
   LIMITATIONS, and probed route-clean (check 7).
2. The parse failure is reproduced and logged (check 5; rejection point and error
   identical to the locked fixture's own rejection).

---

## Findings

None blocking. Two non-blocking observations recorded for the controller:

- **O-1 (observation, no action):** round-1's F-3 survey wording ("only CU-092 among 85
  corpus cabol artifacts") overlooked same-wave CU-203:96, which also spells the
  placeholder in the UTXO-REFERENCE literal and cites CU-092:121 as its precedent. The
  artifact's own claim — "unattested verbatim in **prior** artifacts" — remains exact
  (no pre-W3 artifact attests it; CU-203 is downstream). No artifact change warranted.
- **O-2 (observation, carried from round-1 F-2, no action):** the CBL-28 net-acceptance
  relation sentence lives in the artifact banner (`.cabol:101-108`) rather than verbatim
  in the cabol section of LIMITATIONS.md; the pascard section of the same file uses the
  same header-statement convention, the content is accurate (verified), and round-1
  already judged this a unit-wide convention.

---

## Checks run (all executed 2026-09-28 from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/CU-092-mesh-gift-card.cabol`
   → `6884dd5f8b25d8c6efe5bcd75ea8fe95f398a34514421b15594535b8d9206888` — matches the ask's pin.
2. `shasum -a 256 /Users/angerman/Projects/zw3rk/cabol-sc-example-body/…/oneshot.ak`
   → `59abdd35d8549ef468239d11f154d0758f70af311951f048912aeaf22c7d81d9` — matches; file
   read in full (164 lines).
3. `git diff b91113cfa^ b91113cfa -- examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/`
   → exactly the F-1 word fix in `.cabol` + LIMITATIONS.md, the VERIFICATION.md re-gate
   annotation, and one blank line; `git show b91113cfa^:<artifact> | shasum -a 256` →
   round-1's `f7d1d218…` (chain of custody); `git status --short` on the unit dir → clean.
4. `grep -n "seven\|six"` on `.cabol` + LIMITATIONS.md → "six tests" at both F-1 sites,
   "seven" gone.
5. `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/CU-092-mesh-gift-card.cabol`
   → **exit 1**; `…cabol:143:36: … Syntax error / Error: Unknown keyword '0'` on line 143
   `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — reproduces VERIFICATION.md exactly.
6. Controls: same command on `test/family/locked_fc01/family_vesting_claim.cabol` →
   **exit 1**, `10:36`, same error on the same line shape; `cabol parse` on all eight
   `examples/family/contracts/FC0{0..7}-*/cabol/ref.cabol` → **exit 0 ×8**.
7. Isolation probe (temp file under /tmp, no repo writes): perl-swapped FC04 copy whose
   only difference from `FC04-nft-mint-one-shot/cabol/ref.cabol` is line 22's literal →
   `UTXO-REFERENCE "TO_BE_FILLED_BY_COMPILER"` (verified by `diff`: exactly one line) →
   `cabol parse` → **exit 0**, "Successfully parsed". (A first attempt at this probe
   short-circuited on a sed typo and another matched nothing — both discarded; only the
   diff-verified probe run is credited.)
8. Attestation greps across corpus cabol artifacts: `WHEN CONSTR` (CU-005/006/007/008/011/…),
   `EVALUATE MATCHING REDEEMER` (CU-005:118 …), `IS NOT EQUAL TO -1` (CU-023:439,
   CU-053:374, CU-092:238), `MAP-OF` (10 artifacts), `UTXO-REFERENCE
   "TO_BE_FILLED_BY_COMPILER"` (only CU-092:121 + CU-203:96, the latter citing CU-092:121).
9. `grep -rn "value-of-mint-asset" src/` → `src/cps/transform.ml:3611` (dispatch),
   2715-2730 (doc), `src/cps/transform_v3_helpers.ml:570`; `grep -n "GAP-H8"
   docs/DEPLOYMENT.md` → 681-686 as cited.
10. Direct reads of the authorities and precedents: LOCK (full), FC04 (full), CU-201
    (cited windows: 1-20, 40-50, 60-90, 110-145, 124-142), CU-020:50-54+186-190,
    CU-012:275-281, CU-005:95+118-120, CU-203 header + CU-092-citation lines;
    `phase8-action-ledger.json` LD-C3 (acceptance_rule and the "one purpose declaration"
    sentence); style guide `sections/cabol.md` (full).
11. `grep -n "$(printf '\t')" <artifact>` → no matches (CBL-02); column scan of code
    region → no column-1 offenders.

## What I did NOT check

- No compile/execution of the artifact (no `cabol compile`, no UPLC run, no pluc) — the
  ask names parse only; semantic equivalence is judged statically against the source.
- No post-lock/migration route exists at this pin; I did not (and could not) test the
  locked surface against a route that speaks it.
- Forms after line 143 were not mechanically parsed by the route (it stops at the first
  locked TAG form); their sanction was judged statically plus the isolation probe for the
  one unattested-verbatim form.
- The controller's campaign-level "120/120 provenance_ok" claim (SOURCE.md:14-15) was not
  re-verified; I verified this unit's two hashes and the round-1 chain of custody only.
- The historical occurrence of the controller's 2026-09-28 re-gate run was not (and cannot
  be) confirmed; I verified that the recorded result matches my own reproduction on the
  revised bytes.
- Campaign ledgers (coverage.jsonl / review-log.jsonl) were not located under the paths I
  probed and were not consulted beyond a failed read-only path lookup; per the hard laws
  they are controller-owned and untouched. The lane id was judged against CBL-30(2) and
  the sibling convention instead.
- The sibling `.pascard` / `.abas` / `.karda` / `.clog` artifacts are separate review
  cells — not reviewed here; their LIMITATIONS sections were read only as context.
- External Aiken documentation was not consulted for the mint-handler `policy_id`
  convention; the reading is judged from the source signature, the accepted CU-201/CU-020
  precedent (verified directly), and the banner record.
- CU-040's banner was not read in full for the "CU-023/CU-040 recorded posture" citation
  (CU-023 verified verbatim at lines 139/148/151/156/173; CU-040 not re-read this round).
