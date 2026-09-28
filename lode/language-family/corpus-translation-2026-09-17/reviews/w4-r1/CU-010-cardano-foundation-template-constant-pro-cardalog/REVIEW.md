# REVIEW — CU-010-cardano-foundation-template-constant-pro x cardalog (W4 round 1)

**Verdict: ACCEPT** (accepted-pending-route per rubric §5 / plan A6: a6_confirmed = true
and the base-commit route rejects the locked surface).

- Reviewer identity: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction after
  the Kimi allowance was exhausted (fourth substitution; CLAUDE.md); reviewer is not
  the author lane.
- Date: 2026-09-28 (review session). Campaign base commit:
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Wave: W4, review round 1 (campaign plan
  T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-010-cardano-foundation-template-constant-pro/CU-010-cardano-foundation-template-constant-pro.clog`
  (152 lines, sha256 `3c0b989df11dfb3a4f3cc8b96815f46a875b6689660cd4ff1e1409ac4670b489`,
  recomputed this session — matches the ask).
- Corpus source of record: cardano-foundation/cardano-templates @
  `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`,
  `constant-product-amm/fullstack/scalus/AmmValidator.scala`, sha256
  `9ba46ada5205af7ad6c2ccbd32b5e6974009a2b45ffce174514113d099b7320d` — recomputed
  this session, matches; read IN FULL (213 lines). Corpus was only read, never
  executed.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
  Style authorities: `sections/cardalog.md` (CLG-01..CLG-19),
  `test/family/locked_fc01/family_vesting_claim.clog` (recomputed sha256 matches the
  style guide's pin), `examples/family/contracts/FC0*/cardalog/*.clog` (all twelve
  files listed and grepped), Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (spot-checked at the load-bearing passages — see class 4).

## Six scored classes

### 1. Fidelity (blocking) — PASS

The source is a single-script DUAL-PURPOSE validator (pool spending validator + LP
minting policy, LP policyId = own scriptHash, source lines 41-46) whose every leg
rides on constructs absent from the locked surface. Nothing policy-bearing is
silently simplified: each leg of both endpoints is a recorded gap in
`LIMITATIONS.md` (cardalog section, lines 72-84), and the artifact header carries the
full policy description with source line cites I checked against the file:

| Source element (verified against AmmValidator.scala, read in full) | Recorded at |
|---|---|
| Dual purpose + policyId = scriptHash design, invariant checks delegated to spend (`:41-46`) | header `.clog:14-18, 26-34`; LIMITATIONS.md:72-73 |
| AmmParams(t0, t1, feeNumerator, feeDenominator) (`:14-20`) | header `.clog:117-122`; LIMITATIONS.md:83 |
| AmmDatum(r0, r1, lpSupply), inline-only read (`:22-27`, `:51-54`) | header `.clog:20-22`; LIMITATIONS.md:82 |
| AmmRedeemer payload enum Deposit/Redeem/Swap (`:36-39`) | header `.clog:22-24`; LIMITATIONS.md:80 |
| Mint endpoint: ScriptCredential==policyId pool-input scan (`:68-73`), findPoolOutput unique continuation (`:57-63`, `:77`), LP delta = mint sum under policyId (`:81-85`) | header `.clog:26-34`; LIMITATIONS.md:73-74 |
| Spend endpoint: findOwnInputOrFail (`:97`), datum required (`:100`), continuation + inline datum (`:101-102`) | header `.clog:36-39`; LIMITATIONS.md:75-77 |
| Deposit: positivity (`:133`), bootstrap sqrt (`:136`), ratio + min LP (`:138-141`), lpMinted>0 (`:144`), expected datum (`:146-151`) | header `.clog:40-44`; LIMITATIONS.md:79 |
| Redeem: 0 < lp ≤ S (`:164-165`), pro-rata out0/out1 (`:167-168`), expected datum (`:170-175`) | header `.clog:44-46`; LIMITATIONS.md:79 |
| Swap: amountIn>0 (`:191`), fee-adjusted out per direction (`:193-201`), slippage floor (`:203`), k-invariant (`:204`), lpSupply fixed (`:206`) | header `.clog:46-52`; LIMITATIONS.md:79 |
| Reserve bindings quantityOf(t0/t1) === r0'/r1' + the source's own anti-drain comment (`:113-123`) | header `.clog:53-57`; LIMITATIONS.md:78, 81 |
| Error strings ReserveT0/T1Mismatch (`:210-211`) — message text only, rides the same gapped requires | LIMITATIONS.md:78 (pascard section :34 names them explicitly for the unit) |

Purpose is preserved, not swapped: header `purpose: minting+spending` (`.clog:8`,
the CU-084/CU-113 convention — CU-084's own purpose line verified to read exactly
`minting+spending`), with both endpoints recorded and the header stating explicitly
that neither is swapped (`.clog:59-61`). The dual-purpose translation rule of the ask
is satisfied at the strongest available level: neither endpoint is expressible, both
are honestly recorded.

Net acceptance relation (CLG-17 mandatory sentence) is present and correct: "strictly
stronger than the source — every context rejects where the source conditionally
accepts … and nothing is accepted where the source rejects" (`.clog:108-111`;
LIMITATIONS.md:72) — accurate for a clauseless entry.

Expressible-subset check (the load-bearing judgment for a reject-all artifact): I
verified independently that the expressible subset is genuinely empty. (a) No
minting-purpose head constructor exists in the locked fixture or any canonical
cardalog file (`grep -rn 'minting_script|minting(' examples/family test/family
--include='*.clog'` → zero matches; FC04's `mints_exactly_one`/`authority_spent` are
pre-lock residual facts asserting one-shot/quantity-1 constraints this source does
not state — reusing them would fabricate policy, so their absence is correct). (b)
No attested relation reads tx inputs, output datums, output addresses/credentials,
per-token value quantities, or the mint field; no arithmetic value construction
exists in any canonical body — my grep over `examples/family/contracts/FC0*/cardalog/*.clog`
+ the locked fixture found only `tx_signer`, `tx_validity_*`, `tx_output/2`
(pkh+lovelace only, FC05 claim.clog:5 / dispatch.clog:11), `tx_redeemer_constr`,
`sha256_eq`, `count/2`, `sum/3`, `datum/2` heads; every `+ - * / is` hit is a Mercury
`pred … is nondet` declaration or a comment. So the handlers (sqrt/min/mul/div over
redeemer payloads), the expected-datum equalities, the computed-term invariant
(`newR0 * newR1 >= r0 * r1`, `:204`), and the reserve bindings are all inexpressible.
(c) The only writable clause — a datum-shape `spending_script` head — would accept
every well-shaped-datum spend, which is precisely the drain the source's lines
113-123 exist to prevent; CLG-17 reserves rung (c) fail-open for no-op-ish source
accepts, which an AMM is not. Rung (b) whole-policy reject-all is the correct,
sanctioned posture, byte-shape-identical to accepted W1 CU-026, W3 CU-104 and W3
CU-113 (all three verified by direct read; CU-026 `.clog` and CU-104 `.clog` carry
the same four directives and zero clauses).

### 2. Surface legality (blocking) — PASS

The program body is exactly four directives, each fixture-attested (verified against
`test/family/locked_fc01/family_vesting_claim.clog`, read in full):

- `:- module(cu010_cardano_foundation_template_constant_pro, [amm_pool/1]).` —
  fixture:1 form; module name = the unit's lowercase snake identifier (CLG-02/CLG-14;
  same shape as cu026_…, cu104_…, cu113_…).
- `:- use_module(cardano_plutus_v3).` — fixture:2.
- `:- plutus(v3).` — fixture:5.
- `:- export_validator(amm_pool/1).` — fixture:6; arity-1 entry per CLG-03.

Zero clauses: CLG-17 explicitly permits whole-policy reject-all with the entry
declared and "no satisfying clause"; Phase 8 authority LD-D1 ("export_validator/1
separately selects the UPLC entry and requires one input with semidet success: a
solution accepts; no solution rejects" — passage extracted from the authority HTML
this session) supplies the rejection semantics the footer comment cites (`.clog:145-147`).
Omitted datum module, traversal_bound and LD-D3 directives are omissions, not
additions, each justified in-header (`.clog:124-130`: dead import; unused bounds are
located errors per LD-D2/CLG-13; no user relations) — extending the accepted CU-104
skeleton note (CU-104 `.clog:69-77`, read this session) to a declared-but-unread
datum, with the extension disclosed as such (`.clog:127-128`). No invented syntax:
only `%` comments (CLG-01; `grep -cE '#|/\*|//'` → 0), no Mercury forms, no
cut/disjunction/if-then-else, no cross-language leakage, no pseudo-imports, no
embedded UPLC (A7). The W4-specific FC04 mint-forms hazard does not apply: the
artifact contains no `MintsExactlyOne`/`AuthoritySpent`/`mints_exactly_one`/
`authority_spent` forms (verified by grep), so the known v3-pragma-plus-mint-forms
grammar failure cannot arise; the mint endpoint is a recorded gap instead of an
approximated form.

A3 judged by sanction, not route acceptance (per the ask): every form present is
sanctioned, and the route failure is on the locked `module/2` export-list bracket
itself (see class 6) — the same form-class the byte-locked fixture fails on.

### 3. Idiomaticity (quality) — PASS

Locked directive order per CLG-02 with the blank line between the use_module block
and the plutus block exactly as fixture:4 and all precedents (`.clog:139-143`);
provenance-first `%` header per CLG-01 with the FC05-style technical summary; naming
per CLG-14 (`amm_pool/1` is policy-descriptive per CLG-03's "the name is free but
should describe the policy"; module snake_case from the unit id); lane id
`w4-cu-0010-cardalog` matches the concrete campaign convention (CU-026
`w1-cu-0026-cardalog`, CU-104 `w3-cu-0104-cardalog`, CU-113 `w3-cu-0113-cardalog` —
all verified); the closing body comment (`.clog:145-152`) mirrors the accepted
CU-026/CU-113 closing-comment form. Header line 6 (sha256) is 81 chars — identical
to accepted CU-113's own 81-char sha256 line; no cardalog column law exists in the
style guide. No non-idiomatic-but-legal construct found; no deviation from accepted
precedent without justification — the artifact is deliberately congruent with its
named closest precedents (CU-104/CU-113, both accepted W3).

### 4. Honesty (blocking) — PASS

Every testable claim in the header, SOURCE.md and LIMITATIONS.md was audited; none
overstated, none fabricated:

- Both sha256s recomputed this session (`shasum -a 256`): artifact
  `3c0b989d…670b489`, source `9ba46ada…099b7320d` — match the ask and the header
  (`.clog:6`).
- All source line citations in the header and the cardalog LIMITATIONS section were
  checked against AmmValidator.scala and are accurate (14-20, 22-27, 36-39, 41-46,
  44-45, 51-54, 57-63, 66-86, 68-73, 77, 78, 81-85, 87-124, 97, 100-102, 113-115,
  116-123, 133, 136, 138-141, 144, 146-151, 164-165, 167-175, 191, 193-201, 203-204,
  206, 210-211).
- The CLG-15 census claims (`.clog:63-93`) were re-run by me with grep over the
  locked fixture and all canonical cardalog files: no minting head constructor, no
  redeemer-payload head, no arithmetic construction beyond ground comparisons, no
  input-reading relation, no output walk beyond pkh+lovelace `tx_output/2`, no value
  algebra — all six numbered gap claims confirmed.
- Fixture and canonical citations check out: fixture:14 is `spending_script(_TxOutRef,`
  (only-purpose claim, `.clog:65`); fixture:20 `From >= Deadline.`, FC03:13
  `2 <= Count`, FC05 dispatch:22 `Paid >= Minimum` — all ground comparisons
  (`.clog:79-80`); the head's `just(...)` covers only the spent input's datum
  (`.clog:88-89`; CU-097 `.clog:108-119` uses exactly that shape).
- "the locked fixture itself fails today's check route" (`.clog:135-137`): reproduced
  (see class 6) and matches HARNESS.md:45-49 ("At the base commit, all five routes
  reject the locked FC01 fixtures … with located syntax errors"), read this session.
- Phase 8 authority spot-checks: LD-D1's semidet solution/rejection semantics, the
  CardaLog ordinary-Prolog form list ("lowercase predicates and atoms, uppercase
  variables, comma conjunction, `:-` rules and directives, periods, percent comments,
  and compound terms"), and the coverage statement ("No current CardaLog fixture
  uses the complete locked module and nested-head form") were all located verbatim
  in the authority HTML via extraction this session.
- Precedent citations verified: CU-113's W3 r1 review dossier
  (`reviews/w3-r1/CU-113-opshin-example-wrapped-token-cardalog/REVIEW.md`) is ACCEPT
  for a byte-shape-identical posture; CU-104 and CU-026 artifacts read directly.
- LIMITATIONS.md:84 ("no check/compile route was run by this lane") is consistent
  with VERIFICATION.md being the controller's record, and that record's data is
  genuine — my own route run reproduces it exactly (class 6).
- LIMITATIONS.md:86 discloses lane uncertainties candidly (Scalus enum tag numbering
  assumed by declaration order but moot since no tag machinery exists; the just(...)
  mapping recorded not exercised; the capability question explicitly untested).
- SOURCE.md's cardalog section mirrors the artifact header faithfully (purpose
  `minting+spending` = `.clog:8` exactly).

### 5. License/provenance (blocking) — PASS

Header block complete and correct (`.clog:1-12`): unit-id, corpus-row CC-0010,
source-repo cardano-foundation/cardano-templates, source-commit
cbc86fc5d5a25daece94666a9e6f1c48368c1c72, source-path, source-sha256 (recomputed,
match), license MIT (matches the corpus row; MIT poses no GPL/AGPL hygiene issue),
base-commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (= the campaign base pin),
date 2026-09-28, lane w4-cu-0010-cardalog, reviewer `queued (a senior review is
pending; you never self-accept)` — `queued` is the correct spelling for an artifact
in its first review round (CLG-19.1; the ask's reviewer-field rule; same spelling as
accepted CU-113 at r1). SOURCE.md carries the same fields for all five lanes with
the cardalog entry matching the artifact verbatim.

### 6. Parse evidence (blocking) — PASS — a6_confirmed = true

VERIFICATION.md (cardalog section, lines 37-42) records the command
(`_build/install/default/bin/cardalog check <artifact>`), exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. I reproduced it myself from
/Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-010-cardano-foundation-template-constant-pro/CU-010-cardano-foundation-template-constant-pro.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-010-cardano-foundation-template-constant-pro/CU-010-cardano-foundation-template-constant-pro.clog:139:59-139:59: invalid character '['
EXIT=1
```

— first diagnostic line and exit identical to the recorded entry (theirs truncated at
100 chars). Line 139 col 59 is the `[` of the `module/2` export list (verified:
`awk 'NR==139{print index($0,"[")}'` → 59). The byte-locked fixture fails the same
route on the same character class (`family_vesting_claim.clog:1:33-1:33: invalid
character '['`, exit 1 — reproduced this session), matching the HARNESS.md
2026-09-22 baseline the artifact cites. The mechanical-state law is stated at the
top of VERIFICATION.md and applied correctly.

A6 determination: (a) every locked-surface form the artifact uses — `module/2` with
export list, `use_module(cardano_plutus_v3)`, `plutus(v3)`, `export_validator/1`,
percent comments, clauseless entry — is sanctioned by the locked fixture (lines
1-6), the Phase 8 authority (LD-D1; the ordinary-Prolog form list), the style guide
(CLG-01/02/03/17), and accepted precedents (CU-026/CU-104/CU-113); (b) the parse
failure is reproduced (by me, above) and logged (VERIFICATION.md). Both prongs hold:
**a6_confirmed = true**, and the verdict is ACCEPT recorded as accepted-pending-route.

## Non-blocking observations (no action required)

- The unit's five languages spell the dual-purpose header token three ways
  (cardalog `minting+spending`, cabol `spending+minting`, pascard/adabasic
  `spending/minting`, karda `spending/minting`). SOURCE.md faithfully mirrors each
  artifact; cross-lane token reconciliation is the controller's, not a defect of
  this artifact.
- LIMITATIONS.md pascard:37 records a "minor precedent divergence" for the same
  class of question in another lane — noted here only to show the unit's self-reports
  are candid; it does not concern the cardalog artifact.

## Checks run this session

1. `shasum -a 256` on artifact and corpus source — both match the ask (see above).
2. Full read of AmmValidator.scala (213 lines) and the artifact (152 lines); all
   header/LIMITATIONS source-line cites checked.
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1,
   `CLOG-LC2-E-PARSE: …:139:59-139:59: invalid character '['` (reproduced; matches
   VERIFICATION.md).
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `1:33-1:33: invalid character '['` (baseline reproduced).
5. Repo-wide census greps over `examples/family/` + `test/family/` (`--include='*.clog'`)
   for: minting head constructors (0), inputs relations (0), value/quantity
   relations (0), redeemer-payload heads (0), arithmetic construction (0 beyond
   Mercury `pred … is` declarations and comments), output relations (`tx_output/2`
   pkh+lovelace only).
6. Artifact mechanical checks: foreign comment forms (0), tabs (0), trailing
   whitespace (0), non-comment lines = exactly the four directives, max line 81
   (line 6, sha256; CU-113 also 81).
7. Precedent reads: CU-113 artifact + its W3 r1 REVIEW.md (verdict ACCEPT),
   CU-104 artifact + skeleton note, CU-026 artifact (clause-less shape), CU-084
   purpose line, CU-097 `just(...)` heads, FC00-FC07 cardalog directory listing +
   FC04/FC05 files in full.
8. Phase 8 authority HTML spot-checks at LD-D1 semidet semantics, the CardaLog form
   list, and the §coverage statement (verbatim passages extracted).
9. HARNESS.md:40-52 read (all-five-routes baseline).

## What I did NOT check

- The four sibling-language artifacts of the unit (cabol/pascard/adabasic/karda):
  out of scope for this per-artifact review; their VERIFICATION.md entries were not
   reproduced.
- The campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md): off-limits by law; the lane id's
  consistency with coverage.jsonl is therefore unverified (the w1/w3-cu-NNNN-cardalog
  precedent family confirms the convention).
- The Phase 8 authority HTML was spot-checked at the cited load-bearing passages,
  not re-read end to end; the style guide's distillation was taken as the review
  instrument per the ask.
- No dune build or make was run (forbidden by the ask); the prebuilt
  `_build/install/default/bin/cardalog` binary existed and ran. No corpus code was
  executed; the corpus tree was only read.
- The controller-only steps (reviewer-field fill, review-log entry, coverage row)
  are not mine to perform.
