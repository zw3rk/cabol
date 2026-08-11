# CardaLog native sample parity: deferred candidate record

Date: 2026-08-11

Evidence-only base: `deeaad35c67677c3b11666487144d4654325fd52`

Rejected-lane base: `a65ef96767ffe5d64860f47e6cd15900cf830317`

Rejected lane: `family/cardalog-sample-native-parity-20260811`

Rejected worktree: `/Users/angerman/Projects/zw3rk/cabol-cardalog-sample-native-parity-20260811`

## Outcome

**DEFERRED. No candidate code was committed, integrated, or pushed.** The two
Luna implementation attempts produced useful bounded-auth evidence work, and
the final functional suites were green. The required cleared-context Sol xhigh
review nevertheless returned `FAIL` at the publication trust boundary. The
candidate remains a dirty forensic worktree only. This dossier copies no
candidate source, test, example, manifest, or matrix change.

The verbatim final review is [SOL-XHIGH-REVIEW.md](./SOL-XHIGH-REVIEW.md).
The earlier binding architecture analysis is
[cardalog-native-sample-architecture-2026-08-11.md](../cardalog-native-sample-architecture-2026-08-11.md).
The governing programme is
[GOAL-FOUR-LANGUAGE-SAMPLE-PARITY.md](../../language-family/GOAL-FOUR-LANGUAGE-SAMPLE-PARITY.md).

This result does not promote the CardaLog native-showcase cell from
`test-only` to `example`. It does not resolve the native runtime-binding law,
change the parity matrix, change any completion counter, or establish that the
rejected publication implementation is safe.

## Manager acceptance gates

The lane had to satisfy all of these gates before a commit was permitted:

1. One immutable bounded-auth preparation supplies exact source, pretty and
   compact UPLC, source map, fingerprint, runtime input/result, cost state,
   Flat states, and determinism evidence.
2. Actual positive and negative signer evaluations use the retained artifact.
   Only evaluator `Success Unit` accepts; evaluator `Failure` rejects;
   non-Unit success and `Unsupported` return unsupported.
3. Compile, map, eval, and cost evidence comes from real public projections,
   not asserted labels.
4. Publication is private, exclusive, atomic, deterministic, and fail-closed
   for existing paths, aliases, unsafe parents, concurrent races, cleanup, and
   partial failures.
5. The human bounded-auth fixture is moved, not copied, to public examples. A
   human invalid source has an exact located `CLOG-E2301` diagnostic.
6. Legacy CardaLog behavior remains green. The route does not invoke PluC, use
   fake runtime inputs, or alter FC01/FC03/FC05, S02/L-C3D, shared vectors,
   parity matrix, or checker behavior.
7. The complete diff passes the ACL, whitespace, prohibited-content, and
   attribution scans, then a fresh Sol xhigh source review.

Attempt 1 was rejected before review because projection `Agrees` fields were
not derived from actual comparisons, the four-outcome classifier gate was
absent, publication negatives were incomplete, the original overwrite test
was tautological, and the source-count audit was stale. Attempt 2 repaired the
functional and evidence gates. It was still rejected because gate 4 did not
pass independent review.

## Final publication blockers

The final Sol review identified these blocking defects:

- The implementation checked a parent path with `lstat`, then resolved that
  pathname again while creating staging state and linking the final file. A
  concurrent parent rename or symlink replacement could redirect publication.
- Cleanup discarded all removal errors. The command could report success while
  a private staging directory or file remained.
- There was no parent-replacement race test and no injected cleanup-failure
  test.
- The missing-parent negative did not assert the exact diagnostic or prove the
  output remained absent.
- The same-target race treated a JSON object with the expected schema as a
  complete winner. It did not compare the winner byte-for-byte with known-good
  serial evidence or recheck every required field and digest.

A future attempt must publish relative to a stable verified parent-directory
handle, or supply equivalent no-follow identity checks through staging and the
final link. It must treat cleanup failure as an error and add all missing
runtime negatives. Green functional tests alone are not acceptance.

## Useful but non-accepted candidate facts

The manager independently observed these useful facts in the final candidate.
They describe the rejected tree; they do not accept its publication design:

- The additive route was `cardalog evidence FILE --native bounded-auth
  [--tx-signer KEY ...] -o OUT.json`, schema
  `cardalog.native-evidence.v1`.
- The valid source was byte-identical to the deleted test fixture and moved to
  `examples/cardalog/native/bounded_authorization.clog`.
- `alice` produced evaluator `Success Unit`; `mallory` and blocked `bob`
  produced evaluator `Failure` from the same retained artifact shape.
- The shared classifier mapped `Success Unit` / non-Unit success / `Failure` /
  `Unsupported` to accept / unsupported / reject / unsupported, with evidence
  exits 0 / 3 / 2 / 3. Legacy cost exit behavior remained unchanged.
- The evidence recorded exact source, UPLC, map, build fingerprint, runtime,
  value-compared public projections, honestly labelled
  `ocaml-digest-md5` digests, typed `Uncosted`, and typed Flat
  `Unavailable` states.
- The invalid human source produced exact `CLOG-E2301` at line 12, columns
  81–88, and no artifact.
- The new route did not call the PluC shell seam. Final verification removed
  PluC from `PATH`.
- The candidate touched only its frozen CardaLog ACL. The valid source move was
  byte-identical. Diff and attribution checks passed.

## Commands and outcomes

### Luna dispatches

`RAW_ROOT` below expands to the exact rejected manager-evidence directory:

```sh
RAW_ROOT=/Users/angerman/Projects/zw3rk/cabol-cardalog-sample-native-parity-20260811/.manager-cardalog
```

Attempt 1 used this bounded dispatcher invocation:

```sh
PATH="/etc/profiles/per-user/$USER/bin:$PATH" KICKBACKS_TMUX=1 \
  timeout 2400 \
  /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-codex.sh \
  --model gpt-5.6-luna --mode impl --effort high \
  --cwd /Users/angerman/Projects/zw3rk/cabol-cardalog-sample-native-parity-20260811 \
  --prompt-file "$RAW_ROOT/attempt1/prompt.md" \
  --out "$RAW_ROOT/attempt1/response.md" \
  --logdir "$RAW_ROOT/attempt1" \
  >"$RAW_ROOT/attempt1/dispatch.stdout" \
  2>"$RAW_ROOT/attempt1/dispatch.stderr"
```

It ran from `2026-08-11T16:12:52Z` through
`2026-08-11T16:32:15Z`. The outer exit and dispatcher metadata exit were both
0. Exit 0 was not acceptance.

Attempt 2 used the same command with every `attempt1` component replaced by
`attempt2`. It ran from `2026-08-11T16:34:13Z` through
`2026-08-11T16:53:55Z`. The outer exit and dispatcher metadata exit were both
0. Exit 0 was not acceptance.

### Manager verification

The first fresh-copy preflight created
`/private/tmp/cabol-cardalog-independent.N63t22` but failed with exit 1 because
the command did not change into that copy before invoking Dune. The diagnostic
was `I cannot find the root of the current workspace/project.` No gate result
was inferred from that operator error.

The corrected command was:

```sh
set -eu
independent_root=/private/tmp/cabol-cardalog-independent.N63t22
cd "$independent_root"
PATH_NO_PLUC=$(printf '%s' "$PATH" | tr ':' '\n' | while IFS= read -r p; do
  case "$p" in *pluc*) ;; *) printf '%s\n' "$p" ;; esac
done | paste -sd: -)
export PATH="$PATH_NO_PLUC"
timeout 180 dune build src/cardalog/cardalog_main.exe \
  test/cardalog/test_public_evidence_cli.exe
timeout 300 dune exec test/cardalog/test_public_evidence_cli.exe -- \
  -runner sequential
timeout 1200 make test-cardalog
timeout 1200 make test-family-native-identity
timeout 1200 make test-family-portfolio
```

The combined command exited 0, which proves each command completed under
`set -eu`. Manager-observed results were:

| Gate | Exit | Result |
|---|---:|---|
| focused public-evidence suite | 0 | 10/10 passed |
| `make test-cardalog` | 0 | passed; 186 cases included one expected PluC-absent skip; tooling 34/34 passed |
| `make test-family-native-identity` | 0 | 4/4 passed |
| `make test-family-portfolio` | 0 | 13/13 passed |
| `git diff --check` | 0 | passed |
| ACL and attribution review | 0 | passed |

The independent parity audit was:

```sh
timeout 300 make test-language-sample-parity-audit
```

It exited 2 with the exact first frontier:

```text
language sample parity audit: ERROR: languages.cardalog: recursive source count is stale: manifest=8 live=10
make: *** [Makefile:214: test-language-sample-parity-audit] Error 2
```

This count failure is a controller integration consequence, not permission to
edit the matrix in the rejected lane.

### Sol review

The cleared-context reviewer was dispatched with:

```sh
PATH="/etc/profiles/per-user/$USER/bin:$PATH" KICKBACKS_TMUX=1 \
  timeout 1800 \
  /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-codex.sh \
  --model gpt-5.6-sol --mode review --effort xhigh \
  --cwd /Users/angerman/Projects/zw3rk/cabol-cardalog-sample-native-parity-20260811 \
  --prompt-file /Users/angerman/Projects/zw3rk/cabol-cardalog-sample-native-parity-20260811/.manager-cardalog/SOL-REVIEW.md \
  > /Users/angerman/Projects/zw3rk/cabol-cardalog-sample-native-parity-20260811/.manager-cardalog/sol-review.stdout \
  2> /Users/angerman/Projects/zw3rk/cabol-cardalog-sample-native-parity-20260811/.manager-cardalog/sol-review.stderr
```

The dispatcher exited 0. Its semantic verdict was `FAIL`. The response was
copied byte-for-byte to [SOL-XHIGH-REVIEW.md](./SOL-XHIGH-REVIEW.md).

## Native-binding matrix mismatch

The programme deliberately asks each language to showcase native semantics,
but the current checker applies a common exact input-file identity rule to all
categories, including `native-showcase`. It requires the same path, byte
length, and SHA-256 across languages and expects the runtime input under the
shared vectors directory. This conflicts with distinct native inputs unless a
typed shared envelope exists and every route consumes it. An ignored common
token would be ceremonial evidence.

The smallest sound controller design is to keep exact shared file identity for
FC01, FC03, and FC05, while binding a native showcase to:

```text
file(path, length, sha256)
source(path, length, sha256)
arguments(canonical argv, sha256)
```

For CardaLog, the positive argument binding is
`["--tx-signer", "alice"]`; the negative is
`["--tx-signer", "mallory"]` or blocked `bob`. The route must consume those
arguments. If identical shared bytes remain mandatory, the controller must
first define a versioned typed envelope with semantically consumed per-language
slots. No such envelope was accepted in this lane. Any checker-boundary change
requires a new independent Sol review.

## Raw evidence manifest

The raw artifacts remain outside git at this exact root:

```text
/Users/angerman/Projects/zw3rk/cabol-cardalog-sample-native-parity-20260811/.manager-cardalog
```

Hashes are SHA-256 over the exact raw bytes.

### Luna attempt 1

| Relative path | Bytes | SHA-256 |
|---|---:|---|
| `attempt1/started_at` | 21 | `cf32d82c2eda3a017a087dbf33e70236e6acd86934f0dcfa0723c3273a0ea576` |
| `attempt1/finished_at` | 21 | `3e5a8d0e6570f422325d090770ece18da10dac2948a19d1b03f194d0816e5d1a` |
| `attempt1/outer_exit` | 2 | `9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa` |
| `attempt1/meta.env` | 279 | `8c49fd2abae99c5b500be06abeb96f801c585655c091d26e9603302037a0232d` |
| `attempt1/dispatch.stdout` | 346 | `2050f6e888e3ad864e70828973f39810f22d9c9053cb368265ffadaf36446b13` |
| `attempt1/dispatch.stderr` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `attempt1/response.md` | 1,504 | `9fad73b9103701d3f3f4168d61a78debc93e37856ef04b31ed8fe3aac2bbdc6a` |
| `attempt1/prompt.md` | 5,674 | `31a1d1eee922162c03b64f0f63561327fcc6ed5b105e545bae046fcece44f8b6` |
| `attempt1/stderr.log` | 4,006,297 | `94edbe537216984d277aff9a06e798e38f622597353c2ba2473c16394da7430d` |

### Luna attempt 2

| Relative path | Bytes | SHA-256 |
|---|---:|---|
| `attempt2/started_at` | 21 | `5470770b23d9ef4b44f229d08ff0a2652af097948760f97c11aef215cab4d287` |
| `attempt2/finished_at` | 21 | `c31f6e01755998d94769319e580c379a921e8d266a5d18384177e95513bf8d75` |
| `attempt2/outer_exit` | 2 | `9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa` |
| `attempt2/meta.env` | 279 | `a1b57a1c122c2747d0425696b01f9342be0dbfa65517e5891c769e96575ffa05` |
| `attempt2/dispatch.stdout` | 346 | `6efdcbb7e03e8e8e635cccaccadef2861b507f9a861d5db323c3867acfc47f9b` |
| `attempt2/dispatch.stderr` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `attempt2/response.md` | 1,451 | `1884a70e3e18e17b9f0147b9ed390a40a30566dd917fc2642b5d81947f0c032d` |
| `attempt2/prompt.md` | 8,549 | `cee9d2966d181ccc400ed41b6a4b60cb51e48e9cf8a7c92dd6a83b05d6308f30` |
| `attempt2/stderr.log` | 5,867,981 | `e697c14183c4cd2b3bf0bcd231a48f0cd0998a19dfec6b5fd7f61504a22d3934` |

### Manager and Sol review

| Relative path | Bytes | SHA-256 |
|---|---:|---|
| `WORK-ORDER.md` | 8,550 | `564d421e41d5e9a6076e12323ed69f07e955e598f8b217eed7f0f8a3e303309e` |
| `SOL-REVIEW.md` | 2,796 | `4f02286bd41275e09f9f1e0bf64383c39832449b38af3ed36ae90f23dfa4f580` |
| `sol-review.stdout` | 337 | `30a56535dc979088bb8d820b4c9097f6433bd5143df60d8e3350d3049044fbc8` |
| `sol-review.stderr` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `sol-review.exit` | 1 | `5feceb66ffc86f38d952786c6d696c79c2dbc239dd4e91b46729d73a27fb57e9` |
| `sol-review-response.md` | 2,165 | `43c81f83ba2c7634c4d33e92a7b31c5e885b0be928c5f904e7da96cb8d2a370a` |
| `sol-review-meta.env` | 278 | `0468c2a5ca514fe171391c68e4d7bbcbd810990b4557ebdc4cceb7a56df7c0cf` |
| `independent-audit.stdout` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `independent-audit.stderr` | 177 | `4eb6fa540e668b4322b08ad4de514da957062a9c0e2c0db9cb798f13c2e0c998` |

The model-fleet original Sol response was:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/model-fleet-501/codex-gpt-5.6-sol-20260811-235601/response.md
```

It was 2,165 bytes with SHA-256
`43c81f83ba2c7634c4d33e92a7b31c5e885b0be928c5f904e7da96cb8d2a370a`,
identical to the manager-preserved copy and this dossier's verbatim review.

## Verbatim Luna responses

### Attempt 1

~~~~text
Implemented the bounded-auth public evidence route. No commit or push was made.

Command:

```sh
cardalog evidence FILE --native bounded-auth --tx-signer alice -o OUT.json
```

Evidence schema: `cardalog.native-evidence.v1`

Included:

- Exact source bytes/digest
- Pretty and compact UPLC
- Source map and build fingerprint
- Runtime input and strict evaluator outcome
- `Uncosted` cost with reason
- Typed unavailable Flat states
- Determinism receipt and projection agreement
- Atomic, fail-closed publication

Moved the valid fixture to:

[bounded_authorization.clog](/Users/angerman/Projects/zw3rk/cabol-cardalog-sample-native-parity-20260811/examples/cardalog/native/bounded_authorization.clog)

Added the invalid source with stable diagnostic `CLOG-E2301`, line 12, columns 81–88.

Focused isolated validation passed:

- Public evidence tests: 6/6
- Existing bounded-auth tests: 11/11
- Existing tooling CLI tests: 34/34
- Full isolated Dune build: passed
- Isolated `make test-cardalog`: passed
- Isolated family native identity and portfolio gates: passed
- `git diff --check`: passed

Required commands in the repository could not start because this base lacks `dune-project`. The parity audit also correctly reports the manifest count is stale after adding the two recursive example files. Controller follow-up is required for that manifest/checker issue and recursive `make examples-cardalog` support.

Phase-0 remains `test-only`; this is ready for controller integration and review only.
~~~~

### Attempt 2

~~~~text
Implemented within the ACL. No commit or push was made.

Evidence route:

- `cardalog.native-evidence.v1`
- One retained artifact for positive `alice` and negative `mallory`/`bob`
- Strict classifier: `Success Unit` → 0, `Failure` → 2, unsupported/non-Unit → 3
- Exact source, UPLC, map, fingerprint, runtime, projections, digests, determinism receipt
- `Uncosted` cost and typed unavailable Flat states
- Fail-closed private staging and atomic publication
- Invalid source diagnostic `CLOG-E2301`
- Digest algorithm honestly labeled `ocaml-digest-md5`

Verification in isolated Dune root:

- Focused evidence tests: 10/10 passed
- Tooling CLI tests: 34/34 passed
- `make test-cardalog`: passed; one expected PluC-dependent skip
- `make test-family-native-identity`: 4/4 passed
- `make test-family-portfolio`: 13/13 passed
- `git diff --check`: passed
- Parity audit: expected blocker, exit 2:
  `languages.cardalog: recursive source count is stale: manifest=8 live=10`

The repository-root Dune commands cannot start because this worktree has no ignored `dune-project`; isolated equivalents were used. The first unguarded CardaLog run reached legacy PluC probes and was stopped. Final verification used a PATH without PluC; the new route never invokes PluC.

Phase 0 remains `test-only`. Controller follow-up is still required for the native runtime-binding law, parity manifest/checker updates, and recursive `make examples-cardalog` support.
~~~~

These responses are producer reports, not acceptance. The manager gates and
the Sol `FAIL` verdict control the final classification.

## Dossier verification

The evidence-only commit was prepared in a fresh worktree from `deeaad35`.
Before commit, the controller had advanced to `b6f4f56e`; `deeaad35` remained
an ancestor and the dossier path did not exist at the newer controller tip.
There was therefore no path overlap to reconcile.

The manager ran these documentation checks:

- A read-only verifier matched all 27 raw-manifest rows to the named file's
  exact byte count and SHA-256, compared both embedded Luna responses
  byte-for-byte with their raw responses, resolved every local Markdown link,
  checked fence balance, and checked the required boundary language. Exit 0.
- `cmp -s` compared `SOL-XHIGH-REVIEW.md` with the manager-preserved raw Sol
  response. Exit 0; both were 2,165 bytes with SHA-256
  `43c81f83ba2c7634c4d33e92a7b31c5e885b0be928c5f904e7da96cb8d2a370a`.
- `git diff --cached --check` completed with exit 0.
- The staged ACL contained exactly this `README.md` and
  `SOL-XHIGH-REVIEW.md` under this dossier. No product, test, example, matrix,
  checker, status, or rejected candidate file was staged.
- The case-insensitive scan found no prohibited attribution trailer.
