# REVIEW — CU-037-cardano-foundation-template-upgradable-p × adabasic (W1 round 2, FINAL)

**Verdict: ACCEPT** (all three round-1 blocking corrections applied exactly; zero findings across the six classes)
**a6_confirmed: true** (prong (a): every locked-surface form the artifact uses is fixture/authority-sanctioned — §2.2; prong (b): parse failure reproduced byte-identical this session and logged in VERIFICATION.md — §2.6). Controller disposition: **accepted-pending-route** (A5/A6).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.abas`
- Artifact sha256 (verified this session): `5746e59c07fb0c3811759f08d50fa840e6d3fa6333fe2e43b90d506499b525c5` — matches the ask and the `coverage.jsonl` row (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, `artifact_sha256`).
- Round-1 pinned bytes (`git show 6697c680e:…abas`, hash recomputed this session): `65e7e3615626e5b602ddff0e759888c93fc524d0dbeb766beea77ed40c69b297` — matches the round-1 dossier's pin.
- Source of record (read in full this session, 281 lines): `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/upgradable-proxy/onchain/aiken/validators/proxy.ak`
- Source sha256 (verified this session): `5e48a45e893c52eb60b3981f3cbc75f3089615aad415b17c6095a085e6b3771a` — matches the ask, header line 6, `SOURCE.md:9`, and `units.jsonl` (CC-0037).
- Corpus row: CC-0037, Cardano Foundation template — Upgradable proxy (Aiken), Architecture pattern, MIT.

## Reviewer identity

Model GLM-5.3-Flash (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the session model), fresh context; interim review provider per the user's 2026-09-23 directive while the qwen3.8-max quota is exhausted (resets 2026-10-04). Review date 2026-09-22 (campaign calendar; host date 2026-09-24); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 RE-REVIEW round 2 (plan T-21/L-5, final revise round) after controller-applied round-1 corrections (commit `fccd5ef18`). Reviewer is not the author and did not apply the corrections. The translator's self-report was not requested and not reconstructed; `SOURCE.md`/`LIMITATIONS.md` (controller-assembled) were audited as claims and credited as nothing. Reviewer writes were confined to this dossier (`REVIEW.md`, `SHA256SUMS`); no ledger, src/, test/, examples/, or corpus-root file was modified.

**Dossier provenance note (superseded prior round-2 dossier):** this dossier already contained a round-2 `REVIEW.md`/`SHA256SUMS` authored by **qwen3.8-max** (host mtime 2026-09-23 23:45, from the earlier round-2 run that was stopped mid-flight at quota exhaustion; the directory survey this session shows 45 of 50 w1-r2 dossiers from that run, with GLM interim reviews landing for the remainder). Per this review ask — which names this dossier and GLM-5.3-Flash as the reviewer identity — those files were replaced by this GLM-authored review. For honesty: the six-class analysis and verdict below were completed and drafted **before** the pre-existing file was discovered; its first 40 lines (verdict header ACCEPT, a6_confirmed true, reviewer qwen3.8-max) were then read, and a w1-r2 directory survey (file listing + reviewer-identity grep) was run to establish the campaign pattern. No claim, check, or evidence was taken from the pre-existing dossier; every fact below was established first-hand this session, as the check list in §3 records.

---

## 1. Round-1 corrections — each verified applied exactly

Diffed the revised artifact against the round-1 pinned bytes (`git diff 6697c680e HEAD -- <artifact>`); the diff is confined to exactly the prescribed hunks (artifact grew 86 → 88 lines; live-code anchors shift +2). `git status --porcelain` on the unit directory is clean — the revision is committed (`fccd5ef18`).

### F-1 (class 1) — UPDATE-leg record misattribution — APPLIED, all five locations

| Round-1 prescription | Where | Verified this session |
|---|---|---|
| line 39 → `'   token; at least one continuing output at the proxy address` | artifact 39 | ✓ verbatim (git diff hunk) |
| lines 40-41 → `'   carrying it too, with an inline ProxyDatum whose pointer is` / `'   free to rotate (both decodes bind script_pointer unused);` | artifact 40-41 | ✓ verbatim |
| lines 43-44 → `'   and outputs, output-datum inspection (new owner; the pointer` / `'   is unconstrained — rotating it is the arm's purpose),` | artifact 44-45 | ✓ verbatim except em-dash rendered ASCII `--` (house pure-ASCII convention — LC_ALL=C non-ASCII scan clean, as in round 1; the round-1 correction explicitly allowed equivalent faithful wording) |
| lines 74-75 → `' Mirrors the source's UPDATE rotation arm: state-token` / `' continuity, old-owner signature, new-owner opt-in.` | artifact 76-77 | ✓ verbatim (comment block only; the REJECT policy code is untouched) |
| `LIMITATIONS.md` line 11: `output-datum new-owner read (the source imposes no pointer-equality leg — UPDATE rotates the pointer; proxy.ak:217-226 binds script_pointer unused in both decodes)` | LIMITATIONS.md:11 | ✓ verbatim |

Corrected text checked against the source (read in full): UPDATE finds a continuing output via `expect Some(script_output) = list.find(outputs, …)` (proxy.ak:195-212) — ≥1, no uniqueness leg (the `list.length(…) == 1` check exists only in mint INIT, proxy.ak:96); both datum decodes bind `script_pointer: _script_pointer` unused (proxy.ak:217-220, 222-226); the conjunct list (proxy.ak:228-235) is `!state_token_still_locked`, `key_signed(…, old_script_owner)`, `or { new == old, key_signed(…, new_script_owner) }` — no pointer comparison; rotation is the arm's stated purpose (source comment proxy.ak:190-193). The record now describes the source accurately.

### F-2 (class 2) — `AS ProxyDatumV1` → `AS ProxyDatum` — APPLIED

Artifact line 72 now reads `    DIM ProxyState AS ProxyDatum = Ctx.Datum` (git diff hunk, exact). Sanction re-verified first-hand: locked fixture `test/family/locked_fc01/family_vesting_claim.abas:3,7` (`USES VestingDatumV1` + `DIM ClaimDatum AS VestingDatum = Ctx.Datum`; sha256 `964b9604…` re-verified, matches the style guide); Phase 8 authority text extracted this session: "USES VestingDatumV1 resolves that module and makes its exported names available; a missing or ambiguous VestingDatum is a located error" and "an unresolved type … rejects at the DIM statement". Sibling precedent re-spot-checked: CU-038 `:82 DIM ProxyState AS ProxyDatum` (same `ProxyDatumV1` module), CU-030 `:85 AS PartiesDatum`, CU-031 `:75 AS FundsDatum` — the artifact is no longer the outlier.

### F-3 (class 5) — lane token — APPLIED

Artifact line 11 now reads `' lane: w1-cu-037-adabasic` (git diff hunk, exact) — unit-based per ABA-24(2), and now matches `coverage.jsonl` (`"lane": "w1-cu-037-adabasic"`, read this session).

## 2. Class scores (re-scored, round 2)

### 2.1 Fidelity (blocking) — PASS

- **Purpose never swapped (A9):** source is dual-purpose (`mint(` proxy.ak:38, `spend(` proxy.ak:150 — verified by reading the file in full); header line 8 `purpose: spending/minting`; only the spending boundary rendered (ABA-20 row 1: only `SPENDING CONTEXT` sanctioned); dropped mint half recorded at header 29-34, LIMITATIONS:9 (with the `proxy.ak:38-148` span — verified: the mint handler spans lines 38-148), SOURCE.md adabasic section. Judged on the recording, which is explicit and located.
- **UPDATE legs:** state token in spent input (proxy.ak:186-187, 229), ≥1 continuing output at the proxy address (195-212), inline-datum decodes (216, 222), old-owner signature (230), new-owner opt-in disjunction (231-234) — each enumerated in header 38-51 and LIMITATIONS:11, now with the F-1-corrected, source-accurate descriptions. Inexpressible legs (token inspection on inputs/outputs, output-datum read beyond the boundary DIM, disjunction — ABA-20 rows: value/payment predicates, output scan, boolean AND/OR) each recorded.
- **SPEND legs:** non-state UTxO (proxy.ak:268), reference-input datum read (242-263), withdrawal-from-pointed-script (265-273) — header 52-58, LIMITATIONS:12; all inexpressible, recorded.
- `else(_) { fail }` (proxy.ak:278-280) → `CASE ELSE REJECT "unsupported redeemer"` (artifact 83-85; comment cites the source arm).
- **State-token derivation** `sha3_256(concat(tx_id, int.to_string(index)))` (proxy.ak:55-61, 175-181): inexpressible (ABA-20 crypto/concat rows); recorded (header 16-17, LIMITATIONS:16).
- **Seed parameter `utxo_ref` (proxy.ak:37) not relocated:** correct application of ABA-24(3)'s exception ("where datum relocation would change the policy, record the gap … don't invent a `CONST` spelling"); recorded (header 31-34, LIMITATIONS:13). No fabricated key hash (FAM-2/ABA-16).
- **Posture (ABA-22):** reject-all at rung (b) — correct rung; accepting on the one expressible conjunct (old-owner signature) would authorize unverified pointer rotations; reasoned in artifact 47-51 and LIMITATIONS:14. Net acceptance relation stated and accurate (LIMITATIONS:10): "the artifact is stronger — it accepts nothing; the source accepts owner-signed state-UTxO pointer rotations (UPDATE) and delegated non-state spends (SPEND)." One REJECT message per inexpressible leg + CASE ELSE — the CU-017 ladder ABA-22 names as DO.
- **DIM-vs-`_datum` strengthening disclosed:** source spend entry takes `_datum: Option<Data>` and ignores it (proxy.ak:151), reading the datum back (165-168); the typed DIM rejects missing/malformed datums pre-dispatch — disclosed (header 60-64, LIMITATIONS:15); net relation unaffected (nothing is accepted).
- `proxy.ak:165-166` (find_input + payment-credential expect): unchanged from round 1 — boundary-tautological plumbing under `SPENDING CONTEXT`, feeds recorded legs, subsumed by the reject-all net relation.

### 2.2 Surface legality (blocking) — PASS

Form-by-form sweep of live code (lines 66-88), every sanction re-verified this session:

| Form | Sanction |
|---|---|
| `CONTRACT FamilyUpgradableProxy` … `END CONTRACT` (66, 88) | fixture :1,15; ABA-01/ABA-17 |
| `TARGET PlutusV3` (67) | fixture :2; ABA-03 (the authority's own locked contract shows the same spelling) |
| `USES ProxyDatumV1` (68, one module, one line) | fixture :3; ABA-03; authority "one module name per line" (extracted verbatim this session) |
| `VALIDATOR Proxy` + `    SPENDING CONTEXT Ctx` (70-71) | fixture :5-6; ABA-04 |
| `    DIM ProxyState AS ProxyDatum = Ctx.Datum` (72) | fixture :7 pattern (module exports the base name; authority "missing or ambiguous VestingDatum is a located error"); F-2 corrected; CU-038/030/031 precedent |
| `SELECT CASE REDEEMER` / `CASE Update` / `CASE Spend` / `CASE ELSE` / `END SELECT` (74-86) | ABA-12/LD-A4 supplemental form — authority extracted verbatim: "SELECT CASE keeps an explicit CASE ELSE when totality requires it. The compiler never manufactures a branch."; bare `REDEEMER` only (ABA-20 row 2 compliant) |
| `REJECT "…"` ×3, quoted messages, no numeric codes (78, 82, 85) | ABA-06; LD-A4 example (`"unsupported redeemer"` is verbatim the authority's CASE ELSE message) |
| every path terminates explicitly; no fall-off | ABA-05/LD-A4; reject-all posture per ABA-22 |

Negative sweep (`grep -nE 'WITH|MATCH|WHEN |TRANSACTION_|CONST |FOR EACH|WHILE|FUNCTION |LET |PARAMETER|REQUIRE.*ELSE|REJECT [0-9]| \*>|Cardano\.PlutusV3|END WITH|GOTO|DATA TAG'`): clean; the only `REQUIRE` occurrence is the English word in comment line 49. Hygiene: no non-ASCII (LC_ALL=C), no tabs (`grep -c "$(printf '\t')"` → 0), no trailing whitespace, final byte `0a`, 88 newline-terminated lines, four-space indent per level (ABA-18), keywords UPPERCASE.

### 2.3 Idiomaticity (quality) — PASS

Same finding-free profile as round 1: CU-017-style per-leg `REJECT "… cannot be verified"` ladder + `"unsupported redeemer"` (ABA-22 DO); PascalCase CASE labels for SCREAMING_CASE source variants (ABA-17; CU-005/CU-017 precedent); `<X>State` typed local (CU-038 `:82`, same spelling); 12-key lowercase provenance banner; CASE-arm order mirrors the source's `when` arm order (UPDATE then SPEND, proxy.ak:194, 241). The revision introduced no new construct.

### 2.4 Honesty (blocking) — PASS

Every testable claim audited against reality; none credited as proof:

| Claim | Test this session | Result |
|---|---|---|
| source sha256 (SOURCE.md:9, header:6) | `shasum -a 256` on the corpus file | ✓ `5e48a45e…` exact |
| "mint arm at proxy.ak:38, spend arm at :150" (SOURCE.md:20) | read source in full | ✓ |
| "INIT/MINT arms, proxy.ak:38-148" (LIMITATIONS:9); "proxy.ak (281 lines)" (units.jsonl) | read source | ✓ |
| UPDATE record (LIMITATIONS:11, post-F-1) | read source 195-235 | ✓ accurate |
| net relation "stronger — accepts nothing" (LIMITATIONS:10) | artifact: no ACCEPT, no live REQUIRE; all 3 branches REJECT | ✓ accurate |
| "header token order 12/12" (LIMITATIONS:17) | counted header keys, artifact lines 1-12 | ✓ 12 |
| CU-001 sibling `purpose: spending/minting` (LIMITATIONS:19) | `sed -n '8p'` CU-001 header | ✓ |
| module-name convention (CU-017 `EscrowDatumV1`, CU-019 `FactoryDatumV1`) (LIMITATIONS:19) | grep `USES` both files | ✓ |
| "Reviewer left 'queued'; … never self-accepted" (LIMITATIONS:19) | header line 12 + wave census: all 34 `.abas` headers read `queued` | ✓ |
| VERIFICATION.md adabasic (exit 1, `parse-rejected-route-prelock`, 67:1 diagnostic) | reproduced byte-identical (§2.6) | ✓ not faked; regenerated post-revise (VERIFICATION.md:3) |
| lane token (header:11) | coverage.jsonl row | ✓ `w1-cu-037-adabasic` |
| cardalog LIMITATIONS:48 note "corrected in W1 revise round 1 … lane shape" | consistent with the adabasic revision observed in git | ✓ coherent |

No overstated fidelity claim, no missing limitation, no fabricated datum. The round-1 F-1 defect was record text scored class 1; it is now correct.

### 2.5 License/provenance (blocking) — PASS

A1 field audit (artifact lines 1-12) against the `units.jsonl` CC-0037 row (full row dumped this session): unit-id ✓; corpus-row `CC-0037` ✓; source-repo `cardano-foundation/cardano-templates` ✓; source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓; source-path `upgradable-proxy/onchain/aiken/validators/proxy.ak` ✓; source-sha256 ✓ (verified on disk); license `MIT` ✓ (A8 clean); base-commit ✓ (matches the campaign pin); date present (round-1 O-1 wave-wide header-vs-SOURCE.md date observation stands, controller-owned, not graded); lane `w1-cu-037-adabasic` ✓ post-F-3, matches coverage.jsonl.

**Reviewer field:** `reviewer: queued` (line 12) is correct at this stage. ABA-24(1) (style guide read in full this session): the key "is written `queued` by lanes and filled ONLY by the controller, per A11/A12, after ACCEPT … never self-fill." No ACCEPT has occurred (round 1 was REVISE; the round-1 exact corrections did not touch the reviewer field; the wave census shows 34/34 `queued`). The reviewer-id fill is the controller's post-ACCEPT action, not a revise-round change — so `queued` (not queued-plus-reviewer-id) is the correct value for this artifact now.

### 2.6 Parse evidence (blocking) — PASS

VERIFICATION.md (adabasic section, regenerated after the revise round per its header) records: command `dune exec adabasic -- parse <artifact>` (via `_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`, baseline pin, date, and the first diagnostic. My reproduction (the exact command the ask names, run from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.abas:67:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to VERIFICATION.md:14 and to the coverage.jsonl `diagnostic` field; the binary existed and ran (no stale-executable finding). Line 67 is `TARGET PlutusV3` — the fixture's own sanctioned spelling — so the rejection is the documented pre-lock route behavior shared with the locked fixture itself: evidence, not a defect (style guide "Parse route" paragraph). The +2 line shift (65:1 → 67:1) is exactly the F-1 comment growth, confirming the gate was re-run on the revised bytes.

## 3. Checks run (this session, in order)

1. `shasum -a 256` on the revised artifact, the corpus source, and the locked fixture → all match expected values (ask, header, SOURCE.md, units.jsonl, style guide).
2. `git show 6697c680e:<artifact> | shasum -a 256` → round-1 pin `65e7e361…` recovered; `git diff 6697c680e HEAD -- <artifact>` → diff confined to the F-1/F-2/F-3 hunks; `git status --porcelain` on the unit dir → clean (revision committed, `fccd5ef18`).
3. Read the revised artifact in full (88 lines), `proxy.ak` in full (281 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md; mapped every source arm/leg/conjunct to artifact text or LIMITATIONS entries.
4. `_build/install/default/bin/adabasic parse <artifact>` from the repo root → exit 1, diagnostic byte-identical to VERIFICATION.md:14 and coverage.jsonl (output quoted in §2.6).
5. Read REVIEW-RUBRIC.md and `sections/adabasic.md` (ABA-01..ABA-24 incl. v1.1) in full.
6. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, python3 tag-strip extraction): verified verbatim the locked-contract spelling (`USES VestingDatumV1` + `DIM … AS VestingDatum`), the export-naming sentence, "an unresolved type … rejects at the DIM statement", "one module name per line", apostrophe/REM comment law, "SELECT CASE keeps an explicit CASE ELSE … The compiler never manufactures a branch."
7. Sibling greps: CU-038 `:82 DIM ProxyState AS ProxyDatum`, CU-030 `:85`, CU-031 `:75`; CU-001 `:8` purpose; CU-017/CU-019 `USES` module names.
8. Ledger reads (read-only): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-037 adabasic row (sha = revised bytes, lane `w1-cu-037-adabasic`, parse_exit 1, same diagnostic, `mechanical-gate-passed`, `revision: w1-r1-revise`); `units.jsonl` CC-0037 full row (all provenance fields).
9. Hygiene scans on the artifact: LC_ALL=C non-ASCII (none), tabs (0), trailing whitespace (none), final byte `0a`, line count 88, negative pre-lock-form sweep (clean; only the English word "REQUIRE" in comment line 49).
10. Wave census: `grep -r "^' reviewer:" examples/corpus-idiomatic --include='*.abas'` → 34/34 `queued` (ABA-24(1) judgment basis).
11. w1-r2 directory survey (file listing + reviewer-identity grep across existing `REVIEW.md` headers) — run solely to establish the dossier-provenance situation described in the identity note; no other unit's findings were read.

## 4. What I did NOT check / could not verify

- **No build was run** (`dune build`/`make` forbidden by the ask); the prebuilt `_build/install/default/bin/adabasic` existed and ran. No other route (compile/eval) was exercised.
- **Corpus code was never executed**; no writes anywhere under the corpus root; no campaign ledger was modified.
- **Other four language siblings** (`.cabol`, `.clog`, `.karda`, `.pascard`) are out of scope — separate round-2 reviewers.
- **Schema-registry exports remain unverifiable at the base commit** — no registry exists for `ProxyDatumV1` (or the fixture's own `VestingDatumV1`); unchanged round-1 status quo, disclosed in LIMITATIONS:19. F-2's corrected spelling rests on the fixture, the authority's explicit export-naming sentence, and sibling precedent, all re-verified first-hand.
- **The upstream GitHub object** for `cbc86fc5…` was not fetched (no network claim); provenance verified against the pinned local corpus copy, whose hash matches all campaign records.
- **Header date 2026-09-22 vs SOURCE.md/coverage 2026-09-23**: not decidable from repo evidence (round-1 O-1, wave-wide, controller-owned); not graded.
- **The pre-existing qwen3.8-max round-2 dossier** that occupied this path: only its first 40 lines were read, after my verdict was formed and drafted (see the identity note); its body was not adopted, its checks were not re-run or credited, and the file was not preserved (replaced per the ask; provenance recorded here). No other w1-r2 dossier body was read; no coordination with other reviewers.
- **Translator self-report**: not requested, not reconstructed (bias control, plan §9).

## 5. Disposition

- **Verdict: ACCEPT** — all round-1 corrections applied exactly (§1); all six classes pass with zero findings (§2). Final round; the ≤2-revise-rounds law is satisfied (1 of 2 rounds consumed, correction successful).
- **a6_confirmed: true** — prong (a): every locked-surface form the artifact uses carries a fixture/authority sanction (§2.2 table); prong (b): the parse failure is reproduced byte-identical this session and logged in VERIFICATION.md (§2.6), and the rejected line (`TARGET PlutusV3`, artifact 67) is fixture-sanctioned. Controller records **accepted-pending-route** (A5/A6), re-verified at the wave integration gate; per ABA-24(1) the controller may now fill the header `Reviewer:` field at acceptance.

## 6. Hashes (this session)

Full set in `SHA256SUMS` alongside this file. Key values:

```
5746e59c07fb0c3811759f08d50fa840e6d3fa6333fe2e43b90d506499b525c5  artifact (revised, under review)
65e7e3615626e5b602ddff0e759888c93fc524d0dbeb766beea77ed40c69b297  artifact (round-1 bytes, git 6697c680e)
5e48a45e893c52eb60b3981f3cbc75f3089615aad415b17c6095a085e6b3771a  proxy.ak (corpus source)
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  locked fixture
```
