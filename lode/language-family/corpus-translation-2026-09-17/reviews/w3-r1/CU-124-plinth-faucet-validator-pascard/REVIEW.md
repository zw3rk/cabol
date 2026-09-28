# REVIEW (W3 round 1) — CU-124-plinth-faucet-validator x pascard

**VERDICT: ACCEPT** (coverage: **accepted** — plain accept, not
accepted-pending-route, because the route itself accepts the artifact;
**a6_confirmed: true**) — zero blocking findings across the six rubric
classes and no idiomaticity finding requiring revision. Two non-blocking
observations are recorded below (OBS-1 companion disclosure, OBS-2
same-wave precedent citation); neither requires an artifact change.

- unit_id: `CU-124-plinth-faucet-validator`
- language: `pascard`
- corpus row: CC-0124 (Plinth faucet validator, Faucet / controlled
  distribution, Apache-2.0)
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-124-plinth-faucet-validator/CU-124-plinth-faucet-validator.pascard`
- artifact sha256: `74011141c1feb6a34548e9aa833dc4fde2070788d030245a716730b2a3c97d14`
  (verified this session with `shasum -a 256`; matches the ask's pin)
- review round: W3 r1 (campaign plan T-21); revise rounds consumed: 0 of 2
- repo HEAD at review: `57449e0d3d593febc0ac1da489f616cb3fc1544f`;
  `git diff --stat 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f HEAD -- src/pascard/`
  → empty, `git status --porcelain src/pascard/` → empty,
  `find src/pascard -type f -newer _build/default/src/pascard/pascard_main.exe`
  → 0 files: the measured route is the base-commit route (A5), same
  freshness method as the W1-r2 CU-207 review.

## Reviewer identity

Model `GLM-5.3` (`account:zai-individual-coding-plan/GLM-5.3`), fresh
context, reasoning max — review provider per the user's 2026-09-28
direction after the Kimi allowance was exhausted (fallback law:
CLAUDE.md, packet section 2). Date 2026-09-27 (ask); campaign base
commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Reviewer is not the
author and never saw the translator's self-report (rubric §3 / plan §9);
`SOURCE.md`/`LIMITATIONS.md` were treated as claims under audit and
credited as proof for nothing. Every finding below rests on a file I
read or a command I ran in this session.

## Headline

The artifact is the PAS-17 shell-4 minimal spending program
(`program PlinthFaucetValidator; / plutus v3 / purpose spending /
params Context / begin accept end.`, artifact :100-106) — byte-shape
identical to the accepted CU-084 pilot shell and to the on-disk
corrected CU-207 (the W1-r2 senior review *prescribed* exactly this
shape for the same PPBL-2024 faucet policy family, see below). The
whole source policy sits below the locked PasCard expressive subset —
I verified each leg's inexpressibility independently, including the two
most plausible rescues — and every leg is recorded as a capability gap
in LIMITATIONS.md and the header with accurate source line references.
The mechanical gate reproduces character-identically (EXIT=0, first
diagnostic line `name: PlinthFaucetValidator`), and because every form
used is authority-sanctioned route-register syntax, the clean parse is
plain legality evidence, not an old-register smell (A3 judged by
sanction; my locked-fixture control reproduces the route's pre-lock
E2001 rejection, showing the route was not weakened).

---

## Class-by-class scores

### 1. Fidelity — PASS

I read the pinned source in full
(`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/lley154/cardano-plinth-examples/3ee4607dc51b/src/FaucetValidator.hs`,
198 lines; sha256 verified `1155e33a…d70eb229` by my own `shasum -a 256`,
matching the ask, the header `source-sha256` :7, and SOURCE.md:9) and
traced every policy-bearing element:

| Source element (FaucetValidator.hs) | Disposition | Record |
|---|---|---|
| spending purpose (untyped wrapper pulls datum from `V3Data.SpendingScript _TxOutRef (Just (Datum …))` :184-186) | `purpose spending` :102 — never swapped | header :17-18 ✓ |
| `inputHasAccessToken` = `accessTokenSymbol elem symbols(valueSpent)` :122-126 | dropped capability gap | LIMITATIONS:24; header :57-60 ✓ |
| `outputHasAccessToken` = `valueOf (valuePaidTo senderPkh) sym name >= 1` :131-132 | dropped capability gap | LIMITATIONS:25 ✓ |
| `outputHasFaucetToken` = `>= withdrawalAmount` :134-135 | dropped capability gap | LIMITATIONS:26 ✓ |
| `faucetContractGetsRemainingTokens` (input − withdrawal == output, per-token) :148-157 | dropped capability gap | LIMITATIONS:27 ✓ |
| own-input/own-output resolution + exactly-one continuing output :137-146 | dropped capability gap | LIMITATIONS:28 ✓ |
| `checkDatum` inline-datum decode + record equality :159-169 (Eq :99-101) | dropped capability gap | LIMITATIONS:29 ✓ |
| spending-datum presence ("No datum found" :182-186) | unenforceable, recorded | LIMITATIONS:30 ✓ |
| datum ABI (withdrawalAmount/faucetTokenName :92-95) | not carried, with reasons | LIMITATIONS:31 ✓ |
| redeemer ABI (senderPkh/accessTokenName :105-108, decode :188-190) | unconstrained, recorded | LIMITATIONS:32 ✓ |
| FaucetParams (:82-85, `unsafeApplyCode` :194-197) | unconsumed, PAS-21(3) decline disclosed | LIMITATIONS:33; header :27-36 ✓ |
| `traceIfFalse` labels :171-175 | dropped (no reject channel) | LIMITATIONS:34 ✓ |
| deriving/TH/blueprint/compile plumbing :34-112, :178-197 | untranslated as plumbing | LIMITATIONS:35 ✓ |
| no signer / no validity-interval constraint in source | none added | header :92-93 ✓ (I confirmed: no signatories/validity use anywhere in :1-198) |

Every line reference in LIMITATIONS:24-35 and the header checks out
against my own read (I opened each cited range). No silent
simplification: the bare accept is disclosed as documented fail-open in
both the header (:24-25, :87-97) and LIMITATIONS:23.

**Posture legitimacy (the load-bearing judgment).** PAS-19(c) bare
accept is sanctioned when the whole policy is inexpressible and the
record says so; "review sets the posture" — this review sets it, and I
confirm rung (a) is genuinely empty:

- *Leg 1 rescue?* `Context.Tx.AuthoritySpent(<64-hex>, <index>)` takes a
  literal policy id AND an input index (style guide PAS-11,
  `sections/pascard.md:279-284`; signature confirmed in
  `src/pascard/canonical_v2.ml:88-89`). The source's
  `accessTokenSymbol` is a compile-time parameter, not a literal —
  fabricating one violates PAS-21(3)/A7 — and the source pins no index
  (it tests membership over all spent symbols). Additionally, the W3
  sanction rule restricts FC04 forms to the clauseless canonical
  minting shell; this artifact is `plutus v3` + spending, so the form
  is doubly unavailable. Refusal recorded in LIMITATIONS:24 and header
  :58-60 — correct.
- *Legs 2-3 rescue?* `ValuePaidToAtLeast` takes exactly (beneficiary,
  amount) with no asset-class operand (`src/pascard/canonical_v2.ml:73-75`,
  `src/pascard/parser.mly:2759-2763`), so a per-token quantity floor
  cannot be spelled; and the payee is the redeemer payload
  `senderPkh`, unbindable per PAS-13 (constructor payload binding is a
  DON'T). Correct.
- *Leg 4 rescue?* subtraction and `==` are unevidenced — only `>=`
  exists (PAS-15(11), `sections/pascard.md:365`). Correct.
- *Legs 5-6 rescue?* no output enumeration (PAS-15(6)/(8)), no
  output-datum inspection, no record equality. Correct.
- *Shell 3 rescue (typed datum to enforce datum decode)?* `params … :
  ScriptContext of D` with a bare-accept body fails the route's own
  usage law E2306 (I read `check_script_usage`,
  `src/pascard/parser.mly:1109-1125`), and adding a require to satisfy
  it fabricates policy — this is exactly the CU-207 W1-r2 saga
  (below). The lane's rejection of shell 3 (LIMITATIONS:38) is
  verified.

**Net acceptance relation** (header :94-96, LIMITATIONS:23
"unconditionally strictly weaker"): correct — the artifact has zero
conditions, so every source-accepted spending transaction is accepted
and every source-rejected one is accepted too.

**Posture precedents, verified this session:**

1. **CU-084** (accepted pilot artifact, named in my ask's precedent
   list): shell-4 bare accept against an inexpressible whole policy,
   same "a recorded deviation, not a silence" recording idiom
   (`CU-084-transaction-level-minting.pascard:1-54`, read in full; my
   parse control EXIT=0).
2. **CU-207** (W1, the *same PPBL-2024 faucet policy family* in
   Helios): the W1 round-2 senior review
   (`reviews/w1-r2/CU-207-gimbalabs-helios-faucet-pascard/REVIEW.md`,
   read in full) scored fidelity PASS for the bare-accept fail-open
   posture and *prescribed as the exact correction* the shell-4
   CU-084-exact text (its R2-F-1(1-2): delete the record, `params
   Context` bare). The on-disk CU-207 artifact now carries exactly
   that shape and parses EXIT=0 in my control run. CU-124's shape is
   thus not merely consistent with an accepted precedent — it is the
   shape a prior senior review mandated for this same policy.
3. **CU-104** (W3 r1, reviewed ACCEPT earlier in this round —
   `reviews/w3-r1/CU-104-opshin-example-lp-minting-policy-pascard/REVIEW.md`:
   "VERDICT: ACCEPT … the direct precedent for this posture (whole
   policy inexpressible → documented fail-open bare accept, PAS-19,
   CU-084)"): same shell-4 posture, accepted.

Cross-language posture note: the unit's four sibling languages fail
closed (cabol via placeholder-hash arms, karda/adabasic/cardalog
reject-all) while pascard fails open. This is surface-forced, not a
policy-story split: PasCard has no reject statement (PAS-15(4)) and no
carrier form, each sibling's ladder position is recorded per language,
and the policy subject (the pinned FaucetValidator.hs) is identical
across the unit — unlike the CU-032 two-story near-miss. The lane
itself flags the difference for the controller (LIMITATIONS:38, PAS-20
reconciliation). Acceptable.

### 2. Surface legality — PASS

Every form is sanctioned by the two evidence registers:

- `(** … *)` leading provenance header — PAS-02 DO
  (`sections/pascard.md:62-81`); FC05/FC06 set the form, campaign A1
  fields all present.
- `program PlinthFaucetValidator;` — PAS-01/PAS-14.
- `plutus v3` (no semicolon) — attested by CU-084:49, CU-201:32,
  CU-207 on-disk, and FC07:2 (`examples/family/contracts/FC07-gift-simple/pascard/port.pascard`,
  read this session). The locked fixture's `plutus v3;` with semicolon
  is the locked-register spelling; shell 4 is route-register.
- `purpose spending` — PAS-03 DO (FC07:3).
- bare `params Context` — PAS-17(4) DO (CU-084:51).
- `begin / accept / end.` — FC00 (`examples/family/contracts/FC00-always-accept/pascard/port.pascard:1-5`,
  read) and CU-084:52-54.

The assembly is PAS-17 shell 4 **exactly** — no hybridization: I read
`src/pascard/parser.mly:2198-2200` (`param_spec: | id = IDENT {
Bare_param id }`) and `check_script_usage` (:1109-1125): a bare
`params Context` never sets `current_script_record`, so the E2306
declared-but-never-read law cannot fire — confirming the lane's
parser-reading claim (LIMITATIONS:38) behaviorally and by source. The
known W3 grammar failure (v3 pragma + FC04 mint forms,
Context.Tx.MintsExactlyOne / AuthoritySpent outside the canonical
clauseless minting shell) does not apply: the artifact uses no FC04
form. No invented syntax, no cross-language leakage, no pseudo-imports,
no embedded UPLC, nothing fabricated (A7). My gate run: EXIT=0.

### 3. Idiomaticity — PASS (two non-blocking observations)

The artifact reads like the canonical shell-4 family: PascalCase
program name derived from the unit slug (PAS-14), lowercase keywords,
two-space indented `accept`, full A1 header block, LIMITATIONS with
rule ids and a net-relation sentence — character-for-character the
CU-084/CU-207 house style. CU-084-exact is "idiomatic by construction"
(the W1-r2 review's own phrase for this shape).

- **OBS-1 (recording nicety, no artifact change):** the pinned repo
  contains `OneShotMintingPolicy.hs` (verified by listing
  `…/3ee4607dc51b/src/` and reading its head — a one-shot mint/burn
  policy for the access token, `traceIfFalse "Invalid minted amount"`,
  `ownCurrencySymbol`), which is the minting half of the catalogue
  row's "Script purpose: Minting + spending" ("End-to-end
  faucet/access-token example", `contract_catalogue.jsonl` CC-0124
  row). Neither the header nor LIMITATIONS discloses it as
  out-of-scope, where the accepted CU-207 precedent carries exactly
  such a companion disclosure (its W1-r1 F-9 observation, applied as
  LIMITATIONS:84 "one-shot.hl disclosed out-of-scope"). The unit's
  source of record is FaucetValidator.hs alone (ask + SOURCE.md:8),
  every claim made is true, and the whole unit omits the disclosure
  uniformly — so this is an observation for the controller's unit
  reconciliation (a one-line LIMITATIONS addition at the integration
  gate would match the CU-207 convention), not a revision-driving
  finding. Scored observation-level, mirroring the W1 treatment of the
  identical situation.
- **OBS-2:** the header (:21-23) names CU-113 as a posture precedent
  while CU-113 is an unreviewed same-wave artifact (lane
  `w3-cu-0113-pascard`, no w3-r1 dossier for it exists). The header
  honestly labels it "same-wave", and the load-bearing precedents
  (CU-084 accepted pilot; CU-207 W1-r2-prescribed; CU-104 W3-r1
  ACCEPT) independently carry the shape, so nothing rests on CU-113.

### 4. Honesty — PASS (no REJECT trigger; nothing overstated)

- **Gate row reproduced character-identically.** VERIFICATION.md:18-21
  records command/exit 0/`parsed-clean`/first diagnostic
  `name: PlinthFaucetValidator`; my own run of the ask's exact command
  returned EXIT=0 with first line `name: PlinthFaucetValidator`
  (params `[Context]`, body `[accept]`). The `parsed-clean`
  classification is correct per VERIFICATION.md's own law (:5-7) and
  HARNESS.md:44-56 — this is a route-register artifact and
  route-register artifacts are expected to parse.
- **Lane parser-reading claims verified true.** LIMITATIONS:38's
  claims (parser.mly:2199 Bare_param; :897-907 record-surface guard;
  :1106-1125 E2306) — I read all three ranges; they say what the lane
  said they say, and my EXIT=0 gate run is the behavioral
  confirmation.
- **Net-relation and posture claims** — verified correct (class 1
  above).
- **The lane honestly flagged a precedent's defect rather than
  copying it:** LIMITATIONS:38 records that CU-207's header claims a
  kept-but-unread datum field while its (corrected) body carries no
  record, and that CU-124 "followed the body-honest form" — I verified
  both halves of that sentence against the CU-207 files. This is the
  opposite of blind copying.
- SOURCE.md's "Provenance verified by lane: yes" (pascard row :26-27)
  is not substantiated by a recorded lane-side hash command in the
  pascard LIMITATIONS section — the same controller-reconciliation
  carry-over the W1-r2 review recorded as R2-F-4 (non-blocking there);
  substantively true since I verified the hash myself. Non-blocking
  here too.
- No fabricated data anywhere I could test; every testable claim
  passed.

### 5. License/provenance — PASS

All A1 fields present in the header and cross-verified: `unit-id`
CU-124-plinth-faucet-validator ✓; `corpus-row` CC-0124 ✓ (catalogue
row read: repo/contract/category match); `source-repo`
lley154/cardano-plinth-examples ✓; `source-commit`
3ee4607dc51bd63524238d81b42c38cb1d513dbe ✓ (ask; the checked-out
corpus path segment `3ee4607dc51b` matches); `source-path`
src/FaucetValidator.hs ✓; `source-sha256` ✓ (my shasum); `license:
Apache-2.0` ✓ (repo `LICENSE.md` head reads "Apache License Version
2.0" — A8 clean, no GPL/AGPL); `purpose: spending` ✓; `base-commit`
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f ✓ (ask); `date: 2026-09-27` ✓
(ask; SOURCE.md:12 agrees — no W1-style date split); `lane:
w3-cu-0124-pascard` ✓ (PAS-21(2) unit-based form; matches the
CU-113/CU-104 W3 convention). `reviewer: queued (a senior review is
pending; you never self-accept)` :13 — correct for a first-round
artifact per the ask's reviewer-field law (queued-plus-reviewer-id is
for artifacts already through an earlier round); byte-identical to the
CU-104/CU-113 W3 convention I diffed.

### 6. Parse evidence — PASS

The ask's named gate, run verbatim from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-124-plinth-faucet-validator/CU-124-plinth-faucet-validator.pascard
name: PlinthFaucetValidator
params: [Context]
body: [accept]
EXIT=0
```

First diagnostic line `name: PlinthFaucetValidator` — exactly what
VERIFICATION.md:21 records. Binary present (symlink
`_build/install/default/bin/pascard → …/pascard_main.exe`, mtime
2026-09-28); not stale by the campaign's freshness method (0 src/pascard
files newer than the exe; 0 commits touching src/pascard since the
base pin) — no build was needed or attempted. Controls: CU-084 EXIT=0
`body: [accept]`; CU-207 EXIT=0 `body: [accept]`; CU-113 EXIT=0; locked
fixture EXIT=1 `2:5 [PASC-E2001]` (the HARNESS.md baseline signature,
reproduced) — demonstrating the route still rejects the locked
register, so the artifact's clean parse reflects its own sanctioned
route-register forms, not a weakened route.

**A6 determination:** a6_confirmed = **true** — every form the artifact
uses is authority-sanctioned (class 2), and there is no parse failure
to reproduce or log (the gate exits 0). Since the route accepts, an
ACCEPT here is a plain accept; the accepted-pending-route shelter is
not invoked (same reasoning as the CU-104 W3-r1 ACCEPT).

---

## Findings

None blocking. Non-blocking observations:

- **OBS-1** (controller reconciliation, no artifact change): add a
  one-line out-of-scope disclosure of the repo companion
  `OneShotMintingPolicy.hs` (the minting half of catalogue row
  CC-0124's "Minting + spending") to the unit's LIMITATIONS at the
  integration gate, matching the accepted CU-207 companion-disclosure
  convention. Evidence: repo `src/` listing + OneShotMintingPolicy.hs
  head; `contract_catalogue.jsonl` CC-0124 row; CU-207 W1-r1 F-9 / r2
  verification table.
- **OBS-2** (no change required): header cites same-wave CU-113 as a
  posture precedent alongside the binding ones; CU-113 is unreviewed
  (no w3-r1 dossier). Honestly labeled "same-wave"; no claim rests on
  it.

## Checks run (all executed in this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the artifact → `74011141…3c97d14` — matches the
   ask's pin.
2. `shasum -a 256` on the pinned source `…/lley154/cardano-plinth-examples/3ee4607dc51b/src/FaucetValidator.hs`
   → `1155e33a…d70eb229` — matches the ask, header :7, SOURCE.md:9.
3. The ask's named gate (class 6 block above) → EXIT=0, first line
   `name: PlinthFaucetValidator` ≡ VERIFICATION.md:21.
4. Control gates: CU-084, CU-207, CU-113 pascard artifacts → EXIT=0
   each, `body: [accept]`; locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard` → EXIT=1,
   `2:5 [PASC-E2001]`.
5. Read the pinned source in full (198 lines); traced every policy
   element (class-1 table); confirmed no signer/validity constraint
   and the accuracy of every LIMITATIONS/header line citation.
6. Read the artifact in full (106 lines), the unit's SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, and the sibling artifacts cited as
   precedents (CU-084 full; CU-201 full; CU-207 full; CU-113 body;
   CU-104 header via grep).
7. Read the W1-r2 CU-207-pascard review in full (verdict REVISE with
   the shell-4 correction prescribed; on-disk CU-207 verified to carry
   the prescribed shape) and the CU-104-pascard W3-r1 REVIEW.md verdict
   header (ACCEPT, same posture).
8. Parser law reads: `src/pascard/parser.mly:2193-2205` (Bare_param),
   `:1104-1126` (check_script_usage / E2306), `:895-910` (E2305
   record-surface guard);
   `src/pascard/product_compile.ml:500-545` (`has_plutus` era-token
   routing — the lane's ":503-541" citation);
   `src/pascard/canonical_v2.ml:60-92` (ValuePaidToAtLeast takes
   beneficiary+amount only; AuthoritySpent takes txid+index).
9. Authority reads: REVIEW-RUBRIC.md (full), `sections/pascard.md`
   (full — PAS-01..PAS-21 + parse-gate note), HARNESS.md:38-80 (A6
   law, baseline route evidence), locked fixture (full), FC00/FC07
   canonicals (full), FC04 form via style guide PAS-11 + CU-201 body;
   Phase 8 authority PasCard section extracted (fixture normative;
   nothing contradicting shell 4).
10. Provenance cross-checks: catalogue `contract_catalogue.jsonl`
    CC-0124 row (repo, contract, category, "Minting + spending"
    purpose note); repo `LICENSE.md` head (Apache 2.0); repo `src/`
    listing (companion files); reviewer-field convention diffed
    against CU-104/CU-113.
11. Route freshness: `git diff --stat <base> HEAD -- src/pascard/` →
    empty; `git status --porcelain src/pascard/` → empty; `find
    src/pascard -type f -newer <exe>` → 0; `git log --oneline <base>..HEAD
    -- src/pascard/` → 0 commits. Unit directory `git status
    --porcelain` → clean.

## What I did NOT check

- **No build.** Per the ask I never ran `dune build` or `make`; the
  gate ran against the existing `_build` binary, freshness argued by
  mtime + git content (check 11), not by a rebuild.
- **No execution/eval/compile beyond `parse`** — no UPLC, no execution
  units, no transaction-level behavior; the fail-open net relation is
  reasoned from the source and the artifact text, not observed
  on-chain.
- **No corpus code executed, nothing written inside the corpus root**;
  corpus files were only read (`ls`, `sed`, `head`, `grep`).
- **Campaign ledgers not located/audited:** `coverage.jsonl`,
  `review-log.jsonl`, `catalogue-map.jsonl` were not found at the
  paths cited by earlier reviews (the staging tree now holds row
  shards only), so CU-124's ledger row, CU-207's final recorded state,
  and CU-113's review status were inferred from the artifacts and
  dossier tree on disk, not from a ledger read. SOURCE.md's
  controller-level "120/120 provenance_ok" claim is likewise not
  audited.
- **The four sibling-language artifacts of this unit** were not
  individually reviewed (out of scope for this per-artifact verdict);
  their LIMITATIONS sections were skimmed only for the cross-language
  posture note.
- **The other W3 pascard cells** — not reviewed here; CU-104's dossier
  was read only for its verdict line as precedent evidence.
- My only writes are `REVIEW.md` and `SHA256SUMS` in this dossier
  directory. No campaign ledger, no `src/`, `test/`, `Makefile`,
  `examples/` file — including the artifact under review — was
  modified.

## Verdict and disposition

**ACCEPT** — a6_confirmed: true. The artifact may be recorded accepted
(plain accept; the base-commit route parses it clean, EXIT=0). The
documented fail-open posture is the PAS-19(c) rung correctly taken for
a source whose every leg is below the locked surface, with the choice
recorded in both the header and LIMITATIONS, the net relation stated
correctly, and the exact shape mandated by prior senior review for the
same policy family (CU-207 W1-r2) and accepted for the same posture in
this round (CU-104). OBS-1/OBS-2 are controller-side notes that do not
require an artifact change or a revise round.
