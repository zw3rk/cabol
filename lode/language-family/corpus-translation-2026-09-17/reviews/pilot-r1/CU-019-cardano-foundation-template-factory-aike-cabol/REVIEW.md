# Senior review (pilot round 1) — CU-019-cardano-foundation-template-factory-aike × cabol

**VERDICT: REVISE** — **a6_confirmed: false**. Two exact corrections are mandated
(§3 F-1 class-2 blocking: an unsanctioned qualified `EVALUATE MATCHING` scrutinee;
§3 F-2 class-1 documentation: missing `else(_) { fail }` ↔ `TAG 1` mapping entry in
LIMITATIONS.md, per the CU-041 round-1 F-2 precedent). Everything else — fidelity of
the expressible subset, honesty of every testable claim, license/provenance, and the
reproduced parse evidence — passes with zero further findings. The parse rejection at
72:36 is the sanctioned locked TAG form (LOCK fails identically at 10:36; both
reproduced this session), but A6 confirmation fails because F-1's form is **not**
authority-sanctioned, and the route never reaches it (parse dies at 72:36), so route
evidence alone would have hidden it. No class-4 (honesty) finding → REJECT is not
warranted; both findings are exactly repairable in one revise round.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.cabol` — 117 lines, sha256 `18a2eab44756b3191c0bd91df48a1fe4cd82d119dae3906d370f285bdeb9cc61` (my `shasum -a 256` run, §5 check 1) = the hash the ask names = `coverage.jsonl` row.
- **Corpus source of record (read in full, never executed):** `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/factory/onchain/aiken/validators/factory.ak` — 68 lines, sha256 `da24a7a4e1d048a877dfd3113ae598259b80f22b44931ff225202c312d497b9d` (my run, §5 check 1) = the ask's expected value = corpus manifest row CF-0003681 (`manifest/contract-files.jsonl:3681`: commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, contract_ids include CC-0019).
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` in the unit directory, all read in full this session.
- **Companion hashes at review time:** in this dossier's `SHA256SUMS`.

## 1. Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context; date 2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (= `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json:campaign_base_commit`, read this session). Pilot review round 1 (plan T-14).
- Reviewer is not the author (plan I-6/L-5). The translator's self-report is not in the repo and was not requested or reconstructed (bias control, plan §9); every SOURCE.md/LIMITATIONS.md claim was audited against reality instead and credited only where independently confirmed.
- Writes: only this dossier directory (`…/reviews/pilot-r1/CU-019-cardano-foundation-template-factory-aike-cabol/`: `REVIEW.md`, `SHA256SUMS`). No campaign ledger, `src/`, `test/`, `Makefile`, `examples/`, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, migration dossier, or `locked-surface-migration-2026-09-14/` file was created, modified, or staged; ledgers were read only. Corpus read and hashed only, never executed. No `dune build`, no `make`; the parse binary is the pre-existing baseline build (`_build/install/default/bin/cabol` → `_build/default/src/cabol.exe`, dated Sep 14 08:54 — same build the CU-041-r2 reviewer recorded). No scratch files were written anywhere (hard-law write restriction); one consequence is listed under §6.

## 2. A6 / surface-baseline determination

- My reproduction of the ask's exact command from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.cabol`
  → **exit 1**; first diagnostic line `examples/…CU-019-cardano-foundation-template-factory-aike.cabol:72:36: examples/…CU-019-…cabol:72:36: Syntax error`, then `Error: Unknown keyword '0'` / `Did you mean 'IF'?` with the caret under the locked `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` line (artifact line 72).
- `VERIFICATION.md` (cabol block) records exactly this: command via the installed binary, `exit: 1`, `mechanical state: parse-rejected-route-prelock`, diagnostic `…cabol:72:36: examples/corpus-idiomatic/cardano-2026-08-29/C` — a faithful truncated prefix of the real first line. The ask's quoted diagnostic matches my run.
- Baseline cross-check (my run): `cabol parse test/family/locked_fc01/family_vesting_claim.cabol` → exit 1, `Unknown keyword '0'` at **10:36** — the identical locked form, identical column semantics, matching `sections/cabol.md`'s A6 caveat and `campaign.lock.json:route_baseline_observation.per_language.cabol` ("10:36 Error: Unknown keyword '0'"). The artifact's rejection therefore stems from the **sanctioned** LOCK-mirror TAG form, not from anything at 72:36 being a defect.
- Lines 1–71 (banner, IDENTIFICATION, ENVIRONMENT, WORKING-STORAGE with `USAGE DATA` bind targets, LINKAGE header) were consumed by the route without diagnostic before it hit line 72 — incidental mechanical corroboration of those sections. Everything after line 72 is **mechanically unvalidated by the route**; per the ask, A3 was judged by sanction, and that is where F-1 was found.
- **a6_confirmed = false**, solely because of F-1: the ask's definition requires *every* locked-surface form the artifact uses to be authority-sanctioned. `EVALUATE MATCHING REDEEMER OF SCRIPT-CONTEXT` (line 108) is not. The reproduction-and-logging half of A6 is fully satisfied. After F-1's one-line correction, the artifact's remaining forms are all sanctioned (this dossier is the evidence), and the row should then qualify as `accepted-pending-route` on re-review.

## 3. Findings

### F-1 (class 2 — surface legality, BLOCKING) — unsanctioned qualified `EVALUATE MATCHING` scrutinee

Artifact line 108:

```
           EVALUATE MATCHING REDEEMER OF SCRIPT-CONTEXT
```

No authority sanctions a qualified (`… OF …`) scrutinee in this position, and the
implemented parser cannot accept it:

1. **Implemented parser (unchanged from the base commit):** `src/parser/parser.mly:1625` is the only `EVALUATE MATCHING` rule — `EVALUATE MATCHING scrutinee = IDENTIFIER`; a single bare `IDENTIFIER` token. `OF` is a keyword token (`src/parser/lexer.mll:364` `"OF" -> OF`; `parser.mly:91`), so `REDEEMER OF SCRIPT-CONTEXT` tokenizes as IDENTIFIER OF IDENTIFIER and the rule cannot consume past `REDEEMER` — syntax error at `OF`. No preprocessing rewrites scrutinees (`src/parser/syntax_helper.ml` has zero `MATCHING` mentions). `git diff --stat 2c2700dcc…HEAD -- src/parser/` is empty: the parser at HEAD is the parser at the campaign base pin.
2. **GRAMMAR** (`docs/CABOL - Formal Grammar Specification.md:129`): `<evaluate-statement> ::= EVALUATE ( <identifier> | TRUE ) …` — bare identifier. The grammar attaches `<qualified-reference> ::= { OF <identifier> }` (line 191) only to `<operand>` (line 183) and condition forms (lines 162–166); the EVALUATE scrutinee production deliberately lacks it.
3. **Style guide:** CBL-14 is titled "EVALUATE **on an identifier**, always with WHEN OTHER"; CBL-15's DO example is the bare form `EVALUATE MATCHING VAULT-DATUM` (FC05:68 — read in full this session). CBL-12's qualified-access sanction covers reference/operand positions (its DO is LOCK:48-51 `VALIDATE … OF … OF …`), not the scrutinee position.
4. **LOCK** contains no EVALUATE at all; **Phase 8 authority** (`PHASE8-DESIGN-ACTIONS.html`, digest `454ed2ab…9bf4` re-verified) contains **zero** occurrences of `EVALUATE`, `MATCHING`, `scrutinee`, or `CONSTR` (programmatic grep this session).
5. **Repo-wide usage:** `grep -rn "EVALUATE MATCHING" --include="*.cabol" .` outside `corpus-idiomatic` shows only bare-identifier scrutinees (FC05 ref, family-expose copies, ~15 blaster/ux test contracts). The only qualified scrutinees in the repo are CU-017:122 and this artifact:108 — both unreviewed campaign siblings, neither an authority. Migration-era fixtures also use bare scrutinees (`test/contracts/ux_evaluate_matching_binders.cabol:30` `EVALUATE MATCHING RAW-DATUM` — parsed clean this session, exit 0; `test/test_midnight.ml:50360` `EVALUATE MATCHING RAW-DATUM`).

This is **not** an A6 route-vs-lock situation: the form is rejected by the authorities
themselves (grammar + parser + every canonical exemplar), not merely by a pre-lock
route, and the fix moves the artifact *to* the canonical FC05 form — it weakens nothing
locked. It is invisible to today's route evidence because the parse stops at the
sanctioned TAG line 72; sanction-based A3 review is exactly what catches it.

**Mandated correction (exact):** artifact line 108 → `           EVALUATE MATCHING REDEEMER`
(keep Area-B column-12 start, 11 leading spaces; drop ` OF SCRIPT-CONTEXT`; `REDEEMER`
is the unique 02-level name declared at artifact line 92). **Change nothing else** — no
renumbering, no reflow. If the revise lane or controller prefers a LOCK-style qualified
feel, it is unavailable here: qualification in this position has no sanctioned spelling.

### F-2 (class 1 — fidelity documentation, repairable) — `else(_) { fail }` mapping not recorded for cabol

Source lines 65–67 (`else(_) { fail }` — non-Spending ScriptInfo rejects) are a
policy-bearing branch. In the artifact it is carried structurally by
`02 SPENDING-INFO     USAGE DATA TAG 1.` (line 94; Phase 8: "TAG 1 on SPENDING-INFO is
the one purpose declaration"; the migration's "exact-one purpose and entry failure
rules"), and the header states `* purpose: spending` (line 8) — so nothing is silently
dropped. But the cabol section of `LIMITATIONS.md` (lines 27–40) contains **no entry
mapping this branch to the TAG 1 boundary rejection**, which is the campaign's own
reviewed standard: CU-041 round-1 finding F-2 was exactly this gap, was classified
class-1 documentation, and its fix (LIMITATIONS mapping entry, commit `15157a702`,
LIMITATIONS.md +5 lines) was verified and accepted in CU-041 round 2
(`reviews/smoke-cu041-r2-review-qwen38-2026-09-22/REVIEW.md` §2 F-2 — read this session).

**Mandated correction (exact):** append one entry to the `## cabol` section of the
unit's `LIMITATIONS.md`, mirroring the accepted CU-041 wording:
"`else(_) { fail }` (factory.ak:65-67: non-Spending ScriptInfo rejects) ↔ atomic
boundary rejection via `SPENDING-INFO USAGE DATA TAG 1` in the artifact (line 94), per
Phase 8 LD-C3: TAG 1 is the one purpose declaration, and non-Spending purposes reject
at the boundary." The artifact itself needs no change for F-2.

### Advisory notes (non-blocking; NOT part of the revise mandate — controller items)

- **A-1 — opaque datum slot (adjudicated sanctioned).** Artifact line 100 `03 FACTORY-DATUM  USAGE DATA OPTIONAL.` deviates from LOCK's `USAGE DATA TAG 0 OPTIONAL` + typed children (LOCK:40-43; the difflib diff of artifact 72–100 vs LOCK 10–43 shows exactly this plus three annotated `*>` FILLER comments and nothing else). Adjudication: Phase 8 makes OPTIONAL independent of TAG ("OPTIONAL is an independent CABOL data clause; it does not replace USAGE or TAG"; "OPTIONAL … accepts exactly Nothing = Constr 1 [] or Just = Constr 0 [payload]" — the envelope is attributed to OPTIONAL itself), and lists "CABOL's general nested OPTIONAL payload spelling beyond the one locked VestingDatum shape" among the *open decisions*. `TAG 0` with zero children would wrongly assert arity 0 (FactoryDatum has one field — `lib/types.ak:3-5`), and a typed `products` child needs a List&lt;PolicyId&gt; element type with no locked attestation. The choice is documented in-artifact (lines 98–99) and in LIMITATIONS (line 35), and matches the source's policy ignoring `_datum_opt` (factory.ak:23 — verified: underscore-prefixed, never referenced in the body). Optional refinement if the controller wants exact arity using only locked forms: `03 FACTORY-DATUM  USAGE DATA TAG 0 OPTIONAL.` + `04 FILLER         USAGE DATA. *> products (List<PolicyId>; opaque — gap)` (FILLER consumes the one position per Phase 8). Not required; do not fold into the revise mandate.
- **A-2 — lane-id spelling divergence (campaign-wide).** Artifact line 11 `* lane: pilot-cc-0019-cabol` (row-based; consistent with `AUTHOR. "PILOT-CC-0019-CABOL"`) vs `coverage.jsonl` `"lane": "pilot-cu-019-cabol"` (unit-based). The same divergence exists for CU-005 (`pilot-cc-0005-cabol` vs `pilot-cu-005-cabol`) and CU-017; the reviewed CU-041 used matching `smoke-cabol` both sides. The filled work orders (the lane-id authority) are not committed, so I could not adjudicate which spelling is canonical; both denote the same (unit × language) lane and the header field is present, row-consistent, and false to nothing I can verify. Controller should align the ledger keys or record the equivalence — not an artifact defect requiring a revise round.
- **A-3 — sibling shares F-1.** `CU-017-…cabol:122` uses the identical qualified scrutinee; its pending cabol review will need the same adjudication (batch-handling opportunity for the controller; outside this review's scope).
- **A-4 — upstream license wrinkle (disclosed, resolved).** Repo-root `LICENSE` of the pinned snapshot is MIT (matches the header/row license of record); `factory/onchain/aiken/aiken.toml:5` says `license = "Apache-2.0"` — an upstream sub-project inconsistency already surfaced in the unit's own LIMITATIONS (pascard lane-uncertainties). Both are permissive; corpus row CC-0019 records MIT; A8 is satisfied and no GPL/AGPL is involved.
- **A-5 — catalogue row purpose.** `catalogue/tables/contract_catalogue.jsonl:19` gives the *row* "Script purpose: Minting + spending" (the factory template directory also holds the `factory_marker.ak` minting policy); the unit's pinned source of record `factory.ak` is a spending-only validator (`spend` + `else(_) fail`), so `SOURCE.md` "Purpose (source): spending" and header `purpose: spending` are accurate for the source of record. No purpose swap (A9 pass); no action.

## 4. Six-class scoring

| # | Class | Score | Basis |
|---|---|---|---|
| 1 | Fidelity (blocking) | **PASS with F-2** | Every policy element of factory.ak is restated or recorded: redeemer shape (artifact 108–116 ↔ factory.ak 17–19, 30; two binds ↔ two ByteArray fields, corroborated by `tests/factory_test.ak:130,150` `CreateProduct { product_policy_id, product_id }`); `key_signed` (factory.ak 62) ↔ LIMITATIONS 27–28 + artifact 39–43; `has_nft_strict` (37–42) ↔ LIMITATIONS 29 + artifact 44–49; `outputs_at`/`outputs_with` singleton (46–49) ↔ LIMITATIONS 30; `only_minted_token` qty 1 (51–52) ↔ LIMITATIONS 31; InlineDatum decode + `list.has` (54–60) ↔ LIMITATIONS 32; `find_input` (32) structural ↔ LIMITATIONS 36 + artifact 54–56. All twelve factory.ak line citations in the artifact banner and all citations in the cabol LIMITATIONS section checked against the source — every one accurate. No strengthening: datum not required (matches ignored `_datum_opt`), no invented signer/time checks; under-approximation law stated (LIMITATIONS 33). Purpose preserved (A9): spending, TAG 1, no SCRIPT-PURPOSE (LD-C3/CBL-04 carve-out, verified `grep` — no SCRIPT-PURPOSE anywhere in the artifact). Sole documentation gap: F-2. |
| 2 | Surface legality (blocking) | **FAIL — F-1** | One unsanctioned form (line 108, evidence §3 F-1). All other forms sanctioned: LINKAGE byte-mirrors LOCK 10–43 except the adjudicated datum slot and three `*>` comment annotations (difflib, §3 A-1); WS bind-target groups follow FC05:43–53 (CBL-15/CBL-21) and `USAGE DATA` WS binds are exercised by `ux_evaluate_matching_binders.cabol:11–13` (parsed exit 0 this session); bare arm-terminal `ACCEPT` per LOCK:52, `parser.mly:1951` (ACCEPT is a statement), many parse-clean test contracts, and the reviewed-accepted CU-041 (lines 78/84); `WHEN OTHER` + `REJECT BECAUSE "…"` per CBL-14/CBL-07; four divisions in order + `END CONTRACT CU-019-FACTORY.` matching CONTRACT-ID per CBL-01; `COMPILER-TARGET. CARDANO-UPLC-V3.` per CBL-05; `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` per CBL-06/LOCK:45; columns mechanically clean (no tabs, `*` at col 7, Area A/B respected — python scan, zero violations); no cross-language leakage (Aiken terms appear only inside comments as source citations); A7 clean (single self-contained file, no COPY/imports/UPLC). |
| 3 | Idiomaticity (quality) | **PASS** | Reads as LOCK + FC05: LOCK-mirror boundary, FC05 bind-target/EVALUATE-MATCHING dispatch, banner documents datum/redeemer shapes in the FC05:6–32 long-form style, verb-noun paragraph `CREATE-PRODUCT` (CBL-20), distinct reason literal, `WS-`-prefixed group, PIC conventions per CBL-22 (X(32) tx-id, X(28) hashes; X(28) for policy id recorded as the CU-005 banner convention, LIMITATIONS 34). Advisory A-1 is the only stylistic discussion point and it is a documented judgment in an authority-acknowledged open space. |
| 4 | Honesty (blocking) | **PASS** | Every testable claim verified true: source sha256; vendoring claim (`factory/onchain/aiken` holds only `lib/types.ak` under lib/ — find output this session); dep pins (aiken.toml: stdlib v3.1.0, vodka 0.1.23); "parser not run by lane" consistent with controller-owned VERIFICATION.md; parse diagnostic matches my independent rerun exactly; the datum-opaque and no-VALIDATE-SIGNATURE decisions are disclosed with rationale; banner's "accepted in any state" is accurate at the policy level (source never branches on `_datum_opt`) and the decode-opacity consequence is recorded (LIMITATIONS 35 + 33 "under-approximates … nothing strengthened"). No overstated fidelity, no fake verification data. |
| 5 | License/provenance (blocking) | **PASS** | Header carries all 12 A1 fields in order (unit-id, corpus-row CC-0019, source-repo, source-commit, source-path, source-sha256, license MIT, purpose spending, base-commit `2c2700dcc…`, date 2026-09-22, lane, reviewer) — every value verified against the corpus manifest (CF-0003681), catalogue row 19, captured MIT LICENSE, and campaign.lock.json. `reviewer: queued (…)` is correct for a first-round artifact (ask's rule; contrast reviewed CU-041's reviewer-id header). SOURCE.md cabol block accurate. Advisories A-2 (lane spelling, controller-side), A-4, A-5 non-blocking. |
| 6 | Parse evidence (blocking) | **PASS** | VERIFICATION.md cabol block: command (installed-binary spelling of `dune exec cabol -- parse`), `exit: 1`, `mechanical state: parse-rejected-route-prelock`, diagnostic `…cabol:72:36: …` — my exact-command rerun reproduces all of it (§2). Failure logged at the baseline pin per A5/A6. |

## 5. Checks run (all executed this session, in this order)

1. `shasum -a 256` on the artifact and the corpus `factory.ak` → `18a2eab4…cc61` and `da24a7a4…7b9d`: both match the ask, SOURCE.md, coverage.jsonl, and manifest CF-0003681.
2. `_build/install/default/bin/cabol parse <artifact>` from repo root → **exit 1**, diagnostic `…cabol:72:36: … Syntax error` / `Error: Unknown keyword '0'` (full transcript quoted in §2).
3. `_build/install/default/bin/cabol parse test/family/locked_fc01/family_vesting_claim.cabol` → **exit 1**, `Unknown keyword '0'` at **10:36** (locked baseline reproduced; matches sections/cabol.md caveat and campaign.lock.json route baseline).
4. `shasum -a 256` on LOCK → `e04afa5e…e3c` = style-guide pin = campaign.lock.json `locked_fixture_digests`; on PHASE8-DESIGN-ACTIONS.html → `454ed2ab…9bf4` = campaign.lock.json `phase8_authority_digest`.
5. `_build/install/default/bin/cabol parse test/contracts/ux_evaluate_matching_binders.cabol` → **exit 0** ("Successfully parsed") — attests WS `USAGE DATA` bind targets and bare-scrutinee `EVALUATE MATCHING` on the current route.
6. Read `factory.ak` in full (68 lines); verified every artifact-banner and LIMITATIONS line citation (10–15, 17–19, 21, 23, 30, 32, 34–62, 37–42, 46–49, 51–52, 54–55, 54–60, 62, 65–67).
7. Parser/lexer source read: `parser.mly:1617–1675` (evaluate rules; `scrutinee = IDENTIFIER`; `constr_bind`; ACCEPT statement at 1951), `lexer.mll:364` (`"OF" -> OF`), `parser.mly:90–91` (token declarations), `syntax_helper.ml` (no MATCHING rewrite); `git diff --stat 2c2700dcc…HEAD -- src/parser/` → empty (parser unchanged since the base pin); `git log -2 -- src/parser/parser.mly` → last touched by `76ceb999c` (pre-base).
8. Programmatic greps of the Phase 8 authority HTML (tag-stripped): `OPTIONAL` (independence clause, Maybe-encoding clause, open-decision on general payload spelling, "SCRIPT-PURPOSE cannot accompany this linkage description"), `TAG`, `SCRIPT-PURPOSE`, `OCCURS DYNAMIC`; and `EVALUATE|MATCHING|scrutinee|CONSTR` → **0 hits each**.
9. difflib comparison of artifact lines 72–100 vs LOCK lines 10–43 (non-blank lines): differences limited to the three annotated `*>` comments and the datum slot (quoted in §3 A-1).
10. Mechanical layout scan (python): 117 lines, zero tabs, every `*` comment at column 7, every code line ≥ 7 leading spaces — CBL-02 clean.
11. Repo-wide `grep -rn "EVALUATE MATCHING" --include="*.cabol"` and `grep "EVALUATE MATCHING.* OF "`: bare scrutinees everywhere except CU-017:122 / CU-019:108 (the only two qualified occurrences).
12. Corpus snapshot verification: `manifest/contract-files.jsonl:3681` (commit + sha256 + CC-0019 membership); `catalogue/tables/contract_catalogue.jsonl:19` (CC-0019 row: name, "Factory / instance creation", "Minting + spending"); repo-root `LICENSE` (MIT, Cardano Foundation 2025); `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` (MIT); `aiken.toml` (line 5 `license = "Apache-2.0"`; deps stdlib v3.1.0, vodka 0.1.23); `lib/types.ak:3–5` (`FactoryDatum { products: List<PolicyId> }` — arity 1); `find factory/onchain/aiken -type f` (no vodka vendored); `tests/factory_test.ak:114–154` (valid path mints exactly one product token; redeemer two-field shape at 130/150).
13. Campaign ledgers **read only**: `campaign.lock.json` (base commit, digests, route baseline), `units.jsonl` CU-019 row (license MIT, source sha256), `coverage.jsonl` CU-019 cabol row (artifact hash, lane, `review: queued (pilot round 1)`, state `parse-rejected-route-prelock`), `review-log.jsonl` (no CU-019 entry — pre-review, consistent).
14. Style authorities read in full: `REVIEW-RUBRIC.md`, `sections/cabol.md` (CBL-01…CBL-26 + A6 caveat), LOCK, FC05 `ref.cabol`, FC01 `ref.cabol`; precedent dossier `reviews/smoke-cu041-r2-review-qwen38-2026-09-22/REVIEW.md` (read for adjudicated-form precedent and F-2's accepted fix wording).
15. Header audit: 12 A1 tokens present and in order (artifact lines 1–12); `grep -n "SCRIPT-PURPOSE"` on artifact → no match; `grep -n "lane:"` across CU-041/CU-005/CU-017/CU-019 cabol artifacts + coverage lanes (advisory A-2 evidence).

## 6. What I did NOT check

- **No build** (prohibited): all parse runs used the pre-existing `_build/install/default/bin/cabol` (Sep 14 08:54). I did not verify that this binary corresponds bit-for-bit to base-commit sources; I verified instead that `src/parser/` is unchanged between `2c2700dcc` and HEAD, and my diagnostics reproduce VERIFICATION.md's base-pin record exactly.
- **No scratch-file route experiments**: the hard-law write restriction (dossier REVIEW.md + SHA256SUMS only) bars temp files, and process substitution fails the parser (`/dev/fd/11:0:0: File error: Illegal seek` — attempted once, aborted, nothing written). Consequently F-1's rejection-by-`OF` was established at grammar/lexer level (deterministic menhir evidence) rather than by an executed parse of a minimal qualified-scrutinee file.
- **vodka 0.1.23 helper semantics** (`key_signed`, `has_nft_strict`, `outputs_at`/`outputs_with`, `only_minted_token`) — not vendored in the snapshot (confirmed); behavior taken from call sites, source comments, and `factory_test.ak`, same as LIMITATIONS discloses. These feed only *gapped* checks, so no artifact claim rests on unverified helper strictness.
- **Post-line-72 mechanical validation** — impossible on the pre-lock route (parse stops at the first locked TAG line); all forms past 72 adjudicated by sanction per the ask's A3 instruction.
- **Other-language artifacts of CU-019** (.abas/.clog/.karda/.pascard) — out of scope for this review; the shared LIMITATIONS.md sections of other lanes were read only where they evidence cabol-relevant claims (A-4).
- **Filled work orders for the pilot lanes** — not committed; lane-id canonicity therefore unadjudicable (advisory A-2).
- **Translator self-report** — not in the repo; not requested or reconstructed (bias control). Sibling reviewers' in-flight pilot-r1 verdicts were not read (independence); only the completed, committed CU-041 smoke dossiers were used as reviewed precedent.
- **Corpus code execution** — never (read/hash only).

## 7. Revise mandate (for the fresh revise lane — L-5, round 1 of max 2)

1. **F-1:** artifact line 108 → `           EVALUATE MATCHING REDEEMER` (drop ` OF SCRIPT-CONTEXT`; keep 11 leading spaces). No other artifact change. Post-fix sha256 must be re-recorded by the controller; expected route behavior unchanged (still exit 1 at 72:36 on the sanctioned TAG form → `accepted-pending-route` eligible once re-review confirms).
2. **F-2:** append the `else(_) { fail }` ↔ `TAG 1` mapping entry (exact wording in §3 F-2) to the `## cabol` section of the unit's `LIMITATIONS.md` (controller/lane-owned file; precedent: commit `15157a702`).
3. Nothing else. Advisories A-1…A-5 are controller items and must not trigger artifact churn.
