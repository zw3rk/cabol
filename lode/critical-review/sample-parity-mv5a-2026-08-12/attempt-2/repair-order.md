# REPAIR ORDER — M-V5A attempt 2

Date: 2026-08-12
BASE/worktree/branch/ACL: unchanged from the first M-V5A WORK ORDER.
This is the final authorized Luna attempt for M-V5A.

## Why attempt 1 is rejected

The aggregate and 16 original schema cases passed, as did the accepted v2
gates after the manager restored the ignored `dune-project`. The manager then
executed fresh structured counterexamples against the public API. They proved
the candidate is not promotable:

```text
FALSE-GREEN fictional-source-bytes
FALSE-GREEN arbitrary-natural-output-paths
FALSE-GREEN unknown-cell
FALSE-GREEN non-compile-profile-as-compile
FALSE-GREEN compile-profile-as-runtime
FALSE-GREEN second-sample-consistent-fc-divergence
FALSE-GREEN output-role-alias
FALSE-GREEN arbitrary-cost-provenance-kind
```

Also, `RouteProfile` omits the required exact executable prefix. The candidate
stores only tokens after the executable. These are implementation defects in
M-V5A, not a reason to weaken the work order.

## Scope and law

Repair only the same two ACL files:

- `scripts/test/family/sample_parity_schema.py`
- `test/family/test_sample_parity_schema.py`

Do not edit or migrate the default v2 manifest/checker/wrapper/report, Makefile,
FE code, examples, Blaster, goals, status, or dossiers. No subprocess runner,
receipt, process, `lstat`/inode, filesystem-publication, or live-execution claim
belongs in A. The manager-provided ignored `dune-project` is environment only.

Preserve every first-order requirement in the original work order. Add one
individually executable case for every repaired false green below; do not hide
them inside one aggregate case. All old cases must remain green.

## Required repairs

### 1. Closed repository identities

Generic count policy remains flexible, but identity vocabulary is closed:

- language must be exactly one of `pascard`, `adabasic`, `cardalog`, `karda`;
- cell must be exactly one of `FC01`, `FC03`, `FC05`, `native-showcase`.

Update synthetic fixtures to use `native-showcase`, not invented `NATIVE`.
Keep duplicate logical identity rejection. Add separate cases for unknown
language and unknown cell.

### 2. Source facts must match `root` bytes

Every sample source fact and every group copy of a source fact must be checked
against the actual regular file below `root`: exact path, byte length, and
SHA-256. Continue to require group source membership and exact equality with
the sample authority. Add a case that mutates both the sample and group length
or digest together and prove it still rejects against live root bytes. This is
ordinary static source validation, not a C-stage output-inventory claim.

### 3. Route profile authority is complete and role-safe

`RouteProfile` must own:

- exact profile ID;
- exact status (`executable|planned`);
- exact language/version;
- exact purpose/role (`compile`, `runtime`, or `diagnostic`);
- exact executable prefix, including `dune exec --no-build -- <language>` (or
  another explicitly verified repository prefix if the current CLI uses it);
- exact ordered post-prefix tokens;
- exact placeholder positions/cardinality;
- exact natural output rules.

The exact full rendered argv validator must include and compare the executable
prefix. Reject wrong executable/prefix/language. A group `compile_profile` must
have role `compile`. A vector `runtime_profile` must have role `runtime`.
Diagnostic profiles are not interchangeable with either. Retain planned
non-executable evidence profiles and no invented Karda evidence profile.

Add separate cases for:

- wrong executable prefix;
- check/diagnostic profile used as compile;
- compile profile used as runtime;
- wrong language profile;
- wrong order, extra literal, duplicate/missing placeholder, hidden outcome
  token, and invented uniform CLI.

### 4. Natural output paths and role distinction

Do not ignore the route profile's natural output template. Normalize and bind
the declared required output file fact to the profile rule. At minimum:

- artifact must match the route's `{artifact}` authority;
- natural maps that are derived from the artifact must use the exact reviewed
  derivation (for example `ARTIFACT.map`) or the explicit profile placeholder,
  as specified by that route;
- `artifact` and `map` (and any future separate roles) must have distinct
  normalized paths;
- an Unavailable role must be explicitly allowed by the selected profile; a
  required natural role cannot be silently Unavailable.

This is schema-level path/template identity only. Do not make inode, link,
`lstat`, directory inventory, or live filesystem claims in A.

Add separate cases for arbitrary artifact path, arbitrary map path, and two
roles using the same path. Make positive fixtures use exact profile-derived
paths.

### 5. Closed measured/observed provenance

Replace arbitrary `{kind,id}` provenance strings with exact-key tagged closed
variants. Use only variants that the later receipt/sidecar stages can honestly
bind, for example:

- measured cost provenance: exact receipt/trial authority reference;
- observed Flat provenance: exact sidecar/file authority reference.

Freeze exact required fields for each variant (IDs/digests and file fact where
needed). Reject unknown provenance tags, extra/missing keys, malformed digests,
and ceremonial free-form strings. Typed `Uncosted` and `Unavailable` remain
valid with precise nonempty reasons. Add separate cases for valid measured
cost, valid observed Flat, arbitrary cost provenance rejection, arbitrary Flat
provenance rejection, and extra/missing provenance keys.

Do not claim that A measured anything or observed a live sidecar; it only
validates a typed future authority shape.

### 6. FC equality across every sample occurrence

The law is not pairwise by sample array index. For every FC `(cell, vector-id)`
file authority, pool all occurrences across every language and every sample in
that cell. They must all be the exact same file fact. A second sample may not
introduce a second file authority under the same vector ID even when all four
languages agree with each other on that different value. Also require each FC
cell to contain all four languages and reject incomplete language sets rather
than silently skipping the equality law.

Separate exact authority equality from sample counts. If the schema allows
multiple samples per cell, it must compare every occurrence. Add cases for:

- one-language divergence;
- second-sample divergence in only one language;
- second-sample divergence changed consistently in all four languages;
- missing FC language;
- positive same file fact across all languages/all samples.

### 7. Complete digest mutation and exact cases

Retain group/vector/trial digest coverage. Ensure the newly added executable
prefix, profile role, natural output rules, closed provenance, and full source
authority are included in canonical authorities/digests. Add or extend
individual digest cases so mutating each changes the digest.

## Required verification

Before responding, run under timeout:

```text
timeout 1200 python3 test/family/test_sample_parity_schema.py
python3 test/family/test_sample_parity_schema.py --list-cases
for each case: timeout 1200 python3 test/family/test_sample_parity_schema.py --case CASE
python3 -m py_compile scripts/test/family/sample_parity_schema.py test/family/test_sample_parity_schema.py
git diff --check
```

Do not claim accepted v2 gates unless you actually rerun them in this attempt;
the manager will run them independently in either case. Remove generated
`__pycache__` before response. Do not commit or push; the manager will decide
acceptance after independent tests and Sol xhigh review.

Final response: list every case ID, exact exits, exact changed paths, profile
inventory with prefix/role/status/natural-output rules, remaining frontier, and
no-push confirmation.
