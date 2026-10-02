# REVIEW — CU-062-payment-subscription x cabol (W7 L-5 escalation confirmation)

- **Verdict: ACCEPT** — the controller-applied fix for r2 finding F-R2-1 is verified
  correct and complete on the final bytes; no new defect introduced.
- **a6_confirmed: true** (the locked-surface rejection was reproduced by this reviewer:
  exit 1, first diagnostic at 252:36 on `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — the
  A6 evidence, not a defect).
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — fourth-substitution review provider per CLAUDE.md; date 2026-10-02;
  campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; task W7 L-5 escalation
  confirmation (W4 CU-130-karda precedent).
- Artifact (final bytes):
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.cabol`
  (sha256 `4d3afc7fa8824bee841068b133a8d46d704a5640247666e69df88de79d724b59`,
  recomputed by this reviewer with `shasum -a 256`; 456 lines; = commit 6d6014306 =
  coverage.jsonl row 671's `artifact_sha256`).
- R2 dossier under review:
  `reviews/w7-r2/CU-062-payment-subscription-cabol/REVIEW.md` (finding F-R2-1,
  r2-reviewed bytes sha256 `5a4ead792f52d322da60e2230c178788248397a46ecf2314a48f99d34ef13573`
  = commit 0a6db8879, re-derived by this reviewer via `git show`).
- Pinned source: `validators/payment-multi-validator.ak` @ Anastasia-Labs/payment-subscription
  b3bbba982d20610189c58cdddd39ef6e3554ee47 (sha256
  `af07f756dcfe0f4ff3714eb3175421bcc70d40c27af49e71ad42dd031aacdd15`, recomputed by
  this reviewer from
  `cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/payment-subscription/b3bbba982d20/`,
  read-only) plus the same-commit `lib/payment-subscription/payment-multi-validator/validation.ak`.

---

## 1. The fix is present exactly as described and complete

`git diff 0a6db8879 6d6014306` over the unit's four files shows **exactly one hunk**,
comment-only, in the artifact banner — nothing else in the unit changed
(LIMITATIONS.md / SOURCE.md / VERIFICATION.md untouched by the escalation fix):

```diff
       * the CU-007/CU-064 convention) — unresolved, the probes
-      * read 0 or fail closed and every arm rejects (the
+      * read 0 or fail closed and the Init arm and every non-minting invocation reject (the Terminate arm is exact as shipped) (the
       * CU-023/CU-040 posture).
```

(artifact line 97.) The replacement text matches the tasking's description verbatim,
one line for one line, `*` still at column 7. F-R2-1 named exactly one site (banner
lines 96–98); it is applied. The r1-corrected sites stand as r2 verified them:
net-relation paragraph (artifact:166-181) and LIMITATIONS.md:17 — both unchanged by
this fix and both already scoped to Init/non-minting.

F-R2-1's own acceptance criterion — "a file-wide grep for `every arm` must afterwards
return only the (true) counterfactual at line 73 … and no as-shipped posture claim" —
is satisfied and exceeded:

- `grep -n "every arm" <artifact>` → **zero matches** (the true counterfactual is
  line-wrapped "…fail closed in every / arm (the CU-064 shape)…", artifact:73-74).
- A comment-wrap-normalized sweep
  (`perl -0777 -pe 's/\n\s*\*//g; s/[ \t]+/ /g'` then grep `every arm[^.]*\.`)
  returns exactly one clause — the true counterfactual about the **dropped spending
  render**. No as-shipped "every arm rejects" posture claim remains anywhere.

## 2. The fix is CORRECT against the pinned source (F-R2-1 re-derived)

I re-derived the reviewer's finding independently from the pinned tree:

- **Terminate cannot touch the placeholders (source).** The mint dispatch
  (payment-multi-validator.ak:35-45) passes `service_policy_id`/`account_policy_id`
  only into `validate_initial_subscription`;
  `TerminateSubscription -> validate_terminate_subscription(own_policy, mint)` takes
  no parameter hash. `validate_terminate_subscription` (validation.ak:213-220) is
  `expect [Pair(tkn, -1)] = dict.to_pairs(tokens(minted_value, own_policy))` then
  `tkn == payment_tokenname` with `payment_tokenname = "subscription"`
  (validation.ak:22).
- **Terminate cannot touch the placeholders (artifact).** Every placeholder use was
  grepped: `WS-OWN-HASH` consumed at artifact:310/320/322/324/388/398 and
  `WS-SERVICE-HASH` at 331/333/335/337/339/345 — all inside
  `VALIDATE-INITIAL-SUBSCRIPTION` (301-432). `WS-ACCOUNT-HASH` is declared (199) and
  never consumed (banner says so; grep confirms). `VALIDATE-TERMINATE-SUBSCRIPTION`
  (434-454) uses only `MINT-VALUE` (LINKAGE), `CURRENT-POLICY-ID` (compiler-bound)
  and the literal `WS-PAYMENT-TN PIC X(12) VALUE "subscription"` (209) — it mirrors
  validation.ak:214-220 edge for edge. **"the Terminate arm is exact as shipped" is
  true**; the old "every arm rejects" was false for exactly this arm — F-R2-1
  confirmed.
- **"the Init arm … reject(s)" is true.** The Init arm's probes are keyed on the
  `VALUE SPACES` placeholders (read 0 / fail closed → the prefix REJECTs fire) and,
  regardless, the arm ends in the unconditional `REJECT BECAUSE "INITIAL SUBSCRIPTION
  CANNOT BE FULLY VERIFIED"` (artifact:431-432, CBL-28 rung b) — Init rejects in
  every path as shipped.
- **"every non-minting invocation reject(s)" is true.** The LINKAGE declares exactly
  one ScriptInfo constructor (`02 MINTING-INFO USAGE DATA TAG 0.`, artifact:280);
  any other purpose fails the boundary decode ≡ the source's `else(_) { fail }`
  (payment-multi-validator.ak:146-148, read in the pinned tree).

So the replaced clause is not merely different wording — it is the true statement,
and the banner (97), the net-relation paragraph (166-181: "the Init arm and every
non-minting invocation reject (fail-closed); the Terminate arm consumes no
placeholder and remains exact") and LIMITATIONS.md:17 ("they gate the Init arm's
address-keyed reads only … the Terminate arm consumes no placeholder and is
operational as shipped") now tell one consistent story: Terminate exact; Init +
non-minting reject fail-closed as shipped.

## 3. No new defect

- The hunk is comment-only, one-for-one; the code region is byte-identical in
  position — `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` still at line 252 and the parse
  gate fails at exactly the same line/column as the r2 record.
- Mechanical: no tabs in the file (grep count 0); line 97 keeps `*` at column 7.
  Line 97 is now 131 columns (banner comment > 72) — same pre-existing, r2-audited,
  precedented category as banner lines 6 and 12 (CU-092 lines 5,6,12; CU-129;
  CBL-02 governs code columns); recorded as an observation, not a defect.
- Cosmetic only: the replaced sentence doubles "and" ("fail closed and the Init arm
  and every non-minting invocation reject") and stacks two parentheticals —
  semantically exact, no honesty or legality impact.
- No claim elsewhere in the unit contradicts the fix (the `every`-sweep audited all
  nine occurrences; the net-relation and LIMITATIONS statements match).

## 4. Mechanical gate reproduced (A6 evidence)

Command run from `/Users/angerman/Projects/zw3rk/cabol` on the final bytes:

`/Users/angerman/Projects/zw3rk/cabol/_build/install/default/bin/cabol parse
/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.cabol`

→ **exit 1**; first diagnostic
`error: [CABOL-SYNTAX-ERROR] …CU-062-payment-subscription.cabol:252:36` on
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (`Error: Unknown keyword '0'`, caret at the
`0`). This is the A6-documented locked-surface rejection — expected nonzero for this
cell, not a defect — and it matches VERIFICATION.md's recorded state
(parse-rejected-route-prelock; its 249:36 number is the pre-revision position, the
shift already adjudicated expected by r2; the state, not the stale number, governs).

## 5. Coverage-row consistency (corpus-idiomatic/cardano-2026-08-29/coverage.jsonl:671)

- `artifact_sha256` `4d3afc7f…d724b59` = recomputed on-disk hash ✓
- `parse_exit` 1, `parse_state` `parse-rejected-route-prelock` = reproduced ✓
- `diagnostic` `…cabol:252:36` = reproduced exactly ✓
- `controller_fix` "…the stale 'every arm rejects' phrase replaced with the Init-arm
  scoping; Terminate arm exact as shipped" = matches the on-disk one-line hunk ✓
- `language` cabol, `lane` w7-cu-0062-cabol, `baseline_pin` 2c2700dc…, review
  "REVISE (W7 r2 FINAL) — L-5 escalation to controller", state `revise-needed` —
  consistent with the r2 dossier and this confirmation's subject. (The row still
  shows the pre-confirmation REVISE state; recording this ACCEPT is the
  controller's ledger action, not an inconsistency in the bytes.)

## Checks run (all executed in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the final artifact → `4d3afc7f…d724b59`; on the pinned source →
   `af07f756…aacdd15`; `git show` at 0851e64b7 / 0a6db8879 / 6d6014306 →
   `7308ad21…` / `5a4ead79…` / `4d3afc7f…` (chain: author → r2-reviewed → fix).
2. `git diff 0a6db8879 6d6014306 -- <unit's four files>` → one comment-only hunk.
3. `grep -n "every arm"` → zero; wrap-normalized perl sweep → one true counterfactual;
   full `every` occurrence audit (9 sites).
4. Placeholder-consumption grep (WS-SERVICE-HASH/WS-ACCOUNT-HASH/WS-OWN-HASH).
5. Read in full: the artifact (456 lines), R2 REVIEW.md, SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, coverage.jsonl row 671; pinned-source reads of
   payment-multi-validator.ak (1-60, 140-149) and validation.ak (15-30, 210-225).
6. Parse gate as in §4 (existing `_build/install/default/bin/cabol`; no dune/make
   run — forbidden by the tasking).
7. Mechanical: tabs 0; line-97 length 131 with `*` at col 7.

## What I did NOT check

- No dune/make builds (forbidden); the parse gate ran against the existing installed
  binary at the current tree, not a base-pinned rebuild.
- Corpus code was never executed; the corpus tree was only read and hashed.
- Sibling cells (.pascard/.abas/.karda/.clog) were not re-reviewed here; the r2
  reconciliation item (unit-level subject divergence) remains controller-owned.
- Campaign ledgers other than the tasking-named coverage.jsonl row were not read;
  no ledger was written (this dossier's REVIEW.md/SHA256SUMS are my only writes).
