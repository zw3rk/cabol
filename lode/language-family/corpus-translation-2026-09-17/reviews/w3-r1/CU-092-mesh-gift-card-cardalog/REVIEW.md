# REVIEW — CU-092-mesh-gift-card x cardalog (W3 round 1)

- **Verdict: ACCEPT** (accepted-pending-route per A6; a6_confirmed = true)
- Unit: CU-092-mesh-gift-card / language: cardalog / wave W3, review round 1 (campaign plan T-21)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/CU-092-mesh-gift-card.clog`
  (sha256 `b34414e598f97f9974354bc728d42d71bf93bb0e43d2cf3da3de7198c0868106` — recomputed this session
  with `shasum -a 256`, matches the ask)
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
  review provider per the user's 2026-09-28 fourth substitution direction after the Kimi allowance was
  exhausted (CLAUDE.md, packet §2 fallback law). Date 2026-09-27 per the ask's reviewer-identity line.
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (matches the artifact header `% base-commit`,
  artifact line 9).
- Bias control: the translator's self-report was never requested or consulted; SOURCE.md/LIMITATIONS.md
  were treated as claims under audit, not proof. Every testable claim is audited in §4 below.

**Blocking findings: none.** Non-blocking observations for the controller are listed in §7.

## 1. Class 1 — Fidelity (blocking): PASS

Corpus source read IN FULL: `…/repositories/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/giftcard/
aiken-workspace-v2/validators/oneshot.ak` (165 lines; sha256 recomputed
`59abdd35d8549ef468239d11f154d0758f70af311951f048912aeaf22c7d81d9`, matches the expected value and the
artifact header `% source-sha256`, artifact line 6). The source is a dual-validator one-shot gift-card
pair: spending `redeem(token_name, policy_id)` (oneshot.ak:10-23), minting `gift_card(token_name,
utxo_ref)` with `Action` redeemer `Mint`/`Burn` (:25-28), and a mocktail test block (:52-164).

Trace of every policy-bearing element:

| Source element | Source lines | Artifact disposition | Evidence |
|---|---|---|---|
| `redeem.spend` paired-burn check: `expect [Pair(asset_name, amount)]` over `mint |> assets.tokens(policy_id) |> dict.to_pairs()`, `amount == -1 && asset_name == token_name` | :12-17 | wholly inexpressible (verified: no tx-mint/token-map relation exists anywhere on the locked surface — my sweeps, §4 checks 6-7); entry carries the spending-purpose boundary head only; net-weaker recorded | artifact :45-55 (header), :99-102 (head); LIMITATIONS.md :64-65 |
| `gift_card` mint validator: one-shot guard `expect Some(_input) = list.find(inputs, … == utxo_ref)`, `amount == 1` / `amount == -1` arms | :30-50, :39-43 | untranslated — no minting-purpose head constructor on the locked surface (verified, §4 check 6); mint purposes fail-closed via the `spending_script` head match (CLG-17(b)); honestly recorded | header :33-44, :57-65; LIMITATIONS.md :61 |
| `Action` redeemer tags `Mint = Constr 0`, `Burn = Constr 1` (declaration order) | :25-28 | recorded in header only; no tag facts instantiated — correct: no clause could consume them without accepting a minting purpose | header :16-18; LIMITATIONS.md :62; the CU-050 "unmapped entirely" pattern verified at CU-050 `.clog:81` |
| `else(_) { fail }` arms (both validators) | :20-22, :47-49 | ordinary clause failure of the head (non-Spending purpose fails the `spending_script` match) | header :30-31, :97-98; LD-D1 text verified directly in the Phase 8 authority |
| Datum `_d: Option<Data>` ignored (both `Some`-of-anything and `None` accepted) | :11 | `_Datum` named ignore at the schema option position, matches both `just(...)` and `nothing`, enclosing schema still checks it | artifact :102; accepted precedent shape verified at CU-084 `.clog` (entry `spending_script(_TxOutRef, _Datum)`), CU-019 (`_OwnDatum`), CU-029 (`_DatumOpt`), CU-152 |
| Redeemer `_r: Data` ignored; `_input: OutputReference` ignored | :11 | `_Redeemer`, `_TxOutRef` named ignores, schema-checked | artifact :101-102; fixture:13-14 spelling; LD-D1 |
| Validator parameters `token_name`/`policy_id` (redeem) and `token_name`/`utxo_ref` (gift_card) | :10, :30 | neither datum-relocated (source datum is an ignored `Option<Data>`; relocation would change the datum ABI) nor instantiated as facts (no consumer clause exists; no hex fabricated — verified by grep, §4 check 9) | header :67-74; LIMITATIONS.md :67; disposition matches CLG-19(3) and the accepted CU-152 parameter treatment |
| Mocktail test module | :52-164 | not translated — host test scaffolding, recorded | header :79-80; LIMITATIONS.md :68; uniform campaign precedent |

Net acceptance relation is stated per CLG-17 in both directions — weaker on the spend leg, strictly
stronger on mint purposes — in the header (:57-65) and LIMITATIONS.md (:66). Purpose is honestly recorded
dual (`% purpose: minting+spending`, artifact :8, matching SOURCE.md :44) and the expressible purpose
(spending) is rendered: this is the accepted CU-005 dual-purpose disposition (CU-005 `.clog` header:
"This locked-surface translation covers the spending validator. The minting START leg has no attested
purpose constructor"). No silent simplification found. **No finding.**

## 2. Class 2 — Surface legality (blocking): PASS

Full form inventory of the artifact's code section (:86-102), each item sanctioned:

| Form | Sanction |
|---|---|
| `:- module(cu092_mesh_gift_card, [redeem/1]).` (:86) | locked fixture :1 (CLG-02); module name = the unit's snake slug, the CU-005/CU-084/CU-152 convention |
| `:- use_module(cardano_plutus_v3).` (:87) | fixture :2; no datum module — the source declares no datum type, inline schema declarations prohibited (CLG-15); accepted CU-084/CU-148/CU-152 do exactly this |
| `:- plutus(v3).` (:89) | fixture :5 |
| `:- export_validator(redeem/1).` (:90) | fixture :6 (CLG-03); entry selection by directive, not by name |
| no `:- traversal_bound` | LD-D2 (unused bounds are located errors); no clause enumerates signatories; identical omission in accepted CU-084/CU-152 |
| nested head `script_context(_TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))` (:99-102) | fixture :10-17 deep-pattern shape (CLG-04); bare `_Datum` at the option position exactly as accepted CU-084/CU-148/CU-152; named ignores per CLG-05, LD-D1 ("None of these forms bypasses validation of its enclosing schema" — verified directly in the Phase 8 authority) |
| body-less entry clause (Horn fact) | the authority's ordinary-Prolog form list ("a clause … and the final period keep ordinary Prolog form") plus `export_validator/1` semidet semantics ("a solution accepts; no solution rejects") — both verified directly in PHASE8-DESIGN-ACTIONS.html; FC00 `always_accept.` is the canonical analog; adjudicated sanctioned in the accepted W2 CU-152 review (w2-r1 CU-152 REVIEW.md, class 2 table) |
| `%` comments only (whole file) | CLG-01; no `/* */`, `#`, or slash comments; no tabs, no CR (verified, §4 check 10) |

No invented syntax, no pseudo-imports, no embedded UPLC, no cross-language leakage (no PasCard
`PaymentKeyHash('…')`, BASIC `DIM`, COBOL `PIC`, or q `[`…`]` application anywhere in the code section).
W3-specific mint-forms concern is not triggered: the artifact contains NO FC04 mint forms (no
`authority_spent`, no `mints_exactly_one` — verified by grep) composed with the v3 pragma; the
pragma-plus-spending_script-only composition is exactly the fixture's sanctioned composition. Route
behavior was NOT used as the legality test (§6). **No finding.**

## 3. Class 3 — Idiomaticity (quality): PASS

- Naming (CLG-14): lowercase snake module and predicate; entry `redeem/1` names the source validator's
  policy; variables/ignores semantically named.
- Header (CLG-01): `%`-only, provenance block first (:1-12), technical header modeled on the FC05
  narrative style and the fixture's pre-head explanatory comment (artifact :92-98 mirrors fixture :9).
- Skeleton (CLG-02): directive order identical to the fixture, with the two omissions (datum module,
  traversal bound) each justified in-header and matching the accepted CU-084/CU-152 skeletons.
- Posture (CLG-17): head-only expressible-subset clause with the mandatory net-relation sentence — the
  same rung adjudicated ACCEPT for W2 CU-152 ("failing closed would reject the very spends the source
  exists to authorize" applies equally to a redemption validator). The artifact does NOT claim the
  CU-084 no-op-ish fail-open license; it states the plain weaker-on-spend relation and separately
  records the CLG-17(b) fail-closed rung for the mint leg.
- The artifact is *stricter* than accepted precedent where it counts: it explicitly rejects CU-201's
  `_ScriptInfo` all-purposes widening in favor of the `spending_script` narrowing (header :38-44;
  CU-201's wider shape verified at CU-201 `.clog` entry).
- Reviewer field `% reviewer: queued (…)` (artifact :12): reads `queued`, correct for a round-1 artifact
  (no earlier review round); the parenthetical spelling appears in 37/82 corpus `.clog` headers
  including accepted prior-wave CU-021 — not a deviation.
- No deviation from an accepted precedent without recorded justification was found. **No finding.**

## 4. Class 4 — Honesty (blocking): PASS — claims audited

1. **sha256s** — recomputed: artifact `b34414e5…8106` and source `59abdd35…81d9` both match (`shasum -a 256`).
2. **Header/SOURCE.md consistency** — all twelve header fields match SOURCE.md's cardalog section values.
3. **"no minting-purpose head constructor on the locked surface"** (header :37-38) — verified:
   `grep -rn "minting_script" examples/family/contracts/*/cardalog/*.clog test/family/locked_fc01/*.clog`
   → no hits; the only canonical mint spellings are the pre-lock FC04 facts (`mints_exactly_one.`,
   `authority_spent(…, 0).`, FC04 `port.clog:3-4`), which are not locked-surface relations (CLG-15) and
   are not used by this artifact.
4. **HARNESS.md baseline citation** (header :84) — verified: HARNESS.md:74 records `cardalog check —
   exit 1, CLOG-LC2-E-PARSE … 1:33 invalid character '['`.
5. **Line citations** oneshot.ak:10-23/25-28/30-50/13-17/33-36/39-40/41/43/52-164 — all verified against
   my full read of the source (each range lands on the claimed construct).
6. **"a repo-wide .clog sweep … shows only signer/validity/output relations in use, never mint or
   inputs"** (header :49-50) — verified by my own sweeps over canonical sources AND all 82 corpus
   `.clog` artifacts: relations in use are `tx_signer`, `tx_redeemer_constr`, `tx_validity_start`,
   `tx_validity_strict_after`, `tx_validity_lower`, `tx_output`, `tx_out_ref`, `tx_signatory`,
   `tx_signed_by_address`, `authority_spent`, `count`, `sum` — no tx-mint-field, `assets.tokens`,
   token-map, or tx-inputs relation anywhere. (CU-131's `mint_littercoin_minted/3` is a locally defined
   helper, not a schema relation; CU-131 is a pending W3 sibling, not attestation.)
7. **"no tx inputs or OutputReference-equality relation"** (LIMITATIONS :63) — verified by the same sweeps.
8. **Action tag facts not instantiated** — verified: the code section :86-102 contains no tag facts.
9. **"no hex literal is fabricated"** (header :74) — verified: `grep -nE "pkh\(|[0-9a-f]{16,}"` over the
   artifact returns only the provenance fields (commit/sha/base-commit lines 4/6/9); the code section
   carries no literals.
10. **Byte hygiene** — 0 tabs, 0 CR, file ends in `\n`; comments are `%`-only throughout.
11. **License Apache-2.0** — verified at the pin: `repositories/MeshJS/mesh/bb18f6138413/LICENSE.md`
    begins "Apache License / Version 2.0, January 2004".
12. **SOURCE.md "120/120 provenance_ok"** — controller claim over other lanes; not testable from this
    cell (the one cell I can test — this one — verified).

No overstated fidelity, no missing limitation, no fake verification data found. The header's uncertainty
framing is itself honest ("cardano_plutus_v3 is not yet a resolvable product at the base commit, so
absence of a mint/inputs relation is evidence-based, not compiler-verified", LIMITATIONS :71). **No finding.**

## 5. Class 5 — License/provenance (blocking): PASS

Header block complete (artifact :1-12): unit-id, corpus-row CC-0092, source-repo, pinned commit, source
path, source sha256, license, purpose, base-commit, date, lane, reviewer — every value cross-checked
(the ask's row data, the corpus checkout, and SOURCE.md). Lane `w3-cu-0092-cardalog` matches the wave
convention verified across the corpus (`pilot-`/`w1-`/`w2-`/`w3-cu-NNNN-cardalog`). Reviewer field
correctly `queued` — this artifact has not been through an earlier review round (per CLG-19(1) and the
ask's rule; only the controller fills it after ACCEPT). Apache-2.0 is permissive — no A8 concern.
**No finding.**

## 6. Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (cardalog section, :37-42) records the command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. **Reproduced by me from the repo root:**

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/CU-092-mesh-gift-card.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/CU-092-mesh-gift-card.clog:86:33-86:33: invalid character '['
exit: 1
```

This matches VERIFICATION.md's recorded diagnostic exactly. (The ask's quoted diagnostic —
`invalid character ')` — matches neither VERIFICATION.md nor my run; I record my own reproduced output
as the evidence.) Line 86 col 33 is the `[` of the `module/2` export list — lines 1-85 are `%` header
comments, so the first executable line is 86; the rejected character is the identical locked-form
character on which the byte-locked fixture itself is rejected (I ran the fixture too:
`_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
`:1:33-1:33: invalid character '['`, matching HARNESS.md:74). The rejection is therefore pre-lock route
behavior against a locked-surface form — A6 evidence, not a defect.

**A6 determination: a6_confirmed = true** — (a) every locked-surface form the artifact uses is
authority-sanctioned (§2 inventory: fixture, Phase 8 authority, CLG rules, and accepted precedents
CU-005/CU-017/CU-019/CU-029/CU-084/CU-152/CU-201/CU-021/CU-031), and
(b) the parse failure is reproduced (by me, above) and logged (VERIFICATION.md :39-42). **No finding.**

## 7. Non-blocking observations for the controller (not findings against this cell)

1. **CLG-18 subject-choice split across the unit:** this unit's five languages do not render the same
   endpoint — cardalog/karda/adabasic render the spending (`redeem`) side, pascard/cabol the minting
   (`gift_card`) side (each lane's LIMITATIONS discloses its choice; cardalog's flags the reconciliation
   explicitly, LIMITATIONS :71). Per plan CLG-18 the controller reconciles per unit; the pilot's CU-032
   near-miss is the recorded caution. The cardalog choice itself follows accepted CU-005 precedent.
2. **VERIFICATION.md cabol section** (:14) records a truncated/garbled diagnostic (a path repetition
   with no message) — out of scope for this cardalog cell; flagged for the cabol cell's reviewer.

## 8. Checks run this session

1. `shasum -a 256` on artifact + corpus source (both match; §4 check 1).
2. `_build/install/default/bin/cardalog check <artifact>` from the repo root → exit 1,
   `CLOG-LC2-E-PARSE … :86:33-86:33: invalid character '['` (§6).
3. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` →
   exit 1, `:1:33-1:33: invalid character '['` (fixture baseline, §6).
4. Character-at-86:33 extraction (`awk | od -c`) → `[` (§6).
5. Full reads: corpus source oneshot.ak (165 lines), artifact (102 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md, locked fixture.
6. `grep -rn "minting_script"` over canonical cardalog sources + fixture → no hits (§4 check 3).
7. Relation sweeps over canonical cardalog sources and all 82 corpus `.clog` artifacts (§4 checks 6-7).
8. `grep -nE "pkh\(|[0-9a-f]{16,}"` over the artifact (§4 check 9).
9. Tab/CR/final-newline checks (§4 check 10).
10. Mesh LICENSE.md head at the pinned commit (§4 check 11).
11. Phase 8 authority text extraction for LD-D1 / ordinary-Prolog form list / export_validator
    semantics (§2, via `PHASE8-DESIGN-ACTIONS.html`).
12. Precedent reads: CU-005, CU-017, CU-019, CU-029, CU-031, CU-032, CU-041, CU-050, CU-084, CU-152,
    CU-201 cardalog artifacts; W2-r1 CU-152 cardalog REVIEW.md (posture adjudication); reviewer-field
    and lane-id sweeps over all corpus `.clog` headers.
13. Entry-clause shape survey (python) over all corpus `.clog` artifacts for bodiless-fact entries.

## 9. What I did NOT check

- The unit's four sibling-language artifacts (cabol/pascard/adabasic/karda) beyond their LIMITATIONS
  disclosures — separate review cells.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) — read-prohibited for the reviewer; nothing was taken from them.
- `cardano_plutus_v3` as a compilable product — it does not exist as a resolvable product at the base
  commit (CLG-15's own table records this); the relation inventory was verified evidence-based, as the
  artifact itself states.
- The "120/120 provenance_ok" controller claim (covers other lanes; not testable from this cell).
- No UPLC execution, no route variants beyond the two `check` runs above, no dune/make (per the ask's
  law; the existing `_build/install/default/bin/cardalog` binary was used as-is and was present and
  functional).

## 10. Verdict

**ACCEPT — accepted-pending-route (A6), a6_confirmed = true.** Zero findings across all six rubric
classes; the artifact may be recorded accepted-pending-route in the campaign ledger by the controller
(A11/A12), which also fills the reviewer field.
