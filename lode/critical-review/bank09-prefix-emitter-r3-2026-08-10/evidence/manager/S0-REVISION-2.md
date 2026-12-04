# S0 work-order revision 2

Second fresh cleared-context Sol-xhigh verdict: `REVISE`.

Raw response is preserved verbatim at `s0-sol-review-2-response.md`, SHA-256
`83f5d935c8bea864400b78c334692a29371955d1cf999aaae8dab36b6bf8cc91`.
Metadata and stderr remain unchanged under `s0-sol-review-2/`.

Revised work order:

- SHA-256: `aef68a43b201d9c8677ebb92f6dab677211031b3d1cf378b9f8d4add960e577a`;
- bytes: `59113`;
- lines: `1187`.

Exact repairs:

1. `cabolSelectedError` retains no `obs`; it carries producer provenance only.
   Line 564 directly emits the fuel tag, so unrelated selected-error callers
   require no signature expansion.
2. Missing-successor red now uses a typed test-only `CabolPrefix` mutator after
   the real dispatcher and before raw serialization; no impossible step shape
   or byte/text edit is used.
3. Forced same-hash unequal payload is a validating distinct-node positive.
   The negative is a separately typed unequal-payload node-ID alias with a
   truthful category; `UNKNOWN_FVAR` was added.
4. The work order now contains complete recursive keyed netstring productions
   for every lexical value, Name, level, node, stop, shape, event, structure,
   child prefix, success, failure, and end marker.
5. Every charged slot now freezes an absolute cwd, environment, and one literal
   subprocess argv. S3 concurrent peers reserve two charges and 240 seconds
   atomically before either launch.
6. Base name, prop name, fuel, and root context are computed before the
   protected execution, so typed nested failures have live origin/fuel.
7. Runner identity is exact SHA-256+byte-count; live pin encodings are exact;
   pre-edit default/log fixtures and normalized golden paths, sizes, and
   digests are frozen under manager ownership.

No Luna, Lean, Lake, preparation, product replay, push, or deployment occurred.
