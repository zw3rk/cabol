# Senior review — W3 r1 — CU-108-opshin-example-nft-minting-policy × karda

VERDICT: ACCEPT (a6_confirmed: true — route rejects, so recordable accepted-pending-route per plan A6 / verdict law)

- Reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max — review provider per the user's 2026-09-28 direction after the Kimi allowance was exhausted (fallback law: CLAUDE.md, DEFECT-REMEDIATION-PACKET §2).
- Date: 2026-09-27 (review session 2026-09-28). Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W3 review round 1 (campaign plan T-21).
- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.karda
  sha256 97e9614d8f3493ea101d9f89770fcfc903d4b045be3d7c0d8233aea639cc5bf8 — verified by my own run (matches the ask's pin).
- Source of record: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae, examples/smart_contracts/nft_minting_policy.py — read in full (31 lines);
  sha256 32b859801c412cd70a4e19650948181233c24be78e51f0e025c3f61383f2e7a3 — verified by my own run (matches pin).
- Posture under review: comment-only artifact, no code, no registration — the KRD-17 no-export disposition for a whole policy the locked surface cannot state (no minting combinator, KRD-15(2)).

## Checks run (all by me, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the corpus source → `32b85980…f2e7a3` = pin. PASS.
2. `shasum -a 256` on the artifact → `97e9614d…cc5bf8` = pin. PASS.
3. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.karda` → output `karda vector: empty`, EXIT=1. Exact match with VERIFICATION.md's recorded exit 1 / mechanical state parse-rejected-route-prelock / first diagnostic line `karda vector: empty`. PASS.
4. Same command on the locked fixture `test/family/locked_fc01/family_vesting_claim.karda` → `karda syntax line 1, column 1-line 1, column 1: unexpected character`, EXIT=1 — the baseline route rejects even the locked fixture (style guide §Verification note, HARNESS.md §Baseline route evidence), so route rejection of this artifact is baseline behavior, not a defect. Also `shasum -a 256` on the fixture → `ad279f33…b6153` = the style guide's pin. PASS.
5. Read the Phase 8 authority (PHASE8-DESIGN-ACTIONS.html, HTML-stripped reads of the adapter and freeze passages): frozen extension list "Freeze module, top-level imports:, namespace resolution, constrType, cast, spendingValidator, and exportValidator contracts"; adapter source contains verbatim `require["Not a spending script";1=constrTag scriptInfo];` inside `spendingValidatorApply` — both claims the artifact's mapping rests on are ground-truthed. PASS.
6. Byte audit of the artifact: 67 lines, pure ASCII (LC_ALL=C grep for non-printables: none); 63 `/ `-comment lines, 2 empty separator lines (13, 27), 2 bare `/` separator lines (47, 60) — bare-`/` separators are precedent (CU-201 ×4, CU-104 ×6, CU-084 ×1, counted by grep). No code statements of any kind. PASS.
7. Lane-id census: `grep -h "^/ lane:"` over every `*.karda` in the corpus tree → all W3 artifacts uniformly `w3-cu-NNNN-karda` (w3-cu-0013 … w3-cu-0227, incl. w3-cu-0108-karda here); W1/W2/pilot uniformly `wN-…`/`pilot-…`. Consistent with the campaign convention. PASS.
8. Read in full: source, artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, style guide sections/karda.md, REVIEW-RUBRIC.md, locked fixture, precedents CU-084/CU-201/CU-104 `.karda`, FC04 pre-lock example `examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda` (confirms `tx`mint`/`script_info`current_policy`/`tx`inputs`txid` are pre-lock-only forms — none used here).

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing decision of the source is traceable, with accurate line citations (I checked each against the source file I read):

- Purpose gate (src :12-15, Minting else `assert False, "Invalid purpose"`) → artifact PURPOSE block (:48-49): "the script purpose is Minting and the policy's own symbol is its policy_id; any other purpose rejects." Matches; own_symbol = purpose.policy_id (src :13) preserved.
- Mint census len==1 (src :18-21) + amount==1 (src :23) → MINT-SHAPE (:50-53), including the source's own typo preserved verbatim: `"Minted ore than one NFT name"` (src :19) quoted at artifact :52-53. "Multi-name mints and burning reject" is accurate (a burn is a negative entry → amount≠1).
- Name derivation (src :5-7, :24-26): `ref.id + bytes([ref.idx])` with `assert ref.idx < 256` → NAME-DERIVATION (:54-56). The "32-byte transaction id … single index byte … 33-byte concatenation" is correct (TxId is a 32-byte digest; grounded in-repo by FC04's own authority comment "64×'1' hex → 32 bytes").
- One-shot consumption (src :28-30, `any(...)`) → ONE-SHOT (:57-59), correctly read as at-least-one ("any, i.e. at-least-one").
- Redeemer-as-TxOutRef (src :17) → header :15-16, and redeemer access listed among unsanctioned prerequisites (:39-42). LIMITATIONS karda § names all five decisions.
- `minted_names[0]` read as "the single mint-map entry (len==1 asserted first, so Python dict ordering is not semantic)" — accurate (src :19 precedes :20).
- Net acceptance relation stated in both the artifact (:64-67) and LIMITATIONS: no entry registered ⇒ admits no transaction, strictly stronger than the source, which admits exactly the one-shot mint shape. Correct for a no-export artifact, and correctly not claimed as fail-closed.
- No silent simplification: no leg is expressible on the locked surface (its prerequisite views/forms are unsanctioned — see Class 2), so nothing expressible was dropped.
- Purpose never swapped: header `purpose: minting`; a spendingValidator registration is explicitly rejected as a purpose swap, grounded in the authority adapter's `require["Not a spending script";…]` (check 5).

## Class 2 — Surface legality (blocking): PASS

- The artifact's only surface forms are slash comments (KRD-02; fixture :1; authority "preserve q slash comments") plus empty/bare-`/` separator lines, both precedent-attested (check 6). The route consumed all 67 lines without a syntax complaint (output was `karda vector: empty`, not a syntax error), confirming the comment forms parse.
- No code statements exist, so a fortiori: no invented syntax, no cross-language leakage, no pre-lock vocabulary (FC04's `tx`mint``, `script_info`current_policy`` forms are pre-lock-only per KRD-15(5)/(6) and are correctly NOT used), no pseudo-imports, no embedded UPLC (A7).
- No-export posture is expressly sanctioned: KRD-17 "When the whole policy is inexpressible … no-export as withholding the exportValidator registration — DO (CU-084/CU-201 karda)"; KRD-15(2) no minting combinator, confirmed against the authority's frozen extension list (check 5).
- W3-specific note considered: the FC04 canonical minting forms are a pre-lock/teaching-route matter; karda's locked surface has no minting combinator at any composition, so the no-registration disposition (rather than any v3-pragma composition) is the only sanctioned shape. No grammar-failure composition exists in this file.

## Class 3 — Idiomaticity (quality): PASS (no findings)

The artifact reads like its accepted same-shape precedents CU-201 (pilot, on-point: one-shot NFT mint, minting purpose) and same-wave CU-104 (opshin minting policy): identical provenance-block field order, same "Mapping:" comment structure, same labeled per-decision contract blocks, same net-relation statement, same bare-`/` separators. Deviation considered and cleared: CU-084 wrote one unregistered pure lambda where a leg was parametrically distillable; CU-108 instead follows CU-201, the on-point minting-purpose precedent, and says so explicitly ("no weaker surrogate is written in their place", :37-39; LIMITATIONS cites CU-201). A parameter-only census lambda would be disconnected from every context view the policy needs — writing none is the more honest shape and is the accepted precedent. No KRD rule breached; no rewrite suggested.

## Class 4 — Honesty (blocking): PASS — no overstated claim, no fake data found

Every testable claim in the karda sections of SOURCE.md/LIMITATIONS.md audited (bias control: none credited as proof; each re-derived):

- "No minting combinator exists (KRD-15(2))" — true (authority frozen list, check 5).
- "tx.mint, tx.inputs/per-input out_ref, script purpose/current policy hash, redeemer inspection unsanctioned (KRD-15(6), KRD-06); only documented views like tx[`validity;`from]" — true per style guide and authority checked-views passage.
- "Byte-array construction/concatenation unattested; byte-array/identity literals have no frozen spelling (KRD-12, KRD-15(1))" — true (authority "Open decisions": AdaBasic/Karda identity-literal constructors unfrozen; no concatenation in the sanctioned forms list).
- "TxOutRef field access and equality unattested" — true (dot paths are namespace paths, not field access — KRD-06/authority; no TxOutRef type attested).
- "No parameter relocation applies (KRD-19(3)): the source takes no validator parameter" — true (validator(context) only, src :10).
- "Syntax check NOT run (lane)" — honest, and the controller's run is recorded in VERIFICATION.md and reproduced by me (check 3): exit 1, `karda vector: empty`, exactly as recorded. No fabricated verification data.
- Typo claim ("preserved verbatim in the MINT-SHAPE comment") — true (artifact :52-53 vs src :19).
- SOURCE.md "Purpose (header): minting / Provenance verified by lane: yes" — consistent with the artifact header and my own hash verification.

## Class 5 — License/provenance (blocking): PASS

Artifact header (:1-12) carries every A1 field, all verified: unit-id; corpus-row CC-0108; repo OpShin/opshin; pin 870817746fec…; path; source-sha256 = actual file digest (check 1); license MIT (corpus row); base-commit 2c2700dd… = campaign pin; date 2026-09-27; lane w3-cu-0108-karda (uniform W3 convention, check 7); reviewer `queued` — correct, this is the artifact's first review round. MIT is license-hygienic (no GPL/AGPL question). SOURCE.md agrees.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (karda §) records the mechanical gate: command via the snapshot `_build/install/default/bin/karda check`, exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic line `karda vector: empty`. I reproduced it with the exact command the ask names, from the repo root, on the existing binary (no build run — the binary was present and executed): identical output and exit. The failure is logged; the rejected "form" is the empty program vector that the sanctioned no-export posture necessarily yields — evidence under A5/A6, not a defect (the route rejects the locked fixture itself, check 4).

## a6_confirmed — TRUE

(a) every locked-surface form used (slash comments, separators) is authority-sanctioned; (b) the parse failure is reproduced by me and logged in VERIFICATION.md. The artifact may be recorded accepted-pending-route at the base-commit route.

## Not checked (stated, not guessed)

- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) — not read, hard law; lane-id consistency was judged from the artifact census instead (check 7).
- The upstream git pin beyond the corpus directory name and file-digest match — no git operations in the corpus; the pinned file's sha256 equality is the accepted provenance evidence here.
- opshin.prelude.py was not read; TxId's 32-byte width grounded in-repo (FC04 comment) instead.
- Sibling-language artifacts (.cabol/.pascard/.abas/.clog) were not reviewed — out of scope for this per-artifact review; their LIMITATIONS sections were read only as context for the karda section's claims.
- No dune/make was run (forbidden); the karda binary used was the existing _build/install/default/bin/karda, which existed and ran.
- No post-lock route exists to test at the base commit; acceptance at a future route is deferred to the wave integration gate per A6.
