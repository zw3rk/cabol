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
`FAITHFUL 6 / PARTIAL 23 / RECORDED-GAP 126` (155 units, Lane 88 r36 `ec2b09561`; bite 37/37 PASS).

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
`FAITHFUL 2 / PARTIAL 13 / RECORDED-GAP 140` (155 units, 15 batteries, Lane 99 r35 `62b9d43c6`).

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

## AdaBasic corpus evidence (appendix)

Per-language corpus evidence for the initial release (ADDENDUM 12/13). Each language section is generated from its ledger by script; other languages' sections land with their lanes.

<!-- ADABASIC-CORPUS-BEGIN: generated by check_adabasic_corpus_records.py -->
## AdaBasic corpus (measure: fidelity on source-shaped data)

Tallies: 2 FAITHFUL / 13 PARTIAL / 140 RECORDED-GAP
(AdaBasic records, lane 99 r34.)

Original accepts = battery rows the original accepts; Artifact accepts = rows the artifact accepts; Agreed accepts = rows both accept (likewise rejects).

| Unit | Original | Class | Rows | Original accepts | Artifact accepts | Agreed accepts | Original rejects | Artifact rejects | Agreed rejects | Disclosed diffs | dflt/-O1 agree |
|------|----------|-------|------|------------------|------------------|----------------|------------------|------------------|----------------|---------------|-----------------|
| CU-001-cardano-foundation-template-anonymous-da | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-005-cardano-foundation-template-auction-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-006-cardano-foundation-template-auction-scal | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-007-cardano-foundation-template-bet-aiken | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-008-cardano-foundation-template-bet-scalus | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-010-cardano-foundation-template-constant-pro | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-011-cardano-foundation-template-crowdfund-ai | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-012-cardano-foundation-template-crowdfund-sc | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-013-cardano-foundation-template-decentralize | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-014-cardano-foundation-template-decentralize | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-016-cardano-foundation-template-editable-nft | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-017-cardano-foundation-template-escrow-aiken | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-018-cardano-foundation-template-escrow-scalu | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-019-cardano-foundation-template-factory-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-020-cardano-foundation-template-factory-scal | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-021-cardano-foundation-template-htlc-aiken | cardano-foundation/cardano-templates@cbc86fc5d5a2 | PARTIAL | 26 | 13 | 6 | 6/6 | 13 | 20 | 13/13 | 7 | True |
| CU-022-cardano-foundation-template-htlc-scalus | cardano-foundation/cardano-templates@cbc86fc5d5a2 | PARTIAL | 33 | 12 | 8 | 7/7 | 21 | 25 | 20/20 | 6 | True |
| CU-023-cardano-foundation-template-lottery-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-024-cardano-foundation-template-lottery-scal | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-025-cardano-foundation-template-payment-spli | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-026-cardano-foundation-template-payment-spli | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-027-cardano-foundation-template-price-bet-ai | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-028-cardano-foundation-template-price-bet-sc | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-029-cardano-foundation-template-simple-trans | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 18 | 9 | 9 | 9/9 | 9 | 9 | 9/9 | 0 | True |
| CU-030-cardano-foundation-template-simple-trans | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-031-cardano-foundation-template-simple-walle | cardano-foundation/cardano-templates@cbc86fc5d5a2 | PARTIAL | 17 | 6 | 6 | 5/5 | 11 | 11 | 10/10 | 2 | True |
| CU-032-cardano-foundation-template-simple-walle | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-033-cardano-foundation-template-storage-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | PARTIAL | 11 | 0 | 0 | 0/0 | 11 | 11 | 11/11 | 0 | True |
| CU-035-cardano-foundation-template-token-transf | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-037-cardano-foundation-template-upgradable-p | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-038-cardano-foundation-template-upgradable-p | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-039-cardano-foundation-template-vault-aiken | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-040-cardano-foundation-template-vault-scalus | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-041-cardano-foundation-template-vesting-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | FAITHFUL | 44 | 18 | 18 | 18/18 | 26 | 26 | 26/26 | 0 | True |
| CU-042-cardano-foundation-template-vesting-scal | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-043-sundaeswap-v3-contracts | SundaeSwap-finance/sundae-contracts@be33466b7dbe | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-044-minswap-dex-v2 | minswap/minswap-dex-v2@c3293ad43579 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-045-minswap-stableswap | minswap/minswap-stableswap@0f093d57f158 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-046-sundaeswap-yield-farming-v2-freezer | SundaeSwap-finance/sundae-yield-v2@2c17e3005eab | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-047-jpg-store-contracts-v3 | jpg-store/contracts-v3@de7365cb3f06 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-048-nebula | spacebudz/nebula@4226eae252f3 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-050-projected-nft-whirlpool | PaimaStudios/projected-nft-whirlpool@53f8840c2535 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-051-encoins-core-aiken | encryptedcoins/encoins-core-aiken@76f05275cf4b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-052-cip-113-programmable-tokens-core | cardano-foundation/cip113-programmable-tokens@9db7e0629a15 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-053-cip-113-programmable-tokens-platform | cardano-foundation/cip113-programmable-tokens-platform@e63fa0af433e | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-055-cardano-options | fallen-icarus/cardano-options@b69127fd6db0 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-056-cardano-swaps | fallen-icarus/cardano-swaps@5657d09c2f85 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-057-fluidswaps | FluidTokens/ft-cardano-fluidswaps-sc@cf50edf86ffc | PARTIAL | 23 | 9 | 5 | 4/4 | 14 | 18 | 13/13 | 6 | True |
| CU-058-adasouls-cardano-evm-bridge | AdaSouls/cardano-evm-bridge@ade81ee7a921 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-059-charli3-pull-oracle-contracts | Charli3-Official/charli3-pull-oracle-contracts@b5e1ecdefc6e | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-060-pyth-crosschain-cardano-components | pyth-network/pyth-crosschain@465e8dcb5592 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-061-aiken-upgradable-multisig | Anastasia-Labs/aiken-upgradable-multisig@7cfc472dd011 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-062-payment-subscription | Anastasia-Labs/payment-subscription@b3bbba982d20 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-063-zklogin-aiken | eryxcoop/zklogin-aiken@315893c64eb7 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-064-cardano-ambassador-tool-validators | cardano-foundation/cardano-ambassador-tool@77297436704b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-081-cardano-ctf-aiken-challenges | Invariant-0/cardano-ctf@43de1e418667 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-082-wingriders-parsing-comparison | WingRiders/parsing-education@017b4c25a9dd | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-083-withdraw-zero-stake-validator | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-084-transaction-level-minting | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-085-merkleized-validator | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-086-parameter-validation | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-087-utxo-indexer | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-088-linked-list | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-089-validity-range-handling | Anastasia-Labs/aiken-design-patterns@dab059406035 | PARTIAL | 30 | 22 | 13 | 12/12 | 8 | 17 | 7/7 | 11 | True |
| CU-092-mesh-gift-card | MeshJS/mesh@bb18f6138413 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-094-mesh-marketplace | MeshJS/mesh@bb18f6138413 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-095-mesh-nft-minting-machine | MeshJS/mesh@bb18f6138413 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-097-mesh-swap | MeshJS/mesh@bb18f6138413 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-103-opshin-example-liquidity-pool | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-104-opshin-example-lp-minting-policy | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-105-opshin-example-marketplace | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-106-opshin-example-micropayments | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-107-opshin-example-nft-marketplace-validator | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-108-opshin-example-nft-minting-policy | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-110-opshin-example-pool-validator | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-111-opshin-example-simple-script | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-112-opshin-example-vesting | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-113-opshin-example-wrapped-token | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-114-steak-protocol | STEAKProtocol/STEAKProtocol@aee5976e2fd2 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-115-teddyswap-uada | teddy-swap/uada-contracts@b961f5e9b251 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-116-muesliswap-on-chain-token-verification | MuesliSwapTeam/onchain-token-verification@2714c9955eff | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-117-vesting-permissioned-oracle | cardano-apexpool/opshin-smart-contract-examples@686fa1a8fa2b | PARTIAL | 33 | 14 | 6 | 6/6 | 19 | 27 | 19/19 | 8 | True |
| CU-118-smart-contracts-for-ai-inference-payments | unboundedmarket/Smart-Contracts-for-AI@85fd9d2bf263 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-123-plinth-template-auction | IntersectMBO/plinth-template@af68a89b968f | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-124-plinth-faucet-validator | lley154/cardano-plinth-examples@3ee4607dc51b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-125-hydra-on-chain-scripts | cardano-scaling/hydra@59737ae56946 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-127-muesliswap-order-book-contracts | MuesliSwapTeam/muesliswap-cardano-contracts@bdd5b2f34469 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-128-muesliswap-pool-contracts | MuesliSwapTeam/muesliswap-cardano-pool-contracts@19f5418d385f | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-129-muesliswap-myield-contracts | MuesliSwapTeam/muesliswap-myield-contracts@ece98ab609a9 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-130-spectrum-finance-cardano-dex | spectrum-finance/cardano-dex-contracts@c25c8ab7daf5 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-131-littercoin | lley154/littercoin@1e5a9a71d27d | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-132-cardano-options-catalyst-milestone | geniusyield/cardano-options-catalyst-m2@5becc49909e3 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-133-plutus-cardano-samples | ernius/plutus-cardano-samples@3b5476e45725 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-134-plutus-scaffold | mlabs-haskell/the-plutus-scaffold@26ff37dca7a5 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-135-plutus-apps-use-case-auction | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-136-plutus-apps-use-case-crowdfunding | IntersectMBO/plutus-apps@dbafa0ffdc1b | PARTIAL | 19 | 6 | 6 | 4/4 | 13 | 13 | 11/11 | 4 | True |
| CU-137-plutus-apps-use-case-currency | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-138-plutus-apps-use-case-escrow | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-139-plutus-apps-use-case-simple-escrow | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-141-plutus-apps-use-case-game | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-142-plutus-apps-use-case-game-state-machine | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-143-plutus-apps-use-case-governance | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-144-plutus-apps-use-case-multisig | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-145-plutus-apps-use-case-multisig-state-mach | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-146-plutus-apps-use-case-ping-pong | IntersectMBO/plutus-apps@dbafa0ffdc1b | PARTIAL | 20 | 8 | 3 | 3/3 | 12 | 17 | 12/12 | 5 | True |
| CU-147-plutus-apps-use-case-prism | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-148-plutus-apps-use-case-pubkey | IntersectMBO/plutus-apps@dbafa0ffdc1b | PARTIAL | 16 | 4 | 3 | 3/3 | 12 | 13 | 12/12 | 1 | True |
| CU-149-plutus-apps-use-case-sealed-bid-auction | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-150-plutus-apps-use-case-stablecoin | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-152-plutus-apps-use-case-token-account | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-153-plutus-apps-use-case-uniswap | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-154-plutus-apps-use-case-vesting | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-157-anastasia-yield-farming | Anastasia-Labs/yieldfarming@ec10ce6bbf1c | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-159-cardano-open-oracle-protocol | mlabs-haskell/cardano-open-oracle-protocol@5f8f97e1b8ba | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-160-wsc-programmable-token-proof-of-concept | input-output-hk/wsc-poc@2e815a1c034b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-161-plinth-plutarch-comparison-smart-tokens- | seungheonoh/plinth-plutarch-comparison@e21532661107 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-162-plinth-plutarch-comparison-guardrail-pro | seungheonoh/plinth-plutarch-comparison@e21532661107 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-163-plinth-plutarch-comparison-crowdfund-spe | seungheonoh/plinth-plutarch-comparison@e21532661107 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-164-plinth-plutarch-comparison-vesting-spend | seungheonoh/plinth-plutarch-comparison@e21532661107 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-165-plinth-plutarch-comparison-sundaeswap-nf | seungheonoh/plinth-plutarch-comparison@e21532661107 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-166-plinth-plutarch-comparison-certifying-vo | seungheonoh/plinth-plutarch-comparison@e21532661107 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-167-plinth-plutarch-comparison-voting-hot-co | seungheonoh/plinth-plutarch-comparison@e21532661107 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-169-marlowe-example-zero-coupon-bond | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-170-marlowe-example-escrow | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-171-marlowe-example-contract-for-difference | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-172-marlowe-example-atomic-swap | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-174-marlowe-example-escrow-with-collateral | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-175-marlowe-example-guaranteed-coupon-bond | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-176-marlowe-example-cfd-with-oracle | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-181-marlowe-example | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-182-marlowe-example-financial-swap | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-183-marlowe-example-zero-coupon-bond-variant | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-201-nft-mint | lley154/helios-examples@186166e1a8df | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-203-nft-multisig | lley154/helios-examples@186166e1a8df | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-204-vesting | lley154/helios-examples@186166e1a8df | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-205-donation | lley154/helios-examples@186166e1a8df | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-207-gimbalabs-helios-faucet | gimbalabs/ppbl-2024-helios-examples@59037411336a | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-208-helios-time-lock | wowica/helios-time-lock@877a24b54b6d | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-210-helios-escrow | PiotrNap/escrow-smart-contract@e037ac7ea854 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-211-pebble-linear-vesting | HarmonicLabs/pebble@9f1ee2edb7d8 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-212-pebble-two-party-escrow | HarmonicLabs/pebble@9f1ee2edb7d8 | PARTIAL | 26 | 6 | 5 | 4/4 | 20 | 21 | 19/19 | 3 | True |
| CU-213-cardano-masterpiece | HarmonicLabs/the-cardano-masterpiece@9b10fa17dd0f | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-214-reward-governance-votes | HarmonicLabs/reward-gov-votes@84b7c677d4c7 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-225-hydrozoa | cardano-hydrozoa/hydrozoa@c75b9d7c0627 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-226-bifrost-bridge | FluidTokens/ft-bifrost-bridge@3a6f29eb7c34 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-227-scalus-starter-hello-cardano | scalus3/scalus-starter@8b2a87ea971a | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-228-scalus-merkle-tree | scalus3/scalus@ea3f939bdc3b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-229-scalus-merkle-patricia-forestry | scalus3/scalus@ea3f939bdc3b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-230-scalus-bilinear-accumulators | scalus3/scalus@ea3f939bdc3b | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-231-pluto-assembler-examples | Plutonomicon/pluto@e0b326370232 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-232-purus-example-contracts | mlabs-haskell/purus@f4d50126eccc | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-233-julc-java-examples | bloxbean/julc@4401b1a81e67 | PARTIAL | 20 | 9 | 6 | 6/6 | 11 | 14 | 11/11 | 3 | True |
| CU-234-hebi-example-contracts | OpShin/hebi@c598196f2d20 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-235-imperator-proof-of-concept-contracts | OpShin/imperator@d9e7464b39f5 | RECORDED-GAP | 0 | 0 | 0 | 0/0 | 0 | 0 | 0/0 | 0 | True |
| CU-236-pyscc-prototype-example | OpShin/pyscc@252a1e091b03 | PARTIAL | 13 | 7 | 5 | 5/5 | 6 | 8 | 6/6 | 2 | True |
<!-- ADABASIC-CORPUS-END -->


# RELEASE-NOTES
<!-- KARDA-CORPUS-BEGIN: generated by check_karda_corpus_records.py -->
## Karda corpus (measure: fidelity on source-shaped data)
Tallies: 4 FAITHFUL / 17 PARTIAL / 134 RECORDED-GAP
(SOURCE.md-pinned Karda records, lane 90 r36).
| Unit | Original | Class | Rows | Accepts | Rejects | dflt/-O1 agree |
|------|----------|-------|------|---------|---------|-----------------|
| CU-001-cardano-foundation-template-anonymous-da | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-005-cardano-foundation-template-auction-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-006-cardano-foundation-template-auction-scal | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-007-cardano-foundation-template-bet-aiken | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-008-cardano-foundation-template-bet-scalus | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-010-cardano-foundation-template-constant-pro | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-011-cardano-foundation-template-crowdfund-ai | cardano-foundation/cardano-templates@cbc86fc5d5a2 | PARTIAL | 12 | 4 | 8 | yes |
| CU-012-cardano-foundation-template-crowdfund-sc | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-013-cardano-foundation-template-decentralize | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-014-cardano-foundation-template-decentralize | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-016-cardano-foundation-template-editable-nft | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-017-cardano-foundation-template-escrow-aiken | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-018-cardano-foundation-template-escrow-scalu | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-019-cardano-foundation-template-factory-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-020-cardano-foundation-template-factory-scal | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-021-cardano-foundation-template-htlc-aiken | cardano-foundation/cardano-templates@cbc86fc5d5a2 | PARTIAL | 14 | 8 | 6 | yes |
| CU-022-cardano-foundation-template-htlc-scalus | cardano-foundation/cardano-templates@cbc86fc5d5a2 | PARTIAL | 14 | 5 | 9 | yes |
| CU-023-cardano-foundation-template-lottery-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-024-cardano-foundation-template-lottery-scal | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-025-cardano-foundation-template-payment-spli | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-026-cardano-foundation-template-payment-spli | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-027-cardano-foundation-template-price-bet-ai | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-028-cardano-foundation-template-price-bet-sc | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-029-cardano-foundation-template-simple-trans | cardano-foundation/cardano-templates@cbc86fc5d5a2 | PARTIAL | 10 | 7 | 3 | yes |
| CU-030-cardano-foundation-template-simple-trans | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-031-cardano-foundation-template-simple-walle | cardano-foundation/cardano-templates@cbc86fc5d5a2 | PARTIAL | 10 | 5 | 5 | yes |
| CU-032-cardano-foundation-template-simple-walle | cardano-foundation/cardano-templates@cbc86fc5d5a2 | PARTIAL | 8 | 5 | 3 | yes |
| CU-033-cardano-foundation-template-storage-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-035-cardano-foundation-template-token-transf | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-037-cardano-foundation-template-upgradable-p | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-038-cardano-foundation-template-upgradable-p | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-039-cardano-foundation-template-vault-aiken | cardano-foundation/cardano-templates@cbc86fc5d5a2 | PARTIAL | 14 | 7 | 7 | yes |
| CU-040-cardano-foundation-template-vault-scalus | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-041-cardano-foundation-template-vesting-aike | cardano-foundation/cardano-templates@cbc86fc5d5a2 | PARTIAL | 19 | 11 | 8 | yes |
| CU-042-cardano-foundation-template-vesting-scal | cardano-foundation/cardano-templates@cbc86fc5d5a2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-043-sundaeswap-v3-contracts | SundaeSwap-finance/sundae-contracts@be33466b7dbe | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-044-minswap-dex-v2 | minswap/minswap-dex-v2@c3293ad43579 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-045-minswap-stableswap | minswap/minswap-stableswap@0f093d57f158 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-046-sundaeswap-yield-farming-v2-freezer | SundaeSwap-finance/sundae-yield-v2@2c17e3005eab | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-047-jpg-store-contracts-v3 | jpg-store/contracts-v3@de7365cb3f06 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-048-nebula | spacebudz/nebula@4226eae252f3 | PARTIAL | 15 | 9 | 6 | yes |
| CU-050-projected-nft-whirlpool | PaimaStudios/projected-nft-whirlpool@53f8840c2535 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-051-encoins-core-aiken | encryptedcoins/encoins-core-aiken@76f05275cf4b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-052-cip-113-programmable-tokens-core | cardano-foundation/cip113-programmable-tokens@9db7e0629a15 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-053-cip-113-programmable-tokens-platform | cardano-foundation/cip113-programmable-tokens-platform@e63fa0af433e | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-055-cardano-options | fallen-icarus/cardano-options@b69127fd6db0 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-056-cardano-swaps | fallen-icarus/cardano-swaps@5657d09c2f85 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-057-fluidswaps | FluidTokens/ft-cardano-fluidswaps-sc@cf50edf86ffc | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-058-adasouls-cardano-evm-bridge | AdaSouls/cardano-evm-bridge@ade81ee7a921 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-059-charli3-pull-oracle-contracts | Charli3-Official/charli3-pull-oracle-contracts@b5e1ecdefc6e | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-060-pyth-crosschain-cardano-components | pyth-network/pyth-crosschain@465e8dcb5592 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-061-aiken-upgradable-multisig | Anastasia-Labs/aiken-upgradable-multisig@7cfc472dd011 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-062-payment-subscription | Anastasia-Labs/payment-subscription@b3bbba982d20 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-063-zklogin-aiken | eryxcoop/zklogin-aiken@315893c64eb7 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-064-cardano-ambassador-tool-validators | cardano-foundation/cardano-ambassador-tool@77297436704b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-081-cardano-ctf-aiken-challenges | Invariant-0/cardano-ctf@43de1e418667 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-082-wingriders-parsing-comparison | WingRiders/parsing-education@017b4c25a9dd | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-083-withdraw-zero-stake-validator | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-084-transaction-level-minting | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-085-merkleized-validator | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-086-parameter-validation | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-087-utxo-indexer | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-088-linked-list | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-089-validity-range-handling | Anastasia-Labs/aiken-design-patterns@dab059406035 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-092-mesh-gift-card | MeshJS/mesh@bb18f6138413 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-094-mesh-marketplace | MeshJS/mesh@bb18f6138413 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-095-mesh-nft-minting-machine | MeshJS/mesh@bb18f6138413 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-097-mesh-swap | MeshJS/mesh@bb18f6138413 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-103-opshin-example-liquidity-pool | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-104-opshin-example-lp-minting-policy | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-105-opshin-example-marketplace | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-106-opshin-example-micropayments | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-107-opshin-example-nft-marketplace-validator | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-108-opshin-example-nft-minting-policy | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-110-opshin-example-pool-validator | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-111-opshin-example-simple-script | OpShin/opshin@870817746fec | PARTIAL | 21 | 14 | 7 | yes |
| CU-112-opshin-example-vesting | OpShin/opshin@870817746fec | PARTIAL | 50 | 29 | 21 | yes |
| CU-113-opshin-example-wrapped-token | OpShin/opshin@870817746fec | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-114-steak-protocol | STEAKProtocol/STEAKProtocol@aee5976e2fd2 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-115-teddyswap-uada | teddy-swap/uada-contracts@b961f5e9b251 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-116-muesliswap-on-chain-token-verification | MuesliSwapTeam/onchain-token-verification@2714c9955eff | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-117-vesting-permissioned-oracle | cardano-apexpool/opshin-smart-contract-examples@686fa1a8fa2b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-118-smart-contracts-for-ai-inference-payments | unboundedmarket/Smart-Contracts-for-AI@85fd9d2bf263 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-123-plinth-template-auction | IntersectMBO/plinth-template@af68a89b968f | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-124-plinth-faucet-validator | lley154/cardano-plinth-examples@3ee4607dc51b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-125-hydra-on-chain-scripts | cardano-scaling/hydra@59737ae56946 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-127-muesliswap-order-book-contracts | MuesliSwapTeam/muesliswap-cardano-contracts@bdd5b2f34469 | PARTIAL | 21 | 7 | 14 | yes |
| CU-128-muesliswap-pool-contracts | MuesliSwapTeam/muesliswap-cardano-pool-contracts@19f5418d385f | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-129-muesliswap-myield-contracts | MuesliSwapTeam/muesliswap-myield-contracts@ece98ab609a9 | FAITHFUL | 21 | 10 | 11 | yes |
| CU-130-spectrum-finance-cardano-dex | spectrum-finance/cardano-dex-contracts@c25c8ab7daf5 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-131-littercoin | lley154/littercoin@1e5a9a71d27d | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-132-cardano-options-catalyst-milestone | geniusyield/cardano-options-catalyst-m2@5becc49909e3 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-133-plutus-cardano-samples | ernius/plutus-cardano-samples@3b5476e45725 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-134-plutus-scaffold | mlabs-haskell/the-plutus-scaffold@26ff37dca7a5 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-135-plutus-apps-use-case-auction | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-136-plutus-apps-use-case-crowdfunding | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-137-plutus-apps-use-case-currency | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-138-plutus-apps-use-case-escrow | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-139-plutus-apps-use-case-simple-escrow | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-141-plutus-apps-use-case-game | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-142-plutus-apps-use-case-game-state-machine | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-143-plutus-apps-use-case-governance | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-144-plutus-apps-use-case-multisig | IntersectMBO/plutus-apps@dbafa0ffdc1b | PARTIAL | 43 | 20 | 23 | yes |
| CU-145-plutus-apps-use-case-multisig-state-mach | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-146-plutus-apps-use-case-ping-pong | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-147-plutus-apps-use-case-prism | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-148-plutus-apps-use-case-pubkey | IntersectMBO/plutus-apps@dbafa0ffdc1b | FAITHFUL | 20 | 8 | 12 | yes |
| CU-149-plutus-apps-use-case-sealed-bid-auction | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-150-plutus-apps-use-case-stablecoin | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-152-plutus-apps-use-case-token-account | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-153-plutus-apps-use-case-uniswap | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-154-plutus-apps-use-case-vesting | IntersectMBO/plutus-apps@dbafa0ffdc1b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-157-anastasia-yield-farming | Anastasia-Labs/yieldfarming@ec10ce6bbf1c | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-159-cardano-open-oracle-protocol | mlabs-haskell/cardano-open-oracle-protocol@5f8f97e1b8ba | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-160-wsc-programmable-token-proof-of-concept | input-output-hk/wsc-poc@2e815a1c034b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-161-plinth-plutarch-comparison-smart-tokens- | seungheonoh/plinth-plutarch-comparison@e21532661107 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-162-plinth-plutarch-comparison-guardrail-pro | seungheonoh/plinth-plutarch-comparison@e21532661107 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-163-plinth-plutarch-comparison-crowdfund-spe | seungheonoh/plinth-plutarch-comparison@e21532661107 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-164-plinth-plutarch-comparison-vesting-spend | seungheonoh/plinth-plutarch-comparison@e21532661107 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-165-plinth-plutarch-comparison-sundaeswap-nf | seungheonoh/plinth-plutarch-comparison@e21532661107 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-166-plinth-plutarch-comparison-certifying-vo | seungheonoh/plinth-plutarch-comparison@e21532661107 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-167-plinth-plutarch-comparison-voting-hot-co | seungheonoh/plinth-plutarch-comparison@e21532661107 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-169-marlowe-example-zero-coupon-bond | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-170-marlowe-example-escrow | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-171-marlowe-example-contract-for-difference | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-172-marlowe-example-atomic-swap | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-174-marlowe-example-escrow-with-collateral | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-175-marlowe-example-guaranteed-coupon-bond | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-176-marlowe-example-cfd-with-oracle | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-181-marlowe-example | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-182-marlowe-example-financial-swap | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-183-marlowe-example-zero-coupon-bond-variant | marlowe-lang/marlowe-cardano@99f432d8ef9d | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-201-nft-mint | lley154/helios-examples@186166e1a8df | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-203-nft-multisig | lley154/helios-examples@186166e1a8df | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-204-vesting | lley154/helios-examples@186166e1a8df | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-205-donation | lley154/helios-examples@186166e1a8df | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-207-gimbalabs-helios-faucet | gimbalabs/ppbl-2024-helios-examples@59037411336a | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-208-helios-time-lock | wowica/helios-time-lock@877a24b54b6d | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-210-helios-escrow | PiotrNap/escrow-smart-contract@e037ac7ea854 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-211-pebble-linear-vesting | HarmonicLabs/pebble@9f1ee2edb7d8 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-212-pebble-two-party-escrow | HarmonicLabs/pebble@9f1ee2edb7d8 | PARTIAL | 24 | 12 | 12 | yes |
| CU-213-cardano-masterpiece | HarmonicLabs/the-cardano-masterpiece@9b10fa17dd0f | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-214-reward-governance-votes | HarmonicLabs/reward-gov-votes@84b7c677d4c7 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-225-hydrozoa | cardano-hydrozoa/hydrozoa@c75b9d7c0627 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-226-bifrost-bridge | FluidTokens/ft-bifrost-bridge@3a6f29eb7c34 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-227-scalus-starter-hello-cardano | scalus3/scalus-starter@8b2a87ea971a | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-228-scalus-merkle-tree | scalus3/scalus@ea3f939bdc3b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-229-scalus-merkle-patricia-forestry | scalus3/scalus@ea3f939bdc3b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-230-scalus-bilinear-accumulators | scalus3/scalus@ea3f939bdc3b | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-231-pluto-assembler-examples | Plutonomicon/pluto@e0b326370232 | FAITHFUL | 7 | 2 | 5 | yes |
| CU-232-purus-example-contracts | mlabs-haskell/purus@f4d50126eccc | PARTIAL | 12 | 3 | 9 | yes |
| CU-233-julc-java-examples | bloxbean/julc@4401b1a81e67 | PARTIAL | 12 | 5 | 7 | yes |
| CU-234-hebi-example-contracts | OpShin/hebi@c598196f2d20 | RECORDED-GAP | 0 | 0 | 0 | refuses |
| CU-235-imperator-proof-of-concept-contracts | OpShin/imperator@d9e7464b39f5 | FAITHFUL | 7 | 2 | 5 | yes |
| CU-236-pyscc-prototype-example | OpShin/pyscc@252a1e091b03 | PARTIAL | 6 | 2 | 4 | yes |
<!-- KARDA-CORPUS-END -->
## Karda surface (lane 90 r39)
One forward surface: the locked module form (`imports:` header, policy
lambda, purpose combinator, `PlutusV3.exportValidator`); every other
route refuses with the located `KARD-SURFACE-RETIRED`. The retired
`karda compile` flags (`--beneficiary`/`--minimum`/`--deadline`,
`--params <sidecar>`, `--flagship fc05` with or without its factory
overlay) refuse with the located `KARD-E2420` and write no artifact.
Byte views: `bytes[`len`/`int`/`at`/`concat`/`slice`]`; hash builtins
`sha256[x]` and `sha3_256[x]` (one byte-domain operand, raw 32-byte
digest: UPLC `sha2_256` / `sha3_256`, FIPS-202 for the latter). Purpose
evidence and per-unit fidelity: see the corpus table above (measure:
fidelity on source-shaped data). Formal proofs: none current
(ADDENDUM 13(3)).
