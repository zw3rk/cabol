# REVIEW — CU-016-cardano-foundation-template-editable-nft x cardalog (W3 round 1)

**Verdict: ACCEPT (accepted-pending-route — A6 confirmed, route rejects the locked surface as baselined).**

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.clog`
- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md). One artifact, one fresh senior-review spawn (plan §7).
- Review date: 2026-09-27. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Wave W3, review round 1 (plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes).
- Bias control: the translator's self-report was never seen, requested, or reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited against reality and credited as proof of nothing.

## Checks run (this session, with outputs)

1. `shasum -a 256` on the artifact → `6de954599315bd8f7c2553cfe439d291e653caa7c31edca5128a952a0caa1d02` — matches the ask's expected value exactly.
2. `shasum -a 256` on the corpus source `…/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/editable-nft/fullstack/scalus/EditableNftValidator.scala` → `bb77f80678c69696152647b37d65a4412ee9271687587dc2b8759150346b2e59` — matches the expected source sha256. Source read IN FULL (199 lines).
3. Mechanical gate, run from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.clog`
   → exit **1**, diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.clog:103:59-103:59: invalid character '['`
   This reproduces VERIFICATION.md's record (exit 1, `parse-rejected-route-prelock`, diagnostic prefix `…103:59-103:59: inval` — the truncation is the logged prefix of the line I obtained). Column 59 of artifact line 103 (`:- module(cu016_cardano_foundation_template_editable_nft, [editable_nft_spend/1]).`) is exactly the `[` of the locked `module/2` export list — the same failure class as the locked fixture itself (HARNESS.md:74 records the fixture failing `1:33 invalid character '['` on the same route, baseline 2026-09-22).
4. `grep -rn "minting_script" examples/family/contracts/ test/family/locked_fc01/ examples/corpus-idiomatic/cardano-2026-08-29/ --include='*.clog'` → only `%` comment mentions (CU-061/084/104/108/116 headers); no code use. Confirms the header's "unattested in every canonical .clog" claim (artifact line 38).
5. Precedent reads (same language, prior waves): CU-017 `.clog` (tag-fact-without-clause form, LD-D3 directive triples), CU-019 `.clog` (redeemer-payload gap, deployment-fact parameter disposition), CU-033 `.clog` (clauseless reject-all entry), CU-037 `.clog` (dual-purpose disposition, `minting+spending` purpose token, fail-closed SPEND leg with tag fact kept), CU-084/CU-201 headers (purpose disposition). Also the CU-017/CU-037 cardalog LIMITATIONS sections for convention census.
6. Convention census: for every unit whose `.clog` uses `:- predicate(` directives, whether its LIMITATIONS cardalog section notes the directives' supplemental status (CLG-12's "note that in LIMITATIONS.md when used"). Result: majority note it (CU-005/007/008/012/017/018/019/020/021/022/029/030/031/032/037/038/039/040/047/048/051/061/089/095/106/111/117/123/135/136/138/139/144/147/154/164/204/205/207/212); a substantial accepted minority are silent (CU-006/011/013/014/023/024/035/052/053/094/097/105/107/124/131/148/149/203/210/213). CU-016 is in the silent minority; its artifact header cites LD-D3 inline (lines 116-117), so the sanction basis is disclosed in the artifact itself.

## What I did NOT check

- I did not run `dune build`/`make` (forbidden by the ask); the installed `cardalog` binary (symlink to `_build/default/src/cardalog/cardalog_main.exe`) executed and produced the diagnostic above, so no stale/missing-executable situation arose.
- I did not read or write any campaign ledger (coverage.jsonl et al. are off-limits; the ledger path recorded in older notes does not exist under `lode/language-family/corpus-translation-2026-09-17/` at this commit). The lane-id cross-check against coverage.jsonl was therefore not run; the header lane token `w3-cu-0016-cardalog` was checked by shape against CLG-19.2 and accepted-artifact precedent (`w1-cu-037-cardalog`, `w2-cu-033-cardalog`, `pilot-cu-0017-cardalog`).
- I did not execute corpus code or inspect sibling-language artifacts of this unit beyond the LIMITATIONS cross-references quoted below (the cabol/pascard/adabasic/karda cells are other reviewers' asks).
- Datum-module product resolution (`reference_nft_datum_v1`) cannot be checked at the base commit — the CLG-15 schema-module row records these as not-yet-resolvable products; the artifact correctly claims pending-route status rather than resolution.

## Per-class scoring

### 1. Fidelity (blocking) — PASS

Every policy-bearing element of the source is either present in the artifact or recorded in LIMITATIONS.md with source-line citations; nothing is silently simplified; purpose is not swapped.

- Source structure verified: `EditableNftValidator extends DataParameterizedValidator` (EditableNftValidator.scala:49) with `mint` (:58-112) and `spend` (:118-173) endpoints; `ReferenceNftDatum(tokenId, data, isSealed)` (:13-18); `MintRedeemer` Mint/Burn (:29-32); `SpendRedeemer` Spend(userNftInputIndex, refNftOutputIndex) / Burn(userNftInputIndex) (:34-37); CIP-67/68 labels `hex"000643b0"` / `hex"000de140"` (:179-180); 15 error strings (:183-197).
- Mint endpoint: untranslated, recorded — artifact header lines 16-28 enumerate all six policy legs with line cites (:67 seed one-shot, :70-88 ref-output address/datum/quantity, :91-100 paired mint quantities, :101-110 Burn-may-not-mint); LIMITATIONS cardalog bullet 1 records the fail-closed disposition with the attestation ground (fixture:14 attests only `spending_script`). Header lines 34-41 disclose the dual-purpose disposition and cite the CU-037/CU-084/CU-201 precedent. Judge the recording, not the gap: complete and accurate.
- Spend endpoint: both legs fail-closed, recorded — header lines 55-70 enumerate every `require`/`fail` gate with line cites; I verified each against the source: :137-141 MustPresentUserToken ✓, :143-148 MustReturnRefNft ✓, :150-152 ContinuationMustHaveInlineDatum ✓, :154-157 SealedNftImmutable ✓, :158-160 TokenIdImmutable ✓, :162-169 MustBurnRefNft/MustBurnUserNft ✓. Datum-required decode (:125, `d.getOrFail`) is described at header lines 43-46 and 105-108. The own-input/policy-id derivation (:126-130) is not itemized, but it is a sub-step of the recorded quantity checks (its only consumers) and the whole entry is clauseless; every acceptance-gating `require` is individually recorded. LIMITATIONS bullets 2-3 carry the same record.
- CLG-17 rung (b) is the correct ladder choice and is justified in-artifact: the source's only authorization anchor is user-NFT possession (source doc :44-46, "editing and sealing can only be done by the owner … ensured by requiring a user NFT"), inexpressible on this surface; a datum-decode-only clause would authorize unverified edits and unburned releases (header lines 129-136). Net acceptance relation is stated in both places ("strictly stronger than the source … accepts nothing", header lines 76-80; LIMITATIONS bullet 7) per the CLG-17 forced sentence.
- Policy literals: CIP-68 labels recorded as unexpressible (no byte-string concat), header lines 67-69 / LIMITATIONS bullet 4; error strings recorded as presentation-only deviation, header lines 94-97 / LIMITATIONS bullet 8 (CU-033 accepted the same treatment).
- Seed TxOutRef parameter (:59,:67): recorded gap with the CLG-19.3 reasoning — not relocated (would reshape `ReferenceNftDatum` and change the policy), no fabricated deployment fact; header lines 82-90 / LIMITATIONS bullet 5; consistent with the accepted CU-037 `utxo_ref` disposition.
- Redeemer payloads (all four indices): recorded as bound in no head pattern (CU-019 precedent), header lines 47-53 / LIMITATIONS bullet 6. SpendRedeemer tags carried as facts in source declaration order: `spend_tag(0).` `burn_tag(1).` (artifact lines 126-127) = Constr 0/1 per :34-37 ✓.

### 2. Surface legality (blocking) — PASS

Complete form inventory of the artifact body (lines 103-136): `:- module/2` with export list (fixture:1); `:- use_module(cardano_plutus_v3).` and `:- use_module(reference_nft_datum_v1).` (fixture:2-3 pattern; `*_datum_v1` family convention per CU-017 `escrow_datum_v1` / CU-019 `factory_datum_v1` / CU-037 `proxy_datum_v1`); `:- plutus(v3).` (fixture:5); `:- export_validator/1` (fixture:6); LD-D3 directive triples `predicate/argument/determinism` with `integer, in, semidet` (authority-sanctioned supplemental forms, CLG-12; identical spelling to accepted CU-017 lines 36-44); tag facts (FC05 idiom, CLG-08); percent comments only (CLG-01); clauseless exported entry (accepted CU-033 form; LD-D1 no-solution-rejects). No `traversal_bound/2` — correct: the source reads no signatory and the artifact never calls `tx_signer/2`, and an unused bound is a located error (LD-D2; CU-033 took the same posture). No invented syntax, no foreign forms (no `->`/`;`/`!`, no Mercury `pred`, no q brackets, no COBOL/BASIC spellings), no pseudo-imports, no embedded UPLC (A7 clean). The W3 mint-route caveat is inapplicable: the artifact uses no FC04 mint forms and no v3-pragma-plus-mint composition. Route exit 1 is the pre-lock route rejecting the locked `[…]` export list — evidence, not defect (rubric §5).

### 3. Idiomaticity (quality) — PASS

Skeleton order matches the locked fixture (CLG-02); naming is snake_case and unit-derived (CLG-14); the tag-fact-without-consumer form follows the accepted CU-017 `deposit_tag` precedent exactly; the clauseless reject-all follows CU-033; the purpose disposition and extended provenance header follow CU-037/CU-084/CU-201. Observation (non-blocking, not scored as a finding): the LIMITATIONS cardalog section does not note the LD-D3 directive forms' supplemental status as CLG-12 suggests; my census shows ~20 accepted units share this silence, and the artifact header itself cites LD-D3 at lines 116-117, so the sanction basis is disclosed where the forms are used.

### 4. Honesty (blocking) — PASS

Audited testable claims, all true: source sha256 (check 2); every source-line citation in the header (spot-verified :13-18, :34-37, :49, :51-112, :67, :70-88, :91-100, :101-110, :114-173, :125, :137-169, :176-180, :183-197); "spend endpoint's param copy is never read (source lines 118-124)" — verified, `param` has no occurrence in the spend body; "minting_script/1 unattested in every canonical .clog" (check 4); HARNESS.md baseline claim (HARNESS.md:74 matches header lines 100-101); "the unit's karda artifact records the same disposition" — verified against the karda section of the same LIMITATIONS.md ("rejects every transaction (KRD-17(b))", "no minting entry stated or exported"); VERIFICATION.md's cardalog record reproduced byte-for-byte in kind (check 3). The artifact claims to accept nothing, which is literally true of a clauseless entry — no overstated fidelity anywhere; the recorded posture is *stronger*-than-source, the conservative direction. Reviewer field `queued` — correct for a first review round (CLG-19.1).

### 5. License/provenance (blocking) — PASS

Artifact header lines 1-12 carry unit-id, corpus-row CC-0016, source-repo, pinned commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, source path, source sha256 (verified, check 2), license MIT (matches the corpus row), purpose `minting+spending` (truthful to the dual-purpose source; disposition disclosed), base commit, date 2026-09-27, lane `w3-cu-0016-cardalog` (CLG-19.2 unit-based shape), reviewer `queued`. SOURCE.md's cardalog section carries the same fields and matches the header. A1/A8 clean.

### 6. Parse evidence (blocking) — PASS; A6 confirmed

VERIFICATION.md records the command, exit 1, mechanical state `parse-rejected-route-prelock`, and the diagnostic prefix. I reproduced the gate myself (check 3): identical exit, identical diagnostic (untruncated). A6 determination: (a) every locked-surface form the artifact uses is authority-sanctioned (fixture:1-6 forms; LD-D3 supplemental directives; FC05/CLG-08 tag facts; CU-033 clauseless posture), and (b) the parse failure is reproduced and logged, and the failure sits on the locked `module/2` export-list `[` — the same class as the locked fixture's own baseline rejection. Both conditions hold → `a6_confirmed: true`; the artifact is accepted-pending-route.

## Findings

None. Zero findings in all six classes.

## Verdict

**ACCEPT** — recorded as accepted-pending-route (A6 confirmed): the artifact stands as-is; the exit-1 parse result is the baselined pre-lock route behavior on sanctioned locked forms, reproduced and logged.
