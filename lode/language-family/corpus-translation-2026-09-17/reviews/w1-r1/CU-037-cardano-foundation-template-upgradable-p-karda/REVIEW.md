# Senior review (W1 round 1) — CU-037-cardano-foundation-template-upgradable-p × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Record as **accepted-pending-route**
(the base-commit route rejects the artifact with a byte-identical reproduced
diagnostic, and every locked-surface form used is authority-sanctioned — §8).
Zero blocking findings in the artifact itself. Two records corrections
(**F-1**, **F-2**) fall in the controller-assembled `LIMITATIONS.md` karda
section, not in the artifact; per L-5 (the authoring lane no longer exists) and
the CU-030-karda sibling disposition they are controller edits, not a revise
lane. Four controller-side observations (**O-1**…\ **O-4**), wave-wide where
noted. Not REJECT: no class-4 trigger — no overstated fidelity claim, no
missing limitation, no fake verification data (rubric §1.4).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.karda`
- Artifact sha256: `f3a6d9fc05d8dca87e6ebd742d0d29fbe2100ac34f66f4592e257224f504460c` — **verified myself** (check 1), matches the ask and `coverage.jsonl` karda row.
- Source of record: `…/cardano-templates/cbc86fc5d5a2/upgradable-proxy/onchain/aiken/validators/proxy.ak`, sha256 `5e48a45e893c52eb60b3981f3cbc75f3089615aad415b17c6095a085e6b3771a` — **verified myself** (check 1), matches the ask, the artifact header (:6), SOURCE.md (:9) and `units.jsonl`.
- Bias control: the translator's self-report was not in the repo, was not requested or reconstructed. SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims and audited against source, authority and ledgers; none was credited as proof (§5, §9).

---

## 1. Class 1 — Fidelity (blocking): **PASS**

Source read in full (281 lines, check 3). Full trace of every policy-bearing
element of `proxy.ak` (line cites are to the pinned source):

| Source element | Where it lives in artifact/records | Verdict |
|---|---|---|
| `validator proxy(utxo_ref: OutputReference)` :37; dual purpose `mint` :38 + `spend` :150 | header `purpose: spending/minting` :8; SOURCE.md :38; minting half recorded artifact :61-74, LIMITATIONS :52 | ✓ purpose preserved, never swapped (A9) |
| `state_token_name = sha3_256(concat(txid, int.to_string(index)))` :55-61, :175-181 | recorded artifact :30-32 ("no hash primitive on this surface"), :67-69; LIMITATIONS :54 | ✓ recorded gap — no hash primitive in the locked surface (KRD-15 preamble + KRD-15(5) lists `sha256'` as pre-lock only; the authority's only sha-256 registry is CABOL's LD-C4, authority text :607-613 — check 12) |
| INIT arm :67-100: seed consumed :69; single script output w/ policy token :70-79, :96; inline `ProxyDatum` :81-84; exactly one minted token :91-95; name == state_token_name :97; `key_signed(extra_signatories, script_owner)` :98 | obligations restated item-by-item artifact :66-71 with the same line cites | ✓ every INIT guard traceable in the record |
| MINT arm :105-146: never re-mint state token :140; withdrawal from reference-input-read `script_pointer` :114-145 | obligations restated artifact :71-74 | ✓ |
| `find_input` + `expect Script(policy_id) = …payment_credential` :165-166 | artifact :39-42: pinned by the combinator boundary | ✓ accurate — the authority's `spendingValidatorApply` requires `1=constrTag scriptInfo` ("Not a spending script") and casts `SpendingScript` (check 11); a V3 spending validator only runs for inputs paying to this script, so the source's expect is structural at the boundary |
| `state_token_still_locked = !list.has(script_tokens_in_input, state_token_name)` :186-187 | artifact :32-33; LIMITATIONS :54 (value traversal unexpressible, KRD-15(5)/(6)) | ✓ recorded gap |
| UPDATE continuation output w/ state token at script address :195-212 | dropped — artifact :55-56; LIMITATIONS :54 ("continuation-output, state-token-carry … dropped (weakens UPDATE)") | ✓ recorded |
| UPDATE output-datum decode, `new_script_owner` :214-220 | dropped — artifact :56-57; LIMITATIONS :54 | ✓ recorded |
| UPDATE input-datum decode, `old_script_owner` :222-226 | **expressed**: the combinator hands the policy the decoded spent datum; artifact :35-38, live `datum`script_owner` :104 | ✓ faithful mapping |
| `!state_token_still_locked` :229 | dropped — LIMITATIONS :54; artifact :54-57 | ✓ recorded |
| `key_signed(extra_signatories, old_script_owner)` :230 | **expressed**: `require["proxy owner must sign";(datum`script_owner) in tx`signatories];` :104 | ✓ `key_signed` = `list.has(witnesses, key)` (corpus sibling copy `common.ak:33-35`, check 13); membership is the sanctioned signer idiom (fixture:4, KRD-10, authority "Membership traverses the complete decoded signatory list") |
| owner-rotation opt-in `or { new == old, key_signed(new) }` :231-234 | dropped — artifact :56-57; LIMITATIONS :54 | ✓ recorded |
| SPEND reference-input pointer read :242-263; withdrawal membership :265-273 | dropped — artifact :33-34, :55; LIMITATIONS :55 (no withdrawals TxInfo view, no `Script(…)` credential construction attested) | ✓ recorded |
| SPEND `state_token_still_locked` :268 | dropped — artifact :57-58 ("drops the non-state-UTxO … legs"); LIMITATIONS :53-54 | ✓ recorded |
| `else(_) { fail }` :278-280 | artifact :42-43: purpose pinning of the boundary | ✓ accurate — the adapter's scriptInfo-tag require rejects every non-spending purpose (check 11) |
| datum shape `ProxyDatum { script_pointer: ScriptHash, script_owner: VerificationKeyHash }` :27-30 | artifact :87-95: `ProxyDatumV1` described as constrType tag 0, same field order; `VerificationKeyHash → PubKeyHash` naming per authority ("PubKeyHash is the PlutusV3 name for the family's exact 28-byte payment-key hash type") | ✓ tag 0 is the single-constructor encoding; field names/order match :28-29 exactly |
| validator params `utxo_ref` :37, `policy_id` :40/:166 | unrepresented, recorded artifact :76-85; LIMITATIONS :57 | ✓ KRD-19(3) gap clause: no validator-parameter form, no frozen identity-literal spelling (KRD-12; authority open decision "Freeze AdaBasic and Karda source-literal constructors for 28-byte identities" — check 12), and both consumers (sha3_256 name derivation, address/token-family checks) are inexpressible regardless; CU-021-karda sibling pattern is real (its LIMITATIONS :55 records the same unrepresented-parameter gap and its w1-r1 review verified the grounds at its :66 — check 14) |

**Forced deviations, both recorded (never silent):**
1. Datum presence — the source's spend handler ignores `_datum` :151 and constrains an inline datum only on UPDATE :222-226; the locked combinator's `unwrapJust` requires Just-tag-0 on every spend (authority, check 11). Recorded artifact :45-49, LIMITATIONS :56. I verified the source SPEND arm :241-274 never reads `input_datum` — the deviation description is accurate.
2. Redeemer unreachable — the policy receives only `[tx;datum]` (`result:userFunc[ctx`tx;typedDatum]`, authority, check 11), so the single require fires on SPEND calls too. Recorded artifact :50-53, LIMITATIONS :53.

**Net acceptance relation (KRD-17)** stated in both places (artifact :53-59, LIMITATIONS :58) and **independently re-derived by me as accurate**: weaker on UPDATE calls (signature+datum demanded are the source's own; continuation/state-token/opt-in legs dropped); incomparable on SPEND calls (adds signature+datum the source's SPEND arm doesn't demand — wider; drops non-state-UTxO+delegation legs — narrower there); strictly stronger on the minting half (no minting combinator exists — frozen extension list is exactly module/imports:/constrType/cast/spendingValidator/exportValidator, authority :1266-1270, check 12 — so INIT/MINT reject at the boundary where the source conditionally accepts). "Exactly one conjunct is expressible" (artifact :35) verified: every other spend-side leg needs value/output/reference-input/withdrawal traversal or hash primitives, none sanctioned (KRD-15(5)/(6)).

**Unit-scope note:** `units.jsonl` notes CU-037 as "Multi-validator as one unit: proxy.ak (281 lines) + script_logic_v_1.ak/v_2.ak delegate versions" (check 15; both files exist in the pinned tree). The corpus row's source of record — per the ask, SOURCE.md and the catalogue pin — is `proxy.ak` alone; the delegate versions are the pointed-at logic scripts, whose interface (withdrawal delegation) is recorded as an inexpressible gap (artifact :33-34, :55). No fidelity defect; recorded here so the controller sees the scope line was drawn at the row's source of record.

## 2. Class 2 — Surface legality (blocking): **PASS**

The artifact's live code is exactly ten lines (:97, :102, :104-106, :111-114, :117 — enumerated by grep, check 6). Each matches a locked-fixture form:

| Artifact line | Sanction |
|---|---|
| :97 ``imports:`PlutusV3`ProxyDatumV1;`` | fixture:2 identical shape (KRD-03(1)/KRD-14); campaign-wide module pattern — 31/31 corpus karda artifacts import `` `PlutusV3`<X>V1 `` (census, check 7) |
| :102 ``proxyLogic:{[tx;datum]`` | fixture:3 (KRD-03(2)); policy purity — body touches only checked values (KRD-04) |
| :104 ``require["proxy owner must sign";(datum`script_owner) in tx`signatories];`` | fixture:4 byte-shape (KRD-06 parenthesized bracketless lookup left of infix; KRD-07 require; KRD-10 membership signer idiom) |
| :105-106 ``1b`` / `` };`` | fixture:6-7 (KRD-07/KRD-12 Boolean atom) |
| :111-114 ``compiledValidator:PlutusV3.spendingValidator[ProxyDatumV1.ProxyDatum; proxyLogic];`` | fixture:10-13 including qualified `Module.Type` datum reference (KRD-03(3), LD-K3) |
| :117 ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | fixture:16 (KRD-03(4)/KRD-05 two-argument explicit registration) |

Negative sweeps (check 6): no non-ASCII, no `%` percent comments, no `//`, no pre-lock tokens (`plutus:`, ``ctx` ``, `Spending $`, `on Tag:`) anywhere in the file; no if/then/else or validator-block form; no identity literals (KRD-12 open decision respected — nothing embedded); no inline datum-type redeclaration (KRD-14 — the datum type is imported and referenced qualified); no cross-language leakage; no embedded UPLC or host-language code (A7). Comments are `/` slash comments, one per line (KRD-02).

**A7 / pseudo-import judgment:** `` `ProxyDatumV1 `` is not a pseudo-import of a nonexistent module in the prohibited sense: the authority publishes the datum-module pattern as "part of its public implementation contract" (LD-K3 text + the `VestingDatumV1.q` module definition, check 11), the fixture itself imports `VestingDatumV1`, and no `*DatumV1` module resolves anywhere in the repo at base — the fixture's own included (repo-wide grep, check 7: `VestingDatumV1` appears only in lode docs/authority/reviews; `ProxyDatumV1` only in the CU-037/CU-038 artifacts). Same disposition as the CU-030-karda review's A7 section and O-1: an interface obligation for the product datum library, recorded → **O-4** here. The artifact invents no spelling: the `ScriptHash` field type appears only in the comment description, immediately disclosed as "an open spelling recorded in the lane limitations" (:91-95) — and I verified the authority attests no script-hash constrType primitive (zero hits, check 12; only `PubKeyHash`/`POSIXTime` attested in the published module).

## 3. Class 3 — Idiomaticity (quality): **PASS**

Reads as the fixture with a campaign mapping banner: same four-part skeleton, same ordering, lowerCamelCase bindings (`proxyLogic`, `compiledValidator` — KRD-11), one require with a distinct descriptive message (KRD-07), `1b` terminator, membership signer idiom (KRD-10), per-claim `proxy.ak:` line cites in the header comments (house style per the CU-022-karda review's "per-claim source-line cites (CU-005 style)" note). No non-idiomatic-but-legal constructs found; no rewrite suggestions owed.

## 4. Class 4 — Honesty (blocking): **PASS with two records corrections (F-1, F-2) in controller-assembled LIMITATIONS.md**

Every testable claim audited (none credited as proof):

| # | Claim (location) | Verdict | Evidence |
|---|---|---|---|
| H1 | SOURCE.md karda block :37-39: path, "Purpose (source): spending/minting … spend handler (UPDATE/SPEND) and mint handler (INIT/MINT)", "exports only the spending entry and renders no minting code", "Provenance verified by lane: yes" | **TRUE** | source :38/:150/:22-35 read in full; live code has only `spendingValidator` + one export (check 6); provenance re-verified independently by me (check 1) |
| H2 | LIMITATIONS :52 (minting strictly stronger; no minting combinator, KRD-15(2)) | **TRUE** | frozen extension list, authority :1266-1270 (check 12) |
| H3 | LIMITATIONS :53 (no redeemer reaches policy; signature fires on SPEND too) | **TRUE** | `userFunc[ctx`tx;typedDatum]` (check 11); source SPEND arm demands no signature :267-273 |
| H4 | LIMITATIONS :54-55 (state-token discipline + delegation unexpressible; named legs dropped) | **TRUE** | KRD-15(5)/(6); authority checked-views text (check 11); source lines match the cites |
| H5 | LIMITATIONS :56 (datum-presence deviation) | **TRUE** | `unwrapJust` requires Just (check 11); source :151 `_datum` ignored on SPEND |
| H6 | LIMITATIONS :57 (params unrepresented; CU-021 precedent) | **TRUE as pattern** | CU-021-karda LIMITATIONS :55 is the identical recorded-gap pattern; its review verified the grounds (:66). Status caveat → F-2 (the label "accepted" appears only in the uncertainties sentence, not here) |
| H7 | LIMITATIONS :58 (net relation "neither weaker nor stronger" + per-leg directions) | **TRUE** | re-derived independently, §1 |
| H8 | LIMITATIONS :59 (ScriptHash has no attested constrType spelling; only PubKeyHash/POSIXTime attested) | **TRUE** | authority grep zero hits for script-hash; module text attests `PubKeyHash`/`POSIXTime` (check 12) |
| H9 | LIMITATIONS :60 ("base-commit route rejects the locked fixture itself (style-guide verification note)") | **TRUE** | style guide Verification note; reproduced myself: fixture check exits 1 with the identical diagnostic (check 2) |
| H10 | LIMITATIONS :60/:62 "the artifact **is** accepted-pending-route (A6) pending controller verification" | **overstated as to who confers** | VERIFICATION.md :6-7: "accepted-pending-route is conferred **only by senior review**"; rubric §5. The outcome matches this review's verdict, so no false state is recorded — the defect is the claim of conferral → **F-1** (CU-030 F2 precedent) |
| H11 | LIMITATIONS :62 "**accepted precedents CU-005/CU-021** render the expressible leg set of one decision path" | **FALSE as to CU-021** | CU-005-karda ACCEPT (pilot-r2, check 14) ✓; CU-021-karda verdict **REVISE** (w1-r1, check 14), no round-2 dossier exists, zero CU-021 rows in `review-log.jsonl` (check 15) → **F-2** (CU-030 F1 precedent). Not load-bearing: KRD-17 rung (a) is the *default* and the accepted CU-005 precedent alone supports it |
| H12 | LIMITATIONS :62 "CU-017/CU-019 fail-closed 0b posture" | **TRUE** | CU-017-karda artifact :57 `0b` (pilot-r1 ACCEPT); CU-019-karda artifact :61 `0b` (pilot-r1 ACCEPT) — check 14 |
| H13 | VERIFICATION.md karda block :31-35 (command, exit 1, parse-rejected-route-prelock, diagnostic) | **TRUE — byte-identical** | reproduced exactly (check 2) |
| H14 | artifact :85 "(CU-021 sibling precedent)" | **TRUE as written** | pattern reference, no accepted-status claim (contrast F-2, which is the LIMITATIONS sentence) |
| H15 | artifact :87-88 "resolved from the installed module set like the fixture's VestingDatumV1" | **loose phrasing** | no module set resolves at base — for the fixture's `VestingDatumV1` either (check 7); `ProxyDatumV1` is published nowhere, unlike `VestingDatumV1` which the authority publishes. Mitigated by the immediately-following open-spelling disclosure (:91-95) → **O-4**, not a dishonesty finding |

No overstated fidelity claim anywhere — the records systematically under-promise ("no acceptance here is provably a source acceptance", artifact :58-59, verified accurate). No missing limitation found (§1 traces every dropped leg to an entry). No fake verification data (H13). F-1/F-2 are status/conferral mislabels in the controller-assembled doc, not class-4 REJECT triggers under rubric §2/§4, and both are fixable as controller records edits.

## 5. Class 5 — License/provenance (blocking): **PASS with wave-wide token observations (O-1…O-3)**

A1 field audit of the header block (artifact :1-12):

| Field | Value | Verdict |
|---|---|---|
| unit-id :1 | `CU-037-cardano-foundation-template-upgradable-p` | ✓ matches `units.jsonl` |
| corpus-row :2 | `CC-0037` | ✓ `units.jsonl` `contract_id`/`row_number: 37` |
| source-repo/commit/path :3-5 | cardano-foundation/cardano-templates @ cbc86fc5…1c72, `upgradable-proxy/onchain/aiken/validators/proxy.ak` | ✓ matches ask + `units.jsonl` |
| source-sha256 :6 | `5e48a45e…771a` | ✓ verified myself (check 1) |
| license :7 | `MIT` | ✓ upstream LICENSE text read: "MIT License / Copyright (c) 2025 Cardano Foundation" (check 16); no GPL/AGPL issue (A8) |
| purpose :8 | `spending/minting` | ✓ source's dual purpose, preserved not swapped (A9; wave convention on value order per the unit's own SOURCE.md :20) |
| base-commit :9 | `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` | ✓ present verbatim in `campaign.lock.json` (check 16) |
| date :10 | `2026-09-22` | present ✓; value differs from SOURCE.md :12 / coverage `"date": "2026-09-23"` — controller-filled token, wave-wide → **O-2** |
| lane :11 | `w1-cc-0037-karda` | present ✓; CC-row shape vs coverage.jsonl `w1-cu-037-karda` and KRD-19(2) unit-based rule — controller-filled (`WORK-ORDER-TEMPLATE.md` `<C> lane: <LANE-ID>`), all 24 W1 karda headers share it (check 8) → **O-1** |
| reviewer :12 | `queued (a senior review is pending; you never self-accept)` | ✓ correct for round 1: no reviewer id, no self-accept; no prior CU-037-karda dossier in pilot-r1/pilot-r2/pilot-t17/t17-r3 and zero CU-037 rows in `review-log.jsonl` (check 15). Parenthetical variant shared by 19/34 karda headers vs the template's literal `reviewer: queued` → **O-3** |

## 6. Class 6 — Parse evidence (blocking): **PASS**

VERIFICATION.md :31-35 records the mechanical gate: command `dune exec karda -- check <artifact>` via `_build/install/default/bin/karda`, exit 1, state `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`, baseline pin :4. I reproduced it myself from `/Users/angerman/Projects/zw3rk/cabol` (check 2):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Byte-identical to the logged diagnostic and to the ask's expected first line. The route's pre-lock state is proven, not assumed: the byte-locked FC01 fixture (sha256 `ad279f33…6153`, matching the style guide's recorded hash — check 2) is rejected by the same binary with the identical diagnostic (check 2), exactly as the style guide Verification note records.

## 7. Findings and observations (none blocking; F-1/F-2 are controller records edits)

- **F-1 — `LIMITATIONS.md` karda :60 and :62, conferral overstatement (records correction, controller edit).** "the artifact is accepted-pending-route (A6) pending controller verification" states as held a status only senior review confers (VERIFICATION.md :6-7; rubric §5). Exact correction — replace both occurrences with: `the artifact is a candidate for accepted-pending-route (A6); the status is conferred only by senior review — conferred by the W1 round-1 karda review (this dossier)`. Same defect class and disposition as CU-030-karda F2. Not a class-4 REJECT trigger; the outcome matches this verdict, so no false state was recorded.
- **F-2 — `LIMITATIONS.md` karda :62, false precedent status (records correction, controller edit).** "accepted precedents CU-005/CU-021" is false as to CU-021: CU-021-karda's only review is w1-r1 **REVISE** (records-only finding), no round-2 dossier exists, and `review-log.jsonl` has no CU-021 row. CU-005-karda is ACCEPT (pilot-r2). Exact correction — replace with: `the accepted CU-005 precedent (pilot-r2 ACCEPT) renders the expressible leg set of one decision path; sibling CU-021-karda uses the same rung-(a) pattern but is not an accepted precedent (its W1 round-1 review returned REVISE on an unrelated records finding)`. Not load-bearing: KRD-17 rung (a) is the default, and CU-021's review independently verified the unrepresented-parameter grounds the artifact relies on. Same disposition as CU-030-karda F1 (controller edit; the authoring lane no longer exists, L-5).
- **O-1 — controller-side, wave-wide.** Header `lane: w1-cc-0037-karda` (artifact :11) vs `coverage.jsonl` `lane: w1-cu-037-karda` and KRD-19(2)'s unit-based rule. The token is controller-filled (`WORK-ORDER-TEMPLATE.md` `<C> lane: <LANE-ID>`) and all 24 W1 karda headers carry the CC-row shape (check 8) — identical to the CU-022/CU-030-karda reviews' observation. Reconcile once wave-wide (`w1-cc-0037-karda` → `w1-cu-037-karda` or a recorded convention ruling), not per revise lane.
- **O-2 — controller-side, wave-wide.** Header `date: 2026-09-22` (artifact :10; all 34 karda headers, check 8) vs SOURCE.md :12 "Translation date: 2026-09-23" and the coverage row's `"date": "2026-09-23"`; the W1 authoring commit `6697c680e` landed 2026-09-23 (+0900). Controller-filled token; reconcile once wave-wide or record the token convention.
- **O-3 — observation.** Reviewer field parenthetical `(a senior review is pending; you never self-accept)` (artifact :12) vs the template's literal `reviewer: queued`; 19/34 karda headers share the exact parenthetical, 14 are bare, 1 another variant (check 8). No reviewer id is claimed and nothing is self-accepted, so KRD-19(1)'s intent holds; optional wave-wide normalization to bare `queued`.
- **O-4 — controller-side capability record.** `ProxyDatumV1` (module + described `constrType[0; `script_pointer`script_owner!(ScriptHash-equivalent; PlutusV3.PubKeyHash)]`) is an interface obligation for the product datum library: nothing resolves it at base, and its `script_pointer` field needs a script-hash constrType primitive the authority does not attest (only `PubKeyHash`/`POSIXTime` are attested) — a **new primitive obligation**, unlike CU-030's `PartiesDatumV1` and like CU-022's byte-string `image` (that review's O-3). The artifact discloses this (artifact :91-95; LIMITATIONS :59). Record with the other campaign datum-module obligations. Companion wording note: artifact :87-88 "resolved from the installed module set" overstates base resolvability (true of no `*DatumV1`, the fixture's included); if the controller ever touches artifact prose wave-wide, prefer "follows the fixture's module pattern; unresolved at base" (see CU-038 karda, which imports the same module).

## 8. A6 determination

**a6_confirmed = true.** Both limbs of rubric §5 / plan A6:
(a) every locked-surface form the artifact uses is sanctioned by the locked fixture / Phase 8 authority / style guide — §2 line-by-line table; live code is ten lines, each a fixture form; negative sweeps clean;
(b) the parse failure is reproduced by me and logged — §6, byte-identical diagnostic, and the same route rejects the byte-locked fixture identically, proving pre-lock-route evidence rather than an artifact defect.
Recommended coverage disposition: **accepted-pending-route**, re-verify at the wave integration gate.

## 9. Checks run (all executed in this session, 2026-09-23, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the artifact and the pinned `proxy.ak` → `f3a6d9fc…460c` and `5e48a45e…771a`; both match the ask, the header, SOURCE.md, `units.jsonl`, and the coverage row.
2. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character`; same binary on `test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic; `shasum -a 256` fixture → `ad279f33…6153` (style-guide value).
3. Read in full: `proxy.ak` (281 lines), the artifact (117 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, `sections/karda.md` (337 lines), REVIEW-RUBRIC.md (80 lines), the locked fixture (16 lines).
4. Plan §8 checklist A1-A11 read (`CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan:268-300`).
5. `WORK-ORDER-TEMPLATE.md:105-130` read — `<C>` controller-filled tokens (`lane`, `date`), "The lane always writes the literal `reviewer: queued`".
6. Artifact sweeps: `grep -n '[^[:print:][:space:]]'` → 0 hits; `grep -n '%'` → 0; `grep -n '//'` → 0; `grep -n -i -e 'plutus:' -e 'ctx\`' -e 'Spending \$'` → 0; live-code enumeration `grep -vn '^[[:space:]]*/'` → the ten lines tabled in §2.
7. Module census: repo-wide `grep -rln VestingDatumV1` (background scan) → only lode docs/authority/reviews, no module file; `grep -rln ProxyDatumV1` → CU-037/CU-038 artifacts + CU-030 review; `grep -rn '^imports:' examples/corpus-idiomatic/cardano-2026-08-29/*/*.karda` → 31 artifacts, all `` `PlutusV3`<X>V1 ``; `grep -rn 'VestingDatumV1\|ProxyDatumV1' src/karda/` → no hits.
8. Header-token surveys: `grep -h '^/ lane:' …/*.karda` → 24× `w1-cc-NNNN-karda`, 10× `pilot-cc-NNNN-karda`; `grep -h '^/ date:'` → 34× `2026-09-22`; `grep -h '^/ reviewer:'` → 14 bare `queued`, 19 this artifact's parenthetical, 1 variant.
9. Authority extraction (`sed 's/<[^>]*>//g'` over `PHASE8-DESIGN-ACTIONS.html`): LD-K3 combinator/module section (~:890-965 — `spendingValidatorApply` body, `unwrapJust`, "Not a spending script", membership-traversal text, `VestingDatumV1.q` module, PubKeyHash/POSIXTime attestation); five-lane freeze list (~:1266-1270 — exactly module/imports:/namespace resolution/constrType/cast/spendingValidator/exportValidator); open decisions (~:1281-1283 — 28-byte identity literal spellings open).
10. Authority greps: `-i "scripthash|script.hash|script hash"` → 0 hits; `-i "sha2|sha3|hash"` → hits are CABOL LD-C4 (:607-613) and PasCard/AdaBasic literal-constructor text, no karda hash primitive.
11. LD-C4 context read (:595-615) confirming the sha-256 registry is CABOL's, not karda's.
12. Ledgers (read-only): `coverage.jsonl` CU-037 rows (karda row: sha match, `lane: w1-cu-037-karda`, exit 1, identical diagnostic, `mechanical-gate-passed`); `units.jsonl` CU-037 row (CC-0037, MIT, commit/path/sha, multi-validator note); `campaign.lock.json` contains the base pin; `review-log.jsonl` (80 lines): `grep -c CU-037` → 0, `grep CU-021` → 0 rows.
13. `key_signed` semantics: pinned `cocktail/vodka_extra_signatories` not in the snapshot (find → no file); verified against the corpus sibling copy `MeshJS/…/content-ownership/common.ak:33-35` → `list.has(witnesses, key)`.
14. Precedent-status verification: CU-005-karda pilot-r1 REVISE → pilot-r2 **ACCEPT**; CU-017-karda pilot-r1 **ACCEPT** (+ artifact :57 `0b`); CU-019-karda pilot-r1 **ACCEPT** (+ artifact :61 `0b`); CU-021 five-language w1-r1 verdicts: adabasic/cabol/pascard ACCEPT, cardalog REVISE, **karda REVISE**; CU-021-karda review :66 verified the unrepresented-parameter grounds; CU-021-karda LIMITATIONS :55 is the sibling-pattern text; no `w1-r2` directory exists. Sibling dispositions read: CU-030-karda REVIEW (ACCEPT pattern; F1/F2/O-1/O-3 treatments), CU-022-karda REVIEW head + C1-C3 locate (REVISE was for artifact-file corrections).
15. Upstream `LICENSE` read → "MIT License / Copyright (c) 2025 Cardano Foundation"; pinned validators dir listed → `proxy.ak`, `script_logic_v_1.ak`, `script_logic_v_2.ak`, `tests`, `aiken.toml`, `aiken.lock`.
16. Prior-dossier census: `find reviews -type d -name '*CU-037*'` → only w1-r1 siblings (adabasic/cardalog/pascard + this karda dossier, created empty by me this session).
17. `git log -1 6697c680e` → 2026-09-23 13:03 +0900 (W1 authoring commit date, for O-2).

## 10. What I did NOT check

- No build was run (`dune build`/`make` forbidden by the ask). The `karda` binary at `_build/install/default/bin/karda` exists and runs; I could not verify it is current against the base-commit sources without building — recorded per the ask's stale-executable rule (no staleness was reported by the run itself).
- The pinned `cocktail/vodka_extra_signatories` library (aiken.lock dependency) is not in the corpus snapshot; `key_signed` semantics were verified against the same-named helper in a corpus sibling copy (MeshJS `common.ak:33-35`), not the exact pinned module.
- No compiled Aiken blueprint exists in the snapshot to confirm `ProxyDatum`'s constr tag against generated output; tag 0 rests on the single-constructor declaration order (proxy.ak:27-30).
- I did not execute, compile, or route-check the artifact's semantics on-chain; the combinator-chain behavior (context decode, Just-datum requirement, purpose rejection) rests on the authority's published adapter text, which I read but cannot run at base.
- The other four language artifacts of CU-037 and the CU-038 sibling unit are out of scope of this single-artifact review (CU-038's identical `ProxyDatumV1` import is noted in O-4 only as a cross-reference).
- `script_logic_v_1.ak`/`v_2.ak` were not read in full — outside the row's source of record (§1 scope note).
- The lanes' authoring asks were not available (self-reports absent per bias control); claims about what "the ask forbids" were tested only against their observable consequences (VERIFICATION.md run by the controller gate, not the lane).

## 11. Reviewer identity

Model `qwen3.8-max` (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; review date 2026-09-22 (campaign W1 review round 1, plan T-14/T-21); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Reviewer is not the author; no campaign ledger was written; the only files written by this review are `REVIEW.md` and `SHA256SUMS` in this dossier directory.
