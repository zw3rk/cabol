Cleared review verdict: the `ea4a7a6c7..5fe5ab2af` handoff is not yet truthful enough for acceptance. The post-boundary fixes `d05623927` and `c087eee8e` close two code defects, but the dossier still has material false claims and controller-side work remains.

## Ranked findings

1. **Critical — the audit accepted invalid implementation/source topology.**

   Verified at `5fe5ab2af`: 28 of 40 `implementation_rows` had empty, cross-policy, cross-language, showcase, or otherwise unrelated `source_ids`. Only the 12 FC01 rows were checked. The audit still passed.

   The current dirty generalization in [check_family_contract_coverage.py](/Users/angerman/Projects/zw3rk/cabol/scripts/test/family/check_family_contract_coverage.py:1254) rebinds the manifest, but two unsafe details remain:

   - Lines 1285–1287 accept every `showcase` as an implementation source, while orphan enforcement at lines 1263–1267 covers only `frontend`. A policy showcase can therefore qualify without canonical ownership.
   - Qualification roles are inferred from filename stems. This is too weak for FC05/FC06 and makes renames or incidental filenames semantic authority.

   Exact safe rule:

   - Audit hard-fails empty/unknown/duplicate IDs, duplicate ownership, cross-policy or cross-language binding, reference/showcase borrowing, incompatible variants, unowned canonical sources, and evidence paths outside the declared binding.
   - Missing a required qualifying role is honest incompleteness. Audit stays green, completeness fails, and promotion is capped at L2.
   - Use explicit roles:
     - FC00/02/03/04/07: one `primary`.
     - FC01: one exact `claim`, `port`, or `refund` source for each separate implementation row.
     - FC05: one `action_dispatch` route is required above L2. Claim/cancel sources can be supporting evidence only.
     - FC06: require claim and refund roles, plus executable unknown-action rejection on the retained public dispatch route if the frozen law remains unchanged.
   - Reclassify actual canonical route sources as `frontend`; do not broadly allow `showcase`.
   - Require every qualifying bound path to have matching `cell_evidence.source_path`, and reject evidence selected from outside that set.

2. **Critical — FL-W-1-09 and FL-W-1-10 are falsely closed.**

   [CHECKLIST.md](/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/four-language-post-l4-audit-2026-08-28/CHECKLIST.md:221) marks FC05 complete while lines 224–227 explicitly forbid separate claim/cancel programs. AdaBasic has only `claim.abas` and `cancel.abas`. Its tests compile those independently and reject an unknown CLI validator before source execution; see [test_a4m_family_fc05_fc06.ml](/Users/angerman/Projects/zw3rk/cabol/test/adabasic/test_a4m_family_fc05_fc06.ml:225) and the one-action exception in [basic_fc05_residual.ml](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/basic_fc05_residual.ml:172). This does not execute unknown-action rejection in a shared dispatch artifact.

   Reopen FL-W-1-09 for AdaBasic. Keep FL-W4-02 open. Keep audit green by capping AdaBasic FC05 at L2. Retire the paired fallback from qualifying `evidence_for`; if L0–L2 support must remain, expose it through a separate support-evidence path.

   [FL-W-1-10](/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/four-language-post-l4-audit-2026-08-28/CHECKLIST.md:236) is also overstated. There is no FC06 `dispatch` source. PasCard has only a claim [port.pascard](/Users/angerman/Projects/zw3rk/cabol/examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard:1), with no refund. Karda and CardaLog explicitly describe separate claim/refund programs. Reopen at least the PasCard refund work and the all-language invalid-action requirement, unless a reviewed decision changes the frozen architecture. Do not silently require a literal `dispatch` filename.

3. **High — historical process-group cleanup claims are false, although `c087eee8e` fixes future runs.**

   The 15:00 process log shows orphaned `zcode-cli`/ZCode descendants after dispatch ended at lines 15–20 and again after timeout exit at lines 27–29. The 15:32 log shows the same at lines 13–24:

   - [15:00 process-tree.log](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/glm-pascard-canary-20260828-150012/process-tree.log:15)
   - [15:32 process-tree.log](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/glm-pascard-canary-20260828-153238/process-tree.log:13)

   This contradicts [CHECKLIST.md](/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/four-language-post-l4-audit-2026-08-28/CHECKLIST.md:188), lines 196 and 201–202, and [HANDOFF](/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/four-language-post-l4-audit-2026-08-28/HANDOFF-CODEX-GPT56-SOL-XHIGH.md:45).

   `c087eee8e` now adds `timeout --kill-after`, group-liveness checks, TERM→KILL cleanup, and exit reaping. A TERM-resistant disposable worker returned timeout status with `group_alive=no`, and `test_glm_lane_dispatch.sh` passes. Correct the historical prose instead of claiming the old runs were clean.

4. **High — the standard asynchronous lane path remains unsafe.**

   [glm-dispatch.sh](/Users/angerman/Projects/zw3rk/cabol/.grok/skills/glm-lane/scripts/glm-dispatch.sh:116) records `$!` for a background shell-function wrapper, not the actual ZCode process. A disposable probe confirmed the recorded PID was `bash glm-dispatch.sh`, with a different mock-ZCode PID.

   [glm-wait.sh](/Users/angerman/Projects/zw3rk/cabol/.grok/skills/glm-lane/scripts/glm-wait.sh:39) exits 124 without killing the process group. Lines 54–57 do not recognize `Turn was cancelled`.

   Safest controller action: retire async mode and require the bounded sync wrapper. Otherwise store a real PGID and status channel, kill the full PG on timeout, and treat cancellation/nonzero worker exit as failure.

5. **High — the handoff and Step 4 work orders omit nine current L2 mismatches.**

   Current promotion derivation has 28 L2 implementations. The handoff lists only FC00, FC01, FC02, and FC07 at [line 61](/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/four-language-post-l4-audit-2026-08-28/HANDOFF-CODEX-GPT56-SOL-XHIGH.md:61). It omits:

   - FC03 accept mismatch: all four languages.
   - FC04 accept mismatch: all four languages.
   - FC06 claim accept mismatch: PasCard.

   All four Step 4 WOs limit their ACL and goals to FC00/01/02/07; for example [AdaBasic WO](/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/four-language-post-l4-audit-2026-08-28/work-orders/WO-STEP4-ADABASIC-SEMANTIC-ABI.md:6).

   Because FC03/FC04 fail identically across all languages, first diagnose the common frozen input, evaluator, ABI, or substrate route. Do not assume four independent FE defects.

6. **High — the handoff falsely implies production purpose identity is repaired.**

   [HANDOFF line 33](/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/four-language-post-l4-audit-2026-08-28/HANDOFF-CODEX-GPT56-SOL-XHIGH.md:33) says FC04 is minting. Only the Python checker oracle has that mapping.

   Production still hardcodes Spending in [cabol_family_evidence.ml](/Users/angerman/Projects/zw3rk/cabol/src/family_evidence/cabol_family_evidence.ml:815), specifically line 824. `emit_l4_facts` also seals every vector as Spending at [line 317](/Users/angerman/Projects/zw3rk/cabol/test/family/emit_l4_facts.ml:317), and `required_purpose` is partial at [line 2236](/Users/angerman/Projects/zw3rk/cabol/src/family_evidence/cabol_family_evidence.ml:2236).

   FL-W1-01 through FL-W1-03 are controller-owned and safely actionable now.

7. **Medium — `d05623927` fixed review cwd/meta, but failed tests still cannot fail the canary.**

   [pascard-canary-1800.sh](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/m4/scripts/pascard-canary-1800.sh:173) pipes review preparation through `|| true`, then exits zero. [glm-review-prep.sh](/Users/angerman/Projects/zw3rk/cabol/.grok/skills/glm-lane/scripts/glm-review-prep.sh:77) records `exit=$ec` but returns success.

   Propagate test failure, or use a distinct non-success status for “PASS-CANDIDATE; review pending.”

8. **Medium — audit counts are validated caches, not derived report values.**

   [check_inventory_assertion](/Users/angerman/Projects/zw3rk/cabol/scripts/test/family/check_family_contract_coverage.py:1180) hardcodes Aiken 15, implementations 40, cells 32, and per-language 15. [audit()](/Users/angerman/Projects/zw3rk/cabol/scripts/test/family/check_family_contract_coverage.py:1819) and [report_text](/Users/angerman/Projects/zw3rk/cabol/scripts/test/family/check_family_contract_coverage.py:1954) then print those assertion values.

   Derive displayed counts from actual row lengths and computed populations. Keep 40/32 as separate expected-topology gates.

9. **Medium — “diagnostic protocol green” is an overclaim.**

   [check_family_diagnostic_protocol.py](/Users/angerman/Projects/zw3rk/cabol/scripts/test/family/check_family_diagnostic_protocol.py:18) only constructs hand-written JSON and calls the same schema validator. It does not invoke a public CLI or verify stdout/stderr, origin, span, or exit status. Call this a “diagnostic schema seam” until a public-route probe exists.

10. **Medium — raw canary evidence and PasCard WIP are not durably preserved.**

   The real logs exist only under `$TMPDIR`, while the handoff uses unresolved `…/glm-*` paths. Preserve the exact logs and hashes in the existing dossier without rerunning a lane.

   PasCard remains exactly:

   - Tip `300b8a71d`.
   - `M test/pascard/dune`, SHA-256 `a406b71c…`.
   - `?? test/pascard/dbg_census.ml`, SHA-256 `6c175243…`.

   Both mtimes predate canary completion, so “WIP unchanged” is supported. The `dune` comment says the debug stanza was “removed before handoff,” which is stale. Do not edit or commit the FE WIP without authorization.

## Safely actionable controller work

- Finish the general source-binding checker with explicit roles and promotion caps.
- Reopen the false FC05/FC06 checklist closures and correct historical process claims.
- Preserve canary evidence and WIP hashes in the existing dossier.
- Land FL-W1-01 through FL-W1-03.
- Retire or harden async dispatch.
- Derive audit/report counts from live rows.
- Diagnose the common FC03/FC04 failures before expanding FE WOs.

Do not restart lanes, merge PasCard WIP, or rebuild L4 yet.

Focused verification after the concurrent topology edits settle:

```bash
timeout 300 python3 scripts/test/family/check_family_contract_coverage.py --audit
timeout 300 python3 scripts/test/family/check_family_contract_coverage.py --completeness
timeout 300 python3 -m unittest -q scripts/test/family/test_family_contract_coverage.py
timeout 60 bash scripts/test/family/test_glm_lane_dispatch.sh
timeout 60 bash scripts/test/family/test_glm_canary_env.sh
timeout 300 python3 scripts/test/family/check_family_contract_coverage.py --check-generated
```

Add mutants for missing FC05 dispatch, claim+cancel substitution, wrong classification, orphan showcase, missing FC06 refund/action route, evidence outside bound paths, and declared L3 above a topology cap.

I made no edits. The controller’s current census/report changes are concurrent parent work; the PasCard bytes remain untouched.
