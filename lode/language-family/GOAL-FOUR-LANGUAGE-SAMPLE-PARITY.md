# /goal — four-language sample-contract parity

Make PasCard, AdaBasic, CardaLog, and Karda ship equally credible, human-facing
sample-contract coverage. Work from the current durable repository state;
`lode/FULL-COMPLETION-STATUS.md` and the 2026-08-11 final-close decision memo
are authoritative. Preserve unrelated dirt and rejected forensic worktrees.
Never push, deploy, force, weaken tests, add attribution trailers, or touch
Blaster.

## Meaning of parity

Do not force identical syntax or byte-identical UPLC across different
languages. Require identical semantic portfolio cases, test vectors, evidence
schema, and acceptance strength. Each language must expose its honest native
syntax and public CLI route. Different artifact bytes and costs are expected.

The common portfolio is:

- FC01 vesting: mature claim accept; early/wrong claim reject.
- FC03 multisig: 2-of-3 accept; 1-of-3 reject; duplicate signer does not count
  twice; over-bound input fails closed.
- FC05 recovery vault: Claim accept/reject, Cancel accept/reject, unknown action
  reject.

Use the same canonical ScriptContext/Data vectors for all four languages after
S-02B.1. Every route must produce one retained artifact and record exact source,
pretty UPLC, compact UPLC, map, fingerprints/digests, runtime input/outcome,
cost or honest `Uncosted`, raw/validated Flat status, determinism, and exact
diagnostics. Library-only or generated-string coverage does not count as a
human sample.

Also retain one native showcase pair per language: PasCard Wirth/pattern or
bounded collection; AdaBasic structured control/map/residual loop; CardaLog
rule/NAF/bounded authorization; Karda schema/table/array fold. Each needs a
positive and negative outcome plus one located invalid-source diagnostic.

## Worker law and budget

Use gpt-5.6-luna as implementation workhorse through one reviewing
middle-manager per lane. This goal explicitly authorizes Luna for its bounded
FE sample/test/doc ACLs. A manager must create a fresh isolated worktree from
the recorded controller base, freeze a work order and ACL, dispatch Luna,
inspect full response/meta/stderr/diff, independently test, obtain fresh Sol
high/xhigh review for semantic work, and report only reviewed commits.

Use `PATH="/etc/profiles/per-user/$USER/bin:$PATH" KICKBACKS_TMUX=1` and the
model-fleet Codex dispatcher. Bound each dispatch by 2,400 seconds. Allow three
Luna attempts for S-02B.1 and K2C, two for L-C3D, two for the controller matrix,
and two per language sample lane. No artificial whole-goal time/token cap;
continue across goal turns. Bound every build/test command (normally 1,200
seconds; real PluC commands 600 seconds each), keep live logs, and never run two
implementers in one cwd.

Do not repeat the prior fail-fast breach. Enforce prerequisite integration
before dependent dispatch. A failed lane is not goal completion: preserve its
evidence, continue all independent work, obtain an architecture review, and
retry only with a materially different design. Declare success only when the
full parity matrix passes.

## Phase 0 — inventory and red matrix

Read project instructions, current readiness/completion ledgers, all four
example READMEs, Makefile example gates, S-02B.1/L-C3D/K2C evidence, S-03/S-04
evidence, and relevant history. Record HEAD, worktrees, dirt, processes, tools,
and baseline gates. Preserve existing files.

Create one declarative machine-readable matrix and a generated Markdown view.
For every language and sample record: source path, public command/selector,
language version, native/typed/backend route, FC/native category, positive and
negative vectors, expected exit/outcome/diagnostic, artifact fields, map, cost,
Flat state, and determinism gate. States may begin as `example`, `test-only`,
or `absent`; final acceptance permits only `example` for required cells. Add a
`make test-language-sample-parity` checker. It must execute public CLIs and
compare actual evidence, not trust prose, JSON claims, digests alone, library
shortcuts, or hand-authored UPLC.

First commit the truthful red inventory. Fix stale README counts and route
claims only when independently verified; specifically audit Karda's old
191-test claim and AdaBasic's nested identity examples outside the top-level
Make glob.

## Phase 1 — canonical ScriptInfo prerequisite

Close S-02B.1 before any retained-context semantic lane. Start from fresh code;
the rejected prototype is forensic only. Require canonical Spending ScriptInfo
tag 1/arity 2 and prior-accepted wrong-tag/arity/non-Constr negatives across all
three shared decoder paths. Implement one closed private validator binding per
final fragment, called after field-2 extraction and before business logic,
using only fresh private binders; measure and, if needed, fuse the immediate
field-head/unConstr chain.

Hard gates: strict compact `< 50,000`, pretty `<= 120,000`, structural
uniqueness, decode-once, private-name, determinism, backend, all four FE and
example suites, family gates, and real PluC validity. No cap increase. Integrate
only after fresh Sol xhigh PASS.

## Phase 2 — dependent semantic routes

After S-02B.1 integration, run L-C3D and K2C in separate worktrees.

L-C3D: migrate canonical contexts; use a strict evaluator classifier (true
only unit Success, false only actual Failure, fail on Unsupported/non-unit
Success); require reference/retained agreement and separate reference and UPLC
mutant sensitivities. Preserve alpha, reorder, NAF, bounds including zero deny,
identical-source determinism, parallel semantics, full CardaLog/examples/family
gates, and Sol PASS.

K2C: add public live `eval --fixture`/`cost --fixture` without widening the
public exhaustive command variant or changing legacy one-argument,
`--fixture`-filename, plan, audit, default, or diagnostic behavior. Use strict
depth/node-bounded JSON/Data parsing, validate before compile/serialize/PluC,
make process status dominate output, fail on setup/close/cleanup errors, and
test concurrency, malformed ScriptInfo, integer overflow, negative costs,
captured Data input, artifact identity, and fingerprint. Preserve exact
no-fixture bytes. Produce an accepted FC05 optimization or a measured,
reviewed no-win decision. Require deterministic full Karda/examples/family and
Sol PASS before integration.

## Phase 3 — four public sample lanes

After the routes they consume are integrated, dispatch one isolated Luna lane
per language. Prefer existing samples; avoid duplicate PasCard files. Add only
the smallest missing human sources, fixture JSON/Data, and expected-failure
sources needed to close every matrix cell. Public samples must use actual
files, selectors, and CLIs; they must not depend on test-only generated source.

Make example discovery recursive and manifest-driven where necessary. Positive
and negative samples need distinct gates. Use private unique output dirs; no
shared `/tmp/_cabol_example.uplc`, unchecked glob/process substitution, or
silent skips. Every sample assertion must check its stated artifact or runtime
outcome, not merely successful compilation. Preserve default/legacy behavior
and all approval boundaries.

Each language lane runs its focused parity tests, full FE suite, full recursive
examples, family portfolio/native identity, ACL/diff/trailer checks, and fresh
Sol review. Integrate in dependency order and rerun the matrix after each
commit.

## Phase 4 — integration and acceptance

Repair or reuse S-03/S-04 only as needed for one path-independent typed
cross-language receipt and safe recursive example driver. The receipt must bind
nominal language/route/version slots; exact retained bytes/digests; typed
runtime, cost, raw/validated Flat and double-CBOR states; and clean-rebuild
identity. Example discovery must fail closed and bounded HUP/INT/TERM cleanup
must not signal the parent.

In a clean checkout run bounded backend, all four FE suites, all recursive
positive and negative example gates, parity matrix, family portfolio, native
identity, validity/PluC, S-03/S-04, diff/trailer/prohibited-proof scans, and a
second clean rebuild comparison. Obtain one cleared-context Sol xhigh review
of the integrated tree and every coverage claim.

Final success requires all common FC01/03/05 and native-showcase cells to be
`example` with live evidence for all four languages; no required `test-only`,
`absent`, skipped, flaky, unsupported, or unreviewed cell remains. Update
READMEs, `LANGUAGE-READINESS.md`, and `FULL-COMPLETION-STATUS.md` only from
accepted evidence. Commit focused milestones. Report exact commits, commands,
timeouts, counts, artifact/cost/Flat facts, remaining non-goals, tracked-tree
cleanliness, and no-push confirmation.
