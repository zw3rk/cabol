# /goal — four-language final close

Finish the remaining PasCard, AdaBasic, CardaLog, and Karda work from the live
repository state. `lode/FULL-COMPLETION-STATUS.md` is authoritative;
`FOUR-COMPLETE-STATUS.md` is historical. Preserve unrelated work. No push,
deployment, force operations, trailers, weakened tests, or inflated claims.
Use bounded commands, TDD, focused commits, and fail-closed gates.

## Preflight and workers

Read project instructions, applicable `CONTEXT.md`, the live completion and
readiness ledgers, four example READMEs, L-C3D/K2C work orders, and S-03/S-04
evidence. Record HEAD, dirt, worktrees, processes, tool versions, and baseline
tests. Rejected candidates are forensic-only. Do not touch Blaster.

Use gpt-5.6-luna as implementation workhorse through one reviewing
middle-manager per independent lane. Each manager creates a fresh isolated
worktree, freezes ACL and budgets, dispatches Luna, reviews its complete output
and diff, independently tests it, and reports only reviewed commits. Use:

`PATH="/etc/profiles/per-user/$USER/bin:$PATH" KICKBACKS_TMUX=1`

`timeout 1800 ~/.grok/skills/model-fleet/scripts/dispatch-codex.sh --model gpt-5.6-luna --mode impl --effort high --cwd <wt> --prompt-file <wo>`

At most two Luna attempts per lane. Exit 0 is not acceptance. Obtain fresh Sol
high/xhigh review for every semantic lane and the final combined diff. Never
share an implementer cwd.

## Ordered work

1. **Coverage.** Create a checked matrix per language covering native syntax,
typed IR, FC01/03/05, maps, format/check/compile, retained eval/cost,
accept/reject, diagnostics, determinism, and human examples. Mark example,
test-only, or absent. Avoid duplicate PasCard samples. Fix stale READMEs. Add
the smallest public-CLI samples and expected-failure examples needed so
CardaLog native bounded-auth and Karda canonical/live routes are not test-only.
Every sample must assert its claimed artifact or outcome.

2. **S-02B.1 — authorized here.** Require canonical Spending ScriptInfo tag
1/arity 2. First prove wrong-purpose/malformed inputs currently pass, then add
their rejection and canonical positives. Keep the 50,000-byte compact ceiling;
stop honestly if it cannot hold. Run backend, four FE/example, family, and real
PluC validity gates.

3. **CardaLog L-C3D.** Execute the preserved WO from scratch. Prove genuine
alpha equivalence with reference and UPLC witnesses, semantic-mutant rejection,
valid reordering, unsafe negation, duplicate/bound policy including zero deny
facts, identical-source determinism, and parallel semantic outcomes. Do not
change product policy to satisfy a diagnostic.

4. **Karda K2C.** Add strict public `eval --fixture` and `cost --fixture` over
explicit live inputs and one retained artifact. Use strict JSON; validate before
compile/serialize/PluC; process status dominates output; cleanup failures fail.
Preserve no-fixture bytes. Record honest cost/`Uncosted` and Flat status. Also
produce an evidence-backed FC05 optimization or measured no-win decision.

5. **S-03/S-04.** Repair the cross-language artifact harness: bound nominal
slots, exact route/version labels, path-independent provenance, exact bytes and
digests, typed runtime/cost/Flat fields, and clean-rebuild comparison. Repair
`compile-examples` with private outputs, fail-closed discovery, one-time PATH
resolution, and bounded HUP/INT/TERM cleanup. The real corpus must pass without
a shared `/tmp` output.

## Acceptance

In a clean checkout run bounded backend, all FE suites, all examples, family
portfolio, native identity, validity/PluC, coverage, S-03, and S-04 gates. Get a
cleared-context Sol review. Update the live completion/readiness ledgers only
from accepted evidence. Keep existing default/legacy policies unchanged;
general Pascal, Datalog, K/q/SQL, and FE LSPs remain non-goals. If a gate cannot
close within budget, commit an evidence-backed decision memo and stop without
claiming completion.
