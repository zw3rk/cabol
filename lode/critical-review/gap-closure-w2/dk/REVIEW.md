# Lane review D-K — karda output-datum / continuation reads (gap-closure W2)

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-dk-gap01`, branch
`family/dk-gap01`, range `ac04a625e..HEAD` (3 commits: 9a38db798
implementation, 6f24c9b35 tests, 168dd6f9f report). Reviewed against
`work-orders/COMMON-LAWS.md`, `work-orders/WO-D-K.md`, and the author's
`lanes/DK-REPORT.md`, read after a full pass over the diff.

## Verdict: REVISE

The surface itself is sound and well tested: the two new datum views
parse/check/lower with fail-closed semantics I could confirm in the code and
on the CEK evaluator, the additive-only law held on every probe I ran
(locked fixtures byte-identical with recorded route rejections verbatim,
seven corpus units matching their VERIFICATION.md baselines exactly, no
weakened tests), and the report is candid about its real limitations.
One blocking, lane-caused, fixable gate failure was missed by the author's
evidence run and is not disclosed in the report: the pre-existing in-scope
public-API gate `test_fl_w2_installed_client` fails at the lane head because
`src/karda/syntax.mli` and `src/karda/typed.mli` bytes changed without the
conscious manifest delta the gate exists to force (the W1-vk lane hit the
same gate and fixed it — commit `cdafa229d`, "merge-gate finding"). Fix is
two digests in an in-ACL file; hence REVISE, not REJECT — this is an
evidence blind spot (dune action-cache/skip hid the gate from the author's
full-suite log), not concealment, and not a fundamental flaw.

## Findings

### F1 (blocking) — public-API manifest gate red at head; not disclosed in the report

- Forced gate run: `DUNE_CACHE=enabled direnv exec . dune runtest -j 1
  --force --display=short test/karda` → **exit 1**; 69 test executables ran;
  the **sole** failure is `test_fl_w2_installed_client` ("public API delta"):
  ```
  Error: fl-w2-installed-client:8:public API delta.
  syntax.mli digest matches manifest
  expected: 1a101bc6ca09f2ec41afe8afbd70442a
  but got: ca0ce3acd24f7e381391a9e66380ebd4
  ```
- Cause is the lane: `test/karda/installed_api_baseline.json` pins
  `digests.syntax.mli = 1a101bc6…` and `digests.typed.mli = a1bb300b…`,
  which equal the BASE bytes (`git show ac04a625e:src/karda/syntax.mli | md5`
  → `1a101bc6ca09f2ec41afe8afbd70442a`; base typed.mli →
  `a1bb300bf801d46067fb74224e667e33`), while HEAD gives
  `ca0ce3acd24f7e381391a9e66380ebd4` (syntax.mli) and
  `d29c43be5da4a3beb84e693b070cdcf9` (typed.mli) — both files are changed by
  this lane (new `View_int_arg`/`View_type_arg` at `src/karda/syntax.mli:33-34`,
  new `View_datum_tag`/`View_datum_field`/`datum_field_type` at
  `src/karda/typed.mli:126-136`). The digest iteration is sorted, so after
  fixing syntax.mli the typed.mli mismatch surfaces next — fix both.
- The check is `test/karda/test_fl_w2_installed_client.ml:597-609`
  (`test_public_api_delta`, pre-existing — last touched at `39d771faf`,
  untouched by this lane; the manifest is likewise untouched).
- Why the author missed it: the test `skip_if (not (install_ready ()))`
  (`test_fl_w2_installed_client.ml:519`) and dune's action cache keys the
  test action on its declared deps (clients, manifest, baseline glob — not
  `src/karda/*.mli`), so an unforced `dune test` can replay a stale
  pass/skip. My first unforced `dune test -j 1 test/karda` also exited 0
  with a banner-only log; only `--force` exposed the failure. The report's
  §3 "Zero karda failures anywhere in the full-suite log" is faithful to
  the author's log but false of the lane head.
- Required fix (in ACL, mechanical, precedent-exact): update
  `test/karda/installed_api_baseline.json` digests for `syntax.mli` and
  `typed.mli` to `Digest.to_hex` of the current bytes — the same conscious
  manifest delta W1-vk applied in `cdafa229d` ("reconcile the … stale
  digests (Digest.to_hex of the current .mli bytes, same mechanism as the
  existing entries)") and DEF-J-09 in `d339b7894`. Then re-run
  `dune runtest -j 1 --force test/karda` and record the green tail in the
  report's test-evidence section, replacing the "zero karda failures"
  claim with the forced-run evidence.

### F2 (minor) — fail-closed claim overstated for unknown wrapper/credential tags (comment + report text vs code)

- `src/karda/value_view.ml:476-480` (comment above `when_output_datum_present`)
  claims "Any other wrapper tag is malformed ledger structure and fails the
  read at that point (TError), never silently counts as absent", and
  `lanes/DK-REPORT.md:58-59` repeats "Malformed shapes (unknown
  wrapper/credential tags) fail the read rather than counting as absent."
- The code does otherwise: the dispatch is
  `TIf (is_inline, if_carrying, TIf (is_hash, if_carrying, if_no))`
  (`value_view.ml:489-497`), so an unknown wrapper tag (≥3) takes `if_no`
  (not carrying, delta 0); likewise `when_credential_is_party`'s
  `PLt [cred_tag; 2]` (`value_view.ml:455-458`) sends an unknown credential
  tag to `if_no` (not at party) — no `TError` at that point. (The sibling
  comment at `value_view.ml:429-433` states the true behavior correctly.)
- Security-relevant behavior is still safe: an ignored shape can only drive
  the carrier count toward zero → missing-datum failure; it can never make
  the read accept a wrong datum, and tags ≥3 cannot occur in ledger-built
  contexts (`src/common/plutus_v3.ml:151-157` defines exactly 0/1/2). But a
  review-grade fail-closed claim must match the code. Fix the comment and
  the report sentence to the accurate wording (unknown tags are treated as
  non-carriers/non-parties and the read then fails closed through the
  exactly-one count), or make the code actually `TError` on unknown tags —
  either is acceptable; text-only correction is enough given unreachability.

### F3 (minor, record accuracy) — the report's `test_audit_plan` "pre-existing 3/6 failures" do not reproduce under the actual dune gate

- Under the same forced run, `test_audit_plan` **passes**: "Ran: 6 tests …
  OK". The 3/6 "JSON golden fc01/fc03/fc05 not equal" failures reproduce
  only when the executable is invoked directly (`./_build/default/test/karda/test_audit_plan.exe`
  → exit 1, "FAILED: … Failures: 3"), including from `_build/default/test/karda`
  — i.e. an execution-environment artifact of direct runs, not a property of
  the suite. The author disclosed it honestly but mis-attributed it as a
  suite failure pre-existing at base. No code change required; the revise
  round should note the artifact status so the controller's merge bookkeeping
  doesn't carry a phantom pre-existing karda failure.

### F4 (minor, hygiene) — stray `typescript` session log at the worktree root and pasted into a commit message

- Untracked file `typescript` (900 bytes, `script(1)` session capture of a
  direnv shell, Oct 4 00:36) sits at the worktree root — outside the ACL
  paths; uncommitted, so no diff-range violation, but it should be deleted.
- The same transcript is embedded mid-message in commit `6f24c9b35` (between
  "party width (E2702)," and "party (E2705)," the message contains
  "^D%direnv: loading … Script started, output file: typescript … Script
  done"). No attribution trailer is present in any of the three commits
  (verified via `git log --format=%B`), so the commit-message law is intact;
  this is cosmetic pollution only. Do not rewrite history for it; just
  delete the file and note it.

### Non-findings verified clean (for the record)

- ACL: the diff touches only `src/karda/`, `test/karda/`, and
  `lanes/DK-REPORT.md` — exactly the WO-D-K ACL; no out-of-WO path, so no
  ACL-amendments entry is needed; frozen paths
  (`migration-ledger.json`, `corpus-idiomatic/`, `examples/corpus-idiomatic/`,
  `test/family/locked_fc01/`, `flake.nix`) untouched by the range.
- Additive-only: existing view keys keep their argument shapes and meaning
  (`typed.ml:344-371` unchanged arms for `lovelace_at`/`asset_at`/`asset`/
  `count_at`); the parse-level widening of `parse_view_arg`
  (`syntax.ml:584-612`) only moves some refusals from parse to check with
  the program still rejected (report finding 7 admits this; no test pinned
  the old parse text — I grepped); the new `=` admission
  (`typed.ml:547-571`) is guarded to a unit-literal bound on the other side
  and the lowering refuses everything else (`value_view.ml:187-217,
  851-870`); corpus + locked fixtures confirm behavior parity.
- Fail-closed semantics of the reads: exactly-one carrier law with
  zero→TError and ≥2→TError (`value_view.ml:650-706`), datum-hash resolution
  miss→TError (`value_view.ml:581-596` with `bind_pair_lookup`'s miss
  branch), declared-tag mismatch→TError and static chain arity/non-integer
  failures (`value_view.ml:683-720, 722-745`), typing bounds (tag host-int,
  index 0..1024, `int`-only field type — `typed.ml:321-345, 256-289`).
  Credential/address/OutputDatum shapes match the substrate's attested
  machinery (`when_at_pubkey` `value_view.ml:267-313`; tags at
  `src/common/plutus_v3.ml:142-158`).
- Test quality: `test/karda/test_datum_views.ml` is genuinely value-level —
  BE-009 CEK evaluation on constructed Plutus V3 fixtures with concrete
  accept/reject cases per WO definition-of-done (a),(b),(c); located
  diagnostics assert exact code + line/column. Existing tests only extended
  (`test_k1a_serializer_core.ml:76-83` adds match arms forced by the widened
  variant, no assertion touched; `test/karda/dune` adds the suite name);
  `test_value_views.ml` untouched and green.
- Report honesty: the D-S dependency, exactly-one-carrier design choice,
  index bound, single-require route law, and no-golden-corpus scope are all
  admitted (`DK-REPORT.md` §6); the REGISTER PROPOSAL (KRD-40 + KRD-15(5)
  amendment) is present and well-formed. The one undisclosed item is F1 —
  judged a blind spot rather than concealment given the cache/skip mechanics
  and the author's otherwise-full disclosure.

## Checks run (commands and output tails)

1. Commit/branch law — `git log --format='%H%n%an <%ae>%n%B' ac04a625e..HEAD`:
   three commits, plain author identity, **no attribution trailers**; one
   message contains the F4 transcript paste. `git branch -r --contains HEAD`
   → empty (not pushed); no tags on the range.
2. Fixture pins — `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`:
   `e04afa5e…e3c`, `3a8ae2ce…196`, `964b9604…9d9`, `ad279f33…153`,
   `a806be07…ff5` — byte-identical to the report's before/after table; the
   karda digest equals the register's recorded digest
   (`sections/karda.md:5`).
3. Fixture routes — all five commands from COMMON-LAWS run at head:
   cabol parse → **1**, pascard parse → **1**, adabasic parse → **1**,
   karda check → **1** (`karda syntax line 1, column 1-line 1, column 1:
   unexpected character` — verbatim the recorded baseline), cardalog check →
   **1**.
4. Corpus spot-check (7 karda units, head worktree) — CU-001, CU-005,
   CU-021, CU-051, CU-104, CU-201, CU-230 via `dune exec karda -- check`:
   diagnostics match each unit's VERIFICATION.md byte-for-byte (`karda
   vector: empty` for the deep units; the line-1 parse rejection for the
   pre-lock units); spot exit checks CU-201/CU-005 → exit 1, matching the
   recorded `exit: 1 / parse-rejected-route-prelock`.
5. Build — `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
6. Scope tests (uncached, per-test executables) —
   `test_datum_views.exe` → "Ran: 12 tests in: 0.30 seconds. OK";
   `test_value_views.exe` → "Ran: 12 tests … OK";
   `test_k1a_serializer_core.exe` → "Ran: 12 tests … OK";
   `test_audit_plan.exe` (direct) → "FAILED: … Failures: 3" (F3 artifact).
7. Lane test scope — `DUNE_CACHE=enabled direnv exec . dune test -j 1
   test/karda` → exit 0 but banner-only log (stale action cache; not
   accepted as evidence), therefore `dune runtest -j 1 --force
   --display=short test/karda` → **exit 1**, 69 executables, single failure
   `test_fl_w2_installed_client` (F1 quote above); `test_audit_plan` 6/6 OK
   under dune.
8. Digest forensics — md5 of base vs head `syntax.mli`/`typed.mli`/
   `audit_plan.mli` against `installed_api_baseline.json` (numbers in F1;
   `audit_plan.mli` unchanged, digest still matches).

Not run: the full-repo suite (controller-owned at merge) and the five
out-of-ACL pre-existing failures the report names (backend/pascard/blaster)
— outside this review's named scope; I did not re-verify the report's
base-clone demonstration for them.

## Required for the next round

1. F1 manifest delta (syntax.mli + typed.mli digests) + forced
   `dune runtest -j 1 --force test/karda` green tail recorded in the report.
2. F2 wording corrections (code comment and report sentence), or code made
   to match the claim.
3. F3 record correction in the report (audit_plan direct-run artifact).
4. F4 delete the stray `typescript` file.
