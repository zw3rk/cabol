# Release notes — v0.9.3 (current)

> Status: **current release v0.9.3** (2026-12-26). The v0.9.2 notes
> below are kept as the historical record.

v0.9.3 is the round-4 remediation release across the full
thirteen-language family plus the Midnight target, still via the
single `cabol` flake package (`nix build .#cabol`).

Highlights:

- **Round-4 remediation lanes A–D:** Lane A closes the SPADA
  `Erase_proven` hardening items (R1-A1..A8: interval-refinement bound
  swap, no erasure on vacuous/unreachable proofs, binder capture,
  field-path invalidation, opaque-decode field checks) with value-level
  differential cells and a fuzzer; Lane B fixes uplC v2 typed folding
  (R1-B1..B7) and lands the Quake III and Descent I game-engine
  milestones (GAP-07..09, D2 #16/#17/#18); Lane C reconciles Midnight
  v3 / ledger-v9 (R1-C1..C4: Noop total-size preflight, upstream
  IrType vocabulary incl. `Bool`/`Byte`/non-32 `Bytes<n>`, ruling-2A
  partial-write inventory, OCCURS arithmetic deferral) plus R2
  Midnight/CIP-57 and R3 dead-check/CIP-171 fixes; Lane D fixes
  Obj-uplC R1-D1..D6, the R2 LSP single document store / DAP /
  CardaLog / Karda / tooling items, and R3 hygiene.
- **New direct-to-UPLC `uplcxx` C++17 frontend:** compiles C++17 to
  `uplcrane-v2` UPLC directly (multi-TU class registry, qualified
  bases, templated code), with Red Alert `ra_gap_01..23` and OpenTTD
  conformance tiers bit-identical on uplcrane and a 41-test
  differential suite.
- **uplC v2 game-engine support:** PureDOOM continues natively, with
  the Quake III and Descent I milestones and the GAP-07..09 /
  D2-polish compiler passes above.
- **`ctf-05` Option A `OCCURS 2` safety proof:** the shared-sale
  fixture now allows `OCCURS 2 TIMES` so a real `[ada, NFT]` sale
  output is accepted (one token per policy still suffices). The
  safety invariant was genuinely re-run: fresh 24/24 falsification,
  standard axioms only, with `pluc` / `Eval_reference` replay of the
  `[ada, NFT]` acceptance pinned in `blaster_theorem_occurs`; fixed
  safety remains 7/7 and generator identity 24/24 (ctf-05 pin only).
  The universal-proof attempt for ctf-05 timed out at the 3600 s cap
  and its row remains honestly open: Blaster product closure stays
  **15/24** — no new product closure is claimed.
- **Tooling/packaging at `0.9.3`:** VS Code extension, Homebrew
  formula, release tarball (`cabol-0.9.3-<os>-<arch>.tar.gz`), nix
  `cabol`/`cabol-static`, and every CLI `--version` banner + LSP
  server version and the CIP-171 `default_compiler_version`
  (`cabol-0.9.3`) bumped to `0.9.3`. The browser WASM bundle was
  rebuilt for verification (`src/wasm/test_worker.mjs` PASS) and
  `verify_site.py` reports `122/122` PASS (exact count observed
  with the bundle built).
- **v0.9.3 fold-in fixes (R1-D2/R1-D3):** GNU/BSD `stat` detection in
  the crypto WASM build (no concatenated uid output on Linux);
  `frontend_cli` compile failures preserve the actual
  `Direct_lifecycle` error code/detail instead of a bare generic
  `ENVIRONMENT`, with collected diagnostics in JSON `warnings` on
  the error branch too; the SIGALRM frontend test now exercises a
  real `--timeout 1` deadline and the post-commit publication seam;
  the ctf-05 `pluc` parity check in `blaster_theorem_occurs` skips
  gracefully when `pluc` is absent (`Eval_reference` unconditional).

---

# Release notes — v0.9.2 (current)

> Status: **current release v0.9.2** (2026-12-26). The v0.1.0 notes
> below are kept as the historical locked-forward record; this
> section summarizes what shipped since.

v0.9.2 is the round-3 remediation release across the full
thirteen-language family (CABOL, PasCard, AdaBasic, CardaLog, Karda,
CardaQL, uplC, SPADA, Forthano, LamAda, LinAda, AdaTalk, Obj-uplC)
plus the Midnight target, still via the single `cabol` flake package
(`nix build .#cabol`) with `--profile release` purity (every
`CABOL_DEBUG_*` knob ignored in release builds).

Highlights:

- **EMapFold forward ledger-map order (owner ruling 1A):** `EMapFold`
  folds entries head-to-tail over the wire `MapData` pair list,
  unified with `EFold` over a `UserList` of a `TMap`; the Blaster
  bounded-scan predicates mirror the same order (predicate-vs-runtime
  differential pinned in `test/backend/test_r092_emapfold.ml`).
- **Midnight hardening:** OCCURS killed/unknown joins, `SEARCH`
  snapshot/merge, exact `ADD`/`SUBTRACT`/`PERFORM` folding, binding
  `blocked` refusal (owner ruling 2A) with 2B backlog.
- **LSP R2:** full UTF-16 positions, verbatim client document
  versions with stale-symbol clearing, string JSON-RPC ids.
- **SPADA `Erase_proven` state-machine redesign** (all seven prior
  accept-divergences eliminated) and the remaining R1–R3 remediation
  lanes across uplC, Obj-uplC, AdaBasic, CardaLog, PasCard, PIC, DAP,
  Karda, and browser WASM.
- **Tooling/packaging at `0.9.2`:** VS Code extension, Homebrew
  formula, release tarball (`cabol-0.9.2-<os>-<arch>.tar.gz`), nix
  `cabol`/`cabol-static`, browser WASM bundle
  (`_build/default/src/wasm/cabol_browser_worker.bc.js`, untracked
  build output), and every CLI `--version` banner + LSP server
  version bumped to `0.9.2`. Blaster generator identity `24/24`
  byte-for-byte; `verify_site.py` `122/122` PASS (verified with the
  bundle built; rebuild via `make verify-site`; correcting the
  stale `118/118` miscount).

---

# Release notes — v0.1.0 (historical)

> Status: **ready for v0.1.0** (landed on `integration/corpus-idiomatic-translation-20260917`
> at `4379fbaeb`; `REVIEW_OPTB.md` and `REVIEW_PHASE4.md` both `VERDICT: ACCEPT`).
> All five language lanes (Lanes 86, 88, 99, 90, 94), CABOL Corpus Ledger r8,
> Option B Midnight integration, and USER RULING D1/D2 dispositions are landed.
> This file carries only the locked forward surface.
>
> Release vehicle (Option B): one unified release — all five UPLC compilers
> (CABOL, PasCard, AdaBasic, Karda, CardaLog) plus the Midnight target —
> via the single `cabol` flake package (`nix build .#cabol`). Release
> compilers build with `--profile release`, under which every
> `CABOL_DEBUG_*` knob is ignored: a release compile is a pure function
> of its inputs (dev-tree builds honor the knobs).

Scope: all five languages — CABOL, PasCard, AdaBasic, Karda, CardaLog —
**locked forward surfaces only**. Retired routes (legacy line DSLs,
older typed/narrowing/canonical routes) are not release surface and
are documented in the per-language READMEs, not here. Plus the Midnight
target (`COMPILER-TARGET. MIDNIGHT-ZKIR-V1.`; see § Midnight below).
Cardano UPLC deployment and Midnight installed-CLI workflows live in
`docs/DEPLOYMENT.md` and `USAGE.md` (§ Midnight product commands).

## Global boundaries

- **The OCaml libraries are internal; use the CLI.** No library API is
  a release guarantee. Every build/run claim below names a CLI
  command; program against the CLI and the UPLC artifacts it writes.
- **formal proofs: none current.** Blaster product-closed count is 0/24
  at the verified base; prior receipts are stale historical evidence
  (see `lode/BLASTER_STATUS.json`, machine-derived via
  `make blaster-status`). Only a fresh stamped proof run can create a
  current receipt.
- Compiler defaults (all five languages): optimize at O3 unless
  `-O LEVEL` / `--no-optimize` is given; Plutus V3 at protocol
  version 11; every check class on by default (`--unchecked=` /
  `--checked=` opt out on the locked route only).
- Release profile: compilers shipped in the unified package build with
  `--profile release`, where every `CABOL_DEBUG_*` knob is ignored
  (byte-identical output with knobs set or unset). Dev-tree builds honor
  the knobs; they exist only for cross-version byte-identity
  comparisons, never for shipped builds.

## CABOL

Locked surface: the single lowering path source → parser/AST → CPS →
`compile_from_cps` → UPLC + `uplc.map` sourcemap. All six Plutus V3
script purposes are wired end-to-end (registers CBL-39 minting
boundary, CBL-40 remaining purposes; R4 census CBL-42–CBL-47).

```bash
cabol compile contract.cabol
cabol compile -o myvalidator.uplc contract.cabol
cabol compile --source-map contract.cabol
```

| Purpose | Evidence at verified base | Status |
|---------|---------------------------|--------|
| SPENDING | End-to-end wiring + FC00/FC01/FC02/FC03/FC05/FC06/FC07 `cabol/` ports under `examples/family/contracts/` | implemented |
| MINTING | CBL-39 boundary + FC04 `cabol/` port | implemented |
| CERTIFYING | CBL-40 (R3 sanctioned + implemented, all five languages) | implemented |
| REWARDING | CBL-40 (R3 sanctioned + implemented, all five languages) | implemented |
| VOTING | CBL-40 (R3 sanctioned + implemented, all five languages) | implemented |
| PROPOSING | CBL-40 (R3 sanctioned + implemented, all five languages) | implemented |

Corpus tally (measure: fidelity on source-shaped data):
`FAITHFUL 108 / PARTIAL 7 / RECORDED-GAP 57`
(172 units; Wave 3e CABOL lane, all 172 units re-executed at default and `-O1`;
55 bite tests OK (1 skipped), `CABOL corpus ledger gate: PASS`.)

## CABOL per-purpose evidence (ADDENDUM 12(4), lane 86 r31)

Scope: the CABOL slice of ADDENDUM 12(4) per-purpose evidence and the
r31 red-pin re-pins. This file records the CABOL rows; other
languages record their own.

## Per-purpose evidence (ADDENDUM 12(4))

Harness: `make test-cabol-purpose-evidence` (82 checks, 0 failures).
Release CLI (`dune build --profile release`, debug env ignored),
approved pluc, authentic Plutus V3 contexts built from the tracked
`scripts/cost/contexts.py` builders. Every row: accept with the right
condition (exact value pinned), reject with exit 6 on the wrong one,
at default and `-O1`; always-accept and always-reject mutants flip
the verdict on the opposite context (the harness fails otherwise).

| Purpose | Program (`examples/cabol-purpose-evidence/`) | Condition | Accept value | Reject |
|---|---|---|---|---|
| SPENDING | ev-spending-utxo.cabol | TxOutRef index = 3 | 3 | index 4 |
| MINTING | ev-minting-policy.cabol | exactly 1 asset of policy, qty 1 | 1 | qty 2 |
| REWARDING | ev-rewarding-cred.cabol | script credential r*28 | 1 | pubkey tag 0 |
| CERTIFYING | ev-certifying-reg.cabol | RegStaking (tag 0) at index 7 | 7 | tag 1 at index 7 |
| VOTING | ev-voting-committee.cabol | CommitteeVoter (tag 0) | 0 | DRep tag 1 |
| PROPOSING | ev-proposing-deposit.cabol | deposit (PP field 0) >= 1000000 | 2000000 | deposit 0 |
| R1 | ev-r1-always-accept.cabol | none; CBL-W87 warning pinned | unit | reject mutant |

Row notes: the proposing deposit is read from ProposalProcedure field
0, not ScriptInfo field 0 (accept ctx has index 5 / deposit 2000000).
Rewarding/certifying preambles accept both credential tags / any
well-formed TxCert by design; the programs pin the expected shapes.
R1 has no condition block, so the accept mutant is vacuous (skipped
with a note) and only the reject mutant is required.

## Governance field audit (lane 86 r31)

Every CABOL purpose/governance field read verified value-correct on
authentic encodings at default and `-O1` (preamble tables
`T/l86-sizeerr/r31/audit/`): ScriptInfo tags/arities for all six
purposes, TxOutRef (raw 32-byte TxId), credential tags, Maybe datum,
TxCert bound, Voter tags, ProposalProcedure fields, GovernanceAction
bound, CURRENT-CERT-INDEX / CURRENT-PROPOSAL-INDEX field-0 reads, and
the deposit-trap check. No wrong index found; no compiler fix needed.
Three ledger-impossible shapes accept by design (kind-only checks):
31-byte TxId, 27-byte currency symbol, short credential hashes —
see `lode/GAPS.md` 2026-11-26 (same disclosure class as ADDENDUM
13(7)).

## Red-pin re-pins (release gate)

CBL44 `n4_writefree` 4→44 and `exit_unthreadable_located`
refusal→42 (COBOL oracles from the r30 join repair; MAIN keeps the
pre-fix record); CBL38 r7 GIVING cells re-pinned to the decided
PARSE-001 diagnostic (r25 ROUNDED grammar); CBL38 r4/r5/homonyms/
write_precision (+r6) byte legs moved to the lane-60-r3 standard
switch set with an all-checks-on HEAD-rc guard (drill: decided
preamble/optimization changes post-date the lane-36 BASE).
`make test-cabol-38-44-pins`: 108/33/14/25/10/19/15 OK, no hand-set
env (bases via `test/ref_exe.ml` + `make reference-exes`).

## PasCard

Locked surface: the `ep_*` surface (`uses PlutusV3`, `plutus v3`,
`params ctx`, checked `as` casts); `pascard compile | check | parse`.
Canonical v2 older route is disarmed (twin-reference only); legacy
line DSL is retired (`PASC-CLI-LEGACY-RETIRED`). Register PAS-25
(R3 purposes); route-sweep baseline 775 HOLD at the verified base.

```bash
pascard compile FILE.pascard [-o OUT.uplc]
```

| Purpose | Evidence at verified base | Status |
|---------|---------------------------|--------|
| SPENDING | Locked `ep_*` ports (FC00/FC01/FC03/FC05-cancel/FC07) + shared examples under `examples/pascard/` | implemented |
| MINTING | PAS-25 (R3 sanctioned + implemented) + FC04 `pascard/` port | implemented |
| CERTIFYING | PAS-25 (R3 sanctioned + implemented) | implemented |
| REWARDING | PAS-25 (R3 sanctioned + implemented) | implemented |
| VOTING | PAS-25 (R3 sanctioned + implemented) | implemented |
| PROPOSING | PAS-25 (R3 sanctioned + implemented) | implemented |

Corpus tally (measure: fidelity on source-shaped data):
`FAITHFUL 143 / PARTIAL 1 / RECORDED-GAP 11` (155 units; Wave 4c integrated, open-world surface, `check_corpus_records.py` PASS).

## AdaBasic

Locked surface: canonical `CONTRACT … END CONTRACT` sources;
enrolled `adabasic contract compile --validator …` route for
parameterized validators. Older routes (narrowing, `WITH` record,
legs, bare `PROGRAM`) refuse with `ABAS-SURFACE-RETIRED`. Registers
ABA-34 (R3 purposes), ABA-35 parameters, ABA-37–ABA-39 (R4 census).

```bash
adabasic compile FILE.abas [-o OUT.uplc]
dune exec -- adabasic contract compile \
  examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas \
  --validator Claim -o /tmp/Claim.uplc
```

| Purpose | Evidence at verified base | Status |
|---------|---------------------------|--------|
| SPENDING | `CONTRACT` samples + `identity/` FC ports (`adabasic contract compile`) | implemented |
| MINTING | ABA-34 (R3 sanctioned + implemented) + FC04 `adabasic/` port | implemented |
| CERTIFYING | ABA-34 (R3 sanctioned + implemented) | implemented |
| REWARDING | ABA-34 (R3 sanctioned + implemented) | implemented |
| VOTING | ABA-34 (R3 sanctioned + implemented) | implemented |
| PROPOSING | ABA-34 (R3 sanctioned + implemented) | implemented |

Corpus tally (measure: fidelity on source-shaped data):
`FAITHFUL 25 / PARTIAL 36 / RECORDED-GAP 94` (155 units, 61 batteries; Wave 3c integrated, `--check --reverify` PASS).

## Karda

Locked surface: the FAM-1 locked module form (`imports:` header,
policy lambda, purpose combinator, `PlutusV3.exportValidator` entry).
Every other route is retired (`KARD-SURFACE-RETIRED`, no artifact).
Registers KRD-28 (R3 purposes), KRD-29 parameters, KRD-30–KRD-34
(R4 census). Purpose comes from the combinator
(`spendingValidator` / `mintingValidator` / `certifyingValidator` /
`rewardingValidator` / `votingValidator` / `proposingValidator`).

```bash
karda compile FILE.karda [-o OUT.uplc]
```

| Purpose | Evidence at verified base | Status |
|---------|---------------------------|--------|
| SPENDING | Locked ports (FC00/FC01/FC03/FC05/FC06/FC07 `karda/`), CU-129 accepts 39/40 (40th on-chain-unreachable) | implemented |
| MINTING | KRD-27/KRD-28 (R3) + FC04 `karda/` port | implemented |
| CERTIFYING | KRD-28 (R3 sanctioned + implemented) | implemented |
| REWARDING | KRD-28 (R3 sanctioned + implemented) | implemented |
| VOTING | KRD-28 (R3 sanctioned + implemented) | implemented |
| PROPOSING | KRD-28 (R3 sanctioned + implemented) | implemented |

Corpus tally (measure: fidelity on source-shaped data):
`FAITHFUL 11 / PARTIAL 31 / RECORDED-GAP 113`
(155 units, 42 batteries, 0 failures; Wave 3c integrated, `--check --reverify` PASS.)

## CardaLog

Locked surface: bounded typed policy Horn modules (`:- module`,
`:- use_module(cardano_plutus_v3)`, `:- plutus(v3)`,
`:- export_validator/1`, schema-scoped heads, `:- argument/4` modes,
`:- determinism/2`, `:- traversal_bound/2`, fail-closed rejection).
The locked route is `check`, `compile`, `cost`, `map` (`plan` refuses
with CLOG-LOCKED-ROUTE). Registers CLG-27 (R3 purposes), CLG-28
parameters, CLG-29–CLG-31 (R4 census); G4–G9b library primitives.

```bash
cardalog compile FILE.clog [-o OUT.uplc]
cardalog eval FILE.clog --tx-signer 'alice_______________________'
```

| Purpose | Evidence at verified base | Status |
|---------|---------------------------|--------|
| SPENDING | Locked modules (`line_always_accept`, `shared_signer`, `shared_valid_from` under `examples/cardalog/`; FC00–FC03/FC05–FC07 `cardalog/` ports) | implemented |
| MINTING | FC04 locked module: explicit `minting_script` purpose, `authority_spent/2` (G4) + `mints_exactly_one/2` (G8) legs | implemented |
| CERTIFYING | CLG-27 (R3 sanctioned + implemented) | implemented |
| REWARDING | CLG-27 (R3 sanctioned + implemented) | implemented |
| VOTING | CLG-27 (R3 sanctioned + implemented) | implemented |
| PROPOSING | CLG-27 (R3 sanctioned + implemented) | implemented |

Corpus tally (measure: fidelity on source-shaped data):
`FAITHFUL 27 / PARTIAL 12 / RECORDED-GAP 116`
(155 units, 614 rows; Wave 3c integrated, `--check --reverify` PASS at default and `-O1`.)

## Midnight (Option B: `midnight/rebased-uplc-20261110`)

Target: `COMPILER-TARGET. MIDNIGHT-ZKIR-V1.` on CABOL sources (direct-ZKIR
backend is the default). Release vehicle (Option B): one unified release —
all five UPLC compilers plus the Midnight wrapper ship in a single flake
package. Install with `nix build .#cabol` or `make build-midnight-product`
(`build/midnight-product-cabol/bin/cabol` on `PATH`). Command grammar,
board/scalar flows, and prerequisites (local proof server, indexer, synced
funded wallet with spendable DUST) are in `USAGE.md` (§ Midnight product
commands) and `docs/DEPLOYMENT.md`. Product qualification binds its recorded
source/package/tool/executable identities (see the Midnight product record in
`lode/STATE.md`); those receipts qualify that build only, not later
combined-source builds. No mainnet claim.

Supported Midnight entry points (at `bccf368fc`; per the flake audit):

- `nix build .#cabol` (default; all five frontends wrapped with the pinned
  Midnight runtime + tools closure),
- `nix build .#midnight-runtime`, `nix build .#midnight-tools`,
- `nix develop .#midnight-proof-adapter` (Rust 1.95.0 proof shell).

Removed split views: `.#pascard` / `.#karda` / `.#cardalog` / `.#adabasic` /
`.#compilers` and their `apps.*` entries no longer exist — callers use
`.#cabol/bin/<name>`. `aiken` is out of the default devShell (provision it
separately for `test/equivalence` cross-implementation checks).
`nix/cabol.nix` builds without `--profile release`, so installed compilers no
longer ignore `CABOL_DEBUG_*` by profile — re-verify artifact determinism
(`language_sample_parity.json`, pc03 digests) before re-pinning.

`#midnight-tools` contents (unchanged across `74d1afa3a..bccf368fc`):
`cabol-midnight-tools 2.1.0-compact-0.31.1` from upstream
`compactc_v0.31.1`; installs only `$out/bin/zkir` plus
`share/cabol/midnight/tools.json` and
`share/cabol/midnight/profiles/preprod.json`. Install check asserts
`zkir --version` = `midnight-zkir 2.1.0` and `test ! -e $out/bin/compactc`.
`compactc`/`compact` are absent by design — gates expecting them fail; use
`<tools-out>/bin/zkir --version`. `test-midnight-cli-tokens` consumes the
tools output via `CABOL_MIDNIGHT_DEFAULT_PROFILE` (preprod.json) and
`CABOL_MIDNIGHT_INSTALLED_TOOLS` (tools.json).

ZK / ledger v9 compatibility: `src/midnight/direct_toolchain.{ml,mli}`
reference the sibling version authority `Official_external_contract`
(ZKIR v3 / ledger-v9; `d46ac0ce1`, `70207b593`); exercised by
`test/test_midnight_zkir_v3_ledger_v9.exe`. Known pre-existing base breakage:
the standalone `test/midnight_product/toolchain` closure vendors only
`direct_toolchain.{ml,.mli}` and does not link the sibling, so
`dune runtest test/midnight_product` and `make test-midnight-product-ocaml`
fail on base `bccf368fc` with `Unbound module "Official_external_contract"`
(`direct_toolchain.mli:52`) — read any trial failure there against this base
breakage, not as a merge regression, until the vendoring fix lands.

Privacy map input: map-family cases
(`test/midnight_family/fixtures/map_family_cases_v1.json`,
`MIDNIGHT_MAP_FAMILY_CASES`) run through `test-midnight-map-transcripts`,
`test-midnight-map-family-native`, `test-midnight-family-native`,
`test-midnight-privacy-family-native`, `test-midnight-map-drivers`, plus the
`MIDNIGHT_PRODUCT_MAP_UNIT_TESTS` (`scripts/test/runtime/c*-map-*.test.mjs`)
appended to `test-midnight-product-node`. Ledger-loop base evidence includes
`7:straight-line disclosed map inserts keep distinct cells` (pass).

Base evidence on `bccf368fc` (clean tree before/after; `-verbose true`;
`DUNE_CACHE=disabled`, sequential runner):

- `test_midnight.exe`: 789 tried, 0 errors, 0 failures, 4 environment-gated
  skips (compact-runtime modules ×2, Lane E harness, built `cabol.exe`),
  ~2384.75 s wall. The OptB-trial `1 F` near start-offset 115 does not
  reproduce here.
- `test_midnight_ledger_loop.exe`: 17 tried, 0 errors, 0 failures, 0 skips,
  ~1581.96 s wall (long pole: `6:backend writes contract.midnight-exec.json`,
  ~1199 s).
- `dune runtest test/midnight_product` / `make test-midnight-product-ocaml`:
  FAIL on the pre-existing toolchain closure breakage above (many sibling
  suites pass; alias exits 1 / make Error 1).

Landed — final Option B Midnight unified-release gate closed on
`integration/corpus-idiomatic-translation-20260917` post-Option-B landing
(2026-12-02; 5-compiler + Midnight wrapper alignment; package/tool/executable
identities below filled from the landed integration head).

- Source head: `integration/corpus-idiomatic-translation-20260917`
  post-Option-B landing (Midnight base `bccf368fc`,
  `midnight/rebased-uplc-20261110`; Batch-2 stage `db04a15f6`, OptB `0247ded99`).
- Package identities: `integration/corpus-idiomatic-translation-20260917`
  post-Option-B landing (unified `.#cabol` release package: all five frontends
  wrapped with the pinned Midnight runtime + tools closure; `.#midnight-runtime`,
  `.#midnight-tools` (`cabol-midnight-tools 2.1.0-compact-0.31.1`,
  `zkir --version` = `midnight-zkir 2.1.0`); `.#midnight-proof-adapter`
  devShell Rust 1.95.0; `share/cabol/midnight/tools.json` +
  `profiles/preprod.json`).
- Executable identities: `integration/corpus-idiomatic-translation-20260917`
  post-Option-B landing (`cabol` unified CLI, `zkir --version` =
  `midnight-zkir 2.1.0`, native verifier, proof server; frozen `7ec44487` /
  `03567596` at sign-off).
- Full-suite gates recorded here once Lanes 86 (r38 + corpus r8 `c5b1e43ee`),
  88, 99, 90 (r44 `4d00b287e`), 94 (r35 `f001e4b8e`) land and the Option B
  unified-release integration head runs: `verify-midnight-product` serial
  (unit → install → sdk → compatibility → cli-tokens → unlowered-guard →
  property-midnight) plus `test-midnight-proof-adapter`,
  `test-midnight-map-transcripts`, `test-midnight-family-ocaml`,
  `test-midnight-map-drivers`, `test-midnight-product-installed-sources`,
  and the Phase 4 live/proof natives with per-suite fresh `*_PRIVATE_DIR`s
  outside Git and offline→replay→devnet→preprod evidence chaining.

Wave-85..88 close-out (preflight `phase4_docs_preflight.md`; fill at H, then B24):
- Option-B 4-fix stack (`955a4f503`) ported to H.
- CBL38 12 policy-(a) exact re-pins; CBL-88 4 `nft_minting` fixes + 58 re-pins.
- Parity 5 stderr re-pins, deterministic x2 proven.
- OX-D03 cmi-compat: retired by explicit D1 ruling (Option A, ADDENDUM 15; waiver recorded at B24 sign-off).
- r37 receipt + review-r6 closure banked at senior sign-off.

D2 corpus dispositions (authorized exemptions/fixes; exact txids, counts, and ruling authority/dates bound at H):
- CU-063 / CU-085 [CBL-82]: explicit uncompilable (sealed ledger already names CBL-82, `batteries: []`; no ledger change); authorized exemption for `compile-examples` (USER RULING D2, 2026-12-02; commit `955da2e4d`).
- CU-201-nft-mint [CBL-88]: fixture now carries a real 64-hex placeholder txid (`0000...0000#0` — 64-zero-hex placeholder outref at index 0, pinned 2026-12-02); CBL-88 gate unchanged and still refuses short txids (battery split at H: 862 rows; 55/55 BITE OK).
- CU-229-scalus-merkle-patricia-forestry: explicit uncompilable: BE-UPLC-DEPTH (measured depth 1330 > pinned evaluator limit 1024 at every -O level after O3 + rescue shaping; clean single compile 14m51s, inside the 1200 s budget, so wall time and depth are independent defects) + authorized exemption (USER RULING D2, 2026-12-02; commit `955da2e4d`).
- `examples/midnight/r7_ledger_loop.cabol` [MIDNIGHT-PRODUCT-INPUT]: exempt/excluded with recorded reason (Boolean scalar outside the promoted subset) (USER RULING D2, 2026-12-02; commit `955da2e4d`).
- Depth-relief optimizer work is deferred to the next release (see TODO.md).
- Corpus `55/55` + `compile-examples` tallies (measured at H on `integration/corpus-idiomatic-translation-20260917` post-Option-B landing, 2026-12-02): `scripts/test_check_cabol_corpus_records.py` prints `Ran 55 tests ... OK` (55/55 BITE); corpus ledger 172 rows (16 FAITHFUL / 36 PARTIAL / 120 RECORDED-GAP); `compile-examples`: 257 passed, 0 failed, 4 exempt (CU-063/CU-085 CBL-82, CU-229 BE-UPLC-DEPTH, `r7_ledger_loop` MIDNIGHT-PRODUCT-INPUT); root `TODO.md` created at landing with the CU-229 depth-relief (≤1024) and CBL-82 (CU-063/CU-085) follow-ups. Receipts: `.controller/muse/main-prep-bundle/phase4_landed_h_gates.md`.

## Integrated gate results

All five language lanes (Lanes 86 r38 + corpus r8 `c5b1e43ee`, 88 r36 `ec2b09561`,
99 r35 `62b9d43c6`, 90 r44 `4d00b287e`, 94 r35 `f001e4b8e`), Option B Midnight
integration (`bccf368fc`), and USER RULING D1/D2 (`955da2e4d`, `5b7de30f8`) are
landed on `integration/corpus-idiomatic-translation-20260917` (`4379fbaeb`).

- **Senior sign-offs:** `REVIEW_OPTB.md` = `VERDICT: ACCEPT`; `REVIEW_PHASE4.md`
  (`claude-fable-5-1`) = `VERDICT: ACCEPT` at landed `4379fbaeb`.
- **Post-land `4379fbaeb` gates (`.controller/muse/main-prep-bundle/phase4_landed_h_gates.md`):**
  - `make -j 1 compile-examples COMPILE_EXAMPLES_TIMEOUT_SECONDS=900`: 257 passed,
    0 failed, 0 timeouts, 4 exempt (`CU-063`, `CU-085`, `CU-229`,
    `examples/midnight/r7_ledger_loop.cabol`), `EXIT=0`.
  - `make -j 1 test-cabol-corpus-records` + reverify: 55/55 BITE OK, 172 rows,
    `CABOL corpus ledger gate: PASS`, `EXIT=0`.
  - `make -j 1 test-ox-d03`: 10/10 OK (`EXIT=0`, retired as manual-only per D1 Option A).
  - `make -j 1 test-locked-surface-write-acl`: 3/3 OK (81 disjoint paths).
  - `make -j 1 test-register-numbers`: 34/34 OK.
  - `make -j 1 test-blaster-status`: 12/12 OK (24 fixtures, 0/24 product-closed,
    zero drift, anti-fake-close + vacuity OK).
  - `make -j 1 test-property`: 5/5 OK + 60 generated-property-ok (`EXIT=0`).
- **Pre-landing integrated & per-language receipts (all ancestors of `4379fbaeb`):**
  - Unified `.#cabol` 5-compiler Midnight wrapper package (`a1e54fa17`) +
    `.#midnight-tools` + `.#midnight-proof-adapter` devShell.
  - R5 v1 reproducibility golden `548c1d56` (`086216a77`), CBL-88 txid-width UPLC
    repins (`743047c77`), 83/83 `test-example-sourcemaps`, `test-language-sample-parity-audit`,
    `test-golden-uplc`, `test-karda-corpus-records` (155 units, 21 batteries, 0 failures),
    `test-adabasic-registration-inventory`, `test-cardalog-corpus-ledger` (155 units),
    xlang `-O1` depth sweep (465/465: 373 OK, 92 named refusals, 0 flat FAIL).
  - 775-row boundary sweep HOLD; Blaster registry 0/24 product-closed
    (`formal proofs: none current`, `lode/BLASTER_STATUS.json`).

## AdaBasic corpus evidence (appendix)

Per-language corpus evidence for the initial release (ADDENDUM 12/13). Each language section is generated from its ledger by script; other languages' sections land with their lanes.

<!-- ADABASIC-CORPUS-BEGIN: generated by check_adabasic_corpus_records.py -->
## AdaBasic corpus (measure: fidelity on source-shaped data)

Tallies: 127 FAITHFUL / 3 PARTIAL / 25 RECORDED-GAP
(AdaBasic records, lane 99 r34.)

Original accepts = battery rows the original accepts; Artifact accepts = rows the artifact accepts; Agreed accepts = rows both accept (likewise rejects).

| Unit | Original | Class | Rows | Original accepts | Artifact accepts | Agreed accepts | Original rejects | Artifact rejects | Agreed rejects | Disclosed diffs | dflt/-O1 agree |
|------|----------|-------|------|------------------|------------------|----------------|------------------|------------------|----------------|---------------|-----------------|
| CU-001-cardano-foundation-template-anonymous-da | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 25 | 7 | 7 | 7/7 | 18 | 18 | 18/18 | 0 | True |
| CU-005-cardano-foundation-template-auction-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 79 | 15 | 15 | 15/15 | 64 | 64 | 64/64 | 0 | True |
| CU-006-cardano-foundation-template-auction-scal | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 99 | 20 | 20 | 20/20 | 79 | 79 | 79/79 | 0 | True |
| CU-007-cardano-foundation-template-bet-aiken | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 62 | 12 | 12 | 12/12 | 50 | 50 | 50/50 | 0 | True |
| CU-008-cardano-foundation-template-bet-scalus | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 84 | 20 | 20 | 20/20 | 64 | 64 | 64/64 | 0 | True |
| CU-010-cardano-foundation-template-constant-pro | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 30 | 9 | 9 | 9/9 | 21 | 21 | 21/21 | 0 | True |
| CU-011-cardano-foundation-template-crowdfund-ai | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 54 | 17 | 17 | 17/17 | 37 | 37 | 37/37 | 0 | True |
| CU-012-cardano-foundation-template-crowdfund-sc | cardano-foundation/cardano-templates@cbc86fc5d5a2 | PARTIAL | 88 | 21 | 17 | 17/17 | 67 | 71 | 67/67 | 4 | True |
| CU-013-cardano-foundation-template-decentralize | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 31 | 6 | 6 | 6/6 | 25 | 25 | 25/25 | 0 | True |
| CU-014-cardano-foundation-template-decentralize | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 83 | 17 | 17 | 17/17 | 66 | 66 | 66/66 | 0 | True |
| CU-016-cardano-foundation-template-editable-nft | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 33 | 12 | 12 | 12/12 | 21 | 21 | 21/21 | 0 | True |
| CU-017-cardano-foundation-template-escrow-aiken | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 55 | 15 | 15 | 15/15 | 40 | 40 | 40/40 | 0 | True |
| CU-018-cardano-foundation-template-escrow-scalu | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 44 | 10 | 10 | 10/10 | 34 | 34 | 34/34 | 0 | True |
| CU-019-cardano-foundation-template-factory-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 38 | 9 | 9 | 9/9 | 29 | 29 | 29/29 | 0 | True |
| CU-020-cardano-foundation-template-factory-scal | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 29 | 10 | 10 | 10/10 | 19 | 19 | 19/19 | 0 | True |
| CU-021-cardano-foundation-template-htlc-aiken | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 27 | 13 | 13 | 13/13 | 14 | 14 | 14/14 | 0 | True |
| CU-022-cardano-foundation-template-htlc-scalus | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 48 | 19 | 19 | 19/19 | 29 | 29 | 29/29 | 0 | True |
| CU-023-cardano-foundation-template-lottery-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 69 | 15 | 15 | 15/15 | 54 | 54 | 54/54 | 0 | True |
| CU-024-cardano-foundation-template-lottery-scal | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 76 | 20 | 20 | 20/20 | 56 | 56 | 56/56 | 0 | True |
| CU-025-cardano-foundation-template-payment-spli | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 32 | 14 | 14 | 14/14 | 18 | 18 | 18/18 | 0 | True |
| CU-026-cardano-foundation-template-payment-spli | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 33 | 12 | 12 | 12/12 | 21 | 21 | 21/21 | 0 | True |
| CU-027-cardano-foundation-template-price-bet-ai | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 70 | 16 | 16 | 16/16 | 54 | 54 | 54/54 | 0 | True |
| CU-028-cardano-foundation-template-price-bet-sc | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 59 | 14 | 14 | 14/14 | 45 | 45 | 45/45 | 0 | True |
| CU-029-cardano-foundation-template-simple-trans | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 18 | 9 | 9 | 9/9 | 9 | 9 | 9/9 | 0 | True |
| CU-030-cardano-foundation-template-simple-trans | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 51 | 13 | 13 | 13/13 | 38 | 38 | 38/38 | 0 | True |
| CU-031-cardano-foundation-template-simple-walle | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 41 | 15 | 15 | 15/15 | 26 | 26 | 26/26 | 0 | True |
| CU-032-cardano-foundation-template-simple-walle | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 15 | 8 | 8 | 8/8 | 7 | 7 | 7/7 | 0 | True |
| CU-033-cardano-foundation-template-storage-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 11 | 0 | 0 | 0/0 | 11 | 11 | 11/11 | 0 | True |
| CU-035-cardano-foundation-template-token-transf | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 22 | 12 | 12 | 12/12 | 10 | 10 | 10/10 | 0 | True |
| CU-037-cardano-foundation-template-upgradable-p | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 54 | 12 | 12 | 12/12 | 42 | 42 | 42/42 | 0 | True |
| CU-038-cardano-foundation-template-upgradable-p | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 32 | 6 | 6 | 6/6 | 26 | 26 | 26/26 | 0 | True |
| CU-039-cardano-foundation-template-vault-aiken | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 59 | 24 | 24 | 24/24 | 35 | 35 | 35/35 | 0 | True |
| CU-040-cardano-foundation-template-vault-scalus | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 37 | 8 | 8 | 8/8 | 29 | 29 | 29/29 | 0 | True |
| CU-041-cardano-foundation-template-vesting-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 45 | 19 | 19 | 19/19 | 26 | 26 | 26/26 | 0 | True |
| CU-042-cardano-foundation-template-vesting-scal | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 33 | 10 | 10 | 10/10 | 23 | 23 | 23/23 | 0 | True |
| CU-043-sundaeswap-v3-contracts | SundaeSwap-finance/sundae-contracts@be33466b7dbe | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-044-minswap-dex-v2 | minswap/minswap-dex-v2@c3293ad43579 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-045-minswap-stableswap | minswap/minswap-stableswap@0f093d57f158 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-046-sundaeswap-yield-farming-v2-freezer | SundaeSwap-finance/sundae-yield-v2@2c17e3005eab | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-047-jpg-store-contracts-v3 | jpg-store/contracts-v3@de7365cb3f06 | FAITHFUL | 48 | 16 | 16 | 16/16 | 32 | 32 | 32/32 | 0 | True |
| CU-048-nebula | spacebudz/nebula@4226eae252f3 | FAITHFUL | 34 | 11 | 11 | 11/11 | 23 | 23 | 23/23 | 0 | True |
| CU-050-projected-nft-whirlpool | PaimaStudios/projected-nft-whirlpool@53f8840c2535 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-051-encoins-core-aiken | encryptedcoins/encoins-core-aiken@76f05275cf4b | FAITHFUL | 68 | 24 | 24 | 24/24 | 44 | 44 | 44/44 | 0 | True |
| CU-052-cip-113-programmable-tokens-core | cardano-foundation/cip113-programmable-tokens@9db7e0629a15 | FAITHFUL | 100 | 24 | 24 | 24/24 | 76 | 76 | 76/76 | 0 | True |
| CU-053-cip-113-programmable-tokens-platform | cardano-foundation/cip113-programmable-tokens-platform@e63fa0af433e | FAITHFUL | 45 | 9 | 9 | 9/9 | 36 | 36 | 36/36 | 0 | True |
| CU-055-cardano-options | fallen-icarus/cardano-options@b69127fd6db0 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-056-cardano-swaps | fallen-icarus/cardano-swaps@5657d09c2f85 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-057-fluidswaps | FluidTokens/ft-cardano-fluidswaps-sc@cf50edf86ffc | FAITHFUL | 29 | 12 | 12 | 12/12 | 17 | 17 | 17/17 | 0 | True |
| CU-058-adasouls-cardano-evm-bridge | AdaSouls/cardano-evm-bridge@ade81ee7a921 | FAITHFUL | 17 | 5 | 5 | 5/5 | 12 | 12 | 12/12 | 0 | True |
| CU-059-charli3-pull-oracle-contracts | Charli3-Official/charli3-pull-oracle-contracts@b5e1ecdefc6e | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-060-pyth-crosschain-cardano-components | pyth-network/pyth-crosschain@465e8dcb5592 | FAITHFUL | 73 | 22 | 22 | 22/22 | 51 | 51 | 51/51 | 0 | True |
| CU-061-aiken-upgradable-multisig | Anastasia-Labs/aiken-upgradable-multisig@7cfc472dd011 | FAITHFUL | 95 | 24 | 24 | 24/24 | 71 | 71 | 71/71 | 0 | True |
| CU-062-payment-subscription | Anastasia-Labs/payment-subscription@b3bbba982d20 | FAITHFUL | 259 | 47 | 47 | 47/47 | 212 | 212 | 212/212 | 0 | True |
| CU-063-zklogin-aiken | eryxcoop/zklogin-aiken@315893c64eb7 | FAITHFUL | 25 | 5 | 5 | 5/5 | 20 | 20 | 20/20 | 0 | True |
| CU-064-cardano-ambassador-tool-validators | cardano-foundation/cardano-ambassador-tool@77297436704b | FAITHFUL | 32 | 8 | 8 | 8/8 | 24 | 24 | 24/24 | 0 | True |
| CU-081-cardano-ctf-aiken-challenges | Invariant-0/cardano-ctf@43de1e418667 | FAITHFUL | 74 | 23 | 23 | 23/23 | 51 | 51 | 51/51 | 0 | True |
| CU-082-wingriders-parsing-comparison | WingRiders/parsing-education@017b4c25a9dd | FAITHFUL | 74 | 19 | 19 | 19/19 | 55 | 55 | 55/55 | 0 | True |
| CU-083-withdraw-zero-stake-validator | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-084-transaction-level-minting | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-085-merkleized-validator | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-086-parameter-validation | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-087-utxo-indexer | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-088-linked-list | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-089-validity-range-handling | Anastasia-Labs/aiken-design-patterns@dab059406035 | FAITHFUL | 33 | 23 | 23 | 23/23 | 10 | 10 | 10/10 | 0 | True |
| CU-092-mesh-gift-card | MeshJS/mesh@bb18f6138413 | FAITHFUL | 17 | 5 | 5 | 5/5 | 12 | 12 | 12/12 | 0 | True |
| CU-094-mesh-marketplace | MeshJS/mesh@bb18f6138413 | FAITHFUL | 31 | 12 | 12 | 12/12 | 19 | 19 | 19/19 | 0 | True |
| CU-095-mesh-nft-minting-machine | MeshJS/mesh@bb18f6138413 | FAITHFUL | 29 | 12 | 12 | 12/12 | 17 | 17 | 17/17 | 0 | True |
| CU-097-mesh-swap | MeshJS/mesh@bb18f6138413 | FAITHFUL | 30 | 11 | 11 | 11/11 | 19 | 19 | 19/19 | 0 | True |
| CU-103-opshin-example-liquidity-pool | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-104-opshin-example-lp-minting-policy | OpShin/opshin@870817746fec | FAITHFUL | 16 | 7 | 7 | 7/7 | 9 | 9 | 9/9 | 0 | True |
| CU-105-opshin-example-marketplace | OpShin/opshin@870817746fec | FAITHFUL | 21 | 3 | 3 | 3/3 | 18 | 18 | 18/18 | 0 | True |
| CU-106-opshin-example-micropayments | OpShin/opshin@870817746fec | FAITHFUL | 37 | 16 | 16 | 16/16 | 21 | 21 | 21/21 | 0 | True |
| CU-107-opshin-example-nft-marketplace-validator | OpShin/opshin@870817746fec | FAITHFUL | 40 | 14 | 14 | 14/14 | 26 | 26 | 26/26 | 0 | True |
| CU-108-opshin-example-nft-minting-policy | OpShin/opshin@870817746fec | FAITHFUL | 12 | 2 | 2 | 2/2 | 10 | 10 | 10/10 | 0 | True |
| CU-110-opshin-example-pool-validator | OpShin/opshin@870817746fec | FAITHFUL | 55 | 16 | 16 | 16/16 | 39 | 39 | 39/39 | 0 | True |
| CU-111-opshin-example-simple-script | OpShin/opshin@870817746fec | PARTIAL | 59 | 36 | 31 | 30/30 | 23 | 28 | 22/22 | 7 | True |
| CU-112-opshin-example-vesting | OpShin/opshin@870817746fec | FAITHFUL | 37 | 17 | 17 | 17/17 | 20 | 20 | 20/20 | 0 | True |
| CU-113-opshin-example-wrapped-token | OpShin/opshin@870817746fec | FAITHFUL | 43 | 16 | 16 | 16/16 | 27 | 27 | 27/27 | 0 | True |
| CU-114-steak-protocol | STEAKProtocol/STEAKProtocol@aee5976e2fd2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-115-teddyswap-uada | teddy-swap/uada-contracts@b961f5e9b251 | FAITHFUL | 86 | 30 | 30 | 30/30 | 56 | 56 | 56/56 | 0 | True |
| CU-116-muesliswap-on-chain-token-verification | MuesliSwapTeam/onchain-token-verification@2714c9955eff | FAITHFUL | 39 | 16 | 16 | 16/16 | 23 | 23 | 23/23 | 0 | True |
| CU-117-vesting-permissioned-oracle | cardano-apexpool/opshin-smart-contract-examples@686fa1a8fa2b | FAITHFUL | 44 | 20 | 20 | 20/20 | 24 | 24 | 24/24 | 0 | True |
| CU-118-smart-contracts-for-ai-inference-payments | unboundedmarket/Smart-Contracts-for-AI@85fd9d2bf263 | FAITHFUL | 95 | 36 | 36 | 36/36 | 59 | 59 | 59/59 | 0 | True |
| CU-123-plinth-template-auction | IntersectMBO/plinth-template@af68a89b968f | FAITHFUL | 52 | 17 | 17 | 17/17 | 35 | 35 | 35/35 | 0 | True |
| CU-124-plinth-faucet-validator | lley154/cardano-plinth-examples@3ee4607dc51b | FAITHFUL | 36 | 10 | 10 | 10/10 | 26 | 26 | 26/26 | 0 | True |
| CU-125-hydra-on-chain-scripts | cardano-scaling/hydra@59737ae56946 | FAITHFUL | 53 | 19 | 19 | 19/19 | 34 | 34 | 34/34 | 0 | True |
| CU-127-muesliswap-order-book-contracts | MuesliSwapTeam/muesliswap-cardano-contracts@bdd5b2f34469 | FAITHFUL | 68 | 24 | 24 | 24/24 | 44 | 44 | 44/44 | 0 | True |
| CU-128-muesliswap-pool-contracts | MuesliSwapTeam/muesliswap-cardano-pool-contracts@19f5418d385f | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-129-muesliswap-myield-contracts | MuesliSwapTeam/muesliswap-myield-contracts@ece98ab609a9 | FAITHFUL | 16 | 5 | 5 | 5/5 | 11 | 11 | 11/11 | 0 | True |
| CU-130-spectrum-finance-cardano-dex | spectrum-finance/cardano-dex-contracts@c25c8ab7daf5 | FAITHFUL | 87 | 35 | 35 | 35/35 | 52 | 52 | 52/52 | 0 | True |
| CU-131-littercoin | lley154/littercoin@1e5a9a71d27d | FAITHFUL | 65 | 15 | 15 | 15/15 | 50 | 50 | 50/50 | 0 | True |
| CU-132-cardano-options-catalyst-milestone | geniusyield/cardano-options-catalyst-m2@5becc49909e3 | FAITHFUL | 46 | 12 | 12 | 12/12 | 34 | 34 | 34/34 | 0 | True |
| CU-133-plutus-cardano-samples | ernius/plutus-cardano-samples@3b5476e45725 | FAITHFUL | 10 | 4 | 4 | 4/4 | 6 | 6 | 6/6 | 0 | True |
| CU-134-plutus-scaffold | mlabs-haskell/the-plutus-scaffold@26ff37dca7a5 | FAITHFUL | 10 | 2 | 2 | 2/2 | 8 | 8 | 8/8 | 0 | True |
| CU-135-plutus-apps-use-case-auction | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 30 | 8 | 8 | 8/8 | 22 | 22 | 22/22 | 0 | True |
| CU-136-plutus-apps-use-case-crowdfunding | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 40 | 15 | 15 | 15/15 | 25 | 25 | 25/25 | 0 | True |
| CU-137-plutus-apps-use-case-currency | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 17 | 5 | 5 | 5/5 | 12 | 12 | 12/12 | 0 | True |
| CU-138-plutus-apps-use-case-escrow | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 44 | 16 | 16 | 16/16 | 28 | 28 | 28/28 | 0 | True |
| CU-139-plutus-apps-use-case-simple-escrow | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 42 | 15 | 15 | 15/15 | 27 | 27 | 27/27 | 0 | True |
| CU-141-plutus-apps-use-case-game | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 15 | 3 | 3 | 3/3 | 12 | 12 | 12/12 | 0 | True |
| CU-142-plutus-apps-use-case-game-state-machine | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 67 | 26 | 26 | 26/26 | 41 | 41 | 41/41 | 0 | True |
| CU-143-plutus-apps-use-case-governance | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 69 | 22 | 22 | 22/22 | 47 | 47 | 47/47 | 0 | True |
| CU-144-plutus-apps-use-case-multisig | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 23 | 7 | 7 | 7/7 | 16 | 16 | 16/16 | 0 | True |
| CU-145-plutus-apps-use-case-multisig-state-mach | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 46 | 12 | 12 | 12/12 | 34 | 34 | 34/34 | 0 | True |
| CU-146-plutus-apps-use-case-ping-pong | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 39 | 18 | 18 | 18/18 | 21 | 21 | 21/21 | 0 | True |
| CU-147-plutus-apps-use-case-prism | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 33 | 7 | 7 | 7/7 | 26 | 26 | 26/26 | 0 | True |
| CU-148-plutus-apps-use-case-pubkey | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 16 | 4 | 4 | 4/4 | 12 | 12 | 12/12 | 0 | True |
| CU-149-plutus-apps-use-case-sealed-bid-auction | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 48 | 14 | 14 | 14/14 | 34 | 34 | 34/34 | 0 | True |
| CU-150-plutus-apps-use-case-stablecoin | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 20 | 7 | 7 | 7/7 | 13 | 13 | 13/13 | 0 | True |
| CU-152-plutus-apps-use-case-token-account | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 18 | 6 | 6 | 6/6 | 12 | 12 | 12/12 | 0 | True |
| CU-153-plutus-apps-use-case-uniswap | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-154-plutus-apps-use-case-vesting | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 37 | 15 | 15 | 15/15 | 22 | 22 | 22/22 | 0 | True |
| CU-157-anastasia-yield-farming | Anastasia-Labs/yieldfarming@ec10ce6bbf1c | FAITHFUL | 59 | 17 | 17 | 17/17 | 42 | 42 | 42/42 | 0 | True |
| CU-159-cardano-open-oracle-protocol | mlabs-haskell/cardano-open-oracle-protocol@5f8f97e1b8ba | FAITHFUL | 24 | 6 | 6 | 6/6 | 18 | 18 | 18/18 | 0 | True |
| CU-160-wsc-programmable-token-proof-of-concept | input-output-hk/wsc-poc@2e815a1c034b | FAITHFUL | 13 | 3 | 3 | 3/3 | 10 | 10 | 10/10 | 0 | True |
| CU-161-plinth-plutarch-comparison-smart-tokens- | seungheonoh/plinth-plutarch-comparison@e21532661107 | FAITHFUL | 9 | 2 | 2 | 2/2 | 7 | 7 | 7/7 | 0 | True |
| CU-162-plinth-plutarch-comparison-guardrail-pro | seungheonoh/plinth-plutarch-comparison@e21532661107 | FAITHFUL | 70 | 27 | 27 | 27/27 | 43 | 43 | 43/43 | 0 | True |
| CU-163-plinth-plutarch-comparison-crowdfund-spe | seungheonoh/plinth-plutarch-comparison@e21532661107 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-164-plinth-plutarch-comparison-vesting-spend | seungheonoh/plinth-plutarch-comparison@e21532661107 | FAITHFUL | 39 | 13 | 13 | 13/13 | 26 | 26 | 26/26 | 0 | True |
| CU-165-plinth-plutarch-comparison-sundaeswap-nf | seungheonoh/plinth-plutarch-comparison@e21532661107 | FAITHFUL | 13 | 2 | 2 | 2/2 | 11 | 11 | 11/11 | 0 | True |
| CU-166-plinth-plutarch-comparison-certifying-vo | seungheonoh/plinth-plutarch-comparison@e21532661107 | FAITHFUL | 56 | 21 | 21 | 21/21 | 35 | 35 | 35/35 | 0 | True |
| CU-167-plinth-plutarch-comparison-voting-hot-co | seungheonoh/plinth-plutarch-comparison@e21532661107 | PARTIAL | 22 | 8 | 7 | 7/7 | 14 | 15 | 14/14 | 1 | True |
| CU-169-marlowe-example-zero-coupon-bond | marlowe-lang/marlowe-cardano@99f432d8ef9d | FAITHFUL | 22 | 7 | 7 | 7/7 | 15 | 15 | 15/15 | 0 | True |
| CU-170-marlowe-example-escrow | marlowe-lang/marlowe-cardano@99f432d8ef9d | FAITHFUL | 27 | 11 | 11 | 11/11 | 16 | 16 | 16/16 | 0 | True |
| CU-171-marlowe-example-contract-for-difference | marlowe-lang/marlowe-cardano@99f432d8ef9d | FAITHFUL | 23 | 8 | 8 | 8/8 | 15 | 15 | 15/15 | 0 | True |
| CU-172-marlowe-example-atomic-swap | marlowe-lang/marlowe-cardano@99f432d8ef9d | FAITHFUL | 19 | 6 | 6 | 6/6 | 13 | 13 | 13/13 | 0 | True |
| CU-174-marlowe-example-escrow-with-collateral | marlowe-lang/marlowe-cardano@99f432d8ef9d | FAITHFUL | 27 | 12 | 12 | 12/12 | 15 | 15 | 15/15 | 0 | True |
| CU-175-marlowe-example-guaranteed-coupon-bond | marlowe-lang/marlowe-cardano@99f432d8ef9d | FAITHFUL | 22 | 10 | 10 | 10/10 | 12 | 12 | 12/12 | 0 | True |
| CU-176-marlowe-example-cfd-with-oracle | marlowe-lang/marlowe-cardano@99f432d8ef9d | FAITHFUL | 22 | 8 | 8 | 8/8 | 14 | 14 | 14/14 | 0 | True |
| CU-181-marlowe-example | marlowe-lang/marlowe-cardano@99f432d8ef9d | FAITHFUL | 24 | 8 | 8 | 8/8 | 16 | 16 | 16/16 | 0 | True |
| CU-182-marlowe-example-financial-swap | marlowe-lang/marlowe-cardano@99f432d8ef9d | FAITHFUL | 19 | 6 | 6 | 6/6 | 13 | 13 | 13/13 | 0 | True |
| CU-183-marlowe-example-zero-coupon-bond-variant | marlowe-lang/marlowe-cardano@99f432d8ef9d | FAITHFUL | 17 | 4 | 4 | 4/4 | 13 | 13 | 13/13 | 0 | True |
| CU-201-nft-mint | lley154/helios-examples@186166e1a8df | FAITHFUL | 26 | 6 | 6 | 6/6 | 20 | 20 | 20/20 | 0 | True |
| CU-203-nft-multisig | lley154/helios-examples@186166e1a8df | FAITHFUL | 13 | 2 | 2 | 2/2 | 11 | 11 | 11/11 | 0 | True |
| CU-204-vesting | lley154/helios-examples@186166e1a8df | FAITHFUL | 19 | 5 | 5 | 5/5 | 14 | 14 | 14/14 | 0 | True |
| CU-205-donation | lley154/helios-examples@186166e1a8df | FAITHFUL | 54 | 20 | 20 | 20/20 | 34 | 34 | 34/34 | 0 | True |
| CU-207-gimbalabs-helios-faucet | gimbalabs/ppbl-2024-helios-examples@59037411336a | FAITHFUL | 47 | 14 | 14 | 14/14 | 33 | 33 | 33/33 | 0 | True |
| CU-208-helios-time-lock | wowica/helios-time-lock@877a24b54b6d | FAITHFUL | 20 | 9 | 9 | 9/9 | 11 | 11 | 11/11 | 0 | True |
| CU-210-helios-escrow | PiotrNap/escrow-smart-contract@e037ac7ea854 | FAITHFUL | 76 | 33 | 33 | 33/33 | 43 | 43 | 43/43 | 0 | True |
| CU-211-pebble-linear-vesting | HarmonicLabs/pebble@9f1ee2edb7d8 | FAITHFUL | 50 | 15 | 15 | 15/15 | 35 | 35 | 35/35 | 0 | True |
| CU-212-pebble-two-party-escrow | HarmonicLabs/pebble@9f1ee2edb7d8 | FAITHFUL | 58 | 21 | 21 | 21/21 | 37 | 37 | 37/37 | 0 | True |
| CU-213-cardano-masterpiece | HarmonicLabs/the-cardano-masterpiece@9b10fa17dd0f | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-214-reward-governance-votes | HarmonicLabs/reward-gov-votes@84b7c677d4c7 | FAITHFUL | 41 | 17 | 17 | 17/17 | 24 | 24 | 24/24 | 0 | True |
| CU-225-hydrozoa | cardano-hydrozoa/hydrozoa@c75b9d7c0627 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-226-bifrost-bridge | FluidTokens/ft-bifrost-bridge@3a6f29eb7c34 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-227-scalus-starter-hello-cardano | scalus3/scalus-starter@8b2a87ea971a | FAITHFUL | 26 | 11 | 11 | 11/11 | 15 | 15 | 15/15 | 0 | True |
| CU-228-scalus-merkle-tree | scalus3/scalus@ea3f939bdc3b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-229-scalus-merkle-patricia-forestry | scalus3/scalus@ea3f939bdc3b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-230-scalus-bilinear-accumulators | scalus3/scalus@ea3f939bdc3b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-231-pluto-assembler-examples | Plutonomicon/pluto@e0b326370232 | FAITHFUL | 15 | 5 | 5 | 5/5 | 10 | 10 | 10/10 | 0 | True |
| CU-232-purus-example-contracts | mlabs-haskell/purus@f4d50126eccc | FAITHFUL | 25 | 10 | 10 | 10/10 | 15 | 15 | 15/15 | 0 | True |
| CU-233-julc-java-examples | bloxbean/julc@4401b1a81e67 | FAITHFUL | 23 | 11 | 11 | 11/11 | 12 | 12 | 12/12 | 0 | True |
| CU-234-hebi-example-contracts | OpShin/hebi@c598196f2d20 | FAITHFUL | 26 | 8 | 8 | 8/8 | 18 | 18 | 18/18 | 0 | True |
| CU-235-imperator-proof-of-concept-contracts | OpShin/imperator@d9e7464b39f5 | FAITHFUL | 13 | 6 | 6 | 6/6 | 7 | 7 | 7/7 | 0 | True |
| CU-236-pyscc-prototype-example | OpShin/pyscc@252a1e091b03 | FAITHFUL | 16 | 8 | 8 | 8/8 | 8 | 8 | 8/8 | 0 | True |
<!-- ADABASIC-CORPUS-END -->









## Karda corpus evidence (appendix)

Per-language corpus evidence for the initial release (ADDENDUM 12/13). Karda section generated by `check_karda_corpus_records.py`; tally convention 4 FAITHFUL / 17 PARTIAL / 134 RECORDED-GAP (SOURCE.md-pinned Karda records, lane 90 r44); other languages' sections land with their lanes.

<!-- KARDA-CORPUS-BEGIN: generated by check_karda_corpus_records.py -->
## Karda corpus (measure: fidelity on source-shaped data)

Tallies: 131 FAITHFUL / 16 PARTIAL / 8 RECORDED-GAP
(SOURCE.md-pinned Karda records, lane 90 r44).

| Unit | Original | Class | Rows | Accepts | Rejects | dflt/-O1 agree |
|------|----------|-------|------|---------|---------|-----------------|
| CU-001-cardano-foundation-template-anonymous-da | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 33 | 11 | 22 | yes |
| CU-005-cardano-foundation-template-auction-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 61 | 15 | 46 | yes |
| CU-006-cardano-foundation-template-auction-scal | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 100 | 21 | 79 | yes |
| CU-007-cardano-foundation-template-bet-aiken | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 57 | 11 | 46 | yes |
| CU-008-cardano-foundation-template-bet-scalus | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 90 | 27 | 63 | yes |
| CU-010-cardano-foundation-template-constant-pro | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 31 | 12 | 19 | yes |
| CU-011-cardano-foundation-template-crowdfund-ai | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 48 | 18 | 30 | yes |
| CU-012-cardano-foundation-template-crowdfund-sc | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 44 | 12 | 32 | yes |
| CU-013-cardano-foundation-template-decentralize | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 29 | 8 | 21 | yes |
| CU-014-cardano-foundation-template-decentralize | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 67 | 20 | 47 | yes |
| CU-016-cardano-foundation-template-editable-nft | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 24 | 8 | 16 | yes |
| CU-017-cardano-foundation-template-escrow-aiken | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 131 | 41 | 90 | yes |
| CU-018-cardano-foundation-template-escrow-scalu | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 43 | 11 | 32 | yes |
| CU-019-cardano-foundation-template-factory-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 38 | 9 | 29 | yes |
| CU-020-cardano-foundation-template-factory-scal | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 35 | 8 | 27 | yes |
| CU-021-cardano-foundation-template-htlc-aiken | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 26 | 12 | 14 | yes |
| CU-022-cardano-foundation-template-htlc-scalus | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 34 | 14 | 20 | yes |
| CU-023-cardano-foundation-template-lottery-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 56 | 12 | 44 | yes |
| CU-024-cardano-foundation-template-lottery-scal | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 60 | 11 | 49 | yes |
| CU-025-cardano-foundation-template-payment-spli | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 22 | 11 | 11 | yes |
| CU-026-cardano-foundation-template-payment-spli | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 30 | 14 | 16 | yes |
| CU-027-cardano-foundation-template-price-bet-ai | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 62 | 19 | 43 | yes |
| CU-028-cardano-foundation-template-price-bet-sc | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 64 | 18 | 46 | yes |
| CU-029-cardano-foundation-template-simple-trans | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 19 | 12 | 7 | yes |
| CU-030-cardano-foundation-template-simple-trans | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 51 | 13 | 38 | yes |
| CU-031-cardano-foundation-template-simple-walle | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 10 | 5 | 5 | yes |
| CU-032-cardano-foundation-template-simple-walle | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 10 | 5 | 5 | yes |
| CU-033-cardano-foundation-template-storage-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 8 | 0 | 8 | yes |
| CU-035-cardano-foundation-template-token-transf | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 18 | 6 | 12 | yes |
| CU-037-cardano-foundation-template-upgradable-p | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 102 | 33 | 69 | yes |
| CU-038-cardano-foundation-template-upgradable-p | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 44 | 14 | 30 | yes |
| CU-039-cardano-foundation-template-vault-aiken | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 46 | 18 | 28 | yes |
| CU-040-cardano-foundation-template-vault-scalus | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 74 | 23 | 51 | yes |
| CU-041-cardano-foundation-template-vesting-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 19 | 11 | 8 | yes |
| CU-042-cardano-foundation-template-vesting-scal | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 51 | 16 | 35 | yes |
| CU-043-sundaeswap-v3-contracts | SundaeSwap-finance/sundae-contracts@be33466b7dbe | PARTIAL | 49 | 9 | 40 | yes |
| CU-044-minswap-dex-v2 | minswap/minswap-dex-v2@c3293ad43579 | FAITHFUL | 54 | 11 | 43 | yes |
| CU-045-minswap-stableswap | minswap/minswap-stableswap@0f093d57f158 | PARTIAL | 39 | 6 | 33 | yes |
| CU-046-sundaeswap-yield-farming-v2-freezer | SundaeSwap-finance/sundae-yield-v2@2c17e3005eab | PARTIAL | 45 | 21 | 24 | yes |
| CU-047-jpg-store-contracts-v3 | jpg-store/contracts-v3@de7365cb3f06 | FAITHFUL | 75 | 22 | 53 | yes |
| CU-048-nebula | spacebudz/nebula@4226eae252f3 | FAITHFUL | 46 | 18 | 28 | yes |
| CU-050-projected-nft-whirlpool | PaimaStudios/projected-nft-whirlpool@53f8840c2535 | FAITHFUL | 84 | 26 | 58 | yes |
| CU-051-encoins-core-aiken | encryptedcoins/encoins-core-aiken@76f05275cf4b | FAITHFUL | 69 | 24 | 45 | yes |
| CU-052-cip-113-programmable-tokens-core | cardano-foundation/cip113-programmable-tokens@9db7e0629a15 | FAITHFUL | 100 | 24 | 76 | yes |
| CU-053-cip-113-programmable-tokens-platform | cardano-foundation/cip113-programmable-tokens-platform@e63fa0af433e | FAITHFUL | 72 | 16 | 56 | yes |
| CU-055-cardano-options | fallen-icarus/cardano-options@b69127fd6db0 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-056-cardano-swaps | fallen-icarus/cardano-swaps@5657d09c2f85 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-057-fluidswaps | FluidTokens/ft-cardano-fluidswaps-sc@cf50edf86ffc | FAITHFUL | 18 | 4 | 14 | yes |
| CU-058-adasouls-cardano-evm-bridge | AdaSouls/cardano-evm-bridge@ade81ee7a921 | FAITHFUL | 12 | 2 | 10 | yes |
| CU-059-charli3-pull-oracle-contracts | Charli3-Official/charli3-pull-oracle-contracts@b5e1ecdefc6e | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-060-pyth-crosschain-cardano-components | pyth-network/pyth-crosschain@465e8dcb5592 | FAITHFUL | 73 | 22 | 51 | yes |
| CU-061-aiken-upgradable-multisig | Anastasia-Labs/aiken-upgradable-multisig@7cfc472dd011 | FAITHFUL | 100 | 26 | 74 | yes |
| CU-062-payment-subscription | Anastasia-Labs/payment-subscription@b3bbba982d20 | FAITHFUL | 271 | 55 | 216 | yes |
| CU-063-zklogin-aiken | eryxcoop/zklogin-aiken@315893c64eb7 | FAITHFUL | 19 | 4 | 15 | yes |
| CU-064-cardano-ambassador-tool-validators | cardano-foundation/cardano-ambassador-tool@77297436704b | FAITHFUL | 35 | 11 | 24 | yes |
| CU-081-cardano-ctf-aiken-challenges | Invariant-0/cardano-ctf@43de1e418667 | FAITHFUL | 60 | 14 | 46 | yes |
| CU-082-wingriders-parsing-comparison | WingRiders/parsing-education@017b4c25a9dd | FAITHFUL | 79 | 20 | 59 | yes |
| CU-083-withdraw-zero-stake-validator | Anastasia-Labs/aiken-design-patterns@dab059406035 | PARTIAL | 12 | 4 | 8 | yes |
| CU-084-transaction-level-minting | Anastasia-Labs/aiken-design-patterns@dab059406035 | PARTIAL | 37 | 8 | 29 | yes |
| CU-085-merkleized-validator | Anastasia-Labs/aiken-design-patterns@dab059406035 | PARTIAL | 14 | 4 | 10 | yes |
| CU-086-parameter-validation | Anastasia-Labs/aiken-design-patterns@dab059406035 | FAITHFUL | 16 | 4 | 12 | yes |
| CU-087-utxo-indexer | Anastasia-Labs/aiken-design-patterns@dab059406035 | PARTIAL | 26 | 8 | 18 | yes |
| CU-088-linked-list | Anastasia-Labs/aiken-design-patterns@dab059406035 | FAITHFUL | 62 | 13 | 49 | yes |
| CU-089-validity-range-handling | Anastasia-Labs/aiken-design-patterns@dab059406035 | FAITHFUL | 40 | 21 | 19 | yes |
| CU-092-mesh-gift-card | MeshJS/mesh@bb18f6138413 | FAITHFUL | 29 | 10 | 19 | yes |
| CU-094-mesh-marketplace | MeshJS/mesh@bb18f6138413 | FAITHFUL | 35 | 13 | 22 | yes |
| CU-095-mesh-nft-minting-machine | MeshJS/mesh@bb18f6138413 | FAITHFUL | 22 | 9 | 13 | yes |
| CU-097-mesh-swap | MeshJS/mesh@bb18f6138413 | FAITHFUL | 46 | 14 | 32 | yes |
| CU-103-opshin-example-liquidity-pool | OpShin/opshin@870817746fec | FAITHFUL | 106 | 20 | 86 | yes |
| CU-104-opshin-example-lp-minting-policy | OpShin/opshin@870817746fec | FAITHFUL | 29 | 16 | 13 | yes |
| CU-105-opshin-example-marketplace | OpShin/opshin@870817746fec | FAITHFUL | 29 | 13 | 16 | yes |
| CU-106-opshin-example-micropayments | OpShin/opshin@870817746fec | FAITHFUL | 59 | 25 | 34 | yes |
| CU-107-opshin-example-nft-marketplace-validator | OpShin/opshin@870817746fec | FAITHFUL | 39 | 14 | 25 | yes |
| CU-108-opshin-example-nft-minting-policy | OpShin/opshin@870817746fec | FAITHFUL | 11 | 2 | 9 | yes |
| CU-110-opshin-example-pool-validator | OpShin/opshin@870817746fec | FAITHFUL | 50 | 15 | 35 | yes |
| CU-111-opshin-example-simple-script | OpShin/opshin@870817746fec | PARTIAL | 21 | 14 | 7 | yes |
| CU-112-opshin-example-vesting | OpShin/opshin@870817746fec | FAITHFUL | 50 | 29 | 21 | yes |
| CU-113-opshin-example-wrapped-token | OpShin/opshin@870817746fec | FAITHFUL | 43 | 16 | 27 | yes |
| CU-114-steak-protocol | STEAKProtocol/STEAKProtocol@aee5976e2fd2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-115-teddyswap-uada | teddy-swap/uada-contracts@b961f5e9b251 | FAITHFUL | 77 | 26 | 51 | yes |
| CU-116-muesliswap-on-chain-token-verification | MuesliSwapTeam/onchain-token-verification@2714c9955eff | FAITHFUL | 39 | 16 | 23 | yes |
| CU-117-vesting-permissioned-oracle | cardano-apexpool/opshin-smart-contract-examples@686fa1a8fa2b | FAITHFUL | 44 | 19 | 25 | yes |
| CU-118-smart-contracts-for-ai-inference-payments | unboundedmarket/Smart-Contracts-for-AI@85fd9d2bf263 | FAITHFUL | 90 | 32 | 58 | yes |
| CU-123-plinth-template-auction | IntersectMBO/plinth-template@af68a89b968f | FAITHFUL | 53 | 15 | 38 | yes |
| CU-124-plinth-faucet-validator | lley154/cardano-plinth-examples@3ee4607dc51b | FAITHFUL | 37 | 12 | 25 | yes |
| CU-125-hydra-on-chain-scripts | cardano-scaling/hydra@59737ae56946 | FAITHFUL | 53 | 19 | 34 | yes |
| CU-127-muesliswap-order-book-contracts | MuesliSwapTeam/muesliswap-cardano-contracts@bdd5b2f34469 | FAITHFUL | 77 | 28 | 49 | yes |
| CU-128-muesliswap-pool-contracts | MuesliSwapTeam/muesliswap-cardano-pool-contracts@19f5418d385f | FAITHFUL | 55 | 19 | 36 | yes |
| CU-129-muesliswap-myield-contracts | MuesliSwapTeam/muesliswap-myield-contracts@ece98ab609a9 | FAITHFUL | 21 | 10 | 11 | yes |
| CU-130-spectrum-finance-cardano-dex | spectrum-finance/cardano-dex-contracts@c25c8ab7daf5 | FAITHFUL | 87 | 35 | 52 | yes |
| CU-131-littercoin | lley154/littercoin@1e5a9a71d27d | FAITHFUL | 67 | 17 | 50 | yes |
| CU-132-cardano-options-catalyst-milestone | geniusyield/cardano-options-catalyst-m2@5becc49909e3 | FAITHFUL | 67 | 21 | 46 | yes |
| CU-133-plutus-cardano-samples | ernius/plutus-cardano-samples@3b5476e45725 | FAITHFUL | 10 | 4 | 6 | yes |
| CU-134-plutus-scaffold | mlabs-haskell/the-plutus-scaffold@26ff37dca7a5 | FAITHFUL | 10 | 2 | 8 | yes |
| CU-135-plutus-apps-use-case-auction | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 30 | 8 | 22 | yes |
| CU-136-plutus-apps-use-case-crowdfunding | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 38 | 14 | 24 | yes |
| CU-137-plutus-apps-use-case-currency | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 14 | 3 | 11 | yes |
| CU-138-plutus-apps-use-case-escrow | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 53 | 20 | 33 | yes |
| CU-139-plutus-apps-use-case-simple-escrow | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 34 | 16 | 18 | yes |
| CU-141-plutus-apps-use-case-game | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 14 | 4 | 10 | yes |
| CU-142-plutus-apps-use-case-game-state-machine | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 69 | 27 | 42 | yes |
| CU-143-plutus-apps-use-case-governance | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 108 | 36 | 72 | yes |
| CU-144-plutus-apps-use-case-multisig | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 15 | 6 | 9 | yes |
| CU-145-plutus-apps-use-case-multisig-state-mach | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 78 | 24 | 54 | yes |
| CU-146-plutus-apps-use-case-ping-pong | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 11 | 6 | 5 | yes |
| CU-147-plutus-apps-use-case-prism | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 32 | 9 | 23 | yes |
| CU-148-plutus-apps-use-case-pubkey | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 20 | 8 | 12 | yes |
| CU-149-plutus-apps-use-case-sealed-bid-auction | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 125 | 43 | 82 | yes |
| CU-150-plutus-apps-use-case-stablecoin | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 55 | 16 | 39 | yes |
| CU-152-plutus-apps-use-case-token-account | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 15 | 5 | 10 | yes |
| CU-153-plutus-apps-use-case-uniswap | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-154-plutus-apps-use-case-vesting | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 42 | 18 | 24 | yes |
| CU-157-anastasia-yield-farming | Anastasia-Labs/yieldfarming@ec10ce6bbf1c | FAITHFUL | 39 | 10 | 29 | yes |
| CU-159-cardano-open-oracle-protocol | mlabs-haskell/cardano-open-oracle-protocol@5f8f97e1b8ba | FAITHFUL | 25 | 12 | 13 | yes |
| CU-160-wsc-programmable-token-proof-of-concept | input-output-hk/wsc-poc@2e815a1c034b | FAITHFUL | 21 | 8 | 13 | yes |
| CU-161-plinth-plutarch-comparison-smart-tokens- | seungheonoh/plinth-plutarch-comparison@e21532661107 | PARTIAL | 22 | 13 | 9 | yes |
| CU-162-plinth-plutarch-comparison-guardrail-pro | seungheonoh/plinth-plutarch-comparison@e21532661107 | FAITHFUL | 77 | 32 | 45 | yes |
| CU-163-plinth-plutarch-comparison-crowdfund-spe | seungheonoh/plinth-plutarch-comparison@e21532661107 | FAITHFUL | 108 | 37 | 71 | yes |
| CU-164-plinth-plutarch-comparison-vesting-spend | seungheonoh/plinth-plutarch-comparison@e21532661107 | FAITHFUL | 30 | 11 | 19 | yes |
| CU-165-plinth-plutarch-comparison-sundaeswap-nf | seungheonoh/plinth-plutarch-comparison@e21532661107 | PARTIAL | 79 | 25 | 54 | yes |
| CU-166-plinth-plutarch-comparison-certifying-vo | seungheonoh/plinth-plutarch-comparison@e21532661107 | FAITHFUL | 39 | 17 | 22 | yes |
| CU-167-plinth-plutarch-comparison-voting-hot-co | seungheonoh/plinth-plutarch-comparison@e21532661107 | PARTIAL | 18 | 7 | 11 | yes |
| CU-169-marlowe-example-zero-coupon-bond | marlowe-lang/marlowe-cardano@99f432d8ef9d | FAITHFUL | 35 | 7 | 28 | yes |
| CU-170-marlowe-example-escrow | marlowe-lang/marlowe-cardano@99f432d8ef9d | FAITHFUL | 50 | 14 | 36 | yes |
| CU-171-marlowe-example-contract-for-difference | marlowe-lang/marlowe-cardano@99f432d8ef9d | FAITHFUL | 56 | 16 | 40 | yes |
| CU-172-marlowe-example-atomic-swap | marlowe-lang/marlowe-cardano@99f432d8ef9d | PARTIAL | 31 | 6 | 25 | yes |
| CU-174-marlowe-example-escrow-with-collateral | marlowe-lang/marlowe-cardano@99f432d8ef9d | PARTIAL | 35 | 8 | 27 | yes |
| CU-175-marlowe-example-guaranteed-coupon-bond | marlowe-lang/marlowe-cardano@99f432d8ef9d | PARTIAL | 31 | 7 | 24 | yes |
| CU-176-marlowe-example-cfd-with-oracle | marlowe-lang/marlowe-cardano@99f432d8ef9d | FAITHFUL | 61 | 19 | 42 | yes |
| CU-181-marlowe-example | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-182-marlowe-example-financial-swap | marlowe-lang/marlowe-cardano@99f432d8ef9d | FAITHFUL | 38 | 8 | 30 | yes |
| CU-183-marlowe-example-zero-coupon-bond-variant | marlowe-lang/marlowe-cardano@99f432d8ef9d | FAITHFUL | 36 | 8 | 28 | yes |
| CU-201-nft-mint | lley154/helios-examples@186166e1a8df | FAITHFUL | 10 | 3 | 7 | yes |
| CU-203-nft-multisig | lley154/helios-examples@186166e1a8df | FAITHFUL | 9 | 1 | 8 | yes |
| CU-204-vesting | lley154/helios-examples@186166e1a8df | FAITHFUL | 19 | 5 | 14 | yes |
| CU-205-donation | lley154/helios-examples@186166e1a8df | FAITHFUL | 48 | 19 | 29 | yes |
| CU-207-gimbalabs-helios-faucet | gimbalabs/ppbl-2024-helios-examples@59037411336a | FAITHFUL | 48 | 15 | 33 | yes |
| CU-208-helios-time-lock | wowica/helios-time-lock@877a24b54b6d | FAITHFUL | 16 | 6 | 10 | yes |
| CU-210-helios-escrow | PiotrNap/escrow-smart-contract@e037ac7ea854 | FAITHFUL | 73 | 33 | 40 | yes |
| CU-211-pebble-linear-vesting | HarmonicLabs/pebble@9f1ee2edb7d8 | FAITHFUL | 47 | 15 | 32 | yes |
| CU-212-pebble-two-party-escrow | HarmonicLabs/pebble@9f1ee2edb7d8 | FAITHFUL | 51 | 24 | 27 | yes |
| CU-213-cardano-masterpiece | HarmonicLabs/the-cardano-masterpiece@9b10fa17dd0f | PARTIAL | 40 | 3 | 37 | yes |
| CU-214-reward-governance-votes | HarmonicLabs/reward-gov-votes@84b7c677d4c7 | FAITHFUL | 39 | 18 | 21 | yes |
| CU-225-hydrozoa | cardano-hydrozoa/hydrozoa@c75b9d7c0627 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-226-bifrost-bridge | FluidTokens/ft-bifrost-bridge@3a6f29eb7c34 | PARTIAL | 16 | 8 | 8 | yes |
| CU-227-scalus-starter-hello-cardano | scalus3/scalus-starter@8b2a87ea971a | FAITHFUL | 17 | 8 | 9 | yes |
| CU-228-scalus-merkle-tree | scalus3/scalus@ea3f939bdc3b | FAITHFUL | 28 | 10 | 18 | yes |
| CU-229-scalus-merkle-patricia-forestry | scalus3/scalus@ea3f939bdc3b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-230-scalus-bilinear-accumulators | scalus3/scalus@ea3f939bdc3b | FAITHFUL | 35 | 12 | 23 | yes |
| CU-231-pluto-assembler-examples | Plutonomicon/pluto@e0b326370232 | FAITHFUL | 7 | 2 | 5 | yes |
| CU-232-purus-example-contracts | mlabs-haskell/purus@f4d50126eccc | FAITHFUL | 12 | 3 | 9 | yes |
| CU-233-julc-java-examples | bloxbean/julc@4401b1a81e67 | FAITHFUL | 12 | 5 | 7 | yes |
| CU-234-hebi-example-contracts | OpShin/hebi@c598196f2d20 | FAITHFUL | 20 | 7 | 13 | yes |
| CU-235-imperator-proof-of-concept-contracts | OpShin/imperator@d9e7464b39f5 | FAITHFUL | 7 | 2 | 5 | yes |
| CU-236-pyscc-prototype-example | OpShin/pyscc@252a1e091b03 | FAITHFUL | 6 | 2 | 4 | yes |
<!-- KARDA-CORPUS-END -->




