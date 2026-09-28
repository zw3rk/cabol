# REVIEW — CU-104-opshin-example-lp-minting-policy × cabol (W3 round 1)

- **Verdict: ACCEPT** (accepted-pending-route per plan A6: a6_confirmed = true and the
  pre-lock route rejects the artifact on a sanctioned locked-surface form).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet §2).
  Date 2026-09-27 (review session 2026-09-28); campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W3 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.cabol`
  (sha256 `3e24f09c14358ad72755eab253e36922991f11e47115bd9fba50f69ef3a165f5` —
  verified by me, matches the ask).
- **Corpus source of record:** `repositories/OpShin/opshin/870817746fec/examples/smart_contracts/lp_minting_policy.py`
  (sha256 `5747b066be8cfa3b2fa7a42c8ec689a7da60a3130edfa48bf79c2d68559d972d` —
  verified by me, matches the pin; read in full, 31 lines).

## Six rubric classes

### 1. Fidelity (blocking) — PASS

Source policy legs vs artifact (source = `lp_minting_policy.py`, read in full):

- **Non-Minting purpose → `assert False` (src 24-27).** Rendered by the locked boundary:
  `02 MINTING-INFO USAGE DATA TAG 0.` (artifact :142) is the one purpose declaration
  (LD-C3); no `SCRIPT-PURPOSE.` emission (CBL-04 correction record; the only
  "SCRIPT-PURPOSE" occurrence in the file is the comment at :47-48 explaining its
  absence). Compiler-verified at the base pin: `src/cps/transform.ml:4815-4835`
  (`git show 2c2700dcc:src/cps/transform.ml`) validates the Minting ScriptInfo tag,
  arity 1, and currency-symbol roundtrip, then binds `CURRENT-POLICY-ID`. Accepted
  precedent: CU-201 `.cabol` (pilot, accepted) uses the identical shape.
- **`tx.mint[own_symbol]` KeyError absence-rejection (src 29).** Rendered by the
  presence gate (artifact :154-161): `PERFORM VARYING WS-MINT-POLICY, WS-POLICY-TOKENS
  IN MINT-VALUE` + `IF WS-POLICY-HITS IS LESS THAN 1 / REJECT BECAUSE "NO MINT ENTRY
  UNDER THIS POLICY ID"`. The OpShin semantics claim is verified in the pinned corpus:
  `opshin/compiler.py:1106` (`plt.TraceError("KeyError")`, the DictType subscript
  lowering) and `opshin/ledger/api_v3.py:203-206`
  (`Value = Dict[PolicyId, Dict[TokenName, int]]`).
- **Per-name × per-input `== 1` pool-NFT proof (src 5-17, 30-31).** Recorded gap, not
  silently simplified: LIMITATIONS.md (cabol §) records the minted-name enumeration
  gap, the per-input exact-1 gap (with the compiler evidence I verified below), the
  scan-order strictness fold (:13), and an A2 refusal analysis for the
  `value-spent-of-asset` sum substitute (incomparable acceptance — correct: a
  cross-input sum is neither necessary nor sufficient for a per-input `== 1`). The
  artifact fails closed (`REJECT BECAUSE "POOL-NFT PROOF NOT VERIFIABLE HERE"`,
  :171) — CBL-28(b) is the right rung: accepting after only the presence check would
  authorize unverified minting, the exact transition the source gates. Net acceptance
  relation stated with correct direction (banner :81-89: "the artifact accepts
  nothing — strictly stronger than the source").
- **Name-match subtlety.** The source passes `minted_lp_name` as the NFT token name
  (`has_nft(pool_nft_cs, minted_lp_name, tx_in_info)`); the banner states the tie
  correctly (:30-33: "The pool NFT's token name must equal the minted LP token name").
  Burns included as minted names — banner :83-84, accurate.
- **Parameter `pool_nft_cs` (src 20-21).** Disclosed placeholder
  `05 WS-POOL-NFT-CS PIC X(28) VALUE SPACES` (:104) per CBL-30(3) (DO shape =
  accepted CU-084 `.cabol:50`); the opshin deployment-currying claim is grounded in
  the pinned corpus (`opshin/builder.py:148,160,400` — `apply_parameter(s)`).
- **Empty-inner-map corner** (source accepts vacuously, artifact rejects) disclosed
  in LIMITATIONS (:15) with the CU-084 precedent attribution. Honest.

No purpose swap (purpose: minting, header :8 and MINTING-INFO TAG 0), no missing
policy branch, no inverted operator.

### 2. Surface legality (blocking) — PASS

Every form sanctioned; no invented syntax; no cross-language leakage:

- Locked tagged LINKAGE (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` :112, `02 TX-INFO
  USAGE DATA TAG 0.` :113, `03 FILLER USAGE DATA. *> …` :114-131, `02 REDEEMER
  USAGE DATA.` :136) — LOCK:10-31, CBL-09. TxInfo field positions (mint at position
  4) match LOCK/CU-084/CU-201 exactly.
- `03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA.` (:120) — accepted CU-084:67
  and CU-201:57, byte-identical.
- `02 MINTING-INFO USAGE DATA TAG 0. / 03 POLICY-SYMBOL USAGE DATA.` (:142-143) —
  accepted CU-201 (pilot) `.cabol` identical shape; CU-052/CU-095 same-wave siblings.
- `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` (:17) — FC04:5, CBL-04.
- `PERFORM VARYING k, v IN map … END-PERFORM` (:154-158) — CU-084:98-102 (r2-accepted),
  CU-201:101-107; compiler-shipped (`src/cps/transform_perform.ml:554` at base pin;
  MAP-OF requirement enforced at :557-563).
- `IF WS-MINT-POLICY IS EQUAL TO CURRENT-POLICY-ID` (:155) — CU-201:102 uses
  `IF MINT-POLICY IS NOT EQUAL TO CURRENT-POLICY-ID`, accepted precedent for the bare
  comparand; `CURRENT-POLICY-ID` binding verified in the compiler (transform.ml:4830,
  transform_expr.ml:233 at base pin).
- `ADD 1 TO …`, `IS LESS THAN`, two distinct `REJECT BECAUSE` literals — CBL-07/CBL-13,
  CU-084:100,107-109.
- WORKING-STORAGE shapes (`PIC X(28) VALUE SPACES`, `PIC X(28)`, `USAGE DATA`,
  `PIC 9(2) VALUE 0`) — CU-084:50-54 byte-shape, CBL-21/22/30(3).
- The W3 minting composition hazard (v3-pragma-plus-FC04-mint-forms) is avoided: no
  `ON-CHAIN-IO SECTION`, no `SELECT … UTXO-REFERENCE`, no `INSPECT … TALLYING` —
  the artifact takes the CU-084/CU-201 locked-LINKAGE route instead.
- Column discipline verified programmatically: `*` at col 7 on all comment lines,
  code starts at col 8/11/12+ (Area A/B), no tabs. Four lines exceed col 72
  (:6 sha comment len 87, :12 reviewer len 76, :114 and :154 len 73) — the accepted
  CU-084 precedent has the identical shapes (:6 len 87, :98 len 73); CBL-02 states
  no col-72 right-margin law, and LIMITATIONS self-flags the question honestly.

### 3. Idiomaticity (quality) — PASS (one minor observation, F-3)

Reads like the canon: numbered policy-step comments (CBL-23, FC04:49-70 style),
verb-noun paragraph `VALIDATE-LP-MINT.` (CBL-20), `CONTRACT-ID. CU-104-LP-MINTING-POLICY.`
derived from the unit id (CBL-20), banner documents the ScriptContext datum shape and
every gap (FC05 long-banner style). No CBL-rule violations found.

### 4. Honesty (blocking) — PASS

Every auditable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md (cabol
sections) was tested by me; none is fabricated; no overstated fidelity:

- Hashes: verified (see header). Provenance fields all correct (see class 5).
- Parse gate reproduced exactly (see class 6).
- OpShin semantic claims verified in the pinned corpus (KeyError lowering, Value
  type, apply_parameters — citations above).
- Compiler gap claims verified at the base pin: `value-of-input-asset` integer-literal
  requirement (`git show 2c2700dcc:src/cps/transform.ml` → error string at :2648,
  text verbatim `"value-of-input-asset N must be an integer literal"`); the CALL
  dispatch table (transform.ml:3567-3569: value-of-input-asset / value-of-mint-asset /
  value-spent-of-asset, plus read-input-datum-field-*; the only input counters are
  address/script-credentialed — no plain input-count, no map-in-Data name
  enumeration). The A2 refusal reasoning is sound and recorded.
- The LIMITATIONS reviewer-flag about a possible nested `PERFORM VARYING` over a
  MAP-OF-declared WORKING-STORAGE item is genuine: `transform.ml:4212-4218` (base
  pin) registers `ws_map_fields` from WORKING-STORAGE alongside linkage fields, and
  `transform_perform.ml` resolves the iterated name through the general identifier
  path, so the machinery plausibly supports it. I verified the lane's premise "no
  reviewed artifact uses that form" (scan of all corpus `.cabol` artifacts: zero
  nested map iterations). Adjudication: not building the spine is sound — the only
  consumer of the enumeration (the per-input probe) is itself inexpressible, so net
  acceptance ("accepts nothing") would be unchanged and the spine would be dead
  ceremony on an unattested form (A3 risk). The conservative choice, honestly
  flagged, is exactly what CBL-26/A2 want. Not a finding.

Two minor citation inaccuracies (F-1, F-2 below) — substance of both claims verified
true; neither is fabricated evidence.

### 5. License/provenance (blocking) — PASS

Header banner (:1-12) carries unit-id, corpus-row CC-0104, source-repo OpShin/opshin,
source-commit `870817746fec…` (hash-verified by me), source-path (file exists at that
path in the pinned repo), source-sha256 (verified), license MIT (matches the corpus
row), base-commit `2c2700dcc…` (verified: `git log --oneline -1 2c2700dcc` →
"review(stage0): accept finite R4 exit correction"), date 2026-09-27, lane
`w3-cu-0104-cabol` (uniform W1/W2/W3 convention — surveyed: `w1-cu-…`/`w2-cu-…`/
`w3-cu-…` across all corpus cabol artifacts; CBL-30(2) retired only the pilot's
`pilot-cc-NNNN` form). Reviewer field reads `queued (a senior review is pending; you
never self-accept)` (:12) — the `queued` token is correct for a round-1 artifact (no
reviewer id self-filled); the gloss matches the campaign's dominant convention
(59 of 82 artifacts carry a queued-gloss; 22 bare). SOURCE.md mirrors the same fields;
its cabol-section claims (purpose minting, artifact path, provenance verified) all
check out.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (cabol §) records command form, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. I reproduced the gate
with the exact command the review law names, from the repo root:

```
$ ./_build/install/default/bin/cabol parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.cabol
…CU-104-opshin-example-lp-minting-policy.cabol:112:36: … Syntax error
Error: Unknown keyword '0'
EXIT=1
```

Exit 1 matches; the diagnostic matches the recorded first line (its truncation is the
ask's own expected recorded shape). Line 112 col 36 is the `TAG 0` on
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — the same locked-form rejection class as
LOCK's documented `10:36 Unknown keyword '0'` (style-guide A6 caveat). The rejection
stems from a sanctioned locked-surface form, and it is reproduced and logged → A5/A6
satisfied.

## A6 determination

**a6_confirmed = true.** Every locked-surface form the artifact uses is
authority-sanctioned (LOCK, FC04, CBL-04/09/22/30(3), accepted CU-084/CU-201
precedents, compiler-verified bindings at the base pin), and the parse failure is
reproduced by me and logged in VERIFICATION.md. The artifact may be recorded
**accepted-pending-route**.

## Findings (all non-blocking; none triggers REVISE)

- **F-1 (minor, citation accuracy — LIMITATIONS.md:11).** Cites
  `src/cps/transform.ml:2652` for the integer-literal error; at the campaign base pin
  `2c2700dcc` the error string sits at line **2648** (grep on `git show
  2c2700dcc:src/cps/transform.ml`; current HEAD has it at 2691 — the file moved after
  the base pin). The quoted error text is verbatim and the semantic claim (literal-index
  requirement) is verified at both pins; only the line number is off by 4 at the base
  pin. No fidelity impact.
- **F-2 (minor, citation accuracy — LIMITATIONS.md:18).** "The PERFORM VARYING map
  line reaches col 74"; measured length is **73** columns (awk). The substance —
  exceeds col 72, byte-shape identical to accepted CU-084:98 (verified: both len 73) —
  is correct and honestly flagged. Off-by-one only.
- **F-3 (minor, wording — artifact :132-135).** "so any redeemer is accepted exactly
  as in the source" is CU-201-copied phrasing that reads inaccurately in a
  reject-all artifact (no transaction is accepted here). The net relation is stated
  correctly and prominently twice (banner :81-89; procedure comment :163-169 "No
  ACCEPT path exists by policy"), so no deployer could be misled about acceptance.
  Suggested rewrite if the file is ever revised: "so no redeemer constraint is
  imposed, exactly as in the source."

## Checks run (all executed in this review session)

1. `shasum -a 256` on the corpus source and the artifact — both match the pins.
2. Full read of the corpus source `lp_minting_policy.py` (31 lines) and of the
   artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
3. Full read of REVIEW-RUBRIC.md, sections/cabol.md, LOCK
   (`test/family/locked_fc01/family_vesting_claim.cabol`), FC04
   (`examples/family/contracts/FC04-nft-mint-one-shot/cabol/ref.cabol`).
4. Parse reproduction: `./_build/install/default/bin/cabol parse <artifact>` from
   `/Users/angerman/Projects/zw3rk/cabol` → exit 1, `112:36 … Unknown keyword '0'`.
5. Corpus-side verification (read-only): `opshin/compiler.py:1106` KeyError lowering;
   `opshin/ledger/api_v3.py:203-206` Value type; `opshin/builder.py:148,160,400`
   apply_parameters.
6. Base-pin compiler verification via `git show 2c2700dcc:…` (read-only git):
   transform.ml :2648 literal-index error, :3567-3569 CALL dispatch table,
   :4212-4218 WS map_fields registration, :4815-4835 Minting tag validation +
   CURRENT-POLICY-ID binding; transform_perform.ml :554-563 map-iteration MAP-OF
   requirement.
7. Precedent checks: CU-084 byte-shape comparison (incl. >col-72 lines); CU-201
   MINTING-INFO/POLICY-SYMBOL and `IF … CURRENT-POLICY-ID` comparand; W1 no-ACCEPT
   precedents (CU-001/025/026/030/033/042/164); lane-field survey across all corpus
   cabol artifacts; reviewer-field survey; nested-map-iteration scan (zero hits).
8. Column discipline: awk checks for col-7 comments, Area A/B start columns, tabs
   (none); line-length survey vs LOCK/CU-084.
9. `git rev-parse HEAD` (57449e0d3) and base-commit existence check.

## What I did NOT check

- The sibling `.pascard` / `.abas` / `.karda` / `.clog` artifacts — other lanes'
   work, out of this review's scope (per-artifact reviews).
- Controller ledger claims (120/120 provenance_ok, coverage rows, catalogue maps) —
  campaign ledgers are outside this review's remit; I verified the provenance hashes
  independently instead.
- Route behavior of the `MAP-OF` declaration and `PERFORM VARYING … IN` forms on
  today's pre-lock parser: the parse dies at :112:36 before reaching them, so their
  sanction rests on the accepted CU-084/CU-201 precedents and the base-pin compiler
  machinery, not on a route run — this is precisely the accepted-pending-route (A6)
  posture, not an untested claim presented as verified.
- The "serializers emit no empty token maps" ledger-canonicality claim — inherited
  from accepted CU-084 and honestly attributed in LIMITATIONS as a reused precedent
  claim; corpus code must not be executed, so it stays precedent-grounded.
- No dune build / make was run (forbidden by the review law); the installed
  `_build/install/default/bin/cabol` binary was present and reproduced the recorded
  diagnostic, so no staleness finding arose.
