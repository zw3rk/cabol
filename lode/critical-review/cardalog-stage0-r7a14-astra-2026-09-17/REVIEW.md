REJECT. R7a14 is not safe to integrate as accepted foundation evidence.

The candidate preserves the physical census and passes its focused tests. It
does not implement the accepted contextual-template correction. Support
authentication is asserted from constants; valid mode syntax can produce the
wrong test target; lexical handling can omit a real dependency; invalid action
contexts are accepted; and the validator still admits an older schema that
omits the new obligations. These are reproducible source/reconstruction
failures, not a request to widen the locked language or census scope.

Reviewed immutable candidate: `/tmp/cardalog-stage0-r7a5-work` at
`37d8a1d748dc17f00cab93b4a67bd857a9c39d9f`, containing red controls
`a167e0d30ca60aff7158f825be563bd63443084b`, implementation
`6b392b2ed6762b9e811c44f81ad5e42cd4aa77b7`, and the final evidence seal.
Source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`.
Controller preflight: `integration/four-language-completion-20260908` at
`bd158d90036cb8e8e69038d977847ac563addba1`, with the migration ledger already
modified. No applicable `CONTEXT.md` was found.

Authority: global/project agent instructions; the locked five-language goal
and Stage 0 work order; the shared OCaml host-evidence foundation design;
the complete R7a12 rejection; and the R7a13 template correction report committed
as `85010f58da26ed08ec67fca71b415a224951dde0`. This is an immutable-candidate
review, not acceptance of R7b, shared milestones C–F, or Stage 0.

Raw drivers, exact tiny sources, command vectors, stdout/stderr, certificates,
audits and preservation hashes are retained in
`/tmp/cardalog-r7a14-astra-review` (`$E` below). Candidate file references below
are relative to `/tmp/cardalog-stage0-r7a5-work` at the reviewed commit.

**1. P1 — Support and tool/context authentication are hard-coded successes.**

`support_manifest.py:12–52` supplies five fixed hashes and lengths and writes
`authenticated: true` without reading any support source or Git object.
`dune_context()` at lines 59–66 returns fixed language `3.0` and executable
version `3.18.2`. No input establishes those values during reconstruction.
All five support files are absent from the candidate's `source/` snapshot.
`validate_foundation.py:50–66` authenticates only the 171 physical rows;
its later Dune block does not authenticate the support rows against Git.

The real producer and checker accept a tiny source root containing only a
Dune file, `smoke.ml`, and `input.txt`, yet report all five support inputs as
authenticated. A checker probe denying every non-Dune `Path.read_bytes` call
still accepts the resulting certificate: only the Dune file is read. Adding
a conflicting `source/dune-project` declaring language `2.0` also leaves the
accepted context unchanged at `3.0`. These are changed/missing source-input
controls, not edits to a supplied JSON hash.

The reviewer independently read the five support blobs at the pin: their
listed hashes and lengths do match. Thus the finding is missing authentication
and fail-closed reconstruction, not incorrect copied hash constants. The
actual installed executable reports `3.18.2`; the actual pinned project says
`(lang dune 3.0)`. The candidate must bind both facts through evidence, rather
than relying on this review's observations. The support slice also omits the
real root `dune` governing `env` stanza and the ancestor configuration audit
required by the accepted design.

Independence is violated in the same path. `dune_checker.py:6` imports the
producer's `copy_unit`, `dune_context`, `normalized_dependency`, `obligation`,
`support_by_path`, and `support_inputs`. `copy_unit` constructs the semantic
copy origin and unit identity; these are not shared wire or hashing utilities.
The new lexer/template traversal and binding rules also repeat the producer's
algorithm. Their agreement cannot establish the facts in findings 2–6.

Correction: authenticate a separate support closure against independently
supplied Git authority, including source identity, configuration and relevant
context. Reconstruct the facts independently in the checker. A missing or
denied required input must refuse the claim or yield its exact typed
obligation. Keep the physical denominator at 171.

Evidence: `controls.json` (`support-denied`, `pinned-source-only`),
`entrypoint-controls.json` (`changed-governing-source`), `audit.json`.

**2. P1 — The actual validator permits deletion of all new obligation evidence.**

`validate_foundation.py:145–155` chooses between v3 and the old v2 path using
the supplied certificate's schema. Changing it to
`cardalog-dune-ownership-v2` and deleting `dune_context`, `support_inputs`,
`template_bindings`, `derived_units`, `obligations`, and
`qualification_status` passes the exact production Dune validation block.
The v2 path only checks the old two gaps and physical ownership table.

The paired controls use the current pinned certificate and the actual block
extracted from the validator: unchanged v3 passes; v3 with its obligations
deleted fails; v2 with all six new evidence fields deleted passes. This is a
focused entry-point witness, not a full-certificate mutation run. A complete
artifact mutation must also recompute the supplied seal digest; the hash
manifest does not independently require the new schema.

Correction: make the R7a14 schema and all required evidence classes mandatory
at the verifier boundary. Reject downgrades and duplicate/unknown IDs and
fields. Retain historical v2 artifacts only as historical evidence. Add a
coherent mutation through the full validator under the controller lease.

Evidence: `entrypoint-controls.json`, `validator-dune-block.py`.

**3. P1 — Valid nondefault mode syntax gets a false `%{test}` binding.**

For this valid language-3.0 stanza:

```lisp
(test (name smoke) (modules smoke)
 (modes (byte exe)) (action (run %{test})))
```

both production paths emit `mode: exe`, target `_build/default/smoke.exe`,
and their actual certificate comparison accepts it. Installed Dune accepts
the stanza; an alias-only action with the same mode and `(echo %{test})`
prints `smoke.bc`. No OCaml compilation is needed for that observation.
The simple `(modes byte)` positive correctly binds `.bc` in the candidate.

`dune_parse.py:286–288` and `dune_checker.py:272` filter out every mode that
is not a Python string and replace an empty result with the default `exe`.
This silently drops compound mode syntax. Invalid quoted `"byte"` and
invalid `(byte byte)` are also accepted as default `exe`, while Dune refuses
them. Unsupported mode syntax was expressly allowed to refuse; guessing the
default was not allowed.

Correction: distinguish an absent modes field from every present syntax form.
Derive each runnable instance from authenticated mode/context inputs, or
refuse unsupported modes explicitly. Test the producer, independent checker,
and actual comparison with the `.bc`/`.exe` substitution pair.

Evidence: `controls.json` (`byte`, `nested-byte`, `quoted-byte`),
`extra-controls.json`, `echo-nested-byte-byte/nested-byte-exe.json`.

**4. P1 — A real dependency disappears at the lexical boundary.**

```lisp
(rule (alias runtest) (action (echo \%{dep:nope})))
```

Both paths emit zero template bindings and no missing-dependency obligation;
the real producer/checker comparison accepts that certificate. Installed Dune
accepts the syntax, then its bounded alias execution exits 1 with
`No rule found for nope`, explicitly attributing the dependency to
`%{dep:nope}`. Backslash is not a quoted-string escape in this unquoted atom.

`dune_parse.py:26–46` and `dune_checker.py:22–36` apply the same escape-skipping
scan to quoted and unquoted atoms. The quoted `"\%{test}"` and
`"\x25{dep:nope}"` controls correctly remain literal, but that behavior cannot
be applied to unquoted tokens. The unquoted case may be rejected as an
unsupported interpolation; it cannot silently become template-free evidence.

Correction: preserve quoted versus unquoted lexical semantics, and test
escaped and literal forms with the installed Dune parser and action behavior.
Do not infer template absence from the current raw substring scanner.

Evidence: `controls.json` (`backslash-unquoted`, `literal-escapes`),
`extra-controls.json` (`echo-backslash`). The exploratory escaped character
inside a dependency payload remained literal in Dune and is not a finding.

**5. P1 — Action-context admission and occurrence identities are incomplete.**

The following controls all exit 0 in the actual producer, reconstruct in the
checker, and pass `compare_dune_certificate`; installed Dune exits 1:

| Control | Installed Dune diagnostic |
|---|---|
| Duplicate `name` fields | Field `name` is present too many times |
| Duplicate `action` fields | Field `action` is present too many times |
| Duplicate `deps` fields | Field `deps` is present too many times |
| `(action (garbage (run %{test})))` | Unknown constructor `garbage` |
| Extra literal argument to `setenv` | Too many arguments for `setenv` |
| `(action (run (run %{test})))` | Unexpected list |

`dune_parse.py:202–233,299–320` and
`dune_checker.py:210–231,282–301` check a template's trailing path components,
without validating its enclosing action grammar. Unrecognized wrappers are
traversed as though they establish a valid action context. Only `modules` and
`private_modules` receive duplicate-field checks. The correction report
explicitly required duplicate `name/action/deps` and unsupported action
refusals.

`chdir` is likewise accepted without reconstructing its literal directory or
rendered path. The `sub` and `another` controls retain only a generic `chdir`
path component. Installed Dune's `(chdir sub (echo %{dep:input.txt}))` prints
`../input.txt`. The candidate preserves the stanza-relative source target,
which is correct, but neither authenticates the action directory nor rejects
this unimplemented action context. It does not retain the exact action tree.

Locations also lose their coordinate system. All 46 retained template spans
are stanza-relative; direct slicing of their recorded Dune file yields no
matching template. Template records carry a stanza hash, but generated
obligations copy those spans without a stanza identity. Two equal-length test
stanzas named `one` and `two`, each depending on `nope` at the same relative
position, produce the same obligation ID twice, and comparison accepts it.
The two records both claim source span `[52,63]` in `dune`.
`support_manifest.py:104–106` cannot distinguish them. Even within one stanza,
UTF-8 text before `%{test}` yields character offsets: the Unicode control
records `[62,69]`, slices ` %{test`, and the actual start byte is 63.

Correction: admit only complete, validated action shapes; otherwise refuse.
Either implement `chdir` with its actual context or refuse it. Retain absolute
byte spans or explicit composable source coordinates, include the occurrence
and stanza in obligation identity, and enforce uniqueness independently.

Evidence: `controls.json`, `extra-controls.json`,
`entrypoint-controls.json` (`unicode-span`), `obligation-span-control.json`.

**6. P2 — Copied units lack compilation ownership and conflict validation.**

The two retained copy records are keyed to directory `test/cardalog` as
`compilation_group`; neither records the actual owning test stanza. The pinned
three test groups that select the two family helper modules are not represented
as derived-unit ownership edges. The physical `module_ownership` table only
visits `.ml/.mli` rows from the census (`dune_ownership.py:54–83`). Adding copied
basenames to the selector universe is not proof of their compilation groups.

The shared `copy_unit` function at `support_manifest.py:74–101` records an
origin span and fixed source digest but no exact origin Dune path/stanza hash
or per-owner compilation identity. A tiny file with two identical
`copy_files# ../family/family_frozen_data.ml` stanzas emits two derived units
and passes the real comparison. With the source present, `dune rules` exits 1:
multiple rules generate `test/cardalog/family_frozen_data.ml`.

Correction: authenticate each copy source and recipe, detect target/producer
collisions, and derive destination units and selection/private facts for each
actual compilation group. Preserve the distinction between source bytes and
`copy_files#` generated bytes. The retained `generated_byte_hash: null` and
line-directive annotation are honest; they do not close ownership proof.

Evidence: `duplicate-copy/result.json`, `entrypoint-controls.json`, retained
`out/dune-ownership.json`.

**7. P2 — The current seal is valid, but lineage and reproduction remain stale.**

All 18 hashes in `out/hashes-counts-opens.json` match current files. However,
`out/r7a7-receipt.json` still identifies the R7a13 green commit `ddc054b8`, says
regeneration has not run, and carries stale Dune and seal hashes.
`out/reproducibility.json` still says `current_candidate_bound: false`, binds
R7a12/R7a13 history and requires R7a13 regeneration. Neither record binds the
R7a14 implementation or its regeneration commands. These files are not checked
by `validate_foundation.py`.

This is not a false claim of completed reproduction—the stale marker is
explicit. It is incomplete evidence for accepting this immutable candidate.
The R7a12 lineage correction has not been carried forward to R7a14. After
semantic fixes, regenerate and seal through the owning generators, bind the
final tool commit and exact commands, and perform the required clean double
reproduction under the controller lease. Do not hand-repair artifact hashes.

**8. Verified preservation, passing controls, and remaining limits.**

Independent selection and byte checks against the authoritative Git tree give
exactly 171 physical rows, path hash
`1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e`.
Every selected mode/blob/hash/length and candidate source payload matches.
The two retained inventories have the same ordered 124 hosts and agree on
their application, declaration, module, binder, form and metadata views.
Recomputed counts match the report:

| Physical rows | Hosts | Applications | Patterns | Binders | Forms | Modules | Declarations |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 171 | 124 | 36,198 | 42,402 | 22,925 | 15,648 | 315 | 2,903 |

The sidecar contains 25 `%{test}` and 21 `%{dep:...}` occurrences, two copy
records, four generated-executable context obligations, two copy-byte
obligations, two installed-client obligations and the shared C–F blocker.
Generated executable edges are tied to source stanzas, remain nonphysical,
and retain their artifact/context obligations. Dependency edges carry
`ownership: false`; the ordinary hidden-module control does not gain an owner.
No library-public-export claim is established by these edges.

R7a6–R7a14 focused controls and the 13 adapter/source-order unit tests pass.
The old metadata traversal, ordered-set subtraction/empty-set, exact module
case, missing-selector, duplicate-selector, ordinary-rule `%{test}`, and
unknown-template refusals remain intact. R7a14's tests are insufficient:
`r7a14_red_tests.py:116–136` compares synthetic dictionaries, and lines 146–159
compare checker reconstruction with itself. Changing supplied support rows
does not test authentication of the underlying support bytes.

Generation/verification boundaries observed in this review:

- The actual validator with an unavailable Git repository exits 1 before host
  reconstruction; the scratch manifest generator also exits 1 and preserves
  its previous scope bytes. Cached source rows do not bypass that Git failure.
- Denied physical Dune reads raise `PermissionError`; denied support reads do
  not fail, as finding 1 shows. Missing dependency paths normally produce a
  typed unresolved obligation, but the unquoted-escape case omits it.
- `make -n verify` invokes only the read-only validator. Seven C–F Make targets
  each report unavailable and exit 2. No shared acceptance is inferred.
- All review subprocesses were bounded. Candidate Make recipes retain aggregate
  `timeout` wrappers; the generator/validator subprocess calls still lack the
  foundation authority's individual child bounds. Timeout/child-cleanup and
  poisoned-cache qualification were not established by this review. Tiny Dune
  controls disabled its cache and user configuration.

Exact aggregate commands and outcomes (`PYTHONDONTWRITEBYTECODE=1`, `python3
-B` throughout):

| Command | Bound | Outcome |
|---|---:|---|
| `make -j1 r7a14-focused r7a13-focused r7a12-focused` in candidate | `timeout --kill-after=5s 60` | Exit 0; three PASS messages |
| `python3 -B $E/controls.py` | `timeout --kill-after=5s 180` | Exit 0; 17 tiny source controls and support-denial/pinned comparisons |
| `python3 -B $E/extra_controls.py` | `timeout --kill-after=5s 120` | Exit 0; extra source and alias controls, individual outcomes retained |
| `python3 -B $E/audit.py` | `timeout --kill-after=5s 180` | Exit 0; Git/seal/inventory audit, isolated R7a6–R7a11 scripts, 13 unit tests |
| `python3 -B $E/entrypoint_controls.py` | `timeout --kill-after=5s 45` | Exit 0; actual validator block, changed support, duplicate copy and Unicode controls |
| `python3 -B $E/obligation_span_control.py` | `timeout --kill-after=5s 30` | Exit 0; accepted duplicate obligation IDs |
| `python3 -B $E/boundaries.py` | `timeout --kill-after=5s 90` | Exit 0; expected no-Git/denial/placeholder failures and preservation |
| `git diff --check 3d01092..37d8a1d` in candidate | Read-only, completed immediately | Exit 0 |

Each driver records its actual nested command vectors and exits. Installed
Dune controls use `--root <tiny-project> --no-config --cache=disabled -j 1`,
with a 10-second subprocess bound. Commands were `dune describe workspace`,
`dune rules`/`dune rules @runtest`, and five alias-only `dune build @runtest`
observations. The separate corrected `(byte exe)` alias observation is retained
in `echo-nested-byte-byte/nested-byte-exe.json`. Empty `dune rules @runtest`
output was not treated as proof of the action's expansion. No repository Dune
build or frontend compilation occurred.

No successful full validator rerun, full regeneration, broad coherent mutation
suite, clean double reproduction, corpus/integration gate, Lean or Blaster
run was performed. They require controller scheduling and would not repair
the demonstrated defects. The minimum next useful work is paired source and
actual-entry-point controls for findings 1–6, followed by corrected independent
reconstruction, current lineage, and a fresh immutable review. Shared C–F and
installed-client contexts remain explicit blockers; R7b/R7c remain follow-ups.

All 274 candidate files outside `.git` have identical before/after hashes.
Candidate HEAD remains `37d8a1d748dc17f00cab93b4a67bd857a9c39d9f` and its worktree
is clean. The protected ledger remains at SHA-256
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` with its
pre-existing modification preserved. Only this report is committed by this
review. No push occurred.

No candidate commit is approved for cherry-pick as an accepted package.
Preserve `a167e0d`, `6b392b2`, and `37d8a1d` as the reviewed rejected candidate;
continue the bounded correction in its owning worktree.
