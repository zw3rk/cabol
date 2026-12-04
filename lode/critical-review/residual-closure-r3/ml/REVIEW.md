verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r3 lane review, fresh context)

# ML lane review — minting purpose boundary (residual-closure R3 wave 1)

Worktree `../cabol-ml-res01`, branch `family/ml-res01`, diff range
`b23ed93149f14182d88a97927e39a15eeb683f2f..HEAD` (3 commits:
`13e984adf` relations, `fe0add137` tests + digest re-pin, `235b3f00c`
report). Claimed outcome: **shipped**. Every check below was executed by
me in the worktree on 2026-10-08; nothing is taken from the worker's
report without an independent run or read.

## Verdict rationale

The minting boundary genuinely exists with value-level semantics, is
fail-closed on every wrong-purpose and malformed shape I could construct
(my own probe shapes, not the worker's), keeps compile at the banked
CLG-25 recorded posture with zero grammar/lexer changes, and the full
failure-set gate reproduces the recorded 17-signature base with 0 NEW.
The one pinned-test change is a sanctioned capability flip with identical
assertion strength. The report is honest: every limitation I found
independently was already disclosed in its §7, and each disclosure
checked out against the code.

## Numbered findings

1. **[LOW, reporting] The mli digest re-pin disclosure omits the
   before/after digests.** Report §1 file table (ML-REPORT.md:69)
   describes the `cardano_relations.mli` re-pin mechanism and "assertion
   strength unchanged" but does not state the old digest; the flip's
   before (`9fe32197c1856822a9a9738abfabdb91`) → after
   (`4c3cc750fe1002f1a0651de3d38d32d5`) values are recoverable only from
   the commit diff (test/cardalog/test_ox_h11_installed_client.ml:212→225).
   The flip itself is sanctioned and verified (see check C4): identical
   exact-digest pin form, and the new digest equals md5 of the current
   source mli. Contrast: the E2512 widening disclosure (§7.3,
   ML-REPORT.md:254-263) does carry the before/after message text.
   Non-blocking; the substance is fully disclosed and machine-checkable.

2. **[OBSERVATION, WO wording vs precedent] "wrong-purpose clauses
   reject located" is shipped as data-level rejection, not a source-span
   diagnostic.** On the typed/reference route the purpose is a property
   of the ScriptContext fixtures, not of the source, so a spending- or
   rewarding-shaped context rejects by zero rows / clause failure (my
   probe 1b) while located diagnostics exist for malformed family uses
   (E2961..E2978 matrices, E2979/E2512 pairing, E2513 width, E2301
   unground key, E2004 cross-nominal — all at exact spans in the green
   suite). This is exactly the CLG-22/XR rewarding idiom the WO names as
   its template (register `sections/cardalog.md:993`, "one row for a
   minting context, zero rows for a non-minting"). Recording so the
   controller reads the WO wording against the precedent, not as a dodge.

3. **[OBSERVATION, disclosed and verified accurate] A purpose-only
   residual skeleton accepts a Minting ScriptInfo whose single field is
   not a bytestring** (my probe 2d: `Constr 0 [I 5]` → success). This is
   the pre-existing `purpose_gate.ml` scope — tag + exact field count
   only (`src/backend/purpose_gate.ml:22-28` guard_shape,
   `:59-76` tail-walk: short fails on the tail, long on the emptiness
   check) — disclosed at ML-REPORT.md §7.4 with the bytestring decode
   correctly located in the policy-binding leg (`with_minting_policy`,
   `src/backend/residual_sc_fragment.ml:3206-3236`, `PHeadList` +
   `PUnBData` at :3233). Not a lane-introduced weakening: the lane diff
   touches no backend file, and the spending purpose has the same
   deferred-payload law.

4. **[OBSERVATION, disclosed and verified accurate] The duplicate-key
   mint fixture refuses (E2588) only when `tx_mint` is declared** — the
   check is gated on `registry.mint`
   (`src/cardalog/cardano_relations.ml:3057-3082`), so a count-only
   module dedups a repeated decoded key instead of refusing (the suite's
   dedup test exploits this bytewise). Disclosed at ML-REPORT.md:245-253
   (§7.2) with the honest-count rationale; the count is the distinct-key
   map size by construction. Matches the XR idiom (one fixture, keyed +
   count views).

5. **[INFO, additive-only defense verified] The three new reserved names
   (`mint_policy_id`, `tx_mint_asset`, `mint_asset_count`) take over
   previously user-definable predicate names.** Defended exactly as the
   CLG-22 precedent: zero occurrences of the names in any `.clog` under
   `examples/` (my grep; matches ML-REPORT.md:113-116), the cardalog
   sweep is per-row exit-identical to `sweep-r2-final.jsonl` (check C6),
   and the full failure set is unchanged (check C5). The other name
   matches in `test/test_blaster_theorem.ml` are CABOL/blaster artifact
   names, a different frontend.

## Checks I ran (with output tails)

All commands serialized (`-j 1`, `DUNE_CACHE=enabled`, `direnv exec .`)
in the lane worktree, per the host-load law.

- **C1 Build**: `DUNE_CACHE=enabled direnv exec . dune build -j 1` →
  exit 0. Also `dune build @install -j 1` → exit 0 (for the digest and
  probe linking).
- **C2 New suite**: `DUNE_CACHE=enabled direnv exec . dune exec
  test/cardalog/test_minting_boundary.exe` → `Ran: 22 tests in: 0.11
  seconds. OK` (matches the claimed 22/22).
- **C3 Forced ACL gate**: `DUNE_CACHE=enabled direnv exec . dune test
  -j 1 --force test/cardalog/` → exit 0; `grep -c "Ran:"` = 60,
  `grep -c "FAILED\|Error:"` = 0, 60 OK blocks — the claimed "60
  per-runner OK" reproduced, including `test_ox_h11_installed_client`
  (Ran: 2, OK) with the re-pinned digest, the new minting suite (Ran:
  22), and the sibling XR `test_rewarding_boundary` (Ran: 23).
- **C4 Digest re-pin**: `md5 -q src/cardalog/cardano_relations.mli` →
  `4c3cc750fe1002f1a0651de3d38d32d5` = the new pin at
  test/cardalog/test_ox_h11_installed_client.ml:225; the installed copy
  (`_build/install/default/lib/cabol/cardalog/cardano_relations.mli`)
  is built from the same tree (@install). Assertion form identical to
  the old pin (exact-digest tuple).
- **C5 Failure-set gate (REQUIRED)**: `DUNE_CACHE=enabled direnv exec .
  dune test -j 1` (full tree) → exit 1 with failing signatures
  extracted via `sed -E 's/^Error: (.+):([0-9]+):.*/\1:\2/' | sort -u`:
  **17 observed; `diff` against
  `lode/language-family/residual-closure-2026-10-05/base-test-failures.txt`
  → empty (IDENTICAL, 0 NEW)**. The set matches the report's §3 list
  exactly (`a4g-fc05-residual:12`, `adabasic-installed-api:0/1/8`,
  `constant provenance:6/7`, `CPS producer seams:0/1/10/11/12/13`,
  `flagship-envelope:5`, `lsp_compile_helper:5`,
  `pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`,
  `threshold-v2:15`). No rerun discriminator needed (nothing
  out-of-record; the CL-noted load-sensitive flake class did not
  appear).
- **C6 Sweep**: `python3 scripts/test/family/route_sweep.py --langs
  cardalog [--out /tmp/ml-review-sweep.jsonl]` → exit 0, `sweep: 154
  rows HOLD 154 IMPROVE 0 REGRESS 0 / cardalog HOLD 154 IMPROVE 0
  REGRESS 0`; scripted per-row `current_exit` comparison vs
  `sweep-r2-final.jsonl` → 154 post rows, 154 ref rows, **0 diffs**.
- **C7 Fixture pins + routes**: `shasum -a 256
  test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  → the five pins match ML-REPORT.md §4 exactly; `git diff
  b23ed9314..HEAD --stat -- test/family/locked_fc01/ examples/
  lode/language-family/corpus-idiomatic/` → empty (bytes unchanged, so
  the banked before-exits carry). The five routes at HEAD via the built
  executables: cabol parse 0 (`Successfully parsed … Contract:
  FAMILY-VESTING-CLAIM`), pascard parse 0, adabasic parse 0, karda
  check 0, cardalog check 0 (`cardalog.locked.manifest.v1`, lowering
  `accepted-pending-route (A6)`) — CLG-25 posture live.
- **C8 My own wrong-purpose + malformed probes** (compiled standalone
  against the installed lane libs — `ocamlfind ocamlopt -package
  cabol.cardalog,cabol.backend,str,zarith -linkpkg`; NOT a worktree
  file):
  - Reference model, dual-purpose module (mine, not the worker's):
    minting context → `mint_policy_id rows=1` (own policy bytes),
    `mint_asset_count rows=1`, `mint_ok rows=1`; **rewarding-shaped
    context only (`~reward_credential` + `~withdrawals`) →
    `mint_policy_id rows=0`, `mint_asset_count rows=0`, `mint_ok
    rows=0` while `reward_pubkey_credential rows=1`,
    `withdrawal_count rows=1`, `reward_ok rows=1`** — per-purpose
    fail-closed on my shape; absent context → all views 0 rows; mint
    fixture without policy fixture → head 0 rows (FAM-2: no fabricated
    identity).
  - Residual route `purpose(minting). go.`: proper minting ScriptContext
    → success; spending ScriptContext → failure; **Minting ScriptInfo
    with TWO fields → failure; rewarding-shaped ScriptInfo `Constr 2
    [bytes]` → failure; non-Constr ScriptInfo `I 7` → failure**; single
    INTEGER field → success (the disclosed §7.4 scope, finding 3).
- **C9 Locked-surface refusal (my shape)**: a `/tmp` module with a
  `minting_script(Policy)` head through `cardalog_main.exe check` →
  exit 1, `CLOG-E3007: …:11:9-11:31: script purpose constructor
  'minting_script' is not attested on the locked surface` — the banked
  CLG-21 non-spending refusal, located, unchanged
  (`src/cardalog/locked_surface.ml:1084-1089`; file not in the lane
  diff).
- **C10 Law-compliance greps**: diff touches exactly the 7 ACL files +
  the report (`git diff --stat`: cardano_relations.ml/.mli,
  reference_runtime.ml, test/cardalog/{dune,
  test_minting_boundary.ml, test_ox_h11_installed_client.ml},
  ML-REPORT.md) — zero grammar/lexer changes (the whole src/ diff is
  two relation files + three match-only `table_for_name` arms at
  reference_runtime.ml:391-405); commit messages plain, no attribution
  trailers; `family/ml-res01` has no upstream (never pushed); corpus
  ledgers untouched (C7 empty diff); no ML-dispositions file, correct
  under the WO's "no coverage rows owned — dispositions file N/A".
- **C11 Code reads (full diff read)**: pairing guards
  (cardano_relations.ml:1665-1685: widened E2512 keeps code+span,
  family-naming message; new E2979 mirrors the XR E2690 analog),
  materialization (:2200-2270: head row canonicalized to the decoded
  payload; keyed view shares the `~mint` fixture; distinct-decoded-key
  count), `typed_tuple_matches` arms (:2788-2800), table
  re-verification (:3028-3040), explain lines, `?minting_policy`
  threaded through analyze_source/analyze_checked_impl. The
  None-fallback planner stubs use `registry.signatory.declaration.span`
  — `signatory` is a non-optional record field (mli:309), so the
  fallback is total; the idiom is the pre-existing XR shape (30
  occurrences at base). Old E2512 message pinned nowhere (`grep -rn
  "provided tx_mint fixture has no exact declaration" test/` → empty;
  other relations' pairing messages untouched and still green under
  C3). `CLOG-E2961..E2979` appear nowhere outside the lane's two files
  (grep over src/ test/ lode/).
- **C12 Register**: `CLG-26` absent from
  `lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
  at BOTH the lane fork and the controller HEAD `f8923d7aa` (tail is
  CLG-25 at :1171) — ML's proposed CLG-26 is free and non-colliding
  (no sibling drafts a CLG number: MC→CBL-39, MA→ABA-31, MK→KRD-27,
  MP amends PAS-11). The CLG-15 amendment text correctly targets the
  existing CLG-15 gap row (register :351). Note: the ask's register
  path `sections/cardalog.md.md` does not exist; the actual file is
  `sections/cardalog.md` (doubled extension in the ask).

## Dimension summary

- **A Law compliance**: PASS (C7, C10, C11; the single pinned-test
  change is a sanctioned capability flip, C4; finding 1 is the only
  nit).
- **B Outcome honesty**: PASS — shipped is true with value-level
  semantics (C2, C3, C8), failure-set gate 17/0 NEW (C5), sweep
  154 HOLD 0 REGRESS with r2-final-identical exits (C6), zero
  grammar/lexer change and compile still CLOG-LOCKED-ROUTE (C7, C9).
- **C Implementation correctness**: PASS — fail-closed on malformed
  data (C8, C11), exact-position diagnostics (C2 spans), no silent
  acceptances beyond the disclosed and pre-existing purpose-gate scope
  (findings 3-4), no weakened tests (C3 forced, C4).
- **D Test quality + report honesty**: PASS — 22 real value-level
  tests green with exact-span error matrices; report claims match the
  diff everywhere I checked; limitations admitted, scoped, and true;
  REGISTER PROPOSAL present, correctly numbered, free (C12).
