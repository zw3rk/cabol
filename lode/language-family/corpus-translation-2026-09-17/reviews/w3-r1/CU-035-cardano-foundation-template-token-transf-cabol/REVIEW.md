# REVIEW — CU-035-cardano-foundation-template-token-transf x cabol (W3 round 1)

**VERDICT: ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true**)

- Unit: CU-035-cardano-foundation-template-token-transf (corpus row CC-0035, Cardano
  Foundation template — Token transfer (Aiken), category Token / payment, license MIT).
- Language: cabol. Wave W3, review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-035-cardano-foundation-template-token-transf/CU-035-cardano-foundation-template-token-transf.cabol`
- Artifact sha256: `52f464ce7eae667af4454267c8277c8c8d71564a9f487f56e2a833845aa553e0` —
  matches the ask's pin; re-verified this session with `shasum -a 256`.
- Corpus source of record: `token-transfer/onchain/aiken/validators/token-transfer.ak` @
  `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` in cardano-foundation/cardano-templates.
  Local copy read IN FULL this session (219 lines); sha256 re-verified:
  `b71a7fc67abecf28fdde76e3bb016303797cadb8e51f5cd771a76be5d2683f02` — matches the
  expected pin and SOURCE.md:9.
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Reviewer: model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md); reviewer never the author; translator self-report never requested or
  reconstructed (bias control, plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md
  were audited against reality; no claim in them was credited as proof.
- Review date: 2026-09-27.

## Class scores (rubric REVIEW-RUBRIC.md; hooks A1-A12 per plan §8)

| Class | Result | Notes |
|---|---|---|
| 1 Fidelity (blocking) | clean | every source leg traceable or recorded; net relation stated both directions |
| 2 Surface legality (blocking) | clean | all forms sanctioned by LOCK / CBL / LD-C3 / LD-C4; both lane-flagged uncertainties resolved as sanctioned (below) |
| 3 Idiomaticity (quality) | clean | follows LOCK shape + accepted W1/W2 conventions; no deviation from precedent |
| 4 Honesty (blocking) | clean | every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md verified; none overstated |
| 5 License/provenance (blocking) | clean | A1 header complete; MIT verified at the pinned tree; reviewer `queued` correct for round 1 |
| 6 Parse evidence (blocking) | clean | exit 1 + diagnostic reproduced this session; baseline identity of the parse route established |

Zero findings in all six classes → ACCEPT.

## Class 1 — Fidelity (A2, A9): clean

Source read in full: `…/cbc86fc5d5a2/token-transfer/onchain/aiken/validators/token-transfer.ak`.
The validator is a single `spend` arm (:25-75) plus `else(_) { fail }` (:77-79) —
single-purpose spending; the artifact header's `purpose: spending` (artifact:8) preserves
A9. Leg-by-leg trace:

1. `find_input(inputs, utxo)` (:32) — no own-input-resolution probe exists; the artifact
   folds all spent inputs instead. Recorded in the banner (artifact:57-61, citing the
   CU-026 gap record — verified present at CU-026 `.cabol:62` and `:109`, ACCEPT at
   w1-r1) and LIMITATIONS.md cabol bullet 2. Not silent.
2. Policy presence (:33-36) + `dict.has_key(expected_tokens, assetName)` (:66) —
   approximated by `CALL "value-spent-of-asset"` (artifact:176-179). The probe's
   semantics were verified at the base pin:
   `git show 2c2700dcc…:src/cps/transform.ml` :2715-2732 docstring — "folds over
   [txInfo.inputs], summing [(policy, name)] amount across every spent input's resolved
   value"; dispatch-table entry at :3569 exactly as the banner (artifact:53) claims.
   The two divergence corners this creates are recorded in both the banner (:90-113)
   and LIMITATIONS (bullets 2-3), each with the correct direction (stronger: other
   inputs carrying the asset force the guarded branch where the source's `None -> True`
   accepts; weaker: a script UTxO holding a different name under the policy is
   source-locked but artifact-open). I re-derived both corners from the source and they
   are stated correctly.
3. `expected_policy == policy` (:65) — subsumed by the probe's exact (policy, name)
   test; recorded (LIMITATIONS bullet 4). The conjunct is tautological after
   `list.find`'s equality predicate; the recording is accurate.
4. `key_signed(extra_signatories, receiver)` (:67) — translated:
   `VALIDATE SIGNATURE OF WS-RECEIVER USING TX-INFO OF SCRIPT-CONTEXT`
   (artifact:184-185). Exact.
5. Anti-batching (:41-62, incl. the script-address exemption :58) — inexpressible
   (no output policy-set/name-set enumeration, no output-address-equality probe, no
   whole-departure-value probe); NOT restated in code; recorded in banner (:73-87) and
   LIMITATIONS bullet 1 with CBL-25/26 citations and the weakening direction. The
   CU-008-recorded address-equality gap it cites is traceable via CU-016's LIMITATIONS
   (:14, "no address-equality probe exists … CU-008 recorded gap"). CBL-28 rung (a),
   correctly chosen — this is the default expressible-subset posture and the dropped
   leg is disclosed, not silenced.
6. `None -> True` escape hatch (:73) — fall-through `ACCEPT.` (artifact:194). Exact.
7. `else(_) { fail }` (:77-79) — realized by the SPENDING-INFO TAG 1 boundary decode
   (LD-C3; artifact:159 and banner :108-113; LIMITATIONS last cabol bullet). Recorded.
8. Parameters (receiver, policy, assetName) — disclosed-placeholder spelling per
   CBL-30(3): `PIC X(28) VALUE SPACES` / `PIC X(32) VALUE SPACES` (artifact:128-130),
   the CU-084 r2 convention (verified at CU-084 `.cabol:50` incl. the #151 VALUE-width
   note at :46-49). The banner's rejection of datum relocation (artifact:33-38) is a
   policy argument, not convenience: the source's escape hatch keeps datumless UTxOs
   spendable by anyone, and datum-carried configuration would force datum presence —
   correct reading of the source (:26 `_datum_opt` unused, :73). The X(32) asset-name
   cap vs the source's unbounded ByteArray is recorded (banner :45-48; LIMITATIONS
   bullet 5).
9. Datum / redeemer irrelevance — the source binds both unused (:26-27); the artifact
   declares them opaque (`02 REDEEMER USAGE DATA.` artifact:157; `03 FILLER USAGE DATA.`
   for the Maybe datum, artifact:167) and never consults them. Exact.
10. Aiken tests (:84-218) — property tests, not on-chain policy; not translated;
    recorded (banner :115-116; LIMITATIONS bullet 7).
11. Net acceptance relation — stated with direction per corner in the banner (:90-113)
    and LIMITATIONS, satisfying the CBL-28 mandatory sentence ("neither weaker nor
    stronger uniformly", two weaker corners, one stronger corner, exact corners
    enumerated). I checked each "exact on" claim against the source: all hold.

No silent simplification, no missing or inverted policy-bearing literal/branch/operator
without a limitations entry. Class 1 clean.

## Class 2 — Surface legality (A3, A7): clean

Every form in the artifact is sanctioned:

- CBL-01 four divisions in fixed order + `END CONTRACT CU-035-TOKEN-TRANSFER.`
  (artifact:13,118,122,169,195).
- CBL-02 fixed columns — verified byte-level with `cat -A`: division headers and
  paragraph at col 8 (artifact:13-16,170), statements at col 12+ (artifact:176-194),
  `*` at col 7 on comment lines, `*>` inline tails only (CBL-23).
- CBL-03/CBL-04: provenance in IDENTIFICATION + col-7 banner with all A1 fields
  (artifact:1-16); **no** `SCRIPT-PURPOSE.` on the locked tagged linkage — LD-C3's
  unconditional rule; purpose carried in the banner (`* purpose: spending`, artifact:8)
  + TAG 1 (artifact:159). Matches LOCK:1-5 exactly.
- CBL-05 `COMPILER-TARGET. CARDANO-UPLC-V3.` (artifact:120).
- CBL-06 `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + verb-paragraph
  `VALIDATE-TOKEN-TRANSFER.` (artifact:169-170).
- CBL-07: fall-through guard, `ACCEPT.` last; no `REJECT BECAUSE` because the policy
  has no explicit reject leg — the only failure mode is the signature check itself;
  FC07:37-39 is the canonical precedent for exactly this shape.
- CBL-09/LD-C3 tagged positional LINKAGE: all 16 TxInfo positions present in LOCK's
  order (artifact:138-155 vs LOCK:12-29) — validity range skipped as
  `FILLER USAGE DATA. *> validity range; unused` (artifact:145), position preserved,
  per CBL-09's skip rule; `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.`
  (artifact:146-148) is LOCK:20-22 verbatim; SPENDING-INFO/SPENDING-REF/TX-ID/TX-INDEX
  (artifact:159-162) are LOCK:34-37 verbatim.
- **Lane uncertainty (1) — FILLER at the Maybe-datum slot inside SPENDING-INFO**
  (artifact:167): sanctioned. CBL-09's skip mechanism ("skip unwanted fields with
  FILLER USAGE DATA + *> comment") applies to any unwanted field; the source binds
  `_datum_opt` and never consults it (:26), so the field is definitionally unwanted.
  FILLER is moreover the *more faithful* choice than LOCK's `USAGE DATA TAG 0 OPTIONAL`:
  an OPTIONAL declaration constrains the decode to Nothing/Just-Constr-0 shapes while
  the source accepts any datum content opaquely. Campaign idiom for FILLER with
  position preserved over unread content exists (CU-205 banner: "unread in the source
  policy and stay opaque FILLERs (position preserved; CU-031 unread-field idiom)").
  The lane also avoided CU-014's self-flagged `USAGE DATA OPTIONAL`-without-TAG
  composition (CU-014 `.cabol:131-134,183`). Disclosed in banner (artifact:163-167)
  and flagged in LIMITATIONS — no defect.
- **Lane uncertainty (2) — `VALIDATE SIGNATURE OF` a WORKING-STORAGE item**
  (artifact:184): sanctioned and campaign-standard. LOCK:48-49 supplies the qualified
  `USING TX-INFO OF SCRIPT-CONTEXT` form; the WS-item target is used by at least 15
  accepted artifacts (grep evidence: CU-007:231, CU-008:267, CU-014:204-205, CU-020:259,
  CU-024:321/389, CU-031:154/160, CU-050:386, CU-053:267/361, CU-131:410/511, CU-147:171/178,
  CU-203:217-221, CU-205:169, CU-210:292, CU-212:257-325, CU-227:240). It is the
  coherent composition of CBL-30(3) (parameter lives in WS) with CBL-17.
- CBL-13 word relationals: `IF WS-TARGET-SPENT IS GREATER THAN 0 … END-IF.`
  (artifact:180-190).
- LD-C4 CALL spelling: `CALL "value-spent-of-asset" USING WS-POLICY-ID WS-ASSET-NAME
  RETURNING WS-TARGET-SPENT` (artifact:176-179) — builtin verified in the dispatch
  table at the base pin (src/cps/transform.ml:3569).
- CBL-22 PIC conventions: X(28) key hash/policy id, X(32) asset name, S9(18) COMP-5
  amount (artifact:128-132).
- CBL-24/A7: single self-contained file; no COPY/imports/pseudo-imports/embedded UPLC/
  host-language code.
- W3-specific minting-shell caveat: N/A — spending artifact; no FC04 mint forms, no
  v3 pragma composition.
- The parse rejection (class 6) lands on the LOCK-sanctioned `USAGE DATA TAG 0` form —
  the expected pre-lock rejection, same genus as LOCK's own 10:36 baseline failure
  (sections/cabol.md:27-29). Evidence, not defect (A6).

No invented syntax, no cross-language leakage. Class 2 clean.

## Class 3 — Idiomaticity (A4): clean

- Naming per CBL-20/21: CONTRACT-ID derived from the unit id; verb-noun paragraph;
  WS- prefix on scratch; contract-named 01 groups (WS-TOKEN-CONFIG, WS-TOKEN-CHECK).
- Numbered policy-step comments (artifact:172-193) follow FC04:49-70's idiom (CBL-23).
- Banner leg-map + net-relation documentation matches the accepted W1/W2 cabol
  convention (CU-026 ACCEPT at w1-r1; CU-152 ACCEPT at w2-r1 — both dossiers read).
- Em-dashes appear in comments; non-ASCII bytes are present in 7 of 8 FC00-FC07
  canonical `ref.cabol` files themselves (checked with `LC_ALL=C grep '[^ -~\t]'`),
  so this is not a deviation from the canonical set.
- Deviation-from-precedent check (W3 law): the artifact follows LOCK's linkage shape
  exactly, the CU-084 placeholder convention, the CU-016/CU-152 probe idiom, and the
  CU-026 gap-record convention. No unjustified deviation found.

Class 3 clean — no rewrite suggestions.

## Class 4 — Honesty (A2, A10): clean

Every testable claim in the controller-assembled companions was audited:

- SOURCE.md:3-12 — row id CC-0035, repo, pin, path, source sha256, license, base
  commit, date: all match reality. Source sha256 re-verified by me (`shasum -a 256`
  on the local corpus file → `b71a7fc6…`). License MIT verified independently at the
  pinned tree: `…/cbc86fc5d5a2/LICENSE` reads "MIT License / Copyright (c) 2025 Cardano
  Foundation". Base commit exists and is an ancestor of HEAD
  (`git merge-base --is-ancestor` → true).
- Banner code citations — src/cps/transform.ml:3569 (dispatch entry) and :2715-2732
  (fold semantics) verified exact at the base pin via `git show`; the docstring's
  "across every spent input" matches the banner's "across ALL spent inputs"
  (artifact:64-66) and LIMITATIONS bullet 2.
- Precedent claims — CU-084 VALUE SPACES spelling verified (`.cabol:50` area);
  CU-152 probe exercise verified (`.cabol:126`, ACCEPT at w2-r1); CU-026 own-input
  gap record verified (`.cabol:62,109`, ACCEPT at w1-r1); CU-016 probe idiom and the
  CU-008 address-equality record verified (CU-016 `.cabol:68-69`, LIMITATIONS:14);
  CU-014 OPTIONAL-without-TAG self-flag verified (`.cabol:131-134`).
- LIMITATIONS "single prior exercise (CU-152)" for the probe — the other cabol users
  of `value-spent-of-asset` (CU-050, CU-095, CU-104, CU-124) are all W3 same-wave
  siblings (waves/W3-selection.md), so CU-152 (W2) is indeed the only prior-wave
  exercise. Claim holds.
- LIMITATIONS "Parse not run (non-goal; controller verifies)" — consistent with
  VERIFICATION.md being the controller's mechanical gate; the parse record exists and
  reproduced (class 6). Not a contradiction.
- VERIFICATION.md cabol row — exit 1 and mechanical state `parse-rejected-route-prelock`
  reproduced this session; the recorded diagnostic is a genuine truncation (exact
  prefix) of the real first diagnostic line, not a fabrication.
- Fidelity posture is understated if anything: the banner enumerates weaker corners
  explicitly rather than claiming equivalence.
- LIMITATIONS.md exists with substantive entries (A10).

Class 4 clean.

## Class 5 — License/provenance (A1, A8): clean

- Artifact banner (artifact:1-12) carries: unit-id, corpus-row CC-0035, source-repo,
  source-commit, source-path, source-sha256, license MIT, purpose spending,
  base-commit, date 2026-09-27, lane `w3-cu-0035-cabol`, reviewer `queued` — complete
  per A1/CBL-03. `queued` is correct for a first review round (CBL-30(1); the ask's
  reviewer-field law); the parenthetical gloss is annotation, not a self-accept.
- Lane id matches the W3 sibling convention (grep: `w3-cu-0013/0014/0016/0020/0048/
  0050/0051/0052/0053-cabol` all present in peer artifacts) — CBL-30(2).
- SOURCE.md carries the same provenance fields; MIT is A8-clean (not GPL/AGPL).

Class 5 clean.

## Class 6 — Parse evidence (A5, A6): clean; a6_confirmed = true

VERIFICATION.md:9-14 records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the 136:36 diagnostic. Reproduced this session:

```
$ cd /Users/angerman/Projects/zw3rk/cabol
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-035-cardano-foundation-template-token-transf/CU-035-cardano-foundation-template-token-transf.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-035-cardano-foundation-template-token-transf/CU-035-cardano-foundation-template-token-transf.cabol:136:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-035-cardano-foundation-template-token-transf/CU-035-cardano-foundation-template-token-transf.cabol:136:36: Syntax error

 136 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'
…
EXIT: 1
```

Matches VERIFICATION.md's record (exit 1; recorded diagnostic is an exact prefix of
the reproduced first line) and the ask's expected first diagnostic line
(`…CU-035-…cabol:136:36: examp…`). The failure is the known pre-lock rejection of the
LOCK-sanctioned `USAGE DATA TAG 0` form — same genus as LOCK's own 10:36 baseline
(sections/cabol.md:27-29).

Parse-route baseline identity: `git merge-base --is-ancestor 2c2700dcc… HEAD` → true;
`git log 2c2700dcc..HEAD -- src/parser` → **0 commits**, and 0 commits to src/common,
src/cabol.ml, src/cli_args.ml, src/cli_support.ml (post-base src/ churn is confined to
cps/backend/uplc/blaster, downstream of `parse`; the one parse-named file touched,
src/test_move_parse.ml, is a midnight test utility). The binary I ran
(`_build/install/default/bin/cabol` → symlink to `../../../default/src/cabol.exe`,
present — no build needed or run) is therefore parse-identical to the baseline pin,
and the diagnostics agree empirically.

A6 determination: (a) every locked-surface form the artifact uses is
authority-sanctioned (class 2, including both lane-flagged uncertainties resolved as
sanctioned), and (b) the parse failure is reproduced and logged (above). Route
behavior was not used as the legality test (the ask's A3/A6 law). → **a6_confirmed:
true**; the artifact stands accepted-pending-route.

## Checks run (this session)

1. `shasum -a 256` on the artifact → `52f464ce…53e0` (matches the ask's pin).
2. `shasum -a 256` on the local corpus source `…/cbc86fc5d5a2/token-transfer/onchain/aiken/validators/token-transfer.ak` → `b71a7fc6…3f02` (matches expected pin + SOURCE.md:9); file read IN FULL (219 lines).
3. Read in full: REVIEW-RUBRIC.md; sections/cabol.md; test/family/locked_fc01/family_vesting_claim.cabol; examples/family/contracts/FC07-gift-simple/cabol/ref.cabol; the artifact; SOURCE.md; LIMITATIONS.md; VERIFICATION.md. Phase 8 authority hash spot-checked (`454ed2ab…` prefix matches cabol.md:12) and LD-C1..C7 rows read.
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic at 136:36 (`Error: Unknown keyword '0'` on `USAGE DATA TAG 0`) — reproduced as recorded above.
5. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true; `git log 2c2700dcc..HEAD -- src/parser` (and src/common, src/cabol.ml, cli files) → 0 commits — parse-route baseline identity.
6. `git show 2c2700dcc…:src/cps/transform.ml` — `value-spent-of-asset` docstring at :2715-2732 and dispatch entry at :3569 verified exact; fold semantics match the banner/LIMITATIONS claims.
7. Precedent verification greps: CU-084 `.cabol:45-53` (VALUE SPACES + #151 note); CU-152 `.cabol:46,126` (probe exercise; w2-r1 ACCEPT dossier read); CU-026 `.cabol:62,109` + LIMITATIONS (own-input gap; w1-r1 ACCEPT dossier read); CU-016 `.cabol:68-116` + LIMITATIONS:9-16 (probe idiom, CU-008 address-equality record); CU-014 `.cabol:131-134,183` (OPTIONAL-without-TAG self-flag); wave membership of all `value-spent-of-asset` cabol users (CU-050/095/104/124 = W3, CU-152 = W2; waves/W2-selection.md, waves/W3-selection.md).
8. `grep -rn "VALIDATE SIGNATURE OF WS-"` across all corpus cabol artifacts → 15+ accepted-artifact precedents (listed in class 2).
9. SPENDING-INFO datum-slot survey across all cabol artifacts with `SPENDING-INFO USAGE DATA TAG 1` (TAG-0-OPTIONAL majority; opaque OPTIONAL at CU-147/149/213; FILLER-for-unread-content idiom at CU-205 citing CU-031).
10. Column discipline: `cat -A` inspection of artifact:13-16 and :169-195 (Area A col 8, Area B col 12+, `*` col 7).
11. Non-ASCII survey: `LC_ALL=C grep '[^ -~\t]'` over LOCK (clean), FC00-FC07 (7 of 8 contain non-ASCII), all corpus cabol artifacts (50 contain non-ASCII) — em-dash usage not a deviation.
12. License: `head` of `…/cbc86fc5d5a2/LICENSE` → "MIT License, Copyright (c) 2025 Cardano Foundation".
13. W3 lane-id convention grep across peer artifacts (`w3-cu-NNNN-cabol`).
14. Prior review dossiers read (verdict headers): w1-r1 CU-026-cabol (ACCEPT), w2-r1 CU-152-cabol (ACCEPT), w3-r1 CU-016-cabol (REVISE — its a6 was likewise confirmed; the probe-table idiom was not the defect).

## What I did NOT check

- The four sibling-language artifacts in the unit directory (.abas/.clog/.karda/.pascard) — out of scope for this single-language review; their LIMITATIONS sections were not audited.
- Execution/evaluation of the compiled UPLC (no `pluc` run) — never part of the mechanical gate; the parse route is the whole A5/A6 evidence at this pin.
- The SOURCE.md process claim "120/120 provenance_ok" across the whole wave — a controller process statement, not artifact policy; I verified this unit's provenance independently instead.
- The compiler's #151 VALUE-width rejection behavior — cited from the CU-084 convention (CBL-30(3)); not re-triggered (would require compiling, not just parsing).
- Whether the deployer fills WS-ASSET-NAME with correct X(32) padding — deployment-time semantics, honestly flagged by the lane as an uncertainty; unverifiable at review time.
- No ledger files (coverage.jsonl, review-log.jsonl, units.jsonl, catalogue-map.jsonl, STATUS.md, campaign.lock.json) were written; any reads were incidental to precedent verification only.

## Findings

None. Zero findings in all six rubric classes; both lane-flagged surface uncertainties
are resolved as sanctioned (class 2). Verdict **ACCEPT**, recommended coverage state
`accepted-pending-route`, **a6_confirmed: true**.
