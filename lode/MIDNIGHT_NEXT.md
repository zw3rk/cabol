# Midnight native backend and language family plan

**Updated:** 2026-10-28. CABOL’s native direct-ZKIR backend is the default.
The route is CABOL source → Midnight contract IR → execution IR plus native
ZKIR → official serialization and key generation → CABOL executor → Midnight
proving and transaction SDKs. Execution IR and native ZKIR are generated from
the same contract IR.
Compact remains a reference compiler.

CABOL, AdaBasic, PasCard, Karda and CardaLog share one checked Midnight interface,
with each language's own syntax and analysis. Boolean and approved privacy
references pass native compilation, SDK state cycles and local proofs. The
approved narrow C1 map forms also pass all five installed source/compile/package/
SDK routes and native proofs. CABOL's installed map completes the shared
local-devnet deployment/readback vertical; the latest public-Preprod map cycle
remains open. The existing Cardano CPS-to-UPLC route remains the Cardano route.

## Current pickup (2026-10-28)

Continue in
`/Users/angerman/Projects/zw3rk/cabol-midnight-native-product-pickup-20261028`,
branch `midnight/native-product-pickup-20261028`, based on preserved
`e2e446050`. The October 16 integration checkout remains clean with that handoff
as its last commit. The original CABOL checkout and Kalxas contain unrelated
user changes; they were inspected read-only and left untouched. Session mode
remains BUILD/ITERATE_FAST. No compiler/runtime behavior changed in this pickup.

The required CABOL-through-Kalxas lifecycle is still unexecuted. The qualified
offline scope below remains valid within its recorded boundaries: 205 native
call verifications, 90 ledger readbacks and 135 guarded transaction
verifications. Actual Luna rechecked all five immutable CLI wrapper/executable
digests and the native verifier/proof-server digests against the recorded
identities; the pinned runtime root and executable runner remain available.
All four public coverage-fragment hashes and all 35 source
fixture hashes match. The retained toolchain has no missing input identified by
that check. This preserves earlier actual Astra acceptances; no new proof or
senior-review result is claimed for this pickup.

Luna also reran the existing installed source-only target in the preserved
October 16 integration checkout:

```sh
MIDNIGHT_COMPILER_OUTPUT=/nix/store/zsqzmn8n410hv6x1b2x7if1vq236qi33-ocaml5.3.0-cabol-0.1.0-midnight-product \
MIDNIGHT_RUNTIME_ROOT=/nix/store/fvb2w1ihl57jvb7x5n4qx2x1xfsw4mh5-cabol-midnight-runtime-1.0.0/share/cabol/midnight \
MIDNIGHT_INSTALLED_PRIVATE_DIR=/tmp/cabol-midnight-pickup-20261028/source-check-logs \
  nix develop -c make test-midnight-product-installed-sources
```

All 35 C2–C8/frontend source checks passed. The ignored report in that checkout,
`build/midnight-product-installed-sources/results.json`, is complete for source
admission and marks proof/chain outcomes `not-requested`. Logs are outside Git
at the path above. This is not an additional proof campaign. Use a new log
directory for replay.

Actual Sol checked the current owner boundary at Kalxas `15e6a9b0a`, branch
`midnight/review-repairs-20261017`, against our probe. Receipt fields, queried
GraphQL fields and node/ledger source pins still agree; no CABOL-side schema or
pin repair was identified. The current Kalxas handoff's Honest A/N matrix
records no qualified acceptance lane. The old toolkit startup failure is no
longer the immediate explanation: funded run `43202` reached API readiness,
confinement and a passing official contract control, then the wallet facade
failed at `shielded-real-proof-and-bind` with HTTP 500,
`work-internal-error-reported`. Its underlying cause remains unproven. Reference
run `87138` failed `CAUGHT_UP_READINESS_FAILED` before READY or HTTP/WS comparison.
The diagnostic prover attempt `attempt-8d873d81701840f5bbd5438ce858fe93` is recorded
FAILED, not live. Do not retry these unchanged owner inputs from this checkout.
Some older `/private/tmp/kx26*` launchers named in the owner journal are now
absent; revalidate exact receipts and paths rather than treating historical
commands or “live” notes as current state.

The remaining owner delivery is a current, bounded local stack with both
contract and wallet-facade controls passed, an active hold and bound
node/genesis/version receipts, plus an indexed native NIGHT transfer to CABOL's
prepared public recipient. The current stack CLI still has no public funding
request/recipient option. Our public request remains at
`/Users/angerman/.local/share/cabol-midnight-native-product-20261016/kalxas-wallet-01/funding-request.json`.
Only that public JSON was checked; no wallet secrets were read and no funding
status was inferred. Keep its associated fresh wallet unchanged for pickup.

When the owner delivers that stack and funding transaction hash, run the
existing `scripts/test/midnight_kalxas_product_lifecycle.py` probe with its
explicit installed CLI/runtime, bundle/profile, hold, endpoint and fresh private
state/report arguments described below. It registers CABOL's own DUST receiver
and then drives public CLI deploy, authorized transfer, inclusion and indexed
readback, including rejection and reconnect controls. Do not accept a failed
facade control, expired hold or a counter-fixture receipt as that result.

No chain/proof service, Docker or retained Preprod stack was started. No owner
process was signaled; no push, remote transaction or master change occurred.
The last commit on this pickup branch records this handoff. The overall goal
remains incomplete pending the actual Kalxas lifecycle.

## Native product handoff (2026-10-16)

The new integration checkout is
`/Users/angerman/Projects/zw3rk/cabol-midnight-native-product-20261016`, branch
`midnight/native-product-20261016`, based on the preserved `811ad3dab` checkpoint.
The previous composition checkout keeps its handoff as its last commit. Nothing
is pushed or deployed remotely; Docker and the retained Preprod stack stay off.

The offline compiler/runtime batch is complete and accepted by actual
`gpt-6-astra`. The overall goal stays open: the disposable local Kalxas lifecycle
has not executed. The completed scope is immutable installed C2–C8 public
`compile` → `--prove` across all five languages, privately guarded C7/C8
transfers, bounded vector-element and scalar read-after-write returns, and the
two loop-wire repairs. Kalxas integration remains a required outcome.
Implementation, bounded polish and reviews are committed through `2ce1f6afa`; the last commit
adds this handoff. Session mode remains BUILD/ITERATE_FAST. Preserve the previous
checkpoint and these local commits; do not merge into master or push implicitly.

Luna authors own isolated guarded-transfer, vector and loop-wire worktrees.
Sol provides coordination/integration inspection; Astra reviews consequential
compiler/privacy changes and the final candidate. Heavy builds and proof jobs
are serialized, while independent edits and lightweight checks run concurrently.
The first shared CABOL vertical precedes frontend multiplication. Existing C1–C6
evidence and capability meanings remain valid within their recorded scope.

`scripts/test/midnight_product_installed.py` drives only immutable installed
public CLIs. Its helper derives a fresh public owner key with the official
Compact runtime and checks the existing encrypted proof evidence after the CLI
finishes. It does not construct/prove/apply transactions. Public attestations
remain opaque. Native proof verification and exact scalar outputs from actual
ledger read circuits are checked separately from package/key-generation success.
The installed public matrix passes all 35 language/capability cells: **205
native call verifications and 90 local ledger readbacks**. C6 has 13 verified
calls per language, including direct element and scalar read-after-write
returns followed by actual ledger read circuits. The installed C7/C8
adversarial matrix passes all ten cells: **135 native transaction verifications**
(five C7 runs of 11; five C8 runs of 16). Guard failures precede proof
requests and leave serialized state unchanged; swapped amount proofs are
cryptographically rejected. A valid old proof may still verify, while applying
its stale transcript to the advanced ledger refuses. These are distinct checks.
The two loop-wire failures were stale test predictions; strengthened unique-wire
and actual executor value checks plus the affected goldens pass. No emitter
change was needed for that finding.

Reports and the verbatim early Astra reviews are preserved in
[`critical-review/midnight-native-product-2026-10-16/`](critical-review/midnight-native-product-2026-10-16/).
Earlier shared verticals and the C2 baseline smoke retain their recorded scope;
they are not added to the final installed totals. The canonical coverage index,
four unmodified public-run fragments, adversarial report, immutable build
identities and final Astra acceptance are in that directory. Two public runs
halted on driver provenance-name expectations; their successful rows remain
valid and their reports remain incomplete. Focused runs supply the missing
cells. No proof output or attestation was reconstructed.
`make test-midnight-product-installed-proofs` runs the new installed proof matrix;
`make test-midnight-product-guarded-proofs` runs the installed C7/C8 adversarial
matrix. The older `test-midnight-product-installed` SDK/cleanup check keeps its
scope. Family, product OCaml and map transcript gates pass. The immutable runtime
passes 248 Node checks with no skips, plus two separate wallet adapter checks.
All 31 selected backend rows execute successfully across the main selection
and the two focused reruns after supplying the immutable SDK fixture path;
the whole 775-case backend suite was not run.

A subsequent bounded polish pass corrected stale Boolean/C1-only frontend
guidance in USAGE and DEPLOYMENT, linked the C6–C8 examples for every frontend,
and preserved source indexing idioms: CABOL/AdaBasic/PasCard use 1/2;
Karda/CardaLog use 0/1. `make test-midnight-product-installed-sources` now checks
all **35 installed C2–C8 source routes without a profile, wallet, compilation,
key generation or prover**. Its separate report is
`build/midnight-product-installed-sources/results.json`; proof and chain outcomes
remain `not-requested`. All 35 pass, and two focused driver controls pass,
including refusal of a result falsely claiming compilation or proof execution.
These source checks are not added to the native proof totals above.

The polish also fixed admission of a Kalxas `/ready` response with an unready
status, added exact owner-run schema binding and redacted setup diagnostics,
and expanded the probe's Python controls from two to **12 passing tests**.
They exercise stale/mismatched receipts, missing processes, transport failures
and refusal before secret contents or contract CLI work. Astra reproduced a
PID-file publication race in the SIGTERM test; atomic publication fixes the
fixture while preserving process-group cleanup assertions. Actual
`gpt-6-astra` accepted this bounded polish; its verbatim review is
[`astra-polish.txt`](critical-review/midnight-native-product-2026-10-16/astra-polish.txt).
Compiler/runtime source and immutable packages are unchanged, so existing proof
qualification is reused. No proof campaign or live service was restarted.

Only direct same-cell Uint64 read-after-write returns are newly admitted.
Post-write guards, captures, computed results, Boolean returns and unsafe query
ordering still refuse. C7/C8 retain public seed helpers for example setup; this
qualifies guarded numeric transfers, not token custody or production readiness.
General records, dynamic collections and vector ledger/witness/results remain
outside this milestone.

Kalxas was rechecked at **10:57 UTC**, `de80999f` on
`midnight/full-indexer-exec-20261015`. Its current handoff records successful
node/toolkit build 153, prover build 155, SDK refresh 156 plus installed-byte
verification, and reference build 161. Fresh stack 162 failed during sandboxed
toolkit genesis startup before its services started. The owner is repairing
the sandbox; a qualified live hold and indexed CABOL funding have not been
delivered. No owned-stack A0–A5/N0–N7 lifecycle is qualified in the current
handoff. Recheck its current
branch and execution evidence before integration; do not take over the owner
workstream. Its toolkit-generated disposable genesis uses ledger 8.1.3, its
worker uses 8.1.0, and the selected SDK/prover compatibility still needs actual
lifecycle evidence. A live reference hold exposes public endpoint provenance;
it deliberately retains no wallet material for CABOL to reuse.

The executable local probe is
`scripts/test/midnight_kalxas_product_lifecycle.py`. Its installed C7
`check-bundle` admission passes with the final immutable compiler/runtime;
fresh wallet preparation and interrupted child-process cleanup pass. The public
funding request includes distinct NIGHT and DUST receiver identities. The owner
genesis tool currently accepts root seeds, not external public recipients, so
its current flow cannot fund this request. The bounded fresh-client DUST
registration bootstrap is now connected before the public CLI deployment.
It validates bound genesis parameters before reading the fresh seed; derives
the prepared identities with the official SDK; selects exact owned, unspent
native NIGHT funding; signs registration through the SDK; and waits for indexed
inclusion, exact spent inputs, conserved registered replacement outputs and
spendable DUST. SDK submission returns an identifier, so the helper queries by
that identifier and records the actual indexed transaction hash. A fsynced public
attempt record precedes submission. A rerun resumes that identifier and never
blindly resubmits; a never-submitted attempt remains pending for an explicit
recovery decision. Cancellation unsubscribes observations and stops late wallet
initialization. No contract transaction is built by this helper: deployment and
calls remain separate unmodified installed public CLI processes.

Actual `gpt-6-astra` accepted this local construction at `b2025316b`; K1–K3 and
B1–B3 are closed. The verbatim acceptance is
[`astra-final-probe.txt`](critical-review/midnight-native-product-2026-10-16/astra-final-probe.txt).
`make test-midnight-kalxas-probe` passes **10 Node checks, zero skips, and 12
Python checks**, including owned child-process-group termination. The log is
`build/midnight-product-kalxas-probe-final-20261016.log` for the earlier two-test
Python scope; the expanded target and final 12-test Python run also pass after
the polish commits above. These fixture controls
do not establish live wallet sync, registration, inclusion or chain acceptance.

The exact remaining owner capability is a qualified live disposable stack and
indexed native NIGHT funding to the fresh CABOL public wallet, with a live hold,
loopback GraphQL/WebSocket/prover URLs and bound node/genesis receipts. The owner
must add or exercise a public-recipient funding path; its counter-fixture
receipt and erased genesis roots cannot stand in for CABOL funding or execution.
Do not access the owner's erased roots or existing wallet secrets.

The owned proof server was gracefully stopped at **09:16:24 UTC**; session exit
was zero and port 16304 was verified closed again at **10:57 UTC**. The final
probe tests left no owned service running. Docker and the retained Preprod
services were not started. The independent Kalxas owner's build was left alone.

### Pickup and replay

For a quick offline installed smoke check, set `MIDNIGHT_COMPILER_OUTPUT` and
`MIDNIGHT_RUNTIME_ROOT` to the immutable paths below, select a new
`MIDNIGHT_INSTALLED_PRIVATE_DIR` outside Git for logs, then run
`make test-midnight-product-installed-sources`. No profile or running service
is needed. Its source-only mode can also use the driver's repeated `--case`
and `--language` selectors. `make test-midnight-kalxas-probe` with
`MIDNIGHT_RUNTIME_OUTPUT` set to the immutable runtime package runs the 10 Node
and 12 Python offline construction checks.

Use this integration checkout, not the original checkout or master. First read
the current Kalxas handoff at
`/Users/angerman/Projects/bitgongjakso/kalxas/lode/handoff/2026-10-15-midnight-mainchain-adapter.md`
and its current branch/evidence. Do not restart historical cleanup or completed
proof campaigns. The required next result is the actual local CABOL C7 cycle:
deploy → seed → authorized transfer → inclusion → indexed ledger readback, plus
wrong-witness/unchanged-state and separate-process status/resume/reconnect
controls. It has **not** executed.

The immutable compiler is
`/nix/store/zsqzmn8n410hv6x1b2x7if1vq236qi33-ocaml5.3.0-cabol-0.1.0-midnight-product`.
The immutable runtime is
`/nix/store/fvb2w1ihl57jvb7x5n4qx2x1xfsw4mh5-cabol-midnight-runtime-1.0.0`, with
runtime root `share/cabol/midnight` and runner `bin/cabol-midnight-runtime`.
Node is v24.1.0; compact-runtime 0.16.0, compact-js 2.5.0,
midnight-js-contracts 4.0.4, wallet-sdk-facade 3.0.0 and ledger-v8 8.1.2 are
installed. ZKIR is 2.1.0 and compactc is not invoked. The official native verifier
uses source `615be91b079ed8df4026c1fd75352ea6d49de1a4`, ledger 8.0.3 and
`proof-verifying`; retain the prover checkout because the private profile pins
its binary. Exact hashes are in `build-identity.json` beside the reviews.

Private goal files remain under
`/Users/angerman/.local/share/cabol-midnight-native-product-20261016`.
The already prepared fresh wallet is `kalxas-wallet-01`; give the owner only its
**public `funding-request.json`**. Do not regenerate it after funding and do not
send wallet/witness/password files. No chain profile or funds have been claimed
for this wallet. Once the owner can supply a qualified live hold and funding,
create an explicit devnet profile using this wallet's prepared file paths,
the exact `wallet.genesisState`, loopback endpoints and pinned verifier. The
existing offline `profile.json` has no funded wallet and is not that profile.

Compile `test/midnight_family/fixtures/map_private_transfer.cabol` using the
immutable CABOL CLI and `CABOL_MIDNIGHT_MAP_READS=1`. Run the probe's read-only
`check-bundle --help`, then its `run --help` for the explicit paths. The live
command requires `--live`, `--private-dir`, new `--state-directory`,
`--command-directory` and `--report` paths outside Git, installed `--cli` and
`--runtime-runner`, `--bundle`, `--profile`, `--hold-receipt`, `--indexer-http`,
`--indexer-ws`, `--proof-url` and the actual indexed `--funding-tx-hash`.
Use bounded command/total timeouts. The report starts incomplete and records
actual compiler/prover/SDK/node/indexer identities. Preserve it on failure;
construction acceptance is not permission to report a successful chain cycle.

For offline replay only, start the retained proof server in the prover checkout
with a bound, one worker and port 16304:

```sh
timeout --kill-after=15s 3600 build/midnight-proof-server/target/debug/midnight-proof-server \
  --port 16304 --num-workers 1 --job-capacity 1 --job-timeout 240 --no-fetch-params
```

The official service binds `0.0.0.0`; clients use loopback. Set
`MIDNIGHT_COMPILER_OUTPUT` to the compiler above, `MIDNIGHT_RUNTIME_ROOT` to the
runtime's `share/cabol/midnight`, `MIDNIGHT_INSTALLED_PROFILE` to the private
offline `profile.json`, and `MIDNIGHT_INSTALLED_PRIVATE_DIR` to a new directory
outside Git. `make test-midnight-product-installed-proofs` replays all 35 public
cells. For the separate adversarial run, choose another new private directory,
set `MIDNIGHT_NATIVE_VERIFIER` to
`/Users/angerman/Projects/zw3rk/cabol-midnight-native-prover-20261015/build/midnight-proof-server/target/debug/cabol-midnight-native-verifier`,
and run `make test-midnight-product-guarded-proofs`. Preserve real HOME for public
ZKIR parameters; do not use it as a scratch directory. Stop only the newly owned
proof process after replay. The recorded passing evidence can be reused while
the relevant immutable sources and dependencies remain unchanged.

## Previous completed checkpoint handoff (2026-10-15)

The bounded offline native composition batch is complete on
`midnight/native-composition-20261015` in
`/Users/angerman/Projects/zw3rk/cabol-midnight-native-composition-20261015`.
Implementation, proof captures, fixes and final Astra review are committed
through `a687dd5128e010f60724ccaf8d5373e8f8152c56`; the last commit adds this
handoff. The original checkout/default branch and the earlier `f281527bd`
handoff branch were preserved. Nothing was pushed or deployed.

| Qualified native slice | Languages | Native verifications in canonical reports |
| --- | --- | ---: |
| C2 full-Uint64 map credit/debit | All five | 65 |
| C3 witness/hash ownership guard plus map debit | All five | 15 |
| C4 atomic transfer between two keys in one map | All five | 55 |
| C5 atomic same-key transfer between two maps | All five | 75 |
| C6 fixed two-element Uint64 public vector, static indexes, scalar state/results | CABOL | 9 |

These are 219 actual native contract verifications, including alternate-amount
proofs where applicable. A separate four-call C2 run also passes the unmodified
installed public `--prove` route with encrypted local evidence. Repeated probes
and earlier diagnostic runs are not added to the table. The native verifier
checks the actual SDK transaction and reference ledger state with the official
`proof-verifying` feature enabled. The pinned SDK WASM alone omits contract proof
checking; its strictness flag is not a substitute.

Luna authors worked in separate frontend/substrate worktrees; Sol supervised
and checked artifact preservation; Astra reviewed consequential source/runtime
semantics and genuine proof evidence. The final verbatim review is
[`astra-final.txt`](critical-review/midnight-native-composition-2026-10-15/astra-final.txt).
F1–F5 are closed. It accepts this bounded result and does not claim whole-tree or
chain readiness. Exact C2–C6 reports and build identities are in that directory.

Relevant integrated checks pass:

- `make test-midnight-family-ocaml MIDNIGHT_TEST_TIMEOUT_SECONDS=300`: all family
  checks, existing syntax/compatibility checks, 25 public C1–C5 routes and scoped
  privacy-shadow rejection probes.
- `MIDNIGHT_RUNTIME_OUTPUT=/nix/store/jc3jbjglphg7kr47mdfnd3pzc7qjn9ms-cabol-midnight-runtime-1.0.0 make test-midnight-product-node`:
  233 pass, no skips.
- `make test-midnight-map-transcripts MIDNIGHT_BUILD_TIMEOUT_SECONDS=240 MIDNIGHT_TEST_TIMEOUT_SECONDS=180`:
  four binding tests and two builder controls pass.
- The 28 selected backend map/vector/package/serializer/transcript rows pass:
  27 executed and one legacy executor test skipped because its expected
  `build/midnight-direct/executor/node_modules` directory is absent. Actual
  installed-SDK execution is covered by the native scenarios above. The exact
  selection was top-level indexes
  `152,153,154,253,254,255,257,258,259,264,276,288,323,324,327,614,615,617,618,620,621`
  from this binary's `-list-test`, passed together with repeated `-only-test`
  arguments and `-runner sequential`, under a 240-second bound.

The broad backend sweep was interrupted and is not green. The two reported
loop-wire failures were stale wire-name assertions, not generated behavior:
Lane E execution now confirms inspect-replacing returns the expected value
after assignment, and the focused duplicate-count and exec-IR golden checks
pass. The exact focused results are recorded in
[`GAPS.md`](GAPS.md#2026-10-15-midnight-loop-wire-assertions--resolved-2026-10-16).
Three affected RMW tests now pin the narrower actual rejection diagnostic while
retaining readiness-false and independent fail-closed assertions.

Docker and chain/indexer services were not started. The owned proof server was
gracefully stopped at 09:50 UTC; port 16303 was checked closed, and no Docker
backend was observed. No wallet seed or Blockfrost token was needed. Keep the
prover worktree: the private profile pins the native verifier binary there.
The immutable SDK runtime root is
`/nix/store/jc3jbjglphg7kr47mdfnd3pzc7qjn9ms-cabol-midnight-runtime-1.0.0/share/cabol/midnight`.
Private raw transactions, witnesses and logs remain outside Git under
`/Users/angerman/.local/share/cabol-midnight-native-composition-20261015`.

For another offline run, start the already built proof server from
`/Users/angerman/Projects/zw3rk/cabol-midnight-native-prover-20261015` with a bound:

```sh
timeout --kill-after=15s 1800 build/midnight-proof-server/target/debug/midnight-proof-server \
  --port 16303 --num-workers 1 --job-capacity 1 --job-timeout 240 --no-fetch-params
```

The official service binds `0.0.0.0`; these tests use its loopback endpoint.
Use the existing private `profile.json` and pinned verifier, a fresh private run
directory, and `make test-midnight-composition-family-native` for C3–C5 across
all five languages. Its Python driver supports repeated `--case`/`--language`
selectors for focused replay. C2 uses `test-midnight-composition-native`; C6 uses
`test-midnight-vector-native`. [USAGE.md](../USAGE.md) lists path variables.

Next choices remain distinct. First inspect Kalxas's current adapter and execution
evidence before selecting a public-chain provider or restarting Docker. Public
Preprod/mainnet work still needs provider/SDK qualification, wallet readiness
and an actual chain deployment/call/readback cycle. The offline compiler work
can continue independently: extend the bounded vector seam idiomatically to
other frontends, then consider broader records/collections. General vector
storage, witnesses, results, dynamic indexes, direct vector-element returns and
scalar read-after-write returns remain outside C6. Shared C3 private/public
rendered-name collisions still reject; alias expansion needs a separate naming
slice. Preserve the exact C1–C5 opt-in capability boundaries.

## Active native composition work (2026-10-15)

The user resumed implementation after the handoff below, requesting maximal
parallel work: Luna authors, Sol coordinates/supervises and Astra reviews or
handles escalations. Work is on `midnight/native-composition-20261015` in
`/Users/angerman/Projects/zw3rk/cabol-midnight-native-composition-20261015`, based
on `f281527bd`. The earlier `midnight/preprod-selfhost-20261014` branch keeps
that handoff as its last commit. Kalxas work continues independently.

The implementation sequence is: (1) genuine full-Uint64 map credit/debit with
missing-key, overflow and underflow refusal; (2) privacy/witness guards composed
with maps; (3) multiple operations/cells with atomic refusal; (4) richer bounded
records/arrays through the checked native path. Establish the shared CABOL
vertical before extending each capability across the language family.

C2 is the additive map-RMW capability; preserve the frozen C1 registry and old
capability meaning. Source admission, execution-IR lineage, native constraints,
package/runtime checks and genuine local SDK proofs must agree. A metadata flag
or a structural test alone does not establish support. Existing CABOL
ADD/SUBTRACT map forms are reused. Idiomatic C2 forms are implemented in all
four other frontends; the fixtures are `test/midnight_family/fixtures/map_accounting.*`.

C2 accounting now passes the complete native scenario in all five languages:
12 accepted state-cycle proofs plus one alternative-amount proof per frontend,
65 genuine native verifications total. Each run rejects a swapped amount proof
specifically as `InvalidProof`, checks 12 missing-key/zero-delta/range refusals
before proof generation, and rejects stale state during ledger application.
Full-width Uint64 credit/debit and zero/max readback pass. The public reports
and native build receipts are preserved in
[`critical-review/midnight-native-composition-2026-10-15/`](critical-review/midnight-native-composition-2026-10-15/).

Astra's adversarial review found that the pinned SDK ledger WASM compiles out
CONTRACT proof checking despite its strictness flag. It remains useful for SDK
execution and ledger application; that flag alone is not crypto verification.
The new native verifier enables the official ledger's `proof-verifying` Cargo
feature, uses `Real` mode, and derives the statement from the actual serialized
SDK transaction and reference ledger state. The C2 results above use this
verifier. Independent historical Rust audit calls to `vk.verify` remain valid;
those results do not depend on WASM's disabled contract-check path.

C3's shared CABOL witness/hash/guard plus map update passes checked source
preparation, official native decoding/key generation and three genuine
SDK/native proof verifications (initialize, guarded debit, read). Wrong witness,
missing authorized key before/after seed, and underflow refuse before proving;
readback is 171200. The exact report is `c3-cabol.json` in the review directory.
AdaBasic, PasCard, Karda and CardaLog also pass the same three-proof scenario
and all four refusal controls, fifteen native verifications across the family
in total. Their verbatim captures and source/package bindings are indexed by
`c3-family-runs.json`. Astra's integrated review found and verified repairs for
privacy locals shadowing public arguments in AdaBasic, PasCard and Karda.
Public C1–C5 routing now distinguishes genuine privacy from ordinary disclosed
map writes. CardaLog's explicit `local(...)` and `argument(...)` namespaces are
distinct; its shared C3 boundary still requires distinct rendered private/public
names, so general alias reuse remains outside the supported subset.
The normal public `--prove` runtime
now invokes the pinned native verifier before attestation. An unmodified
installed runtime and the integrated CLI pass the four-call C2 scenario, with
four genuine native proof verifications and encrypted local evidence. The
initial setup failure was the temporary evidence password failing the pinned
SDK's password policy; no wallet seed was used. The exact attestation and run
receipt are in the review directory above.

C4's atomic two-key transfer now passes ten accepted SDK state-cycle calls and
one alternative-amount proof in each of the five languages, fifty-five actual
native verifications total. Eight pre-proof refusals, full-width Uint64 transfer,
swapped-proof `InvalidProof`, stale-state refusal and readback pass; see the
five `c4-*.json` reports.
Source review fixed guard/write key identity binding. Astra also found an
internal preflight range-check ordering defect. Its repair is confirmed by a
real SDK query spy: the old executor made two reads and one insert before
overflow refusal; the repaired executor makes two reads and zero inserts.
The public wrapper already withheld caller context on failure, so external
state corruption was not established by that defect.

C5 two-cell transfer now passes fourteen accepted SDK state-cycle calls and
one alternative-amount proof per language, seventy-five actual native
verifications across the family. It uses the same public key across source and
target maps (`BALANCES` and `RESERVES` in CABOL); missing
source/target (including zero amounts), underflow and overflow refuse before
proving. The actual overflow query spy observes two reads and zero inserts.
Full-width transfer, both-cell readback, swapped-proof `InvalidProof` and
stale-state refusal pass; see the five `c5-*.json` reports. Its initial one-map ABI limit is
repaired only for the exact graph-derived C5 capability; standalone two-map
ABI input remains refused. Karda's stricter source declaration/selector checks
preserve every byte of its qualified packages; the independent public compile
comparison is `karda-admission-preservation.json`. CardaLog retains declarative
set semantics for exact duplicate directives, rejects distinct extra effects
and preserves call-grounded Horn facts.

C6's first bounded-data slice passes nine genuine SDK/native proofs: a fixed
two-element Uint64 public vector, either static index, scalar working values,
disclosed scalar state writes and subsequent proved reads. Values include zero
and Uint64 maximum. Eight malformed typed arguments refuse before providers;
direct generated-SDK calls reject both sparse positions and explicit undefined
at the type gate. The report is `c6-cabol.json`. The ABI explicitly binds one
length-two vector declaration, the sole argument of each vector-taking entry.
Vector ledger storage, witnesses, results, dynamic indexes and general records
remain outside this slice. A scalar read-after-write return and a direct vector
element return still hit existing native admission limits; the qualified source
returns the selected working value and proves later reads independently.

An attempted ten-lane external Muse wave failed before authors ran: its provider
rejected the requested Luna/Astra model IDs despite accepting profile names.
Use the actual available internal agents in parallel and rotate coherent batches;
do not silently substitute identities or count those failed sessions as work.
The existing ignored workflow control is `build/midnight-muse-native-composition/`.
Heavy builds remain bounded and scheduled separately from independent edits.

Docker and all Cardano/Midnight chain/indexer services remain off. A native,
source-pinned official 8.0.3 proof server and feature-enabled native verifier
are built for Apple Silicon. The owned proof service runs at localhost:16303
with a bounded lifetime and one proving worker; it does not run a chain node,
wallet or indexer. The composition proofs, relevant integrated checks and
Astra's closing review are complete; the service is now stopped. Start at the
completion handoff above for continuation paths and evidence limits.

## Prior handoff before offline composition (2026-10-15)

**User direction:** continue Kalxas work separately now. When returning to this
Midnight branch, first inspect Kalxas's then-current implementation and execution
evidence: the adapter may already be finished. Its unimplemented status recorded
on October 14 is a dated checkpoint, not a prediction about the next session.

**Resume checkout:** `/Users/angerman/Projects/zw3rk/cabol-midnight-native-integration-20261013`,
branch `midnight/preprod-selfhost-20261014`. The checkpoint before this final
handoff commit is `bbbc1c99a45f8688f661b122bee91d7b40193e25`. Use `git log -1`
for the handoff commit itself. The original `cabol` checkout remains on
`integration/corpus-idiomatic-translation-20260917` with unrelated untracked
files; preserve those files. Midnight changes have not been merged to master or
pushed. This is the existing living handoff; older execution sections retain
their own source pins and scope.

| Workstream | Completed at this checkpoint | Next pickup |
| --- | --- | --- |
| CABOL/Midnight product | R0–R4: exact 8.0.3 service, shared map seam and approved forms in all five languages, installed SDK/native proof qualification, CABOL local-devnet map cycle. R6 retains the v8/native route; R7 recovery/integration is complete. | R5: qualify a current public-Preprod provider, recovered wallet and latest installed native-map chain cycle. |
| Kalxas → Midnight adapter | Specification at `b315fe3ae0ed20fba07222daaf3b6735a8c02fb7`; independent verification, author corrections and actual GPT-6 Astra ACCEPT preserved by `764e18992`. | Check subsequent Kalxas work first. Any remaining implementation/qualification follows A0–A5 in the adapter specification below. |

**First action on return, before starting services:** inspect the Kalxas worktree,
branches, handoff and runtime evidence under
`/Users/angerman/Projects/bitgongjakso/kalxas`. The inspected source was
`ea0eed4943a4414e49eb3145165e10e709c5a7fe`; that is the spec's baseline, not a
requirement to discard later owner work. Find the implemented adapter revision,
its immutable Bean artifact tuple, supported network/history, and actually
executed A0–A5 outcomes. A reviewed specification alone is not implementation
or live-service evidence. Preserve independent repository ownership and published
artifact boundaries when adopting a newer producer tuple.

The adapter supplies Midnight's **Cardano mainchain view** through PostgreSQL;
the official Midnight node and chain/API/wallet indexer services are still
needed. If Kalxas has qualified that view, use the supported deployment and
connection recipe it supplies. Otherwise, the retained standard db-sync stack
remains an independent way to finish R5. Decide service placement from the
then-current infrastructure; avoid rebuilding work already completed in Kalxas.

**Services are deliberately off.** On October 15 the user asked to reclaim the
laptop's Docker memory: all eight Preprod containers were stopped and Docker
Desktop's VM/backend exited. Do not start them merely to read this handoff or
continue adapter/compiler work. Persistent chain/database state is retained in
`~/.local/share/cabol-midnight-preprod`. Before stopping, Cardano reported
82.55% sync, db-sync block 3751009 dated August 4, 2025, and Midnight best 0.
Those samples do not establish a usable current Preprod provider. PostgreSQL
and Cardano stopped with exit 0; db-sync exited 137, so verify its recovered
cursor and continued forward progress when resuming. The configured Docker VM
is still 16 GiB; the stop did not lower that setting.

If resuming the existing laptop stack is the chosen network path, use this
recipe from the resume checkout (not executed by this handoff):

```sh
# Read-only pickup; inspect Kalxas's own handoff/worktrees as well.
git status --short
git log -1 --oneline
git -C /Users/angerman/Projects/bitgongjakso/kalxas worktree list
git -C /Users/angerman/Projects/bitgongjakso/kalxas log -6 --oneline

# Only when resuming the retained public-Preprod network services.
docker desktop start
make midnight-preprod-up
make midnight-preprod-status
```

For the required WebSocket acknowledgement, also set
`MIDNIGHT_PREPROD_WS_NODE` to an actual Node.js 22+ executable and rerun status;
see [self-hosted stack usage](../USAGE.md#self-hosted-preprod-stack). Reuse the
private base and pinned images; preparation, a fresh database and a new wallet
are not prerequisites to resume. Require Cardano/db-sync current catch-up,
correct genesis, a positive current Midnight tip with peers, matching node/indexer
height and hash, HTTP/WebSocket checks, and current-runtime SDK compatibility.
Then sync the recovered Preprod wallet, determine actual NIGHT/DUST availability,
and complete the latest installed native-map deploy → insert → read → absent-key
refusal with unchanged state → final indexer readback. Wallet references are in
the R7 recovery note below; balances/funding remain unverified. Keep secrets,
wallet caches and raw private SDK payloads outside Git.

Reuse unchanged local evidence instead of rerunning heavyweight builds for this
handoff. The [installed family evidence](critical-review/midnight-native-integration-2026-10-14/family-map-installed-qualification.json)
records 20 native proofs plus two renamed PasCard proofs; the
[local-devnet map evidence](critical-review/midnight-native-integration-2026-10-14/native-map-devnet-qualification.json)
records three confirmed CABOL transactions and actual indexer readback.
The other four languages have installed SDK/proof qualification, not separate
chain deployments. Historical G5 public-Preprod deployments below remain valid;
the newer R5 gate is a distinct result. Full executed details are under
[remaining-work execution status](#current-remaining-work-execution-status).

The [final adapter-spec Astra verdict](critical-review/midnight-native-integration-2026-10-14/kalxas-midnight-spec-astra-review.txt)
accepts the specification only. Its initial adapter mode is a full authentic-head
frozen replay generation; check Kalxas for subsequent executed live-turnover and
fork/cache qualification. Broader map shapes, arrays, generic Data, richer language
forms, a matched MinoCrab experiment and Mainnet qualification are separate future
slices. Keep the approved v8 pins and native path unless later evidence supports
an explicit retarget decision. Mainnet transactions/deployment are outside R5.

## Established deployments and qualification

- **G4, local devnet (2026-10-01):** native, compactc-free bulletin-board
deploy, post, rejection and clear cycle. See [G4 evidence](critical-review/midnight-direct-fullcycle-2026-10-01/EVIDENCE.md)
and [captured run artifacts](critical-review/midnight-direct-fullcycle-2026-10-01/captured/).
- **G5, public preprod (2026-10-02):** native, compactc-free full cycle at
blocks 2796106, 2796110 and 2796114. See [G5 evidence](critical-review/midnight-g5-preprod-direct-2026-10-02/EVIDENCE.md),
[exact deployed source](critical-review/midnight-g5-preprod-direct-2026-10-02/captured/privacy_bulletin_board.cabol)
and [captured run artifacts](critical-review/midnight-g5-preprod-direct-2026-10-02/captured/).
The G5 source is pinned to commit `c45461eae` and SHA-256
`cf03713dd50d196aac6dfbe90e47cf662dfcdb560e4122243a1304e30fea6ac2`.
- **R7, public preprod (2026-10-02):** native 512-unrolled contract deployed
at block 2800696; its first call was rejected by the proof server. See
[R7 evidence](critical-review/midnight-onchain-r7-native-2026-10-02/EVIDENCE.md).
- **Installed-product qualification (candidate `0658ea07d`, 2026-10-04):**
the installed workflow and 42-step local-devnet cycle passed at their recorded
source and tool pins. A later installed-product preprod gate remains
incomplete: wallet sync/funding readiness was not established. These are
separate results from the earlier G5 native deployment. See [product status](MIDNIGHT-PRODUCT-WORKFLOW-STATUS.json)
and [remaining-gates record](midnight-product-work-orders/H-remaining-gates-current.json).

## Current implementation boundaries

| Area | Implemented today | Remaining work |
| --- | --- | --- |
| CABOL native product | Direct scalar and exact opt-in C1 map compilation, native serialization/keys, installed package/runtime, deploy/call/read/status workflow and local-devnet map cycle; historical G4/G5 cycles above | Latest installed-map public-Preprod readiness and cycle; broader map shapes |
| Map emission and replay | Full layout/encoding checks, independent upstream VM replay, both exact C1 audit circuits proved against captured SDK final statements, and five installed ordinary C1 native SDK routes | Wider map shapes; public-Preprod map qualification |
| AdaBasic and PasCard | Approved Boolean/privacy source routes and exact C1 map syntax; installed map source/compile/package/SDK qualification and native proofs; existing Cardano routes | Broader scalar types/map shapes; separate chain deployments beyond the shared CABOL vertical |
| Karda | Approved q-style Boolean/privacy actions and exact C1 map forms; installed native SDK map qualification and proofs; existing Cardano routes | Arrays and broader map shapes; separate chain deployment |
| CardaLog | Approved ground Boolean/privacy relations, set deduplication, ordered writes and exact C1 map forms; installed native SDK map qualification and proofs | Broader finite rules/map shapes; separate chain deployment; existing checked-but-unlowered Cardano forms |

The October investigation disproved the supposed upstream `membershipProof`
and `selectedValueMembershipBinding` fields. Map reads use public transcript
operations and verify-mode ledger replay. The [determination](critical-review/midnight-membership-reverse-eng-2026-10-04/DETERMINATION.md),
[preserved captures](critical-review/midnight-membership-reverse-eng-2026-10-04/captured/)
and [existing work order](critical-review/midnight-membership-reverse-eng-2026-10-04/WO-MAP-EMISSION-E1-E6.md)
retain the technical contract. Their earlier provider and per-lane ceremony
instructions are superseded by the current repository Build/Harden policy.

The following two observations were the pre-N0/N1 baseline; later N4/R0–R7
execution below records their implemented outcomes:

- `map_read_js/replay.valid.json` and M3 positive/mismatch/wide replay tests
  already exist. They validate replay and adapter behavior. Extend them into
  real proof and verify-mode coverage rather than treating M4 as starting empty.
  Its asymmetric fixture key does not replace a pinned upstream gather capture.
- The Rust adapter remains version 0.7.0. Its frozen v1 path enrolls only
  the certified `PURE-HASH-COMMITMENT/commit` boundary; the new C1 v2 map
  boundary is additive and separate. The frozen v1 strict request type lacks
  `transcriptOps`, rejects ledger snapshots and witnesses, and checks fixed
  artifact digests. E4 requires request/profile and boundary validation work
  as well as transcript serialization. Adding fields to `ProofPreimage` alone
  cannot complete it.

## First implementation batch: N0/N1

Work is isolated on `midnight/native-zkir-next`; `master` and the shared
`integration/corpus-idiomatic-translation-20260917` checkout are unchanged.
The controller authors replay binding on `midnight/n0-n1-binding-20261013`.
Two gpt-6-luna lanes own toolchain/test-driver work
(`midnight/n0-n1-toolchain-20261013`) and captures/language proposals
(`midnight/n1-builder-controls-20261013`,
`midnight/n0-n1-language-design-20261013`). Concurrent authors use distinct
worktrees. Cargo/Dune jobs are serialized with explicit bounds and one build
job. gpt-6-astra independently reviewed N0, N1 and F0; all three received
ACCEPT for their stated scope after the authors addressed findings.

N0 adds the dedicated `midnight-proof-adapter` Nix shell with Rust 1.95.0 and
a pinned rust-overlay. Existing Rust sources and Cargo.lock are unchanged.
`MIDNIGHT_PROOF_ADAPTER_TIMEOUT_SECONDS=1200 make test-midnight-proof-adapter`
passed four library tests and one CLI test on aarch64-darwin. The shell
evaluates for all four declared platforms; the other platforms were not built.
This is adapter build/test evidence, not a new proof result.

The freshly built public CLI accepted the scalar bulletin-board source and
refused read-only, insert/read, insert-only and raw-Data map sources at admission
with `MIDNIGHT-PRODUCT-INPUT` (exit 2), before tool/key generation. Exact
commands, output and compiler hash are in the
[nine-case baseline](critical-review/midnight-membership-reverse-eng-2026-10-04/captured/native-public-baseline-2026-10-13.json).
`Direct_executor_template.validate` currently admits scalar descriptors/steps;
legacy native candidate readiness alone does not establish public map support.

N1 derives each expected map cell from the full live ABI ledger declaration
order, including unused scalar/map declarations. Supplied transcripts with
missing, ambiguous or wrong cell bindings fail. Existing absent-transcript
behavior remains compatible and does not promote map proofs.
The replay encoder now uses little-endian leaves with trailing-zero trimming,
alignment count followed by all tags then payload fields, Stack key -1 modulo
the selected field, and the pushed Cell tag. Empty Map is a distinct StateValue;
the flat Cell helper now refuses to fabricate map initialization. The native
emitter and its actual constructor path were not changed by that correction.

Builder controls also found and fixed a separate defect: the selected map value
was always generated as `10`, ignoring the requested integer. Generated values
now retain the requested multi-byte or full Uint64 magnitude. Tests compare
whole public transcripts with real asymmetric Compact gathers and all twelve
[pinned upstream Rust aligned-value vectors](critical-review/midnight-membership-reverse-eng-2026-10-04/captured/upstream-aligned-2026-10-13/).
The Rust oracle calls upstream `AlignedValue::field_vec` directly. Its preserved
full-operation oracle source is explicitly uncompiled/unexecuted. Compact
runtime 0.16.0 / ledger-v8 8.1.2 captures do not by themselves prove bit-for-bit
identity with upstream Git revision b355195.

Validation commands for this batch:

- `make test-midnight-map-transcripts`: four binding tests and two builder
  tests, including cell/layout, key/claim/shape, wide-value overflow/mismatch,
  exact captured transcripts and the twelve independent encoding vectors.
- `make test-midnight-product-ocaml`: offline CLI, ABI, toolchain, lifecycle
  and package checks. This gate uses controlled offline tools, not new network
  deployment/proof qualification.
- `_build/default/test/test_midnight.exe -runner sequential` with selectors
  `Midnight backend:618`, `:619`, `:6`, `:13`, `:151`, `:253`, `:254`,
  `:256`, `:257`, `:258`, `:286`, `:288`, `:290`, `:310`, `:311`, `:312`,
  `:313`: the affected legacy transcript, replay and map-lowering cases.
  All 37 selected cases passed (736 other cases skipped). Each selector uses
  the full `Midnight backend:<index>` prefix.
  Use `/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s
  240` and build with bounded `dune -j1` first. Unselected tests are skipped;
  this is not a whole-suite qualification.

F0's complete source proposals below passed gpt-6-astra review. The user
approved all four public syntax proposals on 2026-10-13. The narrow Boolean
implementations are now verified below; the wider language and map milestones
remain bounded follow-up work.

## Second implementation batch: checked scalar family

The integrated candidate is assembled on `midnight/f1-checked-service-20261013`
and consolidated into `midnight/native-zkir-next`, outside `master`. Separate
Luna worktrees authored CABOL adaptation, AdaBasic/PasCard syntax, the shared
CLI, Karda, CardaLog, proof-server bootstrap, the upstream operation capture,
and installed API fixtures. gpt-6-astra independently reviewed the shared
boundary, each language admission, captures and consequential fixes; source
acceptance is recorded at `c01a7be43`, and operation-oracle acceptance at
`48789956c`. Authors retained ownership through fixes. Heavy builds were bounded
and serialized; independent edits and reviews continued concurrently.

The actual path is each frontend's own located parser/checker → immutable
[`Checked_input`](../src/midnight/checked_input.mli) →
[`Product_service`](../src/midnight/product_service.mli) → native serialization,
key generation and atomic bundle publication. Frontends do not manufacture
CABOL ASTs or legacy expression strings. The private bridge keeps declaration
IDs and original expression spans in ABI provenance. CABOL retains its wider
checked compatibility route; the four family routes have no legacy fallback.
Source/CLI target selection precedes Cardano elaboration.

The reference programs in [the canonical fixtures](../test/midnight_family/fixtures/)
all check and compile through their public commands. CABOL's Boolean reference
also passes through this seam. The
[captured native validation](critical-review/midnight-membership-reverse-eng-2026-10-04/captured/boolean-family-2026-10-13.json)
records all five source hashes, bundle digests, the four-step SDK state cycle
(reject unchanged false, write true, reject unchanged true, write false), and
two strict ledger-verified native proofs per frontend. An additional authentic
CABOL source with two separate repeated-state guards produces a verified proof.
Thirty-two production-executor SDK cases cover Boolean NOT/AND/OR, literal
comparisons, both reject-arm orientations and repeated state reads.

These checks use source `b3551952593f44e82308ca4802bfb849453ea199`, ZKIR 2.1.0,
Compact runtime 0.16.0 and ledger-v8 8.1.2. The native proof server built from
that source reports **8.1.0**. This establishes local compatibility with that
server; the profile's **8.0.3** service pin is unchanged and remains unqualified
by this run. The dry ledger verifies contract/native proofs and limits, with
balancing/signatures disabled for isolated setup. No wallet funding, signing,
chain submission or new testnet deployment was requested or performed.

Authentic checks found and fixed omitted/LOW-VALUES Boolean defaults, greedy
legacy unary parsing, parenthesized Boolean literal admission, eager validation
of both initializer operands, PasCard EOF/column diagnostics, CardaLog identifier
and set semantics, and contextual `ledger` selector collisions. Pure expressions
with repeated references read the live public cell into a fresh generated local
immediately before evaluation. The local has no constant initializer; a real
assignment dominates every use. Original source provenance remains separate
from marked synthetic lowering metadata. Duplicate execution-wire names are
safe and collision-free. Existing shared-ledger validation is unchanged.
Reads after a public write still refuse with `query-order-interleaved`; this
batch does not promote that capability.

Relevant validation:

- `nix develop -c make test-midnight-family-ocaml`: typed admission, located
  rejection/target controls, failed-profile output preservation, and all four
  existing Cardano source checks passed.
- `nix develop -c make test-midnight-product-ocaml`: existing offline CLI,
  scalar ABI, toolchain, deadline/cleanup, lifecycle and package checks passed.
- `dune runtest -j 1 test/midnight_product/boolean`: typed Boolean constant and
  executor consistency checks passed.
- `dune build -j 1 @install`: integrated compiler/libraries built. Exact installed
  API inventories admit only the new Midnight modules/aliases; existing interface
  and source-truth assertions remain pinned. Installed CardaLog (2), AdaBasic (34),
  PasCard route/API (22 + 3) and Karda (2) tests passed with the installed stub
  directory and public CLI fixtures configured.
- `scripts/test/midnight_family_native.py`: five authentic public native builds,
  SDK state cycles and ten strict ledger-verified reference proofs passed.

The new `test-midnight-family-native` Make target requires an explicit profile,
installed runtime root, configured native tools and a running proof server. Its
report distinguishes local proof evidence from deployed-service qualification.
See [USAGE](../USAGE.md) for commands. Keys, passwords, private preimages and
encrypted proof databases remain outside committed evidence.

The [executed upstream operation oracle](critical-review/midnight-membership-reverse-eng-2026-10-04/captured/upstream-aligned-2026-10-13/)
now calls upstream `Op<ResultModeVerify, InMemoryDB>::field_vec` for ten operations,
including distinct empty Cell `[0x10, 0x1, 0x0]` and empty Map `[0x10, 0x2]`.
Its exact Rust source, graph, command and hashes are retained. The original
unexecuted draft/provenance remain verbatim historical evidence. This is field
encoding evidence, not VM execution, map proof/preimage parity or public admission.

N2 enrolled an explicit map request/profile and boundary in the Rust adapter
while preserving the frozen certified commit boundary. The actual C1 transcript
and preimage were compared with pinned upstream operations and verify-mode replay.
N3 completed native emission, SDK capture/proof verification and replay checks.
N4 now admits only the exact opt-in C1 product shape described below. Wider
scalar types and family maps follow separate increments; Minocrab/Minokawa
ledger-v9 remains a later retarget/comparison lane.

Consolidation completed at merge `47f09d35d`. Its tree exactly matches the
qualified author candidate; the merge introduced no executable changes.
Twelve completed task worktrees were removed after clean-status checks, with
their branch tips retained. Four task checkouts remain: the canonical
`midnight/native-zkir-next` integration, the qualified checked-service checkout
with native build artifacts, the pinned proof-server checkout/graph for N2, and
the frozen-boundary adapter toolchain checkout. The owned proof server is stopped.
`master` remains at `28c6b5421d066f9419ed4e34abd4227421991e1c`; unrelated worktrees
and shared-checkout edits were preserved. Nothing was pushed or deployed.

## Active Muse execution workflow (2026-10-14)

The user authorized creating and driving this workflow on 2026-10-14.
`scripts/midnight/workflow_lanes.py` prepares thirteen concrete lane briefs;
`scripts/midnight/workflow.py` creates isolated named branches/worktrees,
runs bounded Muse sessions, retains per-run logs/status, and serializes heavy
commands. Run configuration and public reports remain under ignored `build/`;
raw private request captures stay in mode-600 files outside every checkout.
The canonical integration branch remains `midnight/native-zkir-next`.

Muse's configured `muse-spark-1.3-contributor` passed a real model preflight.
Its API refused the `gpt-6-luna` model name; actual native gpt-6-luna authors
the driver/mechanical work and native gpt-6-astra supplies independent reviews.
These identities are distinct, not substituted reviewer labels.

| Lane | Exclusive outcome |
| --- | --- |
| m1-audit | Strict new Rust map request/enrollment/check/prove/verify; frozen v1 unchanged |
| m2-transcript | OCaml replay/public preimage metadata and full layout binding |
| m3-oracle | Independent pinned upstream VM execution/replay and negative controls |
| m4-native | Native map execution/ZKIR emission and state sequencing |
| m5-sdk | Workspace-private map validator/runtime qualification and actual SDK request capture |
| m6-admission | Fail-closed admission/promotion design and bypass controls; public enablement waits for N3 |
| p1-privacy | Separate checked privacy input, existing-syntax CABOL adapter and authentic reference |
| f-adabasic, f-pascard, f-karda, f-cardalog | Four complete privacy proposals, then adapters after reference and syntax agreement |
| t1-profile | Exact 8.0.3 service identity/qualification, separate from 8.1.0 compatibility |
| x1-negatives | Independent malformed request/artifact/state/cell/path/order tests |

Branches use `midnight/workflow-<lane>-20261014`; writers have distinct
`cabol-midnight-<lane>-20261014` worktrees. Root owns shared Dune/Make,
dependency locks, schemas/digests and serial integration. Authors keep ownership
through fixes. Luna documentation/fixture work and one or two Astra reviews
activate as concrete results become available. Sixteen roles is a staffing
ceiling, not a measured provider or host capacity. Completed short briefs do
not stay running as idle workers.

Astra's initial interface review selected two bounded internal contracts:

- Preserve Rust `prove-and-verify` v1. Enroll a separate exact C1 native map
  boundary (`Bytes<32>` key, `Uint<64>` value) in a code-owned registry with
  actual source/layout/artifact identities. Requests cannot self-enroll.
  Capture the SDK's exact private `/check` request and decode the pinned
  upstream tagged `(ProofPreimageVersioned, Option<WrappedIr>)`, admitting
  enrolled V2 only. Bind public operations/results to replay and independent
  upstream VM execution. Do not reconstruct commitment-specific randomness.
- Add a separate checked privacy input alongside Boolean input. Preserve the
  Boolean one-cell/one-write laws; model the bulletin board's three public
  cells, witness callback, bytes, hash, explicit disclosure and ordered writes.
  Hashing does not remove witness taint. Rejecting private guards remain
  distinct from private control enclosing public effects. No new post-write
  reads are needed for this reference.

N3 uses an explicitly named workspace-private audit artifact/entry point;
ordinary product map refusal remains until N4. Proof-server logs stay at INFO
because the pinned upstream DEBUG path prints private request bytes.

Each Muse run has a wall-clock and model-step bound. All Cargo, Dune, key/proof
generation and substantial proof matrices use the single shared `heavy` lock,
one build job and bounded commands. Independent edits, reads and review continue.
Run focused checks while authoring; run broad relevant gates once on the
integrated promotion candidate. Actual results and blockers are recorded here
as they land. The user approved all four complete privacy proposals on
2026-10-14; their syntax agreement is complete.

### Executed results and remaining work (2026-10-14)

- The authentic MAP-READ-JS source passes parsing, validation, lowering,
  structural audit and native serialization. Both native circuits have real
  ZKIR-generated keys in the ignored audit bundle. This is artifact evidence.
- The integrated transcript/negative checks pass 45 OCaml cases. Eight
  initial public/internal admission controls passed with the map flag off,
  on, and malformed while public admission was still closed. The later N4
  policy and its 24 focused compiler/package controls supersede that baseline.
- The pinned SDK executes six map runtime cases: empty-map initialization,
  insert/read, repeated distinct inserts, absence in empty/nonempty state,
  and wide/asymmetric values with overflow/width rejection. Actual captured
  native read controls now reject changed claims, keys, target state and
  absent state. Product multicell admission remains outside the C1 audit.
- The independent upstream VM executes twelve cases, including exact
  semantic rejection variants and measured/tiny gas controls. Four checker
  regression probes pass. Actual gpt-6-astra accepted the executed capture
  and provenance; this does not establish native proof or preimage parity.
- Both exact C1 circuits (`insert_and_read` and `read_balance`) now pass real
  SDK capture/proof/strict local ledger verification and independent native
  Rust check/replay/prove/key verification. The read uses asymmetric value
  `171205`. The code-owned registry binds all eight source/layout/artifact
  identities. Seventy-two Rust tests and twelve live request/artifact/state
  rejection controls pass. Astra accepted the narrow insert audit claim.
  A pinned typed payload probe confirms the SDK applies a different final
  transaction binding than the original `/check` preimage. The additive
  `prove-map-sdk-and-verify` command now pairs the original check/prove
  preimages, applies the actual upstream binding override, and verifies both
  native and captured SDK proofs against the native prover’s authoritative
  public inputs. Eight live negative controls and all eighty Rust tests pass.
  Actual gpt-6-astra accepted the source and executed narrow parity evidence.
  [Public SDK-bound evidence](critical-review/midnight-native-integration-2026-10-14/map-sdk-bound-evidence.json)
  contains capture hashes and verdicts; raw payloads remain outside Git.
  Neither audit enrollment enables ordinary product map admission by itself.
  The separate ordinary path is described under N4: it checks an exact opt-in
  capability derived from the package ABI/exec before contacting SDK providers.
- Fifteen proof-service harness controls pass offline. An actual endpoint
  probe observes 8.1.0 against profile 8.0.3 and records mismatch-unqualified.
  Matching a caller-supplied version never qualifies the service.
- All five privacy references pass public source checking and native
  compilation, the real SDK state cycle, and two locally verified proofs each.
  Every SDK cycle has two accepted calls, three declared contract refusals,
  three fresh witness invocations and unchanged state on refusal. Astra
  accepted the shared privacy, dispatch, scoped-name, byte-codec and frontend
  corrections. The integrated family offline gate and eighteen native byte
  value/width checks pass. A broader product check exposed a no-ledger pure
  CABOL compatibility-selection regression; the repair and remaining product
  OCaml, Node, schema, metrics, acceptance-driver and walkthrough gates pass.
  [Executed public evidence](critical-review/midnight-native-integration-2026-10-14/privacy-family-native-results.json)
  records the ten proofs separately from chain submission and service identity.
- N4's ordinary opt-in CABOL package completes source checking, compilation,
  package/descriptor validation, two native SDK proofs, empty-map reading,
  unchanged-state absent-key rejection and public readback of `171205`.
  Eight refusal controls are recorded in the
  [public C1 evidence](critical-review/midnight-native-integration-2026-10-14/c1-public-qualification.json).
  All installed runtime module bytes match the reviewed source. The pinned SDK
  rejection test passes without skips; integrated Node, schema, metrics,
  acceptance-driver and walkthrough gates pass. The failure-inventory check
  passes its selected case (772 other cases are deselected, not passes).
  [GPT-6 Astra's final scoped review](critical-review/midnight-native-integration-2026-10-14/n4-final-astra-review.txt)
  accepts the present-read-only, preparation-only rejection classifier.

Twenty completed worktrees from this workflow have been retired after clean
status checks; their branch tips remain. Seven task checkouts remain: the
canonical integration, checked-service, toolchain and proof-server checkouts,
the warm native-adapter build in `m1-audit`, and the Karda/CardaLog author
checkouts with uncommitted integration-support changes. Those dirty checkouts
are preserved. The owned local proof server is stopped. `master` remains at
`28c6b5421d066f9419ed4e34abd4227421991e1c`; nothing was pushed or deployed.

## Remaining completion workflow (2026-10-14)

The user requested that the remaining items, including this handoff, be driven
to completion. Start from `8354255e3` on `midnight/remaining-native-20261014`.
The prior integration branch and `master` stay intact while authors work in
isolated branches. This continues the implemented native v8 route; it does not
reopen its historical G4/G5 claims or the approved Boolean/privacy syntax.

| Work | Concrete outcome | Depends on | Concurrent ownership |
| --- | --- | --- | --- |
| R0 exact service | Official 8.0.3 source/image identity, actual `/version`, then authentic native proof verification under the full recorded toolchain | Source identity before proof; independent of frontend editing | Luna owns release bootstrap/identity harness; root owns bounded service and proofs |
| R1 typed maps | Immutable frontend-neutral checked map input and one private lowering into the existing native lifecycle; authentic CABOL C1 vertical and original spans | Existing qualified C1 semantics | Luna owns map input/lowering/CABOL adapter; root owns Product_service, Dune and shared CLI registration |
| R2 family forms | Complete AdaBasic, PasCard, Karda and CardaLog map examples reviewed by Astra and agreed with the user; then four native parsers/checkers | Proposal work parallel with R1; implementation after agreement and the shared vertical | Four Muse proposal lanes, then four isolated frontend author lanes |
| R3 family qualification | Five actual public source/compile/package/SDK routes, two native proofs per reference, complete readback, unchanged-state empty/nonempty absent-key refusal and width/overflow controls | R1/R2; exact-pin proof claim also requires R0 | Muse owns a generalized private-safe driver; root runs proofs serially |
| R4 installed/local devnet | Current-source installed CLI/runtime identity, relevant offline/SDK/replay/compatibility checks, then actual native map deploy/insert/read/refusal/readback on local devnet | Integrated R1–R3 and available pinned devnet services | Muse traces existing install/devnet recipes; root builds, qualifies and submits locally |
| R5 preprod | Existing test-wallet readiness/funding established, current-source prerequisites matched, then a bounded native map cycle and indexer readback | R4; exact profile, existing test wallet and test-network scope established before submission | Muse performs read-only readiness tracing; root prepares and drives the concrete testnet cycle |
| R6 version comparison | Pinned Minocrab/Minokawa ledger-v9/ZKIR3 comparison, explicit compatibility findings and a retarget decision | Independent; never delays v8/family completion | Muse owns bounded primary-source research and executable comparison recipe |
| R7 integration/recovery | Recover any missing meaningful author work, preserve unknown dirty changes, integrate serially, update this handoff and USAGE, retire only clean worktrees with retained branches | Authors keep their fixes; one integrated review/check batch | Muse reads dirty-work provenance; root owns integration and retirement |

The exact service release is available from the official `ledger-8.0.3` tag,
commit `615be91b079ed8df4026c1fd75352ea6d49de1a4`, whose Cargo.lock SHA-256 is
`48ea101a9e7e7b1f4733d642eb2caaae0be0b80bd5e470c1f3e466357643fba2`.
Its proof-server workspace version is 8.0.3 and ZKIR crate is 2.1.0.
The [official release](https://github.com/midnightntwrk/midnight-ledger/releases/tag/ledger-8.0.3)
and [SDK compatibility matrix](https://github.com/midnightntwrk/midnight-sdk/blob/main/COMPATIBILITY.md)
also identify `midnightntwrk/proof-server:8.0.3`. These are available identities,
not executed compatibility evidence. Compiler/serializer revision b355195
remains independent of the selected service release; neither a caller version
nor the old 8.1.0 source build qualifies this service.

R1–R3 retain the exact C1 scope: one initially empty public map, Bytes32 keys,
full unsigned64 values, public positional inputs, an explicit disclosed
same-key insert/read or a read-only lookup, and a Uint64 result. The shared
checker and package/runtime capability gates reject witnesses, private values,
branches, extra queries, raw Data and multiple cells before provider work.
Names link declarations; fixture names and circuit counts never confer
eligibility. Family adapters use the typed checked seam, with original source
spans, rather than manufacturing CABOL AST or native expression strings.
The audit registry remains its separate exact artifact enrollment.

The first wave has nine concurrent Muse lanes: four source proposals,
generalized SDK qualification, network readiness, installed-family recipe,
dirty-work recovery and version comparison. Luna runs the shared map seam and
exact service work in two additional isolated worktrees. Actual GPT-6 Astra
reviews the concrete plan and consequential map/service/frontend changes.
After the shared vertical and source agreement, the four design lanes become
four frontend author lanes; independent source work continues while proofs
are serialized. No middle-manager or per-commit whole-tree review is added.

Create a fresh workflow using the existing driver:

```bash
python3 scripts/midnight/workflow_lanes.py --phase remaining \
  --stamp 20261014-remaining \
  --control-dir build/midnight-remaining-workflow-20261014 --base HEAD
python3 scripts/midnight/workflow.py prepare \
  --control-dir build/midnight-remaining-workflow-20261014
python3 scripts/midnight/workflow.py run \
  --control-dir build/midnight-remaining-workflow-20261014 --workers 9
```

All heavyweight actions use this workflow's one absolute `heavy` lock, bounded
wall time, one Cargo/Dune job and sequential OUnit. Use clean environments and
the existing OCaml environment wrapper; never dump inherited environment.
Private profiles, wallet material, witness values, preimages and raw SDK errors
stay outside Git in 0700 directories with 0600 files. Public evidence records
observed identities, semantic outcomes and actual commands separately from
compilation readiness. Owned services have explicit lifetimes and cleanup.

Before a preprod submission, make the network/profile/test-wallet and the
deploy/insert/read/absent-reject/readback sequence concrete. Use existing test
funds and preserve all historical source pins. The current request authorizes
driving the remaining workflow; if a genuinely missing spending or wallet
decision remains after read-only readiness, ask once on that concrete action
while independent compiler work continues. Mainnet is outside this workflow.

Broader arithmetic, dynamic arrays, generic Data, member syntax, richer finite
rules and performance optimization are subsequent capability slices, not
implicit prerequisites for finishing this native/family-map milestone.
R6 ends with a measured or explicitly unexecuted compatibility determination;
it does not automatically rewrite the deployed v8 route. A setup failure,
unfunded wallet or missing service is an unresolved prerequisite, never a
semantic refusal or completed deployment.

### Current remaining-work execution status

R0 has now executed two authentic CABOL C1 proofs against the official 8.0.3
image and observed binary, recorded in
[exact-service-803-c1-qualification.json](critical-review/midnight-native-integration-2026-10-14/exact-service-803-c1-qualification.json).
That evidence binds the original compiler candidate f43f9458ef; the integrated
family candidate is a separate qualification. The original 8.1.0 compatibility
record remains unchanged.

R1/R2 are integrated and checked: the immutable map seam, CABOL production
dispatch and all four approved language implementations received actual GPT-6
Astra source acceptance after their author fixes. The combined
`nix develop -c make test-midnight-family-ocaml` gate passed, including map,
Boolean/privacy and Cardano refusal controls. Five-CLI cold installation first
exposed a private PasCard CMI dependency. Its explicit private dependency and
preprocessing fix passed the small clean reproducer and the full cold Nix
build. The installed compiler output is
`/nix/store/a91wa7hmxa631gl340ffz9wm0n9yipra-ocaml5.3.0-cabol-0.1.0-midnight-product`,
from the compiler fileset at `afd6a0a1a`; later changes affect drivers/docs,
not those compiler bytes. Runtime output remains
`/nix/store/7qpicky4q5zw3a2zy1wpv08jxgrzky1k-cabol-midnight-runtime-1.0.0`.

R3 passed through all five actual installed source/compile/package/SDK routes.
Each reference produced four strictly verified native proofs: insert/read of
`171205`, then insert/read of maximum Uint64. Both empty/nonempty missing-key
refusals preserve state; exact width, overflow and flag-off controls pass.
A renamed PasCard source independently produced two verified proofs, with
its own declared entry/cell names. The
[installed family map evidence](critical-review/midnight-native-integration-2026-10-14/family-map-installed-qualification.json)
records the 20 family proofs and two renamed-source proofs against observed
official 8.0.3 service identity. These local SDK proofs submit no chain
transactions and do not enroll new artifacts into the frozen audit registry.

R4 passed the installed and local-chain routes. All five immutable installed
CLIs execute their actual identity probe and Boolean source check; CABOL uses
its supported `--help`, while the four family CLIs use `version`. The actual
probe ran ten CLI invocations; its 29 focused controls pass. Existing installed
compatibility gates passed 11 runtime tests, 12 offline steps, six SDK
composition tests with zero skips, and 18 replay steps with three real proofs.
The initial replay setup failure came from an ephemeral password that did
not satisfy the pinned SDK policy, before providers or circuits ran. A fresh
compliant private password/profile and fresh state restore the expected
vacant rejection (exit 5); durable wallet profiles remain untouched. The
[installed compatibility evidence](critical-review/midnight-native-integration-2026-10-14/installed-compatibility-qualification.json)
keeps these existing board/scalar routes separate from native family maps.

The installed native CABOL map then completed the ordinary local-devnet
deploy/insert/read-only-call cycle: three distinct confirmed transactions at
blocks 61, 67, and 72, with idempotent transaction status/resume observations.
Actual indexer reads establish the empty map, `171205` after insertion,
unchanged state after empty/nonempty absent-key refusal, and final readback.
Narrow keys and overflow fail INPUT without creating an operation. The
[native map devnet evidence](critical-review/midnight-native-integration-2026-10-14/native-map-devnet-qualification.json)
binds the installed CLI, runtime, package, actual indexer response and owned
node/indexer/proof-service identities. This is one shared native CABOL chain
vertical; the other four frontends have installed native SDK qualification,
not four additional chain deployments. Chain-driver controls pass 10/10.

Both wallets survived outside Git under the existing durable product directory.
The recovered preprod SDK-derived NIGHT address matches G5. Its saved state
cache is empty; current balances remain unknown. The old indexer returns
HTTP 410: Midnight retired its hosted preprod endpoints on October 9, 2026.
The replacement Blockfrost endpoints require a Midnight Preprod project token,
which was absent from the scoped saved profiles/credential locations. The
runtime already supports token-file query references. A separate preprod
node/indexer is an alternative; the local Docker indexer has devnet data only.
See the [official network guide](https://docs.midnight.network/guides/networks-and-environments).

The current devnet readiness helper completed all three SDK sync streams and
observed positive shielded/unshielded NIGHT and spendable DUST, with five DUST
coins. It records the SDK coin public key as hex and the separate NIGHT
address through `MidnightBech32m.asString()`. Its 13 focused controls pass.
No funding/registration transaction was needed. Private profiles, wallet
material and raw SDK output remain outside Git. The owned local services have
bounded lifetimes; private chain data and transaction journals survive cleanup.

R5 now uses the user's chosen self-hosted public Preprod stack. No Blockfrost
token is required by its three core indexer services; the SPO component is
omitted. The earlier local Docker indexer followed devnet only. The user proposed
NightForge; actual bounded, read-only HTTP queries of its Preprod API returned
block 951464 dated May 26, 2026, and `/api/network` still names the retired
`wss://rpc.preprod.midnight.network` endpoint and ledger 7. Its published API
documents REST explorer routes, not a current NightForge-hosted RPC and
GraphQL indexer pair. The
[provider readiness receipt](critical-review/midnight-native-integration-2026-10-14/preprod-provider-readiness.json)
records the actual responses and limits; no wallet material/viewing keys were
sent and no wallet sync or submission was attempted there. Separate supported
NightForge endpoints, if available, need their own verification. R5 requires
a working Preprod provider: Blockfrost credentials, an independently synced
node/indexer, or another compatible RPC/GraphQL pair. Do not silently switch
to Preview or reuse local balances as Preprod funds. Current Preprod balances
and a new map deployment remain unverified.

The persistent stack is implemented on `midnight/preprod-selfhost-20261014`,
outside master. Actual Luna authored the mainchain preparation and Make/usage
commands in an isolated worktree; actual Astra's scoped
[source acceptance](critical-review/midnight-native-integration-2026-10-14/preprod-selfhost-source-astra-review.txt)
is preserved verbatim. The
[startup receipt](critical-review/midnight-native-integration-2026-10-14/preprod-selfhost-startup.json)
binds the manager source, image pins and actual service observations. It is
startup evidence, not current-chain or deployment qualification.

The October 14 startup ran all eight services: Cardano node 11.1.3,
db-sync 13.7.2.1, PostgreSQL 17, Midnight node 1.0.400, NATS 2.12.3 and the
three indexer 4.3.800-rc.1 services.
The indexer is the security release candidate on the v8 maintenance line;
db-sync uses amd64 emulation on this arm64 host. The official node image's
Preprod specification is retained, and archive state/block pruning is disabled
from first startup. Image digests and official Cardano JSON provenance are
recorded in the private preparation and public startup receipt. No mainchain
follower validation is mocked or disabled.

The first PostgreSQL init failed on ownership of the macOS bind root, then
restart skipped application database creation. The partial cluster was fully
backed up while stopped, repaired in place, and moved intact into its persistent
`pgdata` subdirectory. Correct-password TCP SQL passes; wrong-password TCP SQL
rejects with exit 2. Both application databases survive restart. Fresh init now
requires SCRAM on TCP, and health executes a real authenticated database query.
NATS's shell-less image uses its actual server binary with a private auth file
and explicit storage limits. RPC's forwarded host initially returned 403;
Safe RPC with unrestricted CORS and loopback-only publication now passes HTTP
and WebSocket genesis reads. The nine focused Python controls pass; repeated
preparation validates Compose without rotating secrets or replacing edits.

The captured sample has Cardano at 2.25% sync, db-sync block 68808 dated
July 6, 2022, Midnight best 0, and indexer block 0 with matching expected
Preprod genesis. GraphQL HTTP reads and WebSocket acknowledgement pass.
Mainchain catch-up, a positive current Midnight tip, peers, and node/indexer
height/hash parity remain required before `providerReady` can become true.
Genesis parity alone fails that gate. Current-tip runtime compatibility with
the installed v8 SDK/proof stack must then be exercised; the observed genesis
runtime is not a current-chain acceptance result. No wallet is mounted in
these services, and no wallet sync, funding transaction or submission has run.

Private persistent state is `~/.local/share/cabol-midnight-preprod`, outside Git.
Docker Desktop now reserves 16 GiB; its previous settings are backed up privately.
Service ceilings total 14.5 GiB. These are resource bounds, not a measured
performance claim. The stack has `restart: unless-stopped` and remained running
at the October 14 startup handoff; it is separate from the stopped temporary
local qualification services. On October 15, at the user's request,
`make midnight-preprod-stop` stopped all eight owned services while retaining
persistent data, then `docker desktop stop --timeout 30` shut down Docker Desktop.
The VM/backend processes were confirmed absent. Shortly before shutdown,
Cardano reported 82.55% sync, db-sync was at block 3751009 (August 4, 2025), and
Midnight remained at block 0; provider qualification is still pending. PostgreSQL
and Cardano exited 0; db-sync exited 137 during the stop, so verify its recovered
cursor on resumption. Start Docker Desktop, then run `make midnight-preprod-up`
to resume synchronization from retained state. Use
`MIDNIGHT_PREPROD_WS_NODE=/absolute/node make midnight-preprod-status` for live
readiness, then resume R5 with the recovered Preprod wallet in fresh private
state after provider qualification. Do not treat local-devnet funding as
Preprod funding or change networks to bypass catch-up.

#### Mainnet follow-on: self-hosted access

The user confirmed on October 14 that no Blockfrost Mainnet access is available
either. Plan an independent Mainnet follower/indexer stack for future Mainnet
testing. R5 continues to qualify Preprod first; Mainnet access and execution
remain separate outcomes.

Reuse the verified preparation/lifecycle code with an explicit network choice.
Give Mainnet its own Compose project, container names, private data root,
databases, secrets and host ports. Load official Cardano Mainnet JSON and the
bundled Midnight Mainnet specification; verify the expected genesis before
wallet work. Reuse an existing Cardano Mainnet node after qualifying its db-sync
interface, then add db-sync, Midnight archive node and the three core indexer
services. Preserve the existing Preprod data and service
configuration. Select versions against the actual Mainnet runtime; the Preprod
startup receipt does not qualify Mainnet binaries or SDK transactions.

Sizing is a prerequisite to provisioning. The October 14 host probe reports
32 GiB total RAM, 448.6 GiB available disk and 15.6 GiB usable Docker VM memory;
Preprod already has a 16 GiB VM reservation. Midnight's
[Cardano setup guidance](https://docs.midnight.network/nodes/cardano-node)
lists at least 32 GB RAM and a 320 GB NVMe SSD for Cardano Mainnet. That is not
an established combined-stack disk budget. Its
[db-sync guidance](https://docs.midnight.network/nodes/cardano-db-sync)
uses a 16 GB PostgreSQL shared-buffer example and a 4 GB maintenance-work-memory
example; the 48 GB effective-cache-size value is a planner estimate, not an
allocation. Do not copy these into the current 1 GiB PostgreSQL service cap.
Choose host/storage capacity and record actual footprint before running both
networks together. Existing Linux infrastructure is now the preferred reuse
candidate, based on the read-only inspection below; no new remote service or
paid resource has been provisioned.

**Existing infrastructure inspected on October 14.** The Bean producer checkout
is `~/Projects/iohk/cardano-bean`; Kalxas is
`~/Projects/bitgongjakso/kalxas`. Deployment source also lives in
`~/Projects/zw3rk/nixops-bean`. Use public service interfaces and pinned owner
artifacts; do not couple CABOL or Kalxas builds to sibling source checkouts.
Live SSH probes used existing access, strict host-key verification and bounded
read-only commands. No services, keys or data were changed.

| Existing host | Current services/observations | RAM available in this sample | Storage available in this sample |
| --- | --- | --- | --- |
| `node` (`node-1`) | `zw3rk-bean` active; actual `cardano-cli latest query tip --mainnet --socket-path /run/pool/zw3rk.socket` reports block 14067051, epoch 661, Conway, sync 100.00% | 17.8 GiB of 62.7 GiB | 76.3 GiB in its shared pool; not additive across mounted datasets |
| `idx` (`159.69.57.53`) | All three `bean-index-{mainnet,preprod,preview}` services active; Mainnet `/api/v1/health` returns `status: ok` | 15.4 GiB of 62.6 GiB | 141.3 GiB on root; 4.58 TiB on `/srv/bean-index` |
| `x86_64-linux-1.zw3rk.com` | PostgreSQL 16.10 active; relay/forwarding services also active | 42.5 GiB of 62.7 GiB | 4.79 TiB; `lsblk` identifies two rotating 5.5 TiB disks |

The x86 host is a credible database/compute candidate, rather than buying a
new machine by default. These are point-in-time availability measurements,
not peak-load or I/O qualification. In particular, the rotating disks are not
the NVMe storage in the published setup guidance; actual database footprint,
I/O demand and concurrent build loads still need checking before placement.
Keep the active Bean producer and existing Kalxas workloads intact.

PostgreSQL catalog checks covered all eight connectable non-template databases
on x86; each had zero of the ten required public db-sync table names. Thus the
existing server is useful infrastructure, but no compatible mainchain database
was found there. Qualify its PostgreSQL 16.10 against the selected db-sync
release before reusing that server, or use an isolated qualified database
service without upgrading or repurposing existing databases.

Actual Astra source inspection of Midnight `node-1.0.400` confirms the required
core seam is PostgreSQL db-sync SQL: `block`, `tx`, `tx_out`, `tx_in`, `datum`,
`ma_tx_out`, `multi_asset`, `epoch_stake`, `pool_hash`, and `epoch_param`.
The normal node also constructs the token bridge, whose SQL reads `tx_metadata`;
the complete normal-node surface therefore has eleven tables. The historical
ten-table host probe above still establishes that no core db-sync schema was found.
The [cNIGHT queries](https://github.com/midnightntwrk/midnight-node/blob/node-1.0.400/primitives/mainchain-follower/src/db/queries/cnight_observation.rs)
require input links and spent-output history; the
[candidate queries](https://github.com/midnightntwrk/midnight-node/blob/node-1.0.400/primitives/mainchain-follower/src/data_source/candidates_data_source/db_model.rs)
add stake/nonce data. Kalxas's Cardano RocksDB/ClickHouse/index APIs do not
already implement that database interface or Midnight's GraphQL indexer.

Bean exposes whole-block LocalChainSync and LocalStateQuery over a Unix socket.
Its live Mainnet query above establishes an operational query seam; its source
integration test exercises stream/intersection/rollback using Bean's own client
and fixture chain. Neither proves actual db-sync 13.7.2.1 interoperability or
retained historical coverage. The next smallest check is a separate disposable
db-sync/database run against an existing Bean socket, through controlled access
that exposes no producer keys. Require real negotiation, historical blocks,
reconnect/rollback and correct standard SQL rows before committing to that
reuse. If it fails, diagnose the specific protocol/history gap; do not infer
that all existing infrastructure must be replaced. No such integration run or
Mainnet deployment has occurred yet.

Use authenticated official Cardano bootstrap data where compatible. A Mithril
Cardano-node snapshot does not itself populate the db-sync database. Preserve
the mainchain historical data needed for Midnight validation. Check Mainnet
replay explicitly against
[upstream issue 2229](https://github.com/midnightntwrk/midnight-node/issues/2229):
the reported 1.0.300 genesis-sync failure is at block 1788979, with its fix
targeted at 1.0.400. Verify the selected release and actual replay past that
block with mainchain checks enabled; a workaround that disables validation is
not acceptance. After full sync, require current node/indexer height and hash
agreement plus HTTP/WebSocket checks, then qualify the Mainnet SDK and wallet
separately. No Mainnet service or transaction has been started by this plan.

#### Kalxas → Midnight Cardano mainchain adapter specification

**Status (2026-10-14): specified, not implemented or runtime-qualified.** This
section defines a proposed Kalxas-owned adapter for the Cardano mainchain view
consumed by Midnight. It does not establish db-sync interoperability, historical
coverage, production capacity or a deployment. The live observations above remain
operational snapshots. The adapter does not replace the official Midnight archive
node, Midnight chain indexer, GraphQL/API services or wallet synchronization.
It does not change CABOL's compiler, ledger-v8 pins or native proof route.

The completed specification at `b315fe3ae0ed20fba07222daaf3b6735a8c02fb7`
received [independent source verification](critical-review/midnight-native-integration-2026-10-14/kalxas-midnight-spec-independent-review.txt),
[acceptance of its two corrections](critical-review/midnight-native-integration-2026-10-14/kalxas-midnight-spec-fix-confirmation.txt),
and [final GPT-6 Astra validation](critical-review/midnight-native-integration-2026-10-14/kalxas-midnight-spec-astra-review.txt).
All three verdicts are preserved verbatim; their scope is this specification.

**Recommended boundary, subject to the implementation gates below:** project the
required Cardano history into a separate PostgreSQL database and run the actual,
unmodified Midnight `1.0.400` SQL follower against it. Own the projection/export
consumer in Kalxas; own immutable ledger/protocol APIs in Bean; let the infrastructure
repository wire exact service revisions and authenticated access. CABOL owns the
integration recipe and its language/runtime clients, not copied ledger internals.

| Option | Contract and tradeoff | Decision for this specification |
| --- | --- | --- |
| Independent PostgreSQL compatibility projection | Preserves Midnight's existing SQL, decoding, inherent validation and caches. Needs authentic historical rows, exact SQL types, startup indexes and a coherent publication contract. | Recommended first implementation; compatibility is a requirement to prove, not an existing Kalxas capability. |
| Native replacement of Midnight's mainchain data sources | Implements all six traits, domain parsing, cursor/stability/cache semantics and integration in a separately pinned Midnight build; could consume authenticated Kalxas exports directly. | Valid alternative after a concrete implementation comparison; changes the node artifact and therefore cannot satisfy the first unmodified-node acceptance lane. No permission to silently substitute it. |
| Standard db-sync against the existing Bean socket | Uses the established producer and existing SQL consumer without a new compatibility projection. Needs real protocol/history interoperability and resource qualification. | Keep as the independent reference and practical fallback. The disposable integration check above remains useful. |

Do not mandate an unrelated full analytics index to implement this contract.
A bounded projection may retain a complete block/transaction skeleton plus the
outputs, inputs, datums, asset occurrences, metadata and ledger snapshots required
by the query closure below. Filtering is admissible only with a source-grounded
proof of that closure and equal observable results. A current UTxO snapshot, empty
compatibility tables or a reconstructed cNIGHT balance cannot satisfy it.

##### Pins and source authority

The public `node-1.0.400` ref resolves to commit
`3acfd2edecdcd91373b6a506933f4c14ad3f0308`, tree
`09137f77c11b548d9bca4a87dec84dbdedcab347`. The inspected image reports
`1.0.400-87c0fbdb`; the official commits API resolves that revision to
`87c0fbdba0e645f847c70dfc7b3dd1c4b4ce0330` with the **same complete source tree**.
This binds the inspected source contract, not reproducible image bytes or build
flags. Record the actual selected image digest, platform, reported version and
configuration hashes again in each executable lane. API provenance:
[release commit](https://api.github.com/repos/midnightntwrk/midnight-node/commits/node-1.0.400)
and [reported build commit](https://api.github.com/repos/midnightntwrk/midnight-node/commits/87c0fbdb).

The standard independent reference is db-sync `13.7.2.1`, commit
`db8cdf668cda632e9a09c30e1159fcb9fb34e952`, with transaction inputs, historical
outputs, assets, datum JSON and required metadata enabled and spent-output pruning
and UTxO-only bootstrap disabled. Pin the actual initialized schema and config;
release numbering alone is insufficient. Cardano node `11.1.3` is the inspected
reference-node version. The infrastructure's PostgreSQL `16.10` and Preprod's
PostgreSQL `17` are distinct candidates; qualify the selected version and types.
The retained Midnight indexer `4.3.800-rc.1` is a separate v8 security RC pin.
No adapter requirement implies a ledger-v9 upgrade.

Kalxas source inspection is pinned to
`ea0eed4943a4414e49eb3145165e10e709c5a7fe`. Its `MANIFEST.md` consumes only Bean
source `378eacedbd9e3949726c2fe11dc8a048f5c364bb`, artifact version
`0.1.0-cut.378eacedbd9e`, artifact-ledger SHA-256
`3c3cf29bbf8224f0dd06d24f50963afaa94fb251b1cebee2363c75b0ee822ea5` and
artifact-repository tree SHA-256
`681d86ff143dd4ea15e3800495a473cd9b6bf92d0cf9a7b4b7af60d690f62e95`.
That exact source object was unavailable in the inspected local checkouts.
Current Bean source at `5eb69a6fadd396ba018e979c471d7f3ba254b255` is orientation
only: the first lane must inspect the checksum-verified immutable artifacts for
API availability. If a needed facade is absent, obtain a separately reviewed,
published immutable producer tuple before updating Kalxas pins. Do not use a
sibling source dependency, composite build, copied IOHK internals or unpublished
JAR. Neither checkout identity proves the deployed Bean/Kalxas revision.

Source keys below use immutable paths; source review establishes requirements,
not executed outcomes. The Kalxas links refer to its pinned owner source.

| Key | Source seam |
| --- | --- |
| N-W | [Node wiring, pools, SSL and startup](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/node/src/main_chain_follower.rs) |
| N-CN | [cNIGHT SQL and startup indexes](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/primitives/mainchain-follower/src/db/queries/cnight_observation.rs) |
| N-CD | [cNIGHT range, capacity and domain conversion](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/primitives/mainchain-follower/src/data_source/cnight_observation.rs) |
| N-G | [Federated governance SQL](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/primitives/mainchain-follower/src/db/queries/federated_authority_observation.rs) and [conversion/fallbacks](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/primitives/mainchain-follower/src/data_source/federated_authority_observation.rs) |
| N-A | [Midnight candidate SQL/config detection](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/primitives/mainchain-follower/src/data_source/candidates_data_source/db_model.rs), [candidate conversion](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/primitives/mainchain-follower/src/data_source/candidates_data_source/mod.rs) and [cache](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/primitives/mainchain-follower/src/data_source/candidates_data_source/cached.rs) |
| N-P | [Partner-chain SQL including block and bridge](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/partner-chains/toolkit/data-sources/db-sync/src/db_model.rs) and [block stability/cache](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/partner-chains/toolkit/data-sources/db-sync/src/block/mod.rs) |
| N-B | [Bridge conversion](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/partner-chains/toolkit/data-sources/db-sync/src/bridge/mod.rs) and [normal cached bridge](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/partner-chains/toolkit/data-sources/db-sync/src/bridge/cache.rs) |
| N-T | [Follower row decoding](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/primitives/mainchain-follower/src/db/types.rs), [asset-ID cache](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/primitives/mainchain-follower/src/db/multi_asset_cache.rs) and [SQL numeric wrappers](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/partner-chains/toolkit/utils/db-sync-sqlx/src/lib.rs) |
| N-I | [ICS genesis SQL](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/node/src/genesis/creation/ics_genesis.rs) and [public CLI](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/node/src/cli.rs) |
| N-N | [Mainnet preset](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/res/cfg/mainnet.toml), [default non-mock preset](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/res/cfg/default.toml) and [epoch offset](https://github.com/midnightntwrk/midnight-node/blob/3acfd2edecdcd91373b6a506933f4c14ad3f0308/partner-chains/toolkit/sidechain/domain/src/lib.rs) |
| D-S | [db-sync schema description](https://github.com/IntersectMBO/cardano-db-sync/blob/db8cdf668cda632e9a09c30e1159fcb9fb34e952/doc/schema.md) and [schema variants](https://github.com/IntersectMBO/cardano-db-sync/tree/db8cdf668cda632e9a09c30e1159fcb9fb34e952/cardano-db/src/Cardano/Db/Schema) |
| D-E | [db-sync epoch nonce extraction](https://github.com/IntersectMBO/cardano-db-sync/blob/db8cdf668cda632e9a09c30e1159fcb9fb34e952/cardano-db-sync/src/Cardano/DbSync/Era/Shelley/Generic/EpochUpdate.hs), [stake extraction/slices](https://github.com/IntersectMBO/cardano-db-sync/blob/db8cdf668cda632e9a09c30e1159fcb9fb34e952/cardano-db-sync/src/Cardano/DbSync/Era/Shelley/Generic/StakeDist.hs) and [epoch insertion](https://github.com/IntersectMBO/cardano-db-sync/blob/db8cdf668cda632e9a09c30e1159fcb9fb34e952/cardano-db-sync/src/Cardano/DbSync/Era/Universal/Epoch.hs) |
| D-X | [db-sync Conway effective transaction mapping](https://github.com/IntersectMBO/cardano-db-sync/blob/db8cdf668cda632e9a09c30e1159fcb9fb34e952/cardano-db-sync/src/Cardano/DbSync/Era/Shelley/Generic/Tx/Conway.hs) and [transaction insertion](https://github.com/IntersectMBO/cardano-db-sync/blob/db8cdf668cda632e9a09c30e1159fcb9fb34e952/cardano-db-sync/src/Cardano/DbSync/Era/Universal/Insert/Tx.hs) |
| K-H | [Kalxas whole-block interface](https://github.com/bitgongjakso/kalxas/blob/ea0eed4943a4414e49eb3145165e10e709c5a7fe/bean-index/src/main/java/com/kalxas/cardano/index/BlockStore.java), `ImmutableDbBlockStore`, `CompositeBlockStore`, `InMemoryBlockStore` and `utxorpc/UtxoRpcService` in that same source directory |
| K-D | [Kalxas multi-era settled decoder](https://github.com/bitgongjakso/kalxas/blob/ea0eed4943a4414e49eb3145165e10e709c5a7fe/bean-index/src/main/java/com/kalxas/cardano/index/ingest/MultiEraBlockDecoder.java), `ImmutableDbBackfill`, `N2nBlockSource`, `IndexIngestor` and `BeanIndexMain` |
| K-V | [Kalxas retained output model](https://github.com/bitgongjakso/kalxas/blob/ea0eed4943a4414e49eb3145165e10e709c5a7fe/bean-index/src/main/java/com/kalxas/cardano/index/Match.java), `OutputRef`, `RocksDbReadView`, `cnt/CardanoAddress`, `kalxas-chain-model/src/main/java/com/kalxas/cardano/kalxas/model/AssetId.java` and `MultiAsset.java` |
| K-L | [Kalxas accounting facade](https://github.com/bitgongjakso/kalxas/blob/ea0eed4943a4414e49eb3145165e10e709c5a7fe/bean-index/src/main/java/com/kalxas/cardano/index/LedgerAccountingProjection.java), `LedgerAccountingHistory`, `EpochHistory` and `AccountingGenesisContext` |

##### Complete consumer and query inventory

N-W's normal non-mock constructor creates **six** consumers: `mc_hash`,
`authority_selection`, `cnight_observation`, `sidechain_rpc`,
`federated_authority_observation`, and cached `bridge`. The adapter must support
all of them for the Mainnet preset, even if a particular historical block yields
no events. The core ten tables above expand to **eleven** with `tx_metadata` for
bridge observations. Partner-chain optional governed-map/stake-participation
traits are not wired into this node constructor; enabling them or auxiliary
reserve/auth-script verification commands requires a separately enumerated
extension, not a claim that this eleven-table subset is all of db-sync.

| Query/source | Exact observable requirement |
| --- | --- |
| `MultiAssetCache::resolve_ident` (N-T) | Unique `multi_asset.id` by raw `(policy,name)`; missing returns `None`, successful IDs are cached for process lifetime. Applies to cNIGHT/auth and permissioned candidates. |
| `get_block_by_hash` (N-CN) | Exact hash lookup returning number, hash, epoch, slot, UTC time and **full block transaction count**. Supplies cNIGHT end position and federated governance block number. Missing hash is an error in these consumers. |
| `get_low_bounds` (N-CN) | At the start block, derives coarse preceding `tx`, `tx_out`, `ma_tx_out`, `tx_in` IDs by lateral queries. Missing start-block ID falls back to zero; missing predecessor values also use zero. Numeric IDs must preserve the source's chronological insertion order. |
| `get_high_bounds` (N-CN) | At the end block, derives coarse following IDs, with absent following rows using `i64::MAX`. An absent end block yields no row; caller expects a result. These bounds are inclusive prefilters, not semantic cursors. |
| `get_registrations` (N-CN) | Creates at mapping address with matching auth `ident` and quantity exactly 1; joins datum **by hash**; selects datum and origin block/hash/time, tx index/hash and output index. Orders block number then tx index. |
| `get_deregistrations` (N-CN) | Spends outputs at mapping address; joins `tx_in` to original transaction ID plus output index, then original datum by hash. Returns spending position/hash and original output reference. No auth-token predicate. Orders spending block/tx. |
| `get_asset_creates` (N-CN) | Every output containing cNIGHT `ident`, across holder addresses; casts quantity to `BIGINT`, returns original holder/reference and origin position. Orders block/tx/output index. This observes output creation, not mint totals. |
| `get_asset_spends` (N-CN) | Every spend of a cNIGHT-containing historical output; returns original quantity/address/reference and spending tx/position. Requires retained original `tx_out` and `ma_tx_out` even after spending. Orders spending block/tx/original output index. |
| `get_governance_body_utxo`: council (N-G) | Latest output at council address with configured **policy**, at or before the reference block. Selects datum and position/reference; orders block DESC, tx index DESC, LIMIT 1. No name, quantity or spentness predicate. |
| `get_governance_body_utxo`: technical committee (N-G) | Same SQL, independently bound to technical-committee address/policy. Spending is assumed to be replacement, not removal; retain the actual latest created row even when spent. |
| `get_latest_block_for_epoch` (N-A) | Highest slot with `epoch_no <= data_epoch`, requiring non-null slot and block numbers. This is a historical address-state cutoff, not the present UTxO set. |
| `get_latest_stable_epoch` (N-A cache) | Highest numbered **qualifying pair** `(block,stable_block)` satisfying `block.block_no−k=stable_block.block_no`; returns the stable block's epoch **minus one**. If the highest block has no k-behind match, SQL can select an older qualifying pair; only absence of all qualifying pairs gives no result. |
| `get_stake_distribution` (N-A) | `SUM(epoch_stake.amount)` grouped by raw 28-byte pool hash for the exact data epoch. No ordering. Empty map and a missing pool in a nonempty map have different upstream meanings. |
| `get_token_utxo_for_epoch` (N-A) | Latest output containing permissioned-candidate `ident` at `origin_epoch <= data_epoch`; returns origin reference/epoch/block/slot/tx index and optional datum. Orders block DESC, tx index DESC, LIMIT 1; intentionally does not test spentness. |
| `get_epoch_nonce` (N-A) | `SELECT nonce FROM epoch_param WHERE epoch_no=$1`; absent row returns `None`; a present SQL NULL cannot decode into its non-optional byte vector. Preserve the reference behavior and readiness distinction. |
| `get_epoch_for_block_hash` (N-A public helper) | Exact hash → epoch lookup used by candidate genesis commands. Missing returns `None`; no fallback to current epoch. |
| `TxInConfiguration::from_connection` (N-A and N-P bridge) | Counts `information_schema.tables` by `table_name='tx_in'`; only count 1 and `EXISTS(SELECT 1 FROM tx_in)` select Enabled. Otherwise selects Consumed and caches that decision once. Do not expose duplicate names in visible schemas or start on incomplete/empty input history. |
| `get_utxos_for_address_tx_in_enabled` (N-A) | Address outputs created by cutoff and not spent until after cutoff; left-joins spends, datum, and **every input of the creating transaction**, resolved to original `tx.hash#index`. `array_agg` has no ORDER BY; outputs also have no final order. |
| `get_utxos_for_address_tx_in_consumed` (N-A) | Equivalent historical cutoff using `tx_out.consumed_by_tx_id`, including creating transaction's inputs reconstructed from consumed outputs. Support this real branch if selected; it cannot replace cNIGHT's unconditional `tx_in` requirement. |
| `get_latest_block_info` (N-P, mc_hash/sidechain RPC/bridge) | Highest non-null `block_no`, returning hash, epoch, slot and time. This is the database's **exported source head**, not the chain-sync remote tip, a settled floor or a synthetic height. |
| `get_blocks_by_numbers` (N-P block cache) | Inclusive contiguous numbered range, ordered block number ASC; exact canonical hashes/times/slots. Missing numbers must not masquerade as a contiguous stable cache. |
| `get_highest_block` (N-P mc_hash) | Highest block number at/below maximum, within both inclusive slot and inclusive timestamp bounds; orders number DESC, LIMIT 1. Must agree with the pinned era-aware clock. |
| `get_block_by_hash` (N-P) | Hash lookup for stable selection/cache and bridge current-tip resolution; returns number/hash/epoch/slot/time. This separate row shape omits cNIGHT's `tx_count`. |
| `get_block_info_for_tx_hash` (N-P bridge) | Checkpoint transaction hash → containing block number and original tx index. Unknown hash is a bridge checkpoint error. |
| `get_bridge_txs` Enabled (N-P/N-B) | ICS-address outputs with exact raw token policy/name; includes metadata key **6500973**. Sums output quantity minus consumed ICS input quantity, within checkpoint-exclusive and tip-inclusive range; joins inputs by origin tx ID/output index. Orders block/tx in outer query. |
| `get_bridge_txs` Consumed (N-P/N-B) | Same transfer calculation with `consumed_by_tx_id` input links. NULL metadata, malformed recipient, empty array and valid recipient remain distinct upstream results. |
| `query_ics_utxos`: reference lookup (N-I auxiliary CLI) | Hash-hex lookup verifies reference block exists before querying ICS genesis. This command is useful for authentic historical acceptance, not an extra normal-node trait. |
| `query_ics_utxos`: historical unspent outputs (N-I) | Exact ICS address and token policy/name, created by reference block, excluding spends by that block via `tx_in`; quantities cast BIGINT. Orders creation block/tx/output index. No present-balance substitution. |

The candidate data epoch is usage epoch **E−2** (`DATA_MC_EPOCH_OFFSET=2`,
N-N); requests below 2 fail. DParameter is read from runtime system parameters,
not an additional mainchain token query in this version. Candidate datums missing
or structurally invalid are logged and filtered; missing permissioned-candidate
datum errors, while absent token output can yield `None`. Federated absent or
invalid authority datums can yield empty authority lists and round zero. cNIGHT
invalid domain datums are logged and skipped; invalid JSON-to-Plutus conversion
can fail SQL decoding. An adapter readiness check must prove genuine absence or
retain genuine invalid data; it must never use those upstream fallbacks to hide
missing history, disabled datum JSON or partial projection.

N-CD queries use `(block_number,tx_index)` start-inclusive/end-exclusive ranges,
with an end derived from full `tx_count` and then incremented. All four queries
run concurrently; low/high bounds also run concurrently. The UTxO row limit is
`tx_capacity*64`, with offset zero on this path. The current truncation loop
breaks when `num_txs == tx_capacity`, so it admits **capacity−1 distinct
transactions** when the limit is reached. Preserve and test this actual behavior
and resulting incremented cursor; do not claim capacity transactions or silently
patch upstream. Test 0/1/boundary capacities, event-rich transactions and progress.
The 64 multiplier is a heuristic, not a proof that every full transaction fits.

Registration/deregistration SQL lacks an output-index tie-break. Governance and
permissioned-token latest queries also lack one within a transaction. Candidate
input arrays have unspecified order. Test real multiple-row ties and compare
ordered results only where SQL/domain ordering actually defines them; elsewhere
compare multisets and the consumer's semantic result. If a tie makes the actual
unmodified node nondeterministic or loses required events, block that capability
and resolve the pinned consumer contract explicitly. Do not promise that an
adapter index or insertion order makes unspecified SQL ordering guaranteed.

Normal N-W wiring uses `CachedTokenBridgeDataSourceImpl`: its fill query passes
`max_transfers=None`, hence SQL LIMIT NULL, and the cache filters/takes the ordered
results. The finite LIMIT inside an **unordered transfers subquery** is a risk
of the generic/uncached path, not evidence that the normal cached path truncates
arbitrarily. Qualify normal cold/warm cache paths, checkpoint exclusivity and
lookahead (1000 blocks). Extend to uncached callers only with their own controls.

##### SQL-visible columns, encodings and source mappings

These are the exact columns read or used in startup DDL above, not a claim to
implement the complete db-sync schema. Use real public relations with the
catalog behavior expected by the consumer. The table below names the reader's
base PostgreSQL wire types; preserve compatible db-sync domains and introspect
the initialized reference schema. A differently typed internal column needs an
explicit compatible projection/cast and an actual sqlx decode test.

`id`/foreign IDs are positive stable INT8 surrogates; `word31type` is nonnegative
INT4, `word63type` nonnegative INT8, `txindex` nonnegative INT2 (max 32767).
`hash32type`/`hash28type` are BYTEA of exactly 32/28 bytes; asset names are raw
0–32 bytes, not UTF-8 identifiers, fingerprints or dotted display strings.
`word64type`/`lovelace` use exact NUMERIC(20,0), 0..2^64−1. No floating-point
amounts. The cNIGHT/ICS BIGINT casts impose an additional signed-i64 limit.

Mapping classification: **P** means the fact exists in inspected Kalxas source
when retained; **E** means authentic block/ledger extraction is needed, not a
shipped SQL export; **M** means a required public export/coverage contract is
missing or not verified at the immutable artifact tuple. All SQL publication
and all deployment claims are presently unimplemented. P does not mean the
live index is complete or that current Bean APIs exist at Kalxas's artifact pin.

| Relation and required columns | Encoding/null/identity requirement | Authentic mapping and classification |
| --- | --- | --- |
| `block.id,hash,block_no` | INT8, 32-byte BYTEA, nullable INT4; unique canonical hash and numbered chain. Genesis/Byron null-number rows must retain reference semantics. | K-H raw block/store point and height are **P** where retained; exact SQL numbering/genesis/EBB projection **E**. Do not equate store cursor ordinal with db-sync block number without reference equality. |
| `block.epoch_no,slot_no,time,tx_count` | Nullable INT4/INT8 for era-specific nulls; timestamp **without time zone**, interpreted as UTC; non-null INT8 full transaction count. | Raw block/header plus authenticated genesis/era clock and full body **E**. K-D `IngestBlock`/point has transactions/slot; N-T uses full count as cursor. Kalxas scan clock can be absent, so scan JSON time is insufficient. |
| `tx.id,hash,block_id,block_index` | INT8 IDs, 32-byte transaction hash, INT4 original zero-based position. One skeleton row for every actual transaction in covered blocks. | K-D transaction iteration and `transaction().txId()/components().bodyCbor()` **P/E**. Hash exact body bytes through established provider APIs; keep phase-2-invalid transactions and original indices. |
| `tx_out.id,tx_id,index,address,data_hash` | INT8, INT2 output index, exact db-sync address text, nullable 32-byte datum hash. Unique `(tx_id,index)`; retain spent originals. | K-V `Match.ref/transactionIndex/address/datum/createdAt` **P**; K-D/provider created outputs **E** for full coverage. CIP-19 bech32 must match db-sync; Kalxas `CardanoAddress` uses hex fallback for Byron, which is not db-sync's Byron base58 representation. Do not copy that fallback blindly. |
| `tx_out.consumed_by_tx_id` | Nullable INT8 spending transaction ID, required if Consumed branch is selected; historical spentness is determined by spending block, not current boolean. | K-V `Match.Spend.spendingTxId/point` **P** when captured, dependency resolution **E**. Maintain consistently with `tx_in`; normal recommendation retains both, never prunes. |
| `tx_in.id,tx_in_id,tx_out_id,tx_out_index` | INT8 IDs and INT2 origin output index. **tx_out_id points to the originating tx.id, not tx_out.id.** | K-D applied spends/input refs and K-V `OutputRef`/`Match.Spend` **P/E**. Candidate rows need all creating-tx inputs and their source outputs, including otherwise unrelated addresses/assets. |
| `datum.hash,value` | 32-byte BYTEA; db-sync detailed Plutus JSON/JSONB (castable to JSONB); nullable in schema but queried registration/governance values must decode. | K-V inline CBOR and datum lookup plus provider witness artifacts **P/E**. Convert exact Plutus CBOR using established decoder into the DetailedSchema expected by N-T; retain bytes/hash provenance. Missing hash-only witness data is **M**, not permission to invent JSON. |
| `ma_tx_out.id,tx_out_id,ident,quantity` | INT8 IDs; `tx_out_id` is actual tx_out row ID; exact nonnegative NUMERIC quantity, with BIGINT cast limits above. No duplicate occurrence for the same output/asset. | K-V `MultiAsset` and raw `(policy,name,quantity)` **P/E**; occurrence history and chronological IDs **E**. Retain spent occurrences, not only current supply or holder aggregates. |
| `multi_asset.id,policy,name` | Stable INT8, raw 28-byte policy and raw name bytes; unique `(policy,name)`. IDs cannot be reassigned while any Midnight cache survives. | Kalxas chain-model `AssetId.policyId/assetName` and transaction values **P**; persisted immutable mapping **E**. Include auth assets and any governance asset name because governance filters policy only. |
| `pool_hash.id,hash_raw` | Stable INT8 and exact raw 28-byte pool key hash; no bech32/string substitution. | K-L per-pool IDs/distribution **P** in retained accounting state; SQL identity/history **E**, immutable artifact/API availability **M** until inspected. |
| `epoch_stake.pool_id,amount,epoch_no` | INT8 pool FK, exact NUMERIC lovelace, INT4 epoch. Real epoch snapshot facts and **complete** pool sums, not current UTxO totals. | K-L `poolDistributionForEpoch`/`EpochHistory.activeStakePerPool` give bounded aggregate candidates **P**; db-sync-equivalent snapshot/epoch provenance and full historical retention **M/E**. Per-address rows need a real public credential snapshot export; do not fabricate delegators to satisfy a table. |
| `epoch_param.epoch_no,nonce` | INT4 epoch, nullable schema hash32 BYTEA; pinned N-A expects present value non-null. Stable unique result for covered queried epoch. | Required consensus chain-dependent epoch nonce; not a header VRF contribution. No verified historical nonce export in K-L: **M**. Current Bean `node/.../EpochNonceView` is orientation only, mutable-reference and bounded-state semantics, not an immutable published history facade. |
| `tx_metadata.tx_id,key,json` | INT8 tx FK; exact word64 NUMERIC key; nullable JSONB in db-sync metadata representation. Bridge uses key 6500973 and interprets arrays/hex recipient strings. | Exact transaction auxiliary-data bytes in K-D/provider projection **P/E**. Kalxas `TxMetadataProjection` can cover only post-bootstrap history and is not sufficient evidence of earlier metadata. SQL conversion/history **E/M**. |

Supporting columns such as datum bytes/tx ownership, snapshot credential keys,
rollback block ownership, chain identity and coverage markers belong in private
adapter metadata unless required by the selected public schema. If choosing a
query-specific aggregate `epoch_stake` view rather than authentic per-credential
rows, specify it as an explicit alternative: only the N-A SUM contract is covered,
amounts must be authoritative matching epoch/pool aggregates, and consumers of
`addr_id`/stake-participation remain unsupported. No aggregate view is approved
or evidenced by this spec; choose and review that representation before code.

D-X maps a phase-2-invalid Conway transaction to collateral inputs and collateral
return, whose output index is `length(normal outputs)`. Its insertion path writes
those effective rows and omits normal metadata/mint processing. Match those
actual db-sync semantics via the provider's **applied effects**, not declared
normal inputs/outputs or fabricated success. Verify collateral return indexing,
validity, witness-datum insertion and pre-Conway cases independently against the
configured oracle; normal SQL queries do not add a `valid_contract` filter.

D-E extracts stake using the ledger snapshot and its exact epoch labelling:
`Generic/StakeDist.hs` labels `ssStakeMark` for current epoch+1 and only begins
slicing after k blocks. D-S describes the SQL distribution through set-snapshot
terminology. Resolve this through the pinned extraction/insertion and oracle
rows, not by choosing a similarly named Kalxas snapshot. Readiness requires the
final slice for every requested epoch; absence of `epoch_stake_progress` in the
follower's queries does not make partial snapshots acceptable. D-E epoch nonce
comes from consensus chain-dependent state (TPraos/Praos epoch nonce), including
neutral/null semantics; never derive it from an individual header or random seed.

##### Historical coverage and immutable ingress

Require a public Kalxas export contract carrying network/genesis identity,
source/artifact tuple, block-number/slot/hash/parent, exact block CBOR, covered
floor and head, and a hash-bearing resume cursor. A checkpoint/export's coverage
and completeness must be authenticated alongside its bytes; a health endpoint
or returned empty page is not proof of origin coverage. Authenticate exports
through the existing service boundary or checksum-verified immutable artifacts.
Do not build an external direct concurrent reader of Kalxas RocksDB internals.

K-H supports whole blocks and UTxoRPC `FetchBlock`/`DumpHistory` when `BlockStore`
is wired. `range` stops at the first missing height; it does not prove why a gap
exists. `ImmutableDbBlockStore` delegates to the immutable Bean facade; its
default lowest-height/hash-to-height methods do not by themselves publish a
complete cursor contract. A standalone `InMemoryBlockStore` is a bounded recent
window (normal live setup retains 10000 blocks), not origin history.

K-D currently selects `MultiEraBlockDecoder.allEras()` for an explicit settled
`--from-genesis` fold, while the default settled decoder is Conway-only. Live
`N2nBlockSource` skips unparsed pre-Conway headers and renders/follows the
Conway/staged-Dijkstra path. The README's blanket Conway-only serving text must
not be mistaken for the exact current conditional code. Multi-era settled
transaction extraction exists; it skips Byron EBBs and unknown unsupported
blocks. An adapter block skeleton must preserve oracle EBB/genesis/null/numbering
semantics even when there are no transactions. A CBOR-only non-Conway Ogmios
fallback is not a conforming all-era historical protocol proof.

K-V current UTxO/search results, filtered matches, snapshot bootstrap and
post-snapshot histories cannot establish earlier creation/spend/datum/metadata
history. Record actual filter/retention/bootstrap mode and covered floor. K-L
history defaults to 256 aggregate epochs and 16 reward epochs; neither promises
all replay epochs or nonce history. A producer ledger checkpoint authenticates
its state/point, not every earlier SQL event. A Mithril node snapshot likewise
does not populate this projection. Obtain missing authentic block/ledger history
through supported exports/protocols, or fail the lane with the precise gap.

Compute the necessary floor from **every** actual starting cNIGHT position,
Midnight historical mainchain reference, candidate E−2 request, governance/token
latest-before lookup, bridge checkpoint and their originating input dependencies.
Record this in existing run configuration. A later starting floor is permitted
only for a deliberately bounded replay whose required earlier facts are present
and independently checked; it does not qualify Mainnet genesis sync. Require
actual replay past reported issue-2229 block 1788979 under the selected release,
with mainchain/inherent checks enabled, for Mainnet historical qualification.

##### Publication, stability, cursors and fork safety

The first runnable mode is a **frozen replay generation containing an authentic
complete source head and its required dependency history**. Build it privately,
validate all relation/type/coverage/snapshot invariants, then expose one isolated
database to one cold unmodified follower process. The published generation never
changes while that process or any of its pools/caches survives. Include all actual
head-context rows needed by every query, not a virtual tip or a header-only tail.
This initial mode proves a bounded replay, not continuous Mainnet readiness.

Let H be the actual source head of a generation, S its highest authenticated
settled block, and P the highest complete published block. This mode requires
**P=H**, with a verified canonical full projection through H; record S separately
as provenance. N-P selects a latest stable candidate no higher than
`P−(k+margin)` and enforces inclusive timestamp/slot bounds derived from
`[reference_time−3k/f, reference_time−k/f]` (slot duration included). By-hash
validation requires `P >= reference_block+k` and the same time window; the
selection margin is not applied in that by-hash condition. Mainnet N-N pins
k=2160, f=0.05, margin=10 and one-second slots: minimum age 43200 seconds,
maximum age 129600 seconds. Retain exact preset clock anchors and genesis hashes.

N-A's `CandidateDataSourceCacheConfig::from_env` separately reads raw
`CARDANO_SECURITY_PARAMETER` using `Env::raw()`; `CFG_PRESET` does not supply
that raw value. Require it explicitly and verify equality with the effective
`MidnightCfg.cardano_security_parameter` after all preset, CLI and environment
overrides. Missing raw configuration can fail construction; a mismatched value
changes candidate cache stability even if block selection uses the intended k.
For these pinned Mainnet and Preprod presets the matching value is 2160. The
default preset has k=432 and Preview-like era-clock anchors; never infer effective
settings from a network label. Capture each actual invocation's redacted
`SHOW_CONFIG=true`, `SHOW_SECRETS=false` output and compare k, f, margin, all five
`mc__` epoch/slot clock fields, selected chain/resources and network/genesis
identity with the pinned network configuration and both databases; require
effective `use_main_chain_follower_mock=false`. Compare the raw candidate-cache
environment independently. Reject conflicts before activation;
do not silently override intentional user configuration or mix network clocks.

Publishing only S when S is already H−k makes latest selection approximately
H−2k−margin and changes freshness/liveness. This specification therefore does
**not** recommend a settled-only tip for the unchanged normal follower, nor
reduce k/margin, disable checks, or invent future head rows to compensate.
A frozen H can support historical references sufficiently behind H; eventually
it cannot support current references/timestamps. Admission must bound replay
through actual reference hashes/epochs/time windows supportable by that H and
report the bound. A static generation is not an always-ready live endpoint.

For a later live lane, build successive full authentic generations in private
staging and perform a **cold process handoff**: stop/drain all consumers of the
old generation, including CLI jobs; close/revoke and verify zero old database
sessions; select the validated successor database/URI; restart the actual node
with preserved owned chain data and **new** pools and caches. Never repoint a
surviving process to a rebuilt schema, reassigned asset IDs or a different fork.
An abrupt termination drill must prove no old work resumes against the successor.
If a new source fork invalidates already imported Midnight mainchain references,
stop publication and diagnose/replay from a verified common state; restarting
pools alone does not repair imported chain state. No automatic destructive reset.

Define and measure a maximum generation age, build duration and handoff outage
for the target network. Accept continuous catch-up only when actual current
Midnight imports keep progressing with source-to-published lag and preset time
windows satisfied over the agreed sustained run, including refresh/restart.
If generation cadence cannot meet this, the initial mode stays historical-only;
choose an explicitly reviewed continuous transactional projection or native
replacement as a later contract. Do not call the frozen design production-capable
without this measured liveness result.

A continuously mutable projection is an alternative, not an implicit feature.
The writer must atomically commit each complete block, all dependent relations,
snapshot-completeness changes and cursor. PostgreSQL statement MVCC prevents a
half-committed statement result; it does **not** give N-CD's parallel calls or
N-P's separate latest/hash/cache reads a common multi-statement snapshot. Before
publishing a volatile fork, prove every read bundle is restricted to immutable
stable dependencies, or provide a real process/read fence and cold-cache turnover.
A per-block transaction alone cannot establish absence of mixed-fork bundles.

Staging ingestion uses one fenced writer per network. Advance its durable cursor
only in the same commit as the full block/dependency batch. A repeated identical
point and digest is idempotent; same number/slot with different hash is a fork,
not an UPSERT overwrite. Verify predecessor hash and retained common ancestor.
Rollback removes orphan block/tx/output/input/asset-occurrence/metadata effects,
unsets restored spends, invalidates affected epoch snapshots/nonces and undoes
coverage/cursors atomically before replaying the replacement fork. Keep needed
original outputs/datums. Reconnect offers retained hash-bearing intersections;
unknown point, before-floor, end-of-stream and corrupt CBOR are distinct outcomes.

Surrogate IDs need chronological order across block→tx→output→asset/input rows
for N-CN's coarse bounds; they need not equal the oracle's numeric IDs. Persist
mapping and sequences, test low/high bounds with gaps/empty blocks, and never
reuse an ID for a different identity within a generation. Restart after crash
must recover the last complete commit, replay the interrupted batch once and
produce equal semantic results. Deep rollback beyond coverage, artifact/genesis
mismatch, incomplete ledger state and invalid CBOR fail closed before activation.
Do not silently skip corrupt/unknown blocks and then advertise continuous coverage.

##### Startup, operations and measurement

Unmodified startup is part of acceptance. N-W creates six pools with maxima
5/5/5/10/5/5 (35 connections total) and 30-second acquisition timeout; auxiliary
ICS has a separate pool. Reserve database resources for those actual clients,
writer and administrative checks. Per-network roles, database, ports, data roots,
coverage and genesis pins must remain separate from running Preprod services.

| Startup path | Required preinstalled valid indexes/catalog behavior |
| --- | --- |
| Normal N-W startup | `idx_multi_asset_policy_name_hex` on `multi_asset((encode(policy,'hex')),(encode(name,'hex')))`; attempted CONCURRENTLY, failure warns. Do not use the warning as evidence that intended setup succeeded. |
| Candidate constructor (N-A) | `idx_ma_tx_out_ident` on `ma_tx_out(ident)`; `idx_tx_out_address` hash index on `tx_out(address)`; `idx_ma_tx_out_id_ident` on `(tx_out_id,ident)`. The last creation uses CONCURRENTLY; failures propagate and can abort node startup. |
| cNIGHT genesis helper (N-CN/N-W) | Above address/composite index plus `idx_multi_asset_policy_name` on `(policy,name)`, `idx_block_block_no`, `idx_tx_block_id`, `idx_tx_out_tx_id`, `idx_tx_out_data_hash`, `idx_tx_in_tx_in_id`, and `idx_tx_in_tx_out_id_tx_out_index`. Failures propagate. |
| Catalog probes | N-A/N-CN `pg_indexes` by **indexname only**, treating exactly one row as present; N-W uses EXISTS. Test uniqueness across visible schemas, correct index definitions and validity. A same-name wrong/invalid index is not acceptable. |

Install indexes/migrations under an adapter-owned migration role before granting
runtime access. The normal runtime role gets CONNECT/USAGE/SELECT only on its
isolated generation and necessary catalog visibility, with a fixed safe search
path. Verify actual cold startup and genesis helpers under that role: an absent
index may invoke CREATE, and `IF NOT EXISTS` is not assumed to bypass ownership
requirements. Test startup with a deliberately missing/wrong index as a negative.
Migrations build a new generation, check exact types/schema identity and never
alter a live published generation. Reject incompatible schema versions on restart.

N-W uses SSL Disable only with `allow_non_ssl`, VerifyFull when a root certificate
is configured, otherwise Require (encryption without certificate verification).
Remote PostgreSQL acceptance requires authenticated VerifyFull and hostname
validation; a private local Unix/network seam may have a documented local policy.
Authenticate Kalxas exports and protocol endpoints; verify network magic/genesis,
fixture hashes and transport identity. Give the adapter no producer signer,
KES/VRF, wallet, validator or proving secrets. Keep connection secrets in protected
runtime configuration, redact diagnostics, and never commit database captures or
private credentials. A socket's mode/owner and `query tip` success do not prove
historical LocalChainSync/db-sync protocol compatibility.

Instrument first with default-off per-phase timers, commit that instrumentation,
then measure the actual authentic scale before proposing an optimization. Record
export/fetch, decoding, input resolution, datum/metadata conversion, ledger snapshot
retrieval, SQL insert/index/commit, publication validation, consumer queries and
handoff phases separately. Also record marginal blocks/rows per second, lag,
RSS/heap, database/index/WAL bytes, I/O latency/throughput, CPU, queue depth and
cold/warm cache behavior. Compare equal pins, data ranges and warmed state; never
interpret cumulative counters as rates or interrupted runs as timings.

Use explicit batch/queue/pool/memory/disk bounds and wall-clock timeouts, bounded
workers (Gradle `--max-workers=1`), live progress and cancellation/drain behavior.
Stop or backpressure before disk/WAL reserve exhaustion. Preserve existing Bean
and Kalxas workload headroom. The October 14 free-space/RAM samples and rotating
disks guide placement experiments, not capacity guarantees. No faster/smaller
claim or full-history sizing follows from source inspection or a sampled fixture.

##### Smallest runnable slice and executable acceptance lanes

The first slice is one authenticated historical cNIGHT create→spend and
registration→deregistration window, with full origin dependencies and a frozen
real source head H providing the follower's actual k/time context. Export exact
block bytes through K-H's supported seam, project the needed SQL rows, and use the
unmodified `generate-c-night-genesis` public command plus exact N-CN queries against
both adapter and independent db-sync. This proves that slice only. Do not replace
it with a synthetic dictionary or a new custom follower that returns the expected
answer. For the public genesis command, retain all earlier relevant history from
its actual starting position; a window lacking that closure can pass only the
SQL subtest. Pick a real fixture by on-chain hashes; the existing generic
Conway/Byron fixtures are codec inputs, not proof that they contain these events.

| Lane | Concrete executable work and acceptance |
| --- | --- |
| A0 — immutable seams and schema | Verify effective preset/CLI/env configuration and raw candidate-cache k equality, network/genesis/clock identity, Kalxas/Bean artifact tuple/checksums and needed facade methods; record actual export source identity, genesis/floor/head and real fixture byte hashes. Initialize disposable standard db-sync 13.7.2.1 from authenticated history, introspect relation columns/domains/indexes and capture actual row decodes. Report unavailable APIs/coverage as blocking gaps. |
| A1 — first authentic vertical | Project the real frozen window/dependencies and source-head context; execute every N-CN event/bounds query through the pinned sqlx types and public cNIGHT genesis command on both databases. Compare Plutus data, references, quantities, timestamps, event order and resulting genesis state/cursor. Require nonempty intended create/spend/registration/deregistration events. |
| A2 — complete six-consumer contract | Add real council and technical-committee changes, permissioned/registered candidates, complete E−2 pool snapshot and consensus nonce, bridge metadata/transfers and block/RPC queries. Execute every inventory row and actual normal cold/warm follower paths under intended SELECT-only runtime role. Missing legitimate events need a separate real fixture, not invented rows or disabled checks. |
| A3 — recovery and rejection | Replay authentic alternate-fork block captures through actual ingress/staging, rollback/reconnect and restart at forced precommit/postcommit points. Test duplicate delivery, wrong genesis/magic, wrong hashes/parent, stale cursor, before-floor/gap, truncated/invalid CBOR, missing datum/input/dependency, partial epoch slice/nonce, reassigned asset ID, missing/mismatched raw `CARDANO_SECURITY_PARAMETER`, wrong/default/CLI-overridden effective network configuration and startup index/schema failures. Published readers must retain one generation and errors must stay observable. |
| A4 — actual historical node replay | Run a disposable unmodified Midnight 1.0.400 archive node, no mainchain mocks or skipped inherent checks, against the adapter generation and independently against standard db-sync with equal chain preset/fixture/pins. Compare imported mainchain references, candidate/governance/bridge/cNIGHT state and accepted/rejected Midnight blocks, including the historical issue-2229 boundary. A1/A2 SQL equality alone does not pass A4. |
| A5 — live protocol and generation turnover | In separately authorized disposable infrastructure, use the actual Bean/Kalxas public protocol/export seam and standard db-sync reference; prove negotiation, retained historical bytes, intersection, reconnect and rollback, then cold generation activation with no surviving old sessions/caches. Measure full catch-up/freshness/outage at real scale; require current stable hash/height agreement and sustained unmodified node imports. Only this can qualify continuous service. |

Executable public command shape, once A0 provides disposable databases, a pinned
node binary/resources and protected PostgreSQL service profiles (commands are a
recipe, **not executed evidence**):

```sh
export CFG_PRESET=mainnet CARDANO_SECURITY_PARAMETER=2160
export SHOW_CONFIG=true SHOW_SECRETS=false
psql service=midnight_adapter_fixture -v ON_ERROR_STOP=1 -f query_inventory.sql
psql service=midnight_dbsync_reference -v ON_ERROR_STOP=1 -f query_inventory.sql
CFG_PRESET=mainnet midnight-node generate-c-night-genesis \
  --cardano-tip "$fixture_reference_hash" \
  --cnight-addresses "$pinned_cnight_addresses" --output "$adapter_result"
CFG_PRESET=mainnet midnight-node generate-federated-authority-genesis \
  --cardano-tip "$fixture_reference_hash" --output "$adapter_federated_result"
CFG_PRESET=mainnet midnight-node generate-permissioned-candidates-genesis \
  --cardano-tip "$fixture_reference_hash" --output "$adapter_candidates_result"
CFG_PRESET=mainnet midnight-node generate-ics-genesis \
  --cardano-tip "$fixture_reference_hash" --output "$adapter_ics_result"
```

For Preprod, select `CFG_PRESET=preprod` and the same pinned raw
`CARDANO_SECURITY_PARAMETER=2160`, with Preprod's own genesis/resources/clocks.
For each command above and the normal-node route, verify the captured effective
configuration and separately read raw k satisfy the equality checks above before
accepting results. These exports are recipe requirements, not executed checks.

`query_inventory.sql` is a proposed implementation test fixture, not a file
currently shipped here: mechanically retain the exact pinned SQL/bind parameters
above, with reference hashes/addresses/epochs supplied by authentic fixture
configuration. The same pinned binary commands must run once per database with
its protected `DB_SYNC_POSTGRES_CONNECTION_STRING`, equivalent resources and
separate output paths. Confirm names/options with that actual binary's `--help`;
never expose connection strings in logs. Bound each run with the existing timeout
wrapper and preserve live progress. Then run the actual normal archive-node route
for A4/A5; CLI genesis output is not substitute evidence for block import.

Add an exact-source stable-epoch control with the latest block's k-behind row
missing but an older qualifying pair retained, and a second control with no
qualifying pairs. Expect the respective older-pair result and `None` from SQL;
independent coverage/readiness must reject the intentional history gap in both
cases rather than treating fallback as proof of complete projection.

Use existing Make/integration drivers and status notes when these lanes land;
add small discoverable targets then, not a new workflow/ledger now. Unit controls
may inject deterministic faults into genuine captured data to prove rejection,
but do not relabel altered blocks or synthetic protocol peers as live history.
Compare semantic identities rather than arbitrary oracle surrogate IDs; compare
ordered rows only for defined order, exact bytes/hash and amounts, full decoded
consumer state, exit/error behavior and persisted cursors. A disagreement is a
failure to diagnose, not grounds to weaken the oracle or independent assertions.
No lane may pass with disabled/ignored mainchain checks, empty required tables,
synthetic current balances, silently skipped corrupt blocks or partial ledger
facts. This specification records planned work; no A0–A5 outcome is yet proven.

Earlier scoped [GPT-6 Astra source acceptance](critical-review/midnight-native-integration-2026-10-14/remaining-source-astra-review.txt)
is preserved verbatim. It covers the consequential compiler/frontend/service
and driver changes; execution evidence above qualifies runtime outcomes.
No source-review verdict alone establishes a build, proof or deployment.

R6 concludes **keep the deployed v8 pins and current native compiler path**.
MinoCrab at `7e7f8c3d6688d439187dc73e7ad744a8f29a101b` is a Rust eDSL,
not a Compact source compiler; its ledger9/ZKIR3 stack is distinct from
CABOL's ledger8/IR2 stack. A matched experiment was not executed. Its published
benchmarks establish no CABOL performance or equivalence claim. A future
comparison needs separate Rust/Compact source paths and their own compatible
SDK/proof stacks; it does not automatically retarget existing deployments.
Primary pins/API research:
[MinoCrab source](https://github.com/sig-net/minocrab/tree/7e7f8c3d6688d439187dc73e7ad744a8f29a101b),
[Minokawa source](https://github.com/LFDT-Minokawa/compact/tree/39a2dfb78bc15644d7a86b87fca830eaeea5af09).

R7 recovered both preserved dirty author worktrees. Their exact reviewed WIP
was archived as `midnight/archive-f-karda-20261014` (`26c1879e4`) and
`midnight/archive-f-cardalog-20261014` (`dcfa2fb1f`). The original author
branches remain at their old tips; both clean worktrees were normally removed.
No stale shared-support regression was merged. Eight finished Muse worktrees
were normally retired with their branches retained; the readiness author was
briefly recreated for its actual SDK address fix. Four redundant root-owned
Dune edits were preserved in `midnight/archive-remaining-design-{adabasic,pascard,karda,cardalog}-20261014`.
The untracked retarget recipe notes were preserved byte-for-byte under ignored
`build/control/recovery/retarget-comparison/` before retirement. After final
author fixes and local qualification, all nine remaining task worktrees were
normally retired (including the recreated readiness author). All branch tips
remain; only the canonical Midnight integration worktree remains registered.
The owned local node/indexer and official proof server were stopped and
removed after qualification; their private chain data and journals remain.
Nothing was pushed; master remains unchanged.

One retirement mistake deleted the ignored service-author
`build/wallet-recovery.md` before it was preserved. Its original bytes were
not recovered. The original author reconstructed and reverified these useful
facts without printing secret values: durable profiles live under
`/Users/angerman/.local/share/cabol-midnight-product-acceptance-20261003/profiles/{preprod,devnet}.json`,
with corresponding `secrets/{network}-seed.hex` and
`secrets/{network}-password.txt` references, all mode 0600; durable state
directories are mode 0700. Both public addresses re-derive through the pinned
SDK. Preprod is
`mn_addr_preprod12mekyplhc3s8k6z762mjv2jvcslkn7exhw43twgcu6d03j2zgwms2g8hu7`,
matching historical G5. Durable devnet is
`mn_addr_undeployed1nqhdatus5d6tvye57q854kdrs6ur2ytsl8yaygzfsdy2e3tvtmesdcgp8m`.
These facts establish recoverable wallet references, not current funds.
The current local qualification used the separate genesis wallet recorded in
its receipt. Historical Preprod metrics were inconclusive; a bounded sync
ended without a completion record. No current funding claim follows.

### R2 complete map source proposals

These four complete proposals received GPT-6 Astra source-design review with
its corrections below. The user approved all four on 2026-10-14; implementation retains the
existing Boolean/privacy forms. Entry names are examples. Any nonempty set of
supported entries is allowed, including repeated shapes; independently scoped
parameter names retain distinct declaration IDs and collision-free native names.
All routes use exactly `CABOL_MIDNIGHT_MAP_READS=1`. No constants, computed
keys/values, extra queries, witnesses or branches enter this C1 slice.

#### AdaBasic map proposal

```basic
CONTRACT BalanceMap
TARGET MidnightZkirV1
LEDGER Balances AS MAP<BYTES32, UINT64> INITIAL EMPTY-MAP
VALIDATOR InsertAndRead
    ARGUMENT AccountKey AS BYTES32
    ARGUMENT NewBalance AS UINT64
    WRITE Balances(AccountKey) := NewBalance WITH DISCLOSURE
    RETURN Balances(AccountKey)
END VALIDATOR
VALIDATOR ReadBalance
    ARGUMENT AccountKey AS BYTES32
    RETURN Balances(AccountKey)
END VALIDATOR
END CONTRACT
```

#### PasCard map proposal

```pascal
program BalanceLedger;
target MidnightZkirV1;

ledger balances: Map<Bytes32, Uint64>;

circuit insertAndRead;
params accountKey: Bytes32; newBalance: Uint64;
begin
  MidnightV1.insert(balances, accountKey, newBalance) with disclosure;
  return MidnightV1.read(balances, accountKey)
end;

circuit readBalance;
params accountKey: Bytes32;
begin
  return MidnightV1.read(balances, accountKey)
end.
```

#### Karda map proposal

```q
imports:`MidnightV1;

balances:MidnightV1.ledgerMap[`balances;MidnightV1.emptyMap[]];

storeAndRead:{[k;v]
  ins:MidnightV1.disclosedInsert[`balances;k;v];
  MidnightV1.insertThenRead[ins;`balances;k]
};

readBalance:{[k]
  MidnightV1.mapRead[`balances;k]
};

storeEntry:MidnightV1.mapEntry[`store;storeAndRead;MidnightV1.params[MidnightV1.publicBytes32[`k];MidnightV1.publicUint64[`v]]];
readEntry:MidnightV1.mapEntry[`read;readBalance;MidnightV1.params[MidnightV1.publicBytes32[`k]]];
MidnightV1.export[`store;storeEntry];
MidnightV1.export[`read;readEntry];
```

#### CardaLog map proposal

```prolog
:- module(balances_map, [read_balance/1, insert_and_read/2]).
:- use_module(midnight_zkir_v1).
:- target(midnight_zkir_v1).
:- new_ledger(balances, map(bytes32, uint64), empty_map).

:- predicate(read_balance/1).
:- argument(read_balance/1, 1, bytes32, in).
:- determinism(read_balance/1, det).
:- public_input(read_balance/1, 1, key, bytes32).
:- read_after_success(read_balance/1, balances, key(argument(1)), once).
:- entry(read_balance/1, uint64).

:- predicate(insert_and_read/2).
:- argument(insert_and_read/2, 1, bytes32, in).
:- argument(insert_and_read/2, 2, uint64, in).
:- determinism(insert_and_read/2, det).
:- public_input(insert_and_read/2, 1, key, bytes32).
:- public_input(insert_and_read/2, 2, amount, uint64).
:- write_after_success(insert_and_read/2, balances, insert(argument(1), argument(2)), once, disclosed).
:- read_after_success(insert_and_read/2, balances, key(argument(1)), once).
:- entry(insert_and_read/2, uint64).

% Universal Horn facts, specialized at validated ground entry calls.
read_balance(Key).
insert_and_read(Key, Value).
```

Both PasCard entries return the typed map read; its absent initializer means
an empty map by this map declaration contract. AdaBasic returns the indexed
read. Karda binds the disclosed insert action and consumes it exactly once in
`insertThenRead`; that binding does not itself mutate the ledger.

CardaLog's two universal Horn facts have one solution for every validated,
fully ground input tuple. An absent ledger read can reject after that relation
success; it is not an empty-relation success or a predicate-failure shortcut.
The map checker admits only one alpha-equivalence class of linear named-variable
head facts with empty bodies and all positions `in`, collapsing alpha-renamed
duplicates. Missing facts, constants, repeated variables, output positions and
clause bodies refuse. Typed public runtime inputs are validated before effects.
The existing finite planner starts with no head bindings and rejects these
variable facts; a narrow call-grounded map admission must preserve its general
safety rules rather than weakening them or enumerating the Uint64 domain.
Insert effects precede same-key read effects; reversed effects refuse, while
clause order and duplicate-fact order do not change the result or effect count.

## Native map completion

### N0 Establish the reproducible native baseline

Use the active `midnight/native-zkir-next` checkout. Preserve the selected
ledger-v8 revision `b3551952593f44e82308ca4802bfb849453ea199`, ZKIR tools 2.1.0,
serialized IR 2.0 and the current SDK/runtime locks. Record the implementation
candidate and exact tools for the new checks. The historical G5 source pin
stays historical; qualify the actual current source used by each new test.

The baseline now has a dedicated `nix develop .#midnight-proof-adapter` shell
with Rust 1.95.0, the locked upstream graph and bounded Make wrappers.
Keep that graph fixed, use an explicit task build directory and wall-clock
timeout, and restore only caches needed by active work. The retired cache
archive was intentionally deleted.

Trace a current map source through public `cabol check` and `cabol compile`,
the product ABI, execution IR, native candidate, serialized artifact and SDK
proof payload. Record where it is currently accepted, rejected or unqualified.
M2b candidate readiness and the remaining M5 flag are distinct: there is no
`CABOL_MIDNIGHT_MAP_READS` gate in the current source. Establish this behavior
before changing promotion policy. Keep an ordinary scalar contract as the
compatibility control.

**Exit:** a repeatable tool path, existing Rust boundary tests, current public
route behavior, and an affected-test baseline. Tool setup failures are blockers
to the affected proof check, never evidence of semantic rejection.

### N1 Bind transcript claims to the actual ledger layout

Resolve the cell-binding gap in
`Backend.replay_transcript_program_failures`: it currently matches
`Transcript_map_read { cell = _; ... }`. Derive the expected cell from the
live ABI/execution layout and the circuit's resolved declaration. Validate its
full encoding alongside the selected key and claimed value; do not infer it
from an untrusted replay name or caller-supplied slot.

Add a two-map regression where both cells contain the same key and value:
changing the claimed cell must fail despite unchanged key/value checks. Cover
wrong cell width, out-of-range cells, changed slot ordering, wrong opcode,
wrong key, wrong claim and a missing required binding. Retain the established
absent-read abort semantics.

Capture a real upstream transcript using a key such as bytes `00..1f` and its
reverse. Compare public field ordering and bytes against CABOL's builder;
uniform `ab..ab` keys cannot discriminate every packing mistake. Extend the
builder test through its public entry point with multi-byte values and
`2^64-1`, plus off-by-one/overflow controls. The current wide test edits an
existing replay; the missing builder leg must generate the replay itself.

**Exit:** independent packing/layout expectations, the old mistaken-cell path
reproduced and fixed, and builder-produced wide values validated without host
integer truncation or hand-edited expected outputs.

### N2 Complete E4 in the Rust audit adapter

Keep the native SDK proving path and the Rust audit/replay adapter distinct.
The ordinary product uses the SDK path; the audit adapter supplies an
additional real proof client. Extend the adapter without rerouting product
compilation or reenrolling archived July proof stacks.

Design an explicit map request/profile before changing its frozen v1 request.
Preserve the certified commit boundary and its refusal behavior. Enroll the
new map boundary with exact circuit/artifact identity, supported operation
vocabulary, ledger cell layout, argument widths, transcript order, key location
and output contract. If the new request needs a version, make that version
explicit; arbitrary circuits must not enter by relaxing fixed digest checks.

Use the pinned upstream operation/`FieldRepr` definitions for full public
transcript inputs and outputs. Preserve private inputs, communications binding,
randomness and skip checks according to upstream semantics. Use existing
cryptographic libraries and the SDK serializer; this task adds no cryptographic
primitive or private map proof ABI.

Compare Rust, OCaml and SDK/gather results against the pinned independent
capture. Exercise actual preimage checking and proving, then verify the proof.
Cover rejected malformed programs, cached flag/path/order changes, incorrect
claims, wrong artifacts and unsupported boundaries. An encoder round trip or
successful mock runner does not establish a proof result.

**Exit:** locked adapter build/tests, an authentic enrolled map proof verified
with the selected keys, and discriminating negative controls. Keep private
witnesses, wallet material and proving preimages outside committed evidence.

### N3 Complete M4 replay and golden coverage

Extend the existing fixtures into the following matrix using the public source
and runtime paths:

| Case | Required result |
| --- | --- |
| C0 scalar control | Existing scalar transcript and native behavior preserved |
| C1 map insert then present read | Correct state/result, real proof check/prove, verify-mode replay match |
| Changed claimed read or changed ledger state | Reject at the appropriate check/verify boundary |
| C2 member-guard behavior | Pinned op semantics and member-lie rejection; no unapproved source-level member syntax |
| C3 absent key in empty or nonempty map | Gather abort before proof payload; no synthesized default value |
| Repeated inserts and multiple map cells | Distinct generation wires, correct cells/order and final state |
| Wide/asymmetric values and malformed replay | Exact encodings where valid; located, stable refusals otherwise |

Pin captured op programs, IR public-input ordering and the relevant digests.
Goldens are independent expectations from the reference capture. Source-text
matches and reconstructed dictionaries do not count as runtime equivalence.
Use verify-mode replay with its recorded gas convention; do not confuse a
resource failure with a semantic rejection.

Member checks already exist in JS ledger accessors. A new CABOL member-check
construct remains a separate language design decision. Generic Plutus DATA
identity/transcript lowering also remains open; resolved field widening does
not mean arbitrary DATA maps are supported.

**Exit:** the supported map subset has authentic positive/rejection evidence,
canonical replay fixtures and preserved scalar compatibility.

### N4 Complete M5 and qualify the supported map subset

N4 promotes exactly one opt-in C1 subset through the ordinary CABOL product
route. Both source admission and runtime loading require the exact value
`CABOL_MIDNIGHT_MAP_READS=1`. The checked capability is derived from the actual
package ABI and execution IR and validated before SDK providers are contacted.
The admitted contract has one initially empty `Map<Bytes32, Uint64>` cell and
either a public one-`Bytes32`-argument read-only entry or a same-key
`Bytes32`/`Uint64` insert-then-read entry; both return `Uint64`. Additional
witnesses, branches, queries, raw `Data`, multiple cells, and family map forms
remain outside this subset. Unsupported inputs refuse before provider work.

The public qualification run used the production CLI, package descriptor
checker, installed runtime and SDK. It completed two accepted native proofs
with strict local ledger verification, the empty read, exact absent-key
`REJECT` with unchanged state, and readback of the asymmetric value `171205`.
Compilation still reports `proofVerified: not-requested`; proof and runtime
outcomes are recorded separately. The run used a localhost proof server and did not submit a transaction or
contact chain RPC services. See the [public C1 qualification record](critical-review/midnight-native-integration-2026-10-14/c1-public-qualification.json).

Re-run with a profile, installed runtime share directory, generated C1 audit
bundle and a new private directory outside Git:

```bash
MIDNIGHT_C1_PROFILE=/absolute/profile.json \
MIDNIGHT_RUNTIME_ROOT=/absolute/runtime/share/cabol/midnight \
MIDNIGHT_C1_AUDIT_ROOT=/absolute/c1-audit-bundle \
MIDNIGHT_C1_PRIVATE_DIR=/absolute/private/fresh-c1-run \
MIDNIGHT_C1_REPORT=build/midnight-c1-public/results.json \
  python3 /absolute/integration/scripts/midnight/workflow.py heavy \
    --control-dir /absolute/integration/build/midnight-workflow-20261014 \
    --seconds 2500 -- nix develop -c make test-midnight-c1-public
```

The Make target bounds the build and qualification runner. Private proof inputs
and runtime state stay in the supplied private directory; the public report
contains qualification results, not witness bytes. Exact proof-server 8.0.3
service qualification remains open: the local server was 8.1.0 against a
profile pinned to 8.0.3. A network map deployment requires a separate authorized
step. Wider scalar/map support and family map syntax remain future work.

## One shared Midnight interface

Ordinary native compilation already follows
[`Midnight_product_commands.lowered/compile`](../src/midnight_product_commands.ml)
into [`Direct_lifecycle.compile`](../src/midnight/direct_lifecycle.mli).
That lifecycle owns execution IR, serialization, keys, package validation and
atomic publication. Reuse it. The existing
[`Backend.compile_ir_to_directory`](../src/midnight/backend.mli) is legacy/audit
orchestration and must not become the new family product route accidentally.

[`Midnight_ir`](../src/midnight/midnight_ir.mli) is a useful existing seam but
embeds CABOL picture/usage/map/operand types and expression strings
`source`, `compact` and `compact_checked`. The direct planner reparses those
strings. A family adapter must not manufacture CABOL AST nodes or construct
these expression strings independently.

Introduce a small checked Midnight contract input with explicit value types,
resolved declaration references, storage classes, entry arguments, state effects
and original source spans. Initially admit Boolean values and a single public
ledger cell. Use one shared compatibility adapter into today's Midnight IR;
keep its internal rendering private and validate its translation. Grow this
boundary when a concrete contract requires bytes, witnesses or maps. A full
backend rewrite is not a prerequisite.

```mermaid
flowchart LR
  F[Language parser and checked language IR] --> T{Selected target}
  T -->|Cardano| C[CPS and compile_from_cps]
  C --> U[UPLC and source map]
  T -->|Midnight adapters proposed| M[Checked Midnight contract input]
  M --> A[Shared admission and compatibility adapter]
  A --> L[Existing Direct_lifecycle]
  L --> Z[Native ZKIR bundle and SDK runtime]
```

Shared admission validates declaration and circuit names, types/widths,
initializers, slot layout, effect ordering, bounded control flow and target
capabilities before native artifact generation. Preserve the product path's
ABI/exec and native eligibility checks. Admission cannot trust a frontend's
empty diagnostics list. The first public-state slice rejects witnesses and
callbacks explicitly; privacy support then adds the existing CABOL taint and
disclosure laws as shared checks.

Move the Boolean CABOL reference through this boundary before adding another
frontend. Existing CABOL capabilities outside the narrow input continue through
their existing checked lowering and native lifecycle. Expand the shared input
before migrating each further capability; the first interface must not reject
shipped bulletin-board, privacy, wider scalar or map contracts. Use those existing
examples and compiler diagnostics as regression controls. Family adapters have
no unchecked fallback when the shared input refuses a feature. Preserve product
artifact names, version rules, package checks and atomic publication.
Each frontend retains its own parser, resolution, typing, bounds and idioms;
target selection precedes Cardano-specific context/CPS elaboration.

Extract frontend-neutral admission and compile services from the application-only
`Midnight_product_commands` modules into a reusable library. The service accepts
the checked Midnight input plus source provenance and resolved tool/profile
configuration; language CLIs remain thin callers. Keep the library independent
of frontend parsers and avoid dependency cycles. Reuse existing SDK/runtime and
tool resolution so each frontend does not acquire a separate provisioning or
package-validation path.

## Language family rollout

### F0 Agree the smallest public language contract

The first contract has one public Boolean ledger cell, `accepting`, initialized
false, and one public Boolean argument, `proposed`. It rejects when both values
are equal; otherwise it explicitly writes `proposed` to `accepting` and returns
unit. In `(state, proposed)` order, the truth table is: `(false,false)`
rejects, `(false,true)` writes true, `(true,true)` rejects, and `(true,false)`
writes false. This is the behavior of this contract, not a universal admission
rule for every Boolean program. No signer,
Cardano purpose, callback, witness, private value, or map is part of this slice.

CABOL already has the required current forms: `PIC BOOLEAN VALUE FALSE`,
`PIC BOOLEAN` linkage arguments, equality control, explicit persistent `MOVE`,
and `EXIT-CIRCUIT` for unit return. This reference needs no new CABOL syntax:

```cabol
IDENTIFICATION DIVISION.
CONTRACT-ID. BOOLEAN-LEDGER-TRANSITION.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01  ACCEPTING PIC BOOLEAN VALUE FALSE.

LINKAGE SECTION.
01  RUN-INPUTS.
    05 PROPOSED PIC BOOLEAN.

PROCEDURE DIVISION.
ENTRY-POINT TRANSITION USING PROPOSED.
    IF ACCEPTING EQUAL PROPOSED
        REJECT-TRANSACTION BECAUSE "STATE IS UNCHANGED"
            CODE "BOOL-UNCHANGED"
    END-IF.
    MOVE PROPOSED TO ACCEPTING WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT BOOLEAN-LEDGER-TRANSITION.
```

`WITH DISCLOSURE` is CABOL's current spelling for publishing a ledger write.
It describes the public state effect here; this example has no private witness
or private-to-public disclosure flow. The input and cell are statically Boolean,
so no 0/1 encoding guard is needed. The reference uses the existing Midnight
target and entry spellings already present in shipped CABOL fixtures; establish
this exact state transition through the public CABOL route before claiming it
qualified.

The other four examples were public syntax proposals approved on 2026-10-13.
Their Boolean subset is now implemented and qualified as recorded above.
Their outer structures follow each language's locked contract idiom: AdaBasic's
`CONTRACT`/`TARGET`/`VALIDATOR`; PasCard's `program`/`params`/`begin`/`end.`;
Karda's q-style named bindings, lambda, module call and explicit export; and
CardaLog's Prolog module/directives, uppercase variables and clauses. Only the
Midnight target, public ledger declaration, write effect, and unit-returning
entry behavior are new.

AdaBasic proposal. `IF` has both arms and `END IF`, as required by the current
AdaBasic control-flow form; the target, ledger, argument and return declarations
are proposed extensions:

```text
CONTRACT BooleanLedgerTransition
TARGET MidnightZkirV1
LEDGER Accepting AS BOOLEAN INITIAL FALSE
VALIDATOR Transition
    ARGUMENT Proposed AS BOOLEAN
    IF Accepting = Proposed THEN
        REJECT "STATE IS UNCHANGED"
    ELSE
        WRITE Accepting := Proposed
        RETURN UNIT
    END IF
END VALIDATOR
END CONTRACT
```

PasCard proposal. The program's `params` is the named entry's public argument;
the entry result and public effect are new Midnight forms inside the Pascal
program shell:

```text
program BooleanLedgerTransition;
target MidnightZkirV1;
circuit transition;
ledger accepting: Boolean := False;
params proposed: Boolean;
begin
  require(accepting <> proposed);
  MidnightV1.write(accepting, proposed);
  return unit
end.
```

`circuit transition;` is a proposed explicit entry name; it makes the Pascal
program's contract and public circuit identity unambiguous.

Karda proposal. The policy remains a q lambda and returns a typed write action;
the Midnight entry combinator consumes that action once and returns the
contract's unit result. There is no Haskell-style `do` block or unit literal in
the Karda policy:

```text
imports:`MidnightV1;

transitionLogic:{[current;proposed]
  require["STATE IS UNCHANGED";current<>proposed];
  MidnightV1.write[`accepting;proposed]
 };

transition:MidnightV1.booleanTransition[
  `accepting;0b;transitionLogic
 ];
MidnightV1.export[`transition;transition];
```

`MidnightV1.write` and `booleanTransition` are proposed typed adapter calls.
The adapter maps the Boolean write action to the contract's unit result, while
Karda continues to use its own scalar and array types.

CardaLog proposal. The pure relation contains the two changed-value cases;
same-value transitions have no matching clause and reject when relation
evaluation fails. New entry directives bind argument 1 to the current value of
ledger `accepting`, bind argument 2 to the public Boolean input `proposed`, and
write argument 2 to `accepting` exactly once after the relation succeeds. The
relation itself has no mutation, so clause evaluation order cannot duplicate or
partially apply a write. Predicate, argument type/mode and determinism
declarations follow the sanctioned CardaLog directive style; the target,
ledger, binding, write and entry declarations are proposed extensions. The
module/export, `use_module`, uppercase variables and period-terminated Horn
clauses follow the locked CardaLog form. There is no negation-as-failure or
unbound lowercase atom:

```text
:- module(boolean_ledger_transition, [transition/2]).
:- use_module(midnight_zkir_v1).
:- target(midnight_zkir_v1).
:- predicate(transition/2).
:- argument(transition/2, 1, boolean, in).
:- argument(transition/2, 2, boolean, in).
:- determinism(transition/2, semidet).
:- new_ledger(accepting, boolean, false).
:- ledger_argument(transition/2, 1, accepting).
:- public_input(transition/2, 2, proposed, boolean).
:- write_after_success(transition/2, accepting, argument(2), once).
:- entry(transition/2, unit).

transition(false, true).
transition(true, false).
```

`target/1`, `new_ledger/3`, `ledger_argument/3`, `public_input/4`,
`write_after_success/4`, and `entry/2` are proposed directives whose exact
spellings and semantics were approved by the user on 2026-10-13. The existing-style
`argument/4` and `determinism/2` declarations type and constrain the pure
relation. `ledger_argument/3` supplies its first argument from the current
ledger value; `public_input/4` supplies the second argument from the public
Boolean input. `write_after_success/4` stages the second argument as the new
ledger value once, only after deterministic relation success. The two relation
facts do not depend on clause enumeration order.

The tradeoff is deliberate: source target selection and state effects become
reviewable in each frontend, at the cost of a small additive syntax surface.
A CLI-only target would leave ledger layout and the entry effect hidden from the
source contract. An implicit “last assignment writes” rule would hide mutation
and is not proposed. The source target and CLI-selected target must agree before
the compiler chooses an elaboration path. A Midnight selection must happen
before Cardano-specific context/CPS elaboration; existing Cardano source,
purpose rules, and acceptance behavior remain unchanged. Cardano transaction
signatories do not become Midnight authorization checks.

Semantic controls for this contract are: reject the same-value pairs in the
truth table; reject an integer argument or initializer; reject a second write;
reject a missing or duplicate cell; and reject a source/CLI target mismatch.
These check the agreed contract's behavior. The shared admission layer checks
types, resolved declarations, target capability and effect shape; it must not
require a same-value guard from every Boolean program or recognize only this
contract template.

The implemented frontend-neutral input is
[`Checked_input`](../src/midnight/checked_input.mli). It carries typed Boolean
expressions, resolved declaration IDs, storage classes, ordered statements,
unit entries and original line/column spans. `check` returns an immutable,
abstract checked value. The public
[`Product_service`](../src/midnight/product_service.mli) admits that value before
native generation; the legacy IR conversion is private to the library.

The boundary retains stable resolved declaration IDs, source names, types,
storage classes, argument order, ordered effects, result type and original
source spans. Admission rejects unknown nodes; mismatched initializer/type;
duplicate or unresolved declarations; wrong argument type/order; writes to
anything except the declared public ledger Boolean; multiple writes outside
the first-slice contract; or a non-unit result. It does not infer authorization,
privacy, callback, or hidden-write semantics. The contract's `Reject_if` guard
is checked as part of the Boolean transition's actual behavior, not as a global
Boolean type law.

A single shared compatibility adapter privately translates this checked input
to today's `Midnight_ir` and validates the translation. Frontends must not
construct CABOL AST nodes or `source`/`compact` expression strings. The
reusable service then calls the existing `Direct_lifecycle.compile` path. This
is a narrow typed frontend boundary, not a universal cross-chain IR; existing
CABOL bulletin-board, wider scalar and map contracts retain their current
checked routes until this input models those features.

Migration order: establish the CABOL reference through public check, compile
and runtime; prove source locations and ordered effects survive the checked
adapter; then implement the language forms approved by the user on 2026-10-13 and
review their consequential semantics. AdaBasic and PasCard retain their
current Cardano shells and typed checks. Karda retains its q-shaped expression
and array idioms. CardaLog retains finite, deterministic Horn planning and
rejects ambiguous effects. No new route may turn a checked-only source into a
shipped runtime claim.

Witness storage, private dataflow and disclosure of private values are later,
separate F4 work. That milestone must define its own syntax and privacy rules,
reuse the established witness/hash runtime, and prove private values stay out of
public artifacts and logs. Native maps are a separate increment gated by N1–N4.
Neither capability is implied by this Boolean proposal.

### F1 Introduce the checked boundary through CABOL

Implement the narrow contract input, shared admission and compatibility adapter,
plus the reusable product service. Migrate only the Boolean reference/subset.
Put source provenance, declaration IDs and located diagnostics on this path.
Feed the current native lifecycle; preserve schema checks and truthful compile
status. Verify the CABOL Boolean transition through public check/compile,
installed package execution and native proof/verify-mode behavior when that
execution scope is authorized. No family claim follows from an internal
constructed IR test alone.

**Exit:** one authentic CABOL contract through the new shared boundary, current
scalar/privacy compatibility, and rejection of unsupported/private/target-wrong
inputs to the new boundary. Existing capabilities outside it retain their current
checked path until their own migration slice.

### F2 Add AdaBasic then PasCard

| Language | First adapter | Language-owned checks to preserve |
| --- | --- | --- |
| AdaBasic | Checked Boolean expressions, `If`, `Require`/`Reject`, and the newly agreed ledger write | Typed BASIC declarations, assignment checks, source order and located errors |
| PasCard | The same contract using the agreed Pascal declarations and statements | Pascal nominal/subrange types, declaration scope, definite assignment and source locations |

AdaBasic is the first proposed implementation because its checked core already
has the necessary Boolean/statement vocabulary. It still needs a Midnight
surface and target. PasCard follows through the same backend interface; it
must not take a shortcut through AdaBasic or CABOL source.

For each language, compile the native source using its public CLI and consume
the resulting bundle through the shared SDK runtime. Compare the truth table,
state transitions and rejection outcomes with CABOL. Check original file/line
locations, target mismatches, publication failures and the existing Cardano
compile route. Compare values and effects rather than requiring source-dependent
package hashes to match.

**Exit per frontend:** public check and native bundle compilation, shared runtime
execution, authentic proof/replay of the scalar state contract, and preserved
Cardano behavior. A fixture recognizer or checked-only source is not support.

### F3 Add Karda then CardaLog

| Language | First adapter | Additional semantic work |
| --- | --- | --- |
| Karda | Checked Boolean scalar state and an explicit state-transition result in its array idiom | Preserve shape/alignment, reductions, static cardinality and bounds; reject unbounded or unordered effects |
| CardaLog | Typed finite public state/argument facts and one deterministic derived state effect | Preserve mode, safety, stratification, set semantics and finite planning; reject ambiguous or contradictory writes |

Start with the same single-cell contract. Array and relational analysis runs
before translation into the shared Midnight input. A Karda array is not a
ledger map. A CardaLog relation is not a mutable ledger table, and rule iteration
order cannot define public write order. Define unique effects explicitly.

Existing CardaLog checked-but-unlowered forms remain recorded limitations.
The new target does not imply that every checked rule compiles. It also does
not require completing unrelated Cardano campaigns before implementing a
bounded, fully analyzed Midnight subset.

**Exit per frontend:** the same authentic public compile/runtime/proof criteria
as F2, plus discriminating shape/determinism/duplicate-effect controls.

### F4 privacy source proposals for agreement (2026-10-14)

The user approved all four complete privacy source forms on 2026-10-14.
The shared CABOL vertical and all four frontend references now pass native
compilation, SDK execution and local proof verification as recorded above.
Actual gpt-6-astra reviewed the examples. The consolidation applies its final
text corrections: domain contents and named board guards are reference tests,
not general admission rules; CardaLog uses a generic typed rejecting equality.
The earlier four-language approval covered Boolean transitions only.

All four use three public cells, a fresh zero-argument GET-LOCAL-WITNESS
callback returning exact Bytes32 per invocation, persistent hash with taint
preserved, and explicit disclosed writes in source order. Public messages
accept at most 64 UTF-8 bytes and are zero-right-padded to exactly Bytes64;
keys/hashes are exact Bytes32. A private Boolean rejecting guard is permitted;
private control enclosing public writes or early successful returns is refused.
The source checker resolves ordinary typed declarations, not board names,
particular domains, or fixture-specific patterns. A frontend restriction on
publishing raw witness bytes is proposed here; it is not attributed to the
existing CABOL checker. Existing scalar/wider forms retain their own routes.

A real checked CABOL post/wrong-author/clear vertical precedes these adapters.
Each frontend adapter then produces the same typed Privacy_input directly,
with original source spans and identifiers, while keeping its language idioms.
Maps are a later addition gated on N4 native qualification.


#### AdaBasic privacy proposal

```basic
CONTRACT BulletinBoard
TARGET MidnightZkirV1
LEDGER BoardStatus AS BOOLEAN INITIAL FALSE
LEDGER CurrentMessage AS BYTES64 INITIAL ZERO-BYTES64
LEDGER AuthorKey AS BYTES32 INITIAL ZERO-BYTES32
CONST DomainSeparator AS BYTES10 = "bboard:pk:"
VALIDATOR PostMessage
    ARGUMENT PassingMessage AS MESSAGE64
    IF BoardStatus = TRUE THEN
        REJECT "BOARD IS OCCUPIED"
    ELSE
        DIM LocalSecret AS BYTES32 = GET-LOCAL-WITNESS()
        DIM DerivedKey AS BYTES32 = PERSISTENT-HASH(DomainSeparator, LocalSecret)
        WRITE BoardStatus := TRUE WITH DISCLOSURE
        WRITE CurrentMessage := PassingMessage WITH DISCLOSURE
        WRITE AuthorKey := DerivedKey WITH DISCLOSURE
        RETURN UNIT
    END IF
END VALIDATOR
VALIDATOR ClearMessage
    IF BoardStatus = FALSE THEN
        REJECT "BOARD IS VACANT"
    ELSE
        DIM LocalSecret AS BYTES32 = GET-LOCAL-WITNESS()
        DIM DerivedKey AS BYTES32 = PERSISTENT-HASH(DomainSeparator, LocalSecret)
        REQUIRE DerivedKey = AuthorKey ELSE REJECT "NOT THE AUTHOR"
        WRITE BoardStatus := FALSE WITH DISCLOSURE
        WRITE CurrentMessage := ZERO-BYTES64 WITH DISCLOSURE
        WRITE AuthorKey := ZERO-BYTES32 WITH DISCLOSURE
        RETURN UNIT
    END IF
END VALIDATOR
END CONTRACT
```


MESSAGE64 is the padded public-input type; entry-local DIM bindings never cross entries. DomainSeparator is an ordinary typed Bytes10 constant.


#### PasCard privacy proposal

```pascal
program PrivacyBulletinBoard;
target MidnightZkirV1;

const BoardDomain = "bboard:pk:";

ledger boardStatus: Boolean := False;
ledger currentMessage: Bytes64 := ZeroBytes64;
ledger authorKey: Bytes32 := ZeroBytes32;

witness secretKey: Bytes32;

circuit post;
params passingMessage: Bytes64;
var derivedKey: Bytes32;
begin
  require(boardStatus = False);
  secretKey := MidnightV1.getLocalWitness();
  derivedKey := PersistentHash(BoardDomain, secretKey);
  MidnightV1.write(boardStatus, True) with disclosure;
  MidnightV1.write(currentMessage, passingMessage) with disclosure;
  MidnightV1.write(authorKey, derivedKey) with disclosure;
  return unit
end;

circuit clear;
var derivedKey: Bytes32;
begin
  require(boardStatus = True);
  secretKey := MidnightV1.getLocalWitness();
  derivedKey := PersistentHash(BoardDomain, secretKey);
  require(derivedKey = authorKey);
  MidnightV1.write(boardStatus, False) with disclosure;
  MidnightV1.write(currentMessage, ZeroBytes64) with disclosure;
  MidnightV1.write(authorKey, ZeroBytes32) with disclosure;
  return unit
end.
```


Nominal types, scope and definite assignment remain Pascal rules. Each callback invocation is local to that circuit.


#### Karda privacy proposal

```q
imports:`MidnightV1;

status:MidnightV1.ledgerBoolean[`status;0b];
message:MidnightV1.ledgerBytes64[`message;MidnightV1.zeroBytes64[]];
author:MidnightV1.ledgerBytes32[`author;MidnightV1.zeroBytes32[]];

boardPk:MidnightV1.bytes10["bboard:pk:"];
blankMessage:MidnightV1.zeroBytes64[];
emptyAuthor:MidnightV1.zeroBytes32[];

getWitness:MidnightV1.witnessCallback32[];

post:{[statusNow;proposed]
  require["BB-POST-001";statusNow=0b];
  secret:MidnightV1.fetchWitness[`getWitness];
  key:MidnightV1.persistentHash[`boardPk;`secret];
  w1:MidnightV1.disclosedWrite[`status;1b];
  w2:MidnightV1.disclosedWrite[`message;proposed];
  w3:MidnightV1.disclosedWrite[`author;key];
  MidnightV1.seq3[w1;w2;w3]
};

clear:{[statusNow;stored]
  require["BB-CLEAR-001";statusNow=1b];
  secret:MidnightV1.fetchWitness[`getWitness];
  key:MidnightV1.persistentHash[`boardPk;`secret];
  require["BB-AUTH-001";key=stored];
  w1:MidnightV1.disclosedWrite[`status;0b];
  w2:MidnightV1.disclosedWrite[`message;`blankMessage];
  w3:MidnightV1.disclosedWrite[`author;`emptyAuthor];
  MidnightV1.seq3[w1;w2;w3]
};

postEntry:MidnightV1.entry[`post;post;MidnightV1.params[MidnightV1.ledgerParam[`statusNow;`status];MidnightV1.publicBytes64[`proposed]]];
clearEntry:MidnightV1.entry[`clear;clear;MidnightV1.params[MidnightV1.ledgerParam[`statusNow;`status];MidnightV1.ledgerParam[`stored;`author]]];
MidnightV1.export[`post;postEntry];
MidnightV1.export[`clear;clearEntry];
```


The callback declaration is a descriptor. fetchWitness executes inside each lambda; params explicitly binds ledger and public inputs. seq3 consumes ordered disclosed write actions once.


#### CardaLog privacy proposal

```prolog
:- module(private_bulletin_board, [post_message/1, clear_message/1]).
:- use_module(midnight_zkir_v1).
:- target(midnight_zkir_v1).

% --- Public ledger: all three cells restored ---
:- new_ledger(board_status, boolean, false).
:- new_ledger(current_message, bytes64, zero64).
:- new_ledger(author_key, bytes32, zero32).

% --- Checked zero-arg host callback: declared once, reused across entries ---
:- host_callback('GET-LOCAL-WITNESS', 0, bytes32).

% --- POST entry: pure status guard + typed locals outside the relation ---
:- predicate(post_message/1).
:- argument(post_message/1, 1, boolean, in).
:- determinism(post_message/1, semidet).
:- ledger_argument(post_message/1, 1, board_status).
:- entry_local(post_message/1, passing_message, bytes64, public_input).
:- entry_local(post_message/1, secret_key, bytes32, witness('GET-LOCAL-WITNESS')).
:- entry_local(post_message/1, derived_key, bytes32, derived(persistent_hash("bboard:pk:", secret_key))).
:- write_after_success(post_message/1, board_status, constant(true), once, disclosed).
:- write_after_success(post_message/1, current_message, local(passing_message), once, disclosed).
:- write_after_success(post_message/1, author_key, local(derived_key), once, disclosed).
:- entry(post_message/1, unit).

% --- CLEAR entry: pure status guard + author equality guard + typed locals ---
:- predicate(clear_message/1).
:- argument(clear_message/1, 1, boolean, in).
:- determinism(clear_message/1, semidet).
:- ledger_argument(clear_message/1, 1, board_status).
:- entry_local(clear_message/1, secret_key, bytes32, witness('GET-LOCAL-WITNESS')).
:- entry_local(clear_message/1, derived_key, bytes32, derived(persistent_hash("bboard:pk:", secret_key))).
:- require_after_success(clear_message/1,
     equal(local(derived_key), ledger(author_key)), "BB-AUTH-001").
:- write_after_success(clear_message/1, board_status, constant(false), once, disclosed).
:- write_after_success(clear_message/1, current_message, constant(zero64), once, disclosed).
:- write_after_success(clear_message/1, author_key, constant(zero32), once, disclosed).
:- entry(clear_message/1, unit).

% --- Pure finite relations: ground Boolean facts only, order-independent ---
post_message(false).
clear_message(true).
```


Pure finite relations evaluate against live ledger-bound Boolean arguments. After success, locals fetch and derive in declaration order; require_after_success checks a typed Boolean condition before ordered writes. Failed relations use generic relation-failure diagnostics unless source explicitly declares a code. No predicate name supplies a board-specific code. Set semantics do not duplicate effects.


The reference checks are: initial vacancy and zero cells; successful post with
the declared domain; occupied-post refusal; wrong-author clear refusal with
unchanged public state; correct-author clear resetting all three cells. General
negative checks cover wrong widths/types, missing disclosure, unsupported
callbacks, use before assignment, cross-entry locals, private control of public
effects, and ambiguous/contradictory CardaLog effects. Hash domain contents and
board-specific guard identity are checked only by the reference fixture.


### F4 Expand privacy then native maps

First port the current bulletin-board behavior: local secret witness, domain
separated persistent hash, disclosed message/author commitment, wrong-author
rejection and clear. Use existing hashing/witness runtime implementations.
Make storage, witness visibility and disclosure explicit in each source
language. Validate private dataflow, private control over public effects,
private returns and host callbacks centrally. Witness data must not enter
public artifacts or diagnostic logs.

Next expose only the map subset qualified by N1–N4: bounded typed keys/values,
insert/present-read and existing absent-read behavior. Teach each frontend its
own storage/effect syntax while sharing slot layout, transcript programs and
proof validation. Add language-native bounded operations only when their
compiled proof and resource behavior is established.

Treat arithmetic, dynamic arrays, richer records/ADTs, generic DATA maps and
membership source constructs as subsequent capability slices. PasCard's
truncating `div/mod` and AdaBasic's floor division/mod are different contracts;
both currently use arbitrary-size integers. Midnight's existing `Uint<64>`
admission is narrower. Preserve signedness, width, overflow/zero-divisor
behavior and division semantics, or reject unsupported forms precisely.
Field arithmetic and fixed-width bytes remain separate semantic domains.

## Original dependency plan (historical sequence)

This table and the original next-step paragraph preserve the implementation
order before the current results above; N0–N3, the opt-in C1 portion of N4,
F1–F3, and the privacy portion of F4 have since completed for their stated
slices. Remaining scope is listed in the current boundaries and N4 outcome,
not in these historical sequencing notes.

| Work | Depends on | Can proceed independently |
| --- | --- | --- |
| N0 tool path and baseline | Current handoff/pins | F0 source-language design |
| N1 layout/packing fixes | N0 affected baseline | Rust environment setup |
| N2 Rust E4 | N0 tool path; N1 encoding/layout contract | F0 and interface design |
| N3 M4 | N1/N2 for complete audit evidence | SDK-path controls while Rust work completes |
| N4 M5 | N1–N3 | Scalar family work after F1; no family map promotion yet |
| F1 shared interface | F0; stable scalar native service | Map work in isolated ownership |
| F2 AdaBasic then PasCard | F1 and agreed per-language syntax | Second adapter after the first authentic vertical works |
| F3 Karda then CardaLog | Shared interface proven by F2 | Read-only language design and analysis |
| F4 privacy and maps | Prior frontend vertical; map portion also requires N4 | Privacy slice can proceed before family maps |

The first implementation batch is N0 plus N1. Its concrete output is the
working locked Rust tool path, live map admission baseline, corrected
ledger-cell binding and independent packing/wide-builder controls. In parallel,
prepare F0's complete source examples and the narrow checked-input design.
Then finish E4/M4/M5 and prove the first AdaBasic scalar vertical. Expand scope
only after the preceding real contract works.

Use one author per coherent native/adapter change and isolated worktrees for
concurrent writers. Keep the controller responsible for shared interface
choices and serial integration. Luna can handle artifact copying, fixed-format
fixtures, documentation and bounded changes with explicit semantic expectations.
Astra can independently review admission, transcript binding, privacy and
language adapter boundaries. Keep authors through fixes and record the actual
reviewer; older GLM/provider ladders are not current requirements.

Run focused checks for each changed behavior. Existing targets include
`test-midnight-product-ocaml`, `test-midnight-product-schema`,
`test-midnight-product-node`, `test-midnight-unlowered-guard`,
`test-midnight-cli-tokens`, `test-property-midnight`, and the affected frontend's
`test-adabasic`, `test-pascard`, `test-karda` or `test-cardalog`.
`test/test_midnight.exe` has the transcript/replay groups. Add small documented
Make targets for the new Rust/map/family Midnight checks rather than hiding
commands in agent scripts. Prefer `nix develop -c make <target>`, bounded builds
with Dune `-j 1`, sequential OUnit, and explicit compiler/proof timeouts.

Run broad relevant gates once on an integrated candidate at a promotion or
shared semantic boundary. Independent review focuses on changed semantics and
negative controls. Reuse unchanged evidence; documentation-only updates do not
run compiler suites. Keep `USAGE.md` current as real CLI/runtime routes land,
and update this handoff and affected status rows with exact supported subsets.

The user subsequently authorized implementation and driving the concurrent
workflow, and approved the Boolean and privacy source forms. That authorization
covers the compiler/runtime slices recorded here. New chain deployments remain
separate actions; none have been submitted by this implementation workflow.

## Version research and later optimization

MinoCrab is a separate experimental Rust eDSL with direct ZKIR output. Its
[current manifest](https://github.com/sig-net/minocrab/blob/main/Cargo.toml)
selects ledger-v9 and ZKIR-v3, unlike CABOL's deployed ledger-v8/IR2.0 route.
Use it for a bounded later comparison of one identical statement under
compatible, pinned versions. Check transcript, ABI, proof and state semantics
before considering adoption. It is not a dependency of native completion or
family support. [Minokawa hosts Compact](https://github.com/LFDT-Minokawa/compact);
the [September research](critical-review/midnight-worktree-reconciliation-2026-10-13/references/zcode-2026-09-16/MIDNIGHT_FINDINGS.md)
remains dated context.

A ledger/ZKIR retarget is its own compatibility milestone: recapture conventions,
regenerate keys/packages, rerun positive/rejection/verify-mode checks, and keep
existing deployed-source pins intact. Select it from concrete runtime/tool
requirements rather than bundling it into the first family adapter.

Optimization follows instrumentation and comparable measurements. Record circuit
constraints/rows, the proving parameter and ledger/VM gas under the pinned cost
model. Cardano execution CPU/memory units remain Cardano metrics. Compiler
latency, proof latency and wallet synchronization are separate measurements.
Benchmark the same statement, data, pins and warmed state, then validate the
hypothesis against a second measurement. Do not use MinoCrab's published
numbers as CABOL evidence.

## Implementation anchors

- [Native product admission and compile](../src/midnight_product_commands.ml),
  [native lifecycle](../src/midnight/direct_lifecycle.mli),
  [current Midnight IR](../src/midnight/midnight_ir.mli) and
  [direct planner](../src/midnight/direct_zkir_plan.ml).
- [Replay validation and bound ledger cell](../src/midnight/backend.ml),
  [OCaml transcript encoder](../src/midnight/transcript_repr.ml),
  [strict Rust proof adapter](../src/midnight_audit/proof_adapter/src/lib.rs),
  [its pinned dependencies](../src/midnight_audit/proof_adapter/Cargo.toml),
  [existing map replay fixture](../test/golden/midnight/map_read_js/replay.valid.json)
  and [Midnight tests](../test/test_midnight.ml).
- [AdaBasic core](../src/adabasic/basic_core.mli),
  [PasCard core](../src/pascard/pascore.mli),
  [Karda compile route](../src/karda/surface.ml),
  [CardaLog compile route](../src/cardalog/cardalog_main.ml),
  [family semantic decisions](language-family/dossier/01-CONTEXT-DECISIONS-AND-PROVENANCE.md)
  and [current family readiness](language-family/LANGUAGE-READINESS.md).
