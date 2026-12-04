**ACCEPT**

Reviewed immutable green candidate
`61feced272b1057af7c98c37efec39a160730c96`, whose immediate parent is accepted
red `bc0ff695b432d092f2ecd11691bd3144b59b5bfb`. This fresh Astra review is
limited to the closed S1 contract, L01–L08. I read the finite-red protocol,
the measured design at controller commit
`5d256c2eb4981489a8461fd1a763f57456ddda6c`, and the accepted red review at
`ffd9c79b543cc68233a63c4390a52e91c2b8bf66`.

The entire production diff is eight added and five removed lines in
`src/ocaml_inventory.ml`, within the authorized S1 production ACL. The
Makefile and every test are unchanged from the accepted red. The finite
test's SHA-256 remains
`5e2a60c9324c5d5549a0d49e527665fa69c9de87d69fa90e33c58cadcddb1220`.
All other production source files are unchanged. No leaf, fixture, command,
or expected result was substituted or weakened.

The change consumes the constructor projection at the point where the real
compiler-libs AST walker has already selected its matching constructor
payload. It passes that payload and the remaining path to the existing
binding emitter. Previously it passed the selected payload with an extra
`/construct`, causing the producer and checker to project it again and lose
the external origin. Both fresh fact readers now receive the actual
`variable(origin)` payload with an empty remaining path for `selected` in
both specimens. Existing lexical lookup follows the external or local
binding of `origin`.

The diff adds no source-spelling, regex, byte-equality, synthetic-fact,
reconstructed-row, inferred-form, or query-dependent heuristic. It changes
neither the constructor-name matching rule nor binding identities, spans,
visibility, or scopes. When the walker has not selected a constructor
payload, the existing pending `/construct` path remains. The separate
function parameter and function-case binding walkers are unchanged.
Inspection of the changed path and the focused existing constructor/match,
scope, record, tuple, array, lazy and local-shadow checks found no actual
semantic defect or regression. This verdict does not claim coverage beyond
the finite contract and those existing checks.

Independent execution reproduced all eight expected outcomes:

| ID | Observed result | Result |
|----|-----------------|--------|
| L01 | Native exit 0; stdout `external:x\n`; empty stderr | pass-control |
| L02 | Native exit 0; stdout `local:x\n`; empty stderr | pass-control |
| L03 | Dependencies exactly `[("dep:call:external/host.ml:92:104", 92, 104)]`; status `open` | pass |
| L04 | Dependencies `[]`; status `measured` | pass-control |
| L05 | Required calls exactly `[("call:external/host.ml:92:104", 92, 104)]` | pass |
| L06 | Required calls `[]` | pass-control |
| L07 | Diagnostics `[]`; status `open`; accepted measured closure `false` | pass |
| L08 | Diagnostics `[]`; status `measured` | pass-control |

The unchanged harness labels each successful leaf `pass-control`; L03/L05/L07
are the three repaired failures from the accepted red. L07 passes by the
specified composed condition: the real producer row is now open. It does not
claim a standalone validator refusal. The local sibling remains measured
with no external obligation, as required.

The author checkout remained read-only. Independent commands ran in
`/private/tmp/pascard-finite-green-review-uob7nyom/candidate`, except where
stated. All commands below exited 0:

- From `/private/tmp/pascard-finite-green-review-uob7nyom`,
  `git clone --depth 2 --single-branch --branch family/pascard-stage0-finite-green-astra file:///private/tmp/cabol-pascard-stage0-finite-green-astra /private/tmp/pascard-finite-green-review-uob7nyom/candidate`:
  6.388 seconds, with a 45-second subprocess deadline.
- `git rev-parse HEAD HEAD^`: exact candidate and accepted red above.
- `git diff --check HEAD^ HEAD`: empty output.
- `git diff --exit-code HEAD^ HEAD -- tests Makefile`: empty output.
  These three Git commands each had a 10-second subprocess deadline.
- `timeout --kill-after=5s 190s make -j 1 test-finite-red-ordinary-destructuring`:
  eight of eight leaves passed in 7.034 seconds. The target retains its own
  180-second bound. All four setup commands, eight observation commands,
  two native compiler commands and two native executions exited 0 without
  timeout. The fresh helper build was `make -j 1 build` with a 60-second
  deadline. Each observation had a 45-second deadline; each native command
  had a 20-second deadline. Both native compilers emitted only the pinned
  warning 8, with stderr SHA-256
  `181e44a6d55ae8b28c02ea7df1ca3fe235703fb669eeaae1ea1de391b1ee0f01`.
- `timeout --kill-after=5s 120s python3 -B -m unittest -v tests.test_r19_corrections tests.test_r20_corrections tests.test_r21_corrections`:
  all 17 existing tests passed; 28.999 seconds for the command.
- `timeout --kill-after=5s 60s make -j 1 no-oracle`:
  one existing test passed; 0.332 seconds for the command.
- From the controller,
  `timeout --kill-after=5s 60s python3 -B /private/tmp/pascard-finite-green-review-uob7nyom/audit.py`:
  `PASS`. The retained audit checks immutable ancestry and diff scope,
  unchanged tests and other production files, exact leaf order and literal
  oracles, actual observations, all nested command exits and stream hashes,
  actual selected AST bindings, source bytes against their pinned Git blobs,
  fixture bundle, executable hashes, and the fresh helper hash.

There was no setup, import, tool, timeout, parse, invalid-source, or empty-leaf
failure. No full gate or additional seam was run. The tools came from the
active Nix environment; no environment or package installation was needed.

Evidence root: `/private/tmp/pascard-finite-green-review-uob7nyom`.
`commands.json` and its named `.stdout`/`.stderr` files retain the independent
command results. The receipt retains every setup/native/observation argv,
cwd, deadline, exit, complete stream, hash, real fact, real row, expected
projection, observed projection and verdict. The archive contains those
records and the review audit, diff and initial worktree-status snapshot.

| Evidence relative to the evidence root | SHA-256 |
|----------------------------------------|---------|
| `candidate/_build/finite-red-ordinary-pwbiwo0y/receipt.json` | `5fde098e2caf4ba116775c8b19bcbd70b67adda8e52217eebcf23fb38b8ebbc4` |
| `clone.json` | `fbf825d5a53897a4d32f870717db4282fa19bc292b83ea31caf63f93e702b44d` |
| `commands.json` | `fff6abb452c555a7d5d7933e5b45592021093134c514ffc5c7a759f117501f40` |
| `audit.py` | `7c7ba6e094998797b8a2eadeb650feabccb354adc291bd8d0c160459bba087d6` |
| `audit.json` | `a10f4b4229b9439244fce4b19425c658d46cdd4004144a80f9f59e8528e977c7` |
| `statuses-before-review.json` | `c45384b58f93da8b8e88ad1056d1d85d9fc526f8cdba281db24e1db6f18417e5` |
| `candidate.diff` | `f82a5142478bf59e716ee522617ef725106c5d59f6dacce0ef27053e017586a8` |
| `evidence.tar.gz` | `1532f1725696eb0d064a170af25c5c59fce392fcaeecf62d9fb1252b3bb15084` |

The independently built helper SHA-256 is
`c44016d51b2129755cf74715f98c789424dbeeabeea0ab12fb38410f9dfdfcfb`.
The reviewed `src/ocaml_inventory.ml` SHA-256 is
`3a86d6d3217f3f9902c263b65c7ac5c1af6d4d2cf4f1bff8bbd6ca0619ae0298`.

The candidate remains at `61feced272b1057af7c98c37efec39a160730c96` on
`family/pascard-stage0-finite-green-astra`, with empty porcelain status.
The scratch clone also has empty porcelain status. The controller was at
`ffd9c79b543cc68233a63c4390a52e91c2b8bf66` on
`integration/four-language-completion-20260908` before this review-only
commit. Its modified `migration-ledger.json` and the untracked
`CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.goal` and `.plan` were
preserved byte for byte; their SHA-256 values are retained in the status
snapshot. Only this review path is staged and committed. No production,
test, design, held fixture, or author evidence was changed. No push was made.
