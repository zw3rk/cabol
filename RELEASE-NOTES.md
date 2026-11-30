# Release notes — v0.1.0 (draft)

> Status: **draft for v0.1.0**. Verified base: `53da77f9c` (lane 94 r17
> merge HEAD). Final 3-class corpus tallies and final integrated gate
> results land with Lanes 86, 88, 99, 90, 94 and are marked
> `[PENDING PHASE 3/3.5 LANDING]` below. Per-language generated corpus tables
> land with their lanes; this file carries only the locked forward
> surface, never interim lane numbers.
>
> Release vehicle (Option B): one unified release — all five UPLC compilers
> (CABOL, PasCard, AdaBasic, Karda, CardaLog) plus the Midnight target —
> via the single `cabol` flake package (`nix build .#cabol`). Release
> compilers build with `--profile release`, under which every
> `CABOL_DEBUG_*` knob is ignored: a release compile is a pure function
> of its inputs (dev-tree builds honor the knobs). Final
> release-packaging evidence lands with the integration head and is marked
> `[PENDING PHASE 3/3.5 LANDING]` where it is not yet landed.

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
`FAITHFUL — / PARTIAL — / RECORDED-GAP — [PENDING PHASE 3/3.5 LANDING]`
(CABOL per-purpose battery + red-pins land with Lane 86; interim
`main-red` sweep verified 253/253 `cabol compile -O 1` on its lane branch —
`[PENDING PHASE 3/3.5 LANDING]`.)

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
`FAITHFUL — / PARTIAL — / RECORDED-GAP — [PENDING PHASE 3/3.5 LANDING]`
(final bite/cite pass + r36 senior ACCEPT land with Lane 88.)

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
`FAITHFUL — / PARTIAL — / RECORDED-GAP — [PENDING PHASE 3/3.5 LANDING]`
(PARTIAL rewrites + r35 senior ACCEPT and release gate land with Lane 99.)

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
`FAITHFUL — / PARTIAL — / RECORDED-GAP — [PENDING PHASE 3/3.5 LANDING]`
(battery fixes land with Lane 90 r39–r40.)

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
`FAITHFUL — / PARTIAL — / RECORDED-GAP — [PENDING PHASE 3/3.5 LANDING]`
(older-route retirement + locked rewrites land with Lane 94 r25.)

## Midnight

Target: `COMPILER-TARGET. MIDNIGHT-ZKIR-V1.` on CABOL sources (direct-ZKIR
backend is the default). Shipped in the same unified `cabol` flake
package: install with `nix build .#cabol` or `make build-midnight-product`
(`build/midnight-product-cabol/bin/cabol` on `PATH`). Command grammar,
board/scalar flows, and prerequisites (local proof server, indexer,
synced funded wallet with spendable DUST) are in `USAGE.md`
(§ Midnight product commands) and `docs/DEPLOYMENT.md`. Product
qualification binds its recorded source/package/tool/executable
identities (see the Midnight product record in `lode/STATE.md`); those
receipts qualify that build only, not later combined-source builds.
No mainnet claim. Option B flake-release staging (R2 audit 2026-11-29,
fix staged at `a1e54fa17`): the 5-compiler release build verifies (all
five binaries run); `a1e54fa17` restores the `wrapProgram` loop so the
Midnight wrapper env ships on all five frontends (`cabol adabasic
pascard karda cardalog`, `--profile release` retained, symlink views
inherit it), corrects the stale "cabol-only" `flake.nix` comment, and
restores the `rust-overlay` input + `midnight-proof-adapter` devShell
(`flake.lock` pinned; `nix flake check --no-build` passes including
that devShell). Staged but unlanded — final unified-release gate:
`[PENDING PHASE 3/3.5 LANDING]`.

## Integrated gate results

`[PENDING PHASE 3/3.5 LANDING]` — final full-suite gates are recorded here
once Lanes 86, 88, 99, 90, 94 land and the integration head runs.
Verified on lane branches, awaiting landing (interim reference only):
`main-red` 253/253 `cabol compile -O 1` (251 direct + 2 slow-file
recompiles, `pluc --parse-only` clean); xlang `-O1` depth sweep 465/465
unit×lang (155 corpus units × pascard/abas/karda: 373 OK, 92 named
refusals, 0 flat FAIL, 0 timeouts); PasCard lane 88 r36 senior ACCEPT
(both r35 blockers closed); AdaBasic lane 99 r35 senior ACCEPT
(release gate exit 0, `PASS: 155 units, 15 batteries`); Option B
5-compiler Midnight wrapper alignment staged at `a1e54fa17` (wrap loop
over all five frontends + `midnight-proof-adapter` devShell restored)
`[PENDING PHASE 3/3.5 LANDING]`; family repins staged: R5 v1
reproducibility golden `548c1d56` (`086216a77`, two sequential
`test_receipt_r5.exe` runs agree; portfolio/d123 context per
`b1ef78660`) and CBL-88 txid-width UPLC repins (`743047c77`:
adabasic-human-source 11125/70529 B; 4/4 audits)
`[PENDING PHASE 3/3.5 LANDING]`.
Other interim reference: 775-row boundary sweep HOLD at the verified
base (Lane 88 r19); Blaster registry 0/24 product-closed
(`formal proofs: none current`, `lode/BLASTER_STATUS.json` generated
2026-09-30); gate timing characterized controller-internally at MAIN
(controller-internal timing, not a tracked repo path: whole-tree wall 9208 s under
load, 10.2x the 900 s gate; standalone bottleneck reruns killed by
timeout bounds under load; no idle-machine baseline). Doc/register audits:
`make test-register-numbers` green at the verified base;
`make test-language-sample-parity-audit` re-run at landing.
