# Senior review (W3 round 1) — CU-013-cardano-foundation-template-decentralize × karda

**VERDICT: ACCEPT** — coverage record: **accepted-pending-route** (rubric §5 /
plan A6: (a) every locked-surface form the artifact uses is fixture/Phase-8/style-guide
sanctioned; (b) the pre-lock route rejection is reproduced and logged). The artifact is a
fail-closed (KRD-17(b)) spending validator whose policy body `0b` rejects every input;
every policy-bearing element of the Aiken source is either translated through the locked
combinator's owned boundary or recorded in `LIMITATIONS.md` with the correct rule ids; the
net acceptance relation ("strictly stronger") is stated in both the artifact header and
`LIMITATIONS.md` and is true. Two non-blocking documentation observations (O-1, O-2) are
recorded below; neither meets any rubric class's blocking trigger (reasoning in §8).

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md); GLM-5.3 remains fallback. Reviewer ≠ author (authoring lane
  `w3-cu-0013-karda`; this reviewer is a fresh W3-r1 spawn, campaign plan T-21).
- Date: 2026-09-27. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Review round: W3 round 1 (no earlier review round for this cell; artifact reviewer
  field correctly reads `queued` — see §5).

## Identity of the bytes reviewed

Artifact:
`examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.karda`

```
$ shasum -a 256 <artifact>
84b71c4f0f71be7229dd0cdfa8c4e8e2b686edcb3339f935a9197e9a2b03d37a   (matches the ask pin)
```

Source of record (read in full, 203 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/decentralized-identity/onchain/aiken/validators/identity.ak`

```
$ shasum -a 256 <identity.ak>
8619fa852e75cc0a25ed758154523c7dccbfd3291a53c4516c717307b5ca1b8a   (matches the ask pin and artifact header :6)
```

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact and corpus source — both match their pins (above).
2. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.karda`
   → **exit 1**, stdout/stderr: `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
   Exactly reproduces VERIFICATION.md's karda entry (exit 1, parse-rejected-route-prelock,
   same diagnostic) and the controller's `w3-gate.jsonl` record for this cell
   (`"lane": "w3-cu-0013-karda"`, `"parse_exit": 1`, same `parse_diag`, same artifact sha256).
3. Corpus catalogue grep (`catalogue/tables`, CC-0013): row exists — "Cardano Foundation
   template — Decentralized identity (Aiken)", canonical use case "Identity / credential",
   source collection "Cardano Foundation cardano-templates". Matches SOURCE.md.
4. License: `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` reads
   "MIT License — Copyright (c) 2025 Cardano Foundation"; the same LICENSE sits at the
   pinned repository tree root. Header `license: MIT` verified.
5. `wc -l corpus-idiomatic/cardano-2026-08-29/staging/w3-gate.jsonl` → 120;
   `grep -c '"provenance_ok": true'` → 120. SOURCE.md's "120/120 provenance_ok" claim verified.
6. Datum-module residency: grep for `IdentityDatumV1|VestingDatum1|RegistryDatumV1` over
   `src/`, `test/` (*.karda/*.ml/*.mly) → the only hit is the locked fixture
   `test/family/locked_fc01/family_vesting_claim.karda`; no datum-module file exists
   in-repo for any unit. The artifact's `imports:\`PlutusV3\`IdentityDatumV1;` therefore
   follows the fixture's own reference-without-module-file convention, and the lane
   uncertainty note ("no module file was written (none exists in-repo for any unit)") is
   verified true.
7. Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` LD-K3 section read: the combinator
   "owns context decoding, required-datum handling, and final Boolean-to-Unit conversion"
   and `cast[SpendingScript;...]` "checks tag 1, exact arity 2, and the ignored output
   reference". The artifact's claim (header :111-113) that the combinator "owns the raw
   context decode including the spent output reference the source recovers via find_input"
   is attested.

## Per-class scoring

### 1. Fidelity (blocking) — PASS

Source: single-purpose `validator identity { spend(...) }` (identity.ak:40-112); no
purpose swap — artifact header :8 `purpose: spending` matches the source's only purpose.
The corpus row's "Minting + spending" catalogue tag describes the parent folder, not this
pinned file (the minting-bearing twin is CU-014's Scalus source).

Every policy-bearing element of the source is traceable in the artifact's mapping prose
or recorded in `LIMITATIONS.md` (karda section, lines 61-70):

| Source element (identity.ak) | Disposition | Evidence |
|---|---|---|
| `Delegate`/`IdentityDatum`/`Action` types (:20-34) | Datum structure owned by the imported module; list-of-records has no attested `constrType` spelling — recorded capability gap, no invented type | artifact :83-95; LIMITATIONS :68; Phase 8 `constrType` vocabulary (PubKeyHash/POSIXTime) |
| `has_delegate` helper (:36-38) | Inexpressible (computes over unreachable new state; no list views) — recorded | LIMITATIONS :65; KRD-15(5) |
| `datum_opt: Option<IdentityDatum>` (:42, never read) | Boundary owned by the locked combinator (required-Just typed datum) | artifact :26-31; Phase 8 LD-K3 `unwrapJust`; CU-033 accepted precedent (same combinator behavior recorded) |
| `redeemer: Action` (:44) + `when` dispatch + all 18 conjuncts (:72-110) | No redeemer reaches the locked policy (KRD-15(4)) — recorded, arm-by-arm in prose | artifact :38-49, :53-55; LIMITATIONS :61 |
| `find_input(inputs, spent_ref)` (:50) | Combinator owns the raw context decode including the spent output reference — attested | artifact :26-29, :111-113; Phase 8 LD-K3 ("checks … the ignored output reference") |
| `expect InlineDatum` / `expect IdentityDatum` on spent input (:51-55) | Same required-Just typed-datum boundary the combinator owns; presence + type faithful | artifact :26-31 (see O-2 for the inline-vs-hash residual) |
| Continuing-output address filter + exactly-one + head (:57-63) | Ledger traversal views outside the locked contract — recorded | artifact :31-34; LIMITATIONS :62; KRD-15(5) |
| Continuing output inline-datum decode `new_state` (:64-68) | Recorded with the same gap | artifact :34-35; LIMITATIONS :62 |
| `owner_signed = key_signed(extra_signatories, owner)` (:70) | The one leg with a locked spelling (membership over the complete signatory list, KRD-10); deliberately NOT used as an accept path because alone it would be fail-open — recorded | artifact :64-70; LIMITATIONS :67 |
| TransferOwner conjuncts (:77-80), AddDelegate conjuncts (:88-95), RemoveDelegate conjuncts (:102-107) | All redeemer/new-state/value legs recorded inexpressible with rule ids | artifact :38-49; LIMITATIONS :61-65 |
| `valid_before(validity_range, expires)` (:94) | Doubly unspelled (redeemer payload + only `tx[\`validity;\`from]` lower bound is a documented view); KRD-16 strict reading named — recorded | artifact :59-63; LIMITATIONS :64 |
| Value-conservation legs `input_value == output_value` (:80, :95, :107) | Recorded as no-value-views gap (KRD-15(5)) — see O-1 for a line-cite slip | artifact :57-59; LIMITATIONS :63 |
| Mocktail tests + helpers (:9-13, :116-202) | Host-side scaffolding, no locked-surface counterpart — recorded | artifact :97-99; LIMITATIONS :69 |

The fail-closed posture is the correct KRD-17 rung: the artifact demonstrates (header
:64-70) that the single expressible leg (`owner_signed`) as an accept path would admit
arbitrary `new_state` — precisely "accepting would authorize unverified state transitions"
(KRD-17(b)). `0b` reject-all is expressly permitted ("reject-all as a policy lambda that
never admits") and precedented by the accepted W2 CU-033 karda (`storageLogic:{[tx;datum]
0b };`, same unit family). Net acceptance relation "strictly stronger" is stated (artifact
:78-81; LIMITATIONS :66) and is true: a constant-`0b` policy accepts nothing, hence a strict
subset of the source's accepted set (which is non-empty per the source's passing tests
:116-202). No silent simplification found.

### 2. Surface legality (blocking) — PASS

Inventory of every form used (artifact :101-120): slash comments; one-layer locked
skeleton (`imports:` / named policy lambda / `PlutusV3.spendingValidator[...]` /
`PlutusV3.exportValidator[\`compiledValidator;compiledValidator]`) — each the fixture's
own form (`test/family/locked_fc01/family_vesting_claim.karda:2,3-7,10-13,16`). No
`plutus: v3` preamble, no percent comments, no pre-lock `on Tag:` dispatch, no dot paths,
no identity literals, no dossier/retired syntax (KRD-01/02/13 clean). The `0b` body is a
Boolean atom result as the adapter requires (Phase 8: "0b rejects and 1b becomes the
required V3 Unit success"). Not the W3 minting-shell case (spending purpose only; no FC04
forms present, so the v3-pragma-plus-mint-forms hazard does not apply). No cross-language
leakage. The unrun-route behavior is evidence, not defect (rubric §5).

### 3. Idiomaticity (quality) — PASS

Layout and naming mirror the fixture and the accepted precedents: lowerCamelCase
`identityLogic`/`compiledValidator` (KRD-11), explicit entry selection with the name-blind
registration (KRD-05), slash-comment provenance block (KRD-02), guard-free reject-all body
identical in shape to the accepted CU-033 karda, and mapping prose density consistent with
the W3 sibling CU-014 karda (accepted-shape precedent, same lane conventions). No
non-idiomatic-but-legal construct found.

### 4. Honesty (blocking) — PASS

Every testable claim verified this session: both sha256 pins (§Identity), the parse-gate
record (check 2, reproduced byte-for-byte), the "120/120 provenance_ok" claim (check 5),
the no-module-file claim (check 6), the combinator-owns-context-decode claim (check 7),
the license (check 4), the corpus row (check 3). The fidelity claim is not overstated —
the artifact claims the *weakest* possible acceptance posture (rejects all) and says so.
Verification data is genuine. No missing limitation of substance. Two documentation slips
found and recorded as O-1/O-2 below; neither is an overstated fidelity claim, a missing
limitation entry, or fake verification data, so class 4's REJECT trigger is not met.

### 5. License/provenance (blocking) — PASS

Header (artifact :1-12) carries unit-id, corpus-row CC-0013, source repo, pinned commit,
source path, source sha256 (recomputed — match), license MIT (verified at the pin),
purpose spending, base commit `2c2700dc…` (matches campaign pin), date 2026-09-27, lane
`w3-cu-0013-karda` (matches the controller's `w3-gate.jsonl` record for this cell), and
reviewer `queued (a senior review is pending; you never self-accept)` — correct for a
first review round (KRD-19(1): lanes write `queued`, never self-fill; the parenthetical
matches the W3 sibling CU-014 karda verbatim). SOURCE.md carries the same provenance and
matches the catalogue row (check 3).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the karda mechanical gate: command `dune exec karda -- check
<artifact>` (via the `_build/install/default/bin/karda` snapshot copy), exit 1, mechanical
state `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character`. Reproduced exactly this session (check 2; same executable,
exit, and diagnostic). The controller's `w3-gate.jsonl` record corroborates. The
LIMITATIONS "syntax route not run" sentence refers to the authoring lane (prohibited), not
to the controller gate — no contradiction with VERIFICATION.md.

## A6 determination — CONFIRMED

(a) Every locked-surface form the artifact uses is sanctioned by the locked fixture, the
Phase 8 authority (LD-K3), and the style guide (KRD-03/04/05/07; reject-all posture per
KRD-17(b)). (b) The pre-lock route rejection is reproduced and logged (check 2;
VERIFICATION.md; w3-gate.jsonl). No unsanctioned construct contributes to the rejection;
the artifact must not be weakened to please the pre-lock route. **a6_confirmed: true** —
the cell may be recorded `accepted-pending-route`.

## Non-blocking observations (controller awareness; no revise round spent)

- **O-1 (class-1-adjacent citation slip):** LIMITATIONS.md karda section :63 cites the
  three value-conservation legs as "(:80, :96, :108)"; the actual source lines are
  **:80, :95, :107** (identity.ak:95 and :107 are the `(input_value == output_value)?`
  lines; :96/:108 are the closing braces of their `and{}` blocks). The entry's prose
  ("Three input_value == output_value value-conservation legs") identifies the legs
  unambiguously, the legs are recorded (not missing/altered/inverted), and this unit's
  cabol (:11) and cardalog (:80) sections cite the same legs correctly — so class 1's
  blocking trigger is not met. Suggested one-character-class fix if the file is next
  touched: `:96, :108` → `:95, :107`.
- **O-2 (cross-language consistency):** the karda section does not record the
  inline-vs-hashed datum residual that this unit's cabol (:12), pascard (:36) and adabasic
  (:50, :57) sections record — the source's `expect InlineDatum` (:54, :67) is stricter
  than the combinator's required-Just boundary. The karda artifact's own claim is scoped
  accurately ("datum presence and datum type are faithful", header :30-31) and the
  omission cannot change any acceptance decision under the reject-all posture, so this is
  documentation completeness, not a correctness gap. A one-sentence addition matching the
  siblings would close it.

## What I did NOT check

- I did not run `dune build`/`make` (forbidden by the ask); the parse check used the
  pre-built `_build/install/default/bin/karda` executable exactly as the ask names.
- I did not execute any corpus code; the corpus tree was read-only.
- I did not independently verify the vodka `valid_before` strictness pin inside KRD-16
  (moot here — the helper is never spelled; only its recorded reading is cited).
- I did not review this unit's other four language artifacts (separate dossiers).
- I did not verify controller-side schema-registry resolution of `IdentityDatumV1` beyond
  confirming no module file exists in-repo and the fixture uses the identical pattern.
- I did not inspect the translator self-report staging files for this cell beyond the
  controller gate record (bias control, plan §9 — the gate record was used only to
  corroborate lane id / parse evidence, not fidelity).

## Dossier

`lode/language-family/corpus-translation-2026-09-17/reviews/w3-r1/CU-013-cardano-foundation-template-decentralize-karda/`
(REVIEW.md, SHA256SUMS)
