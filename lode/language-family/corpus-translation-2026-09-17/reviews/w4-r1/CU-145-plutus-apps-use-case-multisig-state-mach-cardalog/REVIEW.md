# Senior review — W4 round 1 — CU-145-plutus-apps-use-case-multisig-state-mach x cardalog

- **Verdict: ACCEPT** (a6_confirmed = true; record as accepted-pending-route — the
  pre-lock route rejects the locked surface, reproduced below)
- **Reviewer:** GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
  Date 2026-09-28. Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-145-plutus-apps-use-case-multisig-state-mach/CU-145-plutus-apps-use-case-multisig-state-mach.clog
- **Rubric:** lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md
  (six classes). Bias control honored: no translator self-report requested or
  reconstructed; SOURCE.md/LIMITATIONS.md claims audited against reality, none
  credited as proof.

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `1085c9045bc9aa72252eb9621b904ef17fe03f246bbc71abaf3fe430fab74250`
   (matches ask and coverage.jsonl `artifact_sha256`).
2. `shasum -a 256` corpus source → `880bd40f879da21d39881f5ff9152ff61f2f462a7ed75d74673b54a9e6c76b85`
   (matches ask and header line 6). Source read IN FULL (283 lines).
3. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-145-plutus-apps-use-case-multisig-state-mach/CU-145-plutus-apps-use-case-multisig-state-mach.clog`
   → exit 1, first diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-145-plutus-apps-use-case-multisig-state-mach/CU-145-plutus-apps-use-case-multisig-state-mach.clog:173:59-173:59: invalid character '['`
   — matches VERIFICATION.md's recorded exit/mechanical state/diagnostic
   (`173:59-173:59: inval…` truncation) exactly. Line 173 col 59 is the module
   directive's export-list `[` — the same rejection class as the locked fixture
   itself (HARNESS.md baseline `:1:33-1:33: invalid character '['`). No dune
   build or make was run (ask forbids); the existing binary ran as-is.
4. Corpus-library verification (read-only greps in the pinned repo):
   - `plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs:70-76`
     — `from a … [a,+∞]` (inclusive lower bound); `:78-82` — `lessThan a … [-∞,a)`
     (exclusive upper).
   - `plutus-tx-constraints/src/Ledger/Tx/Constraints/OnChain/V2.hs:82-83` —
     `MustValidateInTimeRange interval -> … toPlutusInterval interval \`contains\` txInfoValidRange`.
   - `grep -rn 'proposalExpired|valuePreserved|valuePaid' plutus-use-cases/src` —
     outside MultiSigStateMachine.hs only the library name `valuePaidTo` matches
     (different imported function); the three local helpers occur only at their
     definitions (167-171, 181-186, 188-192). `mustBeSignedBy` occurs exactly
     once in the file: line 207.
5. Precedent/status checks: review-log.jsonl (`corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`)
   — CU-123/135/138 cardalog ACCEPT (w2-r2), CU-144 ACCEPT (w1-r1), CU-137
   ACCEPT (w3-r1), CU-149 ACCEPT (w2-r1); CU-142 cardalog has **no** entry
   (same-wave W4, authored-unreviewed — see finding I-1). coverage.jsonl row for
   this unit: lane `w4-cu-0145-cardalog`, state `authored-pending-review`,
   reviewer `queued`, parse_state `parse-rejected-route-prelock`, same sha256
   and same truncated first diagnostic — all consistent with the artifact header.
6. Style authorities read: sections/cardalog.md (CLG-01..CLG-19),
   test/family/locked_fc01/family_vesting_claim.clog (full, 20 lines),
   examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog and
   FC06-htlc-hashlock/cardalog/dispatch.clog (full), accepted W2 artifact
   CU-138 .clog (header + body), CU-135/CU-142 module lines, and
   PHASE8-DESIGN-ACTIONS.html grepped for LD-D3 directive forms
   (`predicate(...)`/`argument(...)`/`determinism(...)` present verbatim;
   `integer` appears as a type in the authority text).

## Class 1 — Fidelity (blocking): PASS

- All four source transition legs are present as four policy clauses, each
  matching its source state: ProposePayment from `multisig_state_holding`
  (source 197-204, Holding = Constr 0); AddSignature/Cancel/Pay from
  `multisig_state_collecting(...)` (Constr 1). Catch-all `_ -> Nothing` (source
  238) = no clause = ordinary clause failure.
- Constructor-index fidelity verified against the source read:
  Payment = Constr 0 [amount, recipient, deadline] (71-78, 277); MSState
  Holding/CollectingSignatures/Finished = 0/1/2 (95-102, 279); Input
  ProposePayment/AddSignature/Cancel/Pay = 0/1/2/3 (114-127, 282).
- The one materially expressible policy decision — the Cancel fence — is
  decision-exact: `mustValidateInTimeRange (ValidityInterval.from deadline)`
  (source 215) is [deadline,+∞) (ValidityInterval.hs:70-76), checked on-chain as
  containment of the tx validity range (OnChain/V2.hs:82-83), which reduces to
  tx closed lower bound ≥ deadline — spelled `tx_validity_start(TxInfo, From),
  From >= Deadline` (artifact .clog:306-307), the fixture's own form
  (family_vesting_claim.clog:19-20). Matches the accepted CU-138 r2 reasoning
  for the same helper family.
- Pay's fence correctly characterized as an UPPER bound (`lessThan` =
  [-∞,a), ValidityInterval.hs:78-82) and carried, not approximated with the
  lower-bound view (.clog:100-104) — the exact discipline CU-138 r1 was revised
  for; no `>=`-substitution fail-open here.
- Every inexpressible check is carried by a named clauseless carrier traceable
  to source lines: proposal_within_locked_value (isValidProposal 164-165),
  signature_addition_authorised (153-155, 158-159, 206-207),
  collecting_state_relocked (217-221), proposal_acceptance_count_met (176-179),
  pay_settlement_honoured (225-235). No silent simplification found.
- Purpose spending, not swapped: the source's only on-chain script is the V2
  typed SM spending validator (248-255). Off-chain PAB halves and the three
  genuinely vestigial helpers (grep-verified uncalled) are disclosed, not
  silently dropped. Params non-relocation recorded with a sound trust-model
  reason (datum is proposer-written; CLG-19.3), consistent with accepted CU-144.

## Class 2 — Surface legality (blocking): PASS

- Directive skeleton is the fixture's (CLG-02), with `traversal_bound/2`
  omitted — justified: no tx_signer/2 goal exists (mustBeSignedBy only at 207,
  key is redeemer payload), and LD-D2 makes an unused bound a located error.
- LD-D3 `predicate/argument/determinism` directives: authority-sanctioned
  supplemental forms (present verbatim in PHASE8-DESIGN-ACTIONS.html); types
  `integer`/`tx_info` precedented (authority text; accepted CU-138 uses
  `argument(redeem_tag/1, 1, integer, in)`).
- Tag facts + `selected_*/1` over `tx_redeemer_constr/1`: FC05/FC06-attested
  idiom (read side-by-side; identical shape).
- Clause heads use the fixture's `script_context(TxInfo, _Redeemer,
  spending_script(_TxOutRef, just(...)))` deep pattern (CLG-04); datum
  constructors come from the lane-declared `multisig_state_v1` — the recorded
  CLG-15 product-schema-module pending-route posture, not invented syntax.
- No `->`/`;`/`!`/negation/aggregates/`now`-style clock reads; percent comments
  only (whole file read); one module per file; no cross-language leakage, no
  pseudo-imports, no embedded UPLC (A7). Route behavior judged by sanction, not
  acceptance: the 173:59 rejection is locked-surface evidence (A6), not a defect.

## Class 3 — Idiomaticity (quality): PASS (one non-blocking observation)

Reads like the canonical dispatch pattern + the accepted CU-138 carrier framing:
policy-descriptive names (`multisig_state_machine_spend`, `selected_*`,
`*_tag`), fixture layout, named ignores (CLG-05), net-relation sentence present
(CLG-17, "stronger than the source" — correct for all-legs fail-closed).

- **I-1 (non-blocking, citation hygiene):** precedent citations repeatedly lean
  on CU-142 ("the CU-138/CU-142 record", "the CU-142 carrier framing",
  "CU-142's game_state_v1", .clog:47-49, 111, 134, 143) and CU-141-adjacent
  same-wave W4 siblings, which are authored-but-unreviewed (no review-log
  entry), unlike the accepted CU-123/135/138/144/137 anchors also cited. Each
  substantive norm independently stands on an accepted precedent or authority
  text (verified: CU-142's `game_state_v1` module line exists as claimed; the
  carrier framing exists in accepted CU-138; the no-call-site posture in
  accepted CU-137/CU-019), so this is a note for the controller's precedent
  bookkeeping, not a deviation from accepted precedent and not a revise item.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited true: both sha256s, all ~40 source line citations
(checked against the full read), Constr orders, fence polarity
(library-verified), upper-bound characterization, vestigial-helper non-use
(grep), mustBeSignedBy-once (grep), no-tx_signer-goal (follows), lane id
(coverage.jsonl), diagnostic text (reproduced byte-for-byte up to their
truncation). LIMITATIONS.md cardalog section records every gap and states the
net acceptance relation per CLG-17; no overstated fidelity, no fabricated
verification data. "Lane ran no builds/parsers — controller verifies" is
consistent with VERIFICATION.md recording the controller-run gate.

## Class 5 — License/provenance (blocking): PASS

Header block complete (unit id, CC-0145, repo, pin dbafa0f…, path, source
sha256 verified, Apache-2.0, base commit 2c2700d…, date 2026-09-28, lane
w4-cu-0145-cardalog matching coverage.jsonl). Apache-2.0 is permissive (A8
clean). Reviewer field `queued` is correct for a first-round artifact
(CLG-19.1).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md cardalog records command/exit/mechanical state/first diagnostic
line; reproduced exactly (check 3). Mechanical state parse-rejected-route-prelock
is the correct classification; the rejection span (module export-list `[`) is
the fixture-class rejection, supporting A6.

## A6 determination

a6_confirmed = **true**: every locked-surface form used is
fixture-attested, authority-sanctioned supplemental (LD-D3), or pre-lock
attested pending-route (tx_redeemer_constr/1, lane-declared datum module), and
the parse failure is reproduced and logged. The artifact may be recorded
accepted-pending-route.

## What I did NOT check

- The unit's four sibling-language artifacts (cabol/pascard/adabasic/karda) —
  out of scope for this review; their SOURCE.md rows were not audited beyond
  the cardalog row.
- The controller's "90/90 provenance_ok" count in SOURCE.md (controller claim,
  not per-language testable here).
- Any semantic/checker behavior beyond the parse gate — no locked-surface
  semantic route exists at the base commit; no dune build or make was run (ask
  forbids; the existing `_build/install/default/bin/cardalog` binary was used
  as-is and ran).
- Cross-repo claims beyond plutus-use-cases (e.g., plutus-ledger-api Interval
  internals cited by CU-138 are that artifact's citations, not this one's; this
  artifact's own library claims were verified in the pinned repo).
