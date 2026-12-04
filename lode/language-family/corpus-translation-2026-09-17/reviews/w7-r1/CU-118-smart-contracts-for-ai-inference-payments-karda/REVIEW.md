# REVIEW — W7 round 1 — CU-118-smart-contracts-for-ai-inference-payments × karda

**Verdict: ACCEPT** (accepted-pending-route per A6; a6_confirmed = true)

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md); never the author lane.
- **Date:** 2026-09-30 (review executed 2026-10-02).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-118-smart-contracts-for-ai-inference-payments/CU-118-smart-contracts-for-ai-inference-payments.karda`
  (263 lines; sha256 `473afba9a1a18fdef10e895551230c51f9a9b9e9eee0e25c952083b7b36a3b24`, verified below).
- **Corpus source of record:** `repositories/unboundedmarket/Smart-Contracts-for-AI/85fd9d2bf263/onchain/contract.py`
  (180 lines; sha256 `b11f066ab10c8bf878d0d15db6726811d8a637b9a96a117386cdcf41b42e2017`, verified below),
  read in full. `onchain/utils.py` (23 lines) read in full to pin `after_ext`.

---

## 1. Fidelity (blocking) — PASS

Every policy-bearing literal, branch, operator and state transition of the source traced
in the artifact records or in the karda LIMITATIONS section; no silent simplification found.

Trace (source → artifact/LIMITATIONS):

- Redeemer union (contract.py:8-40; CONSTR_ID 0/1/2, payloads at 16-18 and 37) →
  header lines 26-29; no-carrier gap KRD-15(4) recorded (LIMITATIONS karda bullet 1).
- Purpose pinning `assert isinstance(purpose, Spending)` (contract.py:66) → spending
  stated at the `spendingValidator` call site (LD-K3; artifact :242-245, header :41-45).
  Purpose NOT swapped: source is a single-purpose spending validator, artifact exports
  exactly one spending entry.
- UpdateSubscription (68-73): owner-signature-only check, correctly characterized as
  "the WHOLE check -- no time fence, no pause gate, no value leg" (header :59-67);
  expressible membership leg deliberately not rendered as an accepting guard with the
  no-surrogate reasoning (LIMITATIONS karda bullet 3) — reasoning verified sound (an
  owner-leg guard would admit source-rejected Unlock/PauseResume spends since the
  policy is redeemer-blind).
- UnlockPayment (75-116): model-owner signature (82-85) → signedBy kernel (:163-165);
  not-paused gate (88) → stateIs kernel (:196-198); after_ext fence (91-92) →
  unlockDue kernel spelled `lowerBound>paymentDate` STRICT (see check 4 below — I
  re-derived the strictness from utils.py myself; correct KRD-16 helper pinning,
  correctly distinguished from opshin's inclusive `contains` family); retention floor
  `output_amount > input_amount - payment_amount` strict >, operand order preserved
  (95-100) → minReturned kernel (:185-187) with the subtraction recorded as relocated
  (KRD-15(5), CU-105/CU-164 record); redeemer-carried indices (78-79) and the value
  walk with empty-name/0 defaults (55-56) recorded as unspellable (KRD-15(5)).
- Source-side no-op preserved, not repaired: UnlockPayment computes new_payment_date
  (103) and new_subscription_datum (106-115) and resolves output_datum (116) but the
  source asserts NOTHING with them — I verified lines 102-116 contain no assert. The
  artifact carries no datum-equality leg in that arm and records it as "a recorded
  source-side no-op, not a dropped check" (header :91-96; LIMITATIONS karda bullet 8).
  Faithful as-found translation; not a fabrication and not a dropped check.
- PauseResumeSubscription (118-175): model-owner signature (121-124) → signedBy;
  positional inputs[0]/outputs[0] pair (127-128) recorded with the source's own
  single-script-input assumption; current_time = validity lower bound (131) recorded;
  pause branch not-already-paused (135), expected datum is_paused=True /
  pause_start_time=current_time (137-146); resume branch is-paused (149),
  pause_duration = current_time - pause_start_time (152), extended date (155),
  reset is_paused=False / pause_start_time=0 (157-166); output datum equality
  (169-170) → fieldEquals per-field cores (CU-045 fieldUnchanged note; full-record
  equality unspellable, recorded); funds equality input_amount == output_amount
  (173-175) → fundsUnchanged kernel (:205-207). All arithmetic recorded as relocated.
- Fallback `assert False, "Invalid Redeemer"` (178-179) → represented by the dispatch
  note (LIMITATIONS karda bullet 12); all ten assert message strings (73, 85, 88, 100,
  124, 135, 149, 170, 175, 179) travel as commentary (header :37-39) — I verified each
  cited line carries the cited message.
- Datum (44-52, 8 fields in order) → SubscriptionDatumV1.SubscriptionDatum constrType
  tag 0 with the eight source fields (header :128-144); tag 0 is opshin's default for
  this standalone dataclass (no CONSTR_ID override in the source).
- Posture: fail-closed (KRD-17(b)) with a correct net-acceptance-relation sentence
  ("strictly stronger than the source, rejecting every spend") in both header (:250-258)
  and LIMITATIONS. The soundness argument (no redeemer-blind accepting subset exists;
  both model-owner arms are load-bearing fund movers, so fail-open barred) is sound and
  matches the accepted CU-142/CU-149/CU-164 posture.

## 2. Surface legality (blocking) — PASS

Every code form sanctioned by the locked fixture / Phase 8 authority / style guide.
The complete code surface (19 non-comment lines, extracted by
`grep -vE '^\s*/|^$'`) is:

- `imports:`PlutusV3`SubscriptionDatumV1;` — fixture :2 form (`imports:`PlutusV3`VestingDatumV1;`).
- Six helper kernels `name:{[params] binding:expr; result };` using only membership
  (`(who) in signatories`, parenthesized left operand exactly as fixture :4) and
  comparisons (`>`, `=`) — all on the KRD-15 preamble sanction list ("q
  bindings/lambdas/application, symbol-key lookup and index-at-depth, membership,
  comparisons, …"). Bare-name lambda results match the ACCEPTED CU-162 form
  (`minValueHolds:{[actual;expecteds] allHolds:…; allHolds };`, CU-162 .karda:133-135).
- `subscriptionLogic:{[tx;datum] … 0b };` — fixture lambda shape; `0b` Boolean atom
  (authority lines 936-940); policy purity trivially satisfied (KRD-04: touches only
  checked values — it touches none).
- `compiledValidator:PlutusV3.spendingValidator[ SubscriptionDatumV1.SubscriptionDatum; subscriptionLogic ];`
  — fixture :10-13 shape.
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` — fixture :16 form
  (KRD-05).

No invented syntax, no dossier algebra (KRD-13), no pre-lock forms — mechanical scan
found 0 occurrences of `%`-comments, `on Tag`, `plutus: v3`, `ctx: ScriptContext`
(grep, check 11); no cross-language leakage. Datum module imported, never redeclared
inline (KRD-14); the frozen extension list (authority lines 1266-1270, verified read)
is respected. KRD-01 one-layer law kept (uniform locked layer; export is the file's
last form).

A6 basis: the route's rejection is the expected pre-lock behavior (the locked fixture
itself fails the same route — style-guide verification note), reproduced and logged
(check 7); every rejected form is sanctioned as above.

## 3. Idiomaticity (quality) — PASS (two non-blocking observations)

- Naming per KRD-11 (lowerCamelCase functions `signedBy`…`fieldEquals`,
  `subscriptionLogic`, `compiledValidator`; short lowercase leg bindings `present`,
  `due`, `ok`, `same`). Comments per KRD-02 (slash, line-start or after whitespace;
  the in-lambda comment lines follow the accepted CU-164/142/149 pattern). Skeleton
  order per KRD-03 (imports → bindings → policy → combinator → export).
- The kernel-record + exported-entry composition matches the accepted multi-lambda
  convention (CU-060/CU-085/CU-087/CU-088/CU-162/CU-166/CU-229 all
  accepted-pending-route with 2-8 helper lambdas; verified via coverage.jsonl +
  CU-162 source read).
- **Observation O-1 (citation precision, no rewrite demanded):** the header cites
  "the CU-165 wave convention; the CU-083 device" (header :149-150) for the kernel
  device, but CU-165 karda and CU-083 karda are same-wave W7 artifacts still queued
  (coverage.jsonl: both `authored-pending-review`), not accepted precedent. The
  device itself is idiomatic on accepted carriers (CU-162:133-135 etc.), so the
  construct stands; a future revision could cite the accepted carriers. CU-165's own
  header disclosed this composition's novelty; CU-118's citation reads as if the
  convention were already established. Recorded here, not a REVISE trigger.
- **Observation O-2 (cosmetic):** `fieldEquals:{[expected;actual]` puts expected on
  the left where contract.py:170 writes `output_datum == new_subscription_datum`
  (actual on the left); CU-165's fieldUnchanged kept output-on-left. Equality is
  commutative; zero policy effect. No correction required.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md (karda) audited; none overstated,
none fabricated:

- "shasum -a 256 matched b11f066a…e2017 exactly" — reproduced by me (check 2). ✓
- "the pinned tree's own LICENSE is verbatim GPL-3.0" — verified: LICENSE:1-2 reads
  "GNU GENERAL PUBLIC LICENSE / Version 3, 29 June 2007" (check 5). ✓
- "named identically to the unit's AdaBasic sibling, .abas:101" — verified:
  `USES SubscriptionDatumV1` at .abas:101 (check 6). ✓
- after_ext STRICT (utils.py:17-22; equal-and-closed compares 0 = False at 3-15;
  every finite arm reduces to F > next_payment_date on the effective lower bound) —
  re-derived by me from utils.py source (check 4): `after_ext` returns
  `compare_upper_lower_bound(UpperBoundPOSIXTime(b, TrueData()), a.lower_bound) == 1`;
  closed-equal → 0 → False; open lower bound t behaves as t+1. The artifact's claim
  is exact, and its explicit distinction from opshin's inclusive `contains` family is
  the correct KRD-16 helper-pinned reading. ✓
- All ~30 source line citations spot-checked against contract.py (arm boundaries,
  payload lines, all ten assert-message lines) — all correct. ✓
- "No route check run (the ask forbids running the compiler)" by the lane vs
  VERIFICATION.md's recorded gate: consistent — VERIFICATION.md is the controller's
  mechanical record (coverage.jsonl carries the same exit/diagnostic, gate_verdict
  OK), and I reproduced it independently (check 7). No fake verification data. ✓
- Net-relation claim "rejects every spend … never weaker" is sound: the source's
  line-66 Spending assert already rejects all non-spending invocations, so the
  artifact's empty accept set is a strict subset of the source's. ✓
- LIMITATIONS karda section exists, states the net acceptance relation (KRD-17
  requirement), and its 14 bullets each trace to a real source line. ✓

## 5. License / provenance (blocking) — PASS

Header carries all A1 fields, values matching the ask exactly: unit-id, corpus-row
CC-0118, repo, commit 85fd9d2bf…, path onchain/contract.py, source sha256
b11f066a…2017 (hash-verified), license GPL-3.0, purpose spending, base-commit
2c2700dcc…, date 2026-09-30, lane `w7-cu-0118-karda` (matches coverage.jsonl lane;
KRD-19(2) unit-based id), reviewer `queued (…)` — correct for a first-round artifact
per the rubric (queued-plus-reviewer-id is only for artifacts already through an
earlier round). GPL-3.0 disclosure: the header's license caveat records the user's
2026-09-30 ruling verbatim and the pinned LICENSE fact (both verified); per the W7
law I judged the disclosure, not the settled license question. A8 satisfied.

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the karda gate: command (`karda check` via
`_build/install/default/bin/karda` snapshot copy), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic `karda syntax line 1, column 1-line
1, column 1: unexpected character`. I reproduced it myself (check 7): identical exit
and identical diagnostic. This is the expected pre-lock route rejection of
locked-surface forms (style-guide verification note: the locked fixture itself fails
the same route), i.e. evidence, not a defect.

**A6 determination: a6_confirmed = true** — every locked-surface form the artifact
uses is authority-sanctioned (section 2) AND the parse failure is reproduced and
logged (VERIFICATION.md + check 7). The artifact is accepted-pending-route.

---

## Checks run (all executed during this review)

1. `shasum -a 256` on the artifact → `473afba9a1a18fdef10e895551230c51f9a9b9e9eee0e25c952083b7b36a3b24` (matches ask).
2. `shasum -a 256` on the corpus source → `b11f066ab10c8bf878d0d15db6726811d8a637b9a96a117386cdcf41b42e2017` (matches ask/corpus row).
3. Full read of `onchain/contract.py` (180 lines) + line-citation audit of all arm/payload/assert-message references.
4. Full read of `onchain/utils.py` (23 lines); manual derivation of `after_ext` strictness (closed-equal → False; open bound → +1 tick ⇒ `F > t`).
5. Pinned-tree LICENSE read: GPL-3.0 verbatim (LICENSE:1-2).
6. `.abas:101` read: `USES SubscriptionDatumV1` ✓.
7. `_build/install/default/bin/karda check <artifact>` from `/Users/angerman/Projects/zw3rk/cabol` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (exact VERIFICATION.md match).
8. Locked fixture `test/family/locked_fc01/family_vesting_claim.karda` read; every artifact code form compared against fixture :2-16.
9. Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` cited ranges read (sha256 `454ed2ab…f9bf4` matches style guide): fixture-normative statement, LD-K3 (893-902), require/0b semantics (936-940), constrType + attested PubKeyHash/POSIXTime spellings (947-959), `tx[`validity;`from]` effective bound (977-981), frozen extension list (1266-1270).
10. coverage.jsonl status check of every cited precedent: ACCEPTED — CU-164 (W1 r2), CU-033/094/105/106/149 (W2), CU-142 (W4), CU-112 (pilot); QUEUED same-wave — CU-045/062/083/161/165 (basis of observation O-1). Multi-lambda convention breadth: accepted carriers CU-060/085/087/088/162/166/229.
11. Mechanical file checks: 0 tabs, 0 trailing whitespace, 0 non-ASCII bytes, 0 pre-lock forms (`%`/`on Tag`/`plutus: v3`/`ctx:`), 263 lines.

## What I did NOT check

- The unit's four sibling-language artifacts (cabol/pascard/adabasic/cardalog) — out of
  scope for this per-artifact verdict. Note for the controller's unit-level
  reconciliation (per the W7 ask, a reconciliation item, not a per-cell defect): the
  cardalog sibling accepts the owner-signed UpdateSubscription class while this karda
  artifact rejects every spend — a disclosed posture divergence inside one unit.
- Whether `SubscriptionDatumV1` resolves in an installed module set — no builds
  permitted; per the accepted campaign stand-in convention (CU-142 GameStateV1,
  CU-149 AuctionStateV1, CU-164 VestingDatumV1 identical posture) this is a recorded
  gap, not a defect, and the artifact declares it as such.
- SOURCE.md's "5/5 provenance_ok" beyond the karda cell (the karda-relevant fact — the
  source hash — is verified true).
- Corpus repo code outside the source of record (offchain/, tests/) — not policy-bearing
  for this review.
- No dune/make builds were run (ask prohibition); the check in check 7 used the
  pre-existing `_build/install/default/bin/karda` binary, which existed and ran.

## Findings summary

- Zero blocking findings across all six rubric classes.
- O-1 (non-blocking, idiomaticity/citation precision): kernel-device precedent cited to
  same-wave queued siblings (CU-165/CU-083) rather than accepted carriers
  (CU-162/CU-088 et al.).
- O-2 (non-blocking, cosmetic): fieldEquals operand order mirrors expectation rather
  than the source's actual==expected left-to-right order; commutative, no effect.

**Verdict: ACCEPT** — record as accepted-pending-route (a6_confirmed).
