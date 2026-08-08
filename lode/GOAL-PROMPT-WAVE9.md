# Paste-ready `/goal` prompt — Blaster wave-9 bank-09 certificate cutpoint

Copy everything inside the fence into the controller session as the `/goal`
objective. This goal deliberately targets the first genuine observation-
congruence cutpoint; it does not pre-claim Universal Lift 7/7.

---

```text
/goal Implement Blaster wave-9: a proof-clean, A-normalized, hash-consed decision-DAG certificate checker for the genuine bank-09 3-input/2-output observation-congruence cutpoint. Use Luna as the implementation workhorse through middle-manager subagents and isolated worktrees. Continue autonomously through bounded implementation, review, and evidence. Formal honesty only: keep productClosed 24/24 and rebuildable residual UL 6/7 unless a new live proof genuinely changes those counters.

READ FIRST — CURRENT AUTHORITY

Read these files fully before planning or editing:

- AGENTS.md / CLAUDE.md and every applicable repository instruction
- lode/HANDOFF-BLASTER-CODEX-2026-08-08.md
- lode/BLASTER_NEXT.md
- lode/BLASTER_STATUS.json
- lode/GAPS.md
- lode/critical-review/bank09-freeleaf-2026-08-08/README.md
- lode/critical-review/bank09-ul-2026-08-08/README.md
- test/blaster_bank09_deep_pin/README.md
- test/blaster_evidence/bank-09-freeleaf-wave7-trampoline.json
- test/blaster_evidence/bank-09-wave8-cutpoint-probes.json
- test/blaster_bank09_deep_pin/PinnedConversion.lean
- test/blaster_bank09_deep_pin/ObsCongruenceProbeBase.lean
- test/blaster_bank09_deep_pin/ObsCongruenceProbe.lean
- scripts/probe_blaster_bank09_congruence.sh
- scripts/blaster_prep_cek.patch

BASELINE AND CLAIM BOUNDARY

- Controller repository: /Users/angerman/Projects/zw3rk/cabol
- Controller branch: audit/2026-06-17-findings
- Wave-8 merge baseline: 5ea3b998
- Product closure is already 24/24 and must remain 24/24.
- Rebuildable residual Universal Lift is 6/7. bank-09 remains
  universalLiftRebuild=trusted-digest-only.
- bank-09 free leaf remains freeLeafStatus=hard-deferred-by-proof.
- Wave-8 proof-clean Base and closed observation-equality witness build green.
- Wave-8 genuine 3x2 congruence timed out at its sole final Lean job after a
  warm 180-second cap. It was neither Valid nor Falsified.
- A separate generated CabolBlaster.Theorems build timed out at its sole final
  job after 900 seconds. Do not retry it as a workaround.
- The committed UniversalLift theorem is not the target of this wave. A fresh
  mechanical rebuild of its old proof is not stronger congruence evidence.

Do not convert any timeout, scaffold build, shell digest, syntactic hPin use,
or internally consistent but unconnected certificate into a formal claim.

EXACT TARGET THEOREM

The target is only the following bounded, parametrized cutpoint:

  forall balBefore balAfter withdrawn : Integer,
    bank09ObsEq
      (bank09Representative3x2Ctx balBefore balAfter withdrawn)
      (bank09_pin_of
        (bank09Representative3x2Ctx balBefore balAfter withdrawn)) ->
    (isSuccessful
        (applied_bank_09_twin_bank_double_satisfaction_defect.prop
          (bank09Representative3x2Ctx balBefore balAfter withdrawn)) <->
     isSuccessful
        (applied_bank_09_twin_bank_double_satisfaction_defect.prop
          (bank09_pin_of
            (bank09Representative3x2Ctx balBefore balAfter withdrawn))))

The observation boundary is exactly the nine bank09ProgramObs fields:

- bankInputs
- bankOutputs
- accountInputs
- accountOutputs
- accountInputTokens
- accountOutputTokens
- accountInputBalance
- accountOutputBalance
- attackerPayments

The representative arrangement remains:

- inputs: [bank, bank, account]
- outputs: [bank-and-attacker-payment, account]

Preserve and use bank09_obs_eq_3x2_witness as the non-vacuity control.

This scoped theorem is not a theorem for arbitrary ScriptContext values, a
free-leaf Halt, a full Universal Lift, a product-close result, or UL 7/7.
Even a Valid result leaves the public counters at product 24/24 and UL 6/7.

LUNA WORKHORSE LAW

Do not confuse collaboration-model overrides with shell dispatch. Luna is
available through the local model fleet. Every implementation lane is managed
by a subagent that writes a bounded WORK ORDER, invokes Luna, waits, reviews the
diff and commits, runs the lane gates, and reports evidence to the controller.

Preferred Luna dispatch:

  PATH="/etc/profiles/per-user/$USER/bin:$PATH" \
  KICKBACKS_TMUX=1 \
  timeout 1800 \
    /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-copilot.sh \
      --model gpt-5.6-luna --mode impl --effort high \
      --cwd <isolated-worktree> --prompt-file <work-order>

Fallback only if the preferred dispatcher fails or auth is unavailable:

  PATH="/etc/profiles/per-user/$USER/bin:$PATH" \
  KICKBACKS_TMUX=1 \
  timeout 1800 \
    /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-codex.sh \
      --model gpt-5.6-luna --mode impl --effort high \
      --cwd <isolated-worktree> --prompt-file <work-order>

Record dispatcher, model, mode, exit code, output/meta/log paths, start/end
commit, reviewed diff, accepted commits, and tests. Do not expose secrets. If a
Luna run stalls, terminate it at the outer timeout, preserve its output, narrow
the WORK ORDER, and retry once or escalate for review. Never silently replace
Luna implementation with controller-written product code.

The controller must spawn one middle-manager subagent per active lane. The
subagent—not the controller shell directly—performs the Luna dispatch, waits for
the bounded process, reads Luna's output and metadata, inspects every changed
path and commit, runs the lane tests, and returns this exact report:

  LANE / WORKTREE / BRANCH / BASE / LUNA DISPATCHER / LUNA EXIT /
  LUNA OUTPUT+META / REVIEW VERDICT / TIP / COMMITS / TESTS /
  EVIDENCE / RESIDUAL DIRTY PATHS

Use the same dispatch -> wait -> review discipline as the repository's GLM
middle-manager lanes, but use the model-fleet Luna dispatcher shown above; do
not route this Blaster work through a frontend GLM worktree. A raw Luna success
message is never a PASS. Only the middle-manager's reviewed tip may be merged.

WORKTREE AND LANE PLAN

First inspect controller tracked and untracked changes. The controller may have
unrelated Wave-11/language-family work. Never reset, clean, checkout, delete,
stage, or overwrite it. All implementation happens in isolated worktrees based
on the committed controller tip.

Fail closed when creating worktrees. Do not reuse an unknown existing path or
branch. Record the base once, require each target path and branch to be absent,
then create and verify them explicitly:

  cd /Users/angerman/Projects/zw3rk/cabol
  BASE=$(git rev-parse HEAD)
  test -z "$(git status --porcelain=v1 | awk '$1 != "??" {print}')"
  test ! -e /Users/angerman/Projects/zw3rk/cabol-w9-dag-core
  test ! -e /Users/angerman/Projects/zw3rk/cabol-w9-dag-extract
  test ! -e /Users/angerman/Projects/zw3rk/cabol-w9-bank09-cert
  ! git show-ref --verify --quiet refs/heads/blaster/harden-w9-decision-dag-core
  ! git show-ref --verify --quiet refs/heads/blaster/harden-w9-decision-dag-extract
  ! git show-ref --verify --quiet refs/heads/blaster/harden-w9-bank09-certificate
  git worktree add -b blaster/harden-w9-decision-dag-core \
    /Users/angerman/Projects/zw3rk/cabol-w9-dag-core "$BASE"
  git worktree add -b blaster/harden-w9-decision-dag-extract \
    /Users/angerman/Projects/zw3rk/cabol-w9-dag-extract "$BASE"

If the controller has tracked dirty paths, do not create or merge anything
until their ownership and overlap are understood. Existing untracked scratch
is expected and must remain untouched. After creation, verify each worktree's
branch, exact HEAD=$BASE, and clean status before dispatch.

LANE A — proof-clean DAG/checker core

- Worktree: /Users/angerman/Projects/zw3rk/cabol-w9-dag-core
- Branch: blaster/harden-w9-decision-dag-core
- Luna owns a small generic Lean certificate/checker core under a new,
  explicitly scoped test module directory or the bank-09 deep-pin directory.
- It must first close a synthetic DAG with positive and negative controls.
- It must not touch bank-09 evidence/status/docs or the Makefile.

LANE B — deterministic untrusted extractor

- Worktree: /Users/angerman/Projects/zw3rk/cabol-w9-dag-extract
- Branch: blaster/harden-w9-decision-dag-extract
- Luna owns scripts that derive canonical A-normal nodes and a certificate data
  term from the specialized CEK/preparation trace.
- The extractor is untrusted. Correctness must come entirely from the Lean
  checker and its soundness theorem.
- It must not touch Lean checker proofs, bank-09 status/docs, or the Makefile.

LANE C — bank-09 integration, only after A and B pass review

- Worktree: /Users/angerman/Projects/zw3rk/cabol-w9-bank09-cert
- Branch: blaster/harden-w9-bank09-certificate
- Start from the reviewed integration tip containing accepted A and B commits.
- Luna owns the actual bank-09 certificate, scoped theorem, runner, structural
  tests, evidence receipt, dossier, and Makefile targets.

The controller defines the interface between A and B before parallel dispatch,
reviews each Luna result, and merges only PASS commits. Do not run multiple
implementers in one cwd. Prefer small semantic commits. Never push. Never add
Co-authored-by, Generated-by, Assisted-by, or similar trailers.

Do not create Lane C at the initial parallel-dispatch point. After A and B each
return a reviewed PASS tip, re-check controller/worktree state, create Lane C
from the recorded BASE, and integrate the accepted tips in order:

  git worktree add -b blaster/harden-w9-bank09-certificate \
    /Users/angerman/Projects/zw3rk/cabol-w9-bank09-cert "$BASE"
  git -C /Users/angerman/Projects/zw3rk/cabol-w9-bank09-cert \
    merge --no-ff blaster/harden-w9-decision-dag-core \
      -m 'Merge Wave 9 decision-DAG checker core'
  git -C /Users/angerman/Projects/zw3rk/cabol-w9-bank09-cert \
    merge --no-ff blaster/harden-w9-decision-dag-extract \
      -m 'Merge Wave 9 decision-DAG extractor'

Review conflicts rather than auto-resolving them. Verify that the integrated
tree contains exactly the accepted A+B commits and no residual changes before
dispatching Lane C. Merge Lane C to the controller only after all final gates
and a fresh cleared-context review.

REQUIRED DESIGN

1. A-normal form

- Bind every observation read, integer/Boolean operation, comparison, and
  branch predicate once.
- Refer to bound values by stable IDs.
- Do not hide the target conclusion in an atom or certificate field.

2. Real hash-consed DAG

- Structurally identical normalized nodes occur once.
- References are acyclic and topologically ordered.
- Every node is reachable from the root.
- Canonical alpha-renaming and node ordering make repeated extraction
  byte-for-byte deterministic.
- Initial hard ceilings: at most 512 unique nodes and 128 A-normal bindings.
  Do not silently raise them; a ceiling breach is Deferred evidence.

3. Certificate schema and root binding

- Use an explicit versioned schema, canonical encoding, root ID, scope ID,
  node table, binding table, and terminal meaning.
- Bind the certificate to exact committed source/artifact identities. Include
  the hashes of the CABOL fixture, generated single-CBOR/Prepared input used by
  the probe, ObsCongruenceProbeBase source, checker source, certificate source,
  and normalized root representation.
- The checker recomputes canonical node identities and the root identity. It
  never trusts supplied node/root strings.
- Hash equality alone is not soundness. The checker must validate canonical
  structure, child references, scope, and semantics, so a collision cannot
  manufacture the target theorem.
- Do not hand-roll cryptography. SHA-256 shell hashes may anchor external
  evidence, but are not formal soundness. Inside Lean, prefer structural keys
  with equality checking or a fully specified non-cryptographic structural
  digest whose collisions are harmless because the structure is rechecked.
- Add a fail-closed repository validator that reads the Wave-9 evidence receipt
  and recomputes every recorded SHA-256 from the exact repo-relative source,
  certificate, canonical-root, olean-copy, and preserved-log paths. It must
  reject missing files, absolute/out-of-repo paths, duplicate logical keys,
  stale source hashes, changed certificate/root data, and log/olean mismatches.
  Test both a matching receipt and deliberately stale/mutated receipt controls.
  This validator protects evidence integrity; it does not replace the Lean
  structural/semantic soundness theorem.

4. Semantic connection

- No opaque "evaluate residual" node and no unchecked tactic blob.
- The checker must connect actual bank-09 product residual/CEK semantics to the
  nine normalized observations and terminal decisions.
- Prove soundness by induction over the checked DAG/certificate.
- It is insufficient to prove only internal well-formedness or equality of two
  invented DAG evaluators.
- The final exported theorem must derive the exact target theorem from a
  successfully checked, correctly scoped certificate.

A representative soundness interface is:

  checkCertificate cert = .ok checked ->
  certificateScope checked = bank09Representative3x2Scope ->
  forall balBefore balAfter withdrawn,
    bank09ObsEq representative pin ->
    (isSuccessful (product.prop representative) <->
     isSuccessful (product.prop pin))

Use the real generated product symbol and full types in committed Lean. Do not
leave product.prop or representative as aliases that conceal a weaker claim.

5. Proof and trust boundary

- No direct or transitive import of CabolBlaster.Theorems.
- No TheoremsDeep, PropSpecDeep, or PreparedDeep import.
- No generated hypotheses/source_hypotheses premise.
- No Isolation-A or removal of a PROCEDURE-relevant field.
- No model alias, residual-success alias, re-export, or unused pin hypothesis.
- No sorry, admit, local axiom declaration, blasterProven, unsafe escape hatch,
  opaque assumed equivalence, or native oracle that bypasses kernel checking.
- Print axioms for every exported theorem. Standard inherited axioms already
  allowed by the project, such as propext or Quot.sound, must be disclosed.
  Any newly introduced axiom makes the lane Deferred.
- A checker scaffold that builds is not Valid.
- Add a dedicated Lean axiom-audit module importing every new exported checker,
  certificate, and bank-09 soundness theorem and running #print axioms for each.
  Add a fail-closed script/Make target that builds this module live, parses its
  output, permits only the project's explicit standard allowlist, and rejects
  a local axiom/sorry/admit or a missing theorem. Do not assume the existing
  generic allowlist automatically discovers the new module.

TDD AND MANDATORY CONTROLS

Before the bank-09 certificate, make the checker green on a tiny synthetic DAG.
Commit positive and negative tests before or with each implementation slice.

The bank-09 positive certificate must:

- parse/elaborate as canonical data;
- pass bounds, topology, reachability, canonical-order, node-identity, root,
  scope, and semantic checks;
- compile the proof-clean soundness theorem;
- produce a live olean;
- print the scoped result as VALID only after every condition holds.

Derive at least these independent negative controls from the positive fixture:

1. Alter only the expected root identity. Require a root diagnostic.
2. Alter a node payload or child without updating its identity. Require a
   canonical-node/node-identity diagnostic.
3. Alter a terminal verdict or branch edge and recompute local identities.
   Require rejection because the recomputed certificate no longer matches the
   committed root/scope/semantic connection.
4. Remove an attackerPayments dependency or swap an observation ID. Require a
   semantic/scope rejection, proving the observation boundary is enforced.

Tests must assert nonzero rejection and the expected diagnostic. Rejection of
an altered certificate is INVALID CERTIFICATE, not theorem Falsification.

DIAGNOSTIC ORDER AND GO/NO-GO GATES

Run in this order:

1. Confirm all worktrees and branch tips; record controller dirty state.
2. Run make test-blaster-bank09-congruence-probe unchanged.
3. Rebuild only ObsCongruenceProbeBase under a hard cap and reproduce its
   proof-clean witness. Do not rerun generated Theorems or free-leaf routes.
4. Land Lane A synthetic checker controls.
5. Land Lane B deterministic extraction; run twice and compare exact output.
6. Integrate A+B into Lane C without weakening either interface.
7. Generate the actual bank-09 DAG and record exact node/binding counts.
8. Run all negative controls before accepting the positive certificate.
9. Run the positive certificate and formal soundness theorem.
10. Only then run corpus/status/integrity regression gates.

If the certificate is above the fixed size ceiling, the checker soundness proof
times out, the actual semantic connection cannot be expressed without a banned
assumption, or deterministic extraction fails, stop and record Deferred with
the smallest exact frontier. Do not raise fuel, stack, node ceilings, or wall
clock merely to force green.

BOUNDED RUNNERS

Every Lake/Lean command must use a wall-clock wrapper and tee a visible log.
Never run bare lake build or lake env lean. Use actual generated-project paths:

  cd <generated-bank09.blaster>
  set -o pipefail
  <repo>/scripts/run_lake_timeout.sh 300 -- \
    lake env lean CabolBlaster/ObsCongruenceProbeBase.lean \
    2>&1 | tee "$EVIDENCE_DIR/base.log"
  base_rc=${PIPESTATUS[0]}
  <repo>/scripts/run_lake_timeout.sh 600 -- \
    lake env lean CabolBlaster/ObsCongruenceCertificate.lean \
    2>&1 | tee "$EVIDENCE_DIR/certificate.log"
  certificate_rc=${PIPESTATUS[0]}
  <repo>/scripts/run_lake_timeout.sh 900 -- \
    lake env lean CabolBlaster/ObsCongruenceChecker.lean \
    2>&1 | tee "$EVIDENCE_DIR/checker.log"
  checker_rc=${PIPESTATUS[0]}

Run those snippets under Bash, define EVIDENCE_DIR as the dossier's committed
evidence directory, create it explicitly, and fail if any captured rc is
nonzero. Durable scripts must use `set -euo pipefail`, capture
`${PIPESTATUS[0]}` immediately after each tee pipeline, and never let tee's exit
code hide a Lake timeout or failure.

The durable integrated runner must expose explicit caps through environment
variables and distinguish exit 0, timeout 124/143, Falsified, invalid
certificate, and other errors. Use tee or line-buffered logs; never tail as the
only sink.

REQUIRED FILES — PREFER THE SMALLEST COHERENT SET

Expected bank-09 integration artifacts:

- test/blaster_bank09_deep_pin/ObsCongruenceCertificate.lean
- test/blaster_bank09_deep_pin/ObsCongruenceChecker.lean
- test/blaster_bank09_deep_pin/ObsCongruenceCertificateData.lean
- test/blaster_bank09_deep_pin/ObsCongruenceCertificateAxioms.lean
- scripts/probe_blaster_bank09_certificate.sh
- scripts/test_blaster_bank09_certificate.sh
- scripts/test_blaster_bank09_certificate_axioms.sh
- scripts/validate_blaster_bank09_certificate_evidence.py
- scripts/test_validate_blaster_bank09_certificate_evidence.py
- test/blaster_evidence/bank-09-wave9-congruence-certificate.json
- lode/critical-review/bank09-congruence-certificate-2026-08-08/README.md
- lode/critical-review/bank09-congruence-certificate-2026-08-08/evidence/
- lode/critical-review/bank09-congruence-certificate-2026-08-08/evidence/DIGESTS.txt
- Makefile targets for structural tests and bounded probe execution

Do not create extra Markdown files beyond the requested dossier. If the design
needs different Lean filenames, document the mapping and keep modules small.

EVIDENCE RECEIPT

The Wave-9 JSON receipt must record:

- fixture ID, date, controller/worktree/branch/commit IDs;
- exact theorem name and fully qualified scope;
- all source/artifact hashes and canonicalization/schema versions;
- root structural identity and external SHA-256 evidence digest;
- exact node/binding counts and hard ceilings;
- deterministic double-generation comparison;
- positive control outcome;
- each altered-root/node/terminal/observation control outcome and diagnostic;
- checker soundness theorem and #print axioms output;
- exact commands, flags, caps, exit codes, elapsed times, olean locations and
  hashes, log paths and SHA-256 digests;
- rawLogPreserved=true for committed evidence logs;
- explicit claim boundary:
    productClosed: "24/24 unchanged"
    universalLiftRebuild: "6/7 unchanged"
    bank09UniversalLift: "trusted-digest-only"
    freeLeaf: "hard-deferred-by-proof"
    newValidOrFalsifiedClaim: true only for a genuine scoped proof or formal
      scoped counterexample.

Update lode/BLASTER_NEXT.md and lode/GAPS.md with the exact result. Do not call
this free-leaf or UL progress. Do not change scripts/blaster_status.py or status
semantics to make the certificate appear closed. Regenerate status only at the
end; discard timestamp-only churn.

RESULT CLASSIFICATION

- VALID: the exact scoped positive certificate passes every structural,
  identity, root, scope, and semantic check; the proof-clean soundness theorem
  compiles to a live olean; #print axioms is within the existing allowlist; and
  every negative control rejects. VALID here does not change UL 6/7.
- FALSIFIED: a closed formal counterexample proves the exact scoped congruence
  theorem false. A malformed/altered certificate or solver message is not a
  formal counterexample.
- INVALID CERTIFICATE: a negative or attempted positive certificate is rejected
  for malformed, noncanonical, identity/root, scope, or semantic reasons. This
  is a successful negative-control result, not Falsified.
- TIMEOUT: a hard wall clock is reached, including exit 124/143. TIMEOUT is a
  Deferred outcome, never success.
- DEFERRED: neither Valid nor Falsified is established inside the declared
  trust, size, and resource boundaries. Record the smallest measured frontier.

FINAL GATES

At minimum run and report exact outcomes for:

  make test-blaster-bank09-congruence-probe
  make test-blaster-bank09-congruence-certificate
  make test-blaster-bank09-certificate-axioms
  make test-blaster-bank09-certificate-evidence
  make test-blaster-manifest-runner
  make test-blaster-manifest-validator
  make test-blaster-axiom-allowlist
  make test-blaster-product-integrity-structural
  make test-blaster-status
  git diff --check

Also run structural negative controls proving the new path contains no banned
imports, hypotheses, assumptions, aliases, or escape hatches. Run the existing
PreparedComposed product regression if any shared CEK/preparation substrate is
changed.

ACCEPTANCE

The goal may be marked complete only when:

- every Luna lane has a reviewed PASS/FAIL report and recoverable commits;
- the checker/extractor trust boundary is explicit and tested;
- the actual bank-09 result is classified Valid, Falsified, or Deferred from
  bounded formal evidence;
- evidence/digests/docs agree with the observed result;
- all final gates pass or each skipped gate has a precise reason;
- controller unrelated changes remain untouched;
- productClosed remains 24/24 and residual UL remains 6/7 unless independently
  justified by stronger live evidence;
- nothing was pushed.

Hard rule: a smaller honest theorem is progress; a larger fake theorem is not.
```

---

## Short form

```text
/goal Blaster wave-9: use Luna through middle-manager subagents in isolated worktrees to build a proof-clean A-normal/hash-consed decision-DAG certificate checker for the witnessed bank-09 3x2 observation-congruence cutpoint. Untrusted deterministic extractor; kernel-checked structural/semantic checker; exact root binding; altered-root/node/terminal/observation negative controls; hard Lake caps; Valid/Falsified/Deferred evidence. No generated Theorems, full hypotheses, Isolation-A, sorry/axiom/model aliases, fake close, push, or agent trailers. Keep product 24/24 and UL 6/7. See lode/GOAL-PROMPT-WAVE9.md and test/blaster_evidence/bank-09-wave8-cutpoint-probes.json.
```
