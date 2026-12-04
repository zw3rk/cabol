# REVIEW — CU-104-opshin-example-lp-minting-policy × cardalog (W3 round 1)

**Verdict: ACCEPT** (accepted-pending-route per A6 — a6_confirmed = true; today's
`cardalog check` route rejects the locked surface, reproduced below)
**Reviewer:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
context, reasoning max — review provider per the user's 2026-09-28 direction after
the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet §2).
**Date:** 2026-09-27 (review session). **Campaign base commit:**
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified present: `git log --oneline -1
2c2700dcc…` → `2c2700dcc review(stage0): accept finite R4 exit correction`). **Round:**
W3 r1 (campaign plan T-21). **Bias control:** translator self-report not in repo,
not requested, not reconstructed; SOURCE.md/LIMITATIONS.md audited against reality
and none of their claims credited as proof.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.clog`
Source of record: `repositories/OpShin/opshin/870817746fec/examples/smart_contracts/lp_minting_policy.py` (corpus root
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`)

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact →
   `b9d339e08d5ff06a17d30042df30004de45c94bac1aa615b908e0084af8644a3` — matches the
   ask's expected hash. PASS.
2. `shasum -a 256` on the pinned source →
   `5747b066be8cfa3b2fa7a42c8ec689a7da60a3130edfa48bf79c2d68559d972d` — matches the
   corpus row's expected hash. PASS. Read the source in full (32 lines).
3. Parse gate reproduction:
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.clog`
   → exit **1**, first (and only) diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.clog:79:51-79:51: invalid character '['`
   — byte-identical to VERIFICATION.md's cardalog entry (exit 1,
   parse-rejected-route-prelock, same span 79:51-79:51), and a prefix-match of the
   ask's stated diagnostic. Line 79 col 51 is the `[` opening the `module/2` export
   list. PASS (A5/A6 evidence, not a defect).
4. Locked-fixture baseline reproduction:
   `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `CLOG-LC2-E-PARSE: …family_vesting_claim.clog:1:33-1:33: invalid
   character '['` — the fixture's own module `[` fails the same way; matches
   HARNESS.md baseline 2026-09-22 (HARNESS.md:74). The artifact's rejection is the
   same pre-lock rejection of a locked-sanctioned form. PASS.
5. Authority sanction extraction (python re/html over
   `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`):
   the locked form list "`module/2`, `use_module/1`, predicate indicators,
   directives, compound terms, underscore-prefixed ignored variables, a clause,
   conjunction, and the final period keep ordinary Prolog form" and
   "`export_validator/1` separately selects the UPLC entry and requires one input
   with semidet success: a solution accepts; no solution rejects." — the exact
   LD-D1 semantics the artifact's reject-all posture rests on. No authority text
   requires an exported entry to have ≥1 clause (greps for "undefined", "at least
   one clause", "no clause", "reject-all": 0 hits). PASS.
6. Precedent verification (read, not assumed):
   - CU-052-cardalog (same round, **ACCEPT**, `reviews/w3-r1/CU-052-…-cardalog/REVIEW.md:1-4`):
     identical clauseless shape — `module(…, [issuance_mint/1])` +
     `export_validator(issuance_mint/1)` + tag facts + no entry clause
     (artifact :84-105).
   - CU-017-cardalog (pilot, accepted after revise): reject-all leg with tag facts
     kept and no selecting clause — the CLG-17-cited model.
   - CU-084/CU-201 (pilot, accepted): `use_module(cardano_plutus_v3)` only, no
     datum module (:63 / :53); CU-201 additionally shows the superseded pre-v1.1
     bare-accept head `nft_mint(script_context(_TxInfo,_Redeemer,_ScriptInfo))`
     that CU-104 correctly declines to repeat. PASS.
7. Sibling-citation audit in the pinned snapshot:
   `parameterized.py:10` = `def validator(parameter: int, ctx: ScriptContext) -> None:`
   and `nft_minting_policy.py:10` = `def validator(context: ScriptContext) -> None:`
   — both verbatim as the artifact header claims (supports the 2-arg opshin minting
   shape = applied parameter + context, no redeemer). PASS.
8. LIMITATIONS field-numbering audit:
   `opshin/ledger/api_v3.py:749-757` — TxInfo fields in order: inputs (0),
   reference_inputs (1), outputs (2), fee (3), **mint (4)**. LIMITATIONS.md:62
   "tx mint field (TxInfo field 4)" and :63 "tx inputs field (field 0)" are both
   correct. PASS.
9. `minting_script/1` unattested: grep over all
   `examples/family/contracts/*/cardalog/*.clog` + the locked fixture → 0 hits;
   LIMITATIONS.md:61 claim verified. PASS.
10. Source-line cite audit: header/LIMITATIONS cites :5-8 (has_nft `== 1`), :11-17
    (spends_pool_nft scan), :20-21 (parameter cast), :24-27 (Minting gate / assert
    False), :29-31 (minted-names loop) — each verified against the 32-line source.
    PASS.
11. Artifact character audit: 89 lines, ASCII-only (`LC_ALL=C grep -c '[^ -~]'` →
    0), newline-terminated, `%`-comment-only. PASS.
12. Campaign-convention audits: lane `w3-cu-0104-cardalog` matches
    `w3-cu-0052-cardalog`/`w3-cu-0095-cardalog` (:11 of each); reviewer field
    `queued (a senior review is pending; you never self-accept)` — the parenthetical
    gloss is used by 38 of 82 `.clog` artifacts (survey grep), never self-fills a
    reviewer id; `queued` is correct for a first review round. PASS.

## Six rubric classes

**1. Fidelity (blocking) — PASS.** The source's every policy-bearing element is
recorded as an expressibility gap in LIMITATIONS.md (cardalog section): the
Minting-purpose narrowing (:61, source :24-27), the tx.mint own-symbol token-name
enumeration (:62, source :29), the tx.inputs existential scan (:63, source :11-17,
:31), the resolved-value exact-quantity-1 lookup (:64, source :5-8), the universal
quantification over minted names (:65, forall/2 excluded per CLG-15), and the
applied parameter pool_nft_cs (:67, CLG-19.3). No silent simplification exists —
the artifact contains no accepting code at all (clauseless `lp_mint/1`). Purpose is
minting and is preserved (artifact :8, :35); it is never swapped to a spending
head — indeed no head exists to swap. I independently re-derived the net acceptance
relation: the artifact accepts nothing; the source accepts some contexts
(vacuously on empty minted-names, conditionally on NFT-backed mints); therefore
nothing the artifact accepts is source-rejected (trivially) and every
source-accepting context rejects — "strictly stronger", exactly as LIMITATIONS.md:66
states, with the vacuous-accept direction separately disclosed (:69). The header's
source reading is accurate on every point I checked, including the subtle
same-token-name tie ("THAT SAME token name", artifact :29-31 ↔ source :31 passing
`minted_lp_name` as `pool_nft_tn`) and "No signer, deadline, or spent datum is
read" (:32-33 — the source reads only purpose/mint/inputs).

**2. Surface legality (blocking) — PASS.** Forms used: `%` comments (CLG-01);
`module/2` with the unit-slug snake name (CLG-02/14, fixture:1 form);
`use_module(cardano_plutus_v3)` (fixture:2); no datum module — the CU-084/CU-201/
CU-095 minting-policy precedent, recorded with reason (minting policies receive no
spent datum; artifact :69-71); `plutus(v3)` (fixture:5); `export_validator(lp_mint/1)`
(fixture:6). No invented syntax, no dossier-draft forms, no cross-language leakage —
in particular none of the W3-flagged FC04 teaching forms
(MintsExactlyOne/AuthoritySpent) and no v3-pragma+mint-forms composition (there are
no clauses at all). The clauseless entry is the CLG-17 whole-policy reject-all
posture: authority-grounded (check 5) and precedent-backed (check 6: CU-052 ACCEPTed
this round in the identical shape; CU-017 pilot pattern). Omissions are each
justified and recorded: no traversal_bound because no clause enumerates (LD-D2/
CLG-13, artifact :71-72); no LD-D3 directives because there are no user-defined
relations (unlike CU-052/CU-095, which keep redeemer tag facts — this source has no
redeemer, LIMITATIONS.md:68, nothing dropped). A6: every locked-surface form the
artifact uses is authority-sanctioned AND the parse failure is reproduced (check 3)
and logged (VERIFICATION.md cardalog entry) — **a6_confirmed = true**.

**3. Idiomaticity (quality) — PASS.** Naming per CLG-14 (`lp_mint/1`
policy-descriptive snake_case; module name matches the CU-052/CU-095 convention).
Layout follows the accepted campaign family: provenance block → source reading →
expressibility analysis with CLG cites → posture paragraph with the net relation →
skeleton notes → locked skeleton → one explanatory comment at the code. The single
posture deviation from an accepted precedent — declining CU-201's bare-accept head
in favor of v1.1 CLG-17 rung (b) — is recorded with its justification
(LIMITATIONS.md:75) and is the correct rung for a minting policy whose acceptance
would authorize unverified LP issuance. No non-idiomatic-but-legal constructs
found; no rewrite suggestions.

**4. Honesty (blocking) — PASS.** Every testable claim audited (checks 2, 3, 7, 8,
9, 10, 12): hashes match; the parse diagnostic reproduces byte-for-byte including
the span; both sibling-example citations are verbatim-true; both TxInfo field
numbers are correct; minting_script/1 is genuinely unattested; all source-line
cites are correct; the arity convention is grounded in the source's own code and
disclosed as reconstructed from siblings (LIMITATIONS.md:75 — honest about its own
evidence base). Nothing is overstated: the artifact does not claim any expressed
policy, and the strictly-stronger direction is stated with its vacuous-case
corollary. No fabricated verification data — VERIFICATION.md's cardalog row is
exactly what I reproduced. Not independently verifiable: the wave-level
"120/120 provenance_ok" sentence in SOURCE.md:14-15 (controller process data);
the per-unit verifiable core (source hash, provenance block) does check out.

**5. License/provenance (blocking) — PASS.** The artifact header (:1-12) carries
unit-id, corpus-row CC-0104, repo, pin, path, source sha256 (verified), license
MIT, purpose minting, base-commit (verified present), date, lane, reviewer
`queued` — correct for a first-round artifact per the ask (queued-plus-reviewer-id
is only for artifacts already through an earlier round). No GPL/AGPL exposure (A8).
SOURCE.md carries the full block (row id, repo, pin, path, sha256, license, base
commit, date) plus per-language artifact paths and purposes.

**6. Parse evidence (blocking) — PASS.** VERIFICATION.md records the command, exit
1, mechanical state `parse-rejected-route-prelock`, and the diagnostic; I reproduced
the run myself with the same binary and working directory and got the identical
exit and diagnostic (check 3), and confirmed the rejection is the pre-lock route
rejecting the locked `module/2` form by reproducing the locked fixture's identical
failure (check 4, HARNESS.md:74 baseline). Per the ask's route law this is
evidence, not a defect.

## Non-blocking observations (no rubric class; no action required)

- The header cites "the CU-052/CU-095 whole-policy precedents" — CU-052-cardalog is
  same-round ACCEPTed (valid precedent), but CU-095-cardalog has no w3-r1 review
  dossier yet (unreviewed sibling). The operative accepted precedents (CU-017
  pilot, CU-084/CU-201 pilot, CU-052 this round) independently carry the shape, so
  this is a citation-provenance nuance only.
- The source's error string `"Invalid purpose"` is not named in the cardalog
  LIMITATIONS (the pascard/karda sections name it); it is subsumed by the
  purpose-narrowing gap entry (:24-27) and has no acceptance-relation effect under
  reject-all.

## What I did NOT check

- No dune/make build was run (ask forbids); the cardalog binary pre-existed at
  `_build/install/default/bin/cardalog` and ran fine, so no stale-executable
  finding arises.
- The wave-level "120/120 provenance_ok" controller claim (process data, outside
  the repo).
- The sibling-language artifacts in the unit (.cabol/.pascard/.abas/.karda) and
  their LIMITATIONS sections — outside this review's single-artifact scope.
- No corpus code was executed (law); the opshin semantic notes (Value defaultdict
  behavior, burn entries in minted_names) were read as documentation, and no
  cardalog claim depends on them under the reject-all posture.
- Whether a future locked-route checker would accept the clauseless entry — no
  such route exists at the base commit; that is exactly what A6
  accepted-pending-route records.

## Verdict

**ACCEPT** — zero findings in all six rubric classes. The artifact may be recorded
**accepted-pending-route** (a6_confirmed = true; the route rejects the locked
surface, reproduced and logged). The clauseless CLG-17 rung-(b) posture over
CU-201's superseded bare-accept is the correct adjudication and is recorded.
