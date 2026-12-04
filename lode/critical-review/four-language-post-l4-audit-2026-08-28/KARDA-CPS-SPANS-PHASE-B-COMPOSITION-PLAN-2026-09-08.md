# Karda CPS spans plus shared Phase B — read-only composition plan

**Date:** 2026-09-08 KST  
**Disposition:** plan only; do not replay, merge, or edit FE yet

## Exact inputs

- Karda repaired tip: `c4a99817d71e844c8e984d516526ed861d8ee385`.
- Karda exact base: `504370356ec33af49b12fdfc7c3de79270f61538`.
- Karda ordered range: `b39622688`, `e74ed58f4`, `cec25d1b9`, `c4a99817d`.
- Shared Phase B commit named for this review: `84afdb36573f721adef301cb0187c879cbd232f9`.
- Common ancestor of those tips: `59db2c49eed750062acd59d5cf3fb8498ed7369c`.

The Karda range was written against Phase A. Its helper retrofits locations onto
already-built CPS by variable name. Shared Phase B instead makes normal
`Cps_builder` calls create `TLocated` nodes and makes CABOL transforms retain
statement/expression origins. A direct four-commit replay would install both
models at once and is not the desired composition.

The shared Phase B branch has two observed descendants after `84afdb365`:
`cd93fc241` (RED backend snapshot test) and `2b9e218eb` (explicit declaration
facts win; qualified optimized binding facts fill missing names). Those commits
do not solve repeated occurrence identity. Separate controller RED
`323d92bdb` proves that exact UPLC occurrence provenance is still absent.
At `84afdb365`, `Codegen_textual` still erases CPS `TLocated`. Therefore the
final Karda occurrence migration must wait for the controller's UPLC provenance
GREEN or retain compatibility queues temporarily. Removing queues against
`84afdb365` alone loses exact repeated occurrences.

## Exact Karda net file inventory

The net `504370356..c4a99817d` range changes these 21 paths:

```text
src/karda/array_core.ml
src/karda/array_live_impl.ml
src/karda/fc01_live_core.ml
src/karda/fc01_residual.ml
src/karda/fc03_live_core.ml
src/karda/fc03_residual_core.ml
src/karda/fc05_live_core.ml
src/karda/fc05_residual.ml
src/karda/output_mask_residual.ml
test/karda/clients/ox_b05_fc05_cps_api_client.ml
test/karda/dune
test/karda/test_fc01_live.ml
test/karda/test_fc01_residual.ml
test/karda/test_fc03_live.ml
test/karda/test_fc05_live.ml
test/karda/test_fc05_residual.ml
test/karda/test_fl_w2_installed_client.ml
test/karda/test_karda.ml
test/karda/test_output_mask_residual.ml
test/karda/test_ox_cps_spans.ml
test/karda/test_tooling_cli.ml
```

The intermediate commits also add then remove `src/karda/cps_spans.ml`, and
touch then restore `constr_dispatch{,_impl}.ml`, `fc01_cps.ml`, `fc05_cps.ml`,
`surface.ml`, and `src/karda/dune`. This is another reason to port the final
behavior rather than replay the four commits mechanically.

## Behavior to retain from `c4a99817d`

1. Keep `array_core.ml`'s removal of fabricated `karda:fusion:*` source files
   and fixed source lines 1–3. A programmatic constructor with no parsed source
   remains unlocated and emits no map.
2. Keep every `TLocated` walker repair in Karda source/tests.
3. Keep real source paths, exact `output_file`, explicit declaration precedence,
   qualified-origin filtering, and disabled maps for smoke, programmatic fusion,
   public raw `Fc05_cps`, narrowing, and script-argument routes that have no
   owned parsed occurrence provenance.
4. Keep the installed client proving the old `Fc05_cps.program` call shape and
   the negative proof that no `Cps_spans` installed module/alias exists.
5. Keep located-versus-stripped semantic and UPLC byte equality.

Do not carry the 390-line nested `Array_live_impl.Cps_spans` retrofit forward as
written. Its `locate_named` wrapper gives every same-name occurrence one
declaration/operation location; `derive_locs` then reconstructs occurrence
queues by tree order. This is the name-order mechanism that direct UPLC node
provenance replaces.

## Queue disposition after UPLC origins land

When the controller GREEN carries `TLocated` through CPS codegen and every UPLC
optimizer, a directly located UPLC occurrence owns its coordinate. Do not also
feed that occurrence through a name FIFO. Omit these Karda queues:

- `Array_live_impl.Cps_spans.derived_uses` and every `missing_uses` queue.
- `Residual_sc_fragment.to_source_map_locs(...).use_locs` and matching
  `use_site_names` when consumed by located Karda live/dispatch paths:
  `array_live_impl`, `fc01_live_core`, `fc03_live_core`, `fc05_live_core`,
  `constr_dispatch`, `constr_dispatch_impl`, and the fragment paths in
  `surface.ml`.
- The hand-written `use_locs = named` queues in `fc01_residual.ml` and
  `fc05_residual.ml` after their private span-aware builders emit real node
  origins.

Retain `loc_map` declaration facts, `_program`, exact `output_file`, and any
explicit compatibility queue only for a demonstrably unlocated legacy node.
Such a fallback must have a focused negative showing that no located origin
exists. `fc03_residual_core.ml` and `output_mask_residual.ml` already use empty
queues; keep them empty.

The private residual constructors need special treatment. `Fc01_cps` and the
Array-core residual helpers currently create synthetic/unlocated programs;
public `Fc05_cps.program` must remain unlocated and source-agnostic. Add or use a
private span-aware constructor for source-owned FC01, FC03, FC05, and output-mask
residual compilation. Feed checked/Array-IR spans to `Cps_builder`; do not add a
required location argument to the installed `Fc05_cps.program` API.

If exact `84afdb365` is composed before UPLC provenance GREEN, retain the old
explicit queues as a temporary compatibility path and mark the Karda B05 gate
incomplete. Do not claim exact O0–O3 occurrence attribution from CPS snapshots.

## Required source-coordinate regression coverage

Port `test_ox_cps_spans.ml` as an origin test, not as a fingerprint refresh:

- FC01, FC03, and FC05 live CPS must contain the exact checked/Array-IR spans
  and exact input path.
- For FC01 `matches`, require one stable binder and three retained generated
  uses, then inspect decoded maps at O0/O1/O2/O3. Each retained UPLC occurrence
  must get its own node origin. Add an early-versus-late distinct-coordinate
  case where optimization removes the early occurrence; the survivor must keep
  the late coordinate. This must agree with controller RED `323d92bdb`.
- Assert negative coordinates as well as positives: no declaration coordinate
  on a use, no removed early coordinate after O1/O2/O3, no queue exhaustion
  clamp, no `karda:fusion:*`, and no fixed lines 1–3.
- Shift source by known leading lines and columns and require every decoded
  original coordinate to shift by exactly that delta while UPLC bytes remain
  identical.
- Retain exact path/output-file tests, explicit declaration precedence, empty
  or mismatched source-path rejection, and map-disabled programmatic controls.
- Do not retain the old O0/O1/O2/O3 mapped-name counts/digests
  (`207/204/76/82`) as the approval oracle. Node provenance can change map bytes
  correctly. Preserve the candidate diff for the separate required map-byte
  review; never refresh tracked maps in the lane.

## Bounds conflicts and ordering

The current RB-01 partial branch changes only `test/karda/dune` and adds
`test_enrolled_bounds_purpose.ml`; no production GREEN exists. The planned
bounds GREEN overlaps CPS work in:

```text
src/karda/array_live_impl.ml
src/karda/fc03_live_core.ml
test/karda/dune
```

The broader bounds audit also expects changes in `surface.ml`,
`constr_dispatch.ml`, and `narrowing_impl.ml`. Those are not net changes in
`504370356..c4a99817d`, but they are Phase B queue-consumer review points.

Use this order in one new isolated worktree after all prerequisites are exact:

1. controller integration head with approved bounds substrate;
2. reviewed RB-01 Karda production GREEN, including corrected 52-walk plus
   separate Cancel counters;
3. reviewed controller Phase B plus UPLC occurrence-provenance GREEN;
4. port the final Karda behavior above, resolving the three direct overlaps;
5. verify every bounds-strict wrapper from the RB-01 head is unchanged after
   the span port.

Do not cherry-pick `e74ed58f4`/`c4a99817d` over bounds. Rebuild the small
span-aware call sites on the composed base. This avoids restoring optional or
unbounded fragment calls and avoids reinstating the name-queue retrofit.

## Public API boundary

The final Karda range must change no Karda `.mli`, public function type, wrapped
module inventory, or installed self CRC. `Cps_spans` stays absent as a unit;
`Fc05_cps.program` keeps its old call shape; `Array_core` public programmatic
constructors stay source-agnostic.

`84afdb365` itself changes only CPS implementation plus documentation comments
in two `.mli` files; its exposed function types are unchanged from Phase A.
The future controller UPLC `TLocated` constructor proposed by the provenance
analysis is a separate installed additive variant/API decision and requires its
own explicit approval and installed exhaustive-match client. Karda must not
silently create that public API change.

## Bounded composition gates

Run after the isolated composed implementation exists:

```text
dune exec test/karda/test_ox_cps_spans.exe
dune exec test/karda/test_enrolled_bounds_purpose.exe
make test-karda
make examples-karda
dune build @install
make test-common-findlib-link
make test-golden-sourcemaps
make test-example-sourcemaps
make test-family-l4-public-compile
make test-family-portfolio
make test-family-native-identity
git diff --check
git status --short
```

All long commands need the project timeouts. The focused span suite, bounds
suite, and installed-client API/CRC checks are mandatory before any replay
recommendation. Map-byte changes stop for controller review; they are not fixed
by editing frozen artifacts in the Karda lane.

