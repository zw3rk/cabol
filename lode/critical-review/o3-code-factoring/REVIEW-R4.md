verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review round 4; author: muse. Reviewed acf1ad2f8..81168956a217f9f7bfed6235fb5262007b381457 on family/o3-code-factoring, including the round-5 fixes, round-6 Z rule and three re-pins. The binding 2026-10-24 policy remains N=32 iterations per loop level, nested levels multiplying, with unknown or non-upper-bound multiplicity refusing. This review does not request data-bound inference or reopen that policy.

The earlier R3 F1a/F1b/F1c reproducers now pass. The vault arithmetic, artifact attribution and sampled corpus claims reproduce. However, the new Z validator accepts deferred recursion that can branch dynamically, and its 32-contact charge undercounts actual 32-element walks. These produce fee rises through the exported pass and paired full O3. No value-preservation defect was found.

All fees below are witness_bytes*44 + memory*0.0577 + cpu*0.0000721. All evaluation and Flat sizing use the fixed /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc (reports 0.2.0). “Paired O3” means factor-disabled O3 versus factor-enabled O3, with every other O3 pass retained.

## Findings

### R4-F1 [P1; exported pass and full O3] — A recursive delay passed to a receiver is treated as one strict call

At src/uplc/optimize.ml:3562–3565, factor_z_check descends a Delay when strict=true. Validation starts with strict=true and never changes it to false; the refusal arm for an ordinary delayed self-call is unreachable. factor_z_helper_uses has the same issue at :3478–3482. The special immediate-force treatment does not distinguish these escaping delays from branch delays forced exactly once.

The delay-fanout-6 probe has this shape (big10 is the retained arithmetic spine; it is not constant-folded because x is a runtime argument):

~~~text
lambda x.
  let twice = lambda thunk. force thunk + force thunk in
  let Z = strict_Z in
  let step = lambda self. lambda n.
    big10(x) + big10(x)
    + if n = 0 then 0 else twice(delay(self(n - 1)))
  in Z(step)(6) + twice(delay(0))
~~~

The second receiver use keeps its actual higher-order path through full O3. The validator marks the Z site valid and records total=64 for the two duplicates: 2*32. In reality the two forces make the recursion a tree: 127 body contacts at depth 6, hence 254 duplicate executions. This violates both the no-escape and at-most-one-self-call-per-execution-path conditions. It must refuse rather than classify the hidden branching as one linear call.

With x=29, all four stages successfully return integer 100076.

| Route | Witness bytes, before → after | CPU, before → after | Memory, before → after | Fee, before → after |
|---|---:|---:|---:|---:|
| Exported factor | 183 → 138 | 617449108 → 629689108 | 1665478 → 1741978 | 148668.1612868 → 151984.7152868 |
| Paired O3 | 178 → 133 | 597582885 → 609822885 | 1601551 → 1678051 | 143327.2187085 → 146643.7727085 |

Both fees rise **3316.5540000 lovelace**. The measured added CPU/16000 and memory/100 agree on 765 CEK steps = 3 + 3*254, rather than the charged 195 = 3 + 3*64.

Evidence: r4/z/probes.ml, z-probes.json, z-results.json and delay-fanout-6-*.uplc. Installed and source-interpreted pass outputs agree.

### R4-F2 [P1; exported pass and full O3] — A Bool Case branch returning a closure is assumed to invoke that closure once

factor_z_check at src/uplc/optimize.ml:3556–3559 descends a branch lambda because it assumes “applied once by case semantics”; the Case arm at :3596–3604 supplies that in_branch flag. This is false for a Bool scrutinee. The documented Bool Case behavior (src/uplc/uplc_ast.mli:165) evaluates the selected branch and returns its value; a selected lambda can escape and be called repeatedly. The fixed evaluator confirms that behavior.

case-closure-fanout-6 replaces the delayed recursive argument in R4-F1 with:

~~~text
twice_callback(
  case (n = 1) of
    false -> lambda ignored. self(n - 1)
    true  -> lambda ignored2. self(n - 1))
~~~

twice_callback applies its closure twice. The Z site still validates and the duplicate total is still 64, but the body again executes 127 times. All four stages return integer 100076.

| Route | Witness bytes, before → after | CPU, before → after | Memory, before → after | Fee, before → after |
|---|---:|---:|---:|---:|
| Exported factor | 203 → 158 | 628842087 → 641082087 | 1716141 → 1792641 | 153292.8501727 → 156609.4041727 |
| Paired O3 | 198 → 153 | 608975864 → 621215864 | 1652214 → 1728714 | 147951.9075944 → 151268.4615944 |

Both fees rise **3316.5540000 lovelace**, again exactly 765 added CEK steps minus 45 saved witness bytes. Branch maxima are appropriate for alternatives, but do not establish a bound on later invocation of their returned values.

Evidence: r4/z/extra.ml, extra-probes.json, extra-results.json and case-closure-fanout-6-*.uplc. Installed/source equality holds.

### R4-F3 [P1; exported pass] — The helper-closure escape check tests the wrong name

At src/uplc/optimize.ml:3474, factor_z_helper_uses tests whether the lambda's own parameter n is free in its body. The intended question is whether helper h occurs there. For a closure with an unused parameter, such as lambda ignored. h(0), it reports zero uses and no escape even though h is captured. factor_z_redex (:3746–3765) then scales the recursive helper's calls by zero.

lambda-fanout-6 uses:

~~~text
let h = lambda arg. self(n - 1) in
twice_callback(lambda ignored. h(0))
~~~

inside the step's nonterminal arm. Validation accepts the site and charges duplicate total=64. With x=29, original/exported-factor outputs both return 100076, but witness bytes 193 → 149, CPU 628569108 → 640809108, memory 1734978 → 1811478, and fee 153920.0632868 → 157280.6172868: **+3360.5540000 lovelace**. Full O3 simplifies this particular helper shape and refuses factoring, so this finding is scoped to the exported route.

Evidence: r4/z/probes.ml, z-probes.json, z-results.json and lambda-fanout-6-*.uplc. The installed pass agrees with interpreted source. Changing only the name test is necessary; retain conservative handling of all deferred helper uses, including delays and Case results.

### R4-F4 [P1; full O3, also exported when nested] — 32 list elements entail 33 body contacts, and the omitted contact is not absorbed by fee slack

The Z integration assigns exactly 32 to the whole step body (cinv_rel_of and cinv_abs, and the candidate walk's validated-step path). A linear list walk invokes that body once on the empty tail as well as once per element. A duplicate evaluated before the emptiness test therefore runs 33 times for a 32-element list. Merely saying that the initial contact is included in the 32 does not bound this program under the selected 32-element/iteration assumption.

The actual-list probes use nullList/tailList on literal lists with exactly 32 elements:

~~~text
walk = Z(lambda self. lambda xs.
  body + if nullList(xs) then 0 else self(tailList(xs)))
~~~

For list32-blob32, body contains two copies of indexByteString on a 32-byte constant with runtime index x=1. Both sites are successful and all four stages return integer 4290. The candidate total is 64 instead of the actual 66. Paired O3 results:

| Metric | Factor-disabled O3 | Factor-enabled O3 |
|---|---:|---:|
| Witness bytes | 165 | 134 |
| CPU | 32698487 | 35914487 |
| Memory | 128076 | 148176 |
| Fee | 17007.5461127 | 17035.1897127 |

Fee rises **27.6436000 lovelace**. The model charges 195 steps; actual added work is 201 steps. Direct-pass wire padding saves one extra byte in this specific probe, so its direct fee falls 16.3564; the paired O3 increase is the consequential control. At 100 elements all four stages still return 13130.

The nested-lists32-blob970 probe runs one such walk inside another, with a 970-byte constant in the duplicate. Both Z sites validate. The analysis records 2*32*32=2048 executions; actual executions are 2*33*33=2178. All stages return integer 141570.

| Route | Witness bytes, before → after | CPU, before → after | Memory, before → after | Fee, before → after |
|---|---:|---:|---:|---:|
| Exported factor | 2135 → 1162 | 1275807218 → 1380399218 | 4870476 → 5524176 | 466952.1656178 → 469399.7388178 |
| Paired O3 | 2111 → 1138 | 1099136240 → 1203728240 | 4298454 → 4952154 | 420152.5187040 → 422600.0919040 |

Both fees rise **2447.5732000 lovelace**. Actual added steps are 6537 = 3 + 3*2178, confirmed independently by CPU and memory deltas. Each list contains 32 elements. These are not larger-batch regressions covered by the accepted slack.

Evidence: r4/rerun/z-extra/{lists.ml,singles.ml,evaluate.py,list-probes.json,list-results.json,single-probes.json,single-results.json}, with emitted UPLC and raw evaluator output. All installed/source comparisons agree. The equivalent nested integer-counter sweep also reproduces the undercount, but the finding above uses actual lists.

## Exact revision list

1. Make deferred self work fail closed in factor_z_check and factor_z_helper_uses. An ordinary Delay carrying self/helper cannot inherit a once-per-body strict count. Only descend with a proved force/invocation count; preserve immediate forced conditional/Case handling without granting that exemption to escaping thunks. The twice-forced recursive delay must produce None for the Z site.
2. Remove the unconditional “Case branch lambda is applied once” assumption. Respect Bool Case returning a lambda/delay value; require a bound on its eventual invocations or refuse a self/helper-capturing result. Preserve branch maxima for genuinely exclusive strict work.
3. Correct the helper capture test to examine h, with shadowing handled correctly, rather than the inner lambda's own parameter n. A helper captured by lambda ignored. h(0) must escape/refuse unless its downstream count is established. Preserve poisoned results through validation and profitability.
4. Bound all step-body work for 32 actual loop iterations, including initial/terminal contacts, and multiply the corrected counts through nested sites. A blanket 32 over the whole body does not suffice for 32-element walks; count the extra contact or separate iteration work from entry/exit work. Do not redefine the accepted batch as 31 elements or restore data-bound inference.
5. Add the four concrete regressions above through exported-factor and paired full-O3 routes as applicable. Keep value equality at 100 for linear/list paths, fee non-rise at 32 per level, invalid Z-site refusal for hidden branching/escapes, and the existing R3 None/alias/callback protections. Re-measure affected corpus rows and regenerate only artifacts actually changed by the fixes.

## What I checked

### Freshness, scope and restrictions

Wait condition was satisfied before binary use: the last src commit is e8a4794d6 at epoch 1792830204; installed cabol resolves to _build/default/src/cabol.exe with mtime 1792832116.7925704 (2026-10-24 17:55:16 local). All 731 src files match their _build/default/src copies. git diff --exit-code e8a4794d6 HEAD -- src exits 0. Source, native/bytecode object, installed library, five compiler and tracer hashes/times are retained in r4/build-freshness.json.

Read the three earlier dossiers, current source/interface/test diff, applicable instructions, and round-5/round-6 reports. No build, dune, lake, commit, push or stash command was run. Only this dossier and authorized r4 probe files were written. Read-only subchecks covered reruns/hygiene, re-pins/corpus and vault arithmetic; consequential Z probes were independently measured. The recorded compiler/evaluator commands are bounded by timeouts.

### R3 F1a/F1b/F1c and value preservation

Copied the R3 multiplicity generators/evaluators into r4/rerun and redirected every output there, preserving the older evidence. All 68 cases (34 at each N) have installed/source output equality.

- N=32: all 34 preserve values, with zero fee rises on exported-factor and paired full-O3 routes. The alias/escaping-callback counterexamples conservatively refuse. The mutual-32 case now factors safely: -3137.898 lovelace exported, -3049.898 paired O3; the other 33 fee deltas are zero.
- N=100: all 34 preserve values. factory-twice-large-100 reaches the pre-existing default 1 GiB arena limit in all four stages; a serial rerun with fixed pluc --max-mem 2G succeeds in all four with integer 357360000. This resource adjustment is recorded, not counted as a semantic rejection.
- F1c: overflow-8-levels and overflow-9-levels retain overflow_f entry=None, best=None and factor_count=0. The alias/callback diagnostics likewise select no factor.
- All 28 earlier cost-hygiene probes preserve exact values or normalized failure diagnostics, and match source versus installed output. Coverage retains evaluation order, unforced failures, shadowing/free-variable hygiene, prelude rebinding and all four factor-name collisions.

Evidence: r4/rerun/{summary.json,commands.json,multiplicity/*results.json,multiplicity/diagnostics.json,multiplicity/factory-twice-large-100-maxmem2G.json,cost-hygiene/probe-results.json}.

### Remaining Z adversarial controls

The 18 primary/extra programs cover direct self twice in a Case/ifThenElse path, delayed/captured self, let aliases and beta-redexes, a returned self-capturing closure, nested sites, a Z site inside a non-Z nested callback receiver, variable-bound step functions, stored/partial Z applications, altered inner Z application, and 32/100 linear controls.

Direct double-self Case/if paths, alias/beta double calls and the ordinary returned self-capturing closure refuse; values remain equal. A step passed as a variable refuses in the direct route, and can safely factor after full O3 exposes the literal. Stored Z results charge their four static downstream uses (duplicate total=256) and refuse this small candidate. The non-Z callback receiver retains unknown multiplicity and refuses, including the 32-per-level case. The altered Z shape is not accepted as a constructor. Small nested candidates charge total=2048 and refuse as unprofitable. All 18 preserve values and all installed/source outputs match. The linear-100 positive probe has a fee rise, which is allowed by the policy; it is not a finding.

A separate 40-case single-level arithmetic size sweep preserves values and yields no fee rise at 32. It does not establish that the missing contact is harmless: the byte-constant/list probes in R4-F4 discriminate that boundary and do raise fees.

Evidence: r4/z/{probes.ml,extra.ml,boundary.ml,*probes.json,*results.json,commands.txt}; actual-list evidence is listed in R4-F4.

### Vault arithmetic reproduced from emitted UPLC

Fresh installed karda compilation of FC05 claim and factor-disabled compilation were parsed directly. The disabled emission is byte-identical to baseline-r6/measure.work/fc05-karda-claim.uplc.

The enabled factor_23132 definition has k=2 and 2526 estimated body bits. Its two emitted use sites are both directly under signer_self_22839; the disabled candidate observer reports count=2,total=64. Valid Z selves are 22839,22941,23043. Saving = 2*2526 - (8+8+2526) - 2*(12+32) = 2422 bits, hence 302.75*44 = 13321 lovelace. Charged cost = (3+3*2*64)*6.9236 = 2679.4332.

Fresh paired fixed-pluc runs both accept: witness bytes 1032 → 729, CPU 17757495 → 17901495, memory 71728 → 72628, fee **50827.0209895 → 37557.3333895**. The actual sample adds 9 CEK steps, so 303*44 - 9*6.9236 = 13269.6876 saved. The report's rounding and arithmetic reproduce; this successful row does not resolve the general findings.

Evidence: r4/vault/{inspect.ml,inspect.log,evaluate.py,vault-evaluate.json,measure.json,results.txt}.

### Re-pins and corpus

All 55 artifacts in 41c4055d8, d8544dc49 and 81168956a were checked: 33 UPLC files and 22 maps. Expanding factor definitions/calls and reducing their fresh parameter wrappers makes every pre/post UPLC pair alpha-equivalent. All 33 fresh HEAD compilations match committed UPLC byte-for-byte. All 22 regenerated maps match after normalizing only the output file member; committed old file/sources path members are preserved, and Git map changes are limited to names/mappings.

The O1 working-range .uplc and .uplc.map are byte-identical to 85352d76f. SHA256: UPLC 75d5efcb29c7a76638bdb392d92731bbb40068604e52bb31d5c5a10177523a8a; map 2a9d03affd53c1e3c95f44805b226ac64a00e54a87c130e1758dfb60e44c9350.

Compared all 201 stored R6 rows against baseline-r6: identities/status/verdict/rejection-kind match, 84 accept, all accepting fees independently recompute exactly, and no stored accepting row rises. Language totals reproduce the report; total **2552031.6358132 → 2393125.6090132**, -6.226648%. Sample artifact hashes for fc01-adabasic-claim, fc05-karda-claim and fc06-cabol-ref match the stored baseline/current records. The fresh vault evaluation above is an independent measured row; this review does not claim a new full 201-row evaluator run or an independent rerun of the author's full test suite.

Evidence: r4/artifacts/{verify_artifacts.py,verify-artifacts.log,artifacts-summary.json,verify_corpus.py,verify-corpus.log,corpus-summary.json}.

### Exact reproduction commands

Run from /Users/angerman/Projects/zw3rk/cabol-factor. PROBES and R below are absolute authorized output directories. OCaml invocations interpret against installed libraries; they do not build. Python evaluator children have their own 30-second evaluation and 60-second Flat-encoding timeouts. The copied R3 commands below are shell equivalents of the actual child argv/environment/timeouts in r4/rerun/commands.json.

~~~sh
PROBES=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes
R=$PROBES/r4
PLUC=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc

timeout 30s python3 -B "$R/check_freshness.py"
timeout 20s git diff --exit-code e8a4794d6 HEAD -- src
timeout 10s "$PLUC" --version

# New Z/deferred recursion probes and paired measurements.
timeout 240s sh "$PROBES/run_ocaml.sh" "$R/z/probes.ml"
timeout 240s python3 -B "$R/z/evaluate.py"
timeout 240s sh "$PROBES/run_ocaml.sh" "$R/z/extra.ml"
timeout 240s python3 -B "$R/z/evaluate-extra.py"
timeout 240s sh "$PROBES/run_ocaml.sh" "$R/z/boundary.ml"
timeout 300s python3 -B "$R/z/evaluate-boundary.py"

# Actual list boundaries, x=1; both routes and raw output retained.
timeout 245s sh "$R/rerun/cost-hygiene/run_ocaml.sh" "$R/rerun/z-extra/lists.ml"
timeout 600s python3 -u "$R/rerun/z-extra/evaluate.py" list-probes.json 1
timeout 245s sh "$R/rerun/cost-hygiene/run_ocaml.sh" "$R/rerun/z-extra/singles.ml"
timeout 600s python3 -u "$R/rerun/z-extra/evaluate.py" single-probes.json 1

# Decisive full-O3 regression, runnable without OCaml.
timeout 30s "$PLUC" --costs-stdout "$R/z/delay-fanout-6-o3-disabled.uplc" --arg '(con integer 29)'
timeout 30s "$PLUC" --costs-stdout "$R/z/delay-fanout-6-o3.uplc" --arg '(con integer 29)'
timeout 30s "$PLUC" --costs-stdout "$R/rerun/z-extra/list32-blob32-o3-disabled.uplc" --arg '(con integer 1)'
timeout 30s "$PLUC" --costs-stdout "$R/rerun/z-extra/list32-blob32-o3.uplc" --arg '(con integer 1)'

# R3 generators were copied and redirected; both environment settings ran.
# Repeat these two invocations for each listed ML file:
# probes.ml opaque.ml small.ml budget.ml recursion.ml higher.ml
timeout 245s sh "$R/rerun/cost-hygiene/run_ocaml.sh" "$R/rerun/multiplicity/probes.ml"
timeout 245s env CABOL_DEBUG_UPLC_DISABLE=factor sh "$R/rerun/cost-hygiene/run_ocaml.sh" "$R/rerun/multiplicity/probes.ml"
# Corresponding evaluator scripts:
# evaluate.py evaluate-opaque.py evaluate-small.py evaluate-budget.py
# evaluate-recursion.py evaluate-higher.py
timeout 600s python3 -u "$R/rerun/multiplicity/evaluate.py"
timeout 245s sh "$R/rerun/cost-hygiene/run_ocaml.sh" "$R/rerun/multiplicity/diagnostics.ml"
timeout 245s sh "$R/rerun/cost-hygiene/run_ocaml.sh" "$R/rerun/cost-hygiene/hygiene.ml"
timeout 245s env CABOL_DEBUG_UPLC_DISABLE=factor sh "$R/rerun/cost-hygiene/run_ocaml.sh" "$R/rerun/cost-hygiene/hygiene.ml"
timeout 600s python3 -u "$R/rerun/cost-hygiene/evaluate_hygiene.py"

# Vault, native public route; exact environment wrapper is in results.txt.
timeout 90s python3 scripts/cost/measure.py --bindir _build/install/default/bin --pluc "$PLUC" --case fc05-karda-claim --out "$R/vault/measure.json" --work "$R/vault/work"
timeout 45s env CABOL_DEBUG_UPLC_DISABLE=factor _build/install/default/bin/karda compile examples/family/contracts/FC05-vault-claim-cancel/karda/claim.karda -o "$R/vault/factor-disabled.uplc"
timeout 60s /nix/store/g33vax2gr1mai9vlrg2zigd17xzvz4h7-ocaml-5.3.0/bin/ocaml "$R/vault/inspect.ml"
timeout 60s python3 "$R/vault/evaluate.py"

# Complete artifact attribution/regeneration; stored corpus arithmetic/sample.
timeout 1200s python3 -u "$R/artifacts/verify_artifacts.py"
timeout 15s python3 "$R/artifacts/verify_corpus.py"
~~~

The generator/evaluator checks above completed successfully except the explicitly documented default-arena case, subsequently successful at 2G. Their successful execution establishes the measured regressions, not a passing fee claim for HEAD.

## Backlog

No unrelated observation is used to block this review.

