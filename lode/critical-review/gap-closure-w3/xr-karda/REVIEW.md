# XR-karda lane review — gap-closure W3 (X-R: the rewarding purpose boundary)

reviewer: GLM-5.3 (gap-closure w3 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-xr-karda-gap01`, branch
`family/xr-karda-gap01` (local, no upstream, no remotes), diff range
`2dd36f6f839304038caba1552fdd9fb7d913801a..HEAD` (3 commits:
`129e1ccad` implementation, `f07c91cdc` test suite, `70cc06c37` report).

## Verdict: ACCEPT

The lane delivers the WO's charter (the karda rewarding boundary) completely
and additively; every claim in the author's report that I checked held
exactly. Five minor findings below, none blocking; two request a controller
ruling at merge/register time and are already transparently recorded in the
report.

## What was reviewed

- Full diff read: `src/karda/locked_surface.ml` (626 diff lines),
  `test/karda/test_karda_rewarding_route.ml` (new, 607 lines),
  `test/karda/dune` (registration only), the report.
- WO read controller-side (`git show integration/corpus-idiomatic-translation-20260917:...WO-XR-karda.md`;
  no worktree-local copy exists, no mid-lane amendments) and
  `work-orders/COMMON-LAWS.md` (worktree copy).
- The author's report read only after skimming the diff.

## A. Law compliance — PASS

- **ACL**: the diff touches exactly
  `src/karda/locked_surface.ml`, `test/karda/dune`,
  `test/karda/test_karda_rewarding_route.ml`,
  `lode/language-family/gap-closure-2026-10-03/lanes/XRkarda-REPORT.md`
  (`git diff --name-only` over the range) — all inside the WO ACL
  (`src/karda/`, `test/karda/`, the report). No ACL amendments needed or
  claimed; nothing outside WO-ACL.
- **Protected paths**: empty diff over `test/family/locked_fc01/`,
  `corpus-idiomatic/`, `examples/corpus-idiomatic/`,
  `lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`,
  `flake.nix`.
- **Fixture pins** (run myself, COMMON-LAWS check): sha256 at HEAD identical
  to `fixture-pins-stage0.txt` and to the report §4 —
  `e04afa5e…` cabol, `3a8ae2ce…` pascard, `964b9604…` abas,
  `ad279f33…` karda, `a806be07e…` clog.
- **Fixture routes** (run myself, exit codes captured outside any pipe):
  cabol parse 0 (`Contract: FAMILY-VESTING-CLAIM`), pascard parse 0
  (`body: [require-cardano; …]`), adabasic parse 0 (`validator 1: Claim
  (purpose: SPENDING…)`), karda check 0 (`ok:` + `CPS optimizations: 2
  substitutions`), cardalog check 0 (locked-manifest JSON) — byte-matching
  the report §4 "after" column. The COMMON-LAWS "exit 1 expected" text is
  superseded at this branch point by the controller-banked Q-R route
  landings (corroborated: `fixture-pins-stage0.txt` pins the same bytes;
  `sweep-qr-final-reverification.jsonl` records the pre-QR rejection →
  post-QR exit-0 flips, e.g. CU-005 karda IMPROVE); the report discloses
  exactly this (§6.5). The karda fixture is a `spendingValidator` artifact
  and still checks clean through the unchanged spending path.
- **Commits**: all three messages read in full — plain author identity, no
  `Co-authored-by:`/`Generated-by:`/attribution trailers. No push (no
  remote configured, no upstream).

## B. Additive-only — PASS

- **Sweep** (run myself at HEAD after `dune build -j 1`):
  `python3 scripts/test/family/route_sweep.py --langs karda --out …` →
  **exit 0, "sweep: 154 rows HOLD 154 IMPROVE 0 REGRESS 0"** — the banked
  Q-R flips held, no regressions, and no previously-rejected row became
  accepted (IMPROVE 0 is the additive direction proved).
- **Rejecting-row distribution** (from my sweep output): 53 rejecting rows
  = 13 `KARD-E2830`, 9 `KARD-E2826`, 17 `KARD-E2832`, 14 base-class —
  exactly the report §3 census; all 17 `E2832` rows carry the new
  dual-spelling wording with the same code and the same `line 1, column 1`
  span (finding 2).
- **owns gate**: code-inspected — the change adds the
  `PlutusV3.rewardingValidator[` prefix test to the existing disjunction
  (`src/karda/locked_surface.ml:1020-1023`); no other dispatch change, so
  programs not containing the spelling route identically. Acceptance is
  PER-FORM: the parser accepts `rewardingValidator` only in the
  `PlutusV3.<combinator>[` position (`locked_surface.ml:893-899`), no
  blanket mode flag anywhere in the diff.
- **Grammar additive**: no positional renumbering; combinator argument
  grammar unchanged (module, type, policy); existing forms keep meaning —
  `decode_datum` and the spending wordings are untouched except
  noun-parameterized message strings, and the datum-noun wordings are
  byte-stable (verified live: CU-041's `unknown datum key … the declared
  datum type` is character-identical to the QR-final record).
- **Corpus spot-checks** (run myself against
  `examples/corpus-idiomatic/cardano-2026-08-29/`, read-only): CU-005,
  CU-029, CU-032 exit 0 matching their banked `parsed-clean` ledger rows;
  CU-017 and CU-019 exit 1 with located `KARD-E2830` diagnostics
  byte-matching the QR-final re-verification record. Three malformed
  programs spot-checked (CU-017, CU-019 E2830; CU-041 E2826): all still
  reject located, same codes/spans/exits.
- **Test files**: extension only — one new test file plus its dune
  `names`/`modules` registration; no existing test edited, no assertion
  weakened.
- GB legacy AND/OR/XOR-BYTESTRING byte-exact lowering: not applicable —
  the lane touches no substrate path (`src/cps`, `src/backend`,
  `src/cabol` all outside the diff).

## C. Implementation correctness — PASS

- `decode_credential` (`src/karda/locked_surface.ml:2427-2493`) mirrors
  the QR-reviewed `decode_datum` discipline step for step: ScriptInfo
  `UnConstrData` → tag must equal `P.ScriptInfo.rewarding_tag` (2) else
  `TError "…not the rewarding shape (Constr 2 [Credential])…"` (wrong
  purpose fail-closed, both directions value-tested); credential at
  `P.ScriptInfo.Rewarding.credential_idx` (0, `plutus_v3.ml:88`);
  credential `UnConstrData` → declared Constr tag equality + exact arity
  via `H.validate_exact_list` (`transform_v3_helpers.ml:28`, rejects short
  AND surplus) else `TError`; then the shared `emit_stmts` body and
  Boolean→Unit boundary. Malformed non-Constr credential fails closed in
  CEK (`UnConstrData`) — value-tested (`-not-constr`, `-int-payload`,
  `-script-cred`, `-arity-0`, `-arity-2` arms).
- FAM-2 held: the credential exists only as the ScriptInfo context field;
  no literal spelling for it; the bare `cred` refuses `KARD-E2825`
  (tested); identity literals stay the recorded KRD-12 open decision.
- Backend purpose stamped `Script_context.Rewarding` via the same
  `Backend_input.t` field spending stamps `Spending` (diff at
  `build_policy`); program name `"karda-locked-rewarding"` distinguishes
  the residual.
- Exactly-one-combinator law now covers mixed spending+rewarding
  (`KRD-E2831` with both names; tested).
- No silent fallbacks found; all refusals are located structured errors;
  the `noun` parameter changes message wording only, never checking
  semantics (`base_env` still types the second parameter `TDatum`; the
  declared record's schema types the fields).

## D. Test quality — PASS (run myself)

- `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/karda/` → exit 0;
  a forced fresh rerun (`dune test --force -j 1 test/karda/`) → exit 0,
  **73 `OK` blocks, 0 FAILURES/ERRORS**.
- New suite direct:
  `_build/default/test/karda/test_karda_rewarding_route.exe` →
  **"Ran: 25 tests in: 0.13 seconds. OK"** — concrete-case semantics on
  real V3 ScriptContexts through BE-009 CEK evaluation (accept/reject
  matrices, wrong-purpose both directions incl. a certifying tag,
  fail-closed shape law), 15 located-diagnostic cases asserting exact
  code AND `line N,`, 4 check-positives. This is value-level assertion,
  not structural smoke. (An initial direct run of
  `test_fl_w2_installed_client.exe` outside the dev shell showed
  `ocamlfind: command not found` failures — environmental only; inside
  `direnv exec .` it is 10/10 OK. The QR exemplar
  `test_karda_locked_route.exe` is 40/40 OK.)
- The WO demands no golden `.uplc` corpus for karda; the DoD items
  (a)–(d) are all present and green.
- NOT run by me (reported by the author, controller's merge gate): the
  full-repo `dune test -j 1` (report: the 13 recorded base signatures,
  `comm -13` empty — the base-failures record exists and lists exactly
  those 13 signatures) and `make test-golden-uplc`/`compile-examples`
  (report: pre-existing failures demonstrated identical at base in
  throwaway checkouts; both gates exercise `src/cabol.exe`, unreachable
  from this diff).

## Report honesty — PASS

All seven sections present in the COMMON-LAWS order. Every checked claim
held (digests, exits, sweep counts, distribution, suite counts, ledger
semantics). The scope limits are disclosed, not hidden: the unshipped
withdrawals-amount views (§6.2, the WO's "if your value views extend
naturally" conditional), the minting decision (§6.3, finding 3), the
17-row wording drift (§6.4), the exit-0 branch-point baseline (§6.5), the
textual `owns` corner extension (§6.6), and the authoring-time test
expectation fix (§6.1, correctly reasoned as the KRD-06 access-time law).
The lane requests no ACL amendments and needed none.

## Findings

1. **minor (informational)** — ScriptInfo-level arity is not validated in
   `decode_credential`: a rewarding ScriptInfo `Constr 2 [cred, surplus]`
   passes the tag check and reads field 0, ignoring surplus fields
   (`src/karda/locked_surface.ml:2480-2483` uses `H.access_field_at`, not
   `validate_exact_list`, at the ScriptInfo level). This mirrors the
   QR-landed spending decode's exact discipline (`decode_datum`'s
   `maybe_read`, `locked_surface.ml:2402-2405`), so it is consistency
   with the reviewed pattern, not a new weakness; the credential-level
   tag+arity IS exact-validated. No action required for this lane.
2. **minor** — 17 already-rejected corpus rows' `KARD-E2832` diagnostic
   text changed (now names both combinator spellings); code, span, exit,
   and class unchanged (sweep-verified by me; all 17 rows HOLD). Disclosed
   in report §6.4. The controller should note it wherever HARNESS records
   diagnostics verbatim.
3. **minor (controller ruling requested)** — the WO's conditional second
   item (minting) is not shipped; the report §6.3 records the design
   reasoning (a minting parameter with no expressible policy leg on the
   locked surface would be surface without semantics; KRD-17 posture) and
   notes the decode is structured for a symmetric addition. The primary
   charter (rewarding) is fully delivered; the minting item is
   register/census-conditioned. The controller should either accept the
   recorded posture or direct the minting combinator.
4. **trivial** — the REGISTER PROPOSAL numbers the new rule `KRD-23`, but
   the register currently tops out at `KRD-21`
   (`sections/karda.md`; next free is KRD-22). The report hedges numbering
   as the controller's discretion; fix at apply time.
5. **trivial** — the report says "70 `OK` blocks" for the karda
   directory; my forced fresh run counts 73 (more green than claimed;
   likely counted at the pre-report commit). Immaterial.

## Checks run (commands and outputs)

- `git log --format='%H%n%an <%ae>%n%B---' 2dd36f6f..HEAD` — 3 commits,
  no trailers; `git remote -v` — empty; `git status -sb` — local branch
  only.
- `git diff --name-only 2dd36f6f..HEAD` — the 4 ACL files only; empty
  diff over protected paths.
- `shasum -a 256 test/family/locked_fc01/family_vesting_claim.*` —
  digests above, matching stage-0 and report.
- `dune exec --force <lang> -- <route> <fixture>` ×5 — exits 0, outputs
  matching report §4.
- `DUNE_CACHE=enabled direnv exec . dune build -j 1` — exit 0.
- `python3 scripts/test/family/route_sweep.py --langs karda --out …` —
  exit 0; "sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0".
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/karda/` — exit 0;
  forced rerun: 73 OK, 0 failures.
- `_build/default/test/karda/test_karda_rewarding_route.exe` — "Ran: 25
  tests in: 0.13 seconds. OK"; `test_karda_locked_route.exe` — 40/40 OK;
  `test_fl_w2_installed_client.exe` (dev shell) — 10/10 OK.
- Corpus spot-checks via `_build/install/default/bin/karda check` —
  CU-005/029/032 exit 0, CU-017/019/041 exit 1 located, matching banked
  ledger and QR-final records.
- `git show integration/…:WO-XR-karda.md` — WO confirmed controller-side;
  no amendments to verify.
