# REVIEW — W7 r1 — CU-046-sundaeswap-yield-farming-v2-freezer x cardalog

**VERDICT: ACCEPT** (accepted-pending-route per A6 — a6_confirmed: true; today's
`cardalog check` route rejects the locked module form, reproduced below)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-30.
  Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W7 round 1
  (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-046-sundaeswap-yield-farming-v2-freezer/CU-046-sundaeswap-yield-farming-v2-freezer.clog`
  — sha256 verified `dc342264f1c80a2effe180ab057448a9ba6c1f63d17ab4196c9e4ff631e06d7c`
  (matches the ask; `shasum -a 256`, this session).
- Source of record: corpus `repositories/SundaeSwap-finance/sundae-yield-v2/2c17e3005eab/contracts/freezer/validators/freezer.ak`
  — read IN FULL (69 lines); sha256 verified `572b7c3745ec6985740aca9e10334f2c9a033a2fb9f2f55806737a2d955be56d`
  (matches the ask's expected hash). Never executed.
- Rubric: `reviews/../REVIEW-RUBRIC.md` six classes. Style authority:
  `sections/cardalog.md` (CLG-01..CLG-19), locked fixture
  `test/family/locked_fc01/family_vesting_claim.clog`, FC00–FC07 cardalog
  examples, Phase 8 authority.
- Bias control: no translator self-report seen or reconstructed. SOURCE.md /
  LIMITATIONS.md / VERIFICATION.md audited as controller-assembled claims;
  none credited as proof — every checkable claim was re-run or re-read.

## Findings

Zero blocking findings across the six classes. Two non-blocking observations
for the controller's unit reconciliation record (O-1, O-2 below).

### Class 1 — Fidelity: PASS

- The source's entire on-chain policy is one call:
  `multisig.satisfied(datum.owner, ctx.transaction.extra_signatories, ctx.transaction.validity_range)`
  (freezer.ak:27-31, sole validator `can_unlock`, freezer.ak:21-33). The
  artifact renders the expressible subset: datum owner bound in the head
  (`just(stake_datum(Owner, _Data))`, artifact :117-124) and the membership
  `tx_signer(TxInfo, Owner)` (:124) — same field, same direction (datum key
  must be among the tx signatories). The Signature-leaf semantics ground is
  verified verbatim in the corpus copy the header cites:
  `extracted-contracts/GH-0147/lib/sundae/multisig.ak:28`
  `Signature { key_hash } -> list.has(signatories, key_hash)` (validity range
  unused on that arm — confirming the artifact's non-use of the range).
- Composite-owner class (AllOf/AnyOf/AtLeast, Before/After fences; variant set
  verified at the pinned repo's `types/multisig.go:12-19`): dropped by datum
  coarsening (owner typed payment_key_hash), rejects at the typed datum
  binding — recorded in the header (:42-57, :76-84) and LIMITATIONS.md
  cardalog items 1-3 as a strictly-stronger disclosed liveness loss. CLG-17(a)
  posture on the CU-017/CU-157 coarsening convention — CU-157's accepted
  cardalog record uses the same shape
  (`yield_farming_datum(Owner, _LpCs, _LpTn)` + `tx_signer(TxInfo, Owner)`,
  CU-157 .clog:186-191; its LIMITATIONS:86 "Owner Address coarsened to
  payment_key_hash in the datum module (CU-017 Address convention)"). The
  CU-061 expressibility record the header cites is real: CU-061 cardalog
  LIMITATIONS:55 documents that datum-carried list membership has no locked
  construct. PasCard sibling took the same Signature-leaf subset; adabasic
  took full fail-closed — disclosed unit-level posture split, a controller
  reconciliation item per the ask, not a per-cell defect.
- Every other source element is traceable or recorded: `data` field opaque as
  `_Data` (source :10, never read — "NOTE: Unused" :14); `Delegation` type
  (:15-19) untranslated (no on-chain consumer); Void redeemer `_r` (:24) as
  `_Redeemer` with CU-144 precedent; commented-out test scaffold (:35-69)
  untranslated; validity range not spelled because the translated leaf
  consults no range and the validator body calls no time-fence helper
  (CLG-16 correctly inapplicable — no helper mapping to pin). The source pins
  no key hash / deadline / amount literal; the artifact fabricates none
  (verified: the source's only literals sit inside the commented test block).
- Purpose preserved (A9): `purpose: spending` (artifact :8) spelled
  structurally by `spending_script(_TxOutRef, just(...))` in the head (:121);
  corroborated by the source's own Spend scaffold (freezer.ak:66) and the
  corpus manifest row CC-0046 `"Script purpose": "Spending"`
  (manifest/contracts.jsonl, read this session).

### Class 2 — Surface legality: PASS (A6 confirmed)

Every body form is the fixture's own, line-for-line in kind:
`:- module(<name>, [can_unlock/1]).` (fixture:1 form; name
`cu046_sundaeswap_yield_farming_v2_freezer` follows the accepted
`cuNNN_<snake>` convention — CU-005/061/144/157 all verified this session);
`:- use_module(cardano_plutus_v3).` / `:- use_module(stake_datum_v1).`
(fixture:2-3); `:- plutus(v3).` (fixture:5); `:- export_validator(can_unlock/1).`
(fixture:6); `:- traversal_bound(tx_signer/2, signatories_of(1)).` (fixture:7,
for the identical ground-key `tx_signer/2` call the fixture itself makes at
:18); head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef,
just(stake_datum(Owner, _Data))))` (fixture:10-17 shape, CLG-03/04/05); single
body conjunct `tx_signer(TxInfo, Owner).` (fixture:18, CLG-06). Percent
comments only (CLG-01). No invented directives, no Mercury declarations, no
cut/disjunction/aggregates (CLG-08/11/12/15), no fabricated literals or
pseudo-imports (A7). `stake_datum_v1` is the CLG-15 last-row named-but-not-
resolvable schema product — A6 accepted-pending-route applies and is disclosed
(header :90-101; LIMITATIONS cardalog item 2).

### Class 3 — Idiomaticity: PASS

Layout, comment discipline, header order (unit-id … purpose :8, lane :11,
reviewer :12 — identical field order to accepted CU-061/CU-157, verified by
grep), banner length, and naming all match the locked fixture and the accepted
prior-wave artifacts. Entry name `can_unlock` preserves the source's validator
fn name and is policy-descriptive (CLG-03/14 — name is free, must describe
policy). No CLG-nn rewrite to demand.

### Class 4 — Honesty: PASS

Every header line-citation into freezer.ak re-checked against my full read —
all exact (:9-12 datum, :14 NOTE, :15-19 Delegation, :21-33 validator, :24
redeemer, :27-31 call, :35-69 test, :66 Spend scaffold). External evidence
claims verified: `aiken.lock` pins `SundaeSwap-finance/aicone` version
`"main"`, no commit (`contracts/freezer/aiken.lock:9-12` and `:20-23`, read
this session — the unversioned-pin uncertainty is recorded honestly in header
and LIMITATIONS); Go mirror six variants no-withdrawal-leg
(`types/multisig.go:12-19`); GH-0147 copy carries the 4-arg `satisfied` (:21-25)
plus a `Script` variant the Go mirror lacks (:18), cited off the pinned
path/hash for ABI facts only — exactly as the LIMITATIONS states. License
disclosure exact: the manifest row CC-0046 carries **no license key at all**
(python filter over contracts.jsonl returned `{}`), so "empty corpus record,
user promotion 2026-09-30, recorded verbatim unknown" is accurate (per the
ask, the underlying license question was settled by the user; the disclosure
is judged and is exact). Net-relation sentence (equal on Signature-leaf class,
strictly stronger on composites, never weaker) holds on the policy plane it
enumerates.

**O-1 (non-blocking, controller reconciliation):** the redeemer-decode corner
(any redeemer payload passes where the source's Void typecheck would reject)
is recorded as a "weaker corner" in the unit's **cabol** section but not in
the cardalog section, which instead cites the accepted CU-144 framing
("boundary shape change, no policy change" — CU-144 LIMITATIONS:25). On this
surface the corner is unaddressable (CLG-15: redeemer-pattern clause heads
unattested; the fixture ignores the redeemer), and the header scopes its
"never weaker" claim to the datum/signatory policy classes it enumerates, so
this is a wording asymmetry between siblings, not a hidden policy difference.
A one-line LIMITATIONS addition naming the corner would perfect the record;
not required for acceptance given CU-144 precedent and surface impossibility.

**O-2 (non-blocking, pascard-section factual error):** the unit LIMITATIONS
pascard section claims the pinned snapshot "carries no lib/ or aiken.lock
locally" — inaccurate: `contracts/freezer/aiken.lock` exists (read this
session). The cardalog section records the correct fact, so the cardalog cell
is not implicated; flagged for the controller's unit-level pass.

### Class 5 — License/provenance: PASS

All twelve A1 header fields present (artifact :1-12), values verified: row
CC-0046, repo, pin 2c17e3005eab…, path, source sha256 (re-hashed, equal),
license unknown (exact), base commit 2c2700dcc… (matches ask), date 2026-09-30,
lane `w7-cu-0046-cardalog` (accepted `wN-cu-NNNN-cardalog` convention —
CU-061 `w1-cu-0061-cardalog`, CU-157 `w4-cu-0157-cardalog`, grep this
session), reviewer `queued` with parenthetical (both bare and parenthesized
forms appear in accepted precedents; correct for a first-round artifact —
never self-filled). No GPL/AGPL question arises (A8: record is empty and
disclosed as such; user ruling 2026-09-30).

### Class 6 — Parse evidence: PASS (reproduced)

VERIFICATION.md cardalog section records command, exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic. Reproduced by me, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-046-sundaeswap-yield-farming-v2-freezer/CU-046-sundaeswap-yield-farming-v2-freezer.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-046-sundaeswap-yield-farming-v2-freezer/CU-046-sundaeswap-yield-farming-v2-freezer.clog:103:54-103:54: invalid character '['
EXIT=1
```

Line 103 col 54 is the `[` of the `module/2` export list — the locked
fixture's own line-1 form. Control: the byte-locked fixture rejects
identically under the same route (`…family_vesting_claim.clog:1:33-1:33:
invalid character '['`, exit 1 — run this session). So the rejection is the
pre-lock route rejecting the sanctioned locked surface, evidence not defect
(A6(a)). The recorded diagnostic is a fixed-width truncation of the true first
line whose prefix matches my reproduction exactly (the ask quotes the same
truncation convention); exit and mechanical state match. A6(b) satisfied.

**a6_confirmed = true** — every locked-surface form used is
fixture/authority/style-guide sanctioned (Class 2 above), and the parse
failure is reproduced and logged. Verdict is therefore ACCEPT with the
artifact standing as accepted-pending-route until the route speaks the locked
surface.

## Checks run (this session)

1. `shasum -a 256` artifact + corpus source — both match the ask (outputs above).
2. Full read of `freezer.ak` (69 lines) and of the artifact (124 lines).
3. `_build/install/default/bin/cardalog check <artifact>` — exit 1,
   `CLOG-LC2-E-PARSE … :103:54-103:54: invalid character '['` (full line above).
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   — exit 1, `…:1:33-1:33: invalid character '['` (rejection-class control).
5. Read of `types/multisig.go:12-19` (six-variant set), `contracts/freezer/aiken.lock:9-23`
   (aicone@"main", no commit), `extracted-contracts/GH-0147/lib/sundae/multisig.ak:15-35`
   (4-arg satisfied; :28 Signature leaf; :18 Script variant).
6. Manifest row CC-0046 read (`manifest/contracts.jsonl`): Script purpose
   "Spending", Category "DeFi / staking", no license key present.
7. Convention greps over accepted precedents CU-005/017/061/144/157 (header
   field order/lane/reviewer forms, module-name convention, CU-157 coarsening
   record, CU-061 expressibility record, CU-144 unused-redeemer framing).
8. Read of rubric, style guide `sections/cardalog.md`, locked fixture, and
   SOURCE.md / LIMITATIONS.md / VERIFICATION.md of the unit.

## What I did NOT check

- No dune/make build (forbidden by the ask; none needed — the check binary
  existed and ran).
- The four sibling artifacts (.cabol/.pascard/.abas/.karda) were not reviewed
  (out of scope for this cell); sibling-section statements in the unit
  LIMITATIONS were read only where they bear on the cardalog claims (O-1/O-2).
- GH-0147's exact repository identity vs the pinned aicone revision was not
  traced beyond the corpus copy itself; the artifact itself discloses the pin
  as unversioned and cites that copy for ABI facts only, which I verified.
- Whether an over-length/composite datum decodes against the stand-in
  `stake_datum_v1` schema cannot be tested at this base (schema products
  unresolvable — CLG-15 last row; A6 posture) — judged on disclosure, which
  is present.
- The lanes' "provenance verified 5/5" self-claims were not credited; I
  re-verified the hashes myself instead.
