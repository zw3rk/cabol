# Lane review D-K — round 2 (gap-closure W2, after findings applied)

reviewer: GLM-5.3 (gap-closure w2 round-2, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-dk-gap01`, branch
`family/dk-gap01`. Whole lane: `ac04a625e..HEAD`. Fix round under review:
`e9f15c786..HEAD` (3 commits: `4ab8789e6` F1 manifest, `4def713dd` F2
comment+pin, `6e2c9f722` report corrections) — `e9f15c786` is the round-1
dossier commit, located via
`git log --oneline -- lode/critical-review/gap-closure-w2/dk/REVIEW.md`.
Reviewed against the round-1 dossier (`…/dk/REVIEW.md`), the controller
rulings for D-K in
`/Users/angerman/Projects/zw3rk/cabol/lode/language-family/gap-closure-2026-10-03/workflows/w2-revise.dwf.ts`
(LANES entry `id: "D-K"`, lines 34-35), `work-orders/COMMON-LAWS.md`,
`work-orders/WO-D-K.md` (ACL at lines 29-33), and the corrected
`lanes/DK-REPORT.md`.

## Verdict: ACCEPT

All four round-1 findings are fixed exactly per the controller rulings,
with the demanded tests added and every gate re-derived green in my own
runs — including the ruling's probe for this lane (forced karda runtest
green with `@install` built). The fix round is confined to four files,
all in the WO ACL, purely additive in tests, comment-only in `src/`, with
no attribution trailers and no scope creep. The report's honesty
corrections are themselves accurate: I re-derived four quantitative claims
(all exact — no second false claim after the round-1 honesty finding).

## Per-finding dispositions

### F1 (blocking) — public-API manifest gate — VERIFIED FIXED

- Ruling: reconcile BOTH digests in `test/karda/installed_api_baseline.json`
  and record a green `dune build @install` + `dune runtest -j 1 --force
  test/karda` tail.
- Fix: `test/karda/installed_api_baseline.json:63-64` now pins
  `syntax.mli: ca0ce3acd24f7e381391a9e66380ebd4` and
  `typed.mli: d29c43be5da4a3beb84e693b070cdcf9`.
- Independently re-derived: `md5 -q src/karda/syntax.mli src/karda/typed.mli`
  → `ca0ce3ac…` / `d29c43be…` (both equal the new pins);
  `git show ac04a625e:src/karda/syntax.mli | md5 -q` →
  `1a101bc6ca09f2ec41afe8afbd70442a` and base typed.mli →
  `a1bb300bf801d46067fb74224e667e33` (both equal the old pins, exactly as
  the report's before→after delta narrates). The report's "every other
  entry unchanged" also checks: `audit_plan.mli` (`fba4e7c3…`) and
  `value_view.mli` (`8d368de4…`) manifest entries still match current
  bytes.
- Gate re-run by me (the D-K ruling probe): `DUNE_CACHE=enabled direnv
  exec . dune build @install -j 1` → exit 0, then `DUNE_CACHE=enabled
  direnv exec . dune runtest -j 1 --force --display=short test/karda` →
  **exit 0**, decisive block:
  ```
  test_fl_w2_installed_client alias test/karda/runtest
  ..........
  Ran: 10 tests in: 11.05 seconds.
  OK
  ```
  (Round 1: exit 1, "public API delta / syntax.mli digest matches
  manifest / expected: 1a101bc6… but got: ca0ce3ac…".) The report records
  the same evidence (DK-REPORT.md §3 "Round 2 — F1 fix and forced-run
  evidence" + gate-run transcript pointers).

### F2 (minor) — fail-closed claim vs code for unknown tags — VERIFIED FIXED (text-correction option, ruling-sanctioned, with the demanded pin)

- Ruling: pick ONE — make the code TError, or correct comment+report; the
  chosen behavior gets a pin. The worker chose the text correction and
  pinned the behavior.
- Comment: `src/karda/value_view.ml:475-482` now states "Any other wrapper
  tag is treated as not carrying a datum — … the read then fails closed
  through the exactly-one carrier law …; it can never make the read accept
  a datum this shape does not carry." I read the dispatch it describes
  (`value_view.ml:492-498`: `TIf (is_inline, if_carrying, TIf (is_hash,
  if_carrying, if_no))` — a wrapper tag ≥3 is neither inline nor hash, so
  it takes `if_no`; and `value_view.ml:460-463`: `PLt [cred_tag; 2]` → an
  unknown credential tag takes `if_no`). Comment now matches code. No code
  change — the diff on `value_view.ml` is comment-only (verified in the
  fix-round diff).
- Report: DK-REPORT.md §2 now states the skipped-as-absent semantics with
  the design rationale and names the pin (replaces round 1's "fail the
  read rather than counting as absent").
- Pin (run by me, forced): `test/karda/test_datum_views.ml` new case
  "unknown ledger shapes fail closed (skipped as absent)" (+45 lines,
  additive — one new test function + one suite entry, nothing removed):
  wrapper tag 3 at the party → missing-datum reject; credential tag 2
  (built via `ledger_address script_cred 2`, `test_datum_views.ml:65`)
  → never a party match, reject; and the discriminator — an unknown
  wrapper shape at the party **alongside** the honest carrier **accepts**,
  which a TError-at-dispatch lowering would reject. That discriminator is
  the right pin for the chosen semantics.
  ```
  test_datum_views alias test/karda/runtest
  .............
  Ran: 13 tests in: 0.38 seconds.
  OK
  ```

### F3 (minor, record accuracy) — audit_plan 3/6 attribution — VERIFIED CORRECTED (both directions reproduced by me)

- Ruling: correct the audit_plan 3/6 attribution (direct-exec artifact,
  not a dune-gate failure). DK-REPORT.md §3 ("Round-2 correction (F3)")
  and §6 finding 3 now carry the accurate attribution.
- Re-derived: under the dune gate (my forced runtest above):
  ```
  test_audit_plan alias test/karda/runtest
  ......
  Ran: 6 tests in: 1.06 seconds.
  OK
  ```
  Direct plain invocation from the worktree root:
  `./_build/default/test/karda/test_audit_plan.exe` → **exit 1**,
  `FAILED: Cases: 6 Tried: 6 Errors: 0 Failures: 3` on exactly
  `JSON golden fc05 / fc03 / fc01 — not equal`; same failure from cwd
  `_build/default/test/karda`. The report's claim ("reproduced this
  round … both from the worktree root and from `_build/default/test/karda`")
  is accurate. See N1 for a sharpening nuance (non-blocking).

### F4 (minor, hygiene) — stray `typescript` log — VERIFIED FIXED

- `ls /Users/angerman/Projects/zw3rk/cabol-dk-gap01/typescript` → "No
  such file or directory"; `git status --porcelain` → empty (no untracked
  residue). The transcript paste inside round-1 commit `6f24c9b35` is
  recorded in DK-REPORT.md §6 finding 9; history not rewritten (the
  commit is untouched below the fix range, as the round-1 dossier
  directed).

## Fix-round diff hygiene (all re-derived, none taken on faith)

- Scope: `git diff --stat e9f15c786..HEAD` → exactly 4 files:
  `src/karda/value_view.ml` (comment only), `test/karda/installed_api_baseline.json`
  (F1), `test/karda/test_datum_views.ml` (+45, additive),
  `lanes/DK-REPORT.md` (the corrections). All inside the WO-D-K ACL
  (`src/karda/`, `test/karda/`, `lanes/DK-REPORT.md` — WO-D-K.md:29-33).
  No frozen path touched (migration-ledger, corpus-idiomatic/,
  examples/corpus-idiomatic/, test/family/locked_fc01/, flake.nix).
- No weakened assertions: the only test-file change is a new function +
  suite entry; no existing assertion edited anywhere in the range.
- Additive-only: the fix round contains no behavioral `src/` change
  (comment only); lane-level parity re-confirmed at the fixed head by the
  green forced runtest and the pin check below.
- Trailers: `git log --format='%B' e9f15c786..HEAD | grep -ic
  'co-authored|generated-by|assisted-by'` → **0**; plain author identity
  on all three commits.
- Scope creep: none — every hunk maps to a finding or its ruling (F1
  manifest; F2 comment+pin+report sentence; F3/F4 report corrections; the
  F1-forced-run evidence paragraphs are the ruling's demanded record).

## COMMON-LAWS pin check (run by me at the fixed head, quoted)

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— all five byte-identical to the report's table and the round-1 dossier's
recorded digests:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8f6513ba36196  …pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  …abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
a806be07e029c461d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
```

Route exits (all exit 1, the recorded pre-lock baseline; karda's
diagnostic verbatim):

```
cabol     parse → exit 1
pascard   parse → exit 1  (PASC-E2001)
adabasic  parse → exit 1  (ABAS-E2101)
karda     check → exit 1  ("karda syntax line 1, column 1-line 1, column 1: unexpected character")
cardalog  check → exit 1  (CLOG-LC2-E-PARSE)
```

## Report accuracy spot-checks (quantitative claims re-derived)

1. "69 test executables run forced" — my forced runtest log contains
   exactly **69** `alias test/karda/runtest` blocks, 0 failures
   (`grep -c` → 69; FAIL/Error grep → 0; the 68th/69th nuance is
   `test_ox_single_route_internal`, a custom self-test with no OUnit
   block). Exact.
2. Manifest delta values + "every other entry unchanged" — re-derived
   against both base and current bytes (numbers in F1 above). Exact.
3. "test_datum_views … Ran: 13 tests … OK" — re-derived in my forced run
   (13 dots, "Ran: 13 tests in: 0.38 seconds. OK"). Exact.
4. (Extra) F3's "3/6 direct / 6/6 dune" — re-derived in both directions
   (above). Exact.

No false claim found after the round-1 honesty correction; the corrections
make the report strictly more honest (the round-1 "zero karda failures"
claim is replaced by the miss's mechanism and the forced-run evidence).

## Checks run (commands and output tails)

1. Serialized build: `DUNE_CACHE=enabled direnv exec . dune build -j 1`
   → **exit 0** (`BUILD_EXIT=0`).
2. Ruling probe precondition: `DUNE_CACHE=enabled direnv exec . dune
   build @install -j 1` → **exit 0** (`INSTALL_EXIT=0`).
3. Ruling probe: `DUNE_CACHE=enabled direnv exec . dune runtest -j 1
   --force --display=short test/karda` → **exit 0** (`RUNTEST_EXIT=0`);
   69 executables, 0 failures; decisive tails quoted under F1/F2/F3;
   final block `test_l4_public_compile_gate … Ran: 1 tests in: 6.99
   seconds. OK`. (Log kept at `/tmp/dk_r2_runtest.log`.)
4. COMMON-LAWS pin check (five sha256 + five route commands) — quoted
   above.
5. F3 reproduction — quoted above (dune 6/6 OK; direct plain-env exit 1,
   Failures: 3, from both cwds).
6. Digest forensics — md5 of base (`git show ac04a625e:…`) vs current
   `syntax.mli`/`typed.mli` vs manifest entries — quoted under F1; also
   `audit_plan.mli`/`value_view.mli` entries re-verified.
7. Commit law — `%H %an <%ae> %B` over `e9f15c786..HEAD`: three commits,
   plain identity, trailer grep count 0.

Not run: the full-repo suite (controller-owned at merge; the report's
five out-of-ACL pre-existing failures remain the controller's baseline
question, unchanged by this fix round — the fix round touches no file
outside `test/karda`, `src/karda` comments, and the lane report).

## New findings

None blocking.

- **N1 (record only, no action)** — sharpening the F3 artifact's
  mechanism, for whoever chases it later: the direct-exec failure is
  governed by the **environment**, not merely by cwd/invocation style.
  With the dev shell (`DUNE_CACHE=enabled direnv exec .
  ./_build/default/test/karda/test_audit_plan.exe`) the direct run
  **passes** (6/6, exit 0); without it (plain `./_build/…exe`) it fails
  3/6 from both cwds. This confirms (and slightly sharpens) the report's
  "execution-environment artifact of direct runs" attribution: the
  discriminator is the nix dev-shell environment. The merge-relevant
  gate (dune, run under direnv per COMMON-LAWS) passes; no phantom
  pre-existing karda failure should enter the bookkeeping, as the report
  now says.

## Disposition

F1 verified fixed (digests re-derived, gate green at my own forced run);
F2 verified fixed (ruling-sanctioned text option + the demanded pin,
discriminating case included, 13/13 OK forced); F3 verified corrected
(both directions reproduced); F4 verified fixed (file gone, porcelain
clean, paste recorded). No waivers were needed — no finding was waived,
dropped, or silently downgraded. Fix round clean on ACL, additive-only,
trailers, pins, routes, and scope. **ACCEPT.**
