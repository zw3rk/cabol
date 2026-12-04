# I-RS paid — independent re-review of the REVISED R10 transport correction order

**Verdict: REVISE.**

**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max. **Date:** 2026-09-30. Dispatched under the fourth review-provider
substitution (2026-09-28, GLM-5.3 max) recorded in the workspace instructions
(`AGENTS.md`/`CLAUDE.md`), per this review ask. Review laws unchanged: fresh context,
reviewer is not the author (revision commit author: Moritz Angermann), verdict with
evidence, review recorded in the campaign dossier. This review authorizes nothing;
`execution_authorized = false` throughout.

**Document under review (base of record):**
`lode/language-family/locked-surface-migration-2026-09-14/INTEGER-RS-PAID-TRANSPORT-CORRECTION-ORDER-R10-2026-09-30.md`
at commit `e685f3204bfa2da94aabbe67ca2e8fc0a51f500e` (sole parent
`b3c202e8d231008bba6d002cc503588c8e5f7377`), document SHA-256
`b3d29c76e9aaae8721e404eb57a2350d48e0508c047fc189d401a45edd260fb5`
(verified: `git show e685f3204:<path> | shasum -a 256` and working-tree
`shasum -a 256` both give this value; `git diff e685f3204 -- <path>` is empty, so the
working-tree copy is byte-identical to the commit).

**Prior review (context, base of the three findings):**
`lode/critical-review/stage1-rs-paid-r10-transport-correction-review-glm-2026-09-30/REVIEW.md`
(verdict REVISE; F-1 blocking transport non-executability, F-2 frozen-T hash misquote,
F-3 lines-114/115 phrasing). All line references to "the R10 order" below are to the
revised document at `e685f3204` (working-tree line numbers); all references to "the R9
order" are to `INTEGER-RS-PAID-EXECUTION-DISPOSITION-ORDER-R9-2026-09-27.md` at
`90219dc6beeecc0d1dc875754c5c767c674198b2`.

**Review mode:** read-only. Git reads, hash computations, fence extraction using the
orders' own `body()`/L split convention, `python3` AST compile, faithful simulation of
Appendix L′ with `os.execv` intercepted, read-only execution of the corrected Appendix
T's complete verification prefix (everything before its first write, i.e. before
`os.umask(0o077)`), and static reproduction of the R9 supervisor's
`'exact transport request'` predicate from its extracted source. No builds, no parsers,
no corpus execution, no writes outside this dossier. Live-state inspection of the
preserved `/private/tmp` roots was read-only.

---

## Summary

Of the three prior findings: **F-2 is fixed** (the frozen-T SHA-256 quote now matches
the R9 order's own pin and my independent recomputation), **F-3 is fixed** (the
lines-114/115 phrasing is now precise and matches the frozen T's actual checks), and
the **corrected Appendix T is carried byte-identically unchanged** (8465 bytes,
`393e23ad…d33c`; AST-compiles; its complete verification block passes against the live
preserved namespace with the R9 argv). No R9 constraint is weakened inside T, §2 or §3.

But **F-1 is not fixed**, and the revision introduces one new must-fix defect:

- **N-1 (blocking):** the revised §4 transport prescription is **still not mechanically
  executable**. L′ (as frozen) passes its own argv through to T
  (`os.execv(…, […, *sys.argv[1:]])`), and §4 puts `R10_COMMIT`/`R10_SHA` in T's
  `order`/`order_sha` slots. Executed exactly as prescribed, T fails immediately at its
  first git-source read (`Git source read failed: ('show', 'e685f3204…:<R9 order
  path>')` — the R9 order document does not exist at the R10 commit). Invoking L′ with
  the R9 argv instead crashes L′ itself (`CalledProcessError`; the R10 order document
  does not exist at `90219dc6`). **No invocation exists that satisfies both L′ and T**
  (proof and runs below). The §4 parenthetical "T authenticates the R9 order and review
  via its argv" is false as prescribed for slots 1–2.
- **N-2 (blocking, new — deeper than the prior review's F-1):** even a loader that
  correctly delivered the R9 argv to the corrected T would not complete the R9
  protocol. The R9 supervisor (Appendix S, R9 order lines 1222–1225) — which the
  corrected T copies verbatim as `execution/supervisor.py`, whose identity T itself
  pins, and which the R9 protocol launches (R9 order line 433) — **mechanically
  requires the transport record's argv to be exactly** `['python3','-B','-c', <frozen
  R9 Appendix L source>, 90219dc6…, e218cb44…, e6fbb8976…, 0f754b68…]`. Any L′-based
  transport (which §4 explicitly prescribes recording: "including the L′ source bytes
  as the `-c` argument") is rejected by this frozen check — the supervisor enforces the
  R9 exact-L requirement that §4's prose purports to supersede, and it pins the exact
  transport invocation that deterministically fails at the frozen T's line 116. The
  order's one-term corrected-T delta is therefore structurally insufficient: **no
  transport that delivers the corrected T can produce a transport record the unchanged
  R9 supervisor will accept.** A prelaunch supervisor failure consumes the single
  execution attempt (R9 order lines 168–171, 560).
- **N-3 (must fix):** L′'s pinned identity **does not match its fenced bytes**. The
  order claims "The delta from the frozen Appendix L (87df53f6, 711 bytes) is exactly
  the document path (R10 instead of R9). Size: **711 bytes**. SHA-256:
  `b0cfe385…`" — but the L′ fence as committed contains a trailing blank line (R10
  order line 85) that the frozen R9 L fence does not have, so under the campaign's own
  extraction convention (the same split L′ itself uses for T, and the same one under
  which the R9 L pin of 711/`87df53f6…` verifies) the L′ bytes are **712 bytes,
  SHA-256 `f56e11e5e8f53fe0640aa3548764c049a27dbfc9f37f985bf905312cd6e1230c`**. The
  pinned 711/`b0cfe385…` matches only the blank-line-stripped variant. Same defect
  class as the original F-2 (identity quote vs bytes), which this campaign treats as
  must-fix.

The corrected Appendix T itself (`393e23ad…`, 8465 bytes) needs no change; the heart of
the order (defect diagnosis + corrected T) remains verified sound. The failure is in
the transport/protocol layer around it, which the revision still does not make
executable end to end.

---

## Verification of the three prior findings

### F-2 (frozen-T SHA misquote) — FIXED

R10 order lines 11–12 now quote the frozen T as SHA-256
`5a64f0cb82bdca9d87bef02cbd141b2ec33dc326bbd29166a4b5b1fc5f62eea9`. Verified three ways:

1. **R9 order's own pin** (at `90219dc6`, line 1457): "Size: **8446 bytes**. SHA-256:
   `5a64f0cb82bdca9d87bef02cbd141b2ec33dc326bbd29166a4b5b1fc5f62eea9`." — identical.
2. **Independent recomputation**: extracted the frozen Appendix T from the R9 order at
   `90219dc6` per the orders' own split convention (split `"\n## Appendix T "`, then
   `` "```python\n" ``, then `"\n```"`, append `"\n"`): `size=8446`,
   `sha256=5a64f0cb82bdca9d87bef02cbd141b2ec33dc326bbd29166a4b5b1fc5f62eea9` — identical.
3. The old wrong tail (`5a64f0cb82bdca9d2a17…`) no longer appears anywhere in the
   revised document (checked programmatically).

**PASS — F-2 fixed.**

### F-3 (lines 114–115 phrasing) — FIXED

R10 order line 16 now reads: "Line 115 requires `inputs/` present (directory, mode
0700); line 114 is the external-root mode check." Verified against the frozen T's
actual script lines (extracted from the R9 order at `90219dc6`):

```
frozen T script line 114: need(observed['.'] == dict(directory=True, mode=0o700), 'external root mode')
frozen T script line 115: need(observed.get('inputs') == dict(directory=True, mode=0o700), 'inputs root mode')
```

The revised phrasing is now exact: 114 pins the external root mode; 115 requires
`inputs` present as a 0700 directory. **PASS — F-3 fixed.**

### Corrected Appendix T carried unchanged — VERIFIED

- Extracted from the R10 order at `e685f3204`: `size=8465`,
  `sha256=393e23ad4204089db56ed321ff1b270cd8d41354e141cfa18337f7f54a00d33c`.
- Extracted from the prior revision at `ddf4b61cd`: identical values; byte-compare
  (`corrT_new == corrT_old`) → **True**. Working tree = commit (doc-level hash equal).
- Full-source `compile(…, 'exec')` → OK; `INPUT_SHA` has exactly **33** entries
  (counted programmatically).
- Diff frozen T → corrected T is exactly one hunk, one changed line (script line 116):
  the filter term `not (k == 'inputs' or k.startswith('inputs/'))` — the same one-term
  delta §2 claims, re-verified on the current bytes.
- The corrected T's complete verification prefix (everything before
  `os.umask(0o077)` — cwd check, argv checks, the full git-authentication block,
  retained-state pin, supervisor fence identity, and the whole namespace/FILES/
  33-static-input block) **passes against the live preserved namespace and live git
  state when given the R9 argv** (run read-only from the order worktree; see N-1 for
  the argv detail). This reproduces the prior review's soundness result on the revised
  document's bytes.

**PASS — corrected T unchanged and sound.**

### No R9 constraint weakened — VERIFIED (within T, §2, §3; see N-2 for the protocol layer)

- The corrected T is byte-identical to the prior reviewed version → no change inside T.
- `git diff ddf4b61cd e685f3204 -- <R10 order>` contains exactly two hunks: §1 (hash
  quote + phrasing) and §4 rewritten + Appendix L′ inserted. **§2, §3 and the whole
  Appendix T block are untouched.**
- §3 still ends "All R9 preservation, static-input, and authorization constraints
  remain binding unchanged."
- §4's supersession is properly scoped in prose: "The R9 order's exact-L requirement is
  **superseded for this single substitution** by L′; every other R9 constraint
  (authorization schema, lease requirements, preservation checks, execution protocol,
  process bounds) applies unchanged."
- The prior §4's clause "substituting this order's corrected-T hash for the frozen-T
  hash in every check that references it" was dropped. Harmless: the only reference to
  the frozen-T hash anywhere in the R9 order is its own Appendix T pin (line 1457;
  verified by grep) — no R9 protocol step references it mechanically, and T
  authenticates through the order-document hash, not its own pin.
- The prior §4's "then supplies the six `execution/` files and launches once" is folded
  into the "applies unchanged" clause plus the R9 protocol text (R9 order lines
  168–171, 336–343). Not a weakening.

**PASS as to the document's own text — but see N-2: the "execution protocol applies
unchanged" claim is internally inconsistent with the L′ substitution, because that
protocol's frozen supervisor mechanically rejects any L′-based transport record.**

---

## Findings

### N-1 (blocking — F-1 not fixed): §4's L′-based transport is still not mechanically executable

**The mechanics, established by execution:**

1. **L′ works up to the execv.** Simulated L′'s exact fenced bytes from the order
   worktree (`os.chdir('/private/tmp/cabol-stage1-rs-paid-r9-order-20260927')`,
   `os.execv` intercepted) with §4's argv
   `(e685f3204…, b3d29c76…, e6fbb8976…, 0f754b68…)`:
   - `git show e685f3204:<R10 path>` succeeds; SHA-256 matches `argv[2]` →
     authentication passes.
   - The R10 document contains exactly one `b'\n## Appendix T '` marker (counted: 1) →
     extraction is unambiguous.
   - The extracted source is exactly the corrected T: `size=8465`,
     `sha256=393e23ad4204089db56ed321ff1b270cd8d41354e141cfa18337f7f54a00d33c`.
   - The execv argv passes through L′'s own four data arguments unchanged
     (L′ line: `os.execv(sys.executable,[sys.executable,'-B','-c',s.decode(),*sys.argv[1:]])`).
   - The R10 order document **is** reachable from the order worktree at `e685f3204`
     (`git -C /private/tmp/cabol-stage1-rs-paid-r9-order-20260927 show
     e685f3204:<R10 path> | shasum -a 256` → `b3d29c76…260fb5`). The worktree is live
     and unchanged (branch `stage1/rs-paid-r9-order-20260927`, HEAD `e6fbb8976`).
2. **T then fails immediately.** Ran the corrected T's complete verification prefix
   (source up to, not including, `os.umask(0o077)` — read-only) from the order worktree
   with the argv L′ delivers:

   ```
   T with Section-4/L-prime-delivered argv (e685f3204, b3d29c76..., e6fbb8976, 0f754b68...):
   FAILED -> RuntimeError: Git source read failed: ('show', 'e685f3204bfa2da94aabbe67ca2e8fc0a51f500e:lode/language-family/locked-surface-migration-2026-09-14/INTEGER-RS-PAID-EXECUTION-DISPOSITION-ORDER-R9-2026-09-27.md')
   ```

   T's `DOC` constant is the R9 order path, and that path does not exist at
   `e685f3204` (verified from both the main repo and the order worktree:
   `git cat-file -e e685f3204:<R9 path>` → `fatal: path '…' does not exist in
   'e685f3204'` / "exists on disk, but not in 'e685f3204'"). This is exactly the
   failure mode the prior review's F-1 point 4 predicted for R10-commit argv.
3. **The R9 argv makes L′ itself crash.** T's checks on `order` admit only the R9
   order commit: `sha(git show order:DOC) == order_sha`, `parent(order) == BASE`
   (`83f5492e63fc2cdb240d136a57e903b66928cb9a`), and
   `git diff --name-status BASE order == ['A\t' + DOC]`. Only `90219dc6` satisfies
   these on this history (re-verified: R9 doc at `90219dc6` hashes to `e218cb44…`,
   sole parent `83f5492e`, diff to parent exactly `A <R9 path>`). But the R10 order
   path does not exist at `90219dc6` (verified: `git cat-file -e` → ABSENT), so L′
   invoked with the R9 argv dies in its own authentication:

   ```
   L-prime with R9 argv: RAISED CalledProcessError: Command '['git','-c','core.hooksPath=/dev/null','show','90219dc6…:lode/…/INTEGER-RS-PAID-TRANSPORT-CORRECTION-ORDER-R10-2026-09-30.md']' returned non-zero exit status 128.
   ```
4. **For contrast — T is fine with the R9 argv.** The same verification prefix run
   with `(90219dc6, e218cb44…, e6fbb8976, 0f754b68…)` from the order worktree:
   **ALL CHECKS PASSED** (reached the umask/mkdir boundary) — reproducing the prior
   review's result on the revised bytes. The corrected T is sound; the argv delivery
   is what is broken.

**Structural unsatisfiability (no invocation exists).** L′ requires `argv[1]` to be a
commit whose tree contains the R10 order document at `p` with `sha == argv[2]`, and it
passes `argv[1:]` through, so T's `order` is always L′'s authenticating commit. T
requires `order`'s tree to differ from BASE's by exactly `A <R9 path>` — which excludes
any tree containing the R10 order document — and `sha(order:R9-path) == order_sha`.
The two requirements on `argv[1]` are mutually exclusive; therefore **no 4-tuple
satisfies both L′ and the corrected T**. The prior review's F-1 required fix — "an
Appendix L′ … that authenticates the R10 order document at its commit … and `execv`s
the corrected Appendix T with the R9 order/review argv (`90219dc6, e218cb44…,
e6fbb8976, 0f754b68…`)" — was not implemented: the committed L′ passes its own argv
through, and §4's argv spec fills the order/order_sha slots with R10 values. §4's
parenthetical "(which T's own checks require unchanged — T authenticates the R9 order
and review via its argv)" is false as prescribed: with `argv[1] = R10_COMMIT`, T cannot
authenticate the R9 order at all.

### N-2 (blocking — new, supervisor layer): the R9 supervisor's frozen `'exact transport request'` check rejects any L′-based transport record

This layer was outside the prior review's scope (its "Not checked" list: "R9 Appendix S
(supervisor) internals … not re-reviewed"). It is now verified to be decisive.

The corrected T copies `supervisor.py` verbatim from the R9 order's Appendix S (T's
`source = body(doc, 'S')`, and T's own `'supervisor fence identity'` check pins its
size/sha — my prefix run with the R9 argv confirms that check passes). The R9 protocol
then launches exactly that supervisor (R9 order lines 430–434:
`python3 -B /private/tmp/stage1-rs-paid-measurement-r9-20260927/execution/supervisor.py`),
and §4 keeps that protocol "unchanged".

Inside the supervisor's prelaunch verification (R9 order lines within the Appendix S
fence, which opens at line 611):

- Lines 1186–1191 force the authenticated chain to the R9 order/review:
  `parent(auth['order_commit']) == DOCBASE`, `diff DOCBASE..order_commit == ['A\t' +
  DOC]`, `parent(review_commit) == order_commit` → `order_commit = 90219dc6`,
  `order_sha256 = e218cb44…`, `review_commit = e6fbb8976`, `review_sha256 =
  0f754b68…` (any R10-chain authorization fails here already).
- Lines 1192–1203 require `execution/order.md == blob(order_commit, DOC)` — i.e. the
  R9 order document (which is what the corrected T copies) — and load it as
  `inputs['execution-order.md']`.
- **Lines 1222–1225, the `'exact transport request'` check:**

  ```python
  loader = inputs['execution-order.md'].split(b'\n## Appendix L ', 1)[1].split(b'```python\n', 1)[1].split(b'\n```', 1)[0] + b'\n'
  need(transport['argv'] == ['python3', '-B', '-c', loader.decode(), auth['order_commit'],
                            auth['order_sha256'], auth['review_commit'], auth['review_sha256']]
       and transport['cwd'] == TCWD, 'exact transport request')
  ```

  The supervisor extracts Appendix L **from the R9 order document** (the frozen L,
  711 bytes, `87df53f6…` — re-extracted and hash-verified here) and requires the
  transport record's argv to embed exactly those bytes followed by the R9
  order/review arguments.

Reproduced this predicate mechanically against both candidate transport argvs:

```
R10 revised Section-4 argv (L-prime, R10 commit/sha) -> FAILS (mismatched slots: [3, 4, 5])
   slot 3: -c source differs: expected frozen-L sha 87df53f66d7df62e, got f56e11e5e8f53fe0
   slot 4: expected 90219dc6beeecc0d1dc8, got e685f3204bfa2da94aab
   slot 5: expected e218cb44b711fc2c0828, got b3d29c76e9aaae872e4
L-prime source with R9 order/review args -> FAILS (mismatched slots: [3])
   slot 3: -c source differs: expected frozen-L sha 87df53f66d7df62e, got f56e11e5e8f53fe0
```

So: §4's prescribed record ("the `argv` field captures the complete L′ invocation
(including the L′ source bytes as the `-c` argument)") is rejected by the supervisor on
slots 3–5; and even a corrected loader that delivers the R9 argv (the prior review's
F-1 prescription) is rejected on slot 3, because L′'s source differs from the frozen
L's source **by design** (the document path is the whole point of L′). The supervisor
mechanically enforces the R9 exact-L requirement that §4's prose purports to supersede
— prose cannot change the frozen supervisor's bytes, and nothing in the R10 order
changes them. The only transport the supervisor accepts is the frozen-L → frozen-T
invocation, which deterministically fails at the frozen T's line 116 (prior review
Check 2, reproduced there from the frozen T's own bytes).

Consequences, per the R9 order's own law: the transport creates `execution/`
(`DEST.mkdir` + three files) before the controller supplies the three JSON files and
launches (R9 lines 168–171, 336–343); the supervisor's prelaunch failure then aborts
the launch, and "Any partial addition consumes the execution attempt; preserve it and
require a new reviewed disposition" / "failure consumes this execution authorization;
no second launch" (R9 line 560). T itself refuses any re-run once `DEST` exists
(`'execution attempt already consumed'`). One shot only — which is precisely why the
order must be executable as frozen before ACCEPT.

**Implication for the required fix:** the order's scope (a one-term corrected-T delta
plus a loader substitution) is structurally insufficient. Any successful path must
*also* supersede the supervisor's `'exact transport request'` pin with an actual
mechanism — e.g. a corrected Appendix S′ that T transports instead (with T's
`'supervisor fence identity'` check updated to the S′ fence, a larger delta requiring
its own careful review), or an equivalent reviewed mechanism that lets the launched
supervisor accept the corrected transport record. Re-issuing the corrected T to
authenticate the R10 chain directly (the prior review's noted alternative) does **not**
escape this: the supervisor's lines 1186–1203 pin `execution/order.md` to the R9 order
document and the authorization to the R9 chain, so an R10-chain T fails the
supervisor's `'execution authority'` checks. The supervisor layer must change in any
case.

### N-3 (must fix): L′'s pinned identity does not match its fenced bytes

R10 order lines 71–73 claim: "The delta from the frozen Appendix L (87df53f6, 711
bytes) is exactly the document path (R10 instead of R9). Size: **711 bytes**. SHA-256:
`b0cfe385f8e16d45cff3a27434960848fe153665a9e4b0807085d1274a4b6ea1`."

Measured (extraction per the campaign's own convention — the same split under which
the frozen L's 711/`87df53f6…` pin verifies; re-verified here):

```
frozen L (R9 @90219dc6)              : size=711 sha256=87df53f66d7df62ee375f7f9281d9758d23a4cd7ec65eff182205f315ae49e26
L-prime (R10 @e685f3204, as fenced)  : size=712 sha256=f56e11e5e8f53fe0640aa3548764c049a27dbfc9f37f985bf905312cd6e1230c
L-prime minus trailing blank LF      : size=711 sha256=b0cfe385f8e16d45cff3a27434960848fe153665a9e4b0807085d1274a4b6ea1
```

The L′ fence as committed contains a trailing blank line (R10 order line 85) that the
R9 order's L fence does not have (R9 lines 1614–1615: `execv` line then the closing
fence directly). The unified diff frozen L → L′-as-fenced is the path line **plus one
added empty line at the end** — so "the delta … is exactly the document path" is true
only for the blank-line-stripped variant, which is also the only variant matching the
pinned 711/`b0cfe385…`. A controller who materializes the `-c` bytes from the
document's fence per the campaign convention gets 712 bytes hashing to `f56e11e5…` —
not the pinned identity. Functionally the trailing blank line is a no-op for
`python3 -c`, but §4 requires the transport record's argv to capture "the L′ source
bytes as the `-c` argument", and the supervisor (in any corrected design) pins exact
bytes — an identity pin that does not match the fenced bytes is the same defect class
the prior review made F-2 a must-fix for ("in a hash-pinned instrument whose transports
reject a single wrong hex character"). One-line fix: remove the blank line inside the
L′ fence (restoring the frozen-L fence shape), or re-pin 712/`f56e11e5…`.

---

## Checks run (all executed 2026-09-30, read-only, from this repo and the preserved roots)

1. **Document identity:** `git show e685f3204:<R10 path> | shasum -a 256` and
   working-tree `shasum -a 256` → both `b3d29c76…260fb5`; `git diff e685f3204 --
   <R10 path>` empty. Commit `e685f3204` sole parent `b3c202e8d`; `ddf4b61cd` is an
   ancestor (`git merge-base --is-ancestor` → YES).
2. **Path presence:** `git cat-file -e e685f3204:<R9 path>` → ABSENT ("does not exist
   in 'e685f3204'"); `git cat-file -e e685f3204:<R10 path>` → EXISTS; from the order
   worktree the R9 path at `e685f3204` → "exists on disk, but not in 'e685f3204'";
   `git cat-file -e 90219dc6:<R10 path>` → ABSENT.
3. **Order worktree live state:** exists; branch `stage1/rs-paid-r9-order-20260927`;
   HEAD `e6fbb8976`; `git -C <worktree> show e685f3204:<R10 path> | shasum -a 256` →
   `b3d29c76…260fb5` (R10 doc reachable from the order worktree).
4. **Frozen T:** extracted from R9 order at `90219dc6` → 8446 bytes,
   `5a64f0cb82bdca9d87bef02cbd141b2ec33dc326bbd29166a4b5b1fc5f62eea9`; R9 order line
   1457 pin identical; full-source AST compile OK.
5. **Corrected T:** extracted at `e685f3204` and `ddf4b61cd` → both 8465 bytes,
   `393e23ad…d33c`; byte-identical; AST compile OK; `INPUT_SHA` count 33; diff to
   frozen T = exactly the one line-116 filter term.
6. **Frozen L:** extracted from R9 order at `90219dc6` → 711 bytes, `87df53f6…9e26`
   (matches the R9 order's line-1603 pin).
7. **L′:** extracted from R10 order at `e685f3204` (marker `"\n## Appendix L′ "`,
   count 1) → 712 bytes, `f56e11e5…230c`; stripped variant → 711 bytes, `b0cfe385…6ea1`
   (matches the order's claim); diff to frozen L = path line + trailing blank line;
   `b'\n## Appendix T '` count in the R10 doc = 1 (L′'s own ambiguity check passes).
8. **L′ simulation (§4 argv, order worktree, execv intercepted):** authentication
   passes; extracted T = corrected T (`393e23ad…`, 8465); execv would pass
   `(e685f3204…, b3d29c76…, e6fbb8976…, 0f754b68…)` to T.
9. **L′ simulation (R9 argv):** `CalledProcessError` (git show of the R10 path at
   `90219dc6` exits 128).
10. **Corrected-T verification-prefix execution** (read-only, everything before
    `os.umask(0o077)`), from the order worktree: with the L′-delivered argv →
    `RuntimeError: Git source read failed: ('show', 'e685f3204…:<R9 path>')`; with the
    R9 argv `(90219dc6, e218cb44…, e6fbb8976, 0f754b68…)` → **all checks pass**
    (including the git-authentication block, retained-state pin, supervisor fence
    identity, FILES pins, and all 33 static-input pins against the live namespace).
11. **Supervisor check reproduction:** R9 Appendix S fence located (heading line 605,
    fence opens 611; the check at lines 1222–1225 is inside it); the supervisor's
    expected argv reconstructed with `auth` forced by its own lines 1186–1191 to the
    R9 chain; §4's argv → mismatch at slots 3, 4, 5; L′-source-with-R9-args → mismatch
    at slot 3. Launch command confirmed (R9 line 433 runs `execution/supervisor.py`).
12. **Doc delta catalog:** `git diff ddf4b61cd e685f3204 -- <R10 path>` → exactly the
    §1 hunk (hash + phrasing) and the §4 rewrite + Appendix L′ insertion; §2/§3 and
    Appendix T untouched. Old wrong hash absent; correct hash present.
13. **Frozen-T-hash references in the R9 order:** grep → only line 1457 (the dropped
    "hash substitution" clause is moot).

## Not checked (stated honestly)

- **End-to-end run of the corrected T's write phase** (`os.umask`, `DEST.mkdir`, the
  three exclusive copies): not run — it would mutate the live preserved external
  namespace; its complete verification prefix was executed read-only instead.
- **Execution of the R9 supervisor itself:** not run (it would run the full prelaunch
  + measurement machinery). Its `'exact transport request'` predicate was reproduced
  statically from its extracted source — the predicate is a pure list comparison, so
  the reproduction is exact.
- **Clean-projection recompute** (6498978 bytes / `f63cdf4a688ab9c9…`): not
  independently recomputed (same as the prior review; outside read-only scope). Live
  HEAD/overlay/namespace checks that were run all corroborate §3.
- **The 2026-09-29 failed-transport transcript** (original request/result objects):
  not available to this review (same as the prior review).
- **Design of the corrected order/supervisor that would satisfy all layers:** out of
  review scope; this review establishes the constraints any such design must meet
  (N-1, N-2, N-3), it does not draft the revision.
- **R8 retained artifacts beyond the `retained-state.json` pin** (verified equal at
  ACTUAL/BASE by the prior review and re-verified inside my T-prefix run via the
  `'accepted external baseline'` check passing): not re-reviewed.

---

## Verdict rationale

The revision did fix what was mechanically wrong with the document's own text: the
frozen-T hash quote (F-2) and the lines-114/115 phrasing (F-3) are now exact, the
corrected Appendix T is carried byte-identically and remains sound end to end against
the live preserved state, and no R9 constraint is weakened inside T, §2 or §3.

But the order exists to authorize exactly one action — transport the corrected T, then
launch — and that action is still not executable as frozen, now for two independent
reasons. First (N-1): L′ passes its own argv through, §4 fills the order slots with
R10 values, and T rejects them immediately; no invocation satisfies both L′ and T
(proven structurally and by execution). Second (N-2, newly established): even a
correct loader cannot complete the protocol, because the R9 supervisor — copied and
pinned by the corrected T itself, launched by the protocol §4 keeps "unchanged" —
frozen-pins the transport argv to the frozen L and the R9 chain, i.e. to the exact
transport that deterministically fails at the frozen T's line 116. The prose
supersession of the exact-L requirement cannot alter the supervisor's bytes. Freezing
this order under ACCEPT would send the controller into a transport that fails (T-side)
or, if patched only at the loader, into a launch whose supervisor rejects the
transport record — consuming the campaign's single execution attempt either way.
Together with the L′ identity-pin/fence mismatch (N-3) — the same class as the
must-fix F-2 this revision was correcting — this requires **REVISE**.

**Required fix:** re-issue the order so that (a) the loader authenticates the R10
order document through its own mechanism while the corrected T receives the R9
order/review argv `90219dc6, e218cb44…, e6fbb8976, 0f754b68…` (hardcoded in the loader
or in separate argv slots — not the pass-through as committed); (b) the supervisor
layer is actually superseded with a mechanism (e.g. a corrected Appendix S′ transported
by T with T's supervisor-fence check updated to match — a larger, carefully reviewed
delta) so the launched supervisor accepts the corrected transport record and the
corrected chain; (c) the L′ fence matches its pinned identity (remove the trailing
blank line or re-pin 712/`f56e11e5…`); then re-commit and obtain a fresh independent
review per the campaign's own law. The corrected Appendix T bytes (`393e23ad…`, 8465
bytes) remain sound and should be carried into the next revision unchanged.
