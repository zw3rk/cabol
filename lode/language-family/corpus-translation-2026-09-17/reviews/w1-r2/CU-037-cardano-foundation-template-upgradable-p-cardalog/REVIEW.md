# REVIEW — CU-037-cardano-foundation-template-upgradable-p × cardalog — W1 round 2 (FINAL re-review)

**verdict: ACCEPT** (round-1 correction applied exactly; all six classes pass on re-score)
**a6_confirmed: true** (every locked-surface form authority-sanctioned; parse failure reproduced and logged this session)
**Disposition for the controller:** `accepted-pending-route` (coverage parse state `parse-rejected-route-prelock`; A6 satisfied — the pre-lock route rejects the locked `module/2` export-list form by design; rubric §5 forbids weakening the artifact to satisfy the route).

## Reviewer identity

- Model: **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the session model), fresh context — interim reviewer per the user's 2026-09-23 directive while the qwen3.8-max quota is exhausted (resets 2026-10-04 16:00 UTC). Not the author; the round-1 reviewer was qwen3.8-max.
- Review date: 2026-09-22 (as assigned by the review ask; commands executed in this session, 2026-09-24).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified this session: `git cat-file -t` → commit; dated 2026-09-18 20:58:26 +0900, "review(stage0): accept finite R4 exit correction").
- Round: W1 RE-REVIEW round 2 (plan T-21/L-5, FINAL revise round) after controller-applied revise-round-1 corrections (revise commit `fccd5ef18`, verdict-integration commit `f7948f224`).
- Role law: reviewer ≠ author; translator self-report not in repo, not requested, not reconstructed. SOURCE.md/LIMITATIONS.md treated as controller-assembled claims — every testable claim audited this session, none credited as proof. The round-1 dossier is evidence, not proof: its load-bearing checks were independently re-run this session.
- **Dossier provenance note:** an earlier, complete round-2 dossier by qwen3.8-max (verdict ACCEPT, a6 true) existed at this exact path from the round-2 run interrupted by the 2026-09-23 quota exhaustion — untracked in git, and `review-log.jsonl` contains zero `w1-r2` rows (`grep -c 'w1-r2'` → 0, exit 1), so it was never a logged verdict. This file replaces it as the authoritative round-2 record under the GLM interim directive (provenance never misstated). That file was read only AFTER my verdict was formed from my own checks; its verdict agrees with mine, and I independently re-verified every load-bearing claim it contributed that I had not already run (awk column-59 check, lane census 120/0, units.jsonl row, review-log pilot verdict rows) — listed in Checks run.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes; verdict law §2; A6 caveat §5; ≤2 revise rounds §4 — this is the final round).

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.clog`
- sha256 recomputed this session: `dd3925793e11cab9bf0de90dcf9c4994c3ba2447574735b6086f6defde66665b` — **matches** the ask and the coverage.jsonl row (line 88: `"artifact_sha256": "dd392579…"`, `"revision": "w1-r1-revise (2026-09-23)"`).
- Corpus source of record: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/upgradable-proxy/onchain/aiken/validators/proxy.ak`, sha256 recomputed: `5e48a45e893c52eb60b3981f3cbc75f3089615aad415b17c6095a085e6b3771a` — **matches** the ask, the artifact header (`.clog:6`), SOURCE.md:9, catalogue-map.jsonl:37 and units.jsonl:32. Read in full this session (281 lines).

## Round-1 correction verification (blocking, done FIRST)

Round-1 verdict (reviews/w1-r1/…cardalog/REVIEW.md, read in full; hashes to `8960ce52…cd5acdc`, matching the w1-r1 SHA256SUMS pin — dossier unaltered): REVISE with a single blocking finding **R1-F1** (class 5) — header lane token `.clog:11` `w1-cc-0037-cardalog` → `w1-cu-037-cardalog` (CLG-19.2 unit-based ids matching coverage.jsonl; CC-row shape retired) — with the explicit note "No other change to the artifact is required or authorized by this review."

Pinned-bytes check (this session):

1. `git show 6697c680e:examples/…/CU-037….clog | shasum -a 256` → `6deb0b5073389db6d6deef69561f2352070f53e98f2bbc8aa88473f925420634` — exactly the w1-r1 SHA256SUMS pin for the pre-correction artifact, so the authoring-commit blob is the reviewed round-1 bytes.
2. `diff -u` of those bytes against the revised artifact → **one hunk, one line**:
   ```
   -% lane: w1-cc-0037-cardalog
   +% lane: w1-cu-037-cardalog
   ```
   Diff exit 1 (files differ); nothing else in the file changed.
3. Ledger agreement: coverage.jsonl:88 `"lane": "w1-cu-037-cardalog"` — equal to the corrected header; lane census this session: `grep -c '"lane": "w1-cu-' coverage.jsonl` → 120, `grep -c '"lane": "w1-cc-'` → 0. CLG-19.2's "matching coverage.jsonl" now holds.

**R1-F1 correction: APPLIED EXACTLY. No unauthorized change.** Line 11 is a comment line; the live code (lines 92–134) is byte-identical to round 1, so the round-1 legality/fidelity properties carry over unchanged — and were re-verified independently below regardless.

Companion deltas in the revise round (audited via `git show 6697c680e:` + `diff -u`):

- SOURCE.md: **unchanged** (sha `bd916215…` = round-1 pin).
- LIMITATIONS.md: changed (`580862c6…` → `31b806a9…`). (1) Cardalog lane-uncertainty note honestly rewritten: "The header lane token w1-cu-037-cardalog is unit-based per CLG-19.2 and matches coverage.jsonl (corrected in W1 revise round 1 from the authoring ask's retired CC-row shape w1-cc-0037-cardalog)" — accurate against both the corrected header and the ledger; no stale claim remains. (2) Adabasic cell drops the wrong "output-datum pointer continuity" claim for "the source imposes no pointer-equality leg — UPDATE rotates the pointer; proxy.ak:217-226 binds script_pointer unused in both decodes" — **verified true against the source** (`_script_pointer` bound and unused at proxy.ak:218 and :224). (3) Pascard cell mint-tag order corrected to MINT=0/INIT=1 — matches the source declaration order (proxy.ak:22-25, `MINT` then `INIT`). (4) Pascard cell adds an own-input/credential note citing proxy.ak:165-166 — matches source. The non-cardalog edits belong to sibling-language reviews and were not scored here beyond confirming they are source-accurate and touch no cardalog claim.
- VERIFICATION.md: changed (`acd4d011…` → `c7515b99…`): date line → "(regenerated after W1 revise round 1)" (honest); adabasic diagnostic line number 65:1 → 67:1 (that language's artifact edit). **The cardalog block is byte-unchanged** — correct, since only comment line 11 moved and no live-code line or span shifted.

---

## Findings

**None blocking.** Zero findings in all six classes. Carried-forward observations (all adjudged immaterial in round 1; re-verified this session; none rises to a FINAL-round exact correction):

- **O-1 (carried) reviewer field is plain `queued` at `.clog:12`.** Correct-as-is: CLG-19.1 — "written `queued` by lanes and filled ONLY by the controller, per A11/A12, after ACCEPT … never self-fill." This artifact has never been ACCEPTed (round 1 was REVISE), so the controller never filled the field, and the revise lane was not authorized to (round 1: "No other change … required or authorized"). Census this session: all 34 corpus `.clog` headers — including the five pilot artifacts ACCEPTED across pilot-r1/r2 — carry `queued`/`queued (…)` variants; no cardalog artifact carries a reviewer id. The ask's "queued-plus-reviewer-id" form therefore correctly does not appear; the controller fills the field (or the ledger) when recording this verdict.
- **O-2 (carried) four-line citation tail.** `.clog:61-62` / LIMITATIONS:40 cite "the continuing state-UTxO output check and its inline decode of new_script_owner (proxy.ak:195-216)"; the decode completes at proxy.ak:220 (output find 195-212, InlineDatum expect 216, ProxyDatum decode 217-220 — re-checked against the source). The located region identifies the gapped substance; the record is accurate; immaterial.
- **O-3 (carried) `key_signed` helper not locally verifiable.** `.clog:54-56` claims `key_signed(extra_signatories, k)` is pure list membership per `vodka_extra_signatories.ak` (CU-041 precedent). Re-confirmed this session: `find` over the pinned corpus for `*vodka*`/`*extra_signator*` → no results (helper body not vendored); the source itself imports it (`use cocktail/vodka_extra_signatories.{key_signed}`, proxy.ak:13); `aiken.toml` pins `sidan-lab/vodka` `0.1.23`; CU-041 `.clog:34` carries the identical claim and is ACCEPTED (review-log:31-32 pilot-r1 rows, a6 true). Corroborated-by-precedent, not independently source-verified; honestly disclosed; no contradicting evidence.
- **O-4 (carried) `utxo_ref` parameter omission (CLG-19.3 judgment).** Relocation would change the trust model (disclosed `.clog:42-47`); the CLG-19.3 clauseless-deployment-fact alternative would be a dead fact here — the parameter's only consumer is the inexpressible sha3_256 derivation — so CU-201's "no dead fact fabricated" rule governs (CU-019's `factory_owner/1` pattern applies where an expressible leg consumes the value). CLG-19.3's DON'Ts (invented `pkh/1` literal, unbound free atom) are not violated.
- **O-5 (carried) date-field split.** Header `.clog:10` `% date: 2026-09-22` (lane-authoring day, uniform across accepted W1/pilot siblings) vs SOURCE.md:12 / coverage `"date": "2026-09-23"` (gate/assembly day). Round 1 judged correct-as-written; nothing in the revise round changes that; controller awareness only.

---

## Class-by-class scoring (re-scored this session, not inherited)

### 1. Fidelity (blocking) — PASS

Full source re-trace (proxy.ak read in its entirety) against the artifact and the LIMITATIONS cardalog cell. Every policy-bearing element is expressed or recorded with a located citation; every cited range re-verified:

| Source element | proxy.ak lines | Artifact disposition | Re-verified |
|---|---|---|---|
| `ProxySpendRedeemer {SPEND, UPDATE}` declaration order | 32-35 | `spend_tag(0).`/`update_tag(1).` (`.clog:114-115`) | ✓ |
| `ProxyMintRedeemer {MINT, INIT}` order | 22-25 (MINT first → Constr 0) | untranslated, tags documented (`.clog:36-37`) | ✓ |
| `ProxyDatum {script_pointer, script_owner}` field order | 27-30 | head `proxy_datum(_ScriptPointer, OldOwner)` (`.clog:131`), order preserved; source throws the pointer away in both decodes (218, 224), artifact mirrors with a named ignore (CLG-05) | ✓ |
| spend prelude: find_input + `Script(policy_id)` credential expect | 165-166 | recorded gap (`.clog:57-59`; LIMITATIONS:42; tautological in the source's own-address execution model) | ✓ |
| `state_token_name = sha3_256(concat(txid, int.to_string(idx)))` | 55-61, 175-181 | recorded inexpressible (`.clog:43-46`; LIMITATIONS:38) | ✓ |
| `state_token_still_locked = !list.has(…)` | 186-187; conjuncts 229 (UPDATE), 268 (SPEND) | recorded gap (`.clog:59-61,68-69`; LIMITATIONS:39) | ✓ |
| UPDATE redeemer dispatch | 189-194 | **expressed** `selected_update/1` over `tx_redeemer_constr` (`.clog:117-119`) | ✓ |
| UPDATE continuing-output find + InlineDatum + new-owner decode | 195-220 (header cites 195-216; O-2) | recorded gap (`.clog:61-62`; LIMITATIONS:40) | ✓ |
| UPDATE input inline-datum decode `old_script_owner` | 222-226 | **expressed** in head `just(proxy_datum(_ScriptPointer, OldOwner))` (`.clog:131`) | ✓ |
| UPDATE `key_signed(extra_signatories, old_script_owner)` | 230 | **expressed** `tx_signer(TxInfo, OldOwner)` (`.clog:134`; fixture:18 form; O-3) | ✓ |
| UPDATE owner-rotation opt-in `or {new==old, key_signed(new)}` | 231-234 | recorded dropped → fail-open widening (`.clog:62-66`; LIMITATIONS:41) | ✓ |
| SPEND reference-input pointer decode | 242-263 | recorded inexpressible (`.clog:69-70`; LIMITATIONS:43) | ✓ |
| SPEND withdrawal-from-pointed-script delegation | 265-273 | recorded inexpressible (`.clog:71-72`; LIMITATIONS:43) | ✓ |
| SPEND leg overall | 241-274 | **fail-closed** per CLG-17(b): `spend_tag(0)` kept, no clause selects it — grep confirms `spend_tag` occurs only at comment :74, directives :104-106, fact :114; no rule body | ✓ |
| mint INIT bootstrap (seed consumed, one script output, amount==1, name==state_token_name, owner signed) | 67-100 | recorded untranslated, fail-closed via spending-only head (`.clog:29-33`; LIMITATIONS:36); CU-005 precedent real (`.clog:8` `purpose: minting+spending`, :24-25 minting-gap note) | ✓ |
| mint MINT (no state-token remint 140; withdrawal delegation 141-144) | 105-146 | same | ✓ |
| `else(_) { fail }` other purposes | 278-280 | head-match clause failure (`.clog:22-24`; LD-D1) | ✓ |
| validator parameter `utxo_ref: OutputReference` | 37 | omitted, disclosed, no dead fact (`.clog:42-47`; LIMITATIONS:37; O-4) | ✓ |
| validity-interval | none in source (no validity-range use; transaction destructure pulls inputs/outputs/extra_signatories/mint/withdrawals/reference_inputs only, :43-51,156-163) | none added (`.clog:89-90`; no timing relation in live code) | ✓ |

- Net acceptance relation (CLG-17) stated at `.clog:77-81` and LIMITATIONS:43, re-derived this session and **accurate**: strictly wider on UPDATE (head + tag + old-owner signature are exactly the source's surviving conditions; the gapped conjuncts — continuing output, state token, rotation co-sign — are precisely the disclosed fail-open widenings at `.clog:63-66`), strictly narrower on SPEND (accepts nothing) and on both mint legs (the spending-only head cannot match a minting purpose). "Neither weaker nor stronger overall" is the correct summary of the mixed relation.
- Purpose never swapped (A9): header `% purpose: minting+spending` (`.clog:8`) matches the dual-handler source (mint :38, spend :150); spending-only coverage is the recorded expressibility disposition — judged on the recording per the ask, and the recording is complete and located.
- Policy-bearing literals: only constructor indices 0/1, in source declaration order (Aiken semantics; tag numbers not compiler-verified — no builds allowed; disclosed LIMITATIONS:46,48; same assumption accepted for the pilot artifacts). No silent simplification anywhere in the re-trace.

### 2. Surface legality (blocking) — PASS

Live-code scan (29 non-comment lines, `.clog:92-134`, extracted with `grep -vn '^%\|^$'`) — every form sanctioned; route behavior NOT used as the legality test (rubric §5):

- `.clog:92-98` directive skeleton = locked fixture `test/family/locked_fc01/family_vesting_claim.clog:1-7` in exact order (`module/2` with export list → `use_module(cardano_plutus_v3)` → `use_module(proxy_datum_v1)` → `plutus(v3)` → `export_validator/1` → `traversal_bound/2`). Fixture sha256 recomputed `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` — matches the style-guide claim and manifest pin. CLG-02 ✓.
- `.clog:94` `use_module(proxy_datum_v1).` + head functor `proxy_datum/2` = the fixture's own per-contract datum-module slot (fixture:3 `vesting_datum_v1`/`vesting_datum/2`); CLG-15 (last table row): schema modules are "named as locked-surface imports but not yet resolvable product libraries at the campaign base commit → A6 accepted-pending-route applies"; disclosed (LIMITATIONS:45, header `.clog:86-88`). Not a pseudo-import (A7).
- `.clog:104-112` LD-D3 directives `:- predicate(/1).`, `:- argument(/1, n, integer, in|out).`, `:- determinism(/1, semidet).` — sanctioned supplemental forms: `grep -o ':- predicate([^)]*)' PHASE8-DESIGN-ACTIONS.html` → `:- predicate(tx_signer_candidate/2).`, `:- predicate(required_signer/2).`; LD-D3 approval row "Typed Prolog declarations keep modes and determinism separate — Approve revised". Type token `integer` attested in FC05 `dispatch.clog:6-9` (`pred tx_redeemer_constr(integer::out) is semidet.`); out/semidet selector matches FC05's `selected_claim(integer::out) is semidet`. Grounding order safe: `Action` bound by `tx_redeemer_constr/1` (out) before the `update_tag/1` (in) test — no unbound input. No Mercury syntax (`::`/`is` absent). No re-declaration of imported relations. CLG-12's "note in LIMITATIONS.md when used" satisfied (LIMITATIONS:44).
- `.clog:114-119` tag facts + `selected_update(Action) :- tx_redeemer_constr(Action), update_tag(Action).` = FC05 `dispatch.clog:17-21` idiom verbatim (`claim_tag(0). cancel_tag(1). selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).` — re-read this session). CLG-08/CLG-09 ✓ — the redeemer is tag-only, so dispatch clauses (not separate programs) are the recorded rule. `tx_redeemer_constr/1` is pre-lock attested; pending-route disclosed (LIMITATIONS:44, header `.clog:38-40`).
- `.clog:126-132` clause head = fixture:10-17 nested-head geometry (`script_context/3`, `spending_script/2`, `just/1`, datum compound, arity 2 = ProxyDatum's two fields); purpose lives in the head (CLG-03); entry made only by `export_validator/1` (`.clog:97`), no name-driven semantics (CLG-14).
- `.clog:129-131` named ignores `_Redeemer`, `_TxOutRef`, `_ScriptPointer`: fixture spelling (CLG-05); each occurs exactly once (no underscore sharing); no policy-bearing value bound to an underscore (`OldOwner` named). The source itself ignores the pointer (218, 224) — mirrored faithfully.
- `.clog:134` `tx_signer(TxInfo, OldOwner)` = fixture:18 imported relation (CLG-06); `.clog:98` `traversal_bound(tx_signer/2, signatories_of(1)).` = fixture:7 verbatim, structural bound, no numeric cap (CLG-13).
- Prohibited-form scan re-run (`grep -nE -e '->|;|!|once\(|findall|forall|bagof|setof|not\(|\\+|assert|retract|call\(|=\.\.'`) → hits **only on `%` comment lines** (19–125); zero in live code. Foreign-token scan (`PaymentKeyHash`, `DIM `, `PIC `, `require[`, `CONTEXT `, `imports:`, `/*`, `#`, `//`) → no matches. Comments `%`-only (CLG-01); no embedded UPLC, no host imports (A7); no cross-language leakage.
- Naming: module `cu037_cardano_foundation_template_upgradable_p` = unit slug snake-cased, same convention as accepted CU-005 (`cu005_cardano_foundation_template_auction_aike`); predicates lowercase snake_case, variables uppercase meaningful (CLG-14).
- The parse rejection at 92:59 is the pre-lock lexer rejecting the locked `module/2` export-list `[` — column 59 of line 92 confirmed to be `[` this session (`awk 'NR==92 {print substr($0,59,1)}'` → `[`), the same failure class as the locked fixture itself at 1:33 on the same binary (both reproduced in class 6). Rejection stems from a sanctioned locked form → A6 evidence, not an unsanctioned-construct disqualifier (rubric §5).

### 3. Idiomaticity (quality) — PASS

Reads as the target style: locked-fixture skeleton and head geometry; FC05 dispatch idiom for the tag-only redeemer; one explanatory comment introducing the head (fixture:9 pattern); `%`-comment provenance/technical block modeled on FC05 `dispatch.clog:1-4`; policy-descriptive naming (`proxy_spend`, `selected_update`, `spend_tag`/`update_tag`); facts → selector → policy clause order as in FC05. No non-idiomatic-but-legal construct identified; no rewrite suggestion required.

### 4. Honesty (blocking) — PASS

Every testable SOURCE.md/LIMITATIONS.md/VERIFICATION.md/header claim audited this session; none credited as proof:

- VERIFICATION.md cardalog block (command `dune exec cardalog -- check` via `_build/install/default/bin/cardalog`, exit 1, state `parse-rejected-route-prelock`, diagnostic) — **reproduced byte-identically** (class 6). Not fake data. The revise commit did not alter this block (diff inspected); it remains accurate because the artifact edit was content-internal to comment line 11.
- SOURCE.md: row CC-0037, repo, pin, path, source sha256, MIT, base commit — all re-resolved against catalogue-map.jsonl:37, units.jsonl:32, the corpus checkout (`shasum`), and the pinned `LICENSE` ("MIT License / Copyright (c) 2025 Cardano Foundation"). All match; "Provenance verified by lane: yes" is consistent with every underlying fact being true.
- LIMITATIONS cardalog cell (lines 36-48): each bullet re-checked one-for-one against artifact and source (class-1 table) — all accurate, including the CLG-17 net-relation sentence, the pending-route items (CLG-12/CLG-15), the tag-numbering caveat, and the corrected lane-token sentence. The uncertainty paragraph discloses real residual judgment calls (tag numbers not compiler-verified; `script_pointer` typed as an unattested family script-hash type in an unresolvable module; CLG-17(a)-vs-(b) posture split). Nothing overstates fidelity.
- `.clog:30-32` "a would-be minting_script/1 is unattested in every canonical .clog" — re-run: `grep -rn "minting_script" examples/ test/ --include='*.clog'` → hits only inside `%` comments of corpus artifacts (CU-084:33, CU-061:47, CU-001:47, CU-086:34, CU-201:27, this artifact :30); zero hits in `examples/family/contracts/**.clog` or `test/**.clog`; zero live-code occurrences. Claim holds.
- `.clog:88-89` HARNESS baseline claim — HARNESS.md:74 reads exactly "cardalog `check` — exit 1, `CLOG-LC2-E-PARSE ... 1:33 invalid character '['`"; my fixture control run reproduces it on the current binary.
- Precedent citations CU-005/CU-017/CU-019/CU-041/CU-201 — all re-read at the cited places and all ACCEPTED in review-log.jsonl with a6 true (pilot-r1: CU-041 cardalog row 32, CU-201 cardalog row 52; pilot-r2: CU-005 cardalog row 55, CU-017 cardalog row 60, CU-019 cardalog row 64).
- No overstated fidelity claim, no missing limitation, no fabricated verification data found. No class-4 issue → REJECT grounds absent.

### 5. License/provenance (blocking) — PASS (round-1 finding R1-F1 corrected)

Header block `.clog:1-12` complete; every field verified:

| Token | Value | Verified against |
|---|---|---|
| unit-id (:1) | CU-037-cardano-foundation-template-upgradable-p | ask, directory, units.jsonl:32 |
| corpus-row (:2) | CC-0037 | catalogue-map.jsonl:37 (category "Architecture pattern", license MIT) |
| source-repo (:3) | cardano-foundation/cardano-templates | catalogue row; pinned snapshot present |
| source-commit (:4) | cbc86fc5d5a25daece94666a9e6f1c48368c1c72 | snapshot dir `cbc86fc5d5a2` |
| source-path (:5) | upgradable-proxy/onchain/aiken/validators/proxy.ak | file exists at pin; read in full |
| source-sha256 (:6) | 5e48a45e…b3771a | my `shasum -a 256` — match |
| license (:7) | MIT | pinned `LICENSE` (MIT, Cardano Foundation 2025); catalogue "MIT"; A8 clean — no GPL/AGPL, no user decision needed |
| purpose (:8) | minting+spending | dual-handler source (mint :38, spend :150) — never swapped |
| base-commit (:9) | 2c2700dcc… | `git cat-file -t` → commit, 2026-09-18 |
| date (:10) | 2026-09-22 | wave-uniform lane-authoring-day convention (O-5) |
| lane (:11) | **w1-cu-037-cardalog** | **R1-F1 corrected**; = coverage.jsonl:88 lane; unit-based per CLG-19.2; census 120 `w1-cu-` / 0 `w1-cc-` |
| reviewer (:12) | `queued` | **correct** (O-1): never ACCEPTed → controller never filled (CLG-19.1); revise lane not authorized; census shows no cardalog artifact carries a reviewer id |

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md:23-28 records the mechanical gate for this artifact (command, exit 1, state `parse-rejected-route-prelock`, first diagnostic line). Reproduced myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.clog:92:59-92:59: invalid character '['
EXIT=1
```

— byte-identical to VERIFICATION.md:28 and the coverage.jsonl:88 `diagnostic` field. Column 59 is the `[` of the locked `module/2` export list (verified by `awk` substr on line 92). The revision changed only comment line 11, so the live-code diagnostic span is unchanged from round 1 — consistent.

Control run (locked fixture, same binary):

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
FIXTURE_EXIT=1
```

— matches the HARNESS.md:74 baseline, confirming the artifact's rejection is the pre-lock route rejecting the locked surface itself, not an artifact defect.

Binary freshness: `_build/default/src/cardalog/cardalog_main.exe` mtime Sep 14 08:45 (via `ls -la`); last `src/cardalog` commit `git log -1 -- src/cardalog` → c2303a46e, 2026-09-13 23:46:38 — binary newer than last source change; and it reproduces the pinned 2026-09-22 baseline on the fixture, the operative freshness evidence. No missing/stale-executable condition encountered; no build was run (prohibited).

---

## A6 determination

- (a) Every locked-surface form the artifact uses is sanctioned by the locked fixture (skeleton, nested head, named ignores, `tx_signer`, `traversal_bound`), the Phase 8 authority (LD-D1 clause-failure rejection; LD-D3 directive forms — verbatim grep this session), or the style guide (CLG-02…CLG-15, CLG-17, CLG-19), with every pending-route item (schema modules, `tx_redeemer_constr` tag dispatch, LD-D3 directive forms) disclosed in LIMITATIONS:44-45 as CLG-12/CLG-15 require — enumerated in class 2.
- (b) The parse failure is reproduced by me this session and logged in VERIFICATION.md and coverage.jsonl, byte-identical.

**a6_confirmed = true.** Controller disposition: `accepted-pending-route` (parse state `parse-rejected-route-prelock`; the rejection is the locked `module/2` form, reproduced and logged).

## Verdict law application (final round)

Round-1 correction applied exactly (single-line diff against pinned bytes); zero findings in all six classes on independent re-score; the artifact cannot be improved further and shows no dishonesty. Per the final-round law: **ACCEPT** — controller records `accepted-pending-route` (route rejects the locked export-list form at the base commit by design). No revise rounds remain; none are needed.

## Checks run (this session, all from /Users/angerman/Projects/zw3rk/cabol unless stated)

1. `shasum -a 256` artifact → `dd392579…` (match ask + coverage); proxy.ak → `5e48a45e…` (match ask + header + SOURCE + catalogue + units); locked fixture → `a806be07…` (match style-guide/manifest claim).
2. Round-1 pinned-bytes: `git show 6697c680e:…clog | shasum -a 256` → `6deb0b50…` (= w1-r1 SHA256SUMS pin); `diff -u` vs revised artifact → exactly the one lane-token line.
3. Companion diffs: `git show 6697c680e:` LIMITATIONS.md / VERIFICATION.md vs current (`diff -u`, both differ; hunks audited above); SOURCE.md hash unchanged (`bd916215…`).
4. Full reads: proxy.ak (281 lines), artifact `.clog` (134 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md (CLG-01…CLG-19), locked fixture, FC05 `dispatch.clog`, w1-r1 dossier REVIEW.md + SHA256SUMS.
5. Named parse gate: `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic byte-identical (`92:59-92:59: invalid character '['`); fixture control run → exit 1, `1:33-1:33 invalid character '['` (= HARNESS.md:74 baseline); `awk` col-59 of line 92 = `[`.
6. Binary freshness: `ls -la _build/default/src/cardalog/cardalog_main.exe` (Sep 14 08:45) vs `git log -1 -- src/cardalog` (c2303a46e, 2026-09-13 23:46:38).
7. Live-code extraction (`grep -vn '^%\|^$'`, 29 lines) + prohibited-form scan (`grep -nE -e '->|;|!|once\(|…'` — `%`-comment hits only) + foreign-token scan (no matches).
8. `grep -n spend_tag <artifact>` → comment :74, directives :104-106, fact :114; no rule-body caller (fail-closed SPEND confirmed).
9. `grep -rn "minting_script" examples/ test/ --include='*.clog'` → `%`-comment hits only; zero in canonical/test `.clog`.
10. Phase 8 authority: `grep -o ':- predicate([^)]*)' PHASE8-DESIGN-ACTIONS.html` → sanctioned LD-D3 shapes; LD-D3 approval row read.
11. Ledger reads (read-only, no writes): coverage.jsonl:88 CU-037 cardalog row (lane `w1-cu-037-cardalog`, sha `dd392579…`, diagnostic match, parse_exit 1, revision `w1-r1-revise (2026-09-23)`); lane census `grep -c '"lane": "w1-cu-'` → 120 / `'"lane": "w1-cc-"'` → 0; catalogue-map.jsonl:37 + units.jsonl:32 CC-0037 rows; review-log.jsonl: round-1 row for this artifact (line 118: REVISE, reviewer qwen3.8-max, a6 true, dossier path), zero `w1-r2` rows, pilot precedent rows 31-32/50-64 (CU-005/CU-017/CU-019/CU-041/CU-201 cardalog → ACCEPT, a6 true).
12. Base commit: `git cat-file -t 2c2700dcc…` → commit; `git log -1` → 2026-09-18 20:58:26 +0900.
13. License/provenance: pinned snapshot `LICENSE` → MIT, Cardano Foundation 2025; `aiken.toml` → `sidan-lab/vodka` `0.1.23`; corpus `find` for vodka helper files → none (O-3); source import `cocktail/vodka_extra_signatories` confirmed at proxy.ak:13.
14. Reviewer-field census: `grep -rh '^% reviewer:' examples/corpus-idiomatic --include='*.clog' | sort | uniq -c` → 34 rows, all `queued` variants; no reviewer id in any cardalog artifact header.
15. Superseded-attempt cross-checks (run after my verdict was formed): awk col-59, lane census, units.jsonl row, review-log pilot rows — all independently confirmed (see identity note).

## NOT checked (explicitly)

- No build, `dune`, or `make` was run (prohibited); no compiler/planner semantics beyond the recorded parse diagnostic — tag numbers (SPEND=0/UPDATE=1, MINT=0/INIT=1) rest on Aiken declaration-order reading, not a compiled blueprint (disclosed by the lane; accepted for the pilot precedents).
- `vodka_extra_signatories.ak` source text — not vendored in the pinned corpus; O-3 stands as corroborated-not-independently-verified.
- The W1 authoring work-order text (not in the repo).
- Schema-module resolution / `cardalog plan` / `cardalog compile` behavior (modules unresolvable at base commit per CLG-15; pending-route is the sanctioned state).
- Sibling-language artifacts of this unit and sibling round-2 reviewer dossiers — out of scope for this per-artifact review; not read (bias control). The revise commit's LIMITATIONS/VERIFICATION edits to other languages' cells were diffed for source-accuracy but not scored.
- Campaign ledgers were read but never written; nothing under `examples/corpus-idiomatic/`, `src/`, `test/`, or the corpus root was modified; corpus code was never executed; no branch switch; no git add/commit. The only writes this session are REVIEW.md and SHA256SUMS inside `reviews/w1-r2/CU-037-cardano-foundation-template-upgradable-p-cardalog/` (REVIEW.md replaces the unlogged qwen3.8-max dossier from the quota-interrupted run — see identity note).

## Result summary (for the controller)

- unit_id: CU-037-cardano-foundation-template-upgradable-p
- language: cardalog
- verdict: **ACCEPT** — record disposition `accepted-pending-route` (a6_confirmed true; route rejects the locked `module/2` export list at the base commit by design).
- Round accounting: FINAL round (round 2 of ≤2) — accepted at re-review; no revise rounds remain and none are needed.
