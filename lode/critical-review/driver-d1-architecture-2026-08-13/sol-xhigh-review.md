Verdict: **conditional PASS-to-implement D1 before profile enrollment**.

Current HEAD `b2085e80bdb96c5292540adb9c2f4a1b29115e53` contains the accepted R1 architecture and work order, but not the R1 implementation. Therefore:

- Freeze D1 now.
- Dispatch D1 only after the R1 implementation and its public profile-resolution/binding API pass review.
- Do not wait for an accepted profile entry, R2–R5, D2, or D3.
- Keep the production registry empty. Positive D1 behavior uses a sealed test-only authority.
- Refine the dependency graph to `R1 types/API → D1 → D2`; `R2–R5 + D2 → D3`.

This slice does not close S-04. Current `compile-examples` remains unchanged and unsafe. Also, R1 currently has no `cabol` language ID, so the root CABOL corpus cannot become a real accepted-profile adapter until that separate authority decision is reviewed.

Key boundary: D1 resolves only `Route_profile_id.t` through the closed R1 registry. It never accepts `Receipt_r1.Parsed.t`, caller-created profiles, manifest-supplied argv, or caller-supplied profile digests.

Paste-ready Luna work order:

```markdown
# D1 — checked recursive public-route manifest, discovery, and path engine

Implement the smallest controller-owned D1 driver slice in a fresh isolated
worktree.

D1 parses and checks a typed NUL-delimited manifest, recursively inventories
source roots, resolves accepted route-profile IDs, reserves a private artifact
root, and instantiates complete argv arrays without executing them.

D1 does not launch a compiler or any other process. It does not supervise
signals, timeouts, descendants, or output. It does not parse, create, execute,
or publish receipts.

## Dispatch prerequisite

Base this lane on an independently accepted R1 implementation which provides:

- distinct nominal `Route_profile_id.t` and related R1 types;
- closed accepted-profile lookup by ID only;
- an opaque accepted profile value;
- typed complete-template binding and argv instantiation;
- typed input/output roles, path policy, exit policy, source suffix policy,
  capabilities, and complete profile SHA-256;
- no caller-visible profile constructor or registry override.

The accepted registry may and normally will be exactly empty.

If these APIs are absent or require `Receipt_r1.Parsed.t`, STOP. Do not duplicate
R1 types or widen R1 under this work order. Request a separate bounded R1 API
follow-up.

## Read first

Read fully:

- global and repository AGENTS.md / CLAUDE.md and applicable CONTEXT.md;
- the active goal attachment;
- `lode/language-family/PREREQUISITE-STAGE0-2026-08-13.md`;
- `lode/critical-review/four-language-prerequisites-architecture-2026-08-13/sol-xhigh-review.md`;
- `lode/language-family/FOUR-LANGUAGE-WHOLE-CODE-REMEDIATION-PLAN-2026-08-13.md`;
- `lode/language-family/WO-RECEIPT-R1-CLEANROOM-2026-08-13.md`;
- the R1 architecture review and accepted implementation diff;
- all four prerequisite language architecture reviews;
- `lode/FULL-COMPLETION-STATUS.md` S-03 and S-04;
- the M-V3 through M-V8 README and Sol review records;
- current Make example targets;
- current `scripts/test/family/check_language_sample_parity.py`;
- the rejected S-04 evidence and uncommitted candidate only as failure
  evidence. Do not copy its implementation.

Do not open, copy, repair, or cherry-pick rejected M-V3 through M-V8 product
source.

## Base and process

Record BASE, branch, worktree, tracked/untracked state, and unrelated dirt
before editing.

Use TDD. Add the focused test first and preserve the exact initial RED command
and output.

One initial Luna implementation attempt and at most two materially different,
evidence-directed repair attempts are authorized. Never push. Do not add
attribution trailers.

## Corrected dependency and claim boundary

D1 depends on the accepted R1 types/API, not on registry population and not on
R2–R5.

The corrected narrow dependency is:

```text
accepted R1 types and closed-registry API ─► D1 manifest/path engine ─► D2
R2–R5 + accepted D2 ─► D3 live receipt integration
```

D1 PASS proves no public route and no receipt evidence. With the registry
empty, production preparation must reject every nonempty route manifest as an
unknown accepted profile and return no execution-ready plan.

Do not change `compile-examples`, any language example target, the parity
manifest/checker/report, or any cell state in D1.

## Exact ACL

Only:

- new `src/family_driver/dune`
- new `src/family_driver/driver_d1_core.ml`
- new `src/family_driver/driver_d1.ml`
- new `src/family_driver/driver_d1.mli`
- new `test/family_driver/dune`
- new `test/family_driver/test_driver_d1.ml`
- new `test/family_driver/test_profiles.ml`
- additive `Makefile` wiring for phony `test-driver-d1`

Create a separate `cabol.family_driver` library depending on
`cabol.family_evidence`, `cabol.common`, and `unix`. Do not add Unix to the pure
R1 library.

`driver_d1_core` must be a non-installed private library/module. The public
`Driver_d1` facade fixes its authority provider to the R1 closed registry.
Only the test executable may instantiate the private core with synthetic
profiles.

No frontend, backend, examples, scripts, parity files, R1 files, Nix files,
package metadata, documentation, or Blaster paths may change.

## Raw manifest format

Use one bounded UTF-8 byte stream with NUL-delimited tokens.

Exact prefix:

```text
cabol.family.driver-manifest\0
1\0
<canonical-record-count>\0
```

Require exactly one terminal NUL. Reject an unterminated final field, an extra
terminal NUL, trailing tokens, or a record-count mismatch.

Record tags and exact fields are:

```text
discover-root\0<root-id>\0<cow-relative|absolute>\0<root-path>\0<source-suffix>\0
input-root\0<root-id>\0<cow-relative|absolute>\0<root-path>\0
case\0<case-id>\0<positive|negative|invalid>\0<discover-root-id>\0<source-relative-path>\0
route\0<route-id>\0<case-id>\0<route-profile-id>\0
file-binding\0<route-id>\0<typed-slot-id>\0<root-id>\0<relative-path>\0
arg-binding\0<route-id>\0<typed-slot-id>\0<canonical-zero-based-ordinal>\0<whole-token-value>\0
```

Use `cwd-relative`, not `cow-relative`, in the implementation. The spelling
above must be corrected in tests and code; no compatibility alias is allowed.

Require canonical record order:

1. roots by root ID;
2. cases by case ID;
3. routes by route ID;
4. bindings by route ID, slot ID, and ordinal.

Rules:

- maximum raw size: 1 MiB;
- maximum token size: 4 KiB;
- maximum 64 roots, 4096 cases, 4096 routes, and 16384 bindings;
- maximum path depth: 64 components;
- valid UTF-8 only;
- reject BOM and control characters in IDs and paths;
- canonical unsigned decimal only, with no sign or leading zero;
- reject duplicate IDs, duplicate bindings, unknown tags, wrong arity,
  unknown class, empty required fields, and unknown route-profile IDs;
- root/case/route/slot IDs are bounded typed values, not interchangeable
  string aliases;
- source suffix is a single canonical suffix such as `.pascard`;
- a discover root’s suffix must agree with every accepted profile used under
  that root;
- the manifest contains no executable, argv array, selector, operation,
  language version, profile definition, profile digest, output destination,
  receipt, expected stdout/stderr, or free-form evidence field.

A case class is inventory classification only. D1 does not interpret any
nonzero process exit as a negative result. D2/R3 own strict outcome
classification.

## Path behavior

Capture the initial invocation directory and PATH once at public entry.

- A `cwd-relative` root is resolved against the captured invocation directory,
  never the repository root, manifest directory, or a later `chdir`.
- An `absolute` root must be a canonical absolute POSIX path.
- Reject a basis/path mismatch.
- Root-relative case and binding paths must never be absolute.
- Reject empty components, repeated `/`, `.`, `..`, trailing `/`, root escape,
  NUL, and non-normalized spelling.
- A literal backslash is an ordinary POSIX filename character. Do not interpret
  it as a Windows separator.
- Reject a manifest file whose leaf is a symlink.
- Reject discover-root and input-root leaf symlinks.
- Do not follow symlinks during recursive discovery.
- Canonicalize only trusted existing parent prefixes. Never use `realpath` to
  turn an untrusted root-relative source through a symlink.
- Keep both logical `(root-id, relative-path)` identity and resolved absolute
  physical path. Logical identity is independent of checkout and artifact-root
  location.

A bare executable token belongs to the accepted route profile. Resolve it once
through the captured PATH:

- fail on an empty PATH entry;
- resolve relative PATH entries against the captured invocation directory;
- use the first regular executable candidate;
- retain its absolute resolved path in the plan;
- changing PATH later must not change the plan.

Do not resolve `CABOL_BIN=cabol` beneath the repository. The manifest cannot
override the executable.

If a later accepted R1 profile permits a slash-containing executable token,
slash-relative means relative to the captured invocation directory and absolute
means exact absolute behavior. Current R1 policy may forbid such literals; do
not weaken it in D1.

## Recursive inventory

Use OCaml filesystem operations. Do not shell out to `find`, `sort`, or any
other command. Do not use shell globs or process substitution.

For each discover root:

- walk recursively with deterministic UTF-8 byte ordering;
- collect regular files with the exact declared suffix;
- compare the discovered set with the distinct manifest case-source set;
- reject every discovered matching source omitted from the manifest;
- reject every manifest source which is missing;
- reject a matching directory, FIFO, socket, device, or other non-regular node;
- reject source symlinks, directory symlinks, and broken symlinks;
- reject overlapping discover roots and path aliases;
- fail on open, read, readdir, lstat, close, permission, or encoding errors.

Nonmatching regular documentation/artifact files may be ignored. A symlink
encountered anywhere inside a discover root is not ignored.

Multiple routes may refer to one case. One source path has exactly one case
class.

Snapshot the manifest and every source/input file using:

- logical path;
- device and inode;
- file kind and link count;
- byte length;
- exact bytes/SHA-256;
- relevant stat values.

Before returning an authorized plan, rescan the source sets and re-read every
bound file. Reject:

- added or removed matching sources;
- replacement/rename;
- changed bytes, including same-length and restored-mtime changes;
- changed kind, inode, link count, or permissions;
- changed manifest bytes.

Expose a final `revalidate` operation for D2 to call immediately before launch.
State explicitly that D1 detects sequential stale snapshots but does not prove
freedom from a hostile filesystem TOCTOU race after revalidation.

Do not expose source snapshot digests as receipt or qualification authority.

## Accepted-profile resolution and argv

The manifest supplies only a nominal `Route_profile_id.t`.

Resolve every ID through the R1 accepted registry. The public API must expose
no:

- registry parameter;
- profile constructor;
- `prepare_with_registry`;
- accepted-profile override;
- generic profile digest API;
- manifest-supplied argv;
- conversion from `Receipt_r1.Parsed.t`.

`Receipt_r1.Parsed.t` must not occur in a D1 public signature. D1 does not parse
an identity receipt. D3 may later consume only `Receipt_r1.Accepted.t`.

For each accepted profile:

- validate its source suffix, case-class capability, input/output roles,
  required slot set, cardinality, and publication/path contract;
- bind source or invalid-source from the case;
- bind file and fixed-cardinality argument slots only from matching typed
  binding records;
- derive every artifact output path under the private route directory;
- reject missing, duplicate, extra, or unconsumed bindings;
- reject path/output aliasing and duplicate destinations;
- call the R1 complete-template instantiator;
- replace only typed whole-token slots;
- preserve every fixed token exactly;
- reject NUL in every argv token;
- never find or infer an operation, selector, language, or route from an argv
  position.

The opaque public plan must retain the accepted profile value and complete
profile digest. Returning an argv copy does not let a caller create another
authorized plan.

Test exact nested shapes, including selectors at different positions, such as:

```text
tool contract compile --validator Vesting --source SOURCE --out OUT --map MAP
tool compile --flagship fc03 SOURCE -o OUT
tool --native bounded-auth eval SOURCE --fixture INPUT
```

The manifest must not be able to insert, delete, reorder, or replace fixed
tokens.

## Private artifact-root reservation

Require an explicit artifact-parent argument. It follows the same
cwd-relative/absolute rules.

After manifest, discovery, file snapshots, and profile authorization pass:

- reserve one unique child directory with exclusive creation;
- mode must be 0700;
- record owner, device, and inode;
- create one private route subdirectory per route;
- derive all product paths from typed profile output roles;
- never use `/tmp/_cabol_example.uplc` or any fixed/predictable shared target;
- never accept an artifact/output path from the manifest;
- two preparations must reserve different roots;
- verify the root is still the same inode and contains only the planned empty
  layout before returning.

The physical artifact-root path is not part of R1 canonical profile identity.

Provide a bounded `release_unstarted` operation which removes only the known
empty directories if their recorded identity still matches. Refuse recursive
cleanup if an unexpected node exists. D1 must never recursively delete a
caller path or an unverified root. D2 will own post-launch cleanup.

On setup failure, remove only verified empty paths created by this invocation.
Report any cleanup residue explicitly.

## Public API

Expose only a narrow facade similar to:

```ocaml
module Plan : sig
  type t
  val entries : t -> Entry.t list
  val artifact_root : t -> string
  val revalidate : t -> (unit, error) result
  val release_unstarted : t -> (unit, error) result
end

module Entry : sig
  type t
  val route_id : t -> string
  val case_id : t -> string
  val case_class : t -> [ `Positive | `Negative | `Invalid ]
  val route_profile_id : t -> Route_profile_id.t
  val argv : t -> string array
  val logical_source : t -> string
end

val prepare :
  manifest_path:string ->
  artifact_parent:string ->
  (Plan.t, error) result

val error_code : error -> string
val error_message : error -> string
```

Return defensive copies from collection, byte, and argv accessors.

`Plan.t` is execution-ready only because every profile came from the accepted
R1 registry. Parsed manifests, inventories, snapshots, and the generic core
plan remain private and untrusted. D2 must accept only public `Plan.t`.

Use stable error codes and located record/case/route/path diagnostics.

## Empty-registry test architecture

Production registry count must stay exactly zero. Do not add a provisional,
syntax-only, test, CABOL, or planned profile to it.

Non-vacuous positive tests use `test_profiles.ml`:

- the test executable links the non-installed private D1 core;
- it supplies three or more synthetic typed profiles;
- synthetic profiles cover nested argv, different selector positions,
  source/invalid-source, artifact roles, file input, and argument cardinality;
- no synthetic profile symbol or constructor appears in the installed
  `cabol.family_driver` library;
- no test profile can produce public `Driver_d1.Plan.t`.

Also test the public facade with a valid nonempty manifest. It must reject with
`unknown-accepted-profile`, create no artifact root, and return no plan.

This gives real positive parser/discovery/path/argv tests without pretending
that a production route is accepted. R1’s own tests remain responsible for its
profile constructor invariants. The first future profile-enrollment change must
add an exact positive public-adapter test and full single-field mutations.

## TDD matrix

Write tests first. Every mutation uses a fresh fixture and asserts the exact
error code and location. Do not use a label ledger, process-global positive
cache, or one generic failure in place of the named condition.

Positive core fixtures:

1. recursive positive, negative, and invalid cases;
2. nested directories;
3. duplicate basenames in different directories;
4. spaces and a literal backslash in filenames;
5. one case with multiple routes;
6. relative manifest, roots, inputs, and artifact parent;
7. absolute manifest, roots, inputs, and artifact parent;
8. equivalent logical inventory from two invocation directories;
9. exact complete argv for all synthetic profile shapes;
10. two preparations use distinct private roots;
11. revalidation with no change;
12. verified empty-root release.

Malformed manifest mutations:

1. empty, oversized, invalid UTF-8, BOM;
2. missing/double terminal NUL;
3. truncation, trailing token, count mismatch;
4. unknown tag and wrong record arity;
5. duplicate root/case/route/binding;
6. noncanonical integer and out-of-cap counts;
7. unknown class, basis, slot, root, case, route, or profile;
8. noncanonical record order;
9. forbidden manifest argv/executable/profile/evidence-shaped records;
10. missing, extra, duplicate, and unconsumed bindings.

Path/discovery mutations:

1. relative/absolute basis mismatch;
2. absolute child, `.`, `..`, repeated separator, trailing separator, escape;
3. root, directory, source, input, and broken symlinks;
4. missing listed source;
5. unlisted matching source;
6. matching directory, FIFO, socket, and other unexpected node;
7. unreadable root/source/input;
8. overlapping roots and logical/physical alias;
9. source/input changed after snapshot;
10. same-length, restored-mtime byte mutation;
11. add/remove/rename between scan and revalidation;
12. manifest changed after its initial read.

Profile/argv mutations:

1. production empty-registry rejection;
2. wrong source suffix;
3. wrong case-class capability;
4. missing/extra/duplicate file and argument slots;
5. wrong fixed-cardinality argument ordinal;
6. artifact role collision and path alias;
7. fixed selector at position 1, 2, and after nested command tokens;
8. attempted fixed-token insertion/reordering is impossible/rejected;
9. PATH first-match behavior;
10. bare executable missing/non-regular/non-executable;
11. empty or relative PATH element policy;
12. PATH mutation after preparation does not alter argv.

Artifact-root mutations:

1. parent missing, symlink, non-directory, or unwritable;
2. exclusive creation collision;
3. subdirectory creation failure;
4. unexpected file/symlink after reservation;
5. root inode replacement;
6. failed preparation preserves unrelated sentinels;
7. `release_unstarted` refuses unexpected content;
8. no access to the legacy `/tmp/_cabol_example.uplc` path.

## Pure-D1 prohibitions

Production D1 code must not launch or supervise a process. Prohibit:

- `fork`, `create_process`, `exec`, `system`, `Sys.command`;
- `open_process*`;
- signal handlers, process groups, kill, wait, threads, or Lwt;
- timeout/output-cap logic;
- compiler or PluC invocation;
- receipt parsing, runtime outcomes, cost, Flat, publication, or comparison;
- current parity checker imports;
- shell `find`, globs, process substitution, or command strings.

Filesystem reads, lstat, directory walking, SHA-256 snapshotting, executable
PATH resolution, and private empty-directory reservation are in scope.

## Bounded gates

Run:

```sh
timeout 1200 nix develop -c dune build test/family_driver/test_driver_d1.exe
timeout 1200 nix develop -c dune exec test/family_driver/test_driver_d1.exe -- -runner sequential
timeout 1200 nix develop -c make test-driver-d1
timeout 1200 nix develop -c make test-receipt-r1
timeout 1200 nix develop -c make test-sha256
timeout 1200 nix develop -c dune build @install
timeout 1200 nix develop -c make test-family-native-identity
timeout 1200 make test-language-sample-parity-self-test
timeout 1200 make test-language-sample-parity-audit
timeout 1200 make check-language-sample-parity-generated
timeout 1200 make test-language-sample-parity
```

The completeness target must remain exit 2 with exactly
0 example / 16 test-only / 0 absent.

Also run:

- exact empty accepted-registry assertion;
- installed-artifact scan proving no core test authority or synthetic profile
  is installed;
- static scan for prohibited process/signal/receipt APIs;
- static scan for public registry/profile injection;
- byte-identity check for current parity JSON/checker/wrapper/report;
- `git diff --check`;
- exact ACL check from BASE, including untracked files;
- attribution-trailer scan.

Run `timeout 1200 nix develop -c make compile-examples` only as an unchanged
legacy regression probe if the prebuilt compiler is available. Record that its
PASS does not qualify D1 and that its current shared-output implementation
remains open S-04 debt.

Obtain a fresh cleared-context Sol xhigh D1 trust-boundary review.

## Stop rules

STOP and reject on:

- D1 dispatched before the accepted R1 implementation/API exists;
- any production accepted-profile entry added for testing;
- invented CABOL or four-language route profile;
- caller-created profile authority or injectable public registry;
- any use of `Receipt_r1.Parsed.t` as authority;
- manifest-supplied executable, argv, selector, operation, output path,
  profile definition, digest, receipt, or evidence;
- fixed-position argv inference;
- shell/process/signal/timeout/descendant work;
- unchecked glob/find discovery;
- omission, unexpected source, symlink, or stale mutation false-green;
- shared or predictable artifact destination;
- recursive deletion of an unverified path;
- test-only authority present in `@install`;
- replacement of current Make example targets;
- parity-file drift or cell promotion;
- claim that D1 closes S-04, D2, D3, R2–R5, a route, receipt, or parity cell;
- out-of-ACL change, test weakening, exhausted attempts, or non-PASS review.

## Claim on PASS

D1 PASS means only:

- strict bounded typed NUL manifest parsing;
- recursive fail-closed source inventory;
- explicit invocation-relative and absolute path behavior;
- omission, unexpected-node, symlink, and sequential stale-snapshot rejection;
- ID-only resolution through the accepted R1 registry;
- exact complete argv instantiation from accepted profiles;
- private unique unstarted artifact-root planning;
- an opaque execution-ready plan type which cannot be created from syntax-only
  data.

With an empty registry, no production route is executable.

D1 PASS does not close S-04, because D2 process supervision and D3 live receipt
integration are absent and current Make targets are unchanged. It proves no
compiler execution, signal cleanup, runtime outcome, receipt, artifact
qualification, public route, or parity cell.
```

No files were changed and no builds were run during this review.
