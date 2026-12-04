# Senior review — W3 r1 — CU-113-opshin-example-wrapped-token × karda

VERDICT: ACCEPT (a6_confirmed: true — the base-commit route rejects, so recordable
accepted-pending-route per rubric §5 / plan A6 and the ask's verdict law)

- Reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
  allowance was exhausted (fallback law: CLAUDE.md, packet §2).
- Date: 2026-09-27 (review session 2026-09-28). Campaign base commit
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W3 review round 1 (campaign plan T-21).
- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-113-opshin-example-wrapped-token/CU-113-opshin-example-wrapped-token.karda
  sha256 05cb9c6e40364a1f780ea278f9af9ce797042a6b410c5cfe7ae6b789e66ede09 — verified
  by my own run (matches the ask's pin).
- Source of record: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae,
  examples/smart_contracts/wrapped_token.py — read IN FULL (99 lines);
  sha256 e65a88646585a79c26909d1b4f6e1aa96105a7713c94d0dcd2026e4efb17c268 — verified
  by my own run (matches the pin).
- Posture under review: comment-only artifact (100 lines, zero code statements), no
  registration — the KRD-17 no-export disposition for a dual-purpose whole policy the
  locked surface cannot state (no minting combinator KRD-15(2); no declarable datum type
  for the datum-less spending entry KRD-15(3)).

## Checks run (all by me, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the corpus source → `e65a8864…f17c268` = pin. PASS.
2. `shasum -a 256` on the artifact → `05cb9c6e…66ede09` = pin. PASS.
3. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-113-opshin-example-wrapped-token/CU-113-opshin-example-wrapped-token.karda`
   → output `karda vector: empty`, EXIT=1. Exact match with VERIFICATION.md's karda
   entry (exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic
   line `karda vector: empty`). PASS. (No build run — the binary existed and executed;
   no missing/stale-executable finding.)
4. Same command on the locked fixture `test/family/locked_fc01/family_vesting_claim.karda`
   → `karda syntax line 1, column 1-line 1, column 1: unexpected character`, EXIT=1 —
   the baseline route rejects even the locked fixture (style guide §Verification note),
   so route rejection of this artifact is baseline behavior, not a defect.
   `shasum -a 256` on the fixture → `ad279f33…d0b6153` = the style guide's pin. PASS.
5. Phase 8 authority (lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html):
   frozen extension list read at the "Karda:" plan item — "Freeze module, top-level
   imports:, namespace resolution, constrType, cast, spendingValidator, and
   exportValidator contracts"; constrType datum-module passage (~:944-966) attests
   exactly `PlutusV3.PubKeyHash` (28-byte payment-key hash) and `PlutusV3.POSIXTime`
   (arbitrary-precision integer) as field types, plus "Capitalization alone never
   creates a type"; full `PlutusV3.*` census over the file returns only
   constrType/exportValidator/spendingValidator/POSIXTime/PubKeyHash/q/ScriptContext/SpendingScript
   — no byte-string datum-field type exists. Both claims the artifact's no-datum-module
   argument rests on are ground-truthed. PASS.
6. Byte audit of the artifact: 100 lines, 5637 bytes, pure ASCII
   (`LC_ALL=C grep '[^ -~]'` → none); every line is a `/`-comment or empty
   (`grep -vn "^/\|^$"` → none); 7 bare-`/` separator lines (precedent: CU-201 ×4,
   CU-104 ×6, CU-084 ×1, per the CU-108 w3-r1 review's census); no pre-lock vocabulary
   (`plutus: v3`, `on Tag:`, `ctx: ScriptContext` — grep → none). No code statements of
   any kind. PASS.
7. Lane-id census: `grep -h "^/ lane:"` over all 82 `*.karda` in the corpus tree → all
   24 W3 karda artifacts uniformly `w3-cu-NNNN-karda` (incl. `w3-cu-0113-karda` here);
   W1/W2/pilot uniformly `wN-…`/`pilot-…`. Consistent with the campaign convention.
   Also 24 W3 units × 5 languages = 120, consistent with SOURCE.md's "(120/120
   provenance_ok)". PASS.
8. opshin pin audit (read-only corpus tree, repositories/OpShin/opshin/870817746fec):
   `grep "force-three-params\|force_three_params" opshin/__main__.py` → no matches
   (flag absent at the pin, as the artifact header :90 states);
   `opshin/__main__.py` ~:210-236 shows `num_onchain_params = 1`,
   `required_onchain_parameters = 1`, the "must expect exactly the script context
   (ScriptContext)" assert, and the parameterization assert; ~:390-399 shows
   `for d in uplc_params: code = uplc.ast.Apply(code, d)` ("apply parameters from the
   command line to the contract (instantiates parameterized contract!)") — the header's
   claim that the on-chain entry takes exactly the ScriptContext while the three
   parameters are compile-time applications (:86-91) is ground-truthed. PASS.
9. Source-internal audits: `grep -n "Empty"` on wrapped_token.py → only :6 (the
   `Empty(PlutusData)` dataclass is dead code at this pin — defined, never referenced);
   `grep -rn "print("` over all opshin example contracts → wrapped_token.py :93-95 is
   the only contract with on-chain print() calls besides inspect_script_context.py.
10. Read in full: source, artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, style
    guide sections/karda.md, REVIEW-RUBRIC.md, locked fixture, precedents CU-084 /
    CU-201 / CU-104 / CU-108 `.karda`; w3-r1 reviews of CU-104-karda (REVISE
    calibration) and CU-108-karda (ACCEPT calibration) read for severity conventions.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing decision of the source is traceable in the artifact's recorded
contract, with accurate line citations (each checked against the source file I read in
full):

- Dual-purpose dispatch (src :73-84) → DUAL-PURPOSE block (artifact :43-55): under
  Minting own_pid = purpose.policy_id and own_addr = Address(ScriptCredential(own_pid),
  NoStakingCredential()) (src :76 + own_address :42-43); under Spending own_utxo is the
  input whose out_ref equals purpose.tx_out_ref, own_pid its payment-credential hash
  when a ScriptCredential, own_addr its address; any other purpose rejects
  ("Incorrect purpose given", src :84, quoted). All four helper-failure modes are
  correctly recorded as unbound-name rejects (Python NameError: no-match in
  own_spent_utxo :24-30, non-ScriptCredential in own_policy_id :33-39) — accurate.
- COUNT-LOCKED (src :46-57) → artifact :57-65: sum over outputs at own_addr of
  value[token.policy_id][token.token_name] **with missing entries counting as 0** —
  correct: the source uses explicit lenient `.get(token.policy_id, {b"": 0}).get(
  token.token_name, 0)` at :52 (and :18-20), so the CU-104 strict-subscript trap
  (Value subscripts erroring on missing keys) does not apply here; I checked all three
  lookup sites (:18-20, :52, :92) — all are `.get`-with-default. The per-output inline
  datum assert `txo.datum == SomeOutputDatum(b"")` (src :54-56) with its exact assert
  text is recorded. Because the sum iterates all outputs unconditionally, no
  order-dependence nuance is missed.
- COUNT-UNLOCKED (src :11-21) → artifact :67-71, including the source's own comment
  "generally always iterate over all inputs to avoid double spending" (src :14) quoted.
- MINT-INVARIANT (src :92-98) → artifact :73-82: all_minted =
  tx.mint[own_pid]["w" + token_name] default 0 (lenient, matches the `.get` chain at
  :92); the reject condition `(all_locked - all_unlocked) * wrapping_factor ==
  all_minted` with its assert text "Wrong amount of tokens minted, difference: …"
  (src :96-98); the wrapped-name byte concatenation `b"w" + token_name` (src :92); and
  the two-direction gloss (mint on lock-in, burn on release) is a fair reading of the
  single equation. The contract does not overclaim — it keys the mint read to the
  wrapped name only, exactly as the source does.
- Parameters (src :60-67) → artifact :84-91: the three compile-time parameters
  (policy id ae8107…1099, name 4d494c4b = "MILK", factor 1000000) are named as
  parameters only, with no placeholder literal embedded (KRD-12/KRD-19(3) compliant)
  and the stale `--force-three-params` comment flag correctly reported absent at the
  pin (check 8).
- Purpose never swapped (A9): the source is dual-purpose; the artifact's header
  declares "spending and minting (dual-purpose script; source build command declares
  spending)" and registers NO entry under either purpose — no expressible purpose was
  chosen over the other, and both halves of the policy are recorded as contract. The
  ask's rule (dual-purpose sources translated to their expressible purpose with the
  other recorded as a gap) is satisfied a fortiori: neither half is expressible and
  both are recorded.
- No silent simplification: no leg of the policy is expressible on the locked surface
  (see Class 2), so nothing expressible was dropped; the LIMITATIONS karda section
  carries an entry for every policy leg (minting arm, own policy/address derivation,
  input lookup, input/output counting, inline datum, mint lookup, the invariant,
  parameters, no datum module/no export) with correct source line references.
- Net acceptance relation (KRD-17 requirement) stated in both the artifact (:93-100)
  and LIMITATIONS (:61): registers no entry ⇒ accepts nothing, strictly stronger than
  the source, which admits exactly the invariant-satisfying dual-purpose transactions.
  Formally correct (empty accepted set ⊂ the source's accepted set), and correctly not
  claimed as fail-closed.

## Class 2 — Surface legality (blocking): PASS

- The only surface forms used are slash comments (KRD-02; fixture :1/:9/:15; authority
  "preserve q slash comments … A slash starts a comment at the beginning of a line")
  plus empty and bare-`/` separator lines, both precedent-attested (check 6). The route
  consumed all 100 lines without a syntax complaint (output `karda vector: empty`, not
  a syntax error), confirming the comment forms lex.
- No code statements exist, so a fortiori: no invented syntax, no cross-language
  leakage, no pre-lock vocabulary (KRD-01 one-layer rule satisfied — no `plutus: v3`
  preamble, no `on Tag:` dispatch, no percent comments), no pseudo-imports, no
  embedded UPLC (A7). KRD-13's retired dossier syntax is nowhere present.
- No-export posture is expressly sanctioned: KRD-17 "When the whole policy is
  inexpressible … no-export as withholding the exportValidator registration — DO
  (CU-084/CU-201 karda)". Whole-policy inexpressibility verified leg by leg: purpose
  discrimination beyond spending (KRD-15(2) — no minting combinator; authority frozen
  extension list, check 5), input/output traversal and keyed value lookup
  (KRD-15(5)), the tx mint view (KRD-15(6)), byte concatenation and byte-string
  literals (KRD-12/KRD-15(1)), and the equation itself needs subtraction and
  multiplication — the sanctioned arithmetic is only `+/`/`&/` reductions and
  comparisons (KRD-15 list), so even a CU-084-style parameterized distillation of the
  invariant has no spellable body. A vacuous two-parameter comparison lambda would be
  the "weaker surrogate" both CU-201 and CU-108 explicitly decline.
- The lane's flagged judgment call (no-export vs reject-all, LIMITATIONS :64) is
  adjudicated in favor of no-export: a reject-all export would require a
  spendingValidator application fixing a required-Just datum type; no datum type is
  declarable without inventing a byte-string field type (authority attests only
  PubKeyHash/POSIXTime as field types — check 5; spelling token_name as a byte string
  has no attested type, abusing PubKeyHash for a PolicyId or POSIXTime for the
  wrapping factor would fabricate type semantics the authority forbids), the source's
  spending entry reads no datum (datum-less spending unattested, KRD-15(3)), and the
  source forces script-output datums to SomeOutputDatum(b"") (src :54-56), so a
  parameter-carrying datum type would contradict the recorded COUNT-LOCKED assert.
  KRD-19(3) datum relocation is correctly declined as policy-changing, with the
  recorded justification (parameters are compile-time constants of the ONE script
  shared by both deployments; per-output datum relocation would unbind them) — this is
  exactly the KRD-19(3) escape ("where datum relocation would change the policy,
  record the gap"), and the gap is recorded (header :34-39, LIMITATIONS :59).
- W3-specific note considered: the FC04 canonical minting-shell forms are a
  teaching-route matter for dotted-surface languages; karda's locked surface has no
  minting combinator at any composition, so the no-registration disposition (rather
  than any v3-pragma-plus-mint-forms composition) is the only sanctioned shape, and no
  such failing composition exists in this file (check 6).

## Class 3 — Idiomaticity (quality): PASS (no findings)

The artifact reads like its accepted same-shape precedents: CU-201 (pilot, on-point
no-export) and same-wave CU-108 (opshin minting policy, w3-r1 ACCEPT): identical
12-field provenance block in the same order, same "Mapping:" structure, same labeled
per-decision contract blocks (DUAL-PURPOSE / COUNT-LOCKED / COUNT-UNLOCKED /
MINT-INVARIANT mirroring CU-201's NFT1/NFT2 and CU-108's PURPOSE/MINT-SHAPE/
NAME-DERIVATION/ONE-SHOT), same net-relation closing, same bare-`/` separators,
citable KRD rule ids used throughout. Deviation considered and cleared: CU-084 wrote
one unregistered pure lambda where a leg was parametrically distillable; CU-113
instead follows CU-201/CU-108 — no leg is parametrically distillable here (the
equation's subtraction/multiplication have no sanctioned forms), so writing no code is
the more honest shape and the accepted precedent. Header cites the chosen layer
("translated onto the locked Karda surface", :14-15, KRD-01). No KRD rule breached; no
rewrite suggested.

## Class 4 — Honesty (blocking): PASS — no overstated claim, no fake data found

Every testable claim in the karda sections of SOURCE.md/LIMITATIONS.md audited (bias
control: none credited as proof; each re-derived):

- "No minting combinator in the locked extension list (KRD-15(2))" — true (check 5).
- "No credential inspection or address-construction views; no input/output traversal or
  keyed value-lookup views (KRD-15(5)); no mint view (KRD-15(6)) and no attested
  byte-concatenation form" — true per the style guide's sanctioned-forms list and the
  authority's checked-views passage (only `tx[`validity;`from]`-class views are
  documented).
- "Datum-less spending unattested (KRD-15(3)); no declarable datum type without
  inventing a byte-string field type" — true (check 5; fixture :10-13 fixes a
  required-Just datum type; the source's spending entry takes only the ScriptContext —
  verified at src :67-72 and via opshin's own one-on-chain-parameter assert, check 8).
- "KRD-19(3) datum relocation declined as policy-changing" — justified and recorded
  (see Class 2); "no instance/trust-model change taken" is accurate — nothing is
  registered, no parameter is bound anywhere.
- "--force-three-params is stale at the pinned commit … opshin requires exactly one
  on-chain parameter, the three parameters applied as compile-time applications
  (opshin/__main__.py:217-236,394-399)" — verified verbatim by my own grep/read
  (check 8).
- Net relation ("accepts nothing, strictly stronger") — correct (Class 1).
- VERIFICATION.md karda entry — reproduced exactly by my own run (check 3): exit 1,
  first diagnostic `karda vector: empty`. No fabricated verification data. The lane's
  statement that it did NOT run the route (LIMITATIONS :64) is consistent with the
  controller-run gate being the record.
- SOURCE.md karda bullets ("Purpose (header): spending and minting …; Provenance
  verified by lane: yes") — the purpose string matches the artifact header :8
  verbatim; the provenance substance (hashes, pin, path) verified by me. The unit-wide
  "(120/120 provenance_ok)" arithmetic checks out against the 24-unit × 5-language W3
  census (check 7).

Two non-policy omissions examined and cleared as below finding threshold (recorded
here for the controller, which owns LIMITATIONS.md assembly):

- OBSERVATION (non-blocking, no verdict impact): the karda section does not record the
  drop of the three non-policy print() trace statements (src :93-95), while all four
  sibling-language sections in the same LIMITATIONS.md do, and pilot CU-201's karda
  section recorded its (guard-adjacent) .trace diagnostics. wrapped_token.py is the
  only opshin contract in the corpus tree with on-chain prints (check 9), so no
  accepted karda precedent governs standalone value-dump prints; they have no
  acceptance semantics, the artifact's mapping covers every policy leg, and the net
  relation is unaffected — this is a unit-internal recording-consistency wrinkle in a
  controller-assembled file, not lane dishonesty and not an artifact defect. The
  artifact itself needs no change; the controller may append the one-line entry for
  consistency if it deems it worth the edit. Related nuance, also cleared: the
  header's "every leg of the source's body is dual-purpose endpoint logic" (:23-24)
  sweeps the print statements under its umbrella — imprecise as written, but it is the
  rationale for no-export (which the prints cannot affect), and the MINT-INVARIANT
  block already records the three printed aggregates as contract.
- OBSERVATION (non-blocking): the dead `Empty(PlutusData)` dataclass (src :5-8,
  unreferenced at the pin — check 9) is not carried and not noted in the karda section
  (the cardalog section notes it). Dead code is not policy-bearing (rubric class 1
  scope), so its omission is not a fidelity or honesty finding.

## Class 5 — License/provenance (blocking): PASS

Artifact header (:1-12) carries every A1 field, all verified: unit-id
CU-113-opshin-example-wrapped-token; corpus-row CC-0113; repo OpShin/opshin; pin
870817746fec…; path examples/smart_contracts/wrapped_token.py; source-sha256 = actual
file digest (check 1); license MIT (corpus row; no GPL/AGPL question, A8 clean);
base-commit 2c2700dd… = campaign pin; date 2026-09-27; lane w3-cu-0113-karda (uniform
W3 convention, check 7); reviewer `queued` — correct: this is the artifact's first
review round (KRD-19(1); the queued-plus-reviewer-id spelling is reserved for
artifacts already through an earlier round). SOURCE.md carries the same block plus the
five per-language artifact paths. PASS.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (karda §) records the mechanical gate: command via the snapshot
`_build/install/default/bin/karda check`, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic line `karda vector: empty`. I
reproduced it with the exact command the ask names, from the repo root, on the
existing binary (no build run; the binary was present and executed): identical output
and exit. The failure is logged; the rejected "form" is the empty program vector that
the sanctioned no-export posture necessarily yields — evidence under A5/A6, not a
defect (the route rejects the locked fixture itself, check 4).

## a6_confirmed — TRUE

(a) every locked-surface form used (slash comments, empty/bare-`/` separators) is
authority-sanctioned (KRD-02, fixture, authority comment-rules passage); (b) the parse
failure is reproduced by me and logged in VERIFICATION.md. The artifact may be recorded
accepted-pending-route at the base-commit route.

## What I did NOT check (stated, not guessed)

- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — not read, hard law; lane-id and
  provenance consistency were judged from the artifact/companion census instead
  (checks 1-2, 7).
- The upstream git pin beyond the corpus directory layout and file-digest match — no
  git operations inside the corpus; the pinned file's sha256 equality is the accepted
  provenance evidence here.
- opshin compiler internals beyond `opshin/__main__.py` — not needed for this unit:
  all three source value lookups use explicit `.get` defaults (checked at :18-20, :52,
  :92), so the CU-104 dict-subscript error-semantics question does not arise; the
  NameError reject paths are plain Python semantics.
- The lane's internal acts ("Provenance verified by lane: yes", the lane's route
  non-run) are not directly auditable; the verifiable substance (hashes, header
  fields, recorded diagnostics) was audited instead.
- Sibling-language artifacts (.cabol/.pascard/.abas/.clog) were not reviewed — out of
  scope for this per-artifact review; their LIMITATIONS sections were read only as
  context for the karda section's claims and for the unit-internal consistency
  observation above.
- No dune/make was run (forbidden); no post-lock route exists to test at the base
  commit — acceptance at a future route is deferred to the wave integration gate
  per A6.
