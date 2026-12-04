# Muse Gate 4 round 2 — F-INT2 follow-up review

**Scope:** `scripts/blaster_campaign.py` (1218 lines, read in full), `scripts/test_blaster_campaign.py` (1523 lines, 31 tests, read in full), `lode/critical-review/blaster-completion-2026-09-30/campaign-driver.md` (240 lines, read in full), checked against `WO-F-INT2.md`, `muse/g4/final-review.md` (round-1 verbatim), `interfaces-freeze.md` §4, and the real `print_blaster_product_axioms.sh` pinned-tool law. Read-only; no builds, no test runs. Git unavailable (worktree `.git` points outside the sandbox — same caveat as round 1), so the "three commits" boundary could not be diff-verified; I reviewed worktree state against the WO-F-INT2 exact-edit text.

**Bottom line:** both P2 exact edits are applied faithfully and the surrounding P3 wins all landed too. Core machinery still sound. No remaining P1/P2.

## Findings

**P1 — none.**

**P2 — none.** Both round-1 P2s verified fixed:

- **P2-1 fixed.** `run_axiom_live_check` ([blaster_campaign.py](/private/tmp/cabol-blaster-g4-ws/review/scripts/blaster_campaign.py:779)) now invokes `["bash", RLT, str(cap), "--", "bash", LIVE_CHECK, …]` with `cap = self.matrix[fid][1]` (the row's TSV cap), keeps `timeout=cap + 120` as a safety net, and catches `TimeoutExpired` into a `(None, None, "live-check timed out…")` return that the caller records as an `error` attempt with a ledger note and `status="attempted"` — no crash, ledger saved via `finally`. All three `rlt.tsv` count assertions went +1 and pin the live-check cap: direct cap-pinning test (len 2, `rlt[1]` pins cap + names live-check), refinement test (len 3, all `1200`, `rlt[2]` names live-check), every-heavy-command test (len 2, both `1200`). Doc step 2 names "(Make target, UL rebuild, live-check)" in the routed set and step 3 spells out the RLT-wrapped live-check command plus the safety-net degradation. This also matches freeze §4 ("`#print axioms` under `scripts/run_lake_timeout.sh`", live-check contract "under `scripts/run_lake_timeout.sh`").
- **P2-2 fixed.** `main()` calls `proof_tools_error(os.environ)` immediately after the blanket-override refusal and before row parsing / driver construction — exit 2, no subprocess launchable before it (`CampaignDriver.__init__` only reads files). The check mirrors the real script's law exactly: empty var → refuse; `bin/lake` must be a file and executable; `LAKE`, if set, must string-equal the pinned path; every refusal prints the `nix build .#blaster-proof-tools --no-link --print-out-paths` hint. Equivalence to production verified line-by-line against `print_blaster_product_axioms.sh:95-109` (same three legs, same fail-closed direction; the driver's `is_file` leg is strictly tighter than the script's `-x`, which can only refuse earlier). Fake axioms shim enforces the same law (`:?…`, `-x`, LAKE default + equality); `run_driver` exports a stub tools dir; `test_missing_proof_tools_fails_closed` covers unset/empty/missing-dir/non-executable/`LAKE`-mismatch, each asserting exit 2, var + hint named, empty `rlt.tsv`/`make.tsv`/`axioms.tsv`, row `open` with zero attempts. Doc has the Prerequisites section with the one-time B5.2 build.

**Core-machinery spot-check (all still PASS):** immutable attempts (`mkdir exist_ok=False`, dir-scanning attempt numbering, only deletion primitive in the file is the atomic-write tmp `unlink`, `finally` only saves the ledger); retention ordering (copy-then-`--log`-at-copy, hash-at-call-time test); resume revalidation (cached registry + receipt/digest/log checks, downgrade clears acceptance, never inherits); fresh-status closure gate (uncached `classify_row`, requires `Valid` + `productClosed`, verdict + reason recorded); byte-identity regression (receipt bytes, full attempt-1 tree bytes, ledger-record equality).

**P3-1 (new, minor). Inner live-check bound still ambient-controlled.** The outer RLT wrapper now enforces the TSV cap, but the script's inner lake build honors ambient `BLASTER_AXIOM_LIVECHECK_TIMEOUT_SECONDS` (default 600), which the driver neither pins nor mentions. Trust-safe in both directions (small → fail-closed row error; huge → outer cap still kills), so this is authority hygiene only.
*Exact edit:* in `run_axiom_live_check`, pass an explicit child env with `BLASTER_AXIOM_LIVECHECK_TIMEOUT_SECONDS=str(cap)` so the TSV is the single authority for both bounds.

**P3-2 (new, nit). Test-docstring overclaims routing evidence.** The module docstring says routing is "asserted via the shim + grep-level negatives", but the only `DRIVER.read_text` grep test covers the blanket-default refusal, not routing (routing is asserted behaviorally via `rlt.tsv`, which is stronger; the operator doc attributes the grep negatives correctly).
*Exact edit:* reword to "asserted via the shim (`rlt.tsv` cap pins on every heavy step); blanket-refusal additionally pinned by grep-level negatives".

**Observation (no action required):** the P3-1 status/writer timeout degradations and the P3-8b mid-campaign exit-2 path are code-only (no `FAKE_STATUS_*`/writer-sleep hooks), untested — but every one degrades to refusal/exit-2, never toward closure. Round 1's exact edits didn't ask for tests there either.

## Commands run (all read-only)

Full file reads (driver, suite, operator doc, WO-F-INT2, round-1 review, live-check script, `run_lake_timeout.sh`); `grep` for `subprocess.run`/`Popen` call sites (5: git-rev-parse, status CLI, RLT-bounded, writer, live-check-now-RLT), deletion primitives (only tmp `unlink`), `RLT_REL`/`DRIVER.read_text` in tests, `FAKE_STATUS`/status-failure hooks (none), `BLASTER_AXIOM_LIVECHECK_TIMEOUT_SECONDS` (absent from driver/tests/doc), test count (`31`); `python3 -c` cross-check that `FROZEN_MATRIX` == committed TSV (24/24 identical; 3600s rows exactly ctf-07 + bank-13; non-plain exactly ctf-06/ctf-07/ctf-09/bank-04); `sed` read of freeze §4. No test runs, no Lake/lean/nix/dune invocations.

## Frozen-syntax + claims statements

- **Frozen syntax:** no violation. The F-INT2 file set contains no CABOL/Lean/corpus writes and no syntax claims; no schema changes — frozen §5 row/attempt shapes are byte-pinned by `test_row_shape_matches_frozen_section5`, and `FROZEN_MATRIX`/row-model constants are untouched (24/24 TSV-identical as re-verified above).
- **Claims:** doc's "31 tests" matches `grep -c "def test_"` (31 = 26 + unset-proof-tools, 2 live-check legs, open-verdict, make-target pin); every coverage item in the doc's Tests section corresponds to a test method I read; operator-doc Prerequisites/Commands/Resume/Ledger sections match `main()`/`execute_row`/revalidation behavior, including the P3-8 precision fixes (baseRevision at first closure, mid-campaign exit-2 caveat, nix-store pinned-durable note, null-`proofRevision` 0/24-by-design caveat).

VERDICT: ACCEPT
