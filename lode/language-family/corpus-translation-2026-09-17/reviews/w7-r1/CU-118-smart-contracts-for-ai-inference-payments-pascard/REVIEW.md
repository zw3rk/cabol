# REVIEW — CU-118-smart-contracts-for-ai-inference-payments x pascard (W7 r1)

**Verdict: ACCEPT**

- Reviewer identity: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (AGENTS.md), date 2026-09-30.
- Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W7 review round 1
  (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-118-smart-contracts-for-ai-inference-payments/CU-118-smart-contracts-for-ai-inference-payments.pascard`
  (138 lines, sha256 `249669811885936a8ed9b2d0c26c2d924bf95303e425a36e6489f95a5c60082c`,
  verified on disk).
- Source of record: `onchain/contract.py` at unboundedmarket/Smart-Contracts-for-AI
  85fd9d2bf2632e517fcfc701291a37e3a7c84bf0, sha256
  `b11f066ab10c8bf878d0d15db6726811d8a637b9a96a117386cdcf41b42e2017`, verified on
  disk; read in full (180 lines) plus the pinned sibling `onchain/utils.py` (23 lines)
  that defines `after_ext`.
- A6: **confirmed** — every form the artifact uses is authority-sanctioned (route
  register: FC00–FC07 forms, PAS-17 shell 2, PAS-21(3) const, PAS-08 signer form),
  and there is no parse failure to reproduce: the artifact parses clean, which is the
  expected route-register behavior per the style-guide parse-gate note. Route accepts,
  so plain ACCEPT (not accepted-pending-route).

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of `contract.py` traced to the artifact or to a
recorded gap. I read the source in full and checked each item:

- **Purpose pinning** — source `assert isinstance(purpose, Spending)`
  (contract.py:66) → artifact `purpose spending` (.pascard:112); header :15-19
  records the pinning. Not swapped.
- **Redeemer ABI** — source CONSTR_IDs UnlockPayment=0 (contract.py:14),
  UpdateSubscription=1 (:27), PauseResumeSubscription=2 (:36) → artifact enum
  `(UnlockPayment, UpdateSubscription, PauseResumeSubscription)` (.pascard:122):
  no shift, no drop (PAS-18). All three branches kept in wire order.
- **Datum** — source 8 fields (contract.py:44-52) → artifact 6
  (.pascard:114-121): owner_pubkeyhash, model_owner_pubkeyhash,
  next_payment_date, payment_intervall (source's double-l spelling kept
  verbatim), payment_amount, pause_start_time. Dropped: payment_token (source
  position 6) and is_paused (position 7) — both recorded in header :43-52 and
  LIMITATIONS pascard :24 with rule citations (PAS-15(10)/(12); evidenced field
  types PaymentKeyHash/Integer only — verified against PAS-04). The
  pause_start_time positional shift 8→6 disclosed (header :50-52) — I verified
  the positions against the source field list. next_payment_date /
  pause_start_time as Integer — the accepted CU-112 precedent
  (`CU-112-...pascard:48-51`, `deadline: Integer` from an opshin
  FinitePOSIXTime source) confirms the convention.
- **UpdateSubscription** (contract.py:68-73) — the source policy is exactly the
  owner-signature assert and nothing else (verified by my own read: lines 71-73
  are the branch's only check) → artifact `require
  Context.Tx.SignedBy(Datum.owner_pubkeyhash);` (.pascard:130). Exact.
- **UnlockPayment** (contract.py:75-116) — every leg accounted for:
  model-owner signature (:82-85, expressible, deliberately not rendered as an
  accepting guard — disclosed header :91-99, LIMITATIONS :28); not-paused gate
  (:88, reads the dropped Bool field — recorded); due fence `after_ext` (:91-92
  — recorded with the correct strict-spelling analysis, see below); retention
  floor `output_amount > input_amount - payment_amount` (:95-100, arithmetic +
  strict `>`, PAS-15(11) only `>=` evidenced — recorded); rollover datum
  construction (:103-115 — recorded); **source-side no-op verified true**: the
  source computes `new_subscription_datum` and resolves `output_datum`
  (:103-116) but never asserts their equality (unlike PauseResume :170) — I
  confirmed this line-by-line; the artifact records it as a source-side no-op
  rather than inventing or repairing a check (header :82-86, LIMITATIONS :27,
  uncertainties :34). Honest and correct.
- **PauseResumeSubscription** (contract.py:118-175) — signature leg (:121-124,
  same deliberate-non-render disclosure); fork on the redeemer payload Bool
  (:133-166, PAS-15(3)/(5)); `current_time` extraction from the validity lower
  bound (:131); pause-duration/date arithmetic (:152-155); datum
  construction/equality (:137-146, :157-166, :168-170); funds-unchanged
  equality (:172-175) — every leg enumerated with source line numbers in
  header :61-84 and LIMITATIONS :26, all verified at the cited lines.
- **`else: assert False`** (contract.py:178-179) — recorded as case
  exhaustiveness (header :25-27): a redeemer outside the three declared
  constructors matches no branch.
- **after_ext strictness claim verified** — I read the pinned
  `onchain/utils.py` myself: `after_ext(a, b)` returns
  `compare_upper_lower_bound(UpperBoundPOSIXTime(b, TrueData()), a.lower_bound) == 1`
  (utils.py:17-22), and `compare_upper_lower_bound` (utils.py:3-15) returns 0
  when the limits are equal and both bounds closed — so equal-and-closed is
  False, i.e. the helper is the STRICT family. The header's mapping to
  `StartsAfter` (not `StartsAtOrAfter`) per PAS-16 is correct, and correctly
  distinguished from the CU-112 opshin-`contains` inclusive case (CU-112
  renders `StartsAtOrAfter`, .pascard:54).
- **Net acceptance relation** — "strictly stronger" (header :100-106,
  LIMITATIONS :30): UpdateSubscription accepts exactly the source class; the
  two fail-closed branches accept nothing (`SignedBy(nobody)` — 56 hex zeros,
  length verified); artifact-accepts ⊊ source-accepts. Accurate, with the
  qualifier "on the artifact's redeemer ABI" (the datum also differs, 6 vs 8
  fields — disclosed).
- **Posture** — fail-closed per PAS-19(b) with the accepted CU-106 mechanism:
  I verified CU-106 (accepted W2 round 1) renders the identical
  `require Context.Tx.SignedBy(nobody);` fail-closed branch
  (CU-106...pascard:123-125) with the same 56-zero const (:112). Rendering the
  expressible signature legs as the only guards would fail open (admit early /
  paused / unlimited withdrawals) — the CU-062-documented decision, disclosed
  in header :91-99 and LIMITATIONS :28. PAS-19(b) grounds it independently of
  the (same-wave, pending) CU-062 citation.

Non-blocking note (fidelity wording): LIMITATIONS pascard :25 groups the
"due-fence after_ext (contract.py:91-92)" into a sentence ending
"...inexpressible", while :28 of the same section correctly lists the "strict
StartsAfter due-fence" among the "Expressible legs ... deliberately not
rendered as accepting guards". The fence is spellable in isolation (FC06:23
`require Context.Validity.StartsAfter(Datum.deadline);` is evidenced), so :25's
grouping is loose; the accurate classification is present in the same document
and in the header's PAS-16 discussion (:66-72). Material facts are unaffected:
the rendered branch carries `SignedBy(nobody)` and its accept set is empty
either way, and the disclosure exists (twice). Recorded as a wording
observation, not a blocking finding — no policy element is undisclosed and no
claim of fidelity is overstated.

## Class 2 — Surface legality (blocking): PASS

Every construct sanctioned; nothing invented; no cross-language leakage.

- Shell: PAS-17(2) "params before purpose, no era clause" — exact clause order
  `program;`/`params Context`/`purpose spending`/`const`/`type record`/`type
  enum`/`begin` (.pascard:110-123). Const-before-type order matches accepted
  CU-106 (.pascard:109-121) line for line.
- `const nobody: PaymentKeyHash = "<56 hex>";` (.pascard:113) — the PAS-21(3)
  DO form verbatim (CU-019:40); literal length verified = 56, bare lowercase
  hex, typed.
- `type SubscriptionDatum record ... end;` — PAS-04/FC01:3-6 form; field types
  PaymentKeyHash and Integer only.
- `type PaymentRedeemer = (A, B, C);` — PAS-04/FC05:13/FC06:14 form.
- `case Context.Redeemer of` with bare labels, `begin ... end` branches,
  PAS-06 punctuation exact: non-final branches `end;` (:128, :132), final
  branch bare `end` (:136), case bare `end` (:137), program `end.` (:138).
- `require Context.Tx.SignedBy(Datum.owner_pubkeyhash);` / `SignedBy(nobody);`
  — PAS-08 (FC01:8 datum-field form, FC02:5 const form). Bare final `accept`
  per PAS-07.
- No era clause, no `uses`, no if/else, no loops, no arithmetic, no `reject`,
  no PosixTime, no Bool datum fields, no constructor payloads, no foreign
  (Aiken/opshin/PlutusTx) forms — grep of the file confirms only the forms
  above; 0 tabs, 0 trailing whitespace, 0 CR, 0 non-ASCII bytes, final newline
  present.
- Route behavior not used as the legality test (per the ask): the artifact
  parses clean because it is a route-register artifact, which the style-guide
  parse-gate note says is expected — judged by sanction, all forms are
  sanctioned.

## Class 3 — Idiomaticity (quality): PASS

Reads like the canonical FC00–FC07 family and the accepted corpus siblings:
PascalCase program name derived from the unit slug (`SmartContractsForAiInferencePayments`,
matches the parse diagnostic), source-name-preserving PascalCase types
(`SubscriptionDatum`, `PaymentRedeemer`), lowercase snake_case fields matching
the accepted CU-106 convention (`pubkeyhash_alice` there, `owner_pubkeyhash`
here), lowercase const, 2/4-space indentation exactly as FC05/FC06 and CU-106.
No deviation from an accepted precedent without justification: the one same-wave
citation ("CU-106/CU-062 sibling shape: const + datum record + action enum +
case dispatch", header :17-19) is exact for CU-106 (all four elements verified
at CU-106 .pascard:109-127); CU-062 carries three of the four (no datum
record) — the citation is shape-family accurate and CU-106 alone grounds it.

## Class 4 — Honesty (blocking): PASS

Audited every testable SOURCE.md / LIMITATIONS.md / VERIFICATION.md claim:

- VERIFICATION.md pascard (exit 0, parsed-clean, diagnostic `name:
  SmartContractsForAiInferencePayments`) — reproduced exactly by my own run
  (see checks).
- Header/LIMITATIONS source-line citations spot-checked at every cited range
  (66, 68-73, 75-116, 78-79, 82-85, 88, 91-92, 95-100, 103-116, 118-175,
  121-124, 127-128, 131, 133-166, 152-155, 157-170, 172-175, 178-179,
  utils.py:17-22) — all accurate.
- The source-defect claim (dead bindings, no equality assert in UnlockPayment)
  — verified true against the pinned source.
- The after_ext strictness claim — verified true against pinned utils.py.
- The net-relation claim — verified sound (see class 1).
- "Parse gate NOT run per ask" (LIMITATIONS :31) — honest statement of what
  the lane did; the controller's re-gate is separately recorded and matches my
  reproduction.
- The one wording tension (LIMITATIONS :25 vs :28, class 1 note) is an internal
  looseness inside a disclosure that is otherwise explicit and correct — not an
  overstatement of fidelity, not a missing limitation, not fabricated data.

## Class 5 — License / provenance (blocking): PASS

- 12-key header block at the file top (.pascard:2-13) in the canonical order —
  byte-compared against the accepted CU-106 key order: identical sequence
  (unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256,
  license, purpose, base-commit, date, lane, reviewer).
- Values verified one-by-one against the units.jsonl row of record
  (corpus-idiomatic/cardano-2026-08-29/units.jsonl, CU-118 row): unit_id,
  CC-0118, repo, commit 85fd9d2..., path onchain/contract.py, sha256
  b11f066a..., license GPL-3.0, base commit 2c2700d..., date 2026-09-30, lane
  w7-cu-0118-pascard — all match. Purpose spending matches the artifact clause
  and SOURCE.md.
- License disclosure (W7 user-ruling promotion, user settled 2026-09-30 —
  judged as disclosure only, per the ask): license recorded verbatim GPL-3.0 in
  header :8; SOURCE.md carries "License situation: GPLv3 — user license
  exception 2026-09-30"; LIMITATIONS pascard :32-34 discloses the promotion and
  states it is never upgraded or omitted. Disclosure complete.
- Reviewer field `queued (a senior review is pending; you never self-accept)`
  (.pascard:13) — correct for a round-1 artifact (no queued-plus-reviewer-id
  allowed yet); the exact form matches accepted CU-106:13.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md pascard section records the mechanical gate: command via
_build/install/default/bin/pascard, exit 0, mechanical state parsed-clean
(controller re-gate 2026-09-30), first diagnostic `name:
SmartContractsForAiInferencePayments`. I reproduced it (command below): exit 0,
first line identical. Nothing unlogged.

## Controller gate-fix audit (disclosed header move)

The disclosure says the 12-key block was moved to the file top in canonical
order with the terminator relocated to the prose end. Independently verified on
the final bytes: `(**` at line 1, keys at :2-13, prose :15-106, `*)` at :108,
program at :110 — a well-formed single leading block comment per PAS-02, keys
first (matching accepted CU-106 layout), no severed sentences at either seam,
and the parse-relevant region (:110-138) is necessarily untouched by a
comment-only rearrangement. The coverage.jsonl row's `controller_fix` field
records the same edit and its `artifact_sha256` (2496698...) matches the
on-disk digest (re-taken post-fix, as disclosed). All 12 key values match
units.jsonl of record. I could not diff against the pre-fix bytes (not
available to me); within what is checkable, the fix preserved the lane's
expressed records, and I found no finding introduced or masked by it.

## Checks run (all executed in this review session)

1. `shasum -a 256` on the pinned source and the artifact — both match the ask
   and units.jsonl (b11f066a... / 2496698...).
2. `_build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-118-smart-contracts-for-ai-inference-payments/CU-118-smart-contracts-for-ai-inference-payments.pascard`
   (from /Users/angerman/Projects/zw3rk/cabol) → output:
   `name: SmartContractsForAiInferencePayments` / `params: [Context]` /
   `body: [case]`, **exit 0**.
3. Full reads: contract.py (180 lines), utils.py (23 lines), the artifact (138
   lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md,
   sections/pascard.md.
4. units.jsonl CU-118 row pulled; header values compared key-by-key.
5. coverage.jsonl pascard row pulled (state authored-pending-review, digest,
   parse_exit 0, controller_fix).
6. Precedent checks: CU-106 (accepted W2 r1) shell/const/case-fail-closed
   mechanism/key order; CU-112 (accepted) Integer deadline + StartsAtOrAfter;
   CU-019 (accepted) cited in PAS-17/21; CU-062 (same-wave, pending — treated
   as sibling context, not accepted precedent).
7. Const literal length = 56 hex chars.
8. Hygiene: 0 tabs, 0 trailing whitespace, 0 CR, 0 non-ASCII, final newline.
9. after_ext strictness derived from pinned utils.py:3-22.
10. Companion digests for SHA256SUMS.

## What I did NOT check

- No diff against the pre-controller-fix bytes (snapshot not available to me);
  the fix was audited on final bytes plus ledger consistency only.
- The other four language routes of this unit (cabol/adabasic/karda/cardalog)
  — out of scope for this cell.
- No compilation/execution beyond the `parse` gate (dune build / make barred
  by the ask; route semantics beyond parse are not the legality test).
- The lane's authoring-time acts (bias control: self-report neither requested
  nor reconstructed; controller-assembled companions audited instead).
- Unit-level posture reconciliation across the unit's five languages (karda
  rejects every spend including UpdateSubscription because no redeemer
  dispatch exists on that surface — KRD-15(4), disclosed in its LIMITATIONS —
  while pascard/adabasic/cardalog keep the owner-signed UpdateSubscription
  class): per the ask this is a controller reconciliation item, not a per-cell
  defect; noted here for the controller.

## Verdict

ACCEPT. Zero blocking findings across the six rubric classes; one non-blocking
wording observation recorded (LIMITATIONS pascard :25 vs :28 on the
due-fence's expressible/inexpressible classification — the correct statement
is present at :28 and the rendered policy is invariant). a6_confirmed: true
(all forms authority-sanctioned; parse clean and reproduced). Since the route
accepts, this is a plain ACCEPT (not accepted-pending-route).
