# Senior review — CU-113-opshin-example-wrapped-token x pascard (W3 round 1)

**Verdict: ACCEPT** (a6_confirmed: true; route accepts — plain accept, not accepted-pending-route)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction after the
  Kimi allowance was exhausted (fallback law: CLAUDE.md, DEF-E packet section 2).
- Date: 2026-09-27 campaign date; review performed 2026-09-28.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W3 review round 1
  (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-113-opshin-example-wrapped-token/CU-113-opshin-example-wrapped-token.pascard`
  (sha256 `cbef779e33865fd17201854bb7547a8038abcb7a4f389f1eeeb0328ceb44cba8`, verified).
- Source of record: `OpShin/opshin@870817746fecf13ac7d0bdea99ff3f35702c38ae`,
  `examples/smart_contracts/wrapped_token.py` (sha256
  `e65a88646585a79c26909d1b4f6e1aa96105a7713c94d0dcd2026e4efb17c268`, verified; read in
  full, 99 lines).

## Six scored classes

### 1. Fidelity (blocking) — PASS

The source is a parameterized dual-purpose validator whose entire policy is the wrapping
equation `(all_locked - all_unlocked) * wrapping_factor == all_minted` (source :96-98)
over per-input/per-output token scans (:11-21, :46-57), Value/mint dictionary lookups
(:18, :52, :92), byte concat `b"w" + token_name` (:92), the inline empty-datum assert
(:54-56), credential/address derivation (:33-43), and a Minting/Spending purpose
dispatch (:73-84).

- Purpose not swapped: rendered `purpose spending` (artifact :82), selected per the
  source's own documented build command `opshin build spending … --force-three-params`
  (source :66). The dual-purpose design is handled exactly as the review law allows: the
  expressible leg translated, the other leg recorded as the dropped alternative
  (artifact header :59-65 "the constrained minting leg is the dropped alternative and
  this artifact is the spending compilation the source documents"; LIMITATIONS.md
  pascard section :22 citing PAS-01/PAS-17/PAS-20). Per-unit cross-language
  reconciliation is disclosed as controller-owned (LIMITATIONS :31).
- Every policy-bearing element maps to a record I verified against the source line by
  line: purpose dispatch :73-84 → header :15-22; own_spent_utxo :24-30 → header :19-21;
  scans :11-21/:46-57 → LIMITATIONS :23; mint lookup + concat :92 → LIMITATIONS :23
  (PAS-15(11)/(12)); invariant :96-98 → LIMITATIONS :23; datum assert :54-56 →
  LIMITATIONS :24 (PAS-15(8)); credential/address :33-43 → LIMITATIONS :25
  (PAS-15(10)); prints :93-95 and assert strings → LIMITATIONS :28 (PAS-07,
  PAS-15(14)); the three compile-time parameters :60-67 → header :44-48 and
  LIMITATIONS :26 (unconsumed, nothing fabricated per PAS-21(3) — consistent with the
  bare-accept posture where any placeholder const would be dead decoration; matches the
  same-wave sibling CU-104 which also carries no consts).
- No silent simplification: the header is emphatic about the fail-open direction and
  enumerates exactly which source-rejected transactions pass (artifact :52-58:
  wrong-amount wraps/burns, missing inline datum, pubkey-credential addresses).
- Non-policy dead code: the `Empty` datum class (source :5-8) is declared and never
  referenced (grep: `Empty` occurs only at :6); the pascard section does not record it
  (the cardalog section does, LIMITATIONS :79). It carries no literal, branch, operator
  or state transition, so no fidelity law triggers — recorded here as observation F-3.

### 2. Surface legality (blocking) — PASS

The artifact body is exactly the sanctioned shell-4 / FC07 minimal shape:

```
program OpshinExampleWrappedToken;
plutus v3
purpose spending
params Context
begin
  accept
end.
```

- `plutus v3` + `purpose spending` — canonical route register
  `examples/family/contracts/FC07-gift-simple/pascard/port.pascard:1-3`; era clause also
  in the locked fixture `test/family/locked_fc01/family_vesting_claim.pascard:3`.
- `params Context` + `begin … accept end.` — `FC00-always-accept/pascard/port.pascard:2-5`.
- Whole-file shell — PAS-17 shell 4 ("Bare era+purpose minimal", DO citations CU-084
  `.pascard:48-54`; CU-201 `.pascard:31-35`), byte-identical to the accepted pilot
  artifact CU-084:48-54 (`program TransactionLevelMinting; plutus v3 / purpose spending /
  params Context / begin / accept / end.`, verified by direct comparison).
- Phase 8 authority pascard boundary lists `plutus v3`, `params`, `require`, `accept`,
  final `end.` as the one-Pascal-entry surface
  (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html:1212`).
- No invented syntax, no cross-language leakage, no dossier-only forms (PAS-15 census
  respected — nothing from items 1-14 appears). The W3-known grammar failure
  (v3-pragma + FC04 mint forms) is not present: the body is a bare accept with no
  `MintsExactlyOne`/`AuthoritySpent`, and LIMITATIONS :27 records the deliberate
  refusal to reuse those guards (they would fabricate quantity/reference conditions
  the source never states — source :96-98 is an equation, not a one-shot mint).
- Route behavior is not the legality test, and here the route accepts (exit 0,
  reproduced below) — consistent with the parse-gate note that route-register-shaped
  artifacts are expected to parse; the artifact uses no form unique to the pre-lock
  rejected register (no `uses`, no typed params, no `var`/`as` casts).

### 3. Idiomaticity (quality) — PASS

- Reads exactly like the canonical corpus shell-4 artifacts (CU-084 accepted pilot;
  CU-104 same-wave sibling; CU-201). No non-idiomatic-but-legal construct found.
- PAS-02 header: `(** … *)` block, opens artifact :1, closes :78; names contract,
  strategy, datum situation. PAS-03/A9: `purpose: spending` stated in the header (:74).
- PAS-14: PascalCase program name derived from the unit slug
  (`CU-113-opshin-example-wrapped-token` → `OpshinExampleWrappedToken`), matching the
  CU-104 pattern (`OpshinExampleLpMintingPolicy`).
- No deviation from an accepted precedent without justification; the one deliberate
  divergence candidate — not reusing FC04 mint guards — is justified and recorded
  (LIMITATIONS :27).
- PAS-19 posture: whole policy inexpressible → review sets the posture. Fail-closed
  rung (b) is unreachable here: the evidence the source demands (token censuses, mint
  read, arithmetic, datum shape `b""`) is precisely what PAS-15(6)/(8)/(10)/(11)/(12)
  forbids, and no sanctioned unsatisfiable guard exists on this surface. Bare accept +
  documented fail-open with the mandatory net-relation sentence ("weaker", LIMITATIONS
  :23 and header :52) matches the accepted CU-084 precedent. I confirm the posture.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was audited; none
overstates. Verified true in this session: both sha256s (below); the pascard parse gate
(exit 0, `name: OpshinExampleWrappedToken` — reproduced exactly); every source line
citation listed in class 1 (all correct); the PAS rule citations (checked against
`sections/pascard.md`); the precedent line citations CU-084:48-54, CU-104:57-63,
CU-201:31-39 (all correct, verified by sed); the net acceptance relation "weaker"
(true: a bare accept admits every spending transaction, a superset of the source's
equation-satisfying set); the lane's disclosure that it did not run the parse gate
(controller-run gate recorded in VERIFICATION.md and independently reproduced by me).
No fabricated verification data, no missing limitation for any policy element.
Observations F-1/F-2 below are clerical/citational, not honesty breaks: nothing false
is stated anywhere.

### 5. License/provenance (blocking) — PASS

Artifact header :67-78 carries unit id, corpus row CC-0113, repo, pin, path, source
sha256, license MIT, purpose, base commit, date, lane `w3-cu-0113-pascard` (PAS-21(2)
unit-based lane id, matching the W3 sibling convention CU-104 `w3-cu-0104-pascard`);
SOURCE.md carries the unit-level fields (row id, repo, pin, path, sha256, license, base
commit, date). `reviewer: queued` is correct — this is the artifact's first review
round (ask law: queued-plus-reviewer-id only after an earlier round). MIT row license,
no GPL/AGPL concern. Artifact sha256 matches the ask's expected value.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (pascard section) records command, exit 0, mechanical state
parsed-clean, first diagnostic `name: OpshinExampleWrappedToken`. I reproduced the gate
myself from the repo root:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-113-opshin-example-wrapped-token/CU-113-opshin-example-wrapped-token.pascard
name: OpshinExampleWrappedToken
params: [Context]
body: [accept]
EXIT=0
```

Matches VERIFICATION.md exactly (exit, state, first diagnostic line).

## A6 determination

a6_confirmed = **true**: every form the artifact uses is authority-sanctioned (FC07:1-3
+ FC00:2-5 route register; PAS-17 shell 4 with the CU-084 accepted instantiation; Phase
8 authority pascard boundary), and there is no parse failure to reproduce (the route
accepts; the successful parse was reproduced and logged above). The artifact is
recordable as a plain accept.

## Findings (all non-blocking; none falls in a scored class)

- **F-1 (clerical, controller-owned companion):** SOURCE.md:26-27 reads
  `Purpose (header): spending (source is a dual` — the parenthetical is truncated
  mid-sentence (controller-assembled file). The recorded value `spending` is correct
  and the complete dual-purpose statement exists in the artifact header :59-65, so no
  class-5 hook (missing/wrong header data) and no class-4 hook (nothing overstated)
  fires. The controller may complete the sentence at its convenience; no artifact
  change, no revise round.
- **F-2 (citation precision):** artifact header :50-51 and LIMITATIONS :29 cite CU-104
  alongside CU-084/CU-201 as posture/shell precedent. CU-104 is a same-wave sibling
  whose header still reads `reviewer: queued (a senior review is pending)`
  (CU-104 `.pascard:55`) at review time — its senior review is in flight in this same
  round. The statements are true (CU-104:57-63 does take the bare-accept shell-4; I
  verified), and the load-bearing precedent CU-084 is pilot-accepted, so nothing is
  misrepresented; note only that "precedent" from a not-yet-reviewed sibling is weak
  weighting. No action required.
- **F-3 (completeness observation):** the source's unused `Empty` PlutusData class
  (:5-8; grep shows `Empty` only at :6) is recorded by the cardalog lane
  (LIMITATIONS :79) but not in the pascard section. Dead code with no policy content —
  outside the fidelity law's "policy-bearing" scope. No action required.

## Checks run (all executed in this session)

1. `shasum -a 256` on the artifact → `cbef779e33865fd17201854bb7547a8038abcb7a4f389f1eeeb0328ceb44cba8` (matches ask).
2. `shasum -a 256` on the corpus source → `e65a88646585a79c26909d1b4f6e1aa96105a7713c94d0dcd2026e4efb17c268` (matches ask).
3. Read the corpus source `wrapped_token.py` in full (99 lines).
4. Read the artifact in full (87 lines) — shell, header, all fields.
5. Read SOURCE.md, VERIFICATION.md, LIMITATIONS.md in full.
6. Read the style authority `lode/language-family/corpus-translation-2026-09-17/sections/pascard.md` in full (PAS-01..PAS-21).
7. Read the locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` (20 lines).
8. Read canonical examples FC00, FC04, FC07 pascard ports.
9. Grepped the Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` for the pascard surface/boundary (hits :146-148, :302, :641-651, :1212, :1247).
10. Ran the parse gate exactly as the ask names it: `_build/install/default/bin/pascard parse <artifact>` from `/Users/angerman/Projects/zw3rk/cabol` → exit 0, output above.
11. Compared the artifact shell byte-for-byte against precedents and verified the cited line ranges (CU-084:48-54, CU-104:57-63, CU-201:31-39) via sed/grep.
12. `grep -n "Empty"` on the corpus source (dead-code determination).
13. Read `REVIEW-RUBRIC.md` in full.

## What I did NOT check

- The other four languages' artifacts and routes in this unit (out of scope; this
  review is the pascard cell). The per-unit cross-language purpose reconciliation
  (pascard spending-only vs cabol/cardalog minting+spending headers in SOURCE.md) is
  controller-owned per LIMITATIONS :31 and each language records its own leg honestly —
  I did not adjudicate the unit-level reconciliation.
- The controller's "120/120 provenance_ok" process claim (not testable from here; I
  verified this cell's provenance directly instead).
- Whether CU-104's senior review completed elsewhere in parallel — I read its header
  as it stands (`reviewer: queued`).
- The karda lane's claim about `opshin/__main__.py:217-236` flag semantics (opshin CLI
  behavior; no bearing on the pascard verdict — the pascard header quotes the source
  comment verbatim as :60-66, which I verified).
- No corpus code was executed (prohibited); no dune/make builds were run (prohibited —
  the prebuilt `_build/install/default/bin/pascard` binary existed and ran cleanly, so
  no stale-executable finding arises).
