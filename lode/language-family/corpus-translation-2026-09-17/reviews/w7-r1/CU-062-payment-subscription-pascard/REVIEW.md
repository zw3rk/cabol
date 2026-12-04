# REVIEW — CU-062-payment-subscription x pascard (W7 r1)

**Verdict: ACCEPT** — a6_confirmed: true (route accepts; every form authority-sanctioned; gate reproduced)

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), dated
  2026-09-30 review window (session 2026-10-02). Reviewer is not the author lane.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Artifact on disk matches
  HEAD 0851e64b7 and coverage row 672 (sha256 below).
- **Bias control:** translator self-report neither requested nor reconstructed; SOURCE.md /
  LIMITATIONS.md / VERIFICATION.md audited as controller-assembled claims, none credited as
  proof — every testable claim below was re-executed or re-read against the pinned tree.

## Digests (independently computed this session)

- Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.pascard`
  = `9683c8ae8b26b19544e9748ea58c672869be1dd8db549f93326235c758596647` — matches the ask and
  coverage.jsonl row 672 `artifact_sha256`.
- Corpus source `repositories/Anastasia-Labs/payment-subscription/b3bbba982d20/validators/payment-multi-validator.ak`
  = `af07f756dcfe0f4ff3714eb3175421bcc70d40c27af49e71ad42dd031aacdd15` — matches the ask and
  units.jsonl `source_sha256`. Source read IN FULL this session (149 lines), plus the full
  policy tree: `lib/payment-subscription/payment-multi-validator/validation.ak` (687 lines),
  `payment-multi-validator/utils.ak` (103), `common/types.ak` (125), `common/utils.ak` (18),
  and `.corpus-provenance.json` / `aiken.toml`.

## Class 1 — Fidelity (blocking): PASS

Subject: the spend arm of the dual-purpose Aiken multi-validator (`payment-multi-validator.ak:48-144`,
redeemers Extend/MerchantWithdraw/Unsubscribe/SubscriberWithdraw), mint arm
(`:14-46`, InitSubscripton [sic, `types.ak:57`] / TerminateSubscription) left unmapped.
Purpose preserved (`purpose spending`), drop disclosed in header AND LIMITATIONS — the
PAS-20 subject disclosure, judged as disclosure per the ask; the unit-level subject split
(cabol=mint, pascard/adabasic=spend, karda/cardalog=both) is a controller reconciliation
item, flagged by the lane itself ("the controller should reconcile with sibling-language
lanes per PAS-20"), not a per-cell defect.

Branch-by-branch census of the pinned policy logic, every leg recorded, none silently
simplified:

- Extend (`validation.ak:223-312`): own-ref/credential `:241-243` ✓, service-token `:253-258` ✓,
  is_active gate `:245-259` + `types.ak:103` ✓, continuing-output equality `:261-271` ✓,
  fee fold `:50-93` ✓, extension datum `utils.ak:44-103` ✓, Penalty→False `:310` ✓.
- MerchantWithdraw (`:315-480`): owner token `:378-385` ✓, installments drop `:415-423` ✓,
  `claimable_at < current_time` fence `:425-434` (expect at `:431`) ✓, value removal
  `:435-436` ✓, Penalty arm `:451-478` with burn == −1 `:467-468` ✓.
- Unsubscribe (`:483-604`): subscriber token `:507-514` ✓, payment token `:524-525` ✓,
  service token `:527-540` ✓, fork `original_subscription_end <= current_time` `:551-555`
  ✓, exact burn `[("subscription", -1)]` `:556-559` ✓, penalty output `:568-600` ✓,
  Penalty→False `:602` ✓.
- SubscriberWithdraw (`:607-686`): inactive gate `:673` ✓, burn `:675-676` ✓.
- Mint arm census `:96-211` / `:214-220` incl. token quantities `:130-146`, schedule
  `utils.ak:3-42`, value fold `:167-197`, mint check `:199-200` ✓.
- Params `service_policy_id`/`account_policy_id` (`payment-multi-validator.ak:13`) dropped and
  recorded, not fabricated — datum relocation impossible (PAS-04 field types are
  PaymentKeyHash/Integer only) and consumers all die with the branches ✓.
- Redeemer ABI preserved exactly: `type SpendAction = (Extend, MerchantWithdraw,
  Unsubscribe, SubscriberWithdraw)` matches `types.ak:65-90` declaration order →
  Constr 0..3 unshifted, no constructor dropped (PAS-18) ✓.
- Datum ABI gap + missing-datum rejection at `:54` recorded ✓; `payment_tokenname`
  "subscription" (`validation.ak:22`) recorded, not invented ✓.
- Posture: PAS-19(b) fail-closed on all four branches via `require Context.Tx.SignedBy(nobody)`
  with the 56-zero const — verified 56 chars (`awk|wc -c` = 56). Source truly has no signer
  anywhere (full read of `validation.ak`: authorization is entirely `quantity_of == 1` token
  possession). Net-relation sentence present and correct ("strictly stronger… accepts
  nothing") — the one expressible fence (Unsubscribe `StartsAtOrAfter`) deliberately not
  rendered, with recorded reasoning; on a fail-closed branch it would change no acceptance
  decision. The same mechanism and the same "redeemer outside the declared constructors
  matches no branch and rejects" claim exist in accepted precedent CU-157
  (`.pascard:113-115, 141-144`).

## Class 2 — Surface legality (blocking): PASS

PAS-17 shell 2 exactly: `program PaymentSubscription;` / `params Context` / `purpose spending`
/ `const` / `type` / `begin … end.` — byte-for-byte the CU-019 (`.pascard:37-41`) / CU-157
(`:133-138`) accepted shape. Every form sanction-verified against the route register:
enum decl FC05:13, case-of FC05:15-26 (branch punctuation exact: `end;`×3, bare final `end`,
bare case `end`, `end.`), `require Context.Tx.SignedBy(<const>);` FC01:8, bare `accept`
FC01:10, typed const CU-019:40. No invented syntax, no Aiken/PlutusTx leakage (`when is`,
`expect`, `let`, `fail` appear only inside the comment as prose), no `otherwise` branch
(PAS-06), no foreign comment forms (grep `--|#|///` = 0), exactly one `program`, comment
mechanically intact (1× `(**`, 1× `*)`). Since the route register parses at the base commit,
exit 0 is the expected mechanical state for this shell — judged by sanction, not route
acceptance (ask's A3 rule), and every form is sanctioned.

## Class 3 — Idiomaticity (quality): PASS (no findings)

Reads as the FC05/CU-157 canonical shape: `SpendAction` follows the `<Noun>Action` enum
idiom (FC05 `RecoveryAction`, FC06 `HashlockAction`, CU-157 `YieldFarmAction`) with source
constructor spellings kept; program name derived from the unit slug (PAS-14); lowercase
typed const `nobody`; one require per line, final bare accept. Four identical fail-closed
branches are the posture law's mechanism, not a style defect (CU-157 AddRewards precedent).

Non-blocking observation (not a finding, justification recorded): prior-wave accepted
artifacts carry the 12-key provenance block at the comment END (CU-103:120-131,
CU-157:119-130); this W7 artifact carries it at the TOP — the disclosed controller r1-gate
fix, applied uniformly (23/27 W7 pascard artifacts now top-placed, identical canonical key
order), recorded in VERIFICATION.md, coverage `controller_fix`, and commit 0851e64b7's
message. Per the ask's precedent law, a deviation WITH recorded justification is not a
finding.

## Class 4 — Honesty (blocking): PASS

Every testable claim held under independent re-execution: all ~35 source line citations in
header/LIMITATIONS checked against the pinned tree (all accurate, spot-listed in Class 1);
"source has no key signers" verified by full read; `license_files: []` verified in
`.corpus-provenance.json` and no root LICENSE file exists (disclosure accurate); `aiken.toml`
self-declares Apache-2.0; parse state (exit 0, `name: PaymentSubscription`) reproduced
exactly; "InitSubscripton (sic)" spelling preserved in citations (`types.ak:57`); the
expressible-fence non-rendering and the subject choice are recorded decisions with stated
reasoning, not silences; net acceptance relation stated honestly in the fail-stronger
direction. No overstated fidelity, no missing limitation found.

## Class 5 — License/provenance (blocking): PASS

All 12 header fields present at the comment top in the W7 canonical order (identical order
verified in CU-043/CU-044): unit-id, corpus-row, source-repo, source-commit, source-path,
source-sha256, license, purpose, base-commit, date, lane, reviewer — every value verified
against units.jsonl (CC-0062 row: commit/path/repo/sha256/license/title/unit_id all match).
`reviewer: queued` is correct — this is the first review round (r1). Lane id
`w7-cu-0062-pascard` matches coverage.jsonl row 672 and the wave convention. License
Apache-2.0 is the user-ruling promotion (settled by the user; disclosed per the ask's W7
caveat in LIMITATIONS with the empty corpus record — disclosure judged complete).

## Class 6 — Parse evidence (blocking): PASS

Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.pascard
name: PaymentSubscription
params: [Context]
body: [case]
EXIT=0
```

Matches VERIFICATION.md (exit 0, parsed-clean, first diagnostic line `name: PaymentSubscription`)
and coverage row 672. No dune build/make was needed or run; the prebuilt binary was current
enough to execute.

## Controller gate fix (disclosed) — audited on final bytes

Single commit 0851e64b7 contains only the post-fix bytes (no pre-fix diff exists in git), so
the fix was audited as final bytes per the ask: (a) the moved 12-key block's values all match
units.jsonl of record; (b) key order matches the W7 canonical order used across the gate's
20 moved artifacts; (c) the prose banner is coherent end-to-end with no truncation or
duplication, terminator `*)` at prose end (line 144), shell untouched; (d) nothing masked —
the gate was re-run by me on the final bytes (exit 0) and the recorded mechanical state is
reproducible. No finding introduced or masked by the edit.

## Checks run

1. `shasum -a 256` artifact + corpus source (+ SOURCE.md/LIMITATIONS.md/VERIFICATION.md) —
   all as above.
2. `_build/install/default/bin/pascard parse <artifact>` — exit 0, `name: PaymentSubscription`.
3. Full reads: rubric, style guide `sections/pascard.md`, locked exemplar
   `test/family/locked_fc01/family_vesting_claim.pascard`, source validator, validation.ak,
   both utils.ak, common/types.ak, common/utils.ak, .corpus-provenance.json, aiken.toml,
   units.jsonl CC-0062 row, coverage.jsonl rows 671-675, VERIFICATION/SOURCE/LIMITATIONS.md.
4. Precedent reads: CU-019 (shell 2), CU-157 (fail-closed mechanism + header/key-block
   position), CU-103 (header position), CU-043/044 (W7 key order); W7 key-block position
   census (23 top / 4 not-top).
5. Mechanical greps: 56-char const literal, `(**`/`*)` counts, foreign comment forms,
   `program` count; git log of the artifact (one commit, post-fix bytes).

## NOT checked

- No dune build / make (forbidden by the ask); the other four languages' gates in
  VERIFICATION.md were not re-run (out of this cell's scope).
- Pre-fix vs post-fix byte diff impossible (no pre-fix bytes in git) — fix audited on final
  bytes only, as the ask directs.
- Corpus row's category/license fields in the master catalogue beyond units.jsonl/coverage
  (campaign ledgers read-only, not re-derived).
- Semantic route behavior beyond the parse gate (no interpreter run; the "unmatched redeemer
  rejects" claim rests on the accepted CU-157 precedent wording, not on execution).
