# REVIEW — CU-106-opshin-example-micropayments x cardalog (W2 round 1)

- **Verdict: ACCEPT** (accepted-pending-route; a6_confirmed = true)
- Unit: CU-106-opshin-example-micropayments / language: cardalog / wave W2, review round 1 (plan T-21)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-106-opshin-example-micropayments/CU-106-opshin-example-micropayments.clog`
  (sha256 `e2a5835bfec4e9bc1bd020c9ced890f724f6e2505b7477c522d0f63c82224f3d` — recomputed this session with
  `shasum -a 256`, matches the ask)
- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review executed 2026-09-26
  (the ask's reviewer-identity line states date 2026-09-22; the actual run date is recorded here honestly).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present this session:
  `git cat-file -t` → `commit`; `git log -1` → "review(stage0): accept finite R4 exit correction", 2026-09-18).
- Bias control: the translator's self-report was never consulted; SOURCE.md/LIMITATIONS.md/VERIFICATION.md
  were treated as claims under audit, not proof.

## Class 1 — Fidelity (blocking): PASS

Source read in full: `…/OpShin/opshin/870817746fec/examples/smart_contracts/micropayments.py`
(177 lines; sha256 `907fc4eaa2c6dddf2410822436b8d069106fa9253521dd06b191fe59a39983e3` recomputed this
session, matches the expected value). Every policy-bearing element traced:

- **Datum schema** (source:14-21, PaymentChannel Constr 0, fields balance_alice/pubkeyhash_alice/
  balance_bob/pubkeyhash_bob/nonce, astuple order source:77-83): rendered as
  `payment_channel(_BalanceAlice, AliceKey, _BalanceBob, _BobKey, _Nonce)` / `(_, _AliceKey, _, BobKey, _)`
  in the two clause heads (artifact:137-139, 149-151) via `use_module(payment_channel_datum_v1)`
  (artifact:103) — declaration order and arity preserved; header:19-21 cites the exact source lines.
- **Redeemer** (source:49-61, Micropayments Constr 0 over List[Micropayment], TearDown Constr 1;
  payload constructors MicropaymentAlice/Bob Constr 0/1 over amount/nonce/sig, source:24-43):
  `micropayments_tag(0).` / `teardown_tag(1).` (artifact:124-125) in source CONSTR_ID order;
  header:22-25 records the full payload structure; the List payload has no locked-surface spelling —
  recorded gap (LIMITATIONS cardalog §line 37), dispatch tag-only per CLG-09.
- **Purpose assert** (source:73 `assert isinstance(purpose, Spending)`): both clause heads require
  `spending_script(_TxOutRef, just(...))` (artifact:136-139, 148-151); non-Spending purpose or `Nothing`
  datum is ordinary clause failure (LD-D1, CLG-03). Equivalent; purpose never swapped (source is
  single-purpose Spending).
- **own_spent_utxo / resolve_datum_unsafe / check_integrity** (source:74-76, 71): mapped to the
  schema-checked `_TxOutRef` named ignore (CLG-04/05), the `just(...)` head match, and the imported
  schema's tag/arity/field check respectively (header:29-39). The redeemer half of check_integrity
  (source:71) has no head spelling — honestly recorded (header:35-39, LIMITATIONS line 49).
- **TearDown leg** (source:85-107): either-party signer disjunction (source:87-90 `pubkeyhash_alice in
  signatories or pubkeyhash_bob in signatories`) rendered faithfully as two alternative clauses over the
  imported `tx_signer/2` relation (artifact:132-142 Alice arm, 144-154 Bob arm) — the CU-017
  one_of_keys_signed rendering. Prolog clause alternation *is* the disjunction; no strengthening to
  both-signers (contrast the sibling pascard's disclosed fail-closed both-signatures choice — LIMITATIONS
  pascard §line 84; per-surface divergence disclosed in LIMITATIONS cardalog lane-uncertainties line 55).
  The payout floors (source:91-106, outputs scanned per payment-credential hash, lovelace summed,
  `amount_alice >= balance_alice_datum`, `amount_bob >= balance_bob_datum`) have no locked-surface
  output/value relation or aggregate — recorded capability gap (header:50-55, LIMITATIONS line 48,
  CU-094/CU-105 precedent verified below), not a silent drop. The stake-credential remark (source:95) is
  commentary, correctly not translated (header:55).
- **Micropayments leg** (source:108-173): tag fact kept, no clause selects it — fail-closed per CLG-17
  rung (b) / CU-017 RecipientDeposit posture (artifact:111-113 comment, 124 fact; header:57-63 justifies:
  the leg authorizes the balance rewrite, so accepting the tag alone would authorize unverified
  channel-state transitions). Each inexpressible condition enumerated with source lines: fold with
  carried state (110-121), nonce monotonicity (115-117, 121), amount>0 (118-120), ed25519 over
  str(amount)+str(nonce) (123-127, 131-135), balance arithmetic (128-129, 136-137), own-address
  continuation lookup (141-151), per-token value non-decrease (152-157), inline-datum requirement
  (158-163), exact continuation-datum equality incl. check_integrity (165-173) — header:63-75 and
  LIMITATIONS lines 39-47. Verified against my own read of the source: line citations are accurate.
- **Final else** (source:174-176 "Wrong redeemer"): only tag facts 0 and 1 exist, so any other redeemer
  selects no clause — rejection preserved (header:90-92).
- **Implicit setup** (source:64 comment): no on-chain leg; correctly nothing to translate (header:16-18).
- **Datum field typing** (source conflation: pkh fields compared to payment credential hashes at
  source:96-100 yet passed as ed25519 verification keys at source:124,132): disclosed in header:76-81 —
  fields typed by their expressible use (signatory comparison) as payment key hashes per the CU-112
  precedent; the signature use is gapped regardless. Honest, precedent-backed treatment of a genuine
  source ambiguity.
- **Net acceptance relation** (CLG-17): stated per leg with direction — TearDown weaker (either-party
  teardown accepted without payout floors, source:101-106), Micropayments stronger (every batch rejects),
  final else equal — overall "neither weaker nor stronger" is correct set arithmetic (one leg each
  direction ⇒ incomparable), and matches the LIMITATIONS cardalog line 53 sentence.

No silent simplification found. No policy-bearing literal, branch, operator, or state transition of the
source is missing or altered without a limitations entry.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is sanctioned; non-comment code lines enumerated by
`grep -v '^\s*%' … | grep -v '^\s*$'` (16 directive lines + 7 code lines, this session):

- Directive skeleton (artifact:101-107) = fixture skeleton (`test/family/locked_fc01/family_vesting_claim.clog:1-7`)
  verbatim in shape and order: `module/2` with export list, `use_module(cardano_plutus_v3)`,
  `use_module(<datum>_v1)`, `plutus(v3)`, `export_validator/1`, `traversal_bound(tx_signer/2,
  signatories_of(1))` (CLG-02). Module name `cu106_opshin_example_micropayments` is the unit's lowercase
  snake identifier (CLG-02/CLG-14; same convention as accepted CU-094 `cu094_mesh_marketplace`).
- LD-D3 directive declarations (artifact:114-122): `predicate/1`, `argument/4`, `determinism/2` — the
  authority-sanctioned supplemental forms (Phase 8 LD-D3, CLG-12); tag facts declared `in`/`semidet`
  (signer-style tests per LD-D3), selector `selected_teardown/1` declared `integer, out`, `semidet`
  (FC05 `selected_claim(integer::out) is semidet` rendered in the sanctioned spelling). Use is noted in
  LIMITATIONS line 52 as CLG-12 requires.
- Tag facts + selector (artifact:124-127) = the FC05/FC06 dispatch idiom (CLG-08:
  `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`).
  `tx_redeemer_constr/1` is pre-lock attested only → pending-route, recorded (header:42-44,
  LIMITATIONS line 50, CLG-15).
- Nested schema heads (artifact:132-154) = fixture:10-17 form: `script_context/3`,
  `spending_script/2`, `just/1`, datum constructor; named ignores `_Redeemer`, `_TxOutRef`,
  `_BalanceAlice`, `_BobKey`, `_Nonce` etc. each appear once per clause (CLG-05; no rebound `_Foo`).
- Bodies: conjunctions of `selected_teardown/1` and imported `tx_signer/2` only (CLG-06). No `->`, `;`,
  `!`, `findall`, negation, aggregates, recursion, or Mercury `pred` declarations; no `pkh/1` fabricated
  literals; no host-language imports; no embedded UPLC. Foreign-marker scan this session:
  `grep -n '/\*\|#\|->\|!-\|`' <artifact>` → exit 1 (no hits).
- Datum schema module `payment_channel_datum_v1` is named as a locked-surface import but is not a
  resolvable product at the base commit (verified: `grep -rn "payment_channel_datum_v1\|vesting_datum_v1"
  src test -l` finds only the locked fixture's import line; cardalog.md:343 records this stratum) →
  A6 accepted-pending-route applies; recorded in header:96-99 and LIMITATIONS line 51.

## Class 3 — Idiomaticity (quality): PASS

Reads like the canonical/accepted family shape: provenance block first (CLG-01), fixture directive order
(CLG-02), tag-dispatch idiom in source CONSTR_ID order (CLG-08/09), one clause per OR arm (CU-017
precedent), policy-descriptive lowercase snake naming with uppercase variables (CLG-14), fail-closed
posture with per-leg net-relation statement (CLG-17, CU-017 RecipientDeposit model). Header policy
commentary with per-line source citations matches the accepted W2 cardalog exemplars
(`CU-094-mesh-marketplace.clog`, `CU-105-opshin-example-marketplace.clog` header blocks, both read this
session). The Micropayments tag fact is kept without a selector, mirroring CU-017's `deposit_tag/1`
(declared, never selected) — verified in `CU-017-…-escrow-aiken.clog:37-55`. No non-idiomatic-but-legal
constructs found; no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Audited every testable claim:

- SOURCE.md cardalog section (artifact path, purpose spending, row CC-0106, repo, pin, path, source
  sha256, license MIT): all match the ask and my own recomputation (`shasum -a 256` on the corpus file
  this session → `907fc4ea…83e3`).
- LIMITATIONS cardalog lines 37-53: each gapped condition checked against the source lines it cites —
  all accurate (fold 110-121, nonce 115-117/121, amount 118-120, ed25519 123-127/131-135, balances
  128-129/136-137, continuation 141-151, value non-decrease 152-157, inline datum 158-163, equality
  165-173, payout floors 91-106, check_integrity redeemer half 71). Posture claims match the artifact
  (tag fact without clause; two alternative TearDown clauses). The CU-094/CU-105 precedent claim for
  gapped output/value relations is borne out by those artifacts' own recorded gaps (read this session).
  LD-D3 supplemental-form note (line 52) matches CLG-12's requirement. Net-relation sentence (line 53)
  present and correct.
- Lane uncertainties (LIMITATIONS lines 55): reviewer token `queued` is correct per CLG-19.1 (this
  artifact has not been through an earlier review round; the ask confirms `queued` is correct here).
  Date `2026-09-24` pinned by the authoring ask matches the accepted sibling cardalog artifacts
  (CU-094/CU-105 headers both carry 2026-09-24); VERIFICATION.md separately records the 2026-09-26
  gate date. The "route NOT run by the lane; controller verifies" division matches VERIFICATION.md's
  controller-run mechanical gate, which I reproduced independently (class 6).
- VERIFICATION.md cardalog section: command, exit 1, mechanical state `parse-rejected-route-prelock`,
  and the diagnostic string all reproduced byte-identically this session (class 6). No fake data.
- No overstated fidelity: the artifact claims no acceptance for the Micropayments leg and claims only
  the signer half of TearDown — both exactly what the clauses express.

## Class 5 — License/provenance (blocking): PASS

Header block (artifact:1-12) carries every A1 field: unit-id, corpus-row CC-0106, source-repo
OpShin/opshin, source-commit `870817746fecf13ac7d0bdea99ff3f35702c38ae`, source-path
`examples/smart_contracts/micropayments.py`, source-sha256 (verified), license MIT (matches the corpus
row as stated in the ask; no GPL/AGPL hygiene issue — A8), purpose spending, base-commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present in the repo this session), date
2026-09-24 (campaign-pinned authoring date, matches siblings), lane `w2-cu-0106-cardalog` (CLG-19.2
unit-based convention, matching CU-094/CU-105), reviewer `queued` (correct for a first review round per
CLG-19.1 and the ask).

## Class 6 — Parse evidence (blocking): PASS (reproduced)

VERIFICATION.md records the mechanical gate: `dune exec cardalog -- check <artifact>` (executed via
`_build/install/default/bin/cardalog`), exit 1, mechanical state `parse-rejected-route-prelock`,
diagnostic `cardalog check: CLOG-LC2-E-PARSE: …/CU-106-opshin-example-micropayments.clog:101:47-101:47:
invalid character '['`.

My own reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-106-opshin-example-micropayments/CU-106-opshin-example-micropayments.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-106-opshin-example-micropayments/CU-106-opshin-example-micropayments.clog:101:47-101:47: invalid character '['
EXIT: 1
```

Byte-identical to VERIFICATION.md line 28. Line 101 column 47 is exactly the `[` of the module export
list in `:- module(cu106_opshin_example_micropayments, [micropayments/1]).` — the same locked-surface
form that makes the route reject the locked fixture itself, reproduced this session:

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT: 1
```

(matches the HARNESS.md baseline recorded in cardalog.md:24-27). The rejection stems from the sanctioned
`module/2` export-list spelling, not from any unsanctioned construct (class-2 audit above found none).

**A6 determination: confirmed (a6_confirmed = true).** (a) Every locked-surface form the artifact uses is
authority-sanctioned (fixture skeleton, LD-D3 supplemental directives with LIMITATIONS note, FC05/FC06
tag idiom with pending-route recorded, named schema-module imports with pending-route recorded). (b) The
parse failure is reproduced and logged — VERIFICATION.md and this dossier. The artifact may be recorded
**accepted-pending-route**.

## Checks run (this session)

1. `shasum -a 256 <artifact.clog>` → `e2a5835b…f3d` (matches ask).
2. `shasum -a 256 <corpus micropayments.py>` → `907fc4ea…83e3` (matches ask/expected).
3. `_build/install/default/bin/cardalog check <artifact.clog>` → exit 1, diagnostic byte-identical to
   VERIFICATION.md (`101:47-101:47: invalid character '['`).
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
   `1:33-1:33: invalid character '['` (pre-lock baseline reproduced).
5. `git cat-file -t 2c2700dcc…` → `commit`; `git log -1` → 2026-09-18 (base commit present).
6. `grep -n '/\*\|#\|->\|!-\|`' <artifact.clog>` → exit 1 (no foreign comment/syntax markers).
7. `grep -rn 'payment_channel_datum_v1\|vesting_datum_v1' src test -l` → only the locked fixture's import
   line (datum schema modules not resolvable products — pending-route stratum confirmed).
8. `grep -v '^\s*%' … | grep -v '^\s*$'` <artifact.clog> → full non-comment code inventory (16 directives,
   2 tag facts, 1 selector, 2 clauses) for the legality audit.
9. Read in full: the artifact, the corpus source (177 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md,
   REVIEW-RUBRIC.md, sections/cardalog.md (CLG-01..CLG-19), the locked fixture
   (`test/family/locked_fc01/family_vesting_claim.clog`), FC05/FC06 dispatch exemplars, the CU-017/CU-094/
   CU-105 cardalog precedent artifacts, the CU-094 w2-r1 accepted dossier, and the Phase 8 authority
   sections (LD-D1..LD-D4, fc01-cardalog, coverage) extracted from PHASE8-DESIGN-ACTIONS.html.

## Not checked

- The other four languages' artifacts in this unit (out of scope: one artifact per review).
- The datum module `payment_channel_datum_v1`'s eventual product definition (does not exist at the base
  commit by design; conformance of the head pattern to it is by the campaign's `<datum>_v1` convention,
  verified only to precedent depth — CU-112/CU-017/CU-094/CU-105).
- Compilation/lowering beyond the parse route (the pre-lock route cannot consume the locked surface;
  no other gate is named by the ask).
- The lane's internal authoring process (bias control; only its deposited claims were audited).
