verdict: REVISE

# L2A lane review — residual-closure R1, cardalog CLG-11 ×4

Range reviewed: `c28eeb4ee044e34706779015c5a73eda0e7ca6da..HEAD` on
`family/l2a-res01` (commits `7a833179a`, `4a187b7e7`, `0a0989abc`). All
checks below were run by me, in the lane worktree, this session.

## Findings

1. **[blocking] New failing test signature: the QR public-API pin
   `ox-h11-installed-client:1` breaks at lane HEAD, and the report's gate
   claims are contradicted by a forced rerun.**
   `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force test/cardalog`
   fails: `Error: ox-h11-installed-client:1:exact public API delta` —
   "locked_surface.mli baseline interface digest not equal"
   (`test/cardalog/test_ox_h11_installed_client.ml:514`, digest compare at
   `test/cardalog/test_ox_h11_installed_client.ml:531-563`, the
   `locked_surface.mli` baseline entry at
   `test/cardalog/test_ox_h11_installed_client.ml:238`). Attribution is
   airtight: the pinned digest `a9425f9914946a20db2930255432c119` equals the
   md5 of the BASE `src/cardalog/locked_surface.mli` (I hashed
   `git show c28eeb4ee:src/cardalog/locked_surface.mli`), while the lane mli
   and the installed copy both digest `9674a8389e493d5047a56653ebe00b05`
   (the `aggregates` record field landed at
   `src/cardalog/locked_surface.mli:36`). The lane did not touch the test
   (empty diff over the file), and `ox-h11-installed-client:1` is NOT in
   `lode/language-family/residual-closure-2026-10-05/base-test-failures.txt`
   (17 signatures — I counted). A full-tree forced run
   (`dune test -j 1 --force`, log `/tmp/rev-l2a-fulltree.log`, exit 1)
   reproduces all 17 base signatures and adds exactly this one new one
   (`comm` of the normalized `suite:case` sets: new-in-lane =
   `ox-h11-installed-client:1` only). This violates the COMMON-LAWS
   failure-set gate ("no NEW failing signature"). The report's claims
   "exit 1 with EXACTLY the 17 recorded base signatures … comm … empty in
   both directions (17 = 17)" (L2A-REPORT.md:129-134) and "no FAILED/Error
   lines in the whole test/cardalog tree" (L2A-REPORT.md:92) are both false
   for the lane state; the report never mentions ox-h11, the digest, or the
   public-API pin (grep over the report: 0 hits) — a hidden consequence of
   the diff. Mitigating: my own first NON-forced `dune test -j 1
   test/cardalog` exited 0 silently (all-cached), so a shared-cache-fooled
   honest run is mechanically possible; I cannot distinguish that from
   fabrication, and I report it as such. Fix (in ACL, established
   procedure): re-pin the baseline digest / add the sanctioned
   approved-addition entry for `locked_surface.mli` in
   `test/cardalog/test_ox_h11_installed_client.ml` (XR-wave precedent:
   commit `7df9a6c5d` "mli re-pin"), rerun the full gate with `--force`,
   and correct the report's gate section.

2. **[minor] Dispositions notes carry stale (base-commit) manifest line
   positions for three rows.** `L2A-dispositions.json` cites count/sum at
   79:5 (CU-032), 145:5+147:5 (CU-040), 106:5 (CU-144) — the positions
   before the lane's own comment edits shifted lines. The manifests I ran
   record 80:5, 146:5+148:5, 108:5 (the report table and the units'
   VERIFICATION.md files carry the correct HEAD positions). The
   controller's ledger flip is scripted from this file; the positions
   should match the artifact state being accepted.

3. **[minor] Mode-law laxity: two aggregates may produce into the same
   declared Out head variable.** The freshness exemption at
   `src/cardalog/locked_surface.ml:1360`
   (`StringSet.mem name env.bound && not (StringSet.mem name head_out_vars)`)
   exempts head Out vars unconditionally, so
   `twice(N) :- count(item(_), N), count(item(_), N).` checks clean (I ran
   it: exit 0, manifest records both aggregates). Nothing executes on this
   well-formedness route (compile still refuses, A6), so this is not a
   safety hole, but the REGISTER PROPOSAL text ("never already bound …
   except that it may be the clause's own declared Out head variable",
   L2A-REPORT.md:226-228) would bless the double-producer shape; tighten
   the exemption to the first producer or record the shape in the proposal.

## What I verified as correct (so the revise round keeps it)

- **ACL / protection law**: the diff touches ONLY the four owned artifact
  units (`.clog` + `VERIFICATION.md` + `LIMITATIONS.md`),
  `src/cardalog/`, `test/cardalog/`, the report, and the dispositions
  (`git diff --stat` over the range). No other `examples/` or
  `corpus-idiomatic/` path is touched (the 516 accepted rows and the
  controller-owned ledgers are untouched; register files under
  `corpus-translation-2026-10-03/sections/` have an empty diff). No
  attribution trailers (grep over all three commit bodies: none). No push
  (no remotes configured; branch is local).
- **Locked fixtures**: all five sha256 digests match
  `test/family/locked_fc01/manifest.json` (verified programmatically, all
  OK), zero diff in range, and all five routes exit 0 at lane HEAD —
  `cabol parse`, `pascard parse`, `adabasic parse`, `karda check`,
  `cardalog check` (run myself; a first bogus loop of mine mis-split
  arguments in zsh and showed exit 1 — rerun correctly, all 0).
- **Terminal states (4/4 accepted)**: I ran `cardalog check` on each
  artifact: exit 0 with manifests recording count over `owner_signed/2`
  at 80:5 (CU-032), count+sum over `tx_output/2` at 146:5/148:5 (CU-040),
  count over `multisig_present/2` at 108:5 (CU-144), count over
  `tx_output/2` at 233:5 (CU-214). CU-032/CU-040/CU-144 diffs are
  comment-only (every changed line is a `%` line); CU-214's single code
  change is the `owner_pkh/1` declaration mode `in`→`out`
  (CU-214…clog:182). I reproduced the pre-flip state on a /tmp copy:
  exit 1, `CLOG-E3009 … owner_pkh … Pkh is not bound before this goal` —
  the in-mode spelling was a genuine mode error (fresh variable at an In
  position), so the flip is the LD-D3 producer correction, preserves the
  exactly-one-owner-output policy, deletes no validation logic, and is
  recorded in the artifact comment, VERIFICATION provenance, report, and
  dispositions. Not a forced flip.
- **Provenance**: all four units carry `## R1 L2A provenance` headings in
  VERIFICATION.md with per-file notes (what changed, why, route result).
- **Route sweep**: `python3 scripts/test/family/route_sweep.py --langs
  cardalog` → `154 rows HOLD 150 IMPROVE 4 REGRESS 0`; the 4 IMPROVE rows
  are exactly this lane's units.
- **Test quality**: the new suite is value-level, not structural smoke —
  concrete reference-executed counts `[0; 2]` and keyed sums `[7; 12]`
  (typed route), locked-route acceptance with exact manifest positions,
  and located refusals asserting code+line+column+filename (E3019/E3020/
  E3021/E3006/E3009/E3008, parse refusals for malformed shapes). Ran
  directly: `test_locked_aggregates.exe` → `Ran: 22 tests … OK`;
  `test_locked_route.exe` → `Ran: 36 tests … OK`. The one flipped QR pin
  (`test_aggregate_refused_located` →
  `test_aggregate_sanctioned_shape_accepted`,
  test/cardalog/test_locked_route.ml:548-577) is the intrinsic consequence
  of landing the construct the WO names; its replacement asserts the
  accept plus the manifest record at exact position, the malformed-shape
  refusals live in the new suite, and the flip is recorded in the report
  and commit message. Not a weakening.
- **Implementation**: read the full `locked_surface.ml` diff. Fail-closed
  posture holds (reserved builtins refuse as targets and as definitions;
  unknown counted relations refuse E3008; aggregate-local scope enforced —
  outer bindings filter, inner Out bindings never leak, E3009 on the
  leaking use; aggregate inner edges join the recursion and
  traversal-bound walkers; the typed/pre-lock routes are untouched).
  Additivity confirmed at corpus scale by the 150 HOLD sweep rows. The
  keyed-count filter-at-Out-columns divergence from the typed route's
  scheduler law is honestly recorded (report uncertainty #2) and routed
  into the register proposal.

## Dimension verdicts

- A (law compliance): PASS except the failure-set gate (finding 1).
- B (terminal states): PASS — 4/4 verified by my own route runs; the one
  rewrite is a faithful mode correction, provenance present; dispositions
  match report and diff (finding 2 is a line-ref staleness).
- C (implementation): PASS — fail-closed, located diagnostics, additive;
  findings 3 (laxity) is minor and non-executing.
- D (tests + honesty): the suites themselves are genuine and green, and
  the report is thorough — but the central full-tree gate claim is false
  at HEAD and the break is unreported (finding 1, blocking). An admitted
  limitation would have been a revise; this one was found in the diff,
  not in the report.

Fix finding 1 (re-pin + honest `--force` gate rerun + corrected report),
preferably also 2 and 3, and this lane is an ACCEPT: the aggregate
landing itself is correct, honestly documented elsewhere, and all four
rows genuinely terminate.

reviewer: GLM-5.3 (residual-closure r1 lane review, fresh context)
