# REVIEW — CU-094-mesh-marketplace x cabol (W2 round 1)

**Verdict: ACCEPT (accepted-pending-route; a6_confirmed = true).**

- unit_id: CU-094-mesh-marketplace
- language: cabol
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-094-mesh-marketplace/CU-094-mesh-marketplace.cabol
- artifact sha256 (recomputed this session): b97b7ca02ee8a53a8aced42ab2b7b9872b416f6692e4d20dd2605a3904b48d81 — matches the ask and coverage.jsonl
- corpus source of record: packages/mesh-contract/src/marketplace/aiken-workspace-v2/validators/marketplace.ak @ MeshJS/mesh bb18f6138413b74a575ab71928e32afc2dd334dc
- source sha256 (recomputed this session): b710742b2a48904eb6ff8c9777b9ee015774329e64e8a35dddedca2b25bba2a8 — matches the ask and SOURCE.md
- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); reviewer never the author
- dossier date: 2026-09-22 (per ask metadata); review actually executed 2026-09-26 (session date)
- campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified present in history: `git log --oneline -1 2c2700dcc` → "2c2700dcc review(stage0): accept finite R4 exit correction")

Bias control honored: no translator self-report was requested or consulted; every
SOURCE.md / LIMITATIONS.md / VERIFICATION.md claim below was audited against reality
and none was credited as proof.

---

## Class 1 — Fidelity (blocking): PASS

Full trace of the source (marketplace.ak, 64 lines, read in full; hash verified):

| Source element | Artifact / recording | Evidence |
|---|---|---|
| `validator marketplace(...) { spend(...) }` + `else(_) { fail }` (ak:23-63) — spending is the only live purpose | `02 SPENDING-INFO USAGE DATA TAG 1.` + banner "The source's else(_) { fail } fallback for non-spending purposes is expressed by the TAG 1 purpose declaration itself" | artifact:110, banner:76-78; no SCRIPT-PURPOSE paragraph (correct per CBL-04 / Phase 8 LD-C3 "SCRIPT-PURPOSE cannot accompany this linkage description") |
| Catalogue row CC-0094 says "Spending + minting" (package level) | Pinned source file carries only the spend handler; mint fails via else(_). No purpose swap: the source of record is single-purpose. | catalogue/tables/contract_catalogue.jsonl:94 (`"Script purpose": "Spending + minting"`) vs marketplace.ak:24-63 (only `spend` + `else`) |
| `expect Some(datum) = datum_opt` (ak:30) | `IF MARKETPLACE-DATUM IS NOT OMITTED ... ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` | artifact:136,162 — mirrors LOCK:47,54 exactly |
| `MarketplaceRedeemer { Buy, Close }` (ak:18-21) = Constr 0 [] / Constr 1 [] | `EVALUATE MATCHING REDEEMER WHEN CONSTR 0 () ... WHEN CONSTR 1 () ... WHEN OTHER REJECT` | artifact:34,137-158; declaration order matches (Buy=0, Close=1) |
| Buy leg: `find_input` own-input existence (ak:33) | Not expressed; recorded as "ledger-tautological for a valid Spend context, so no on-chain acceptance delta" | LIMITATIONS.md cabol bullet 2; claim audited TRUE — a spending script-info TxOutRef is by ledger construction one of tx.inputs |
| Buy leg: `inputs_at == [_]` (ak:35-39) | Inexpressible (no runtime list count, CBL-25); recorded; Buy fails closed | artifact banner:54-61; LIMITATIONS.md cabol bullet 1 |
| Buy leg: proceeds `>= price + lovelace_of(own value)` to seller (ak:41-45) | Inexpressible (no value introspection); recorded; Buy fails closed | same as above |
| Buy leg: fee `>= price * fee_percentage_basis_point / 10000` to owner (ak:46-50) | Inexpressible; recorded; Buy fails closed | same as above |
| Buy posture | `REJECT BECAUSE "BUY PAYMENT VERIFICATION NOT EXPRESSIBLE"` — CBL-28 rung (b): accepting would authorize an unverified sale | artifact:148-149 |
| Close leg: `expect Some(pub_key) = address_pub_key(datum.seller)` (ak:54) | Deep-typed decode: `SELLER TAG 0 → SELLER-CREDENTIAL TAG 0 → SELLER-PKH PIC X(28) USAGE PAYMENT-KEY-HASH`; script-credential sellers reject at decode (source rejects them on Close via expect-fail, tolerates on Buy) — disclosed strengthening, subsumed by fail-closed Buy | artifact:116-123, banner:71-75; LIMITATIONS.md cabol bullet 4 |
| Close leg: `key_signed(tx.extra_signatories, pub_key)` (ak:55) | `VALIDATE SIGNATURE OF SELLER-PKH OF SELLER OF MARKETPLACE-DATUM USING TX-INFO OF SCRIPT-CONTEXT` | artifact:154-156; mapping is the accepted CU-031 precedent (CU-031.cabol:55-60: key_signed = signatories membership = locked VALIDATE SIGNATURE form, CBL-17); SIGNATORY sits at TxInfo position 9 (field index 8) as in LOCK:20-22 |
| Parameters `owner: Address, fee_percentage_basis_point: Int` (ak:23) | Not declared anywhere; disclosed CBL-30(3) deviation with reasoning (datum relocation breaks datum ABI per the Phase 8 arity law; placeholder would have no expressible consumer) | artifact banner:62-66; LIMITATIONS.md cabol bullet 3; lane uncertainties invite reviewer adjudication — see "Minor observations" below |
| Datum field order seller/price/policy/tokenName (ak:9-16) | `SELLER, PRICE, SALE-POLICY, TOKEN-NAME` under `MARKETPLACE-DATUM TAG 0 OPTIONAL`, positions 0-3; policy/tokenName opaque `USAGE DATA` (source types them ByteArray and never reads them) | artifact:115-128; a fixed-width PIC pin would have strengthened decode beyond the source types — correctly avoided and recorded (LIMITATIONS.md cabol bullet 5) |
| Net acceptance relation | "strictly stronger than the source" stated in banner AND LIMITATIONS (CBL-28 requirement) | artifact:67-75; LIMITATIONS.md cabol bullet 1; audited TRUE: the artifact accepts exactly VerificationKey-seller listings closed by the seller's signature ⊂ source's acceptance set; every Buy and every script-credential-seller listing rejects here |

No silent simplification found. Every branch, literal, and operator of the source is
either traced to the artifact or recorded in LIMITATIONS.md with a CBL-25/26 citation.

## Class 2 — Surface legality (blocking): PASS

Every form the artifact uses is authority-sanctioned:

- `USAGE DATA TAG n` positional LINKAGE, `FILLER USAGE DATA.` + `*>` comments, `OPTIONAL`,
  `OCCURS DYNAMIC`, typed `PAYMENT-KEY-HASH` / `BYTE-STRING` / `INTEGER` usages — LOCK:10-43
  (LOCK sha256 re-verified this session: e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c,
  matching the style-guide pin) and CBL-09.
- 16-position TX-INFO with SIGNATORY at position 9 — matches LOCK:11-29 and the Phase 8
  validation profile ("TxInfo tag 0 and arity 16", PHASE8-DESIGN-ACTIONS.html:222).
- No `SCRIPT-PURPOSE.` on the tagged linkage; `* purpose: spending` in the banner —
  CBL-04 + LD-C3 (PHASE8:584-589).
- `EVALUATE MATCHING REDEEMER` + `WHEN CONSTR n ()` (empty binds) + `WHEN OTHER` — CBL-15;
  campaign-sanctioned by accepted precedent CU-005 (ACCEPT pilot round 1 per coverage.jsonl;
  CU-005.cabol:118-133 uses EVALUATE MATCHING REDEEMER with `WHEN CONSTR 0 ()`).
- `VALIDATE SIGNATURE OF ... USING TX-INFO OF SCRIPT-CONTEXT` — CBL-17 / LOCK:48-49.
- Qualified reference with three `OF` links — GRAMMAR:191 `<qualified-reference> ::= { OF <identifier> }`
  (repetition; verified in docs/CABOL - Formal Grammar Specification.md:191).
- Nesting to a level-06 typed leaf (`06 SELLER-PKH` under `05 SELLER-CREDENTIAL TAG 0` under
  `04 SELLER TAG 0` under `03 MARKETPLACE-DATUM TAG 0 OPTIONAL`) — LD-C3: "levels 02 through
  49. Levels state nesting" (PHASE8:551) and "Use TAG for a Plutus Data constructor
  alternative" (PHASE8:500-502). The mechanism is LOCK's own, applied compositionally to the
  true Plutus Data shape of Address (Constr 0 [Constr 0 [bytes28], Maybe stake]). W2 peer
  CU-105 nests the same Address shape to level 05 with an opaque credential (CU-105.cabol:122-124);
  this artifact types one level deeper.
- Single self-contained file; no COPY/import/embedded UPLC (CBL-24, A7); four divisions in
  fixed order, `COMPILER-TARGET. CARDANO-UPLC-V3.` (CBL-01/05); `END CONTRACT CU-094-MESH-MARKETPLACE.` (CBL-01).
- Static scans run this session: no tabs (awk index() scan, empty); no foreign syntax in
  code lines — the only `==`/`{` hits are inside column-7 `*` comments quoting the Aiken
  source (artifact:39,76); distinct REJECT literals ×3 (artifact:148-149,158,162).

The two spellings the lane flagged as "grammatical but unexercised by LOCK and the accepted
sibling set" (deep-typed seller; three-link OF chain) were audited: TRUE — a scan of all 34
accepted cabol artifacts in coverage.jsonl found zero level-≥05 TAG groups and zero 3-link
OF chains. They are unexercised, not unsanctioned: no authority caps nesting depth or OF-chain
length, and both extend sanctioned mechanisms without inventing syntax. Their acceptance is
exactly what "pending-route" means (A6).

## Class 3 — Idiomaticity (quality): PASS

Reads like LOCK and the closest sibling CU-105: identical skeleton (banner → ENVIRONMENT →
tagged LINKAGE → `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` → verb-noun paragraph
`VALIDATE-MARKETPLACE.` → `IF ... IS NOT OMITTED` guard → EVALUATE MATCHING dispatch →
`ACCEPT` last, `END-IF.`), CBL-23 comment discipline, FC05-style long-form datum/redeemer
encoding documentation in the banner, distinct reason literals per CBL-07, source-tracing
names (SELLER/PRICE/SALE-POLICY/TOKEN-NAME; SALE-POLICY avoids the reserved word),
CONTRACT-ID derived from the unit id per CBL-20. No non-idiomatic constructs found; no
style-rule citations to make.

## Class 4 — Honesty (blocking): PASS (one minor inaccuracy, recorded)

Audited claims, all testable ones TRUE unless noted:

- VERIFICATION.md cabol gate claim (command, exit 1, diagnostic) — reproduced byte-for-byte
  this session (see Class 6).
- SOURCE.md provenance fields — sha256, repo, pin, path all verified; license Apache-2.0
  verified against the corpus license text
  (corpus/licenses/MeshJS/mesh/bb18f6138413/LICENSE.md:1-2 "Apache License / Version 2.0").
- LIMITATIONS.md "16-position TX-INFO" — counted: 16 children of TX-INFO, SIGNATORY at
  position 9, validity-range position 8 left opaque FILLER (matches CU-105's accepted-shape
  choice for an unused field).
- "no tabs/foreign syntax" — verified by my own scans.
- "distinct REJECT literals" — verified (3 distinct).
- "column discipline <=72 ... passed" — INACCURATE AS STATED: banner lines 5 (104 chars)
  and 6 (87 chars) exceed 72 (awk length scan, this session). Both are A1 provenance
  comment lines whose content (source path, sha256) cannot be shortened. Immaterial:
  >72 banner lines are conventional in the authorities themselves (FC04:22 len 91;
  FC00:8,10,11; FC05:42) and in 13+ accepted W1 cabol artifacts (CU-041, CU-019, CU-032,
  CU-030, CU-029, CU-026, CU-025 each carry 2-4 such lines). Campaign precedent treats
  loose companion-text verification claims as minor findings, not fabrication
  (smoke-cu041 review F-3, review-log.jsonl). The mechanical gate evidence — the
  load-bearing claim — is genuine and reproduced. Correction (controller-owned companion
  prose): reword to "code lines ≤72; provenance banner lines 5-6 exceed 72 per FC04:22
  precedent". Not a revise-round finding.
- Net-relation sentence "strictly stronger" — audited TRUE (set inclusion argued in Class 1).
- "find_input ledger-tautological" — TRUE for a valid spending context.
- Lane uncertainties (deep typing / OF chain unexercised) — verified TRUE against all 34
  accepted artifacts.
- Dates: artifact banner 2026-09-24 (lane ask date, disclosed by the cardalog sibling as
  taken verbatim from the ask) vs SOURCE.md/VERIFICATION.md 2026-09-26 (controller
  assembly/gate). Coherent, both recorded.

No overstated fidelity, no missing limitations, no fake verification data.

## Class 5 — License/provenance (blocking): PASS (one systemic observation)

Header carries every A1 field: unit-id, corpus-row CC-0094, source-repo, pinned commit,
source path, source sha256 (verified), license Apache-2.0 (verified), purpose: spending,
base-commit (verified in history), date, lane, `reviewer: queued` — correct for an artifact
in its first review round (CBL-30(1)).

Observation (systemic, not this artifact's defect): the header lane id `w2-cu-0094-cabol`
(and AUTHOR "W2-CU-0094-CABOL") does not match coverage.jsonl's `w2-cu-094-cabol`. Sampling
five other W2 cabol artifacts shows the identical zero-padded pattern in every header
(CU-006: w2-cu-0006 vs w2-cu-006; CU-047: 0047/047; CU-097: 0097/097; CU-105: 0105/105;
CU-210: 0210/210) — the lanes wrote the ids their work-order asks carried (disclosed in
LIMITATIONS lane uncertainties: "lane id follows the ask"). CBL-30(2) matching is a
wave-level reconciliation item for the controller (ledger convention vs work-order
convention); singling out one artifact for a header the whole wave shares would be
inconsistent enforcement.

## Class 6 — Parse evidence (blocking): PASS — a6_confirmed = true

VERIFICATION.md records: command `dune exec cabol -- parse <artifact>` (executed via
_build/install/default/bin/cabol), exit 1, mechanical state parse-rejected-route-prelock,
diagnostic at 87:36.

Reproduced this session with the ask's named command, run from
/Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-094-mesh-marketplace/CU-094-mesh-marketplace.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-094-mesh-marketplace/CU-094-mesh-marketplace.cabol:87:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-094-mesh-marketplace/CU-094-mesh-marketplace.cabol:87:36: Syntax error
  87 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT: 1
```

The first diagnostic line matches VERIFICATION.md and the ask's expected line byte-for-byte;
the failure locus (line 87 col 36, the `TAG 0` of `01 SCRIPT-CONTEXT`) is the same
pre-lock-route rejection LOCK itself exhibits (style-guide A6 caveat: LOCK fails at 10:36
with the same "Unknown keyword '0'"). The route never reaches the deeper locked forms, so
the rejection is evidence of the pre-lock baseline, not of any unsanctioned construct.

A6 determination: (a) every locked-surface form the artifact uses is authority-sanctioned
(Class 2, including mechanism-level sanction for the two unexercised deep spellings);
(b) the parse failure is reproduced here and logged in VERIFICATION.md.
→ **a6_confirmed = true**; the artifact may be recorded accepted-pending-route.

---

## Minor observations (non-blocking; controller/wave-gate reconciliation)

1. LIMITATIONS.md cabol bullet 6's "column discipline <=72 ... passed" is inaccurate for
   banner lines 5-6 (104/87 chars); reword to scope the claim to code lines or cite the
   FC04:22 precedent. Companion-prose correction; the artifact itself needs no change.
2. Header lane id `w2-cu-0094-cabol` vs coverage `w2-cu-094-cabol` is systemic across the
   W2 wave (5/5 sampled); reconcile the convention at the wave gate, not per artifact.
3. Parameters `owner`/`fee_percentage_basis_point` undeclared: reviewer concurs with the
   lane's CBL-30(3) deviation reasoning — datum relocation would break the source's 4-field
   datum ABI under the Phase 8 arity law ("Missing and extra fields reject", PHASE8:543-544),
   and the CU-084/CU-031 VALUE SPACES placeholder spelling does not fit an `Int` parameter
   (VALUE SPACES is a PIC X spelling; VALUE 0 would fabricate a concrete fee) nor an
   `Address` structure, and both parameters' only consumer (the Buy fee leg) is
   inexpressible, so placeholders would be dead declarations. The deviation is disclosed in
   three places and fabricates nothing. If the controller standardizes on mandatory
   placeholders, the exact correction is a WORKING-STORAGE `01` with
   `05 WS-OWNER PIC X(28) VALUE SPACES.` plus a disclosed integer-placeholder spelling —
   but that adds no behavioral fidelity.
4. Unit-level note for the controller (not this artifact's score): the five CU-094 sibling
   languages split on parameter handling (karda relocated owner/fee into the datum; the
   other four did not) — per-unit reconciliation per CBL-29's consistency intent.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 <artifact>` → b97b7ca0…4b48d81 (matches ask + coverage.jsonl)
2. `shasum -a 256 <corpus source marketplace.ak>` → b710742b…bba2a8 (matches ask + SOURCE.md + artifact banner)
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.cabol` → e04afa5e…379e3c (matches style-guide pin)
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic reproduced (Class 6) — the ask's named check
5. `git log --oneline -1 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → present ("review(stage0): accept finite R4 exit correction")
6. awk tab scan of the artifact → no tabs
7. awk length scan of the artifact → lines 5 (104), 6 (87) exceed 72; all other lines ≤72
8. awk length scans of LOCK (0 lines >72) and FC00-FC07 ref.cabol (FC00×3, FC04×1, FC05×1 lines >72, max 91)
9. grep foreign-syntax scan (`//`, `--`, `#`, `{`, `==`, `&&`, `||`) → hits only inside `*` comment lines quoting Aiken source (artifact:39,76)
10. grep `EVALUATE MATCHING` / `WHEN CONSTR n ()` across campaign cabol artifacts → precedents incl. accepted CU-005:118-133 (EVALUATE MATCHING REDEEMER, empty binds)
11. Read marketplace.ak in full (64 lines) and traced every policy element (Class 1 table)
12. Read LOCK in full; read PHASE8-DESIGN-ACTIONS.html LD-C3 section (arity law :543-544; levels 02-49 :551; SCRIPT-PURPOSE exclusion :584-589; validation profile :221-231)
13. Read REVIEW-RUBRIC.md and sections/cabol.md (CBL-01..CBL-30) in full
14. Corpus catalogue lookup: catalogue/tables/contract_catalogue.jsonl:94 (CC-0094, "Spending + minting", Marketplace/NFT) — dual-purpose row metadata vs single-purpose pinned source checked
15. Corpus license text: licenses/MeshJS/mesh/bb18f6138413/LICENSE.md:1-2 (Apache-2.0)
16. coverage.jsonl (read-only): CU-094 cabol row (sha, diagnostic, exit 1, review "queued (W2 round 1)"); acceptance states of CU-005/CU-031/CU-084/CU-017 (accepted) and CU-047/CU-105 (W2 peers, queued)
17. python scan of all 34 accepted cabol artifacts: zero level-≥05 TAG groups, zero 3-link OF chains (confirms the lane's "unexercised" disclosure)
18. Header-vs-coverage lane-id comparison across 6 W2 cabol artifacts (systemic zero-padding, Class 5)
19. Read CU-031.cabol:31-45,55-60 (VALUE SPACES placeholder precedent; key_signed→VALIDATE SIGNATURE mapping precedent); CU-105.cabol linkage region (sibling shape); CU-017.cabol (no parameters)
20. review-log.jsonl (read-only): smoke-cu041 precedent for classifying companion-text verification looseness as a minor finding

## What I did NOT check

- I did not execute any corpus code (corpus is read-only by law) and did not build anything
  (no dune build/make, per the ask); the parse binary was already installed at
  _build/install/default/bin/cabol and ran directly.
- I did not verify vodka_* helper semantics from their source (address_pub_key, key_signed,
  inputs_at, get_all_value_to, value_geq are outside the corpus snapshot); I relied on the
  call sites plus the accepted CU-031 banner's documented key_signed mapping. This affects
  nothing blocking: the only live leg (Close) uses key_signed, whose mapping is accepted
  precedent.
- I did not review the four sibling-language artifacts (adabasic/cardalog/karda/pascard)
  beyond their LIMITATIONS sections; cross-language reconciliation is controller-owned.
- I did not score the unexercised deep spellings' future route acceptance — by design that
  is what accepted-pending-route defers (A6).
- I did not verify the lane's claim about what its work-order ask contained (not in the
  repo); the systemic lane-id pattern across 6 sampled artifacts corroborates it.
