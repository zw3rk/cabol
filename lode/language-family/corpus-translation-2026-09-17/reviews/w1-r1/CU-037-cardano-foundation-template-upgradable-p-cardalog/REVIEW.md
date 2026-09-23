# REVIEW — CU-037-cardano-foundation-template-upgradable-p × cardalog — W1 round 1

**verdict: REVISE** (one blocking class-5 finding; exact correction below)
**a6_confirmed: true** (every locked-surface form authority-sanctioned; parse failure reproduced and logged)
**Disposition after correction:** `accepted-pending-route` (A6 satisfied; pre-lock route rejects the locked `module/2` export-list form by design — never weaken the artifact to satisfy it, rubric §5).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Review date: 2026-09-22 (as assigned by the review ask; commands executed in this session).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (resolved via `git log -1` — exists, dated 2026-09-18 20:58:26 +0900).
- Role law: reviewer ≠ author; translator self-report not in repo, not requested, not reconstructed. SOURCE.md/LIMITATIONS.md treated as controller-assembled claims — every testable claim audited below, none credited as proof.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes; verdict law §2; A6 caveat §5).

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.clog`
- sha256 recomputed this session: `6deb0b5073389db6d6deef69561f2352070f53e98f2bbc8aa88473f925420634` — **matches** the ask and coverage.jsonl.
- Corpus source of record: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/upgradable-proxy/onchain/aiken/validators/proxy.ak`, sha256 recomputed: `5e48a45e893c52eb60b3981f3cbc75f3089615aad415b17c6095a085e6b3771a` — **matches** the expected value, the artifact header (`.clog:6`), and SOURCE.md:9. Read in full (281 lines).

---

## Findings

### R1-F1 (class 5, license/provenance — BLOCKING; the sole finding)

**Header lane token contradicts the campaign ledger and CLG-19.2.**

- Artifact `.clog:11`: `% lane: w1-cc-0037-cardalog`.
- Campaign ledger `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, CU-037 cardalog row (read-only): `"lane": "w1-cu-037-cardalog"`. All 120 W1 coverage rows carry unit-based `w1-cu-NNN-<lang>` ids (`grep -c '"lane": "w1-cu-' coverage.jsonl` → 120).
- Style authority `sections/cardalog.md` CLG-19.2 (v1.1, committed in `e7d9a30f7` before W1 selection/authoring `d22c4a3d6`/`6697c680e`): "Lane ids are unit-based, `wave-<unit-slug>-cardalog`, **matching coverage.jsonl**; the pilot's CC-row-based `pilot-cc-NNNN-cardalog` header ids are retired (S-9)." The artifact's token is CC-row-based (`cc-0037`) — the retired shape — and does not match the ledger.
- Rubric class 5: "missing or **wrong** header data → REVISE"; ACCEPT requires zero findings in all six classes (§2).
- Mitigating context (does not cancel the finding): LIMITATIONS.md:48 discloses the deviation ("The header lane token w1-cc-0037-cardalog follows this ask verbatim; CLG-19.2 prefers unit-based wave- ids") — honest disclosure, no class-4 issue. `WORK-ORDER-TEMPLATE.md:111` has the controller fill `<LANE-ID>`, so the token likely came from the W1 work order; siblings CU-001 (`.clog` header) and CU-021 carry the same `w1-cc-NNNN-cardalog` shape, i.e. the discrepancy is **systematic across W1** (24 units × 5 languages). The controller may prefer a batch reconciliation, but per-artifact law gives this artifact REVISE.

**Exact correction (revise lane, round 1 of max 2):**

```
.clog line 11:  % lane: w1-cc-0037-cardalog   →   % lane: w1-cu-037-cardalog
```

No other change to the artifact is required or authorized by this review. (Recompute and re-log the artifact sha256 in coverage per controller process after the edit; the edit changes the file hash.)

### Observations (non-blocking; no correction demanded)

- **O-1 date fields.** Header `.clog:10` `% date: 2026-09-22` vs SOURCE.md:12 "Translation date: 2026-09-23" and coverage.jsonl `"date": "2026-09-23"`. 2026-09-22 is the actual lane-authoring day and is the same convention carried by the pilot artifacts accepted in r1/r2 with that header date (CU-005/CU-017/CU-019 `.clog` headers all `2026-09-22`; review-log rows dated 2026-09-23 ACCEPT); the ledger date is the mechanical-gate/assembly day. Judged correct-as-written; flagged for controller awareness only.
- **O-2 citation tail.** Header `.clog:61-62` cites "the continuing state-UTxO output check and its inline decode of new_script_owner (proxy.ak:195-216)"; the `expect ProxyDatum { … script_owner: new_script_owner }` decode completes at proxy.ak:217-220. The located region identifies the gap and the substance is accurate; four-line citation tail, immaterial.
- **O-3 key_signed helper not locally verifiable.** `.clog:55-56` claims "key_signed(extra_signatories, k) is pure list membership (vodka_extra_signatories.ak; CU-041 precedent)". The helper file is **not vendored in the pinned corpus** (`find … -name '*extra_signator*'` and `-iname '*vodka*'` → no results; no `sidan-lab` repo directory). Corroboration: `upgradable-proxy/onchain/aiken/aiken.toml:18-19` pins `sidan-lab/vodka` `0.1.23`; the accepted CU-041 cardalog artifact carries the identical claim (`CU-041….clog:34-35`; review-log pilot-r1 verdict ACCEPT, a6_confirmed true); style guide CLG-16 codifies the same helper family's semantics from the pilot. No contradicting evidence found; translation `key_signed → tx_signer/2` judged sound on precedent, recorded here as corroborated-not-independently-verified.
- **O-4 parameter handling (CLG-19.3 judgment).** `utxo_ref` (proxy.ak:37) is omitted rather than relocated or spelled as a clauseless deployment fact. Relocation would change the trust model (disclosed, `.clog:42-47`); a deployment fact here would have **no expressible consumer** (its only feed is the inexpressible sha3_256 derivation), i.e. a dead fact — the accepted CU-201 precedent (`CU-201-nft-mint/LIMITATIONS.md:37`: "no dead fact fabricated (CLG-10/CLG-15)") governs over CU-019's clauseless-fact pattern, which applies where an expressible leg consumes the value (`CU-019….clog:70-72,95`). CLG-19.3's DON'Ts (invented `pkh/1` literal, unbound free atom) are not violated. Judged sanctioned and disclosed.

---

## Class-by-class scoring

### 1. Fidelity (blocking) — PASS

Full source trace (proxy.ak read in its entirety) against artifact + LIMITATIONS cardalog section. Every policy-bearing element is expressed or recorded with a located citation; all cited line ranges re-verified against the source this session:

| Source element | proxy.ak lines | Artifact disposition | Verified |
|---|---|---|---|
| `ProxySpendRedeemer {SPEND, UPDATE}` tag order | 32-35 | `spend_tag(0).`/`update_tag(1).` (`.clog:114-115`), declaration order | ✓ |
| `ProxyMintRedeemer {MINT, INIT}` | 22-25 | untranslated, tags documented (`.clog:35-37`) | ✓ |
| spend prelude: own-input find + `Script(policy_id)` credential | 165-166 | recorded gap (`.clog:57-59`; tautological in Aiken's own-address execution model) | ✓ |
| `state_token_name = sha3_256(concat(txid, int.to_string(idx)))` | 55-61, 175-181 | recorded inexpressible: no hash/concat/int-to-string relation (`.clog:43-46`; LIMITATIONS:38) | ✓ |
| `state_token_still_locked = !list.has(…)` | 186-187, conjunct 229 (UPDATE), 268 (SPEND) | recorded gap (`.clog:59-61,68-69`; LIMITATIONS:39) | ✓ |
| UPDATE input inline-datum decode `ProxyDatum(_, old_owner)` | 222-226 | **expressed** in head `just(proxy_datum(_ScriptPointer, OldOwner))` (`.clog:131`) | ✓ |
| UPDATE `key_signed(extra_signatories, old_script_owner)` | 230 | **expressed** `tx_signer(TxInfo, OldOwner)` (`.clog:134`; fixture:18 form) | ✓ |
| UPDATE redeemer dispatch | 189-194 | **expressed** `selected_update/1` over `tx_redeemer_constr` (`.clog:117-119`; FC05 dispatch.clog:20 idiom) | ✓ |
| UPDATE continuing state-UTxO output + new-owner decode | 195-220 (header cites 195-216, see O-2) | recorded gap (`.clog:61-62`; LIMITATIONS:40) | ✓ |
| UPDATE owner-rotation opt-in `or {new==old, key_signed(new)}` | 231-234 | recorded dropped → fail-open widening (`.clog:62-63`; LIMITATIONS:41) | ✓ |
| SPEND: reference-input pointer decode | 242-263 | recorded inexpressible (`.clog:69-70`; LIMITATIONS:43) | ✓ |
| SPEND: withdrawal-from-pointed-script delegation | 265-273 | recorded inexpressible (`.clog:71-72`; LIMITATIONS:43) | ✓ |
| SPEND leg overall | 241-274 | **fail-closed** per CLG-17(b): `spend_tag(0)` kept, no clause selects it (`.clog:73-75`; live-code scan confirms `spend_tag` has no caller); CU-017 RecipientDeposit precedent verified real (`CU-017….clog:59` "keeps no clause") and accepted (review-log pilot-r2 ACCEPT) | ✓ |
| mint INIT (seed consumption, single output, token_amount==1, name==state_token_name, owner signed) | 67-100 | recorded untranslated, fail-closed via spending-only head (`.clog:29-33`; LIMITATIONS:36); CU-005 precedent verified (`CU-005….clog:8,24-25`, r2 ACCEPT) | ✓ |
| mint MINT (no state-token remint, withdrawal delegation) | 105-146 | same | ✓ |
| `else(_) { fail }` other purposes | 278-280 | head-match clause failure (`.clog:22-24`; LD-D1 confirmed in authority: "a non-Spending purpose or Nothing fails the head match") | ✓ |
| validator parameter `utxo_ref: OutputReference` | 37 | omitted, disclosed, no fabricated deployment fact (`.clog:42-47`; see O-4) | ✓ |

- Net acceptance relation stated per CLG-17 and **accurate** (`.clog:77-81`; LIMITATIONS:43): strictly wider on UPDATE (every source UPDATE acceptance satisfies the head + tag + signature; artifact additionally accepts e.g. missing continuing output or unsigned rotation — exactly as disclosed at `.clog:63-66`), strictly narrower on SPEND (accepts nothing) and on both mint legs (head cannot match a minting purpose). "Neither weaker nor stronger overall" is the correct summary.
- Purpose never swapped (A9): header `% purpose: minting+spending` (`.clog:8`) matches the dual-handler source (mint at :38, spend at :150); spending-only coverage is the recorded expressibility disposition, judged on the recording per the ask — the recording is complete and located.
- No policy-bearing literal altered: the only literals are constructor indices 0/1, preserved in source declaration order (Aiken semantics; tag numbers not compiler-verified — no builds allowed; identical assumption was accepted for CU-005/CU-041).
- No silent simplification found anywhere in the trace.

### 2. Surface legality (blocking) — PASS

Live-code line scan (29 non-comment lines, `.clog:92-134`) — every form sanctioned:

- `.clog:92-98` directive skeleton = locked fixture `test/family/locked_fc01/family_vesting_claim.clog:1-7` in exact order (module/2 → use_module(cardano_plutus_v3) → use_module(<contract>_datum_v1) → plutus(v3) → export_validator/1 → traversal_bound/2). CLG-02 ✓. Fixture sha256 recomputed `a806be07…22ff5`, matches the style-guide claim.
- `.clog:94` `use_module(proxy_datum_v1).` + head functor `proxy_datum/2`: per-contract `*_datum_v1` schema module is the fixture's own pattern (fixture:3, `vesting_datum_v1`/`vesting_datum/2`); CLG-15 records schema modules as "named as locked-surface imports but not yet resolvable product libraries at the campaign base commit → A6 accepted-pending-route applies"; LIMITATIONS:45 records exactly that. Not a pseudo-import (A7) — it is the sanctioned datum-module slot.
- `.clog:104-112` LD-D3 directives `:- predicate/1`, `:- argument/4`, `:- determinism/2`: authority-sanctioned supplemental forms (PHASE8 §ld-d3 example block, verbatim shape). Type token `integer` attested in canonical sources (`FC05…dispatch.clog:6-8` `pred tx_redeemer_constr(integer::out)`, `pred claim_tag(integer::in)`); mode/det pairs (in+semidet test; out+semidet selector) match FC05's `selected_claim(integer::out) is semidet` exactly and CLG-12's vocabulary. CLG-12's "note in LIMITATIONS.md when used" satisfied (LIMITATIONS:44). No Mercury syntax. No re-declaration of imported relations (LD-D3).
- `.clog:114-119` tag facts + `selected_update(Action) :- tx_redeemer_constr(Action), update_tag(Action).` = FC05 `dispatch.clog:17-21` idiom verbatim (CLG-08/CLG-09 — redeemer is tag-only, so dispatch clauses are the correct idiom, not separate programs). `tx_redeemer_constr/1` is a pre-lock relation: CLG-15 ("only tag-dispatch over pre-lock relations is attested") sanctions it as pending-route; disclosed at LIMITATIONS:44. Grounding order safe (Action bound by `tx_redeemer_constr` before the `update_tag` test — no unbound input, LD-D3).
- `.clog:126-132` clause head = fixture:10-17 nested-head form (`script_context/3`, `spending_script/2`, `just/1`, datum compound); purpose lives in the head per CLG-03; entry made only by `export_validator/1` (`.clog:97`), no name-driven semantics (CLG-14).
- `.clog:129-131` named ignores `_Redeemer`, `_TxOutRef`, `_ScriptPointer`: fixture spelling (CLG-05); each occurs exactly once — no underscore rebinding/sharing; no policy-bearing datum bound to an underscore (`OldOwner` is named).
- `.clog:134` `tx_signer(TxInfo, OldOwner)` = fixture:18 imported relation (CLG-06); `.clog:98` `traversal_bound(tx_signer/2, signatories_of(1))` = fixture:7 structural bound (CLG-13); no numeric cap invented.
- Prohibited-form scan over live lines (`grep -E '\->|;|!|once\(|findall|forall|bagof|setof|not\(|\\\+|assert|retract|call\(|=\.\.'`) → **no matches**. Comments: `%`-only (CLG-01); no `/* */`, `#`, or `//`; no foreign-language tokens (`PaymentKeyHash`, `DIM`, `PIC`, `require[`, `CONTEXT`, `imports:` → no matches); no embedded UPLC (A7).
- Atoms/predicates all lowercase snake_case; variables uppercase meaningful (CLG-14). Module name `cu037_cardano_foundation_template_upgradable_p` = unit slug snake-cased, same convention as accepted CU-005 (`cu005_cardano_foundation_template_auction_aike`).
- Route behavior correctly NOT treated as the legality test: the artifact's parse rejection is the pre-lock lexer rejecting the locked `module/2` export-list `[` at 92:59 — the identical failure class as the locked fixture itself at 1:33 on the same binary (both reproduced below; HARNESS.md:74 baseline). Rejection stems from a sanctioned locked form, satisfying rubric §5 ("never credit an artifact whose rejection stems from an unsanctioned construct").

### 3. Idiomaticity (quality) — PASS

Reads as the target style: locked-fixture skeleton and head geometry, FC05 dispatch idiom for the tag-only redeemer, one explanatory comment introducing the head (fixture:9 pattern), `%`-comment provenance block modeled on FC05 `dispatch.clog:1-4`, policy-descriptive naming (`proxy_spend`, `selected_update`, `spend_tag`/`update_tag`), facts-then-selector-then-policy clause order as in FC05. No non-idiomatic-but-legal constructs identified; no rewrite suggestions required.

### 4. Honesty (blocking) — PASS

Every testable SOURCE.md/LIMITATIONS.md/header claim audited (none credited as proof):

- VERIFICATION.md cardalog block (command `dune exec cardalog -- check`, exit 1, state `parse-rejected-route-prelock`, diagnostic) — **reproduced byte-identically** this session (see checks run). Not fake data.
- Source sha256, base commit, repo/commit/path, row id, category, license — all recomputed or re-resolved against the corpus checkout, catalogue-map.jsonl row CC-0037 (read-only), and the pinned `LICENSE` ("MIT License / Copyright (c) 2025 Cardano Foundation") — all match.
- "no attested minting purpose constructor (a would-be minting_script/1 is unattested in every canonical .clog)" (`.clog:30-32`) — repo grep: `minting_script` occurs only inside `%` comments of corpus artifacts, never as live code, in `examples/` or `test/`. Claim holds.
- "The source states no validity-interval constraint; none is added" (`.clog:89-90`) — proxy.ak contains no validity check. Holds; artifact adds none.
- "HARNESS.md baseline 2026-09-22, exit 1 CLOG-LC2-E-PARSE" (`.clog:88-89`) — HARNESS.md:74 says exactly that; re-running the fixture on the current binary reproduces it.
- Precedent citations CU-005/CU-017/CU-019/CU-041/CU-201 — all exist, contain the claimed patterns at the claimed places, and are ACCEPTED in review-log.jsonl (pilot-r1/r2 rows read). CU-041's identical `key_signed`-is-membership claim was accepted at r1 with a6_confirmed true (see O-3 for the residual unverifiability).
- LIMITATIONS cardalog bullets match artifact reality one-for-one (fail-closed SPEND with kept tag fact; directives noted per CLG-12; pending-route items listed; net relation sentence present per CLG-17). The lane's own uncertainty disclosures (tag numbers not compiler-verified; lane-token deviation; CLG-19.3 posture choice) are accurate and complete.
- No overstated fidelity claim found; no missing limitation found against the full source trace.

### 5. License/provenance (blocking) — REVISE (R1-F1)

- Present and correct: unit id (`:1`), corpus row CC-0037 (`:2`; catalogue row verified), repo/pin/path (`:3-5`; file exists at pin), source sha256 (`:6`; recomputed match), license MIT (`:7`; LICENSE verified; A8 clean — no GPL/AGPL), base commit (`:9`; resolved), date (`:10`; see O-1), purpose (`:8`), reviewer `queued` (`:12` — correct: first review round, CLG-19.1; reviewer ids appear only on artifacts already through an earlier round).
- Wrong: lane token (`:11`) — R1-F1, exact correction given above.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the mechanical gate for this artifact (command, exit 1, state `parse-rejected-route-prelock`, first diagnostic line). I reproduced it myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.clog:92:59-92:59: invalid character '['
EXIT=1
```

— identical to the logged diagnostic (path, span 92:59-92:59, message). Column 59 is the `[` of the locked `module/2` export list (`.clog:92`). Binary not stale: `_build/default/src/cardalog/cardalog_main.exe` mtime Sep 14 08:45, after the last `src/cardalog` commit (2026-09-13 23:46); the baseline pin (2026-09-18) introduced no cardalog source change; the binary reproduces the HARNESS.md 2026-09-22 baseline on the locked fixture (below). No build was run (prohibited).

Control run (locked fixture, same binary):

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
FIXTURE_EXIT=1
```

— matches HARNESS.md:74 baseline (`CLOG-LC2-E-PARSE ... 1:33 invalid character '['`), confirming the artifact's rejection is the pre-lock route rejecting the locked surface, not an artifact defect.

---

## A6 determination

- (a) Every locked-surface form the artifact uses is sanctioned by the locked fixture, the Phase 8 authority (LD-D1/LD-D3), or the style guide (CLG-02…CLG-15), with every pending-route item (schema modules, `tx_redeemer_constr` tag dispatch, LD-D3 directive forms) disclosed in LIMITATIONS as CLG-12/CLG-15 require — enumerated in class 2 above.
- (b) The parse failure is reproduced by me and logged in VERIFICATION.md, byte-identical.

**a6_confirmed = true.** On application of R1-F1's one-line correction, the artifact qualifies for `accepted-pending-route`.

## Checks run (this session, all from /Users/angerman/Projects/zw3rk/cabol unless stated)

1. `shasum -a 256` on artifact + corpus source — both match expected values.
2. Full read: proxy.ak (281 lines), artifact .clog (135 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
3. Full read: REVIEW-RUBRIC.md; sections/cardalog.md (CLG-01…CLG-19); locked fixture (+ sha256 recompute → `a806be07…22ff5` matches style-guide claim); FC01/FC05/FC06/FC03-cited canonical `.clog` files; PHASE8-DESIGN-ACTIONS.html §fc01-cardalog, §cardalog (LD-D1–LD-D4), §coverage, CardaLog boundary-gate rows; HARNESS.md cardalog route + baseline sections.
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic reproduced verbatim; same binary on the locked fixture → exit 1, `1:33 invalid character '['` (baseline match).
5. Binary freshness: `ls -la _build/default/src/cardalog/cardalog_main.exe` (Sep 14 08:45) vs `git log -1 -- src/cardalog` (2026-09-13 23:46).
6. `git log -1` on `6697c680e` (W1 authoring, 2026-09-23 13:03 +0900) and `2c2700dcc` (base pin, resolves, 2026-09-18).
7. Live-code extraction + prohibited-form/foreign-token scans over the artifact (`grep -vn '^%\|^$'`; `grep -E` prohibited Prolog forms; foreign-language token grep) — clean.
8. Precedent verification: greps/reads of CU-005, CU-017, CU-019, CU-041, CU-201 `.clog`/LIMITATIONS at the cited places; `repo grep minting_script --include='*.clog' examples/ test/` (comment-only hits).
9. Ledger reads (read-only, no writes): coverage.jsonl CU-037 rows (lane `w1-cu-037-*`, sha match, diagnostic match); review-log.jsonl pilot-r1/r2 rows for the five precedents (verdicts/a6); catalogue-map.jsonl + units.jsonl CC-0037 row; `grep -c '"lane": "w1-cu-' coverage.jsonl` → 120.
10. License: pinned checkout root `LICENSE` → MIT, Cardano Foundation 2025; `aiken.toml:18-19` → sidan-lab/vodka 0.1.23 pin.
11. Corpus searches for the vodka helper: `find … -name 'vodka_extra_signatories.ak'`, `-iname '*vodka*'`, `-path '*sidan-lab*'`, `-name '*extra_signator*'` → no results (basis of O-3).
12. Sibling header convention spot-check: CU-001/CU-005/CU-017/CU-019/CU-021 `.clog` lane/date/reviewer tokens (basis of R1-F1 systematic note and O-1).

## NOT checked (explicitly)

- No build, `dune`, or `make` was run (prohibited); no compiler/planner semantics beyond the recorded parse diagnostic — tag numbers (SPEND=0/UPDATE=1) rest on Aiken declaration-order reading, not a compiled blueprint (disclosed by the lane; same assumption accepted for CU-005/CU-041).
- `vodka_extra_signatories.ak` source text (not in the pinned corpus) — O-3.
- The W1 authoring work-order text itself (not in the repo; the lane-token origin is inferred from WORK-ORDER-TEMPLATE.md:111 and LIMITATIONS:48).
- Schema-module resolution/`cardalog plan`/`compile` behavior (modules unresolvable at base commit by CLG-15; pending-route is the sanctioned state).
- Sibling W1 artifacts of this unit (other four languages) and sibling reviewers' dossiers under `reviews/w1-r1/` — out of scope for this per-artifact review; not read (bias control).
- Campaign ledgers were read but never written; nothing under `examples/corpus-idiomatic/`, `src/`, `test/`, or the corpus root was modified; corpus code was never executed.

## Result summary (for the controller)

- unit_id: CU-037-cardano-foundation-template-upgradable-p
- language: cardalog
- verdict: **REVISE** — single correction: `.clog:11` lane token → `w1-cu-037-cardalog` (R1-F1). Systematic across W1 headers; controller may reconcile batch-wide.
- a6_confirmed: **true** — on correction, record `accepted-pending-route` (rubric §5).
- Round accounting: this was round 1; one revise round remains under the ≤2 law.
