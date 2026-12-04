# REVIEW — CU-064-cardano-ambassador-tool-validators × cabol (W5 round 1)

**Verdict: ACCEPT** (accepted-pending-route: a6_confirmed = true and the pre-lock route rejects)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution direction
  (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-29. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W5 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-064-cardano-ambassador-tool-validators/CU-064-cardano-ambassador-tool-validators.cabol`
  (234 lines; sha256 verified below).
- Corpus source of record: `on-chain/validators/proposal/spend.ak` at pin
  `77297436704b93ba53887a0284203a4b264e64ad`, read in full (29 lines).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes).
  Style authorities: `sections/cabol.md` (CBL-01..CBL-30), LOCK
  `test/family/locked_fc01/family_vesting_claim.cabol`, FC00–FC07 under
  `examples/family/contracts/`, Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`.
- Bias control: the translator self-report was neither requested nor reconstructed; SOURCE.md /
  LIMITATIONS.md claims were audited against reality and credited as proof of nothing.

## Six scored classes

| Class | Result |
|---|---|
| 1 Fidelity | PASS — every policy-bearing element traced or recorded; fail-closed posture is rung (b) with exact net-acceptance relation |
| 2 Surface legality | PASS — every form sanctioned by LOCK / Phase 8 LD-C3,LD-C4 / style guide / accepted precedents |
| 3 Idiomaticity | PASS with two non-blocking documentation-precision notes (findings 1–2 below) |
| 4 Honesty | PASS — every testable SOURCE.md/LIMITATIONS.md/banner claim verified true |
| 5 License/provenance | PASS — all header fields present, correct, independently re-verified |
| 6 Parse evidence | PASS — VERIFICATION.md records the gate; reproduced exactly by this reviewer |

## Fidelity analysis (class 1)

Source policy (spend.ak, all 29 lines read):

1. `validator proposal(oracle_nft: PolicyId)` (spend.ak:7) — parameter. Artifact: disclosed
   placeholder `WS-ORACLE-NFT PIC X(28) VALUE SPACES` (artifact:146-147), banner explains why
   datum relocation is refused (trust anchor into attacker-reachable data) — the CBL-30(3)
   spelling, CU-084 precedent verified at CU-084 `.cabol:50`.
2. Oracle read from reference inputs, NFT-membership keyed, inline datum required,
   `proposal_token` projected (spend.ak:16-18 → utils.ak:17-23 find, 25-30 inline-only,
   types.ak:19-39/33 field 13 of 19). Artifact: `CALL "read-reference-input-datum-field-bytes"
   USING WS-ORACLE-REF-HASH 13 RETURNING WS-PROPOSAL-TOKEN` (artifact:211-213). The probe keys
   on the input's script credential instead of NFT membership — recorded as a fail-open corner
   in the banner (artifact:71-87) with correct direction, and the corner cannot produce an
   acceptance because the artifact ends in unconditional REJECT.
3. Own input by out-ref (spend.ak:19). No oref-keyed probe exists (verified: `value-of-input-asset`
   takes a literal index N + policy + name at base transform.ml:2640-2675). Stand-in:
   `count-tx-inputs-at-script(WS-OWN-HASH) == 1` census (artifact:219-223) — the CU-007/CU-132
   convention (verified CU-007 `.cabol:205-206`, CU-132 `.cabol:501-505`); the stronger corner
   (second input at same credential) is recorded (artifact:98-104).
4. Token presence + exact-only burn (spend.ak:21-23). Inexpressible: verified at base that every
   value/mint probe is (policy, name)-keyed (`value-of-mint-asset (policy, name)` transform.ml:2676-2690
   at base; `sum-input-value-at-script (hash, policy, name)` at 3374-3410 at base) and no
   enumeration probe exists; the asset name is recorded nowhere reachable (oracle carries only the
   PolicyId — types.ak:33 verified; ProposalDatum carries fund_requested/receiver/member/metadata —
   types.ak:102-107 verified). Artifact fails closed: `REJECT BECAUSE "PROPOSAL TOKEN BURN CANNOT
   BE VERIFIED".` (artifact:232) — CBL-28 rung (b), the recorded CU-117 shape (CU-117 `.cabol:67-68,133-142`).
5. `_datum` / redeemer bound but never read (spend.ak:9-10): opaque `SPENDING-DATUM USAGE DATA.`
   (artifact:198) and unconstrained `REDEEMER USAGE DATA.` (artifact:189) — the CU-084/CU-086
   spelling, verified at CU-084 `.cabol:88`.
6. `else(_) { fail }` (spend.ak:26-28): single `SPENDING-INFO USAGE DATA TAG 1` declaration —
   non-spend purposes reject at the boundary decode; no SCRIPT-PURPOSE (correct per CBL-04 locked
   rule; purpose stated in banner line 8 `* purpose: spending`).

Net acceptance relation (CBL-28): stated verbatim in the banner (artifact:123-131) — total
rejection, strictly stronger than the source, never accepts what the source rejects. Verified
against the artifact body: no ACCEPT anywhere; steps 1–2 fail closed (probe errors / census
REJECT), step 3 rejects unconditionally.

Purpose: spending, preserved (header line 8 + TAG 1). No dual-purpose issue.

## Surface legality analysis (class 2, A3/A7)

Every construct mapped to an authority:

- Four divisions in order, `END CONTRACT CU-064-PROPOSAL-SPEND.` — CBL-01 (artifact:13,134,138,200,234).
- Fixed columns: `*` at col 7 on all full-line comments; Area A/Area B discipline — CBL-02
  (checked mechanically: col-7 sample at lines 17,202-224; no tabs — `LC_ALL=C grep -n $'\t'` → none).
- Locked tagged LINKAGE — LD-C3 "one inline, tagged LINKAGE record with ordered positional fields"
  (verified in PHASE8-DESIGN-ACTIONS.html): `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` /
  `02 TX-INFO USAGE DATA TAG 0.` / 16 positional FILLER children (count checked = 16, matching
  LOCK:12-29 and the V3 TxInfo field count) / `02 REDEEMER USAGE DATA.` /
  `02 SPENDING-INFO USAGE DATA TAG 1.` + `SPENDING-REF TAG 0` + `TX-ID PIC X(32) USAGE
  BYTE-STRING` + `TX-INDEX USAGE INTEGER` — all byte-identical shapes to LOCK:10-37.
- CALL spellings — LD-C4 "one documented builtin spelling … CALL strings are exact values":
  `read-reference-input-datum-field-bytes` and `count-tx-inputs-at-script` are exact entries of
  the shipped dispatch registry at the base pin (verified via `git show
  2c2700dc…:src/cps/transform.ml`, dispatch table entries at lines 3573/3587 at base), with the
  literal-integer field-index operand the registry requires. Campaign precedent: census CALL in
  ~26 prior-wave artifacts; reference-input-datum-field CALL in accepted CU-132 (`.cabol:501-505`).
- `IF … IS NOT EQUAL TO 1` — CBL-13 (FC04:52 form); `REJECT BECAUSE` with distinct reason
  literals — CBL-07; reject-all with no ACCEPT is CBL-28's sanctioned posture and matches 8
  prior-wave cabol artifacts (CU-001/025/026/030/033/042/063-sibling/164 — surveyed with
  `grep -L ACCEPT`).
- `PIC X(28)` hashes/policy-ids, `PIC S9(18) USAGE COMP-5 VALUE 0` counter, `PIC X(28) VALUE
  SPACES` placeholders — CBL-22/CBL-30(3), CU-084:50 and CU-132:193 precedent.
- No invented syntax, no imports, no COPY, no embedded UPLC, no host-language identifiers in
  code (A7); no SCRIPT-PURPOSE on the tagged linkage (CBL-04).
- FC04 mint-form composition warning from the ask is N/A: no FC04 minting forms are used; this
  is a spending artifact whose only ENVIRONMENT target is the standard
  `COMPILER-TARGET. CARDANO-UPLC-V3.` (CBL-05).

## Idiomaticity (class 3) — non-blocking notes

The artifact reads like the canonical set (numbered banner policy steps, verb-noun paragraph
`VALIDATE-PROPOSAL-BURN`, WS- grouped scratch, `*>` tails, comment banner citing every rule).
Two documentation-precision notes, neither a code idiom violation:

1. **Citation-anchor drift (minor).** The banner's registry citations "transform.ml 3323-3343",
   "transform.ml 2799-2815", "transform.ml 2645-2731, 2758-2775", "transform_v3_helpers.ml
   2576-2709" (artifact:57-66) carry the phrase "at the base pin" but the line numbers are the
   working-tree (HEAD) anchors of this integration branch (verified: HEAD transform.ml:3323 is
   the read-reference-input-datum-field-bytes doc comment, HEAD 2799 the count-tx-inputs-at-script
   one; at base the same definitions sit at 3280-3301 and 2763-2776). The substantive claims are
   true at base — both dispatch entries and both definitions exist there with the semantics the
   banner describes (I read them via `git show 2c2700dc…:src/cps/transform.ml`). No policy
   overstatement results; all corpus-side citations (spend.ak, utils.ak, types.ak, spec, tests)
   are exact. Recorded so a future auditor at the base pin is not misled by ~40-line offsets.
2. **LIMITATIONS.md paraphrase (minor).** The cabol section of the unit LIMITATIONS.md states the
   net posture in substance ("Artifact accepts nothing by design (fail-closed reject-all on the
   inexpressible burn legs)") but not in CBL-28's explicit weaker/stronger wording; the verbatim
   sentence lives in the artifact banner (artifact:123-131), which the section points to. Since
   "accepts nothing" unambiguously entails strictly-stronger, this satisfies CBL-28 in substance.

## Honesty audit (class 4) — every testable claim

- Artifact sha256 `ea1074aa…7028` — reproduced (`shasum -a 256`, matches the ask's pin).
- Corpus source sha256 `ca4d7a99…2668` — reproduced myself on the pinned file.
- `get_oracle_nft_datum (utils.ak 13-33)` incl. find predicate 17-23, inline-only 25-30 — exact.
- `OracleDatum` 19 fields, `proposal_token` 0-based field 13 at types.ak:33 — exact (counted).
- `ProposalDatum` fund_requested/receiver/member/metadata at types.ak:102-107 — exact.
- spec `5_proposal/spend.md:16-18` "Proposal token in own input is burnt" — exact.
- tests `validators/tests/proposal/spend.ak:19-123` pin the shapes — exact (all four tests read;
  burn is `mint(…, -1, mock_proposal_token, "")` at :45, own input carries exactly 1 token at :26).
- cocktail not vendored — verified: `find` over the pinned snapshot returns nothing; aiken.lock
  pins only stdlib v2.2.0 + vodka 0.1.13. The lane's "semantics from usage sites" disclosure is honest.
- Probe semantics claims (credential-keyed selection, inline assertion, field read, fail-closed
  errors) — verified against `transform_v3_helpers.ml` at base (bounded scan at 2565-2680:
  ScriptCredential tag==1 check, `PEqualsData` hash compare, datum tag==2 else "matched reference
  input lacks inline datum", "no reference input found at expected script-hash", `access_field_at
  inline_flds field_idx`, `PUnBData` unwrap).
- "No value/mint key enumeration" — verified against the base dispatch table (full registry read).
- "Artifact accepts nothing by design" — verified (no ACCEPT; unconditional REJECT at :232).
- Lane-id uncertainty (`w5-cu-064-cabol` vs CBL-30(2) wording) — resolved by survey: 90 prior
  artifacts use `w<n>-cu-<nnn>-cabol`; only 2 outliers (W5 siblings CU-063/CU-214) use `wave-`.
  Consistent with campaign practice; no deviation.
- Header line widths: line 6 (sha256) 87 cols and line 12 (reviewer) 76 cols are comment-only
  over-width — universal precedent (CU-005/041/117/132 all 87-col sha lines; CU-132 carries the
  identical reviewer line). No finding.
- VERIFICATION.md provenance: exit 1 and diagnostic reproduced exactly by this reviewer (below).

No overstated fidelity, no missing limitation, no fabricated verification data found.

## License / provenance (class 5, A1/A8)

Header (artifact:1-12) carries: unit-id ✓, corpus-row CC-0064 ✓, repo ✓, pin ✓, path ✓,
source-sha256 ✓ (re-verified), license MIT ✓ (matches corpus row), base-commit `2c2700dc…` ✓
(matches campaign pin), date 2026-09-29 ✓, lane `w5-cu-064-cabol` ✓ (campaign-consistent),
reviewer `queued` ✓ — correct for a round-1 artifact (the ask: queued-plus-reviewer-id only
after an earlier round). MIT is license-hygiene clean (A8). SOURCE.md row facts all match.

## Parse evidence (class 6, A5/A6)

VERIFICATION.md (cabol section) records command / exit 1 / `parse-rejected-route-prelock` /
first diagnostic. Reproduced by this reviewer from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-064-cardano-ambassador-tool-validators/CU-064-cardano-ambassador-tool-validators.cabol
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-064-cardano-ambassador-tool-validators/CU-064-cardano-ambassador-tool-validators.cabol:166:36
… 166 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
exit=1
```

The failure point (line 166, the `TAG 0` locked form, `Unknown keyword '0'`) is the identical
rejection mode the style guide records for LOCK itself (`10:36`, same keyword). The VERIFICATION.md
diagnostic is a prefix of this true first line (ends at `.cabol:`; true line continues `:166:36`) —
consistent, not fabricated.

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form used is authority-sanctioned
(LOCK byte-identical shapes; LD-C3/LD-C4; CBL rules; accepted precedents — see class 2).
(b) The parse failure is reproduced and logged (VERIFICATION.md + this review). The rejection stems
from the locked `USAGE DATA TAG 0` form, exactly the pre-lock-route evidence A6 expects.

## Checks run (this session, this artifact)

1. `shasum -a 256` on the artifact → `ea1074aacb198a65cdebf507262cd5beee47a6177786a0e0b6963d6e814a7028` (matches pin).
2. `shasum -a 256` on the pinned corpus source → `ca4d7a99de8b90c9f65f2acf550d6bf9f976210bfa80086cf91dc54ef1d22668` (matches).
3. Read spend.ak in full (29 lines); read utils.ak, types.ak, spec/5_proposal/spend.md,
   validators/tests/proposal/spend.ak, aiken.lock in the pinned snapshot; `find` for cocktail → absent.
4. Parse gate: `_build/install/default/bin/cabol parse <artifact>` from the repo root → exit 1,
   `[CABOL-SYNTAX-ERROR] …cabol:166:36`, `Unknown keyword '0'` (full output above).
5. `git show 2c2700dcc…:src/cps/transform.ml` (and `transform_v3_helpers.ml`) — read the dispatch
   registry and both CALL definitions; confirmed both probes and the (policy,name)-keyed value-probe
   family at the base pin; confirmed no enumeration probe.
6. Compared HEAD vs base line anchors for the banner's transform.ml citations.
7. Read LOCK in full; compared LINKAGE shapes field-by-field (16 TxInfo positional children counted).
8. Phase 8 authority: extracted LD-C3/LD-C4/C7/FAM-2 text from PHASE8-DESIGN-ACTIONS.html.
9. Precedent surveys: `grep -L ACCEPT` (8 reject-only prior artifacts); lane-id census (w1 24,
   w2 24, w3 24, w4 18, w5 12, pilot 9, `wave-` 2); CALL-spelling usage census (census CALL in 26
   artifacts, reference-input CALL in CU-132/159/225); sha-line width census (CU-005/041/117/132).
10. Column/tab audit of the artifact (col-7 `*` comments, no tabs, 2 comment-only over-width lines).

## What I did NOT check

- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) — not read, per the hard laws.
- The unit's four sibling-language artifacts (pascard/adabasic/karda/cardalog) — outside this review's scope.
- The cocktail package's actual source — not vendored anywhere in the pinned snapshot (verified
  absent); the burn-gate semantics rest on the call site, the repo spec and the repo tests, all of
  which I did read. The artifact's posture does not depend on the unknown helper body (both burn
  legs are inexpressible on any reading of the call site).
- Which commit the `_build/install/default/bin/cabol` binary was built from — cannot attest; the
  reproduction above is against the existing installed binary as the ask directed (no dune/make run).
- W5 selection provenance (waves/W5-selection.md) — controller pre-resolution taken as context;
  row-level facts independently re-verified instead.
- Whether the controller's VERIFICATION.md run used an identical binary — moot: I re-ran the gate
  myself and it matches.

## Verdict

**ACCEPT — accepted-pending-route** (a6_confirmed = true; the pre-lock route rejects on the
sanctioned locked `TAG 0` form, which is evidence, not a defect). No revise round needed: the two
findings above are documentation-precision notes recorded for future auditors, not corrections
that gate acceptance.
