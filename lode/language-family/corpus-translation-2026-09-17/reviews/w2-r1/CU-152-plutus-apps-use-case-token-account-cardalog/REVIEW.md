# REVIEW — CU-152-plutus-apps-use-case-token-account x cardalog (W2 round 1)

- **Verdict: ACCEPT** (accepted-pending-route; a6_confirmed = true)
- Unit: CU-152-plutus-apps-use-case-token-account / language: cardalog / wave W2, review round 1 (plan T-21)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.clog`
  (sha256 `7acebd511074a2fc008a99c5d5e28b16fed11493c71abe6401c0f923dd196d20` — recomputed this session with `shasum -a 256`, matches the ask)
- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review executed 2026-09-26
  (the ask's reviewer-identity line states date 2026-09-22; the actual run date is recorded here honestly).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present: `git cat-file -t` → `commit`).
- Bias control: the translator's self-report was never consulted; SOURCE.md/LIMITATIONS.md were
  treated as claims under audit, not proof. Every claim I could test is audited in §4 below.

## Class 1 — Fidelity (blocking): PASS

Source read in full: `…/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/TokenAccount.hs`
(232 lines; sha256 `36e2fd34bfd34a5a481e10390d750b3222e8ea0f14634069a85e76b47dc222c2` recomputed, matches
the expected value and the artifact header `% source-sha256`). The source's complete on-chain policy is
one condition in one function:

```
validate :: Account -> () -> () -> V2.ScriptContext -> Bool
validate account _ _ ptx = V2.valueSpent (V2.scriptContextTxInfo ptx) `Value.geq` accountToken account
```
(TokenAccount.hs:128-129; `accountToken (Account currency) = Value.assetClassValue currency 1` :123-125.)

Trace of every policy-bearing element:

| Source element | Source lines | Artifact disposition | Evidence |
|---|---|---|---|
| `valueSpent txInfo `Value.geq` assetClassValue currency 1` (the only condition) | :124-125, :128-129 | **Recorded capability gap (CLG-15)** — no input-value or asset-class relation exists on the locked surface; entry clause accepts without the token gate | header :41-49; LIMITATIONS.md cardalog :34; gap reality verified by my own grep (§4, check 6) |
| Datum type `()`, pattern-ignored (`_`) | :76-78, :129 | named ignore `_Datum` at the schema option position (present-or-absent), no datum module imported | artifact :95, header :59-65; accepted CU-148 precedent (§4, check 3) |
| Redeemer type `()`, pattern-ignored (`_`) | :77, :129 | named ignore `_Redeemer` | artifact :94, header :63-65 |
| Spending purpose (lock via `mustPayToTheScriptWithDatumInTx ()`, redeem via `spendUtxosFromTheScript`) | :149, :186 | `spending_script/2` head constructor; any other purpose is ordinary clause failure (CLG-03, LD-D1); `purpose: spending` header :8; **never swapped** — the newAccount mint is recorded as the separate Currency contract's policy, not this validator | artifact :95, header :25-29, :67-74; LIMITATIONS :36; catalogue row CC-0152 "Spending + minting" consistent (mint = Currency contract) |
| Validator parameter `Account`/`AssetClass` (mkTypedValidatorParam, makeLift) | :69, :131-134, :230 | dropped without a fabricated literal: deployment-fixed, no cardalog call site (its only consumer is the gapped leg); datum relocation declined with trust-model rationale | header :31-39; LIMITATIONS :35; disposition matches accepted CU-094 cardalog (§4, check 4) and CLG-19 |
| Off-chain PAB logic: endpoint loop, pay/redeem/balance drivers, newAccount mint orchestration, TokenAccountError | :91-121, :144-228 | not translated — no on-chain locked-surface counterpart | header :67-74; LIMITATIONS :36; line ranges verified against my full read |
| "no asset-class literal exists anywhere in the source" | whole file | verified true — the only AssetClass construction is `Value.assetClass sym tokenName` :228 over runtime values | my full read of TokenAccount.hs |

Net acceptance relation is stated per CLG-17 in both the header (:51-57: "weaker than the source —
every context the source accepts … is accepted, and so is every other spending context at the script
address") and LIMITATIONS (:34). The blanket "every other spending context" sentence also subsumes the
narrow malformed/foreign-datum corner (the source's `fromData :: BuiltinData -> ()` decode would reject
a non-unit datum where the artifact's `_Datum` admits it) — the translator separately disclosed exactly
this uncertainty (LIMITATIONS lane-uncertainty (1)), and the accepted CU-148 pilot-r1 review adjudicated
the identical `()` datum shape as acceptance-unchanged because no attested `unit`/`nothing` constructor
exists to spell a tighter head (pilot-r1 CU-148 REVIEW.md "Datum-slot variable adjudication").

Posture adjudication (CLG-17 ladder): rung (a) expressible-subset as a head-only clause, not fail-closed
rung (b). The source itself is permissive by design (any token holder spends; the gapped leg is a
custody check, and failing closed would reject the very spends the source exists to authorize). The
accepted CU-094 cardalog Buy leg — payment-integrity conditions gapped, expressible-subset accepted
net-weaker — is the in-wave reviewed precedent for exactly this rung choice (w2-r1 CU-094 cardalog
REVIEW.md, Verdict ACCEPT). The rung is disclosed with the mandatory net-relation sentence. No silent
simplification found anywhere. **No finding.**

## Class 2 — Surface legality (blocking): PASS

Full form inventory of the artifact's code section (:83-95), each item sanctioned:

| Form | Sanction |
|---|---|
| `:- module(cu152_token_account, [account_spend/1]).` (:83) | locked fixture :1 (CLG-02) |
| `:- use_module(cardano_plutus_v3).` (:84) | locked fixture :2 (CLG-02) |
| no datum-module import | source defines no datum schema (`DatumType = ()`, :76-78); inline schema declarations prohibited (CLG-15); accepted CU-148 :62 does exactly this |
| `:- plutus(v3).` (:86) | locked fixture :5 |
| `:- export_validator(account_spend/1).` (:87) | locked fixture :6 (CLG-03) |
| no `:- traversal_bound` | LD-D2: unused bounds are located errors; no clause enumerates signatories; accepted CU-086/CU-089 cardalog precedent (§4, check 5) |
| nested head `script_context(_TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))` (:92-95) | fixture :10-17 deep-pattern shape (CLG-04); bare `_Datum` at the option position exactly as accepted CU-148 :83 and CU-086 (:66-68 comment: "`_Datum` is a named ignore at the option position and matches both just(...) and nothing") |
| named ignores `_TxInfo`/`_Redeemer`/`_TxOutRef`/`_Datum`, never rebound | CLG-05, LD-D1 ("None of these forms bypasses validation of its enclosing schema") |
| body-less entry clause (a Horn fact) | locked ordinary-Prolog form list includes "a clause … and the final period" (authority §fc01-cardalog); LD-D1 semantics (a solution accepts) accommodate a fact; FC00 `always_accept.` is the pre-lock canonical analog (`examples/family/contracts/FC00-always-accept/cardalog/port.clog:2`) |
| `%` comments only | CLG-01; no `/* */`, `#`, or slash comments anywhere |

No invented syntax, no pseudo-imports, no embedded UPLC, no cross-language leakage (no PasCard
`PaymentKeyHash('…')`, BASIC `DIM`, COBOL `PIC`, or q `[`…`]` application). Route behavior was NOT used
as the legality test: the artifact's parse rejection (§6) is the same failure class as the locked
fixture's own rejection, which is A6 evidence, not a defect. **No finding.**

## Class 3 — Idiomaticity (quality): PASS

Naming follows CLG-14 and the W2 convention: module `cu152_token_account` (the W2 short form, matching
accepted `cu094_mesh_marketplace`/CU-097 style; the translator flagged the choice vs the pilot's long
form in lane-uncertainty (2) — both forms attested, no rule prefers one). Predicate `account_spend/1`
is policy-descriptive; directive order follows the locked skeleton (CLG-02) minus the justifiably absent
datum module and traversal bound; the technical header comment block models CU-148's accepted layout;
variables uppercase, atoms lowercase snake_case. Reads like the locked fixture restricted to its head.
**No finding** (no non-idiomatic-but-legal constructs to cite).

## Class 4 — Honesty (blocking): PASS

Every testable claim in the header/SOURCE.md/LIMITATIONS.md audited against reality (checks run, §7):

1. **Source line citations** — all accurate against my full read: Account newtype :69-72 ✓; module
   doc comment :13-16 ✓; validate :128-129 ✓; accountToken :123-125 ✓; DatumType/RedeemerType :76-78 ✓;
   payTx :149 ✓; spendUtxosFromTheScript :186 ✓; typedValidator :131-134 ✓; makeLift :230 ✓;
   tokenAccountContract :106-121 ✓; drivers :144-214 ✓; newAccount :217-228 ✓; TokenAccountError :91-103 ✓.
   One immaterial nit: header :22-23 cites the `_ _` ignore patterns to "source line 128"; they appear
   on the definition line :129 (:128 is the type signature). The function is cited as :128-129 elsewhere
   in the same header and LIMITATIONS cites :129 for the policy — comment-level imprecision inside a
   correctly identified span, not a fidelity misstatement.
2. **"no input-value relation on this surface"** — verified by my own grep over all campaign `*.clog`
   (§7 check 6): `tx_input|tx_inputs|input_credential|find_own_input|own_input|tx_spent|tx_out_ref`
   appear **only inside `%` comments**, never in code. The header's "grep zero matches" phrasing cites
   the W1-r1 CU-026 review §9 check 5, which I confirmed exists and recorded zero matches at that time
   (reviews/w1-r1/CU-026-…-cardalog/REVIEW.md:84,323); today's comment-level matches (including this
   artifact's own header) do not touch the substantive claim.
3. **"value_geq appears only inside % comments"** — verified: `value_geq` occurs at CU-094:47,
   CU-097:22/24/51/53, CU-017:61, and this artifact :46 — all `%` comments, zero code usage. The header's
   file enumeration ("CU-094/CU-097 headers") is not exhaustive (CU-017 predates, its own header adds
   one) — the substantive claim (no `value_geq` relation on the surface) is true.
4. **CU-148 precedent** — verified: pilot-r1 dossier `reviews/pilot-r1/CU-148-plutus-apps-use-case-pubkey-cardalog/REVIEW.md:3`
   "VERDICT: ACCEPT — a6_confirmed: true"; CU-148.clog:83 carries the identical
   `spending_script(_TxOutRef, _Datum)` bare-datum head with no datum-module import, and its review's
   datum-slot adjudication sustains the shape.
5. **CU-086/CU-089 precedent** (no traversal_bound) — verified: neither artifact declares
   `:- traversal_bound` (grep `^:- traversal_bound` → no match); CU-086.clog:69 comment records the same
   LD-D2 rationale; coverage ledger records CU-086 cardalog "ACCEPT (W1 round 1)" and CU-089 cardalog
   "ACCEPT (W1 round 2, FINAL)", both accepted-pending-route.
6. **CU-094/CU-097 disposition + posture precedents** — verified: both artifacts drop validator
   parameters feeding only gapped legs with no fabricated literal (CU-094.clog:55-60), both ACCEPTED in
   this wave (w2-r1 dossiers, Verdict ACCEPT, a6_confirmed true). LIMITATIONS lane-uncertainty's phrase
   "the accepted CU-094 Buy / CU-097 Swap" is accurate as of today (the acceptances landed in this same
   review wave); it appears only in the self-report section I do not credit, and the artifact header
   itself cites only the *disposition*, not the acceptance.
7. **VERIFICATION.md data** — reproduced byte-for-byte (§6); not fake.
8. **License/provenance claims** — verified (§5).

No overstated fidelity (the artifact claims the weakest posture and says so prominently), no missing
limitation I could identify, no fabricated evidence. **No finding.**

## Class 5 — License/provenance (blocking): PASS (two non-blocking advisories)

Header block (artifact :1-12) carries every A1 field, each verified:

- unit-id CU-152-plutus-apps-use-case-token-account ✓; corpus-row CC-0152 ✓ (catalogue
  `contract_catalogue.jsonl` CC-0152 = "plutus-apps use case — Token account", "Token account / custody",
  verified in the corpus snapshot); source-repo IntersectMBO/plutus-apps ✓; source-commit
  `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a` ✓ (corpus pin directory); source-path ✓ (file exists at the
  pin); source-sha256 ✓ (recomputed, matches); license Apache-2.0 ✓ (corpus `LICENSE` at the pinned
  tree reads "Apache License / Version 2.0, January 2004"); purpose: spending ✓; base-commit ✓ (matches
  the ask; `git cat-file -t` → commit); reviewer: `queued` ✓ (first review round — correct per CLG-19(1)
  and the ask; the controller fills it after ACCEPT).

**Advisory A (non-blocking, class 5):** header `% lane: w2-cu-0152-cardalog` (zero-padded) vs
coverage.jsonl `w2-cu-152-cardalog` (unpadded, corpus-idiomatic/cardano-2026-08-29/coverage.jsonl:273).
Systematic, not artifact-specific: all 24 W2 cardalog headers carry the zero-padded form (grep count
24/24), and already-accepted artifacts share it (CU-001 header `w1-cu-0001-cardalog` vs ledger
`w1-cu-001-cardalog`; CU-148 header `pilot-cu-0148-cardalog` vs ledger `pilot-cu-148-cardalog`). The
accepted CU-094 w2-r1 review recorded the identical shape as non-blocking F-2. Wave-level convention
reconciliation is the controller's; changing only this artifact would make it inconsistent with its
119 W2 siblings.

**Advisory B (non-blocking, class 5):** header `% date: 2026-09-24` vs SOURCE.md "Translation date:
2026-09-26" and VERIFICATION.md "date: 2026-09-26 (W2 authoring gate)"; the file first appears in commit
`908fdbacc` (2026-09-26). All 24 W2 cardalog headers carry 2026-09-24 (lane authoring date); SOURCE.md
carries the gate/commit date. Both are real campaign dates; the CU-094 w2-r1 review recorded the
identical shape as non-blocking F-3. No fabricated data.

**No blocking finding.**

## Class 6 — Parse evidence (blocking): PASS — a6_confirmed = true

VERIFICATION.md cardalog entry records: command `dune exec cardalog -- check <artifact>` (executed via
`_build/install/default/bin/cardalog`), exit 1, mechanical state `parse-rejected-route-prelock`,
diagnostic `cardalog check: CLOG-LC2-E-PARSE: …/CU-152-….clog:83:32-83:32: invalid character '['`.

Reproduced by me this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.clog:83:32-83:32: invalid character '['
EXIT=1
```

Byte-identical to the VERIFICATION.md record and to the ask's expected first diagnostic. Line 83 is the
`:- module(...)` directive; column 32 is the `[` of the export list — the pre-lock route rejecting the
locked `module/2` form. Baseline comparison reproduced this session:

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1
```

The byte-locked fixture fails the same route at the same character class — the artifact's rejection
stems from the locked-surface form itself, not from any unsanctioned construct. Per rubric §5 (A6):
(a) every locked-surface form the artifact uses is authority-sanctioned (§2 inventory), and (b) the
parse failure is reproduced and logged (VERIFICATION.md + this dossier). **a6_confirmed = true**;
accepted-pending-route is the correct recording. The coverage ledger row (coverage.jsonl:273) already
carries the identical diagnostic, exit 1, and sha256 — all match my reproduction.

## Checks run (all in this session, from /Users/angerman/Projects/zw3rk/cabol unless stated)

1. `shasum -a 256` on the corpus source file → `36e2fd34…222c2` (matches ask + header) and on the
   artifact → `7acebd51…196d20` (matches ask).
2. Full read: TokenAccount.hs (232 lines), the artifact (95 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md (CLG-01..CLG-19), the locked fixture,
   HARNESS.md, Phase 8 authority LD-D1..LD-D4 sections, CU-148.clog, CU-094.clog (header+body),
   CU-086.clog skeleton notes, FC00–FC05 cardalog example heads.
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic as above (A6 reproduction).
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` →
   exit 1, `:1:33-1:33: invalid character '['` (failure-class baseline).
5. `grep -rEln "tx_input|tx_inputs|input_credential|find_own_input|own_input|tx_spent|tx_out_ref"
   examples/corpus-idiomatic --include='*.clog'` then filtering out `%`-comment lines → **zero
   non-comment matches** (input-value relations: comments only, no code usage).
6. `grep -rn "value_geq" examples/corpus-idiomatic --include='*.clog'` → 8 hits, all `%` comments.
7. Precedent verification reads: pilot-r1 CU-148 cardalog REVIEW.md (ACCEPT, a6 true; datum-slot
   adjudication); w2-r1 CU-094/CU-097 cardalog REVIEW.md (ACCEPT, a6 true; F-2/F-3 advisories);
   w1-r1 CU-026 cardalog REVIEW.md:84,323 (§9 check 5 zero-match grep record); coverage.jsonl rows for
   CU-086/CU-089/CU-152 cardalog (review states; CU-152 row :273 lane/diagnostic/sha256).
8. Convention surveys: `% lane:` across all campaign `.clog` (24/24 W2 zero-padded; accepted W1/pilot
   artifacts zero-padded vs unpadded ledger); `% date:` across campaign `.clog` (33x 2026-09-22,
   1x 2026-09-23, 24x 2026-09-24); `^:- traversal_bound` in CU-086/CU-089 `.clog` → no match.
9. Corpus snapshot reads: catalogue `contract_catalogue.{csv,jsonl}` row CC-0152 (name, category,
   "Spending + minting"); `repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/LICENSE` → Apache-2.0.
10. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`; `git log` on the unit
    directory (first appearance `908fdbacc`, 2026-09-26).

## What I did NOT check

- The sibling four languages' artifacts of this unit (adabasic/cabol/karda/pascard) — out of scope for
  this single-artifact review; the cross-language posture divergence the adabasic lane self-report flags
  (fail-open pascard vs fail-closed adabasic vs net-weaker cardalog) is a unit-level reconciliation item
  for the controller, not this artifact's defect. I did not review or score any sibling.
- Whether `cardano_plutus_v3` resolves as a product schema module — at the campaign base commit it does
  not (CLG-15 product-schema row; plan §2.2), which is precisely the A6 accepted-pending-route condition
  already scored; no future-base resolution was attempted (the ask prohibits builds).
- The Plutus ledger's exact phase-1 behavior for script outputs locked without a datum (unspendable
  before the validator runs) — reasoned from framework knowledge only as context for the datum-slot
  adjudication; not re-verified against ledger source, and not load-bearing for any class score (the
  net-weaker sentence subsumes the corner regardless).
- No revise-round history exists for this artifact (W2 round 1; review-log not consulted for scoring —
  the header `reviewer: queued` is consistent with a first round).

## Reviewer identity

moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max; review provider per
the user's 2026-09-24 third substitution (CLAUDE.md). Not the author of the artifact (lane
w2-cu-0152-cardalog authored it; this reviewer is a separate fresh instance per plan L-5/I-6).
Review executed 2026-09-26.

## Verdict

Zero blocking findings in all six rubric classes; two non-blocking systematic provenance advisories
(A: zero-padded header lane id vs coverage ledger; B: header date vs SOURCE.md gate date — both
wave-wide conventions previously recorded as non-blocking in the accepted CU-094 w2-r1 review).
**Verdict: ACCEPT** — record **accepted-pending-route** (a6_confirmed = true) per rubric §5; the route
rejection is reproduced, logged, and stems exclusively from authority-sanctioned locked-surface forms.
