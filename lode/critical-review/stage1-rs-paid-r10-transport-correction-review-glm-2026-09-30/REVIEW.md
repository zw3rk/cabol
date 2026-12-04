# I-RS paid — independent review of the R10 transport correction order

**Verdict: REVISE.**

**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max. **Date:** 2026-09-30. Dispatched under the fourth review-provider
substitution (2026-09-28, GLM-5.3 max) recorded in the workspace instructions
(`AGENTS.md`/`CLAUDE.md`), per this review ask. Review laws unchanged: fresh context,
reviewer is not the author (order commit author: Moritz Angermann), verdict with
evidence, review recorded in the campaign dossier. This review authorizes nothing;
`execution_authorized = false` throughout.

**Document under review (base of record):**
`lode/language-family/locked-surface-migration-2026-09-14/INTEGER-RS-PAID-TRANSPORT-CORRECTION-ORDER-R10-2026-09-30.md`
at commit `ddf4b61cdcf579d65f79536aeba88f598d1208c3`, document SHA-256
`7fd594c258669bc1f21374dcfce391e67493b79ec68d567b415b5fc4ff16bd8b`
(verified: `git show ddf4b61cd:<path> | sha256sum` and working-tree `sha256sum` both
give this value; the working-tree copy is byte-identical to the commit; later branch
commits `c7e0bd6f3`… do not touch it).

**Review mode:** read-only. Git reads, hash computations, literal fence extraction
using the orders' own `body()`/L split convention, `python3` `compile()` AST checks,
and execution of the extracted T namespace-verification fragment against the live
preserved external namespace (that fragment performs only `lstat`/`stat`/`rglob`/
`read_bytes` — no writes). No builds, no parsers, no corpus execution, no writes
outside this dossier. Live-state inspection of the preserved `/private/tmp` roots was
read-only.

---

## Summary

The claimed defect is **real and confirmed**: the R9 frozen Appendix T's line-116
namespace-equality check is deterministically unsatisfiable, reproduced from the frozen
T's own bytes against the live preserved namespace. The corrected Appendix T is
**verified sound**: byte-exact one-filter-term delta, hash/size exact, AST-compiles,
and passes the complete namespace-verification block (root mode, inputs mode, top-level
namespace equality, all three FILES pins, all 33 static-input pins) against the live
preserved state, with **no weakening of any R9 constraint inside T**. The R9 order and
review references and the §3 preserved-state descriptions verify, with live
corroboration.

Two defects in the R10 order itself require revision before ACCEPT:

- **F-1 (blocking):** §4's transport instruction is **not mechanically executable as
  written** — the frozen R9 Appendix L cannot load the corrected Appendix T. Every
  consistent invocation either re-runs the defective frozen T or fails earlier.
- **F-2 (must fix):** §1 misquotes the frozen-T SHA-256 (tail wrong after 16 correct
  hex chars).

The corrected Appendix T itself (`393e23ad…`, 8465 bytes) needs no change; the revision
is to the order prose around it (§1 hash quote, §4 transport prescription), followed by
re-freeze and fresh review per the campaign's own law.

---

## Check 1 — frozen Appendix T extraction and identity

Extraction convention: the same split the orders themselves use (T's own `body()`
function, R9 order Appendix T script lines 76–79, and Appendix L's extraction line):
split the document on `"\n## Appendix T "`, then on `` "```python\n" ``, then on
`"\n```"`, append `"\n"`. This is exactly what L extracts and `execv`s, so the hash
below is the hash of the bytes L would run.

Command run:

```sh
git show 90219dc6beeecc0d1dc875754c5c767c674198b2:lode/language-family/locked-surface-migration-2026-09-14/INTEGER-RS-PAID-EXECUTION-DISPOSITION-ORDER-R9-2026-09-27.md \
| python3 -c '<split as above; report marker count/size/utf8/final-LF on stderr>' \
| sha256sum
```

Output: `marker_count=1 size=8446 bytes utf8=ok final_lf=True`, and

```
5a64f0cb82bdca9d87bef02cbd141b2ec33dc326bbd29166a4b5b1fc5f62eea9  -
```

This matches the R9 order's own frozen pin at its line 1457 verbatim ("Size: **8446
bytes**. SHA-256: `5a64f0cb82bdca9d87bef02cbd141b2ec33dc326bbd29166a4b5b1fc5f62eea9`")
and the ask's truncated form (`5a64f0cb82bdca9d`). It does **not** match the R10
order §1's full quote — see finding F-2.

**PASS** (frozen T identity independently reproduced).

## Check 2 — defect reproduction

Harness: extracted the frozen T from the R9 order commit (Check 1 bytes); `exec`'d its
side-effect-free prefix (shebang through `def alarm`, i.e. everything before
`signal.signal(…)`: imports, constants `REPO/EXT/DEST/BASE/ACTUAL/DOC/REVIEW/STATE`,
`INPUT_SHA`, `FILES`, `need`, `sha`, `git`, `body`); then `exec`'d the frozen T's own
namespace-verification fragment — script lines 108–125, from `observed = {` through
the final `'static input: '` need — against the **live** preserved external namespace
`/private/tmp/stage1-rs-paid-measurement-r9-20260927` (read-only; the fragment only
reads). The frozen T's `EXT` constant is exactly that path, so no rebinding was needed.

Results (verbatim from the run):

```
=== FROZEN (R9): fragment = script lines 108-125 (observed -> INPUT_SHA loop) ===
result: RuntimeError: external namespace
observed key count: 38 (incl '.')
frozen line-116 filter set    = ['admission.json', 'inputs', 'measure.py', 'outer-supervisor.py']
corrected line-116 filter set = ['admission.json', 'measure.py', 'outer-supervisor.py']
set(FILES)                    = ['admission.json', 'measure.py', 'outer-supervisor.py']
frozen set == set(FILES): False ; corrected set == set(FILES): True
```

Mechanism confirmed end to end:

- `EXT.rglob('*')` on the live namespace yields 37 relative keys — the three FILES,
  33 `inputs/<name>` keys, **and the bare directory key `inputs`** (observed has 38
  keys including the manually added `'.'`).
- Script line 114 = `need(observed['.'] == dict(directory=True, mode=0o700), 'external
  root mode')`; line 115 = `need(observed.get('inputs') == dict(directory=True,
  mode=0o700), 'inputs root mode')` — line 115 **requires** the `inputs` key present
  (as a 0700 directory), which is precisely what makes line 116 unsatisfiable.
- Script line 116 (frozen): `need({k for k in observed if k != '.' and not
  k.startswith('inputs/')} == set(FILES), 'external namespace')` — the bare `inputs`
  key survives the filter, so the set has four members and can never equal
  `set(FILES)`. **Deterministically unsatisfiable whenever `inputs/` exists**, and
  lines 114–115 (plus duty 2 of the R9 order) mandate that it exists.

The failure precedes T's first filesystem write (`os.umask` is script line 126,
`DEST.mkdir` line 127), so the R10 §1 claim "T failed at its own line-116 check before
any write … No execution attempt was consumed" is structurally sound and corroborated
live: no `execution/`, `outer/`, or `run/` in the external namespace, checkout `_build`
absent, fresh roots exactly empty (see Check 5). The controller's contemporaneous
record (`R9-PRELAUNCH-RECORD-AND-T-BLOCKER-2026-09-29.md`, commit `1bc9318f7`, content
SHA-256 `d46c987bb781af1920638ccf2c2505dc47fa849dc8d8895de1935ef46afaac5e`) reports
the same reproduction and the same LHS/RHS sets.

**PASS** (defect reproduced from the frozen T's own bytes, deterministically).

## Check 3 — corrected Appendix T extraction and identity

Same extraction from the R10 order at `ddf4b61cd`:

```
CORRECTED-T: marker_count=1 size=8465 bytes utf8=ok final_lf=True
393e23ad4204089db56ed321ff1b270cd8d41354e141cfa18337f7f54a00d33c  -
```

Matches §2 (R10 order line 29) and the Appendix T header claim (line 66: "Size:
**8465 bytes**. SHA-256: `393e23ad…d33c`") exactly, including final LF and valid
UTF-8. **PASS**.

## Check 4 — delta and compilability

`diff -u <(frozen extraction) <(corrected extraction)` produced exactly one hunk with
exactly one changed line — script line 116:

```diff
-need({k for k in observed if k != '.' and not k.startswith('inputs/')} == set(FILES),
+need({k for k in observed if k != '.' and not (k == 'inputs' or k.startswith('inputs/'))} == set(FILES),
      'external namespace')
```

No other byte differs; sizes 8446 → 8465 (+19 bytes = the added `(k == 'inputs' or `
term plus the closing paren). This is exactly the delta §2 claims ("one filter term…
No other byte changes").

Compile check, run in the form the review ask names, fed with the extracted corrected
T bytes via stdin:

```sh
git show ddf4b61cd:<R10 order path> | python3 -c '<extract>' \
| python3 -c 'compile(open("/dev/stdin").read(), "T", "exec")' && echo OK
```

Output: `CORRECTED-T COMPILES: exit 0` (no exception). The frozen T also compiles
(exit 0) — the defect is semantic, not syntactic. `INPUT_SHA` has exactly **33**
entries (programmatically counted), matching §1/§3's "33". **PASS**.

Additionally, the corrected T's fragment (same lines 108–125) executed against the
live namespace: **no exception — all namespace checks pass**, including the three
FILES pins (sizes/hashes/modes) and all 33 static-input pins. The fix is not merely
satisfiable; it verifies clean against the actual preserved prelaunch state.

## Check 5 — references and preserved-state descriptions

- **R9 order commit/doc hash:** `git show 90219dc6…:<R9 order path> | sha256sum` =
  `e218cb44b711fc2c08285fe6ec674c128438fa63b72ba32e055b17602839a194` — matches the
  R10 header (lines 4–5). The R9 order's parent is `83f5492e63fc2cdb240d136a57e903b66928cb9a`
  (= T's `BASE`), and `git diff --name-status 83f5492e 90219dc6` is exactly
  `A <R9 order path>` (= T's document-ACL check). **Verified.**
- **R9 review:** commit `e6fbb8976a3606a86bae8e9d738a1037887c8367`, sole parent
  `90219dc6` (= T's review-parent check); adds only the dossier
  (`REVIEW.md`, `SHA256SUMS`); `git show e6fbb8976:…/stage1-rs-paid-r9-execution-order-review-kimi-2026-09-27/REVIEW.md
  | sha256sum` = `0f754b68720685108581bf67d2f46ee487dbb433ed8704557852e925def9f7aa` —
  matches the R10 header exactly; dossier verdict **ACCEPT** (reviewer
  moonshot-kimi/k3, 2026-09-27, fresh context, reasoning max). **Verified.**
- **T's retained-state pin:** `retained-state.json` at `624c1810` (ACTUAL) and at
  `83f5492e` (BASE) both hash `7f5833a3d9eb98a28ef49c5d68529611a7c350dbf5706e79c33aa8b7a20b9771`
  — matching the corrected T's pin. **Verified.**
- **§3 preserved-state descriptions vs the R9 order** (its "Exact roots and
  preservation" section, lines 84–200, and prelaunch duties 1–4): checkout path, HEAD
  `64704bf901cd85bbefdcd166fc7fcb59090bfbb4`, clean projection 6498978 bytes /
  `f63cdf4a688ab9c9…` with the R-2 reflog exclusion, the three-file overlay status,
  external namespace entries and pins (33 inputs; `measure.py` 25278/`27f38a89…`;
  `admission.json` 711/`1837a593…`; `outer-supervisor.py` 25574/`9278b099…`), both
  fresh roots (0700, empty), and the order worktree/branch — every item matches the
  R9 order's text. **Verified textually.**
- **Live corroboration (read-only, this host, 2026-09-30):**
  - `/private/tmp/stage1-rs-paid-measurement-r9-20260927`: root `drwx------` (0700);
    contains exactly `admission.json` (711, 0600), `inputs/` (0700), `measure.py`
    (25278, 0600), `outer-supervisor.py` (25574, 0600); no `execution/`, `outer/`,
    `run/`. All three FILES hashes match the pins; `inputs/` has 33 files, **all 33
    match `INPUT_SHA`**; inputs dir mode 0700.
  - Receipt root and controller handoff root: both `drwx------`, exactly empty.
  - Checkout `/private/tmp/cabol-stage1-rs-paid-measurement-r9-20260927`:
    `git rev-parse HEAD` = `64704bf901cd85bbefdcd166fc7fcb59090bfbb4`;
    `git status --porcelain` (with `--no-optional-locks`) is exactly
    ` M Makefile`, ` M test/backend/dune`, `?? test/backend/test_residual_paid_integer.ml`;
    no `_build/`.
  - Order worktree `/private/tmp/cabol-stage1-rs-paid-r9-order-20260927`: branch
    `stage1/rs-paid-r9-order-20260927`, HEAD `e6fbb8976`.
- **Not independently recomputed:** the clean-projection hash (see "Not checked").

**PASS** (with the live-state corroboration above; one sub-item not recomputed, noted).

## Check 6 — no weakening of R9 constraints

- The corrected T differs from the frozen T by **exactly one filter term on script
  line 116** (Check 4). Every other check is byte-identical: the argv-syntax and
  git-authentication block (script lines 89–98: order/review hash equality, author
  parent, document ACL, review parent), the transport-cwd check (line 88), the
  supervisor fence identity for Appendix S (lines 99–101), the accepted external
  baseline / retained-state pin (103–105), the external-root and namespace-structure
  checks (106–107), the observed-building loop and unsafe-static-input check
  (108–113), the root/inputs mode requirements (114–115), the FILES pins (118–119),
  the inputs-namespace set equality and all 33 per-input mode/hash pins (120–125),
  the umask/`DEST.mkdir`/exclusive-copy/transport-namespace checks (126–138), and the
  `execution_authorized=False` output schema.
- The filter change **excludes only the bare `inputs` key** from the top-level set
  equality. It does not loosen anything: `inputs` must still be present as a 0700
  directory (line 115); a top-level `inputs` that is a file fails line 115, and a
  symlink fails the `p.resolve(strict=True) == p` check inside the loop; the complete
  contents of `inputs/` remain exactly pinned (set equality plus per-file 0600/hash,
  lines 120–125); and any other unexpected top-level entry (e.g. `inputsx`) still
  fails line 116. The corrected check is the intended check, now satisfiable.
- §3 preserves all R9 preservation, static-input, and authorization constraints
  ("remain binding unchanged"), matching the R9 order's text; §4 reaffirms the R9
  execution protocol, process bounds, authorization schema, lease requirements, and
  preservation checks. The corrected T's `INPUT_SHA`, `FILES`, `DOC`, `REVIEW`,
  `BASE`, `ACTUAL`, `STATE` constants are unchanged — the authenticated sources are
  exactly the R9 order and R9 review.
- **One exception, which is finding F-1:** the R9 execution protocol's transport
  clause ("no alternative loader or source wrapping beyond exact L") cannot apply
  unchanged, because exact L cannot deliver the corrected T. §4's claim that the
  transport is re-run "exactly as the R9 order prescribes" is internally inconsistent
  with its own parenthetical.

**PASS for the corrected Appendix T itself; the "protocol unchanged" claim in §4
fails on the loader clause (F-1).**

---

## Findings

### F-1 (blocking — must fix before ACCEPT): §4's transport instruction is not mechanically executable as written

§4 (R10 order lines 57–62) directs: "the controller re-runs the L→T transport exactly
as the R9 order prescribes (Appendix L loading the corrected Appendix T from **this**
order's commit)". The frozen Appendix L cannot do this. Evidence:

1. **L's bytes** (R9 order lines 1600–1612, extracted and hash-verified: 711 bytes,
   SHA-256 `87df53f66d7df62ee375f7f9281d9758d23a4cd7ec65eff182205f315ae49e26`) hardcode
   `p = 'lode/…/INTEGER-RS-PAID-EXECUTION-DISPOSITION-ORDER-R9-2026-09-27.md'`, run
   `git show <argv[1]>:p`, require `sha256(stdout) == argv[2]`, extract Appendix T
   **from that document**, and `os.execv(…, ['-B','-c', <T source>, *sys.argv[1:]])` —
   passing its own argv through. L never references a T hash; T's bytes are
   authenticated only through the order-document hash.
2. **The corrected T pins its argv to the R9 order chain.** Its script lines 89–98
   require, with honest actual data (the R9 order's own law: "All four variable
   arguments are actual accepted commit/hash data"), `order = 90219dc6` (parent must
   be `BASE = 83f5492e` — verified; `git diff --name-status BASE order` must be
   exactly `['A\t' + DOC]` — verified; `review`'s parent must be `order` — verified
   for `e6fbb8976`), `order_sha = e218cb44…`, `review = e6fbb8976`,
   `review_sha = 0f754b68…`. The document at `90219dc6:<R9 path>` is the R9 order,
   whose Appendix T is the **frozen** (defective) T. So exact-L with the only
   admissible argv extracts and `execv`s the frozen T — the transport fails again at
   line 116. This is exactly what happened on 2026-09-29 (prelaunch record `1bc9318f7`).
3. **Pointing L at the R10 order commit fails earlier:** the R9 order document does
   not exist in `ddf4b61cd`'s tree — `git cat-file -e ddf4b61cd:<R9 path>` fails
   ("path … does not exist"); the R-series orders live on the order-worktree branch
   (`stage1/rs-paid-r9-order-20260927`), not on this integration branch. L's
   `git show <R10-commit>:<R9 path>` aborts before any extraction.
4. **Rebinding L's document path to the R10 order** (the natural reading of "Appendix
   L loading the corrected Appendix T from this order's commit") with R10-order argv
   does `execv` the corrected T, but the corrected T then fails its own
   `doc = git('show', order + ':' + DOC)` at script line 93 (`order = ddf4b61cd`,
   `DOC` = the R9 path, absent at that commit) — 'Git source read failed'. For the
   corrected T to pass its own checks it must receive the **R9** argv
   (`90219dc6, e218cb44…, e6fbb8976, 0f754b68…`), which no form of the frozen L can
   combine with loading the corrected T. (All other preconditions of the corrected T
   were individually verified to pass — Check 5 — so the loader is the only gap.)

Therefore "re-runs the L→T transport **exactly as the R9 order prescribes**" and
"Appendix L loading the corrected Appendix T from this order's commit" are mutually
unsatisfiable, and the R9 order admits "no … alternative loader or source wrapping
beyond exact L". A controller following §4 literally either re-runs the defective
frozen T (no progress; the order fails its purpose) or improvises an unfrozen,
unreviewed loader in violation of the protocol R10 claims applies unchanged.

**Required fix:** revise §4 to prescribe and freeze the actual transport mechanism —
most naturally an Appendix L′ with exact bytes and hash that authenticates the R10
order document at its commit (`ddf4b61cd`, `7fd594c2…` — reachable from the order
worktree; verified: `git -C /private/tmp/cabol-stage1-rs-paid-r9-order-20260927 show
ddf4b61cd:<R10 path> | sha256sum` = `7fd594c2…`) and `execv`s the corrected Appendix T
with the R9 order/review argv (`90219dc6, e218cb44…, e6fbb8976, 0f754b68…`), together
with an explicit clause superseding R9's exact-L requirement for this single
substitution (the R8→R9 new-reviewed-disposition precedent), and a statement of how
the L′-based invocation appears in the R9 transport-record schema
(`cabol.rs-paid-r9-source-transport.v1`, `argv` "including L"). Alternatively re-issue
the corrected T to authenticate the R10 order/review chain directly — a larger delta
than the one-term fix this order froze, and unnecessary. The corrected Appendix T
bytes (`393e23ad…`) themselves need no change.

### F-2 (must fix): §1 misquotes the frozen-T SHA-256

R10 order line 12 quotes the frozen T as SHA-256
`5a64f0cb82bdca9d2a17e2a26b74daa368385a68c23e34ecf3ffdcce21b9ec28`. The true value —
pinned by the R9 order itself at its line 1457 and independently recomputed in Check 1
from the R9 order's Appendix T bytes (8446 bytes) — is
`5a64f0cb82bdca9d87bef02cbd141b2ec33dc326bbd29166a4b5b1fc5f62eea9`. The first 16 hex
characters are correct; the remaining 48 are wrong (a garbled tail, not a different
object). In a hash-pinned instrument whose transports reject a single wrong hex
character this must be corrected; and §4's instruction to substitute "the frozen-T
hash … in every check that references it" becomes ambiguous if the order's own quote
of that hash is wrong. (The R10 commit message and the prelaunch record both use the
unambiguous truncated form `5a64f0cb`.) One-line fix in §1.

### F-3 (minor, non-blocking): §1 line-number phrasing

§1 says "Lines 114–115 require `inputs/` present with mode 0700". Script line 114
pins the **external root** mode (0700); only line 115 concerns `inputs/` (present,
directory, 0700). The substantive claim — line 115 forces the bare `inputs` key into
`observed`, which line 116's frozen filter cannot exclude — is correct. Same phrasing
appears in the prelaunch record. Cosmetic precision fix only.

### Verified sound (no action)

- **P-1:** The claimed defect is real, deterministic, and reproduced from the frozen
  T's own bytes against the live preserved namespace (Check 2). The "no execution
  attempt consumed" account is structurally sound (failure precedes `DEST.mkdir`) and
  live-corroborated.
- **P-2:** The corrected Appendix T is the exact one-term fix (Check 4), hash- and
  size-exact (Check 3), AST-compiles, and passes the complete namespace-verification
  block against the live preserved state, including all 33 static-input pins.
- **P-3:** No weakening (Check 6): `inputs/` presence/mode and contents remain pinned
  exactly as in R9; the corrected filter excludes only the bare directory key.
- **P-4:** R9 order/review references and §3 preserved-state descriptions verify, with
  full live corroboration of the reusable prelaunch state (Check 5).

---

## Not checked (stated honestly)

- **Clean-projection recompute** (6498978 bytes / `f63cdf4a688ab9c9…`): not
  independently recomputed — it requires reimplementing Appendix S's
  `checkout_projection` serialization over 26756 entries, outside this review's
  read-only scope. Relied on: the R9 order's frozen baseline, §3's "recomputed and
  verified 2026-09-29" claim, and the prelaunch record's byte-exact recompute claim.
  Live HEAD, overlay status, and external namespace were verified instead.
- **End-to-end run of the corrected T:** not run (its remaining steps write `DEST`
  into the live external namespace and require the transport cwd/argv; running them
  would mutate preserved state). Its complete namespace-verification block was
  executed read-only, and every git-authentication precondition was verified
  individually.
- **The 2026-09-29 failed-transport transcript** (original request/result objects):
  not available to this review; §1's account is corroborated by the committed
  prelaunch record (`1bc9318f7`) and the live post-run state, not by the raw
  transcript.
- **R9 Appendix S (supervisor) internals** and the R8 retained artifacts beyond the
  `retained-state.json` pin: not re-reviewed — unchanged by this order (byte-diff
  verified) and covered by the R9 review.
- **The 33 INPUT_SHA pins against their named git blobs:** verified against the live
  namespace (all 33 match), not re-derived from the blobs (R9 author verification and
  R9 review territory; R10 changes `INPUT_SHA` not at all).

---

## Verdict rationale

The heart of the order — the defect diagnosis and the corrected Appendix T — is
verified correct beyond reasonable doubt. But this order exists to authorize exactly
one action (§4: transport the corrected T, then launch), and as written §4 cannot be
executed: the frozen L it invokes cannot load the corrected T, and every honest
invocation either fails or re-runs the defective frozen T. Freezing that instruction
under ACCEPT would leave the campaign blocked with a consumed review, or force the
controller to improvise an unfrozen loader in violation of the protocol the order
claims applies unchanged. Together with the frozen-T hash misquote (F-2) — in a
campaign where hash exactness is the entire transport discipline — this requires
**REVISE**: fix §1's hash quote and §4's transport prescription (freeze an L′ or
equivalent, superseding R9's exact-L clause for this substitution), re-commit, and
obtain a fresh independent review. The corrected Appendix T bytes (`393e23ad…`,
8465 bytes) are sound and should be carried into the revision unchanged.
