# Karda repaired candidates — cleared review, 2026-09-08

Reviewer role: Karda lane middle-manager. No GLM dispatch was needed. No tracked
file, protected test, controller branch, or upstream ref was changed. No push
or history rewrite was performed.

## Public FC07 route and transactional publication

VERDICT: PASS

Exact candidate:
`14f21a8a743225ef950a03e6d41052464297504b`

Exact candidate base:
`42a9951d2a28552aa3f29c59f1a879bb3532c06b`

The worktree
`/Users/angerman/Projects/zw3rk/cabol-karda-fc07-public-route-r1` was clean
before and after review.

### Findings

No critical or high correctness finding remains in the reviewed boundary.

The repaired publisher now handles every exception boundary named by the
archived R3 rejection:

- It records a rename that completed before the injected operation raised by
  checking for an absent source and present destination.
- It tracks post-effect backup and publication renames before rollback.
- It removes every newly published destination whose pre-publication state was
  absent.
- It removes a replacement, then restores every backed-up original.
- It contains a transient restore exception, detects a post-effect restore, and
  retries one pre-effect restore failure.
- It verifies destination presence plus stage/backup residue after rollback and
  returns a structured `Error` if verification itself fails.

The retained publisher suite covers ordinary stage 2–5 failures for all-existing,
all-absent, and mixed layouts; post-effect publication failures at stages 1–5;
a post-effect first-backup failure; and pre-effect plus post-effect restore
exceptions. Every retained case calls the production publisher through its
`For_test.publish ~rename` seam.

An independent temporary probe extended the missing negative matrix. It forced
post-effect backup failures at backup positions 1–5 and transient pre-effect
and post-effect restore failures at restore positions 1–5. All 15 cases returned
`Error`, restored binary sentinels byte for byte, removed new destinations, and
left no `.karda-public-*` files. Probe:
`/private/tmp/cabol-karda-fc07-r4-rename-probe.ml`.

The FC07 installed route is also sound in this candidate:

- The enrolled source is parsed and checked through the owned structured Karda
  route and declares `GiftDatum: [beneficiary: PaymentKeyHash]`.
- The runtime guard requires constructor tag 0 and exact declared arity 1.
- Missing datum, wrong tag, zero fields, extra fields, exact FC01 two-field datum,
  and exact FC05 four-field datum reject.
- The Spending purpose guard rejects a known incompatible purpose.
- The complete signatory list is limited to MAX8 before membership. MAX8 accepts;
  MAX8+1 rejects with the beneficiary first and last.
- The installed command publishes PRETTY, COMPACT, MAP, FINGERPRINT, and blueprint
  bytes from the same API artifact. The blueprint compiled code is tied to the
  real compiled UPLC.
- `compile_located_for_output` derives `source_map_locs` from the fragment's real
  parsed path and spans before `Compile.compile_from_cps`. The map is not made
  after backend generation.
- A semantic source mutation changes executable UPLC and its pinned fingerprint.
  Filename, comment, output-path, and unused-binding invariance remain green.
- Invalid arity, syntax, checker, and lowering paths remain silent on stdout,
  emit one structured diagnostic on stderr, and publish no artifact. The exact
  codes/spans remain `KARD-E2615` at `8:1-8:1`, `KARD-E2001` at `17:1-17:1`,
  `KARD-E2304` at `1:5-1:23`, and `KARD-E2216` at `1:1-1:25`.

The installed facade remains sealed. No `.mli` changed in the complete
base-to-head range. The two commits after the previously reviewed `01546d509`
change only the non-installed `cabol_karda_public_publish` implementation and
its focused test. Installed source/API clients pass.

### Commands and outcomes

- `nix develop -c timeout 1800 make test-karda` — exit 0.
- `nix develop -c timeout 600 dune exec --no-print-directory test/karda/test_public_compile_publish.exe`
  — exit 0, 18/18.
- `nix develop -c timeout 900 dune exec --no-print-directory test/karda/test_l4_public_compile.exe`
  — exit 0, 26/26, no skips.
- `nix develop -c timeout 600 dune exec --no-print-directory test/karda/test_fc07_datum_arity.exe`
  — exit 0, 1/1.
- `nix develop -c timeout 900 dune exec --no-print-directory test/karda/test_fl_w2_installed_client.exe`
  — exit 0, 8/8.
- `nix develop -c timeout 900 dune exec --no-print-directory test/karda/test_installed_source_truth_client.exe`
  — exit 0, 2/2.
- `nix develop -c timeout 900 make test-family-portfolio` — exit 0, 30/30.
- `nix develop -c timeout 1200 make test-family-l4-public-compile` — exit 0;
  all four installed profiles passed.
- `timeout 120 ocaml unix.cma /private/tmp/cabol-karda-fc07-r4-rename-probe.ml`
  — exit 0; 15/15 additional rollback cases passed.
- `git diff --check 42a9951d2..14f21a8a7` — pass.
- ACL check — all six changed files are below `src/karda/**` or `test/karda/**`.
- Commit-message check — no attribution trailer.

### Exact replay and dependencies

Replay the six commits after the exact base, in order:

1. `02656d6037347454169e1cdfedf9d8b9971` — RED enrolled installed FC07.
2. `74baa33e7184b6a453cf11086e258a7d15ab5492` — real narrowing source maps.
3. `e1c32e1d6ff0d8e2a6fb50709bbdb22b3d4ee9d0` — RED absent rollback.
4. `01546d509477c1ebf9dd161f4dca48361fd36fe6` — remove new outputs.
5. `60401919c9f0f87a024f112f6884d456b4282de7` — RED post-effect renames.
6. `14f21a8a743225ef950a03e6d41052464297504b` — recover post-effect renames.

Range: `42a9951d2a28552aa3f29c59f1a879bb3532c06b..14f21a8a743225ef950a03e6d41052464297504b`.

The base is not an ancestor of current `master` or the current completion
integration branch. Their common ancestor with this candidate is
`59db2c49eed750062acd59d5cf3fb8498ed7369c`. Do not merge the range while
assuming its base is already present.

Before replaying this range, integrate the approved exact Karda FC07 repair
`0a195d3ef..4ade660e3`:

- `24b38bbaf` — datum-shape RED.
- `5c01f0765` — declared record shape plus complete-list MAX8.
- `4ade660e3` — live source-mutation correction.

The candidate base contains patch-equivalent commits `1152cb629`, `9970bb33b`,
and `75caf97a0`; stable patch IDs match the approved three commits. The relevant
`narrowing_impl.ml`, FC07 test, and public-profile blobs at `42a9951d2` match the
approved content. The different `test/karda/dune` state reflects later retirement
of the stale D123 test stanza.

Also replay or reconcile the controller-owned enrolled-source pair before the
installed public-route range:

- `6ae384941` — RED family `compile_auto` one-field GiftDatum proof.
- `c00b8c12a` — enrolled one-field Karda FC07 source and matching family evidence.

The current integration branch still has the older authorized-array FC07 source;
the reviewed public route requires the declared one-field source from `c00b8c12a`.

If CPS-spans work is replayed in the same integration, reconcile both edits to
`src/karda/surface.ml` and `test/karda/dune`; preserve both the public narrowing
`output_file` source-map path and the located live-route changes.

## Karda CPS occurrence spans

VERDICT: HOLD / FAIL AS A STANDALONE INTEGRATION TIP

Exact candidate:
`c4a99817d71e844c8e984d516526ed861d8ee385`

Exact Karda base:
`504370356ec33af49b12fdfc7c3de79270f61538`

The worktree
`/Users/angerman/Projects/zw3rk/cabol-karda-cps-spans-r1` was clean before and
after review.

The Karda-local repair closes the first three archived B05 findings:

- The focused test requires one raw `matches` lambda binder, three located uses,
  and the exact ordered four-entry mapped sequence at O0/O1/O2/O3. It pins the
  complete mapped-name count and sequence digest at every optimization level.
- Declaration locations use a one-name table, while derived use locations retain
  duplicate structural order. A live missing-derived/explicit-precedence test
  requires exactly three real `matches` occurrences and proves that an explicit
  generated use queue wins without concatenation.
- The helper no longer exists as a wrapped `Cps_spans` compilation unit. It is
  nested inside existing private `array_live_impl`; no installed alias or object
  is emitted.
- The public inferred `Fc05_cps.program` call shape no longer requires `~loc`.
  A client compiled only against installed `cabol.karda` proves the old call.
- Located and stripped FC01 UPLC are byte-identical. Programmatic fusion stays
  unlocated/map-disabled. Derived locations require the exact nonempty input
  source path and reject `karda:fusion:*` provenance.

Focused outcomes:

- `nix develop -c timeout 1200 dune exec --no-print-directory test/karda/test_ox_cps_spans.exe`
  — exit 0, 19/19.
- `nix develop -c timeout 1200 dune exec --no-print-directory test/karda/test_fl_w2_installed_client.exe`
  — exit 0, 10/10.
- `nix develop -c timeout 900 make examples-karda` — exit 0; all five examples compiled.
- `git diff --check 504370356..c4a99817d` — pass; ACL and trailer checks pass.

The complete `nix develop -c timeout 1800 make test-karda` gate exits 2 because
`src/adabasic/basic_ir.ml:1086` still lacks a `TLocated` case. This is the same
inherited shared-substrate blocker reported in the archived review, outside the
Karda ACL. Therefore this exact tip must be integrated only with the coordinated
frontend `TLocated` walker repairs and then re-run through the full install,
golden-map, example-map, and installed-source gates.

Exact Karda replay range:
`504370356ec33af49b12fdfc7c3de79270f61538..c4a99817d71e844c8e984d516526ed861d8ee385`
(`b39622688`, `e74ed58f4`, `cec25d1b9`, `c4a99817d`). It first requires the
shared located-CPS substrate `89ed8c6dd` plus `504370356`. Neither the shared
base nor this Karda tip is an ancestor of current integration; their current
common ancestor is `59db2c49e`.

This review approves the Karda-local B05 repair behavior, but it does not approve
the exact CPS-spans tip as a standalone integration candidate while the full gate
cannot build.
