# XR-cardalog lane review — gap-closure W3 (rewarding purpose boundary)

reviewer: GLM-5.3 (gap-closure w3 lane review, fresh context)
date: 2026-10-05 · worktree `/Users/angerman/Projects/zw3rk/cabol-xr-cardalog-gap01`
· branch `family/xr-cardalog-gap01` (local only) · range
`2dd36f6f839304038caba1552fdd9fb7d913801a..HEAD` (3 commits: `0808d666f`,
`7df9a6c5d`, `8b609fa32`).

## Verdict: **ACCEPT**

The lane ships exactly what the amended WO names as cardalog's carrier — a
reserved relation family for the REWARDING purpose head in the
`cardano_plutus_v3` checked registry — with zero grammar/lexer changes,
value-level tests through the reference executor plus a residual-route group
on concrete V3 ScriptContext data, located diagnostics at pinned spans, and
an honest, reproducible report. Every check I ran reproduced a claim the
report makes. Three minor findings below are cosmetic/coverage notes, none
blocking.

## Dimension A — law compliance

- **ACL**: diff touches 7 files — `src/cardalog/cardano_relations.ml`,
  `src/cardalog/cardano_relations.mli`, `src/cardalog/reference_runtime.ml`,
  `test/cardalog/dune`, `test/cardalog/test_rewarding_boundary.ml` (new),
  `test/cardalog/test_ox_h11_installed_client.ml`, and the report
  `lanes/XRcardalog-REPORT.md`. All inside the WO ACL
  (`src/cardalog/`, `test/cardalog/`, report path). No ACL amendments exist
  or are needed: controller-side
  `git log --follow` on
  `lode/language-family/gap-closure-2026-10-03/work-orders/WO-XR-cardalog.md`
  (integration branch) shows two commits (`e91a4d009` creation, `b2349b90b`
  gate findings — worktree names/{Lang} substitution), no ruling expanding
  the write surface. Verified zero diff lines under `examples/`,
  `corpus-idiomatic/` ledgers,
  `locked-surface-migration-2026-09-14/migration-ledger.json`, `flake.nix`,
  `test/family/locked_fc01/`
  (`git diff --stat <base>..HEAD -- <those paths>` → 0 lines).
- **Fixture pins**: `shasum -a 256` of the five locked fixtures reproduced
  the report's digests byte-identically
  (`e04afa5e…9e3c` .cabol, `3a8ae2ce…6196` .pascard, `964b9604…9d9` .abas,
  `ad279f33…153` .karda, `a806be07…ff5` .clog). Route checks run by direct
  `_build/default/…` executable paths (the report's finding-6 `direnv/dune
  exec` PATH pitfall reproduces — `dune exec`/`direnv exec` resolve a PATH
  banner tool; direct execution is the workaround): cabol parse **exit 0**
  ("Successfully parsed … Contract: FAMILY-VESTING-CLAIM"), pascard parse
  **exit 0**, adabasic parse **exit 0**, karda check **exit 0** ("ok: …"),
  cardalog check **exit 0** (`cardalog.locked.manifest.v1` manifest,
  `accepted-pending-route (A6)`). These are the banked post-Q-R
  acceptances: COMMON-LAWS' exit-1 table is the pre-Q-R baseline, the WO's
  branch point is the post-Q-R HEAD, and the review brief itself states the
  locked fixture now "parses/checks exit 0". Bytes and route behavior are
  unchanged by this lane (zero diff on the fixture dir; sweep exit-identity
  below).
- **Commits**: `git log --format='%B'` over the range → no
  `Co-authored-by`/`Generated-by`/attribution trailers (grep exit 1). Branch
  has no remote ref (`git for-each-ref refs/remotes` → no xr-cardalog row),
  no tags contain HEAD. Commit messages are accurate for their own trees
  (the `withdrawal_count` det→semidet flip ships in `7df9a6c5d` together
  with the discovering test, verified in both commits' diffs).
- **Campaign ledgers / corpus**: untouched (zero-diff check above); corpus
  grep for the five new reserved names over `examples/corpus-idiomatic/` →
  zero hits, so no corpus row can be taken over by the reserved-name
  extension.

## Dimension B — additive-only / per-purpose / FAM-2 / banked flips

- **Grammar**: no lexer/parser/surface file is touched — the new surface is
  ordinary `pred` declarations on the pre-existing checkable grammar
  (`src/cardalog/` only; `git diff --stat` confirms). A program that
  rejected still rejects: three malformed spot-checks through
  `cardalog_main.exe check` all exit 1 with located diagnostics
  (undeclared reserved use → `CLOG-E2001` at `2:1`; two malformed family
  declarations → `CLOG-LC2-E-SHAPE` at `1:1` via the pre-existing
  bounded-auth shape gate).
- **Locked fixture & sweep**: `route_sweep.py --langs cardalog` → **154
  rows HOLD 154 IMPROVE 0 REGRESS 0**; per-row `current_exit` compared
  against `sweep-qr-final-reverification.jsonl`: **0 diffs** (134 × exit 0,
  20 × exit 1 on both sides). The verdict label shift (reference IMPROVE
  134/HOLD 20 → now HOLD 154) is the re-banked ledger, exactly as the brief
  pre-authorizes and the report §5 documents — the exits are the evidence.
- **Corpus spot-check** (read-only, from
  `examples/corpus-idiomatic/cardano-2026-08-29/`): CU-001, CU-005, CU-008,
  CU-011 cardalog artifacts all exit 0 at HEAD **and** exit 0 in the
  qr-final reference — route behavior unchanged by this lane. (Note: those
  units' static `VERIFICATION.md` still carries the pre-QR text "exit: 1 /
  parse-rejected-route-prelock"; that is the campaign's recorded history,
  untouched by this lane per the zero-diff check — the operative base for
  this lane is the qr-final sweep reference, which matches.)
- **Per-purpose gating**: the new group (d) pins a `purpose(rewarding).`
  residual artifact accepting a Rewarding ScriptContext
  (`ScriptInfo = Constr 2 [pubkey credential]`), rejecting a Spending
  ScriptContext, and rejecting a malformed Rewarding ScriptInfo (wrong
  field count) — fail-closed both directions for the new purpose. The
  reverse cell for pre-existing surface (a spending artifact under a
  Rewarding context) has no direct cardalog pin, but the same tag guard is
  pinned by GEN-7 (`test_gen7_purposes.ml:137` — spending artifact rejects
  a minting context); pre-existing surface, outside this diff.
- **FAM-2 (identity context-only)**: source facts/rules defining any of the
  five relations are the located `CLOG-E2508` refusal (tested at `2:1`);
  credential values exist only through the `analyze_source` fixture
  parameters.
- **GB bitwise legacy spellings**: not applicable to this lane's diff
  (cardalog only; no `src/cabol`, `src/pascard`, or blaster path touched).

## Dimension C — implementation correctness

Read the full diff of `cardano_relations.ml`/`.mli` (505/62 added lines),
`reference_runtime.ml` (+23).

- Registry extension is the I-L/V-L/D-L idiom verbatim: five `relation_kind`
  constructors, `reserved_kind` names, exact
  `expected_signature`/`expected_determinism` (all five semidet; the
  keyed probes take the credential `In`), five-code validation blocks
  `E2660..E2689` + duplicates, planner stubs mirroring the pre-existing
  fallback shape (`registry.signatory.declaration.span` is safe —
  `validate_registry` requires `tx_signatory` via `CLOG-E2501`), guarded
  materialization, `typed_tuple_matches` arms, `validate_external_tables`
  re-verification, `explain` lines, and the
  `rewarding_boundary_fixture_row_identity` limitations field.
- Fail-closed semantics match the report's table: wrong-kind credential →
  zero rows (the per-kind views are disjoint by construction,
  `reward_pubkey_values`/`reward_script_values` match on
  `Some (Pubkey_stake _)`/`Some (Script_stake _)` against the declared
  kind); absent fixture → zero rows for every view including
  `withdrawal_count` (no default count — semidet, the T-L law; the det
  spelling would raise the executor's det-row-count error, which is why the
  flip shipped with its discovering test); fixture-without-declaration
  guards `E2690`/`E2691`; withdrawals fixture law rejects negative amounts
  (`E2692`) and repeated stake credentials (`E2693`, cross-kind equal
  payloads stay distinct — correct per V3 `Credential` constructors).
- No silent fallbacks found: every error path returns a located `error`
  (result type), `analyze_source`'s new parameters are optional-labeled and
  thread through both the current-context and parse paths, and
  `reference_runtime.ml` is five match arms gated on
  `declaration_is_reserved` (no behavioral change for other names).
- E-code block `E2660..E2693`: grep over `src/` + `test/` excluding the two
  lane files → zero collisions.
- Existing tests: `git diff` on test files shows one addition (the new
  suite + dune stanza) and one digest re-pin
  (`test_ox_h11_installed_client.ml:212`,
  `236f6716…` → `9fe32197…`) — the strict digest-equality assertion is
  unchanged, the value is re-derived through the test's own
  install+`Digest.string` pipeline (the recorded I-L/D-L/T-L procedure),
  and the test genuinely fails when the environment breaks (it errored when
  I ran it outside the nix shell), so nothing was weakened.
- Canonicalization: fixture credentials decode to the 28-byte payload
  (`decode_hex_nominal_literal`), so quoted typed constants join bytewise
  (uppercase-spelling test passes); cross-kind variable reuse is refused
  (`CLOG-E2004`, tested).

## Dimension D — test quality and the run

The new suite is value-level, not structural smoke: 23 cases covering
(a) check-positive minimal modules for all five relations; (b) accept/reject
on concrete fixtures with `External_typed` provenance, wrong-kind
zero-rows, rewarding-accepts/spending-shaped-context-rejects on the *same*
policy, bytewise datum-credential join and mismatch rejection, keyed
withdrawal presence/amount, join through the reward head, mixed-kind count,
empty-map zero, absent-fixture zero rows; (c) located diagnostics — the
full five-code signature matrix for `reward_pubkey_credential` at pinned
`line:col` spans, arity pins for the other four, keyed-mode `E2674`,
determinism `E2687`, `E2690`/`E2691` at `1:1`, `E2692`/`E2693`,
malformed-width `E2513`, cross-kind `E2004`, unground key `E2301` at
`4:33`; (d) the residual route on concrete V3 ScriptContext data
(rewarding accepts / spending rejects / malformed ScriptInfo rejects).

Checks I ran (all this session, in the worktree):

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → **exit 0**.
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force test/cardalog/`
  → **exit 0**; 58 `Ran:` blocks / 58 `OK` terminators; 0 `FAILED`, 0
  `Error:` lines (a case-insensitive grep for "error" yields 107 benign
  substrings inside passing assertion labels like `expected=reject
  actual=Failure(...)` — no real failures; exit 0 is authoritative).
- `_build/default/test/cardalog/test_rewarding_boundary.exe` →
  `Ran: 23 tests in: 0.14 seconds. OK`.
- `test_ox_h11_installed_client.exe` from `test/cardalog` inside the nix
  env → `Ran: 2 tests … OK` (re-pinned digest verified through the test's
  own pipeline).
- Fixture digests, five route exits, sweep + per-row comparison, corpus
  spot-checks, malformed spot-checks, E-code collision grep, trailer grep —
  as recorded under dimension A/B above.
- Not run: the whole-repo serialized suite (the controller runs it at
  merge, per the review brief); the report's full-tree 13-signature claim
  cites `base-test-failures.txt`, which exists controller-side with exactly
  those 13 signatures — I read the file but did not re-derive the full-tree
  run.

## Report honesty

Every falsifiable claim in `XRcardalog-REPORT.md` that I tested reproduced:
digests, route exits, sweep counts and per-row identity, 58 OK blocks,
23-test suite, E-code block availability, CLG numbering (register ends at
CLG-20; CLG-21 is the QRcardalog lane's pending proposal per its own
report, so CLG-22 is correctly next), the minting clause's inapplicability
(the register already carries `tx_mint` from V-L, so the WO's "add only
what the register names as missing" gives cardalog nothing), and the
det→semidet history. The seven disclosed findings are true and scoped; I
found nothing in the diff the report fails to disclose (its file table is
complete). The COMMON-LAWS report-contract sections are all present (the
sweep-delta section is inserted as §5 per WO constraint 4c — a benign
ordering addition).

## Findings

1. **Minor (diagnostic wording)** —
   `src/cardalog/cardano_relations.ml:1110` (`pubkey_hash_fixture_value`):
   a malformed `payment_key_hash` fixture payload is validated with
   `kind:`Script_hash``, so the `CLOG-E2513` message reads "… fixture
   **script hash** must be exactly 56 hexadecimal characters" even for a
   payment-key-hash credential (relation name and 56-hex/28-byte law are
   correct; `validate_hex` at `cardano_relations.ml:923-937` has no
   `Payment_key_hash` kind). Cosmetic; suggest a dedicated kind/message in
   a later polish lane.
2. **Minor (span-convention split within the new family)** — the
   withdrawals-law errors anchor at the declaring relation's statement span
   (`analyze_checked_impl`, span selection before
   `withdrawals_fixture_rows`), but the payload-shape `CLOG-E2513` for
   host-supplied fixture values anchors at the synthetic
   `<cardano-relations>:1:1` `default_span`
   (`cardano_relations.ml:292-297`). Defensible — host-API values have no
   source position — but inconsistent within one family; the test
   deliberately pins a message, not a span, for `E2513`.
3. **Observation, no action required** — the reverse wrong-purpose cell (a
   spending-purpose cardalog artifact under a Rewarding ScriptInfo) has no
   direct pin; the shared tag guard is pinned via GEN-7
   (`test_gen7_purposes.ml:137-139`, spending artifact × minting context)
   and the new group (d) covers the rewarding artifact's cells. Pre-existing
   surface, outside this lane's diff; a one-line future test would close
   the matrix.

None of these block the merge: the lane's semantics are correct and
fail-closed, the laws are honored, and the evidence chain is reproducible.
