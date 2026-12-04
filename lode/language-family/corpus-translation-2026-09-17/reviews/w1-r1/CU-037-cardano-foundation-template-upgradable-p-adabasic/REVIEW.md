# REVIEW — CU-037-cardano-foundation-template-upgradable-p × adabasic (W1 round 1)

**Verdict: REVISE** (3 blocking findings, all repairable with the exact corrections below; no honesty defect — REJECT threshold not met)
**a6_confirmed: false** (parse failure reproduced and logged exactly, but A6 prong (a) fails: one locked-surface name reference in the artifact is not authority-sanctioned — F-2)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.abas`
- Artifact sha256 (verified this session): `65e7e3615626e5b602ddff0e759888c93fc524d0dbeb766beea77ed40c69b297` — matches the ask, `SOURCE.md`, and the `coverage.jsonl` row.
- Source of record (read in full, 281 lines): `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/upgradable-proxy/onchain/aiken/validators/proxy.ak`
- Source sha256 (verified this session): `5e48a45e893c52eb60b3981f3cbc75f3089615aad415b17c6095a085e6b3771a` — matches the ask, `SOURCE.md:9`, and `units.jsonl` (CC-0037).
- Corpus row: CC-0037, Cardano Foundation template — Upgradable proxy (Aiken), Architecture pattern, MIT.

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh; review date 2026-09-22 (campaign calendar; host session date 2026-09-23); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review round 1 (campaign plan T-14/T-21). Reviewer is not the author. The translator's self-report was not requested, not reconstructed, and is not in the repo; `SOURCE.md`/`LIMITATIONS.md` (controller-assembled) were audited as claims, credited as nothing. Reviewer writes were confined to this dossier (`REVIEW.md`, `SHA256SUMS`); no ledger, src/, test/, examples/, or corpus-root file was modified.

---

## 1. Findings (exact corrections)

### F-1 — Class 1 (fidelity), blocking, repairable: the record attributes two UPDATE legs to the source that the source does not have

The artifact's provenance comments and the `LIMITATIONS.md` adabasic UPDATE bullet state that the source's UPDATE arm owes **"exactly one continuing output"** and a **"same / continuous script_pointer"** in the output datum. The source imposes neither:

- `proxy.ak:195-212` — UPDATE finds the continuing output with `expect Some(script_output) = list.find(outputs, …)`: **at least one** output at the proxy address carrying the state token; no uniqueness leg (the `list.length(…) == 1` check exists only in the mint INIT arm, `proxy.ak:96`). Nuance recorded honestly: given the mint side's single-state-token invariant (INIT mints exactly one, `proxy.ak:94-99`; MINT may never re-mint it, `proxy.ak:140`), at most one output can carry the token — but that bound is a *mint-arm* consequence, not an UPDATE leg, and the mint arm is not rendered here; per-arm the record must say ≥1/find-Some, not "exactly one".
- `proxy.ak:217-220` and `:223-226` — both the output-datum and input-datum decodes bind `script_pointer: _script_pointer` (underscore = deliberately unused); the conjunct list `proxy.ak:228-235` is `!state_token_still_locked`, `key_signed(old)`, `or{new==old, key_signed(new)}` — **no pointer comparison anywhere**. Rotating the pointer *is the arm's purpose*: source comment `proxy.ak:190-191` ("UPDATE — rotate the logic pointer / owner") and `proxy.ak:18-20`. The artifact's own header agrees at line 20 ("UPDATE rotates the pointer (and may rotate the owner…)") and then contradicts itself at lines 39-44 and 74-75.

Defective locations (all record/comment text; the rendered policy — REJECT-all — is unaffected):

| Location | Current text | Defect |
|---|---|---|
| artifact line 39 | `token; exactly one continuing output at the proxy address` | source owes ≥1 (`list.find`→`Some`, `proxy.ak:195`), not exactly 1 |
| artifact lines 40-41 | `carrying it too, with an inline ProxyDatum keeping the same script_pointer;` | source never compares input/output pointers (`_script_pointer` unused, `proxy.ak:218,224`) |
| artifact lines 43-44 | `output-datum inspection (pointer continuity, new owner)` | no pointer-continuity leg exists in the source |
| artifact lines 74-75 | `Mirrors the source's UPDATE rotation arm: state-token continuity, script_pointer continuity, owner opt-in.` | same misattribution inside the live-code comment |
| `LIMITATIONS.md` line 11 (adabasic, UPDATE bullet) | `output-datum pointer continuity and new-owner read` | lists a nonexistent source leg as a recorded gap |

**Exact corrections** (rewordings that match the source; any equivalent faithful wording is acceptable):

- artifact line 39 → `'   token; at least one continuing output at the proxy address`
- artifact lines 40-41 → `'   carrying it too, with an inline ProxyDatum whose pointer is` / `'   free to rotate (both decodes bind script_pointer unused);`
- artifact lines 43-44 → `'   and outputs, output-datum inspection (new owner; the pointer` / `'   is unconstrained — rotating it is the arm's purpose),`
- artifact lines 74-75 → `' Mirrors the source's UPDATE rotation arm: state-token` / `' continuity, old-owner signature, new-owner opt-in.`
- `LIMITATIONS.md` line 11: replace `output-datum pointer continuity and new-owner read` with `output-datum new-owner read (the source imposes no pointer-equality leg — UPDATE rotates the pointer; proxy.ak:217-226 binds script_pointer unused in both decodes)`

Grading note: this is scored class 1 (fidelity of the traceability record, A2 hook) — not class 4. Direction of the error describes the *source* as stricter than it is; it inflates nothing the artifact claims (the artifact claims to enforce nothing), every verification datum in the unit is real (reproduced byte-identical, §3.6), and the net-relation statement is accurate. It is repairable record text, so REVISE, not REJECT. It matters because LIMITATIONS is the maintenance record: a future surface that *can* express these legs would "restore" a pointer-equality check the source never had, inverting the upgrade semantics of the contract.

### F-2 — Class 2 (surface legality), blocking: line 70 references the datum type by the module's versioned name

Artifact line 70: `    DIM ProxyState AS ProxyDatumV1 = Ctx.Datum` while line 66 imports `USES ProxyDatumV1`. The sanctioned pattern is: module `<X>DatumV1` **exports type `<X>Datum`**; the `AS` reference names the exported type, not the module:

- Locked fixture (normative spelling, Phase 8 LD-A3): `test/family/locked_fc01/family_vesting_claim.abas:3` `USES VestingDatumV1` + `:7` `DIM ClaimDatum AS VestingDatum = Ctx.Datum` (sha256 `964b9604…` re-verified this session, matches the style guide).
- Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, text extracted this session): "**USES VestingDatumV1 resolves that module and makes its exported names available; a missing or ambiguous VestingDatum is a located error**" — the authority names the exported type `VestingDatum`, not `VestingDatumV1` (corroborated by the PasCard LOCKED snippet's qualified `VestingDatumV1.VestingDatum`); and "Nothing, a malformed datum, **an unresolved type**, or an ambiguous type **rejects at the DIM statement**." Also ABA-03: "the datum type must come from a real USES module (LD-A3: unresolved or ambiguous names fail checking)."
- Unanimous precedent: pilots CU-005 `AS AuctionDatum`, CU-017 `AS EscrowDatum`, CU-019 `AS FactoryDatum`, CU-041/CU-112 `AS VestingDatum`; W1 siblings CU-021 `AS HtlcDatum`, CU-025 `AS PaymentSplitterDatum`, CU-029 `AS SimpleTransferDatum`, CU-039 `AS WithdrawDatum`, CU-061 `AS MultisigDatum` — and decisively **CU-038 (same template family, same module name)** `CU-038-….abas:75` `USES ProxyDatumV1` + `:82` `DIM ProxyState AS ProxyDatum = Ctx.Datum`. Two artifacts importing the same module cannot both be right; CU-037 is the sole outlier against the fixture, the authority, and all 11 precedents.
- The artifact's own comments (lines 40, 51) and LIMITATIONS already call the datum `ProxyDatum`.

**Exact correction:** artifact line 70 → `    DIM ProxyState AS ProxyDatum = Ctx.Datum`

This is also the reason a6_confirmed is false this round: A6 requires *every* locked-surface form the artifact uses to be authority-sanctioned; the `AS ProxyDatumV1` type reference has no sanctioned instance and is an LD-A3 unresolved-name hazard. (The parse rejection at 65:1 itself stems from the pre-lock route, not from this line — see §3.6.)

### F-3 — Class 5 (license/provenance), blocking: header lane token is CC-row-based and does not match coverage.jsonl

Artifact line 11: `' lane: w1-cc-0037-adabasic`. ABA-24(2) (style guide v1.1, committed at `e7d9a30f7` **before** W1 selection `d22c4a3d6` and authoring `6697c680e`): "Lane ids are unit-based, `wave-<unit-slug>-adabasic`, **matching coverage.jsonl**; the pilot's CC-row-based `pilot-cc-NNNN-adabasic` header ids are retired (S-9)." The ledger row for this artifact (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, read-only) records `"lane": "w1-cu-037-adabasic"`.

**Exact correction:** artifact line 11 → `' lane: w1-cu-037-adabasic`

Wave-wide note for the controller (not a reason to waive the finding): every W1 header sampled carries a cc-based token (`w1-cc-0001`, `-0021`, …, `-0089` per `grep '^' lane:"` census) while coverage.jsonl uniformly records cu-based lanes (`w1-cu-NNN`, `pilot-cu-NNN`); the cardalog lane of this very unit disclosed the same tension in LIMITATIONS ("follows this ask verbatim; CLG-19.2 prefers unit-based wave- ids"). If the W1 work orders dictated the cc token verbatim, the contradiction is controller-owned and may be reconciled in one batch (headers → cu tokens per ABA-24(2), or a recorded campaign decision + ledger normalization under L-7); as the style guide reads today, the artifact side must match coverage.jsonl. Pilot artifacts carry `pilot-cc-NNNN` headers but were accepted before v1.1 retired the form; W1 was authored under v1.1.

## 2. Class scores

### 2.1 Fidelity (blocking) — FAIL via F-1; otherwise fully traceable

- **Purpose never swapped (A9):** source is one dual-purpose Aiken validator (`mint(` at `proxy.ak:38`, `spend(` at `:150` — line refs in SOURCE.md verified). Header line 8 states `purpose: spending/minting` (the source's dual purpose); only the spending boundary is rendered because the locked surface sanctions `SPENDING CONTEXT` alone (ABA-20 table row 1; LD-A3). The dropped mint half is recorded three times: header lines 29-34, LIMITATIONS adabasic bullet 1 (with `proxy.ak:38-148` span — verified), SOURCE.md adabasic section. The ask's rule — judge the recording, not the gap — is satisfied: the recording is explicit, located, and honest.
- **Spend-entry legs:** UPDATE's legs (state token in spent input `proxy.ak:186-187,229`; continuing output `:195-212`; inline-datum decodes `:216,222`; old-owner signature `:230`; new-owner opt-in disjunction `:231-234`) and SPEND's legs (non-state UTxO `:268`; reference-input datum read `:242-263`; withdrawal-from-pointed-script `:265-273`) are each enumerated in header lines 38-56 and LIMITATIONS bullets 3-4 — with the two F-1 misdescriptions excepted. `else(_) { fail }` (`proxy.ak:278-280`) → `CASE ELSE REJECT "unsupported redeemer"` (artifact 81-83, comment cites the source arm).
- **State-token name derivation** `sha3_256(concat(tx_id, int.to_string(index)))` (`proxy.ak:55-61,175-181`): inexpressible (no hash/concat/int-to-string on the locked surface — ABA-20 crypto row); recorded (header 15-17, LIMITATIONS bullet 8). Correctly described in header lines 15-17.
- **Seed parameter `utxo_ref` (`proxy.ak:37`) not relocated:** ABA-24(3)'s exception applied correctly — relocation into the datum would let the datum holder redefine state-token identity (trust-model change), and no CONST spelling was invented (ABA-16/FAM-2 open decision); recorded in header 31-34 + LIMITATIONS bullet 5. No fabricated key hash anywhere (FAM-2).
- **Posture (ABA-22):** both legs fail closed at rung (b), which is the correct rung: accepting UPDATE with only the expressible old-owner signature (`REQUIRE ProxyState.ScriptOwner IN Ctx.Signers`, ABA-15) would authorize unverified pointer rotations; accepting SPEND would authorize undelgated drains. The deliberate non-use of the one expressible conjunct is reasoned in artifact lines 45-49 and LIMITATIONS bullet 6. One REJECT message per inexpressible leg, matching the CU-017 DO ladder (`"… cannot be verified"` ×2 + `"unsupported redeemer"`). Net acceptance relation stated and accurate (LIMITATIONS bullet 2): "the artifact is stronger — it accepts nothing; the source accepts owner-signed state-UTxO pointer rotations (UPDATE) and delegated non-state spends (SPEND)."
- **DIM-vs-`_datum` strengthening disclosed:** source spend entry takes `_datum: Option<Data>` and ignores it (`proxy.ak:151`, reads the datum back at `:168`); the artifact's typed DIM rejects missing/malformed datums before dispatch. Disclosed (header 58-62, LIMITATIONS bullet 7, CU-019 precedent claim checked — CU-019 exists and uses the same pattern); net relation unaffected since the artifact accepts nothing.
- `proxy.ak:165-166` (`find_input` + payment-credential expect): not separately listed in the adabasic section (the cabol/cardalog sections do list it); judged non-defective — it is boundary-tautological data-access plumbing under `SPENDING CONTEXT` (LD-A3: wrong purpose rejects at the boundary), its value/datum reads feed legs that are recorded, and the REJECT-all posture subsumes it under the recorded net relation.

### 2.2 Surface legality (blocking) — FAIL via F-2; every other form sanctioned

Form-by-form sweep of live code (lines 64-86, anchored line numbers verified by grep):

| Form | Sanction |
|---|---|
| apostrophe comment blocks (lines 1-12, 14-62, in-body 74-75, 78-79, 82) | fixture `:9`; LD-A3 via ABA-02 ("comments start with apostrophe or REM; the CABOL `*>` marker is rejected" — verified in authority text) |
| `CONTRACT FamilyUpgradableProxy` … `END CONTRACT` (64, 86) | fixture `:1,15`; ABA-01 linear skeleton; ABA-17 `Family<Unit><Phrase>` PascalCase |
| `TARGET PlutusV3` (65) | fixture `:2`; ABA-03 (not the pre-lock dotted `Cardano.PlutusV3`) |
| `USES ProxyDatumV1` (66, one module, one line) | fixture `:3`; ABA-03; LD-A3 "one module name per line" (verified in authority) |
| `VALIDATOR Proxy` + `    SPENDING CONTEXT Ctx` (68-69) | fixture `:5-6`; ABA-04; LD-A3 purpose-constrained context |
| `DIM … AS … = Ctx.Datum` (70) — shape | fixture `:7`; ABA-07; **type-name reference defective → F-2** |
| `SELECT CASE REDEEMER` / `CASE Update` / `CASE Spend` / `CASE ELSE` / `END SELECT` (72-84) | ABA-12 = LD-A4 supplemental form (authority verified: "SELECT CASE keeps an explicit CASE ELSE when totality requires it"; "The compiler never manufactures a branch"); bare `REDEEMER` only — ABA-20 row 2 compliant |
| `REJECT "…"` ×3 with quoted messages, no numeric codes (76, 80, 83) | ABA-06 (FC05 `port.abas:25` + LD-A4 example `REJECT "refund is unavailable"` — the CASE ELSE message is verbatim the LD-A4 example's) |
| every path terminates explicitly; no ACCEPT fall-off | ABA-05; LD-A4 |

Negative sweep (grep over the whole file): no `WITH`, no `MATCH`/`WHEN`, no `TRANSACTION_*` builtins, no `CONST`, no `FOR EACH`/`WHILE`/`DO`/`SUM…INTO`, no `FUNCTION`/`LET`/`PARAMETER`, no `REQUIRE…ELSE`, no numeric REJECT, no `_` continuation, no `*>`, no sibling-language syntax (ABA-19 clean; the only `REQUIRE` occurrence is the English word inside comment line 47). No cross-language leakage; A7 clean (no host-language code, no embedded UPLC, no expected-answer tables; the `USES` module follows the fixture-sanctioned schema convention — see O-3). Hygiene: pure ASCII (LC_ALL=C scan), no tabs, no trailing whitespace, 86 newline-terminated lines, four-space indent per level (ABA-18), one statement per line, keywords UPPERCASE.

### 2.3 Idiomaticity (quality) — PASS (no separate finding)

Reads exactly like the accepted fail-closed siblings: CU-017's per-leg `REJECT "… cannot be verified"` ladder with `CASE ELSE "unsupported redeemer"` (CU-017 `.abas:48,57,63,65` — the ABA-22 DO precedent), PascalCase CASE labels translating SCREAMING_CASE source variants (CU-017 `CancelTrade`/`CompleteTrade`; CU-005 `Bid`/`Withdraw`/`Settle`), `<X>State` typed local (CU-038 `ProxyState`, CU-017 `EscrowState`, CU-019 `FactoryState`), deep provenance banner per W1 convention, CASE-arm order mirroring the source's `when` arm order (UPDATE then SPEND, `proxy.ak:194,241`). The single unidiomatic spelling (V1-suffixed DIM type) is cited as F-2 under class 2 rather than duplicated here.

### 2.4 Honesty (blocking) — PASS (no REJECT trigger); F-1 scored under class 1

Every testable claim audited against reality, none credited as proof:

| Claim (location) | Test | Result |
|---|---|---|
| source sha256 (SOURCE.md:9, header:6) | `shasum -a 256` on the corpus file | ✓ `5e48a45e…` exact |
| "mint arm at proxy.ak:38, spend arm at :150" (SOURCE.md:20) | read source | ✓ `mint(` at 38, `spend(` at 150 |
| "INIT/MINT arms, proxy.ak:38-148" (LIMITATIONS:9) | read source | ✓ mint arm spans 38-148 |
| proxy.ak is 281 lines (units.jsonl notes) | read | ✓ |
| net relation "artifact is stronger — accepts nothing" (LIMITATIONS:10) | artifact has no ACCEPT and no live REQUIRE; all 3 branches REJECT | ✓ accurate |
| "header token order 12/12" (LIMITATIONS:17) | counted header keys lines 1-12 | ✓ 12 |
| CU-001 sibling purpose convention `spending/minting` (LIMITATIONS:19) | CU-001 header line 8 | ✓ |
| "sibling convention (FactoryDatumV1, EscrowDatumV1)" module naming (LIMITATIONS:19) | CU-019 `USES FactoryDatumV1`, CU-017 `USES EscrowDatumV1` | ✓ (module names — the AS-type half of the convention is what F-2 cites) |
| "Reviewer left 'queued'; never self-accepted" (LIMITATIONS:19) | header line 12 | ✓ `reviewer: queued` |
| VERIFICATION.md adabasic: exit 1, `parse-rejected-route-prelock`, diagnostic at 65:1 | reproduced byte-identical (§3.4) | ✓ not faked |
| "Parse route NOT run [by the lane]" (LIMITATIONS:17) vs VERIFICATION.md controller gate | no contradiction: lane was parse-forbidden; VERIFICATION.md is the controller's T-13 gate (commit 6697c680e "mechanical gates run"); coverage.jsonl `state: mechanical-gate-passed` | ✓ coherent |
| "old owner's signature … not kept as a live REQUIRE" (LIMITATIONS:14, header 45-49) | no REQUIRE in live code | ✓ true and self-against-interest |

The LIMITATIONS "pointer continuity" phrase is the F-1 misdescription of the *source*, scored class 1; it is not an overstated fidelity claim about the artifact, and no verification datum is fabricated.

### 2.5 License/provenance (blocking) — FAIL via F-3; all other header data complete and correct

A1 field audit of header lines 1-12: unit-id ✓; corpus-row `CC-0037` ✓ (matches units.jsonl `contract_id`); source-repo `cardano-foundation/cardano-templates` ✓; source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓ (units.jsonl); source-path `upgradable-proxy/onchain/aiken/validators/proxy.ak` ✓ (units.jsonl); source-sha256 ✓ (verified on disk); license `MIT` ✓ (units.jsonl `license: MIT`; A8 clean — no GPL/AGPL); base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` ✓ (matches the campaign pin); date present (see O-1); lane present but wrong token → **F-3**; `reviewer: queued` ✓ correct for a round-1 artifact (ABA-24(1): filled only by the controller after ACCEPT; the reviewer-id suffix form applies only to artifacts through an earlier round — this one has none). A9 ✓ purpose stated, preserved, not swapped. SOURCE.md carries the same provenance set with all values matching (see O-2 for the absent lane field).

### 2.6 Parse evidence (blocking) — PASS

VERIFICATION.md (adabasic section) records: command `dune exec adabasic -- parse <artifact>` (via `_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`, baseline pin, date, and the first diagnostic line. My reproduction (exact command the ask names, run from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.abas:65:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to VERIFICATION.md:14 and to the coverage.jsonl `diagnostic` field. The executable was present and current enough to run — no stale-binary finding. The rejection is a pre-lock route artifact: line 65 is `TARGET PlutusV3`, the fixture's own sanctioned spelling (fixture `:2`), and at the base commit the route rejects the locked fixture itself (style guide "Parse route" paragraph) — exactly the A6 evidence-not-defect case. Per the ask: route rejection is recorded as evidence, not scored as a defect.

## 3. Checks run (this session, in order)

1. `shasum -a 256` on artifact + corpus source → both match expected values (ask, SOURCE.md, units.jsonl, coverage.jsonl).
2. Read artifact in full (86 lines) and source `proxy.ak` in full (281 lines); mapped every source arm/leg/conjunct to artifact text or LIMITATIONS entries.
3. Read SOURCE.md, LIMITATIONS.md, VERIFICATION.md (audited as claims; adabasic sections in scope, other languages' sections read only for shared provenance).
4. `_build/install/default/bin/adabasic parse <artifact>` from the repo root → exit 1, diagnostic identical to VERIFICATION.md (output quoted in §2.6).
5. Read REVIEW-RUBRIC.md in full; read `sections/adabasic.md` (ABA-01..ABA-24) in full; read locked fixture in full; `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` ✓ matches the style guide's stated hash.
6. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, tag-stripped text extraction via python3): verified the SELECT CASE / CASE ELSE / "never manufactures a branch" law, "USES VestingDatumV1 … a missing or ambiguous VestingDatum is a located error", "an unresolved type … rejects at the DIM statement", "one module name per line", apostrophe/REM comment law, `VestingDatumV1.VestingDatum` qualified export. (The style guide's paraphrase "unresolved or ambiguous names fail checking" is not verbatim in the HTML/ledger mirror; the substance is, as quoted.)
7. Precedent greps: USES/DIM spellings in pilots CU-005/017/019/041/112 and W1 CU-021/025/029/038/039/061 (all base-name AS types; CU-038 `AS ProxyDatum` on the same module); CASE-label and REJECT-message style in CU-005/017/019; header conventions in CU-001/CU-038 (lowercase keys, purpose values, date, lane tokens).
8. Ledger reads (read-only, no writes): `coverage.jsonl` CU-037 rows (all five languages; adabasic row: lane `w1-cu-037-adabasic`, sha matches, parse_exit 1, same diagnostic, `mechanical-gate-passed`), `units.jsonl` CC-0037 row (provenance fields), lane-token census (`uniq -c` over all ledger lanes vs all `.abas` header lanes).
9. File hygiene scans on the artifact: tabs (none), trailing whitespace (none), non-ASCII (none), line count (86), anchored live-code line numbers (64-86), negative pre-lock-form sweep (clean except the English word "REQUIRE" in comment line 47).
10. `git log` (read-only) for commit dates: W1 selection `d22c4a3d6` 2026-09-23 09:36 +0900, W1 authoring+gates `6697c680e` 2026-09-23 13:03 +0900, style-guide v1.1 `e7d9a30f7` (both W1 commits' ancestor).
11. Schema-registry search: no `*DatumV1` definition in `src/`, `test/`, `scripts/` (`*.ml/*.mli/*.json`) — including the fixture's own `VestingDatumV1` (see O-3).

## 4. What I did NOT check / could not verify

- **No build was run** (`dune build`/`make` forbidden by the ask); the prebuilt `_build/install/default/bin/adabasic` existed and ran, so no stale-executable finding arises. No other route (compile/eval) was exercised.
- **Corpus code was never executed**; no writes anywhere under the corpus root.
- **Other four language siblings** (`.cabol`, `.clog`, `.karda`, `.pascard`) are out of scope — separate reviewers; their VERIFICATION.md/coverage rows were read only as context for the shared unit provenance.
- **Schema-registry exports are unverifiable at the base commit** — no registry exists in the tree for any language's `*DatumV1` modules (including the fixture's). F-2 therefore rests on the authority's explicit export naming (`VestingDatumV1` → `VestingDatum`), the fixture, and unanimous precedent, not on a resolvable registry.
- **No compiled Aiken blueprint** was consulted for redeemer constructor tags; not needed — the locked surface binds no nominal redeemer schema (ABA-20 row 2), CASE labels are nominal (LD-A4), and the artifact's label spellings follow house convention.
- **The true translation date** (header `2026-09-22` vs controller records `2026-09-23`) is not decidable from repo evidence — see O-1; not graded as wrong header data.
- **Translator self-report**: not requested, not reconstructed (bias control, plan §9). Other w1-r1 reviewers' verdicts were not read (dossier formats only where needed); no coordination.
- I did not verify the upstream GitHub object for `cbc86fc5…` (no network fetch of the remote); provenance was verified against the pinned local corpus copy, whose hash matches all campaign records.

## 5. Observations (not findings)

- **O-1 (wave-wide, controller-owned):** header `date: 2026-09-22` vs SOURCE.md "Translation date: 2026-09-23" and coverage.jsonl `"date": "2026-09-23"`. Uniform across W1 (CU-038 identical; pilot CU-005 has 09-22 in both). Authoring landed in commit `6697c680e` at 2026-09-23 13:03 +0900; authoring may have occurred on 09-22 in the lane's calendar before the commit. Recommend the controller reconcile header vs SOURCE.md dates wave-wide.
- **O-2 (controller-owned):** SOURCE.md carries no explicit lane-id field (only "Provenance verified by lane: yes"), uniform across CU-001/CU-038. A1's lane-id requirement was judged on the artifact header (present; token corrected by F-3).
- **O-3:** `USES ProxyDatumV1` imports a module that does not yet exist in code — as is the case for every `*DatumV1` module including the fixture's own `VestingDatumV1` (registry is controller-owned, LIMITATIONS discloses it "was not consulted"). This is the campaign's pending-route status quo, not artifact-specific fabrication; A7 passes.
- **O-4:** header keys are lowercase-kebab (`unit-id:`) while ABA-02's illustrative block shows `Unit-ID:`-style keys. Universal campaign practice (pilot-accepted and all W1 artifacts; the controller's scripted A1 gate passed them, coverage.jsonl note "A1 tokens verified"), and ABA-02 states the keys are "campaign metadata convention … not language syntax" with the full A1 field set present (12/12). Judged convention, not a defect.

## 6. Disposition

- **Verdict: REVISE** — classes 1, 2, 5 each carry one blocking finding (rubric §2); classes 3, 4, 6 pass. Corrections are exact and mechanical: F-1 (five record/comment rewordings), F-2 (one line: `AS ProxyDatum`), F-3 (one line: lane token `w1-cu-037-adabasic`). Per rubric §4 the revise goes to a **new** worker lane with these notes attached; round budget 1 of 2 consumed.
- **a6_confirmed: false** this round. Prong (b) is met (failure reproduced byte-identical and logged in VERIFICATION.md, and the rejected line-65 form `TARGET PlutusV3` is fixture-sanctioned); prong (a) is not (F-2's `AS ProxyDatumV1` is an unsanctioned name reference). After F-1/F-2/F-3 are applied, a re-review can confirm A6 as accepted-pending-route: every remaining form is listed with its sanction in §2.2, and the route's rejection of those forms is the documented pre-lock behavior shared with the locked fixture itself.
- Controller recording note: on re-review ACCEPT, this artifact's disposition is **accepted-pending-route** (A5/A6), re-verified at the wave integration gate; the F-3 lane-token mismatch exists wave-wide and deserves one batch reconciliation decision rather than 24 independent revise rounds if the controller confirms the work orders dictated the cc tokens.

## 7. Hashes (this session)

```
65e7e3615626e5b602ddff0e759888c93fc524d0dbeb766beea77ed40c69b297  examples/…/CU-037-….abas (artifact under review)
5e48a45e893c52eb60b3981f3cbc75f3089615aad415b17c6095a085e6b3771a  …/cbc86fc5d5a2/upgradable-proxy/onchain/aiken/validators/proxy.ak (source)
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  test/family/locked_fc01/family_vesting_claim.abas (locked fixture)
```

Full set in `SHA256SUMS` alongside this file.
