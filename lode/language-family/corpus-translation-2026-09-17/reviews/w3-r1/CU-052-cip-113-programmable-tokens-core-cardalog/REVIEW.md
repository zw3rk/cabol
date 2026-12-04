# REVIEW — CU-052-cip-113-programmable-tokens-core × cardalog (W3 round 1)

**Verdict: ACCEPT** (accepted-pending-route per A6 — a6_confirmed = true; today's
`cardalog check` route rejects the locked surface, reproduced below)
**Reviewer:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
context, reasoning max — review provider per the user's 2026-09-28 direction after
the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet §2).
**Date:** 2026-09-27 (review session). **Campaign base commit:**
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. **Round:** W3 r1 (campaign plan T-21).
**Bias control:** translator self-report not in repo, not requested, not
reconstructed; SOURCE.md/LIMITATIONS.md claims audited against reality and none
credited as proof.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-052-cip-113-programmable-tokens-core/CU-052-cip-113-programmable-tokens-core.clog`

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact>` →
   `178db41607b6abf58b21b46a8bc0397b150aac492fb7d4b691a80b85e5b4a0e0` — matches the
   ask's expected hash. PASS.
2. `shasum -a 256 <corpus source>` (…/cip113-programmable-tokens/9db7e0629a15/validators/issuance_mint.ak)
   → `eb9a07bafcdcd004fae48f8146981b799c95af083b5f4002606f37c62b0e982b` — matches
   the corpus row's expected sha256. Source read in full (351 lines). PASS.
3. Parse gate reproduced:
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-052-cip-113-programmable-tokens-core/CU-052-cip-113-programmable-tokens-core.clog`
   → exit **1**, diagnostic
   `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-052-cip-113-programmable-tokens-core/CU-052-cip-113-programmable-tokens-core.clog:84:51-84:51: invalid character '['`
   — byte-identical to VERIFICATION.md's recorded diagnostic (exit 1, mechanical
   state parse-rejected-route-prelock). Line 84 col 51 is the `[` of
   `:- module(cu052_cip_113_programmable_tokens_core, [issuance_mint/1]).` — the
   fixture-attested module/2 export-list form. PASS.
4. Locked-fixture baseline reproduced:
   `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit **1**, `…:1:33-1:33: invalid character '['` — same diagnostic class at the
   same construct (module/2 export list, fixture line 1). The artifact's rejection
   therefore stems from a locked-surface form the byte-locked fixture itself uses,
   matching the HARNESS.md baseline (HARNESS.md:74). PASS.
5. Constructor-tag claim verified against the pinned snapshot:
   `lib/types.ak:115-118` — `pub type MintingRegistryProof { RefInput { index: Int }
   OutputIndex { index: Int } }`; declaration order ⇒ RefInput = Constr 0,
   OutputIndex = Constr 1. The artifact's facts `ref_input_tag(0).` /
   `output_index_tag(1).` (clog:101-102) are correct Aiken wire order. PASS.
6. Coordination-UTxO claims verified: `validators/programmable_logic/params.ak:9`
   `pub const protocol_params_token = "ProtocolParams"`; params.ak:33 field 2
   `transfer_cred`, params.ak:37 field 3 `third_party_cred`. Matches the header
   narrative (clog:29-31) and LIMITATIONS (cardalog §, entry on delegate cover). PASS.
7. License verified: snapshot `LICENSE` head is Apache License Version 2.0 —
   matches header `% license: Apache-2.0` (clog:7) and corpus row CC-0052. PASS.
8. Wave membership verified: `waves/W3-selection.md:97` row 22 lists
   CU-052-cip-113-programmable-tokens-core, Apache-2.0, hard. PASS.
9. Precedent-consistency sweeps (greps over
   `examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog`):
   - lane ids: every W3 cardalog artifact uses `w3-cu-NNNN-cardalog`;
     CU-052's `% lane: w3-cu-0052-cardalog` matches its wave. PASS.
   - pure-minting posture: CU-104/CU-095/CU-053 (W3 siblings) all use exactly
     CU-052's whole-policy shape — `export_validator` declared, zero clauses for
     the entry, tag facts kept (verified by grep: no `lp_mint`/`blacklist_mint`/
     `plutus_nft_mint` clause anywhere). CU-104's header even cites
     "the CU-052/CU-095 whole-policy precedents". No W1/W2 single-purpose minting
     cardalog artifact exists (all mint-related W1/W2 units are dual-purpose
     minting+spending, e.g. CU-006/007/008/012). PASS.
   - CLG-12 note convention: 38/59 directive-form-using artifacts carry the
     CLG-12 supplemental-form note, 21 do not — including accepted pilot artifacts
     CU-029 and CU-148 (accepted per the campaign's pilot list). Accepted
     precedent is split; see finding F-1 (non-blocking). RUN.

## Six-class scoring

### 1. Fidelity (blocking) — PASS
Source read in full (351 lines). Every policy-bearing element is traced in the
artifact header or recorded in LIMITATIONS.md (cardalog section, lines 71-80):
withdrawals scan for minting_logic_invoked (:45-51) → LIMITATIONS:71; redeemer
payload patterns (:88, :107) → :72; list.at indexed access (:101-103, :109-112) →
:73; verify_registry_node (:178-198) → :74; no_escape custody (:157-176) → :75;
delegate cover incl. coordination UTxO, fields 2/3, find_transfer/find_tp,
transfer_scope TokenExists, third_party registry_node_idx (:222-350) → :76; four
validator parameters → :77 (CLG-19.3 deployment-fixed, no fabricated literal —
correct under CLG-10/LD-D4). The two constructor tags (the only literals with wire
meaning) are expressed and correct (check 5). The `else(_) { fail }` arm (:138-140)
and the and-composition (:128-135) are narrated in the header (items (4)).
Reject-all is the correct fail-closed posture (CLG-17(b)): a tag-selecting clause
with an empty body would accept unverified issuance — the artifact declines it and
says so (clog:64-66). Purpose is minting, preserved in header, never swapped to
spending_script (clog:41-45) — matches the CU-005/CU-084 recorded disposition
(verified in both accepted pilot headers). Net acceptance relation honestly
stated: strictly stronger than the source (translation accepts nothing ⊊ source's
custody-proven mints) — LIMITATIONS:80, and the claim is true. No silent
simplification found.

### 2. Surface legality (blocking) — PASS
Every form in the artifact is sanctioned: `%` comments (CLG-01); `module/2` with
export list (fixture:1); `use_module(cardano_plutus_v3)` (fixture:2); `plutus(v3)`
(fixture:5); `export_validator/1` (fixture:6); `predicate/1`/`argument/4`/
`determinism/2` directives (LD-D3 authority-sanctioned supplemental, CLG-12; same
shape as accepted CU-017:36-50); tag facts with periods (ordinary Prolog; CU-017:52-54,
CU-020:123-124). No datum module and no traversal_bound, each with recorded
rationale (clog:75-79; CU-084 accepted precedent has the identical skeleton).
Zero-clause entry is a CLG-17-sanctioned whole-policy posture ("the entry relation
with a tag-fact ladder and no satisfying clause") and the shared W3 minting
convention (check 9); the module-export-list/undefined-predicate question it raises
is honestly flagged as unverified in LIMITATIONS:82. No invented syntax, no
Mercury forms, no cross-language leakage, no FC04 mint forms (so the known
v3-pragma + mint-forms grammar trap cannot apply — the artifact composes plutus(v3)
with no `Context.Tx.*`/`mints_exactly_one`/`authority_spent` forms at all), no
embedded UPLC, no pseudo-imports. A3 judged by sanction, not route acceptance.

### 3. Idiomaticity (quality) — PASS (one non-blocking advisory, F-1)
Module name `cu052_cip_113_programmable_tokens_core` follows the CU-017 unit-slug
convention; `issuance_mint/1` names the source validator (CLG-14); tag predicates
`ref_input_tag/1`/`output_index_tag/1` are policy-descriptive snake_case with
in/semidet modes exactly like CU-017's tag relations; directive order matches the
fixture skeleton and CU-017/CU-020 layout; header block structure follows the
FC05/CU-020 technical-narrative model. The artifact reads like the family's
whole-policy reject-all shape it helped establish (CU-104 cites it as precedent).
No rewrite suggestions required.

### 4. Honesty (blocking) — PASS
Every testable claim in SOURCE.md/LIMITATIONS.md/VERIFICATION.md audited:
hashes (checks 1-2), tag order (check 5), params.ak citations (check 6), license
(check 7), wave row (check 8), parse gate (check 3 — byte-identical diagnostic),
minting disposition precedents (verified in CU-005/CU-084 headers), CU-017
tag-fact pattern (verified in the artifact). All true. The limitations section is
thorough and flags its own uncertainties (tag pinning, zero-clause export route
behavior) rather than overstating. No overstated fidelity, no fake verification
data, no missing limitation found.

### 5. License/provenance (blocking) — PASS
Header carries all A1 fields (clog:1-12): unit-id, corpus-row CC-0052, repo,
pin 9db7e06…, path validators/issuance_mint.ak, source sha256 (verified), license
Apache-2.0 (verified permissive — no A8 issue), base commit (matches campaign
base), date 2026-09-27 (matches SOURCE.md/VERIFICATION.md and file mtimes), lane
`w3-cu-0052-cardalog` (matches wave convention), `% reviewer: queued` — correct
for a first-round artifact (rubric §5). SOURCE.md mirrors all fields and names the
cardalog artifact with purpose minting (verified at clog:8).

### 6. Parse evidence (blocking) — PASS
VERIFICATION.md records the mechanical gate for cardalog: command, exit 1,
mechanical state parse-rejected-route-prelock, and the first diagnostic line —
which I reproduced byte-identically (check 3). The preamble correctly states the
parse-state law (nonzero exit on locked-surface forms is recorded evidence, A5/A6;
accepted-pending-route conferred only by senior review).

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned: module/2 + export list, use_module/1, plutus(v3),
export_validator/1 are byte-locked-fixture forms (fixture:1-6); the CLG-12
directive block is LD-D3 authority-sanctioned; the rejection point itself
(line 84 col 51, the `[` of the module export list) is the very form the locked
fixture uses and is rejected for at its own line 1 (check 4). (b) The parse
failure is reproduced (check 3) and logged in VERIFICATION.md. Per the verdict
law, the artifact may be recorded **accepted-pending-route**.

## Findings

- **F-1 (non-blocking, advisory, class 3):** LIMITATIONS.md (cardalog section)
  omits the CLG-12 acknowledgment that the `predicate/argument/determinism`
  directive forms are authority-sanctioned supplemental, not fixture-attested —
  the note the style guide asks for when they are used (sections/cardalog.md
  CLG-12 closing sentence) and that CU-017's accepted LIMITATIONS carries
  (CU-017 LIMITATIONS:40) and CU-095 repeats. Not blocking because accepted
  precedent is split: accepted pilot artifacts CU-029 and CU-148 also use the
  directive forms with no CLG-12 note (grep sweep, check 9), and CU-052's
  LIMITATIONS:79 does carry the blanket accepted-pending-route/A6 disclosure.
  Suggested one-sentence addition if the controller wants full CU-017 alignment:
  after LIMITATIONS.md:79 — "The tag-fact relations use the CLG-12
  predicate/argument/determinism directive forms (LD-D3 authority-sanctioned
  supplemental, not fixture-attested)."

## What I did NOT check

- SOURCE.md's "120/120 provenance_ok" controller-tally claim — the campaign
  provenance ledger is outside this review's scope; not verified, not credited.
- The sibling artifacts (.cabol/.pascard/.abas/.karda) and their VERIFICATION.md
  entries — other lanes' cells, each with its own reviewer.
- Route acceptance of the artifact on the future locked route (the route does not
  exist at this base commit) — including the zero-clause export question; the
  lane itself flags this as unverified and I credit it only as an honest
  uncertainty, not as evidence.
- No dune build or make was run (per the ask); the pre-built
  `_build/install/default/bin/cardalog` was used as-is and was not stale for the
  check performed (it produced the expected located diagnostic).
- Corpus code was never executed; corpus tree was only read.
