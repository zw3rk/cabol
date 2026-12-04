# Lane review round 2 — QR-cardalog (gap-closure 2026-10-03, stage W3-QR)

reviewer: GLM-5.3 (gap-closure qr round-2, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-qr-cardalog-gap01`, branch
`family/qr-cardalog-gap01`. Round-1 dossier at
`lode/critical-review/gap-closure-qr/qr-cardalog/REVIEW.md` (commit
`1e3afa5f0`, verdict REVISE). Fix round = the three commits after it:
`76f6bab12` (F1), `7853be72f` (F2/MINOR-1), `4dfe94aac` (report
corrections). Whole lane diff `b85d08649..HEAD` (8 commits, 13 files).
Controller rulings read verbatim in the controller repo at
`lode/language-family/gap-closure-2026-10-03/workflows/qr-revise.dwf.ts`
(QR-cardalog rulings block).

## Verdict

**ACCEPT** — every round-1 finding is correctly fixed or ruled-waived with
the waiver recorded, the fix-round diff is additive and in-ACL, the report's
corrected claims re-derive exactly under my own runs (including the
full-tree failure-set check), and the ruling-demanded probes pass.

## Per-finding dispositions

### F1 (BLOCKING — public CMI breaks the pinned installed-API inventory): FIXED

- Fix `76f6bab12` follows the ruling's precedented direction exactly:
  `cabol_cardalog__Locked_surface.cmi` added to `baseline_public_cmis`
  (`test/cardalog/test_ox_h11_installed_client.ml:331-336`, "Q-R approved
  public addition", mirroring the R-L `Constr_redeemer_head` pattern). The
  commit also pins the two deltas that were masked behind the raising
  assertion and surface once it passes — required for the gate to be
  genuinely green, disclosed in the commit message and report §3:
  - `locked_surface.mli` interface digest pinned
    (`a9425f9914946a20db2930255432c119`, `:231-233`). I re-derived it:
    `md5 -q _build/install/default/lib/cabol/cardalog/locked_surface.mli`
    → `a9425f9914946a20db2930255432c119`, identical to the source file
    (`diff` clean).
  - facade alias strip `approved_facade_locked_surface_alias` (`:387-390`)
    with a new guard "facade gained Locked_surface lines beyond the
    approved Q-R alias" — an assertion strengthening, not a weakening.
  - `cardalog_tooling.mli`/`syntax.mli` strip their exact approved Q-R
    additions before comparing the unchanged pre-Q-R baseline digests
    (`:529-546`) — fail-loud `remove_once` needles, not digest replacement.
- Ruling gate re-run by me, in the ruled order: `dune build @install -j 1`
  → exit 0, then `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force
  test/cardalog/` → **exit 0**, 57 `Ran:` blocks / 57 `OK`, zero failures
  (the cache-mask class is dead). Direct exe against the installed tree:
  `OUNIT_RUNNER=sequential direnv exec .
  _build/default/test/cardalog/test_ox_h11_installed_client.exe` →
  `Ran: 2 tests in: 3.42 seconds. OK`, exit 0.
- Report corrected as demanded: §3 now records the round-1 failed forced
  reproduction verbatim before the round-2 evidence ("Round-1 claim,
  corrected."), §6.7 is the honest cache-mask account.

### F2/MINOR-1 (bare atoms accepted as script purpose): FIXED (ruling's preferred direction)

- Fix `7853be72f`: `purpose_walk`'s `| Atom _ -> Ok ()` replaced by a
  located refusal — `src/cardalog/locked_surface.ml:964-970` now emits
  `CLOG-E3007` at `purpose.span` ("bare atom `%s` is not an attested script
  purpose: the locked purpose is `spending_script(_TxOutRef, just(datum))`
  or a named ignore (CLG-15 …)"). The refusal is located at the atom, per
  the ruling.
- Demanded test present and run by me: `test_bare_atom_purpose`
  (`test/cardalog/test_locked_route.ml:391-402`) pins `CLOG-E3007` at 8:41
  for `claim(script_context(TxInfo, _Redeemer, minting))`; suite run →
  `Ran: 36 tests in: 0.81 seconds. OK`, exit 0 (35 → 36 cases).
- Ruling probe re-run by me through the real CLI on my own probe file
  (`claim(script_context(T, R, minting))` body): exit **1** with
  `cardalog check: CLOG-E3007: /tmp/qr2_r2_probe.clog:7:28-7:35: bare atom
  `minting` is not an attested script purpose: …` — located at the atom.
- Report semantics table (§2 last row), §6.8 and the §7 register DON'T now
  name bare atoms as refused — matches the tree.
- F2's second bullet (unpinned atom arguments in `check_arguments` /
  `check_facts`): **kept and disclosed, per the ruling's scoping** ("the
  ruling scopes MINOR-1 to the purpose position") — which matches the
  round-1 dossier's own stated alternative ("keep them and disclose +
  propose them in the register, controller's call"). Waiver recorded in
  report §6.9 with a §7 register proposal note ("a follow-up register row
  should pin argument constants"). I verified the disclosure is accurate:
  `tx_signer(T, someatom)` in a spending purpose module → exit **0** with
  the `cardalog.locked.manifest.v1` manifest — exactly what §6.9 states.
  Not a silent drop.

### F3/MINOR-2 (recursion span-rewrite line-1 sentinel heuristic): WAIVED PER RULING, RECORDED

- The ruling says "record only". No code change: the heuristic at
  `src/cardalog/locked_surface.ml:1716-1720` (`error.code = "CLOG-E3016" &&
  error.span.start_pos.line = 1`) is byte-identical to round 1 (fix-round
  code deletions are exactly two lines: the refused `| Atom _ -> Ok ()`
  branch and a `let` rename in the ox-h11 test — nothing else).
- Recorded in report §6.10 ("Recursion diagnostic sentinel (review F3 —
  recorded, no code change, per the round-2 ruling)"), accurately
  describing the mechanism and the tested realistic-layout behavior
  (`test_locked_route.ml` "recursion refused" pins `CLOG-E3016`).

## Report accuracy after the honesty corrections — three claims re-derived

1. **"Ran: 36 tests … OK"** (§3, new suite): re-derived —
   `OUNIT_RUNNER=sequential direnv exec . dune exec
   test/cardalog/test_locked_route.exe` → `Ran: 36 tests in: 0.81 seconds.
   OK`, exit 0.
2. **Route sweep** (§5: "154 rows HOLD 20 IMPROVE 134 REGRESS 0", round-2
   re-run unchanged): re-derived — `python3 scripts/test/family/route_sweep.py
   --langs cardalog` → exit 0, `sweep: 154 rows  HOLD 20  IMPROVE 134
   REGRESS 0 / cardalog HOLD 20 IMPROVE 134 REGRESS 0`. Identical numbers.
3. **Corrected full-tree claim** (§3: exit 1, 12 failing signatures, all
   members of the recorded base set, variable member `a4g-fc05-residual:12`
   not failing, "No new failing signature now holds under this run"):
   re-derived under the recorded method — `DUNE_CACHE=enabled direnv exec .
   dune test -j 1` → exit 1; distinct failing signatures extracted from the
   capture, exactly 12:
   `constant provenance:6`, `constant provenance:7`,
   `CPS producer seams:0/1/10/11/12/13`, `flagship-envelope:5`,
   `pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`,
   `threshold-v2:15` — every one a member of
   `base-test-failures.txt`'s 13-signature record; `a4g-fc05-residual:12`
   (the documented per-run variable member) did not fail; **no cardalog,
   ox-h11, or locked-route signature appears anywhere in the failure set**.
   The claim holds.

The retracted round-1 claim was replaced by an explicit correction carrying
the failed reproduction — the opposite of a quietening. The only removed
report lines are the false warm-run claims themselves and rows updated to
the stronger fixed behavior (35→36 tests; purposes row now includes bare
atoms).

## Checks run (with output tails)

Environment: worktree at lane head `4dfe94aac`, serialized `-j 1`,
`DUNE_CACHE=enabled` throughout.

1. **COMMON-LAWS fixture pin check** (run by me, quoted):
   ```
   e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
   3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
   964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
   ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
   a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
   ```
   Byte-identical to `fixture-pins-stage0.txt` and report §4. Route exits:
   cabol parse **1**, pascard parse **1**, adabasic parse **1**, karda
   check **1** (`unexpected character` shape confirmed after ANSI strip),
   cardalog check **0** with `cardalog.locked.manifest.v1` (the sanctioned
   flip); `cardalog compile` on the locked fixture refuses located
   `CLOG-LOCKED-ROUTE …1:1-1:1`.
2. **Build**: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
3. **@install** (ruling order): `DUNE_CACHE=enabled direnv exec . dune build
   @install -j 1` → exit 0; installed `locked_surface.mli` md5 matches the
   new pin and the source.
4. **Forced cardalog suite** (the ruling's cache-mask gate):
   `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force test/cardalog/`
   → **exit 0**; 57 `Ran:` blocks, 57 `OK` (the `Error`-string hits in the
   capture are expected-reject prints inside passing FC00/FC07 subtests).
5. **Direct suite runs**: `test_ox_h11_installed_client.exe` → `Ran: 2
   tests in: 3.42 seconds. OK` exit 0; `test_locked_route.exe` → `Ran: 36
   tests in: 0.81 seconds. OK` exit 0.
6. **Ruling probes (real CLI)**: bare-atom purpose → exit 1, located
   `CLOG-E3007: …7:28-7:35: bare atom `minting` is not an attested script
   purpose…`; atom-argument disclosure → exit 0 with manifest (§6.9
   accurate).
7. **Route sweep**: `sweep: 154 rows  HOLD 20  IMPROVE 134  REGRESS 0`.
8. **Full-tree failure-set check**: `DUNE_CACHE=enabled direnv exec . dune
   test -j 1` → exit 1; 12 distinct signatures, all in the recorded base
   set (list above); `a4g-fc05-residual:12` absent; no cardalog signature.
9. **Fix-round diff hygiene**: `git diff 1e3afa5f0..HEAD` touches 4 files
   (report, `src/cardalog/locked_surface.ml`,
   `test/cardalog/test_locked_route.ml` +14,
   `test/cardalog/test_ox_h11_installed_client.ml` +98/−1) — all inside the
   WO ACL; whole-lane `git diff --name-only b85d08649..HEAD` = 13 files,
   all in `src/cardalog/`, `test/cardalog/`, the report path, and the
   review-dossier paths; forbidden-path grep (corpus, ledgers,
   `test/family/locked_fc01`, `flake.nix`) → no matches. Code deletions in
   the fix round: exactly the refused `| Atom _ -> Ok ()` branch and the
   `let stripped =` → `let stripped_constr_redeemer =` rename that chains
   the strip; test diffs are extensions plus strengthened guards. Commit
   messages: co-authored/generated-by/assisted-by/signed-off grep → no
   matches. `git remote -v` → empty (nothing pushed).

## New findings

None. The one judgement call — pinning the two additionally-masked
deltas (mli digest, facade alias, tooling/syntax strips) in the F1 commit —
is not scope creep: the ruling's gate ("re-run `dune build @install` +
`dune test -j 1 --force test/cardalog/` green") cannot pass without them,
they follow the same R-L strip-not-replace precedent, and they are
disclosed in the commit message and report §3.
