# Lane DEMO — EVIDENCE: first loop family WITH ledger effects

**Date:** 2026-10-03 · **Controller:** kimi · **Implementor:** mus · **No commits.**
**Dossier:** `lode/critical-review/midnight-ledger-loop-demo-2026-10-03/`
**Scratch:** `SCRATCH/midnight-ledger-loop-2026-10-03/`
**ACL:** `examples/midnight/r7_ledger_map_loop.cabol` (NEW only),
dossier, scratch. Zero existing files modified (acceptance-critical).

Measurement header (fresh compiles): host `Darwin MacBook-Air.local
25.5.0 arm64`; binary `_build/default/src/cabol.exe` sha256
`3ef691dab9566dd29691d5bf8d0ae9d8b324600908a126eddab9e2f6ef1bd22a`;
git HEAD `2b6ca1ed0` (Lane B `486510848` in-history). Direct route =
default backend (`official-direct-zkir`, no flag). Gate tools absent
on this host — see Lane PERF EVIDENCE §0 (same environmental facts).

## 0. Example-directory gate check (Phase 0 verdict: PROCEED in examples/)

Grep `test/`, `src/`, `scripts/` for `examples/midnight` (2026-10-03):

1. `scripts/test/midnight_cli_machine_tokens.sh:14` — pins ONE file
   (`privacy_bulletin_board.cabol`). A new file cannot affect it.
2. `scripts/test/midnight_unlowered_guard.sh:48` — globs
   `examples/midnight/*.cabol`, compiles each (nonzero exits
   tolerated, line 64-68), sweeps fresh artifacts for retired
   tokens. NO registry, NO golden list, NO expected-count assertion
   (verdict line reports free `N sources swept`). A new file extends
   the sweep set but cannot flip the verdict unless its own
   artifacts contain retired tokens — i.e. the gate working as
   intended. Benign.

Beyond the WO's grep scope, one more enumerator checked (build gate):
`Makefile:279` `compile-examples` (CI) compiles every
`examples/**/*.cabol` and fails if ANY exits nonzero. Control run
2026-10-03: the gate's exact command on the EXISTING
`privacy_bulletin_board.cabol` exits **1** on this host (gate tools
absent — environmental, pre-existing). A new midnight example
cannot change this host's verdict (fail stays fail). CI-tooled-env
constraint recorded: the final contract shape must exit 0 under
that command wherever the existing examples do; if the terminal
shape is a nonzero-exit refusal even with tools present, the file
moves to SCRATCH and this section is amended. (Refusal exit codes
are established in Phase 1.)

**Verdict:** author at `examples/midnight/r7_ledger_map_loop.cabol`.
No expected-blocker registry or golden list enumerates the
directory. Finding reported per WO either way.

**Amendment 2026-10-03 (terminal shape fails pre-gate):** the final
v1 shape exits 1 on front-end `TYPE004` deterministically, WITH or
WITHOUT gate tools (pre-gate refusal — §1). Per the recorded
commitment, the file was MOVED to
`SCRATCH/midnight-ledger-loop-2026-10-03/r7_ledger_map_loop-v1-final.cabol`
(verbatim, sha-pinned in §1) so a tooled CI `compile-examples` run
cannot regress on it. `examples/` is byte-identical to HEAD
(git-clean); all probe contracts live in scratch.

## 1. Compile probes (Phase 1 — terminal: NO promoting shape)

Direct route, default backend, this host (gate tools absent: every
run also carries the environmental
`MIDNIGHT-BACKEND-OFFICIAL-DIRECT-FAILED`; only NON-gate verdicts
are tabulated as signal). Variants in
`SCRATCH/midnight-ledger-loop-2026-10-03/` (names below are
relative to it).

| # | file | shape | exit | verdict (verbatim, gate pair omitted) |
|---|---|---|---|---|
| v1 | `r7_ledger_map_loop-v1-final.cabol` | INTEGER map, `MOVE TOTAL TO BALANCES(IDX)`, static loop 1..4, disclosed scalar write outside | 1 | `error: [TYPE004] MOVE: numeric source to alphanumeric destination` (line 20, front-end; no artifacts) |
| g | (golden, not mine) `test/golden/midnight/map_insert_abi/map_insert_abi.cabol` | INTEGER map, `MOVE NEW-BALANCE TO BALANCES(ACCOUNT-KEY)` (var value, octet key), no loop | 1 | SAME `TYPE004` line 20 — pre-existing, loop-independent (confirms followup2 dossier note) |
| lit | `literal-probe.cabol` | INTEGER map, `MOVE 1 TO BALANCES(ACCOUNT-KEY)` (unit-test source verbatim) | 1 | SAME `TYPE004` line 14 — literals fail too; the unit test passes only because it invokes lowering directly, bypassing `src/validation/type_checker.ml` |
| add | `add-probe.cabol` | DATA map, `ADD 1 TO DATA-MAP(ACCOUNT-KEY)` (unit-test source verbatim) | 1 | `error: [TYPE001] ADD: operand is alphanumeric, expected numeric` line 14 |
| alp | `alpha-probe.cabol` (characterized NEGATIVE, non-candidate) | INTEGER map, `MOVE "A" TO BALANCES(ACCOUNT-KEY)` | 1 | front-end silent; backend `error: [MIDNIGHT-TYPE-002] Assignment to BALANCES(KEY) requires a Uint value, but found Bytes<1>.` — the pincer: front-end demands alphanumeric, backend demands Uint; empty intersection via CLI |
| v2 | `v2-datamap.cabol` | DATA map, `MOVE PAYLOAD TO DATA-MAP(IDX)` (`PAYLOAD USAGE DATA`), loop 1..4 | 1 | front-end silent (RawData, predicted); value kind accepted; `error: [MIDNIGHT-MAP-001] DATA-MAP lookup: key must be BYTESTRING / Bytes<32>, but found Uint` ×4 (once per unrolled iteration — the loop DID unroll) |
| v3 | `v3-invariant-key.cabol` | DATA map, invariant octet linkage key, loop 1..4 | 1 | NO compiler errors; artifacts written; circuit `run`: `officialTextCandidateReady: false`, `officialIrSourceJsonCandidateReady: false`, blockers `["official-duplicate-output-wire"]` (scope + irSource). Encoder input: 34 instructions, 4× `wire.map-insert` (instr-0003/0006/0009/0012) sharing output wire **`wire-0006`** |
| v5 | `v5-single.cabol` | DATA map, SINGLE insert (no loop) + scalar write | 1 | NO front-end/map errors; `textReady: True`, `irReady: False`, irBlockers `["official-irsource-data-boundary-semantics-not-lowered", "official-irsource-map-insert-value-type-unsupported"]` — proves `official-duplicate-output-wire` is REPETITION-induced (absent here) AND that DATA-map values never lower (even singly) |
| v4 | `v4-occurs-keys.cabol` | DATA map, `SLOT(IDX)` keys over `05 SLOT OCTET-VECTOR LENGTH 32 OCCURS 4 TIMES` | 1 | `error: [CABOL-SYNTAX-ERROR]` line 13 col 40 — the `zk_storage_clause` grammar alternative hardcodes `occurs = None` (`src/parser/parser.mly:403-413`); OCTET-VECTOR + OCCURS is ungrammatical |
| v4b | `v4b-picx-keys.cabol` | DATA map, `SLOT(IDX)` keys over `05 SLOT PIC X(32) OCCURS 4 TIMES`, 4 literal pre-assignments | 1 | parses, zero errors, BUT `status: "no-official-text-candidate-circuits"` (0 circuit rows); encoder input still 4 map-inserts sharing `wire-0006`. Root visible in `contract.compact`: `const slot: Bytes<32> = pad(32, "");` — the OCCURS table collapsed to ONE value, all four `SLOT(n)` pre-assignments SILENTLY DROPPED, `slot[idx__N]` indexes a 32-byte scalar (compact-emission miscompile; direct route fails closed downstream) |

Variant-file pins (sha256, 2026-10-03; controller re-runs via
`cabol.exe compile <file> -o <dir>`):

| file | sha256 |
|---|---|
| `r7_ledger_map_loop-v1-final.cabal` | `1c2c5e5b…07214` |
| `v2-datamap.cabol` | `6a078bad…e5a9d9` |
| `v3-invariant-key.cabol` | `8ada211d…31fa4` |
| `v4-occurs-keys.cabol` | `ee525a23…0911` |
| `v4b-picx-keys.cabol` | `53570eb0…f654` |
| `v5-single.cabol` | `96d58661…277` |
| `literal-probe.cabol` | `d7af87e0…2324` |
| `add-probe.cabol` | `ad28d7c0…9ce0` |
| `alpha-probe.cabol` | `5d249989…65cf` |

**Terminal conclusion:** no source-only shape promotes. Three
independent compiler-side blockers (any one fatal; full proposal in
REPORT.md):
1. Front-end `src/validation/type_checker.ml`: MAP-OF destinations
   unconditionally Alphanumeric → TYPE004/TYPE001 reject every
   integer-valued map write; backend simultaneously requires Uint
   (MIDNIGHT-TYPE-002). Lifting needs src/ changes.
2. Backend plan/emit (codex-owned): repeated map-inserts share one
   output wire → `official-duplicate-output-wire`; needs
   per-generation output wires (followup1-D1 analog).
3. Backend IrSource: DATA-map values never lower
   (`map-insert-value-type-unsupported` +
   `data-boundary-semantics-not-lowered`) — blocks the only
   front-end-passing value type.
Plus finding: OCCURS working tables silently dropped in compact
emission (v4b) — needs support or loud refusal; OCTET-VECTOR +
OCCURS ungrammatical (parser).

Phases 2–3 NOT reached (require Ready): no proving ladder, no
devnet cycle, no new submissions of any kind. Preprod untouched
(per WO, not authorized).
