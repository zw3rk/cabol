# CABOL — Current Limitations (Midnight/ZKIR)

**Product integration update — 2026-10-03:** the canonical default backend is
`direct-zkir`; `official-direct-zkir` remains a deprecated input alias. The
compile/check/deploy/contract/status/resume path is implemented in isolated
product worktrees. Ordinary compilation and runtime proof verification are
separate; the legacy audit proof gate remains unchanged.

The new captured `678d6bbb2` compiler now builds successfully as
`wq1vhb4khiwjgfbx2nlpz190a74hf6rk`. Its exact wrapper and compiler digests
are recorded. It passes 11 installed runtime checks, 12 automatic compile/bundle steps,
six SDK composition checks and 18 replay steps with three real proofs.
Its fresh devnet cycle passes 42 steps, five distinct confirmed transactions,
nine reads and three later status/resume observations. Older results keep
their compiler identity.

The captured combined-source Nix compiler `09gd4m95h780nk06rncmzidxa0fz50wy`
builds successfully. Its own outside-checkout workflow passes 12 offline
steps, 11 installed runtime checks, singleton/polling cleanup, six SDK
composition checks and 18 replay steps with three real proofs. These results
bind the captured compiler source and exact binary. The prior 900-second
build timeout is preserved; its cause remains unknown. The earlier 42-step
devnet cycle and five confirmed transactions qualify the older installed
compiler. The original campaign subsequently advanced to captured
`678d6bbb2`. Its prepared merge changes 12 compiler-fileset source paths,
including parser diagnostic locations. Its new native, installed, offline,
SDK, replay and devnet gates now pass, as recorded above. Existing results
retain their exact older source scope. Compatibility and preprod gates remain
pending.
Mainnet is unqualified and rejected by the supported profiles.

That captured upstream merge also removed 66 existing AdaBasic test
registrations and support stanzas. The independently accepted restoration is
integrated. Existing test bodies and assertions remain intact. The quoted-name
guard repair has independent acceptance, and the root Make target passes all
24 source checks. Full restored family gates have not run.

Preprod wallet synchronization remains incomplete. The first run hit the
default Node heap limit. A later fresh read-only measurement preserves 60
numeric samples but ends without completion. It records no native OOM
signature and does not establish allocation ownership or cause. No
public-network transaction was submitted in these runs. Default-off pipeline
instrumentation now has fresh independent acceptance, 49 Node source/mock
tests and 13 Make guards. Its actual read-only measurement retained 176 valid
numeric records and 70 paired samples. Wallet sync remained incomplete, with
Make exit 2 after 215.103 seconds, no native OOM signature and owned processes
cleaned up. Receive counts exceeded decode counts in both instrumented lanes;
exact queue occupancy and allocation ownership remain unmeasured. Independent
review accepts this interpretation. The default-off inner helper timers pass 62 Node source/mock checks and 13
Make guards. Independent review found one invalid final-clock duration case;
the additive fix has fresh acceptance with 71 Node and 13 Make checks.
The new Make transport has independent acceptance with 3 new and 13 unchanged
guards. The integrated central target passes 22 Node and 3 Make checks.
The capture wrapper has independent acceptance with 254 pure checks.
The first live helper observation has accepted interpretation; wallet sync
remains incomplete. No performance fix is qualified. The fresh inner-helper observation retains 271 numeric records and 78
paired samples. Wallet sync remains incomplete: Make exit 2 after 188.355
seconds, no native OOM signature, and owned processes cleaned up. First-to-last
paired delta windows place more than 99.95% of outer apply time inside the
original replay/apply helpers in both lanes. Counts and one active epoch match
throughout. Independent review accepts the observed-window interpretation.
These nested elapsed
spans do not identify CPU or allocation ownership. No performance change or
cross-run improvement is claimed. The full 81-method acceptance suite passes in 140.321 seconds with no
failures, errors or skips. The 195-test Node aggregate also passes with zero
failures, cancellations or skips. The current compiled C07 source-location checks pass all 17 cases; OX
type-error checks pass all 10 cases. All 30 frozen schema checks pass through
the current compiled CLI. The remaining OCaml/CLI, compatibility and legacy/
property gates are pending. The public Nix environment transport correction
has independent acceptance. Its integrated pure Make target passes 13 checks;
remaining heavyweight jobs await the required host-load limit.

The publication and approved PID fixture corrections have scoped independent
acceptance. The four-step walkthrough passes fresh review and 17 static
checks; visual QA is unavailable. See
`lode/MIDNIGHT-PRODUCT-WORKFLOW-STATUS.json` for exact identities, records and
pending gates. The dated spike records below retain their historical scope.

**As of:** 2026-09-30 (post R12/R13 + devnet AND Preprod deploy spikes;
readiness inventory 12/12 Green, suite 709/709 exit 0, first honest
`officialZkir:true`, first live devnet deployment, first public-network
deployment with call legs and readbacks)
**Backend default (2026-10-02, user-directed flip, dossier
`lode/critical-review/midnight-flip-default-direct-2026-10-02/`):**
`official-direct-zkir` became the default Midnight backend at that revision
(`src/midnight/backend.ml:87`); `compact-managed-zkir` stays selectable
and unchanged as the reference route, and the fail-closed per-compile
gate is unchanged. Entries below that name the Compact-managed route
describe that selectable route, not the default.
**Scope:** what Midnight/ZKIR cannot do at HEAD, the exact blocker for
each, and the condition that unblocks it. Machine-pinned source of truth:
`src/midnight/mzkr_readiness_inventory.ml` (`state_data` known-gaps);
execution history: `lode/MIDNIGHT_NEXT.md`; status matrix:
`lode/STATE.md`. For Cardano/UPLC limitations see `lode/GAPS.md`.

---

## 0. Resolved 2026-09-30 — network submission leg (deploy + call + readback)

The last open mile — "CABOL compiles to Midnight artifacts but nothing
assembles/submits transactions" — is closed for the Compact-managed
route, demonstrated end-to-end on a local devnet:
`lode/critical-review/midnight-devnet-deploy-2026-09-30/` (WORK-ORDER +
EVIDENCE + harness). `privacy_bulletin_board.cabol` → CABOL compile with
the `CABOL_MIDNIGHT_COMPACTC` handoff → compactc 0.31.1 → midnight-js
4.0.4 + wallet-sdk 3.0.0 against a local docker devnet (node 0.22.3,
indexer 4.0.1, proof-server 8.0.3): deploy at block 107, POST-MESSAGE
positive (block 111) and negative (`BB-POST-001`, state unchanged),
CLEAR-MESSAGE (block 115), with full state readbacks after each step.

Reproduction notes that supersede the April compatibility matrix:
compactc 0.31.1 output hard-requires **compact-runtime 0.16.0** (0.15.0
throws `Version mismatch: compiled code expects 0.16.0`); genesis-seed
wallet derivation needs `wallet-sdk-hd`; the npm line resolves
transitively to ledger-v8 8.1.2 / onchain-runtime 3.1.1. Full deviation
record in the dossier EVIDENCE.md §6.

Remaining caveats: demonstrated on local devnet AND on the public
**Preprod** testnet (2026-09-30, all 6 AC GREEN —
`lode/critical-review/midnight-testnet-deploy-2026-09-30/`): deploy
block 2772845, POST/CLEAR blocks 2772849/2772853, full readbacks.
Preprod was NOT a pure endpoint-config change — it required chunked
wallet sync (genesis replay OOMs an 8GB heap), a spike-local dust
`batchSize` 10→1000 perf patch (~54→~420 events/s; pristine copy
preserved), polkadot-js direct submission to work around SDK error
opacity, and a human faucet step (Cloudflare Turnstile; 5000 tNIGHT
per address per day). Mainnet remains untested. The direct-ZKIR route
(bypassing compactc) HAS a demonstrated submission path as of
2026-10-01: gate G4 GREEN (`3c6f8ea71`, dossier
`lode/critical-review/midnight-direct-fullcycle-2026-10-01/`) ran the
full devnet cycle — deploy + POST + negative + CLEAR with real
proof-server 8.0.3 proofs verified on-chain against direct-produced
VKs — per `lode/MIDNIGHT-DIRECT-DEPLOY-PLAN.md` (lanes K/D/R/E/P/S/X/V,
gates G0–G5). Remaining on this line: Lane V parity record and G5
Preprod full cycle for the direct route.

---

## 1. Map membership proofs (MZK-K) — blocked UPSTREAM

**Limitation:** `LEDGER-MAP-LOOKUP` compiles and runs in non-official
modes, but official proof promotion of map lookups is fail-closed. The
zero-knowledge proof that "this key/value pair is in the ledger map"
cannot be produced: the proof-witness fields (`membershipProof`,
`selectedValueMembershipBinding`) exist in the schema but are hardcoded
unbound.

**Exact blocker:** the pinned upstream ZKIR tree has no in-circuit
membership operation. Audited 2026-09-28 (`midnightntwrk/midnight-ledger`
@ `b3551952593f44e82308ca4802bfb849453ea199`, 1178 files; evidence bundle
`implementer/midnight-r4/upstream/`): the 26-variant `Instruction` enum
(`zkir/src/ir.rs:204-444`) has no map/Merkle/membership/non-membership/
proof-path/root-binding operation; zero vocabulary hits in `zkir/`,
`zkir-v3/`, `zkir-precompiles/`, `zkir-wasm/`. Merkle machinery exists
only outside circuits (offchain transient-crypto; onchain-VM `Member`
state op) and none of it is an in-circuit IrSource binding.

**Why not hand-roll one:** standing rule
(`MIDNIGHT_ZKIR_TARGET_DESIGN.md:1472-1479`): CABOL must not invent a
private map proof contract and call it official.

**Unblock condition:** an `Instruction` variant or proof-witness schema
binding (map-root, key, value) / non-membership lands in a pinned
upstream tree. Watch filed in `lode/MIDNIGHT_NEXT.md` S5 §3; rerun
procedure `implementer/midnight-r4/AUDIT.md` §Rerun. All CABOL-side
staging (boundary metadata, replay, fail-closed rejection, 15 verified
map surfaces, 5 pinned tests) is already done — the flip round is pure
lowering + promotion.

## 2. Direct-backend IR 2.1 vs deployed proof-server line — RESOLVED (Lane K, flag `CABOL_MIDNIGHT_IR_MINOR=0`)

**Limitation:** CABOL's direct-ZKIR emitter hardcodes IR
`{major:2, minor:1}` (`src/midnight/direct_zkir_emit.ml:11906-11907`)
because the pinned zkir binary was built from the post-8.1.0/pre-8.2
master rev `b355195` (whose `IrMinorVersion` defaults to V1). The
**deployed** server line — proof-server 8.0.3, indexer-bundled
ledger-8.0.2 — predates `IrMinorVersion` and accepts only IR 2.0
(`ir-source[v2]`). Evidence: upstream changelog places "proof-server
support for ZKIR 2.1" under Unreleased after 8.1.0 (8.2 attribution is an
inference); compactc 0.31.1 emits `minor:0`; and the released npm
`@midnight-ntwrk/zkir-v2@2.1.1` rejects IR 2.1 outright (`Unhandled
version: 2.1` — recorded probe:
`lode/critical-review/midnight-direct-deploy-analysis-2026-09-30/probe-ir-version.log`).
The audit-side claim "zkir 2.1.0 accepts 2.1" holds only for the pinned
master-rev-built tools, not the released/deployed ones.

**Impact today:** none on shipped paths — Route A (b355195-built adapter)
accepts IR 2.1, and the Compact-managed deployment route never presents
direct-backend IR to anything (compactc emits its own minor:0 IR). The
mismatch bites exactly when direct-backend artifacts meet the deployed
proof-server/node — i.e. the direct-deployment programme
(`lode/MIDNIGHT-DIRECT-DEPLOY-PLAN.md`).

**Unblock condition:** ~~emit `minor:0` (one-line emitter change + key
regeneration + a V0-semantics verification pass ...)~~ **MET 2026-09-30
by Lane K (gates G0/G1 GREEN — dossier
`lode/critical-review/zkir-ir20-compat-2026-09-30/`):**
`CABOL_MIDNIGHT_IR_MINOR=0` flag added (`direct_zkir_emit.ml`,
default stays 1); V0 op-set equivalence proven by static-arm analysis
against `ir_vm.rs` (cond_select/constrain_bits/pi_skip — no delta for
our inventory); proof-server 8.0.3 `/check` AND `/prove` accept the
minor-0 artifacts (HTTP 200 ×2 rounds, 4508-byte versioned proofs);
digest-recorded `zkir/`+`keys/` layout produced compactc-free
(`build/midnight-direct/layout/`). One documented deviation: the
planned b355195-built second zkir binary does not exist on this host
(the compactc 0.30.0/0.31.1 bundled zkir are byte-identical), so
cross-binary agreement was substituted by the strictly stronger
proof-server acceptance evidence. Former backend gap for Lane D/X (no
OCaml bzkir serializer + `binaryZkirOutputPolicy` expecting the keygen
tool to write `.bzkir` while the real CLI writes keys only): **CLOSED
2026-10-01 by Lane X** (dossier
`lode/critical-review/midnight-direct-packaging-2026-10-01/`) — OCaml
JSON→bzkir serializer shipped byte-equal to the deployed-line JS
`jsonIrToBinary` (11 golden circuits + synthetic vectors, both IR
minors, fail-closed outside the covered subset); policy now honest —
the serializer writes `<circuit>.bzkir` before tool invocation, `zkir
compile` reads the binary and writes keys only (`requiredOutputs`
`[prover-key, verifier-key]`, `serializerOwnedOutputs` `[binary-zkir]`).

## 3. ledger-v9 / ZKIR 2.2 retarget — POLICY FROZEN

**Limitation:** CABOL pins the stable line only: ledger-v8 /
`midnight-zkir` 2.1.0 / proof contract `ledger-v8-8.0.3-zkir-2.1.0`.
The next line (ledger-v9, zkir 2.2.0, observed in `node-2.0.0-alpha.1`)
is recorded as `observed-not-selected` pre-release evidence.

**Exact blocker:** our own pin
(`src/midnight/official_external_contract.ml:32-37`):
`do-not-retarget-to-pre-release-without-explicit-slice`. A retarget
re-pins every certified digest (serializer, proof tool, runner, SRS
params, container) and re-runs the whole audit chain — only rational
once v9 leaves pre-release.

**Unblock condition:** an explicit controller slice decision, presumably
when ledger-v9 stabilizes. The R12 recipe (nix build from pinned rev →
audit → adapter rebuild → digest repin) is documented in
`lode/SESSION-2026-09-30.md`, so the retarget is bounded mechanical work.

## 4. Compact/direct comparison gate — ADVISORY (controller decision)

**Limitation:** the Compact-managed vs CABOL-direct comparison executes
for real (compactc 0.31.1 managed reference fixtures committed at
`test/golden/midnight/privacy_bulletin_board/managed-reference-compact-0.31.1-ledger-8.0.2/`)
and reports `byte-mismatch-present`: managed emits IR format **v2.0**,
CABOL direct emits **v2.1** — a genuine structural divergence, recorded
not massaged. The gate does not block official success claims.

**Exact blocker:** flipping advisory → required is a release-policy
decision (controller-owned), and byte-equality across IR versions is the
wrong test — a semantic-equivalence basis (same circuit behavior on same
inputs) must be defined first. Note the managed toolchain is a moving
target ("Compact toolchain 0.30 or later" guidance).

**Unblock condition:** controller defines the semantic comparison basis
and orders the flip.

## 5. Maintenance-mode residuals — no blockers

- **Closed-semantics broadening (design-doc row 2):** open-ended by
  design — one pure operation at a time, only with explicit upstream
  IrSource semantics, fixtures, and verified replay before promotion.
  Today's promoted subset: scalars, fixed bytes, vectors
  (length/membership/indexed reads/returns), conditionals, disclosed
  ledger writes, map inserts, the pure-hash commitment circuit, and the
  two-circuit privacy bulletin board.
- **MZK-P residual:** 6 identity payload families deferred as beyond the
  minimal contract (enumerated in `lode/MIDNIGHT_NEXT.md` S6). Map
  read-modify scenarios + shrink integration shipped R11 (`a3af3e423`,
  `4c0e3dd9a`).
- **S2 `__dynamic_*_condition_*` subshape:** DEFER-NAMED — parenthesized-
  atom retry-loop convergence needs topological lowering;
  controller-owned follow-up.
- **S6 target-evolution buffer:** out of scope for this line ("needs
  v3/ledger-8"); folds into the retarget round when policy unfreezes.

## 6. R7 unrolled PERFORM loops never converge — RESOLVED exec-side 2026-10-01 (direct-path IrSource RESOLVED 2026-10-02 per §8; ZKIR-side comparison evidence still blocked by the upstream compactc depth wall, §8)

**Was:** the unrolled `PERFORM VARYING`/`UNTIL` exec-IR never converged
for ANY inputs — the UNTIL test sampled `idx` before the `FROM start`
assign, folding to a loop-invariant; all 512 iterations gated on the
stale sample and `PERFORM-UNROLL-LIMIT` always fired (Lane E trace).

**Resolution (dossier
`lode/critical-review/midnight-r7-unroller-2026-10-01/`):** TWO defects,
both midnight-local (the unroller and the shared CPS/wire substrate are
structurally exonerated — Midnight_ir op order and `.compact` shape both
correct): **D1** `src/midnight/direct_zkir_plan.ml` — expression identity
was type + compact text, so all 512 unrolled per-iteration tests shared
one plan node; fixed with per-generation identity keyed on a
program-point clock (circuits without reassignment keep byte-identical
keys). **D2** `src/midnight/exec_ir_emit.ml` — `emitted_exprs` reused
rows on purity, but a pure reference to a reassigned wire is not
value-stable; fixed with stability-based reuse (assignment-point
tracking; stale re-encounters re-emit into fresh wires) plus a
conditional-arm rewrite. Fix green 9/9: zero-iteration `[9,1,5]→0`
(TEST-BEFORE preserved), normal `[1,1,5]→15`, guard-as-guard
(99999 throws PERFORM-UNROLL-LIMIT), across all three families; the fix
also cured a second miscompile in `r7_inspect_replacing`. Only 4 exec
goldens changed; every other artifact byte-identical. Suite 725/725 both
configs; controller independently re-ran the R7 group 19/19 including
the Lane E convergence test. One NumInputs assert repinned 7→3 with
bisection evidence (dossier §7b — the new shape is *more* correct: the
merged wire was hiding a whole-array use).

## 7. Direct-backend ledger-circuit shape is not provable by deployed proof-server — RESOLVED (Lane S, 2026-10-01)

**Was:** CABOL's direct-ZKIR bulletin-board circuits were structurally
unbindable by proof-server 8.0.3 (`/check` and `/prove` HTTP 400 against
G1 key material; `num_inputs` 6 vs 3, no `public_input`/`private_input`,
4 vs 45 `declare_pub_input` — Lane P finding,
`lode/critical-review/midnight-direct-proving-2026-09-30/` EVIDENCE §2).

**Resolution (Lane S, dossier
`lode/critical-review/midnight-circuit-shape-2026-09-30/`):** the direct
emitter's ledger-circuit lowering was reshaped to the transcript-binding
discipline compactc uses, with binding rules derived from pinned upstream
source (`ir_vm.rs:221`, `ir.rs:430/439/194/111-116`, `ops.rs:427-430`,
`fab.rs:504/581/588`). The transcript skeleton now matches compactc
0.31.1 exactly (`post_message`: 45 declares / 12 pi_skips / 1+2
public+private transcript inputs, `num_inputs` 3; `clear_message`:
55/15/3+2, `num_inputs` 0). All three circuits proven PER CIRCUIT
against real proof-server 8.0.3 with fresh key material
(`layout-v2/`, SHA256SUMS 9/9): `post_message` /check 200 (12 nulls) +
/prove 200 (4508 B versioned), `clear_message` /check 200 (15 nulls) +
/prove 200, `commit` /check 200 ([None], byte-identical to Lane K's
digest) + /prove 200. Verbatim response bytes + digests on disk under
`build/midnight-direct/shape/`; suite 712 tried / 0 failures (test-31
WO-excepted 600s timeout, solo-green in 1309s); Lane R cross-check and
goldens green throughout; controller independently re-verified evidence
bytes, citations, digests, build, and suite.

**Principled carve-outs (not blockers):** index-access over a
transcript-bound value and any circuit containing a map insert stay on
the legacy emission path (E-20 byte-split pin preserved; a mixed
transcript/map output leg would be incoherent — map-ABI remains honestly
partial per Lane R).

**Residual action (G4):** Lane D's G2 devnet deployment embedded VKs
from the unprovable producer chain — redeploy with `layout-v2` key
material as part of the G4 full-cycle gate. Review-process lesson
recorded in Lane P: gate acceptance is per-circuit, no
green-by-assumption.

## 8. R7 follow-ups (2026-10-02: FU1 + FU2 + guard-range RESOLVED; compactc depth wall OPEN, upstream)

The §6 fix made the exec-IR for unrolled PERFORM loops correct, with
both defects midnight-local. Two follow-ups were filed; their state now:

- **R7-FOLLOWUP — direct-ZKIR value wires SSA-versioned (RESOLVED
  2026-10-01, dossier
  `lode/critical-review/midnight-r7-followup-value-wires-2026-10-01/`).**
  Reassigned Working names now get one wire per assignment generation
  (`<name>@v<N>`; v0 = declaration seed, never instruction-assigned);
  the single-assignment invariant is stated and tested across all three
  R7 candidates. Versioning applies to straight-line writes only —
  branch-nested writes, public inputs, map handles, non-Working
  storage, and undeclared names stay collapsed with explicit blocked
  reasons (fail-closed); circuits without reassignment are
  byte-identical at plan/draft/wire/exec layers. **M3 decision: refusal
  KEPT for all three R7 loop families** — the wire shape is no longer
  among the reasons; the refusal now rests on exactly {unroll-guard
  trap has no IrSource lowering (a branch-arm `Reject` is skipped —
  lifting would silently drop the overflow trap), Uint-add range policy
  unpinned}. Side-effect catch (§9): a pre-fix silent miscompile —
  twice-assigned `PTR` folded to its initial value, returning constant
  6 for every input with `Ready=true` and zero blockers — now refuses
  loudly; controller independently re-confirmed the pre-fix acceptance
  via a stash-isolated control compile. **Remaining blocker for
  flipping R7 families to the direct path:** RESOLVED 2026-10-02 by
  the guard-range lane (next bullet).
- **R7-GUARD-RANGE — guard-trap IrSource promotion + Uint range policy
  pinned (RESOLVED 2026-10-02, dossier
  `lode/critical-review/midnight-r7-irsource-guard-range-2026-10-02/`).**
  M1 found the canonical upstream idioms in the pinned trees (ledger-8
  `b355195`, zkir 2.1.0): there is no Abort opcode — the trap idiom is
  `Assert { cond }` (`zkir/src/ir.rs:204-211`; violated assert bails in
  preprocess `ir_vm.rs:323-327` and becomes `assert_non_zero` in
  synthesis `:606`, failing BOTH `/check` and `/prove`), and the range
  idiom is `ConstrainBits` (`ir.rs:223-231`, `ir_vm.rs:268-292`,
  `:630-635`). M2: the emitter already lowered reject-arm guards to
  `Assert(!cond)`; what refused the R7 families was the FU1
  source-shape blockers, which now lift ONLY via a promotion predicate
  requiring an actually-emitted conditional assert in THIS circuit +
  no branch-arm-shape refusal + otherwise empty blocker set (fail-closed
  default kept, never deleted). M3: Uint `+`/`*` pinned exact-or-abort
  (FU2 semantics) — field `Add`/`Mul` + adjacent
  `constrain_bits(result, w)`; field-safe limits add w≤252, mul w≤126;
  subtract/divide/non-uniform/over-width keep honest fail-closed
  blockers. M4: all three loop families now IrSource **Ready, zero
  blockers** (guard asserts present with inverted conditions and
  guard-branch map provenance — never elided; every add's abort
  mechanically adjacent, 1024/511/1022 audited); declaration seeds
  (producer-less VALUE wires) now bound at init, never-blocking; the
  FU1 §5 cascade (`wire-memory-unbound`, `dependency-cycle`) cleared
  as diagnosed; official `jsonIrToBinary` + `zkir compile` keygen
  accept all three (two serializer implementations byte-agree);
  exec-IR byte-identical ×3 (9/9 convergence authority stands);
  `r7_inspect_tally` flipped Ready as a bonus to the same bar; product
  gate stays `blocked-no-public-official-zkir-contract` (pre-existing).
  M5: suite 750/750 both configs (controller re-verified: M1 citations
  exact, guard asserts + adjacency + counts audited independently on
  probe artifacts, exec-IR `cmp` clean ×3, `zkir compile` re-run
  byte-identical keys, GR/FU1/FU2/R7 groups re-run green).
- **R7-FOLLOWUP-2 — compact emitter Uint arithmetic typing (RESOLVED
  2026-10-01, dossier
  `lode/critical-review/midnight-r7-followup2-compact-typing-2026-10-01/`).**
  The emitter gained a parallel `compact_checked` rendering carrying the
  upstream-cited `as Uint<64>` checked-cast idiom (vendored
  `dust.compact:130,155`, `micro-dao.compact:167`) on Uint `+`/`*`
  results — exact-or-abort overflow semantics, matched to the UPLC
  line's exact arithmetic (`src/cps/transform.ml:1956`) and Midnight's
  existing no-silent-wrap loudness (MIDNIGHT-ARITH-001,
  MIDNIGHT-TYPE-007). Plan/exec/ABI/bzkir bytes are byte-identical by
  construction (only `compact_gen`'s file emission reads the checked
  form); 10/10 non-loop corpus families now compactc-accept (previously
  exit 255 on any Uint arithmetic). **Residual blocker — compactc depth
  wall (UPSTREAM, route-symmetric):** pinned compactc 0.31.1 spins
  exponentially on deep unrolled const chains (N=10 → 0.3 s, N=20 →
  timeout; cast-free type-correct control spins identically), so the
  512-unrolled R7 families cannot be compiled by the pinned toolchain
  on EITHER route — no emitter-side typing strategy can change this,
  and reducing the 512 guard would be a product semantic change.
  Controller independently re-confirmed all load-bearing claims:
  chain-10 exit 0 (1.2 s), chain-20 timeout (45 s, no output),
  bulletin-board golden exit 0, `r7_inspect_tally` exit 0, R7-until-512
  timeout (90 s), cast-free control timeout (60 s). **Flip-gate
  consequence:** ZKIR-side R7 evidence is blocked symmetrically for
  both routes (the managed route compiles the same emitted `.compact`),
  so it is not a differential parity risk for the flip decision; gate
  (a)'s residual is upstream, not ours. M4's proof-server ladder is
  doubly inapplicable: the depth wall yields no layouts, and the pinned
  toolchain assigns `proof:false` to stateless circuits (no keys even
  with a compile). `build/midnight-direct/r7/ladder/r7-rehearse.mjs`
  stands ready for a toolchain that clears the wall.
- **Incidental latent findings (recorded by FU2; both RESOLVED
  2026-10-02 in the flip+verify campaign):** (i) RESOLVED (lexer fix,
  user-directed) — `src/parser/lexer.mll` used to treat any `*`
  beginning before column 20 as a comment start, silently turning
  `COMPUTE C = A * B` at early columns into `COMPUTE C = A`. New rule
  (dossier `lode/critical-review/lexer-star-comment-fix-2026-10-02/`,
  controller-verified incl. an independent column matrix): `*` is a
  comment ONLY as the first non-whitespace character of its line;
  after any token it is ALWAYS `MULTIPLY`; a would-be trailing-comment
  `*` fails the parse loudly. Tracked in `lode/GAPS.md` (RESOLVED);
  (ii) RESOLVED (fail-closed)
  2026-10-02 — the emitter used to render `Divide` as `/`, but Compact
  0.23 has no `/` operator (any DIVIDE emitted unparseable Compact; no
  corpus witness). Idiom check (lane dossier
  `lode/critical-review/midnight-divide-fail-closed-2026-10-02/`):
  compactc 0.31.1 rejects `/` (parse error) and has no division stdlib
  call (div/divide/quotient/remainder/mod/udiv all unbound); a
  witness-and-constrain gadget is expressible in principle but needs
  pinned divide semantics + controller approval (proposed, not
  implemented). Dynamic DIVIDE now refuses loudly at emission with
  `MIDNIGHT-ARITH-002` (reason
  `compact-binary-op-uint-arithmetic-not-expressible:divide`); constant
  divides still fold to literals. Direct-route status, consistently:
  source DIVIDE now refuses at lowering for BOTH routes (the lowering
  runs before either backend's emission); the direct route's
  `range-policy-not-pinned:divide` remains as defense-in-depth for
  synthetic/direct-IR inputs.

## 9. Stateless (pure) circuits are platform-unprovable — OPEN (proven on preprod 2026-10-02)

Proven on-chain by the flip+verify campaign's R7 native lane (dossier
`lode/critical-review/midnight-onchain-r7-native-2026-10-02/`,
controller-verified incl. independent indexer re-query). The
512-unrolled `r7_dyn_until` package DEPLOYS cleanly on preprod
(contract `d5e2efe6…9106`, block 2800696, `SucceedEntirely`, VKs match
deploy/zkconfig/indexer 3-way) — but its first call can never prove:
proof-server 8.0.3 `/check` 400s deterministically with `Public
transcript input mismatch expected=None computed=Some(..)`.

**Mechanism** (source-cited to the pinned upstream): every zkir
public-input consumption (`declare_pub_input` + `pi_skip`)
cross-checks the consumed input against the preimage's
`public_transcript_inputs` (`zkir/src/ir_vm.rs:425-449`); transcript
entries arise ONLY from ledger transcript ops
(`ledger/src/construct.rs:527-541`). A circuit with no ledger
interactions produces an empty transcript, so its inputs can never
match — and outputs fail symmetrically (`Popeq`-derived). compactc
0.31.1 agrees with the platform's verdict: the equivalent pure Compact
circuit compiles to `"pure": true, "proof": false` with NO zkir/keys
emitted. Forcing keys anyway (native `zkir compile` succeeds — keygen
is pure crypto) yields artifacts the proof server rejects at `/check`:
**keygen success does not imply provability.**

**Consequences.** (a) The R7 loop families are all stateless, so no R7
on-chain call demo is possible on ANY route; a demo needs a loop
family WITH ledger effects (none exists in the corpus yet — future
work). (b) **CABOL backend soundness gap — RESOLVED 2026-10-02
(Lane A, dossier
`lode/critical-review/midnight-pure-circuit-fail-closed-2026-10-02/`,
tracked in `lode/GAPS.md`):** the backend now fails closed at compile
time — pure circuits get `ir_source_ready=false` + stable blocker,
package `pure:true/proof:false` partition, withheld candidate files,
and no runner invocation — instead of emitting exec-ready
`provableCircuits`, Ready status, and keygen-able claims à la the old
behavior. Keygen success still does not imply provability (platform
truth above is unchanged); the failure now surfaces at compile time
instead of `/check` time.

---

**Summary:** everything implementable against the pinned, stable,
existing Midnight toolchain is implemented and gated. The only true
feature hole is map membership proofs, and that hole is upstream's — the
instruction does not exist in any pinned ZKIR tree. A second
platform-class constraint is now proven (§9): stateless circuits are
unprovable by design on both routes (compactc agrees), and CABOL's
backend refuses them at compile time instead of emitting
unprovable proving artifacts (resolved 2026-10-02, Lane A —
`lode/GAPS.md`, dossier
`lode/critical-review/midnight-pure-circuit-fail-closed-2026-10-02/`).
All R7 follow-up
defects are now resolved (§8: value wires SSA-versioned; Uint arithmetic
typed with checked casts; guard-trap promoted to genuine IrSource
asserts with the Uint-add range policy pinned exact-or-abort — the R7
loop families reach IrSource Ready on the direct path); the single
remaining R7-shaped item is the upstream compactc depth wall, which
blocks ZKIR-side comparison evidence on BOTH routes symmetrically and
affects nothing exec-side (§6). The rest is release-policy decisions,
not code.
