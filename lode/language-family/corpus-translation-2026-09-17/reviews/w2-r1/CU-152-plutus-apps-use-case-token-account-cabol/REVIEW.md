# REVIEW — CU-152-plutus-apps-use-case-token-account × cabol (W2 round 1)

**Verdict: ACCEPT** (accepted-pending-route; a6_confirmed = true)

- Unit: CU-152-plutus-apps-use-case-token-account (corpus row CC-0152)
- Language: cabol
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.cabol`
- Reviewer: model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); reviewer never the author; translator self-report never consulted (bias control, plan §9). SOURCE.md/LIMITATIONS.md were audited against reality; no claim in them was credited as proof.
- Review date recorded for this round: 2026-09-22 (per ask header); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 review round 1 (campaign plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes).

Zero blocking findings in all six classes; two non-blocking provenance observations (§5).

---

## Checks run (all executed by this reviewer in this session)

1. `shasum -a 256 <artifact>.cabol` → `6097607f62c3eb3e7c8299e7ca95c8d9eec0be1c938c8b77fb07547ee6ba22ae` — matches the ask's expected digest.
2. `shasum -a 256 <corpus>/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/TokenAccount.hs` → `36e2fd34bfd34a5a481e10390d750b3222e8ea0f14634069a85e76b47dc222c2` — matches SOURCE.md:9 and artifact banner :6. Source read IN FULL (232 lines).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.cabol` → `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` — matches the style guide's locked-fixture pin (sections/cabol.md:7). LOCK read in full (56 lines).
4. **Parse check (the ask's named check):** `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.cabol` (from `/Users/angerman/Projects/zw3rk/cabol`) → **exit 1**; first diagnostic line:
   `examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.cabol:84:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.cabol:84:36: Syntax error`
   with caret at `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` and continuation `Error: Unknown keyword '0'` / `Did you mean 'IF'?` — byte-identical first line to VERIFICATION.md:21 and to the ask's stated expectation; the same rejection shape the style guide records for LOCK itself (`Unknown keyword '0'` at 10:36, sections/cabol.md:27-29,284-287).
5. Probe registration verified: `grep -n "value-spent-of-asset" src/cps/transform.ml` → registration `:3569` (`("value-spent-of-asset", value_spent_of_asset)`), doc comment `:2715-2719`, impl `:2720-2732` — exactly the banner's citation (:48-49). Helper doc `src/cps/transform_v3_helpers.ml:2186-2196` read: "folds over [txInfo.inputs] summing the [(policy, name)] amount … there's no credential filter — every input contributes. Returns 0 when the asset is absent from all inputs. The canonical use case is 'tx must spend at least one unit of authority NFT (policy, name)': call this and gate on [result >= 1]" — the LIMITATIONS quote (:30, "2190-2196") is accurate.
6. Probe novelty claim verified: `grep -rl "value-spent-of-asset" examples/corpus-idiomatic/` → only this unit's `.cabol` and `LIMITATIONS.md`. Banner claim "not yet exercised by a corpus artifact" (:49-50) is true.
7. CU-040 round-1 F-1 expressibility basis (banner :51-54) verified: `reviews/w1-r1/CU-040-cardano-foundation-template-vault-scalus-cabol/REVIEW.md:120-162` establishes that the shipped V3 ScriptContext probe CALL table (`transform.ml:3565-3601`) is the shipped intrinsic catalogue for context introspection, that legs inside it must be translated (CBL-28(a)), and cites the accepted CU-201-nft-mint cabol precedent (probe CALL inside locked tagged LINKAGE, pilot-r1 adjudicated sanctioned, finished ACCEPT round 2). The banner's reliance is accurate.
8. `python3 json` read of `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (read-only) — CU-152 cabol row: `artifact_sha256 6097607f…22ae` ✓, `baseline_pin 2c2700dcc…` ✓, `parse_exit 1`, `parse_state parse-rejected-route-prelock`, `gate_verdict OK`, `review queued (W2 round 1)`, `lane "w2-cu-152-cabol"` (see §5 observation A).
9. Lane-id survey: `grep -h "* lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.cabol | sort | uniq -c` → all 24 W2 cabol banners carry the zero-padded `w2-cu-0NNN-cabol` form (this artifact `w2-cu-0152-cabol`, uniform wave-wide).
10. Date survey: all 24 W2 cabol banners carry `* date: 2026-09-24`; `git log --follow` on the artifact → added in `908fdbacc` (2026-09-26 13:48 +0900, "W2 authoring (T-19/T-12) — 120 artifacts across 24 units"); SOURCE.md:12 and VERIFICATION.md:3 record 2026-09-26 (see §5 observation B).
11. `waves/W2-selection.md:86` — CU-152 row: "plutus-apps use case — Token account", "Token account / custody", Apache-2.0, `IntersectMBO/plutus-apps :: plutus-use-cases/src/Plutus/Contracts/TokenAccount.hs` — matches SOURCE.md and the banner.
12. `head -3 <corpus>/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/LICENSE` → "Apache License / Version 2.0, January 2004" — license claim verified against the pinned repo (A8; no GPL/AGPL).
13. FC spot-checks of forms the artifact uses: `sed -n '64p' examples/family/contracts/FC03-*/cabol/ref.cabol` → `IF WS-PRESENT IS LESS THAN THRESHOLD`; `sed -n '48p' examples/family/contracts/FC06-*/cabol/ref.cabol` → `CALL "sha256" USING PREIMAGE RETURNING WS-HASH` — both as quoted in the style guide (CBL-13, CBL-25).
14. Phase 8 authority consulted via `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json` (the AUTH/LEDGER named by sections/cabol.md:11-14): LD-C3 acceptance rule read in full (contains LOCK's LINKAGE verbatim, incl. `04 TX-ID PIC X(32) USAGE BYTE-STRING.`, `04 TX-INDEX USAGE INTEGER.`, `03 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.`, `02 REDEEMER USAGE DATA.`; OPTIONAL semantics "Nothing = Constr 1 [] or Just = Constr 0 [payload]", "Missing and extra fields reject", "IS OMITTED is true only for a valid Nothing", "Payload fields are available only on paths dominated by IS NOT OMITTED", "TAG 1 on SPENDING-INFO is the one purpose declaration. SCRIPT-PURPOSE cannot accompany this linkage description"); LD-C4 acceptance rule read ("Parser, checker, lowering, and manual consume one registry" — one documented builtin spelling per CALL form); FAM-2 read.

Not checked: the compiled UPLC behavior of the `value-spent-of-asset` probe (builds/`dune`/`make` prohibited; sanction judged at the spelling/registry level per LD-C4 and the CU-201/CU-040 precedent, same evidentiary basis as prior accepted rounds). The Phase 8 HTML itself was not re-rendered (its normative text was read verbatim in the action ledger). Translator self-report: not in the repo, never requested (bias control). Corpus code never executed.

---

## Class 1 — Fidelity (blocking): PASS

The source's entire on-chain policy is one leg — `validate account _ _ ptx = V2.valueSpent (V2.scriptContextTxInfo ptx) `Value.geq` accountToken account` (TokenAccount.hs:128-129) with `accountToken (Account currency) = Value.assetClassValue currency 1` (:123-125). Trace:

- **Operator + literal.** `Value.geq` against a singleton RHS {(currency,name): 1} holds iff the spent quantity of that one asset ≥ 1 (no other assets in the RHS, so no per-asset conjunction is dropped). Artifact :126-133: `CALL "value-spent-of-asset" USING CURRENCY-SYMBOL OF ACCOUNT-DATUM TOKEN-NAME OF ACCOUNT-DATUM RETURNING WS-TOKEN-SPENT` then `IF WS-TOKEN-SPENT IS LESS THAN 1 / REJECT BECAUSE "ACCOUNT TOKEN NOT SPENT"` else `ACCEPT` — exactly ≥ 1. The probe's documented semantics (check 5) are precisely `valueSpent` restricted to the singleton asset, and its own helper doc names this artifact's use as the canonical one ("gate on result >= 1"). Literal `1` preserved (:130).
- **Operand.** V2 `valueSpent` sums all inputs' resolved values without credential discrimination; the probe "folds every spent input with no credential filter" (helper doc :2189-2191; banner :44-47). Equivalent.
- **Parameter.** `Account { accountOwner :: AssetClass }` (:69) is a makeLift/mkTypedValidatorParam validator parameter (:230, :131-134). The locked surface has no validator-parameter construct; CBL-30(3)'s default is datum relocation — applied (artifact :109-114, `ACCOUNT-DATUM USAGE DATA TAG 0 OPTIONAL` with `CURRENCY-SYMBOL PIC X(28) USAGE BYTE-STRING` + `TOKEN-NAME USAGE DATA`) and disclosed as an instance/trust-model change in banner :29-39 and LIMITATIONS :22-23, in the rule's own prescribed language ("parameter selection moves to output-datum configuration").
- **Datum-shape deviation.** Source DatumType is `()` (:76-78); a source-shaped `Constr 0 []` payload now fails the relocated schema's arity at boundary decode ("Missing and extra fields reject", LD-C3) and a missing datum (`Nothing`) takes the ELSE REJECT (:134-135) — matching the source's typed-validator fromData failure on a datumless output, as the banner claims (:60-62). Disclosed, not silent.
- **Unit redeemer.** Source RedeemerType `()` (:77), ignored by validate. Artifact :103 `02 REDEEMER USAGE DATA.` — named, unread, mirroring LOCK:31.
- **Nothing added.** Source has no signature, deadline, output-census, or per-UTxO checks; the artifact adds none (banner :62-63; LIMITATIONS :28). Verified: body contains only the datum guard, the probe gate, ACCEPT.
- **Purpose.** Spending preserved (banner :8 `* purpose: spending`; TAG 1 on SPENDING-INFO :105 per LD-C3). `newAccount`'s token mint delegates to the separate Currency contract (:217-228, `Currency.mintContract` :226) and is NOT rendered as a minting policy — no purpose swap (banner :24-27; LIMITATIONS :24 note is in the cabol-adjacent unit context; the cabol banner itself records it).
- **Off-chain exclusion.** `tokenAccountContract` endpoints (:106-121) and `payTx/pay/redeemTx/redeem/balance/newAccount` (:144-228) are wallet-side tx assembly with no on-chain expression — excluded with accurate line cites (banner :24-27; LIMITATIONS :24).
- **Net acceptance relation** stated (banner :56-66; CBL-28): "neither weaker nor stronger on the relocated-datum configuration" — sound: on outputs locked with the relocated datum the artifact accepts exactly the source's per-instance condition.

Every banner line-citation was re-checked against the source: 13-16 ✓ (module doc), 69 ✓, 76-78 ✓, 106-121 ✓, 124-129 ✓, 128-129 ✓, 145-228 ✓, 217-228 ✓.

## Class 2 — Surface legality (blocking): PASS

Every form is sanctioned by LOCK, the LD-C3/LD-C4 ledger text, or the style guide:

- Tagged positional LINKAGE (:83-114): `USAGE DATA TAG 0/TAG 1`, sixteen `FILLER USAGE DATA.` slots with `*>` comments (V3 TxInfo arity exact, same order as LOCK:12-29), `02 REDEEMER USAGE DATA.` (LOCK:31), `SPENDING-REF USAGE DATA TAG 0` + `TX-ID PIC X(32) USAGE BYTE-STRING.` + `TX-INDEX USAGE INTEGER.` (LOCK:35-37, verbatim in LD-C3), `ACCOUNT-DATUM USAGE DATA TAG 0 OPTIONAL.` (LOCK:40 form), `PIC X(28) USAGE BYTE-STRING` for the policy id (both the width and the usage individually sanctioned: CBL-22, LOCK:36; the 28-byte width is the correct policy-id size). `TOKEN-NAME USAGE DATA.` bare-data leaf is sanctioned by LOCK:31's named bare-USAGE-DATA precedent, and its width-non-enforcement is recorded (LIMITATIONS :26).
- No `SCRIPT-PURPOSE.` on the tagged linkage — correct per LD-C3/CBL-04; purpose stated in the banner instead (:8).
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (:116, LOCK:45), named verb-noun paragraph `VALIDATE-TOKEN-ACCOUNT.` (:117, CBL-20), `IF … IS NOT OMITTED … ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED" END-IF.` (:121-136, LOCK:47-55 form, same literal), word relational `IS LESS THAN` (:130, CBL-13/FC03:64), `ACCEPT` last (:133, CBL-07), `END CONTRACT CU-152-TOKEN-ACCOUNT.` matching CONTRACT-ID (:69, :137, CBL-01).
- `CALL "value-spent-of-asset"`: the spelling is in the shipped registry (check 5; LD-C4 "parser, checker, lowering, and manual consume one registry"; CBL-25's "documented builtin spellings … the shipped intrinsic catalogue"). Accepted precedent: CU-201-nft-mint cabol (probe CALL inside locked tagged LINKAGE, ACCEPT round 2, via check 7's citation). Its first corpus use is flagged in the banner (:49-50) — confirmed accurate (check 6) and hereby reviewed: sanctioned.
- Payload fields accessed only on the `IS NOT OMITTED`-dominated path (:127-128) per LD-C3.
- No invented syntax, no cross-language leakage, no `COPY`/imports, no embedded UPLC, no fabricated policy-id literal (A7, CBL-24). WORKING-STORAGE scratch `WS-TOKEN-SPENT PIC S9(18) USAGE COMP-5 VALUE 0` follows CBL-21/CBL-22; fixed columns (Area A col 8, `*` col 7, `*>` tails) per CBL-02/CBL-23 — verified column-for-column against LOCK.

## Class 3 — Idiomaticity (quality): PASS

Reads as a LOCK-shaped artifact with the FC-catalogue idioms: numbered policy-step comments (:119-125, CBL-23/FC04 pattern), `WS-` prefixed group+child scratch (:79-80, FC03:25-27 shape), unit-derived `CONTRACT-ID. CU-152-TOKEN-ACCOUNT.` (CBL-20), distinct reason literals per reject branch (CBL-07), provenance banner before the divisions in col-7 `*` comments (CBL-03). `03 FILLER USAGE DATA. *> inputs (probe-folded)` (:86) documents why the inputs slot is skipped — the probe folds it internally — in LOCK's own FILLER-comment idiom. No non-idiomatic-but-legal construct found; no CBL rule violated.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the banner, SOURCE.md, LIMITATIONS.md and VERIFICATION.md was audited against reality and found true:

- Source sha256, repo, pin, path, license — verified independently (checks 2, 11, 12).
- All source line citations — verified exact (§1).
- Probe registration `transform.ml:3569`, impl `:2720-2732`, helper doc content and the `:2190-2196` quote — verified (check 5).
- Probe novelty ("not yet exercised by a corpus artifact") — verified by grep (check 6).
- CU-040 round-1 F-1 expressibility basis — verified in the w1-r1 dossier (check 7).
- "Parse not run (lane law: controller verifies)" (LIMITATIONS :30) — consistent with the work-order law and with VERIFICATION.md being controller-stamped 2026-09-26; the controller gate did run (coverage.jsonl row, check 8).
- `CURRENCY-SYMBOL` 28-byte decode narrowing corner (LIMITATIONS :25) — consistent with LD-C3's width-checking semantics ("PIC X(28) keeps its size visible"; LOCK:36's "TX-ID is a 32-byte leaf") and with Plutus's width-agnostic `CurrencySymbol` newtype; disclosed fail-closed, the conservative direction.
- Net acceptance relation and datum-deviation disclosures — accurate and complete (§1); A10 satisfied with a non-empty LIMITATIONS section.
- VERIFICATION.md parse data — reproduced byte-exact by this reviewer (check 4).

No overstated fidelity (the relocation, the datum-shape narrowing, and the probe's first-use status are all disclosed up front), no missing limitations found, no fake verification data.

## Class 5 — License/provenance (blocking): PASS (two non-blocking observations)

A1 header block complete and verified: unit-id (:1), corpus-row CC-0152 (:2, matches W2-selection.md:86), source-repo + pin dbafa0ff… + path (:3-5), source sha256 (:6, verified), license Apache-2.0 (:7, verified against the pinned repo's LICENSE — no GPL/AGPL, A8), purpose (:8), base-commit 2c2700dcc… (:9, matches coverage.jsonl `baseline_pin`), date (:10), lane (:11), `reviewer: queued` (:12 — correct for a first-round artifact per CBL-30(1) and the ask). CONTRACT-ID/AUTHOR/DATE-WRITTEN present (:69-71, CBL-03). SOURCE.md's cabol section matches the artifact path and purpose.

- **Observation A (not blocking):** banner `* lane: w2-cu-0152-cabol` (:11) vs coverage.jsonl `lane: "w2-cu-152-cabol"` — a zero-padding difference only; the token is unit-based (not the retired CC-row shape), truthful, and identifies the real lane. The padded form is uniform across all 24 W2 cabol banners (check 9), so this is a wave-wide controller-side normalization question, not an artifact defect. Identical-pattern precedent: CU-040 cabol w1-r1 review (lane-id mismatch "Not scored blocking … a per-artifact REVISE here would burn a scarce revise round on an already-queued controller reconciliation"). Recommend reconciling once at the W2 integration gate.
- **Observation B (not blocking):** banner `* date: 2026-09-24` (:10) and `DATE-WRITTEN. "2026-09-24".` (:71) vs SOURCE.md/VERIFICATION.md/coverage.jsonl `2026-09-26` (controller gate date; artifact committed in 908fdbacc on 2026-09-26, check 10). The lane's draft date and the controller's assembly date diverge uniformly across all 24 W2 cabol artifacts (every banner says 2026-09-24, check 10). The header carries a real date in the lane's work window; the mismatch is against controller-assembled records and is wave-wide, so it is recorded here for wave-gate reconciliation rather than scored per artifact (same precedent as observation A).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md's cabol section records command (`dune exec cabol -- parse <artifact>`, executed via `_build/install/default/bin/cabol`), exit 1, mechanical state `parse-rejected-route-prelock`, and the first diagnostic line (:18-21). This reviewer reproduced the named check exactly (check 4): exit 1, identical first diagnostic line at 84:36 on `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — the sanctioned locked TAG form the pre-lock route is expected to reject (style guide A6 caveat: LOCK itself exits 1 with `Unknown keyword '0'` at 10:36). Failure logged; nothing unlogged.

## A6 determination (plan §8 A6; rubric §5): CONFIRMED

(a) Every locked-surface form the artifact uses is authority-sanctioned — LOCK verbatim forms, LD-C3's normative LINKAGE text, LD-C4's registry doctrine for the CALL spelling, with the CU-201 accepted precedent and CU-040 w1-r1 F-1 doctrine for probe CALLs inside tagged LINKAGE. (b) The parse failure is reproduced by this reviewer and logged in VERIFICATION.md. The rejection stems from the sanctioned `USAGE DATA TAG 0` boundary form, not from any unsanctioned construct. → the row may be recorded **accepted-pending-route**; the artifact must not be weakened to satisfy the pre-lock route.

---

## Summary

| Class | Result |
|---|---|
| 1 Fidelity (blocking) | PASS — sole policy leg traced exact; relocation + datum deviation disclosed |
| 2 Surface legality (blocking) | PASS — all forms LOCK/LD-C3/LD-C4-sanctioned; probe spelling in shipped registry |
| 3 Idiomaticity (quality) | PASS — LOCK-shaped; no non-idiomatic construct |
| 4 Honesty (blocking) | PASS — every testable claim verified true |
| 5 License/provenance (blocking) | PASS — A1 complete; two wave-wide non-blocking observations (§5) |
| 6 Parse evidence (blocking) | PASS — VERIFICATION.md complete; failure reproduced byte-exact |

**Verdict: ACCEPT** (accepted-pending-route; a6_confirmed = true). No revise items.
