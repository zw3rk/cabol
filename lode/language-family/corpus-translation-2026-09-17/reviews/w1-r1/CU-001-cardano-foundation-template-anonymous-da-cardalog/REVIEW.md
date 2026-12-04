# REVIEW — CU-001-cardano-foundation-template-anonymous-da x cardalog (W1 review round 1)

**VERDICT: ACCEPT** — to be recorded `accepted-pending-route` (a6_confirmed: true; the
pre-lock `cardalog check` route rejects the locked surface and the rejection was
reproduced and is logged).

- Unit / cell: `CU-001-cardano-foundation-template-anonymous-da` x cardalog (corpus row CC-0001)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.clog`
- Artifact sha256 (recomputed this session): `684a7c66d5a85c631a64a6a7594539ce997454a061592b454c93ab27397dd8a0` — matches the review ask and the `coverage.jsonl` row
- Review round: W1 r1 (campaign plan T-14/T-21); revise rounds used: 0 of 2
- Reviewer identity: model qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh; date 2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- Repo HEAD at review time: `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b`, branch `integration/corpus-idiomatic-translation-20260917`
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes)
- Bias control (plan §9): the translator's self-report was not in the repo, was not requested or reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated strictly as claims and audited against primary evidence; none was credited as proof.

Source of record (read in full, 66 lines, never executed):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/anonymous-data/onchain/aiken/validators/anonymous-data.ak`,
sha256 recomputed `289036d397f7d63a1898cab86bc39e2599b4067f8f6b612f482ae1bd664acd09` — matches the ask, the artifact header (`.clog:6`), SOURCE.md:9, and the `catalogue-map.jsonl` CC-0001 row.

---

## 1. Class 1 — Fidelity: PASS

The source is one dual-purpose Aiken validator `anonymous_data`: a `mint` commit leg
(anonymous-data.ak:17-37), a `spend` reveal leg (:43-60), and `else(_) { fail }` (:62-64).
Element-by-element trace (source line → artifact treatment; "LIM" = LIMITATIONS.md cardalog
section, lines 33-46; header = the artifact's `%` block):

| Source element | Lines | Treatment | Evidence |
|---|---|---|---|
| commit id = mint redeemer `id: ByteArray` | :17 | recorded; redeemer-pattern heads unattested → `_Redeemer` named ignore | header:18-19, :88-89; LIM:42 |
| `token_minted(mint, policy_id, id, 1)` | :20 | recorded gap: no locked relation exposes the tx mint field | header:49-51; LIM:36 (cites CU-201 gap 2 — verified: CU-201 `.clog` header item 2, "no locked-surface relation exposes the tx mint field") |
| output carries qty 1 of (policy_id, id): `list.find` + `quantity_of == 1` | :22-27 | recorded gap: no locked per-asset output/value relation | header:20-22, :50-51; LIM:37 |
| `expect InlineDatum(_raw_datum)` presence-only | :30 | recorded; payload never inspected — matches artifact's opaque-datum posture | header:22-26; LIM:38 |
| no signature at commit (anonymity rationale) | :14-16 | stated in header | header:26-27 |
| spend datum `_datum_opt: Option<Data>` ignored | :44 | `_Datum` named ignore at the option position (matches both Just and Nothing; envelope still schema-checked) | `.clog:114`; header:82-84, :107-109 |
| nonce redeemer `nonce: ByteArray` | :45 | recorded; payload not pattern-matchable → `_Redeemer` | LIM:42; `.clog:113` |
| `find_input(inputs, oref)` own-input lookup | :51 | recorded gap: no locked tx-inputs relation | header:62-66; LIM:40 |
| `expect [(_policy_id, committed_id, 1)]` one-token decomposition | :53-54 | recorded gap (same entry) | header:28-31, :62-66; LIM:40 |
| `list.any(extra_signatories, blake2b_256(concat(pkh,nonce)) == committed_id)` | :56-59 | hash-equality recorded unexpressible; reduced to signer existence `tx_signer(TxInfo, _Signer)` | header:55-62; LIM:39, :41; `.clog:116` |
| `else(_) { fail }` | :62-64 | non-Spending purpose = ordinary clause failure of the `spending_script` head (LD-D1) | header:35, :52-54 |
| `policy_id` mint argument | :17 | correctly identified as the validator's own policy id, not a parameter — no constant fabricated | header:89-91 |

No silent simplification: every dropped or weakened element has a LIMITATIONS entry, and the
weakening direction is stated exactly.

**Purpose (A9).** Not swapped. Header records `% purpose: minting+spending` (`.clog:8`) — the
source's actual dual purpose — and states which half the exported entry carries and why
(`.clog:37-42`): the spending (reveal) half, because only `spending_script` is attested in the
locked head schema (fixture `family_vesting_claim.clog:14`; verified — line 14 is
`spending_script(_TxOutRef,`). The minting leg is recorded as unrenderable, never re-labelled.
This mirrors the accepted pilot CU-084 (`% purpose: minting+spending`, spending half exported;
CU-084 `.clog:8,29-33`; review-log `pilot-r1-CU-084-transaction-level-minting-cardalog`
verdict ACCEPT).

**Posture and net relation (CLG-17).** The lane took rung (a), expressible-subset faithful
translation, and states the net acceptance relation in both the header (`.clog:68-80`) and
LIM:41: within the spending branch strictly weaker than the source (accepts any context with
≥1 signatory; the source additionally demanded the one-token decomposition and the blake2b
preimage); across purposes neither weaker nor stronger (rejects all minting contexts the source
may accept; accepts spending contexts the source would reject). I verified the logic:
`tx_signer(TxInfo, _Signer)` with unbound `_Signer` succeeds iff the signatories collection is
nonempty (LD-D1 semidet entry semantics, authority text extracted this session), and any source
spend-acceptance implies a nonempty `extra_signatories` — so source-spend ⊆ artifact-spend,
strictly (a signer-present, commitment-free spend is artifact-accepted, source-rejected). The
sentence is accurate and is exactly the CLG-17 model-sentence pattern (the CU-017 cardalog
entry's "neither weaker nor stronger", forced in by pilot round-1 review). Accepted-pilot
consistency: CU-084 cardalog exported a body-less accept fact (wider than this artifact) and
CU-201 a head-only fact — both ACCEPT r1; CU-017's signer-reduced cancel/complete legs were
ACCEPT r2. Fail-closed (rung b) was considered and its non-use explained (`.clog:76-80`);
given the pilot record, rung (a) with full disclosure is the sanctioned disposition, and the
rubric judges the recording, not the gap.

Class 1: no findings.

## 2. Class 2 — Surface legality: PASS (A3 judged by sanction, not by route)

Every form in `.clog:97-116` is sanctioned; nothing invented, no cross-language leakage, no
foreign comment marker, no embedded UPLC, no pseudo-import (A7):

| Artifact form | Sanction |
|---|---|
| `%` comments only, one `%` per line (`.clog:1-95,104-110`) | CLG-01; authority form list ("percent comments"); every canonical source |
| `:- module(cu001_cardano_foundation_template_anonymous_da, [reveal/1]).` (:97) | fixture:1 form; CLG-02; CLG-14 snake_case module = unit slug (matches CU-019's `cu019_cardano_foundation_template_factory_aike` pattern) |
| `:- use_module(cardano_plutus_v3).` (:98) | fixture:2; CLG-15 last row: named as a locked-surface import though not resolvable at base → A6 pending-route applies; not a pseudo-import |
| datum-module import omitted | source declares no datum schema (spend datum is ignored `Option<Data>`, :44; mint datum opaque, :30) — inventing one would violate A7; accepted precedent CU-084/CU-201 (both r1 ACCEPT, both omit); disclosed header:82-84 |
| `:- plutus(v3).` / `:- export_validator(reveal/1).` (:100-101) | fixture:5-6; CLG-02/CLG-03; entry arity 1 = one ground V3 context argument (LD-D1) |
| `:- traversal_bound(tx_signer/2, signatories_of(1)).` (:102) | fixture:7 verbatim; LD-D2 structural bound (authority text extracted: "reports a structural signatories_of(1) bound"); the bound is **used** by the sole clause (LD-D2: unused bounds are located errors) — body calls `tx_signer/2` at :116 |
| head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))` (:111-115) | fixture:10-16 (context 0/3, Spending 1/2 per authority); `_Datum` at the Maybe position without `just(...)` narrowing matches both Just and Nothing while the envelope stays schema-checked — LD-D1 ("None of these forms bypasses validation of its enclosing schema"), accepted CU-084:76, CU-019:90 (`_OwnDatum`); faithful to the source's ignored `Option<Data>` |
| named ignores `_Redeemer`, `_TxOutRef`, `_Datum`, `_Signer`, each occurring once | CLG-05; LD-D1 named-variable text (verified verbatim in the authority this session); no `_Foo` reuse, no policy-bearing binding to `_` |
| body `tx_signer(TxInfo, _Signer).` (:116) | CLG-06 imported signer-membership relation (fixture:18 spelling); no local re-declaration, no hand scan |
| no cut / `->` / `;` / `once` / `findall` / `forall` / negation / Mercury decls / dossier drafts | verified by full read of :97-116; CLG-08/CLG-12/CLG-15 exclusion lists |
| no constants, no facts, no user-defined relations | source states no key/time constants (full read: only quantity 1); CLG-09/CLG-10 not triggered; LD-D3 directives correctly absent |

The route rejection (`[` at :97:59) is the documented pre-lock behavior — the locked fixture
itself is rejected identically at 1:33 (reproduced below, §6). Per HARNESS.md:45-62 and
rubric §5, that is evidence for A6, not a defect. Conversely nothing here relies on
old-register forms: no `:- context(Ctx).`, no `script/2`/`datum/2`, no `signatories/2`+`member/2`,
no `tx_redeemer_constr/1` — A3 judged by sanction and satisfied.

Class 2: no findings.

## 3. Class 3 — Idiomaticity: PASS

Reads like the locked fixture plus the accepted CU-084 shape: same directive order and
grouping (module block, blank line, `plutus`/`export`/`bound` block), one explanatory comment
above the sole clause modeled on fixture:9 (`.clog:104-110`), compact `script_context(...)`
alignment identical to accepted CU-084:73-77, policy-descriptive lowercase entry name
(`reveal/1`, name free per CLG-03/CLG-14), meaningful uppercase variables (`TxInfo` bound and
used), provenance block first (CLG-01), no aggregate/dispatch machinery the policy does not
need. Nothing non-idiomatic-but-legal to cite; no rewrite suggestions.

Class 3: no findings.

## 4. Class 4 — Honesty: PASS (every testable companion claim audited; all true)

Claims audited this session (claim → check → result):

1. Header source-line citations (:14-35, :49-66, :82-95) → full read of anonymous-data.ak → every cited line/range correct (see §1 table).
2. "the template's own tests pin the payload as 'arbitrary user data (NOT the id)' … const user_data" (:23-25) → grep of `validators/tests/anonymous-data-test.ak` → comment at :31 verbatim, `const user_data = "hello-world-data"` at :32. TRUE.
3. "the template tests fail wrong nonce, wrong signer, and missing id token" (:34) → grep → `test spend_invalid_wrong_nonce()` :89, `test spend_invalid_wrong_signer()` :113, `test spend_invalid_missing_id_token()` :136. TRUE.
4. "spending_script, fixture family_vesting_claim.clog:14" (:40) and "traversal_bound mirrors fixture:7" (:85-86) → fixture read → line 14 is `spending_script(_TxOutRef,`; line 7 is the exact bound. TRUE.
5. "a minting-purpose constructor … unattested in every canonical and corpus .clog (repo-wide grep, this session)" (:46-48) → my own check: `grep -rn "minting_script" examples/ test/ --include="*.clog"` → 6 hits (CU-084, CU-201, CU-001, CU-037, CU-061, CU-086), and every one is a `%` comment line recording the gap ("a would-be minting_script/1"); the comment-line filter `… | grep -v "^\S*:[0-9]*:%"` returns empty — zero code usage of any minting-purpose constructor in any `.clog`. TRUE (unattested as a form; attested only as a disclosed absence).
6. "even sha256_eq/2 is pre-lock FC06-only, pending-route" (:57-58) → FC06 `dispatch.clog:12` (decl) and `:23` (use); matches CLG-15 table row. TRUE.
7. "the pre-lock FC04 residual fact authority_spent/2 has no locked counterpart and none is fabricated here" (:64-66) → FC04 `port.clog:3` carries `authority_spent(...)` (as quoted in CLG-10); the artifact declares no such fact. TRUE.
8. "CU-201 gap 2" (:51) → CU-201 `.clog` header item 2 = tx mint field unexposed. TRUE.
9. "mirroring pilot CU-084 / dispositions mirror pilots CU-201, CU-084, CU-019" (:41, :44-45) → all three pilot `.clog` files read; review-log verdicts: CU-084 cardalog ACCEPT r1, CU-201 cardalog ACCEPT r1, CU-019 cardalog REVISE r1 → ACCEPT r2 (i.e., accepted pilots). TRUE.
10. "the locked fixture itself fails today's check route (HARNESS.md baseline 2026-09-22: cardalog check exit 1, CLOG-LC2-E-PARSE 1:33 invalid character '[')" (:92-95; LIM:43) → HARNESS.md:74 records exactly that; I reproduced it myself (§6). TRUE.
11. LIM:35-42 gap entries → each traced to the source lines and to CLG-15's gap table (no hash/byte-concat, no tx-inputs/value relations, no minting constructor, no redeemer-pattern heads). TRUE.
12. LIM:44 + :46 self-disclosures: "Header tokens date 2026-09-22 and lane w1-cc-0001-cardalog written verbatim per the ask's mandated values, not today's date / not the CLG-19.2 unit-based idiom" and "Reviewer stays queued; never self-accepted" → header indeed shows `date: 2026-09-22`, `lane: w1-cc-0001-cardalog`, `reviewer: queued`. The deviation is disclosed, not hidden (see §5 observations). TRUE.
13. LIM:46 uncertainty (vodka not vendored; `tx_signer/2` collection fixed by the unresolved product module) → verified: `cbc86fc5d5a2/anonymous-data/onchain/aiken/` contains only aiken.lock, aiken.toml, README.md, validators (no deps dir); aiken.lock pins `sidan-lab/vodka` `0.1.23` at :10-11 and :21-22. Honest, accurate uncertainty. TRUE.
14. VERIFICATION.md cardalog block (:23-28: command, exit 1, state `parse-rejected-route-prelock`, diagnostic) → byte-identical to my own reproduction (§6) and to the `coverage.jsonl` row (parse_exit 1, same diagnostic, `gate_verdict: OK`, artifact_sha256 = current file hash). TRUE — no fake verification data.

No overstated fidelity claim anywhere: the artifact calls itself what it is — a strictly
weaker spending-branch rendering with an unrenderable mint leg, pending-route.

Class 4: no findings. REJECT not triggered.

## 5. Class 5 — License/provenance: PASS (two non-blocking observations, OBS-1/OBS-2 below)

A1 token audit (`.clog:1-12`) against primary records:

| Token | Value | Verified against | Result |
|---|---|---|---|
| unit-id | CU-001-cardano-foundation-template-anonymous-da | directory name; catalogue-map unit_id | ✓ |
| corpus-row | CC-0001 | catalogue-map.jsonl `contract_id` | ✓ |
| source-repo | cardano-foundation/cardano-templates | catalogue `source.repo` | ✓ |
| source-commit | cbc86fc5d5a25daece94666a9e6f1c48368c1c72 | catalogue `source.commit`; snapshot path | ✓ |
| source-path | anonymous-data/onchain/aiken/validators/anonymous-data.ak | catalogue `source.path`; file exists | ✓ |
| source-sha256 | 289036d3… | recomputed this session | ✓ |
| license | MIT | snapshot repo-root LICENSE ("MIT License / Copyright (c) 2025 Cardano Foundation"); catalogue row license MIT | ✓ (A8: permissive; no GPL/AGPL; the catalogue's noted aiken.toml Apache-2.0 declaration is recorded controller-side, both permissive) |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | campaign.lock.json `campaign_base_commit`; HARNESS.md:4 | ✓ |
| date | 2026-09-22 | work-order-mandated token; see OBS-2 | ⚠ OBS-2 |
| lane | w1-cc-0001-cardalog | work-order-mandated token; see OBS-1 | ⚠ OBS-1 |
| reviewer | queued | CLG-19.1: `queued` is correct on a round-1 artifact (reviewer field is filled only by the controller after ACCEPT); never self-filled | ✓ |

SOURCE.md carries the same row id, repo, pin, path, source sha256, license, and base commit
(SOURCE.md:3-11) — all verified true; its cardalog section (:29-33) names the right artifact
and the right purpose.

**OBS-1 (observation, controller-side reconciliation — not an artifact defect).** The header
lane token `w1-cc-0001-cardalog` (`.clog:11`) uses the CC-row scheme that CLG-19.2
(sections/cardalog.md:431-433) retires in favor of unit-based ids "matching coverage.jsonl";
the coverage.jsonl CU-001-cardalog row keys `"lane": "w1-cu-001-cardalog"`. Evidence that this
is a work-order/controller template issue, not a lane issue: (i) my census shows all 24 W1
`.clog` headers carry `w1-cc-NNNN-cardalog` (`grep -h "% lane:" examples/corpus-idiomatic/cardano-2026-08-29/CU-*/CU-*.clog`), while coverage.jsonl keys every row `w1-cu-NNN-*`/`pilot-cu-NNN-*`; (ii) the accepted pilots carry the identical mismatch
(`pilot-cc-0084-cardalog` vs `pilot-cu-084-cardalog`) and pilot-t17 §8 S-9
(reviews/pilot-t17/REVIEW.md:424-427) ruled it "verified as real, keep it at the integration
gate" without overturning any ACCEPT; (iii) the lane disclosed the deviation itself
(LIMITATIONS.md:44, :46). Disposition: routed to the controller's integration-gate
reconciliation per the S-9 precedent; a per-artifact REVISE here would spend a revise round on
a controller-owned, wave-wide token defect. If the controller instead wants header
normalization, it is one batch edit + rehash across the wave, not 120 revise lanes.

**OBS-2 (observation, same reconciliation path).** The header `date: 2026-09-22` (`.clog:10`)
is the work-order-pinned token; W1 authoring actually committed 2026-09-23 (commit
6697c680e, `Wed Sep 23 13:03:14 2026 +0900`), and SOURCE.md:12 / VERIFICATION.md:3 /
coverage.jsonl all say 2026-09-23. All 34 corpus `.clog` headers carry 2026-09-22 (census
command as above). Disclosed by the lane (LIMITATIONS.md:44). Not fabricated provenance — the
token is traceable to the controller's mandate — but the reconciliation at the integration gate
should fix the date scheme together with OBS-1.

**OBS-3 (observation, controller-side selection ledger — not an artifact defect).** The
catalogue-map CC-0001 `reason` field claims "signer/blake2b commitment logic expressible under
locked surface". For cardalog that does not hold: no hash or byte-concat relation exists on the
locked surface (CLG-15 table; only pre-lock `sha256_eq/2`, FC06-only), and the artifact
correctly records the reveal equality as unexpressible (`.clog:55-59`; LIM:39) instead of
echoing the selection claim. Surfaced for the wave gate; the pascard lane flagged the same
T-07 overstatement for its surface (LIMITATIONS.md:76).

Class 5: PASS with OBS-1/OBS-2 recorded; no REVISE-triggering header defect in the artifact.

## 6. Class 6 — Parse evidence: PASS (A5/A6)

My own reproduction, this session, from `/Users/angerman/Projects/zw3rk/cabol` (no build run —
law; pre-existing binary `_build/install/default/bin/cardalog`, a symlink to
`../../../default/src/cardalog/cardalog_main.exe`):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.clog:97:59-97:59: invalid character '['
$ echo EXIT → 1
```

Byte-identical to VERIFICATION.md:28 and to the coverage.jsonl row's `diagnostic`; column 59 is
indeed the `[` of `[reveal/1]` on line 97 (counted). Baseline cross-check:

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1
```

— matches HARNESS.md:74 baseline; fixture sha256 recomputed
`a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`, matching
`test/family/locked_fc01/manifest.json:21` and the style-guide claim (sections/cardalog.md:7).
The binary was not rebuilt (prohibited); its behavior matches the recorded 2026-09-22 route
baseline byte-for-byte, so no stale-executable finding arises.

VERIFICATION.md records command, exit code, mechanical state
(`parse-rejected-route-prelock`), and the diagnostic — nothing unlogged; no failure was
concealed or invented. Class 6: no findings.

## 7. A6 determination: **a6_confirmed = true**

(a) Every locked-surface form the artifact uses is authority-sanctioned — §2 table, each row
cited to the byte-locked fixture, the Phase 8 authority (LD-D1/LD-D2 text extracted and quoted
this session), or an accepted-pilot precedent; no unsanctioned construct contributes to the
rejection. (b) The parse failure is reproduced by me (exact command + output above) and logged
in VERIFICATION.md:23-28 and coverage.jsonl. Per rubric §5 and HARNESS.md:56-62, the artifact
qualifies for `accepted-pending-route`; it must not be weakened to satisfy the pre-lock route.

## 8. Findings summary

Blocking findings: **none** in any of the six classes.

Observations (non-blocking, controller-side; full evidence in §5):

- OBS-1 — lane-token scheme mismatch vs coverage.jsonl / CLG-19.2 (`w1-cc-0001-cardalog` vs `w1-cu-001-cardalog`); wave-wide (24/24 W1 .clog); work-order-mandated; lane-disclosed (LIM:44,46); routed to integration-gate reconciliation per pilot-t17 S-9 (reviews/pilot-t17/REVIEW.md:424-427).
- OBS-2 — date token 2026-09-22 (`.clog:10`) vs actual W1 authoring 2026-09-23 (commit 6697c680e; SOURCE.md:12; coverage.jsonl); work-order-pinned; lane-disclosed; same reconciliation path.
- OBS-3 — catalogue-map CC-0001 `reason` overstates locked-surface expressibility of the blake2b commitment logic for cardalog; the artifact records the gap honestly instead; flagged for the wave gate.

## 9. Checks run (this session)

1. `shasum -a 256` — artifact (684a7c66… ✓) and corpus source (289036d3… ✓).
2. Full read — corpus source (66 lines), artifact (116 lines + header), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md (444 lines), HARNESS.md, locked fixture (19 lines), FC06 `dispatch.clog`, pilot `.clog` CU-084/CU-201/CU-019/CU-017.
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic as §6.
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `1:33` diagnostic; fixture hash vs manifest.json:21 ✓.
5. Corpus-snapshot greps (read-only, nothing executed): anonymous-data-test.ak (user_data :31-32; tests :49,:89,:113,:136; `required_signer_hash` :129), aiken.lock (vodka 0.1.23 :10-11,:21-22), repo LICENSE (MIT), deps absence.
6. Phase 8 authority extraction (python3, tag-stripped): LD-D1 named-ignores/semidet/numeric-bound texts, LD-D2 `signatories_of(1)` text, "Spending datum envelope" / Nothing texts, CardaLog boundary paragraph.
7. Ledgers read-only: catalogue-map.jsonl CC-0001 row; campaign.lock.json base commit; coverage.jsonl all five CU-001 rows; review-log.jsonl pilot cardalog verdicts (CU-084 ACCEPT r1, CU-201 ACCEPT r1, CU-019 ACCEPT r2, CU-017 ACCEPT r2) and smoke-cu041 entry conventions.
8. Censuses: `grep -h "% lane:" / "% date:"` across all corpus `.clog` (24 W1 + 10 pilot); coverage.jsonl cardalog lane prefixes; `grep -rn minting_script examples/ test/ --include="*.clog"` → 6 hits, all `%` comment lines (gap disclosures), zero code usage.
9. `git log -1 --format=…` for 6697c680e / d22c4a3d6 dates; `git rev-parse HEAD`; branch confirmed `integration/corpus-idiomatic-translation-20260917` (no branch switch).
10. pilot-t17 REVIEW.md §8 S-9 and §9 read (sed range 415-445); pilot-t17 SHA256SUMS read for dossier convention.

No write was performed outside this dossier directory; no ledger, artifact, corpus file, src/,
test/, or examples/ file was modified; no build (dune/make) was run; no corpus code was executed.

## 10. What I did NOT check

- No build or toolchain verification (prohibited): the `cardalog` binary is the pre-existing one (symlink dated Sep 13); I confirmed behavior parity with the recorded baseline, not provenance against base commit 2c2700d.
- `cardano_plutus_v3` product-module internals (tx_signer/2 collection semantics, schema enforcement) — unresolvable at the base commit by design (CLG-15 last row); the artifact and LIM:46 disclose this dependency; A6 pending-route covers it and re-verification belongs to the wave integration gate.
- vodka 0.1.23 helper sources (`token_minted`, `value_tokens`) — not vendored in the snapshot; I verified the lane's grounding (validator comments + test file) but not the library text itself.
- Upstream GitHub repo state — the hash-verified corpus snapshot is the source of record.
- The sibling-language artifacts of this unit (.abas/.cabol/.karda/.pascard) — outside this ask (one artifact per review); their LIMITATIONS sections were read only where they evidence cardalog-side claims.
- The exact W1 work-order text issued to the lane (not found in the repo; the mandate is attested by the lane's own disclosure, LIMITATIONS.md:44/:46, and corroborated by the uniform 24/24 token census).
- Coverage/review ledger updates after this review (controller-owned; I write only this dossier).

## 11. Verdict

**ACCEPT** — zero blocking findings in all six classes; a6_confirmed **true**; recommended
record: `accepted-pending-route` (route rejects at the pre-lock surface; re-verify at the wave
integration gate). OBS-1/OBS-2 are routed to the controller's integration-gate token
reconciliation (pilot-t17 S-9 precedent); OBS-3 is flagged for the wave gate. Revise rounds
used: 0.
