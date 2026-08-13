# Independent CardaLog S-02 Baseline Review

## Verdict

**FAIL — keep the candidate Deferred for integration.**

Commit `d33f9ad0c5e7338f530ad7c1e102867b7289c1b3` contains an honest and deterministic FC05 Cancel baseline update. Its eight-name removal is correct. Do not revert it.

However, the lane is not acceptable as a complete S-02 baseline update because:

- `test/cardalog/test_tooling_cli.ml` still expects `mapped = 62`; the final source map has `mapped = 59`.
- `make test-cardalog` therefore remains red.
- The required broader gates were not run after that failure.
- The manager did not complete an acceptance review.
- The original old/new comparison was invalid because it used the current build and the detached historical tree lacked the ignored `dune-project`.

The tooling count should change, but the correct structural change is more precise than the work order assumed: four mappings became retained, while one retained site became mapped. This produces the net `62 → 59` change.

## Candidate inspected

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-cardalog-s02-baselines-20260813`
- Branch: `family/cardalog-s02-baselines-20260813`
- Base: `ec69dc4b12c4da4b2279d768524f404c568cc2fa`
- Candidate: `d33f9ad0c5e7338f530ad7c1e102867b7289c1b3`
- Commit: `test(cardalog): drop retired shape_script_context sites from FC05 Cancel baseline`
- Tracked tree: clean
- Untracked manager evidence only: `.glm-wo/`, `.luna-wo/`
- Candidate diff: one permitted file, `+1/-9`
- `git diff --check ec69dc4b..d33f9ad0`: exit 0
- No prohibited attribution trailers

I read the applicable project and lane instructions, the work order, manager report, candidate diff, FC05 and tooling tests, relevant source-map implementation and history, and all independent logs under `.luna-wo`.

## Valid FC05 baseline change

The candidate removes exactly these eight expected Cancel-scope entries:

1. `c4j_cancel_signer / shape_script_context_tail_k / 3`
2. `c4j_cancel_signer / shape_script_context_tail / 3`
3. `c4j_cancel_signer / shape_script_context_tail_k / 2`
4. `c4j_cancel_signer / shape_script_context_tail / 2`
5. `c4j_cancel_signer / shape_script_context_tail_k / 1`
6. `c4j_cancel_signer / shape_script_context_tail / 1`
7. `c4j_cancel_signer / shape_script_context_null_k / 0`
8. `c4j_cancel_signer / shape_script_context_is_null / 0`

The final standalone Cancel use-site dump contains none of these `c4j` `shape_script_context` names. The remaining eight `c6b` names belong to the Dispatch scope and are correctly retained.

Three independent FC05 runs were deterministic and green:

```text
timeout --foreground 1200 nix develop -c \
  dune exec test/cardalog/test_fc05_dispatch_live.exe -- -runner sequential
```

Each run:

- exited 0;
- passed 6/6 tests;
- produced the same measurements:
  - pretty bytes: 71,657
  - compact bytes: 50,981
  - flat bytes: 812
  - double-CBOR bytes: 818
  - source-map bytes: 28,351
  - Claim CPU: 24,455,074
  - Claim memory: 98,070
  - Cancel CPU: 13,424,028
  - Cancel memory: 53,194

The final Dispatch inventory remains 177 encoded unique names. The Cancel inventory has 253 encoded unique names in total and 76 unique `c4j` Cancel-scope names.

Therefore, the eight-name removal in `d33f9ad0` is a valid focused baseline correction.

## Exact `62 → 59` explanation

The three tooling runs were deterministic but red:

```text
timeout --foreground 1200 nix develop -c \
  dune exec test/cardalog/test_tooling_cli.exe -- -runner sequential
```

Each run exited 1. The only failure was `representative evidence` at `test/cardalog/test_tooling_cli.ml:409`:

```text
expected mapped source-map sites: 62
actual mapped source-map sites:   59
```

The original manager comparison did not establish the cause. I repaired that read-only diagnostic in a fresh temporary archive:

```sh
review_tmp=$(mktemp -d /tmp/cardalog-s02-sol-review.XXXXXX)
git archive bf0bbfae | tar -x -C "$review_tmp"
cp dune-project "$review_tmp/dune-project"

cd "$review_tmp"
timeout --foreground 1200 nix develop -c \
  dune exec src/cardalog/cardalog_main.exe -- \
  plan /Users/angerman/Projects/zw3rk/cabol-cardalog-s02-baselines-20260813/.luna-wo/sources/fc01_live.clog \
  --flagship fc01
```

That command exited 0. I also verified that the canonical FC01 source did not change across the comparison:

```text
git diff --exit-code bf0bbfae..ec69dc4b -- src/cardalog/fc01_live_plan.ml
```

Exit: 0.

The historical and final source maps contain the same 135 public evidence-site identities. There are no additions or removals. Their classifications changed as follows:

- Before S-02:
  - mapped: 62
  - retained but unemitted: 73
  - distinct mapped names: 94
  - named segments: 257
  - mapping segments: 1,169

- After S-02:
  - mapped: 59
  - retained but unemitted: 76
  - distinct mapped names: 107
  - named segments: 301
  - mapping segments: 1,373

Exactly five site classifications changed:

1. `cardalog-c4i-fc01-live / c4i_paid_loop / redeemer / 0`  
   retained → mapped

2. `cardalog-c4i-fc01-live / shape_script_context_is_null / 0`  
   mapped → retained

3. `cardalog-c4i-fc01-live / shape_script_context_tail / 1`  
   mapped → retained

4. `cardalog-c4i-fc01-live / shape_script_context_tail / 2`  
   mapped → retained

5. `cardalog-c4i-fc01-live / shape_script_context_tail / 3`  
   mapped → retained

Thus:

```text
62 - 4 retired shape mappings + 1 newly mapped redeemer = 59
73 + 4 retired shape mappings - 1 newly mapped redeemer = 76
```

The four corresponding `shape_script_context_*_k` identities were already retained before S-02 and remain retained. No semantic site disappeared.

This agrees with the S-02 implementation: outer shape evaluation moved into one closed synthetic gate, while the public evidence identities were retained for provenance. The `redeemer` site became directly mapped.

The original work-order premise was incomplete. The net removal is three, but it is not “exactly three removed mappings.” It is four mapped-to-retained transitions plus one retained-to-mapped transition.

## Why integration remains blocked

The candidate does not satisfy its complete acceptance gate:

```text
timeout --foreground 1200 nix develop -c make test-cardalog
```

Exit: 2, because the tooling test still expects `62` instead of `59`.

The following required broad checks were not subsequently run:

- `make examples-cardalog`
- `make test-family-portfolio`
- `make test-family-native-identity`

The work order also prohibited changing retained count `73` without a separately accepted structural audit. The corrected diagnostic above explains why it must become `76`, but this explanation is not yet encoded as a durable regression test or independently reviewed implementation commit.

The GLM dispatch log is empty and records exit 124 after 1,800 seconds. The manager then ended without a final response. Dispatcher activity or a valid partial commit is not lane acceptance.

## Smallest next work order

Preserve `d33f9ad0`. Start the repair from its tip. Do not rewrite or revert the valid FC05 baseline.

Limit the repair ACL to:

```text
test/cardalog/test_tooling_cli.ml
```

Required work:

1. Update the representative source-map count to:

   ```ocaml
   ~mapped:59 ~retained:76
   ```

2. Add a structural regression test over the complete 135-site identity set. It must prove:

   - no public evidence-site identity was added or removed;
   - exactly the four listed `shape_script_context` value sites changed from mapped to retained;
   - exactly the listed `redeemer` site changed from retained to mapped;
   - the associated `*_k` shape sites remain retained;
   - no semantic site disappeared;
   - final counts are exactly 59 mapped and 76 retained.

3. Freeze the expected historical classifications or the explicit five-transition set in the test. Do not compute expected values from the current output. Do not compare the current output with itself.

4. Add mutation controls that reject:

   - mapped or retained count changed by one;
   - any of the five transition identities omitted or renamed;
   - a same-count transition swap;
   - removal of a semantic site;
   - addition of an unexpected private name;
   - restoration of any old classification.

5. Run the focused suites three times each:

   ```sh
   timeout --foreground 1200 nix develop -c \
     dune exec test/cardalog/test_tooling_cli.exe -- -runner sequential

   timeout --foreground 1200 nix develop -c \
     dune exec test/cardalog/test_fc05_dispatch_live.exe -- -runner sequential
   ```

6. Run the required broad gates:

   ```sh
   timeout --foreground 1200 nix develop -c make test-cardalog
   timeout --foreground 1200 nix develop -c make examples-cardalog
   timeout --foreground 1200 nix develop -c make test-family-portfolio
   timeout --foreground 1200 nix develop -c make test-family-native-identity
   git diff --check
   ```

7. Require manager inspection of the full Luna/GLM output, diff, commits, tests, and residual dirt, followed by a fresh independent Sol review.

No count cap or gate should be weakened. This is a small expected-baseline repair plus a missing structural regression test.

## Safety confirmation

I made no repository edits, commits, merges, or pushes. The corrected historical comparison used only a temporary directory under `/tmp`.
