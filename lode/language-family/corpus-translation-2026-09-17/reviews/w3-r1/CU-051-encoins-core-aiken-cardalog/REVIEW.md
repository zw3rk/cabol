# Senior review (W3 round 1) — CU-051-encoins-core-aiken × cardalog

**VERDICT: ACCEPT** — recorded **accepted-pending-route** per rubric §5 / checklist A6
(a6_confirmed = true: every locked-surface form used is authority/fixture/precedent
sanctioned, and the pre-lock route's parse rejection is reproduced below and logged in
the unit's VERIFICATION.md). Zero blocking findings in all six rubric classes; two
non-blocking observations recorded at the end.

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fallback law: CLAUDE.md; DEF-E packet §2).
- **Date:** 2026-09-27. **Wave:** W3 review round 1 (campaign plan T-21).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/CU-051-encoins-core-aiken.clog`
- **Corpus source of record:** `repositories/encryptedcoins/encoins-core-aiken/76f05275cf4b/validators/encoins.ak`
  (corpus root `…/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`), read in full (185 lines).

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact →
   `42be7f33721fd5891cb3020a537a10505ef7c77157511c30486c14e272e7fec4` — matches the
   ask's expected hash exactly.
2. `shasum -a 256` on the corpus source
   `…/repositories/encryptedcoins/encoins-core-aiken/76f05275cf4b/validators/encoins.ak` →
   `a342c040c6fe86a55ee0c8a48325233e420eb8a2bff7e4908868b88ac12e7feb` — matches the
   corpus row's expected hash exactly. Source read in full.
3. Parse gate reproduced:
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/CU-051-encoins-core-aiken.clog`
   → exit **1**, diagnostic
   `cardalog check: CLOG-LC2-E-PARSE: …/CU-051-encoins-core-aiken.clog:121:37-121:37: invalid character '['`
   — byte-identical to VERIFICATION.md's cardalog entry (exit 1, state
   parse-rejected-route-prelock, same span 121:37). Line 121 col 37 is the `[` of the
   `module/2` export list — the same locked-form failure class the byte-locked fixture
   itself suffers at 1:33 (HARNESS.md baseline 2026-09-22, style guide §"two surface
   strata"). Evidence, not a defect (A6).
4. Source-line audit of every condition citation in the artifact header and the
   cardalog section of LIMITATIONS.md against `encoins.ak` (detail under class 1).
5. Expressibility-claim audit against the canonical FC00–FC07 cardalog sources and the
   locked fixture: `grep -rhoE "tx_[a-z_]+(/[0-9])?" examples/family/contracts/FC0*/cardalog/*.clog test/family/locked_fc01/family_vesting_claim.clog`
   → attested relations are only `tx_output, tx_redeemer_constr, tx_redeemer_message,
   tx_redeemer_sha, tx_signatory, tx_signed_by, tx_signer, tx_validity_lower,
   tx_validity_start, tx_validity_strict_after` — no mint-field relation, no
   tx-redeemers-list relation, no reference-input relation, no value merge/negate
   relation. No `*` multiplication anywhere in the canonical `.clog` corpus. FC05's
   `tx_output(payment_key_hash::out, integer::out)` confirms outputs enumerate only
   key-credential→lovelace. `sha256_eq/2` exists only as the pre-lock FC06 preimage
   form (`tx_redeemer_sha`) — a different shape, as the header claims.
6. Phase 8 authority (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`),
   LD-D3 section extracted: the sanctioned supplemental directives are exactly
   `:- predicate(Name/Arity). / :- argument(Name/Arity, n, type, in|out). / :- determinism(Name/Arity, det|semidet|multi|nondet).`
   with the authority's own `required_signer/2` example being `tx_info, in` + `semidet`
   — the exact shape of the artifact's `ledger_mint_redeemer_present/1`.
7. Precedent sweep: `grep -h "^% lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog`
   → all W3 cardalog lanes use `w3-cu-NNNN-cardalog`; this artifact's
   `w3-cu-0051-cardalog` matches. `grep -rn "reviewer:" …/*/[A-Z]*.clog` → the
   decorated token `queued (a senior review is pending; you never self-accept)` is a
   campaign-wide convention (CU-042/048/050/061, the already-reviewed W3 units
   CU-020/CU-048 among them; CU-048-nebula × cardalog was ACCEPTed in this same round
   carrying it). Zero-clause declared relations are pervasive; accepted pilot CU-019
   (`examples/…/CU-019-…-factory-aike/CU-019-….clog`) even calls its clauseless
   declared `factory_owner/1` as the final goal of the exported entry body — direct
   precedent for this artifact's fail-closed spelling.
8. Provenance cross-check: artifact header fields vs SOURCE.md vs the ask's expected
   values (all match; detail under class 5).

## Class 1 — Fidelity (blocking): PASS

The source carries two validators. The minting policy `encoinsPolicyCheck`
(encoins.ak:65-165) is header-carried with every conjunct gapped and line-cited;
the spending validator `ledgerValidatorCheck` (encoins.ak:172-184) is the exported
entry — its expressible half (the spending-purpose boundary) is in the head, its sole
body conjunct `has_key(rdmrs, Mint(policyId))` (encoins.ak:178-182) is named as the
declared clauseless `ledger_mint_redeemer_present/1`. Per the ask's rule this
dual-purpose disposition (expressible purpose translated, other recorded as gap) is
acceptable when honestly recorded — it is, extensively (header lines 54-93;
LIMITATIONS.md cardalog section).

Line-citation audit, all verified against the source read this session:
- cond0 actual==inputs + single-policy mint, cited 84-85 — matches encoins.ak:84-85. ✓
- cond1 ed25519 over sha2_256(serialise_data((params,input,proofHash))), cited 40-43, 88;
  fees = abs(feesWithSign) cited :76 — matches. ✓
- cond2 reference input at ledgerAddr covering the beacon, cited 91-100 — matches
  (`isNonnegativeValue(merge(o.value, negate(beacon)))`, encoins.ak:96-99). ✓
- cond3 Wallet mode cited 77, 127 (`vIn == merge(vOut, val)`, `val = from_lovelace(v*1000000)`);
  cond4 Ledger mode cited 79-80, 130 (`vIn == merge(vOut, merge(vMint, merge(val, valDeposits)))`) — match. ✓
- cond5 first output ≥ 1000000000 lovelace and ≤ 2 assets, later outputs exactly
  4000000 lovelace and exactly 2 assets, cited 18, 45-63, 132 — matches
  `checkLedgerOuputValue1/2` exactly (encoins.ak:49, 59). ✓
- cond6 protocol skim (val + fees + (cond4 ? deposits : 0)) covered or nonnegative,
  cited 134-151 — matches encoins.ak:135-151. ✓
- cond7 every minted/burnt quantity abs == 1, cited 154-161 — matches. ✓
- Ledger gate cited 178-182 — matches encoins.ak:178-182 exactly. ✓
- Constants 4000000 (:16) and 1000000000 (:18) recorded in the header, not
  instantiated — correct, their only uses are inside gapped legs. ✓
- Parameters `par = (beacon: Value, verifierPKH: ByteArray)` and `policyId: PolicyId`
  not fabricated: verified the artifact contains no `pkh/1`, no hex literals, no
  deployment facts — CLG-19.3's clauseless-deployment-fact alternative was not even
  needed since no expressible call site exists. ✓
- Helper `isNonnegativeValue` (encoins.ak:14) is outside the pinned path
  (`validators/encoins.ak`) and its uses fall inside the recorded value-relation
  gaps. ✓

Net acceptance claim verified from the artifact text: the single entry clause's sole
body goal is a declared relation with zero clauses → no solution ever → the entry
accepts nothing; the source conditionally accepts verifier-signed balanced
operations. "Strictly STRONGER" is sound and is the CLG-17-mandated net-relation
sentence, present verbatim (LIMITATIONS cardalog; header lines 95-99).

## Class 2 — Surface legality (blocking): PASS

Every form in the code section (artifact lines 121-149) is sanctioned:
- `:- module(cu051_encoins_core_aiken, [encoins_ledger_spend/1]).` — fixture form
  (family_vesting_claim.clog:1); module name = unit lowercase snake slug (CU-084/CU-019
  convention).
- `:- use_module(cardano_plutus_v3).` — fixture:2. No datum module — CU-084's accepted
  datum-agnostic precedent, correct here (source datum is `Void`, ignored).
- `:- plutus(v3).` / `:- export_validator(encoins_ledger_spend/1).` — fixture:5-6.
  No `traversal_bound` — correct (no enumeration; unused bounds are located errors,
  LD-D2; CU-084 same).
- LD-D3 directives (lines 133-135) — authority-sanctioned supplemental forms, exact
  `required_signer/2` shape (`tx_info, in` + `semidet`); noted as
  authority-sanctioned-not-fixture-attested in LIMITATIONS per CLG-12's requirement. ✓
- Clause head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))`
  — fixture schema shape; the polymorphic `_Datum` at the option position is the
  accepted CU-084 (`_Datum`) / CU-019 (`_OwnDatum`) form; named-underscore ignores per
  CLG-05, none reused. No invented accessors. ✓
- One body goal, final period, percent comments only (CLG-01). No cut, `;`, `->`,
  `not`, aggregates, Mercury syntax, foreign markers, or cross-language leakage —
  verified by reading the full artifact.
- The novel-looking piece — a declared relation with **no clauses** called from the
  entry body — is sanctioned: CLG-17 permits "reject-all as the entry relation … no
  satisfying clause", and accepted pilot CU-019 already exports an entry whose body's
  final goal (`factory_owner(Owner)`) is a declared clauseless relation. Ordinary
  clause failure is the rejection path (LD-D1). The deviation is disclosed in
  LIMITATIONS ("Deviation (disclosed)").
- The ask's W3-specific minting-shell hazard (FC04 `Context.Tx.MintsExactlyOne` /
  `AuthoritySpent` + v3-pragma composition) is a PasCard-surface concern; this cardalog
  artifact contains no such forms — checked, not applicable.

## Class 3 — Idiomaticity (quality): PASS

Reads like the canonical family shape (CU-084/CU-019): provenance block first (CLG-01),
locked directive order (CLG-02), schema-checked head exposing the complete outer V3
path (CLG-03/CLG-04), policy-descriptive snake_case names `encoins_ledger_spend`,
`ledger_mint_redeemer_present`, `cu051_encoins_core_aiken` (CLG-14), technical header
modeled on FC05 dispatch.clog's opening comment. No non-idiomatic-but-legal construct
to flag; no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Audited claims vs reality (bias control: nothing from SOURCE.md/LIMITATIONS.md
credited as proof):
- Both sha256s re-verified by me — match (checks 1-2).
- VERIFICATION.md's cardalog diagnostic/exit/state — reproduced byte-identically by me
  (check 3). Not fabricated.
- Inexpressibility claims — independently confirmed against the canonical relation
  inventory (check 5): no mint-field/redeemers-list/reference-input relation exists in
  any canonical `.clog`; `tx_output/2` reaches only payment-key→lovelace (FC05 port
  declaration read); no multiplication form exists anywhere; the only hash relation is
  the pre-lock FC06 preimage shape. The header's claim that "the ledger address is the
  script's own script-credential address" is consistent with the source (the
  translated validator *is* the Ledger script; `ledgerAddr` rides the redeemer's
  TxParams, encoins.ak:25, and names where its own UTxOs live).
- No overstated fidelity: the artifact claims nothing beyond "spending-purpose boundary
  expressed"; the net-relation sentence claims only reject-all. Verified true.
- LIMITATIONS exists and discloses the one judgment call (reject-all spelling) plus the
  CLG-12 supplemental-form note — A10 satisfied.

## Class 5 — License/provenance (blocking): PASS

Header carries all A1 fields, all cross-checked against SOURCE.md and the ask:
unit-id CU-051-encoins-core-aiken ✓, corpus-row CC-0051 ✓, repo
encryptedcoins/encoins-core-aiken ✓, commit 76f05275cf4bf9aae78916ce74a4f9826acabe0a ✓,
path validators/encoins.ak ✓, source-sha256 a342c040…7feb ✓ (re-verified), license MIT ✓
(matches row; no GPL/AGPL hygiene issue, A8), base-commit 2c2700dcc4b9… ✓, date
2026-09-27 ✓, lane w3-cu-0051-cardalog ✓ (exact W3 convention, check 7), purpose
minting+spending ✓ (CU-084 precedent; SOURCE.md agrees). Reviewer field reads
`queued (a senior review is pending; you never self-accept)` — round-1 artifact, so no
reviewer id may appear and none does; the decorated queued token is the campaign-wide
convention (CU-048 × cardalog was ACCEPTed this round carrying it), and it plainly does
not self-accept. Not a finding.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records command (`cardalog check` via the install binary), exit 1,
mechanical state `parse-rejected-route-prelock`, and the first diagnostic line — all
reproduced by me exactly (check 3). A6 determination below.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is sanctioned
by the locked fixture (module/2, use_module, plutus(v3), export_validator/1, schema
head), the Phase 8 authority (LD-D3 directives), the style guide (CLG-01..CLG-05,
CLG-12, CLG-14, CLG-17), or accepted campaign precedent (CU-084 `_Datum` datum-
agnostic option ignore; CU-019 clauseless declared relation called from the entry
body). (b) The parse failure is reproduced and logged (VERIFICATION.md + check 3
above), and it fails at the same locked form (`module/2`'s export-list `[`) that the
byte-locked fixture itself fails on under today's pre-lock route. Record as
**accepted-pending-route**.

## Non-blocking observations (no action required)

1. LIMITATIONS' uncertainty note says "no accepted cardalog artifact exports an entry
   whose body always fails via a declared clauseless helper" — as a precedent claim
   this is over-cautious to the point of inaccuracy: accepted pilot CU-019 does exactly
   that (`factory_create_product/1`'s body ends in the clauseless `factory_owner/1`).
   The understatement flatters no one and the disclosed reasoning is otherwise correct;
   noted for the record only.
2. Header cond3 prose "inputs there retaining at least minAdaTxOutInLedger = 4000000
   beyond the minimum" compresses the source filter
   (`isNonnegativeValue(add(x.value, …, -4000000))`, encoins.ak:108-110 — i.e. input
   value ≥ 4,000,000 lovelace) slightly awkwardly. The leg is a recorded gap with
   accurate line cites; no policy decision rests on the phrasing.

## What I did NOT check

- The "120/120 provenance_ok" aggregate in SOURCE.md (controller metadata about all
  five lanes; not per-lane verifiable here — this unit's own two hashes were verified).
- The four sibling artifacts of this unit (.cabol/.pascard/.abas/.karda) — outside
  this review's scope.
- The work-order text quoting the reviewer token verbatim (work order not provided);
  immaterial — the token's form is campaign-precedented and violates nothing.
- Any post-parse semantics (clause evaluation, checker treatment of a declared
  clauseless relation on the future locked route): no route exists at the base commit
  that accepts locked forms — the locked fixture itself is rejected — so this is
  untestable by design; A6's accepted-pending-route posture exists for exactly this case.
- The DEF-E packet and migration ledgers (out of scope; read-only law respected).
