# CardaLog Stage 0 R7a29: execution and package evidence decision

Decision date: 2026-09-18. This is a tool-boundary design, not Stage 0
acceptance. R7a28 remains rejected and immutable at
`02ba1af27bffe8670e7db3f23d999b0af2646c75` in
`/tmp/cabol-cardalog-stage0-r7a28-luna`. The untouched successor is
`/tmp/cabol-cardalog-stage0-r7a29-luna`, branch
`family/cardalog-stage0-r7a29-luna`, at the same base.

Authority is the locked
[five-language goal](../../language-family/GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal),
the [Phase 8 authority](../controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html)
(last change `8199b90a8c91db55db1ec699ae3b24d4b3d3b50f`), and the complete
[R7a27](../cardalog-stage0-r7a27-astra-2026-09-18/REVIEW.md) and
[R7a28](../cardalog-stage0-r7a28-astra-2026-09-18/REVIEW.md) reviews, especially
R7a28 section 9. Applicable project/global rules apply. No `CONTEXT.md` was
found on the controller output path or either candidate's ancestor paths.
Physical source authority stays `e6827f7ef3aca40b685f08f7de10c36af280540e`.

## 1. Decision and the limits that must be explicit

Use a **current trusted supervision session** as the execution authority.
Keep its observations in an append-only in-memory journal. Receipt JSON is an
exact, checked projection of those observations. JSON cannot create an
observation, import a trusted session, or confer authority on an executable.
Hashes identify bytes; they do not witness execution. No signature scheme,
MAC, secret token protocol, or custom cryptography is proposed.

There is an unavoidable distinction between two contracts:

1. A trusted supervisor observed an execution, retained its journal, and later
   checks a submitted projection. Its scratch directories may already be gone.
2. A caller supplies an unsigned historical receipt and reproducible bytes to
   a newly started verifier. This is insufficient to establish that history.

R7a29 implements the first contract. It must refuse the second as
`unwitnessed-history`. It must not run a good generator and then pronounce the
unwitnessed past genuine. This is a deliberate internal evidence/API migration.
The controller explicitly accepted this narrowing for implementation planning
during this design turn: current trusted supervision-session evidence may
support acceptance; detached unsigned history must return `unwitnessed-history`;
fresh verification must not relabel it. This does not approve changing an
existing positive or a held test.

If accepting arbitrary prior-process histories is mandatory, stop here and
escalate that requirement. It needs a separately trusted witness store or an
existing attestation service with a defined owner and access boundary. Neither
exists in these files. A caller-selected file, Git blob, hash, root basename,
environment token, or retained output is not that service. Adding one is outside
this work order. The live-session choice preserves genuine deleted-directory
positives without making an impossible portable-history claim.

Process cleanup has an equally explicit boundary. A process-group signal and a
successful `ps` snapshot are not OS containment. The runner must kill/reap its
leader and every observed owned descendant on all exits, retain observations
across scanner errors, and refuse if cleanup cannot be established. It must not
claim that an unobserved, detached process is absent when the scanner failed.
If the frozen real-scanner controls leave a descendant alive, the package stays
red; it cannot reduce the requirement to “we returned failure.” A stronger
guarantee against arbitrary processes which erase their lineage or cannot be
observed requires an explicit containment facility and a separate decision.
Do not invent a Darwin guarantee from the presence of Python kqueue constants.
The controller explicitly accepted this portable scope during this design turn.

## 2. Trusted inputs and precise ownership

The controller supplies a `TrustedContext` before reading candidate claims:

```text
TrustedContext {
  verifier_root, verifier_commit, verifier_input_manifest,
  authority_repo, source_commit,
  candidate_repo, candidate_commit,
  toolchain_policy, deadline
}
```

The verifier is the independently selected, reviewed program. It does not load
Python code from a candidate output directory or let a candidate choose its
verifier revision. In focused tests the reviewer explicitly selects the tiny
fixture's candidate commit and trusted test tool policy. That fixture authority
must never become a production bypass or default.

`toolchain_policy` is an independently selected input to the trusted verifier,
covered by its reviewed input manifest. It is not a field in the submitted
receipt. Use a small `foundation_toolchain.json` with exact executable entry
paths, resolved file paths, byte lengths and SHA-256 values for Make, Git,
Python, OCaml/findlib, Dune, the shell, timeout and the ownership scanner.
The policy also identifies the Nix tool closure and compiler libraries/config
used to build the two OCaml walkers. Refuse unknown or missing policy entries.
Do not generate a policy from `PATH` during acceptance.

This session observed, by read-only resolution and hashing, these bootstrap
identities. They are concrete review inputs for the policy, not proof that a
past command used them:

| Tool | Exact resolved path | SHA-256 |
|---|---|---|
| Make | `/nix/store/wkq7f52a2xq4n24f545wy2fidm4z14f2-gnumake-4.4.1/bin/make` | `3ae367d99fcb1cccbd82f0f4e397e478ac39c93a27521ce9da3212185e517236` |
| Git | `/nix/store/9pa6rygnkrdp03j4ba0w6yb5qid5x3qb-git-2.49.0/bin/git` | `98e64ec07a7c9bc705eaa252bfbc27848cc4e0030412e97de6b625e0239c4fd8` |
| Python | `/nix/store/36mw05y4716wakn3j9zgbm7wp2bbdly2-python3-3.12.10-env/bin/python3` | `dba1f24b7d8cb0b8bec787a50cad13c38eb390ea80190ebf8e0a9174e200ffd3` |
| OCaml | `/nix/store/g33vax2gr1mai9vlrg2zigd17xzvz4h7-ocaml-5.3.0/bin/ocamlc.opt` | `408bd95ba711df05007179fef9e303fc09ea9eb05708501d88b97d6250af3035` |
| findlib | `/nix/store/gccaaagqw6kxns6jphxmp3arngl6vbcr-ocaml5.3.0-findlib-1.9.8/bin/ocamlfind` | `86738ba0316b603b0b20c04031f4b7ffd9731c58e49e4632aac8ccda30792e88` |
| Dune | `/nix/store/yvyyzsqcbf74aw1bmrmbq4ls1nhsdhg3-dune-3.18.2/bin/dune` | `209af5369dff27a747779fba12dee48c99106742b4b8c68b0f306f8bd8d89680` |
| scanner | `/bin/ps` | `472992c470606d28f577590decfecd7f4a20f832fd92c671bebc6d44790b5d02` |
| timeout binary | `/nix/store/d72z8b7fvvcin2p84x7h5s0abkggplzc-coreutils-9.7/bin/coreutils` | `4901d6b28c7ccb133ea64ede1c27a42fd2edfd0e7b67e297d3ea8d15c9ff36a6` |
| shell | `/nix/store/8ivrpmp3arvxbr6imdwm2d28q9cjsqvi-bash-5.2p37/bin/bash` | `26b707405a0b745ea6aec8c3fc8d71cad6def93e5d8de9043695966cb4ecfee5` |

Preserve an executable's invocation name separately from its resolved file:
the multicall timeout executable is the immediate example. Check policy bytes
before the first use, execute the authorized path, and refuse a requested
replacement. A `PATH` replacement must either be rejected at entry or remain
unreachable under an explicitly selected tool policy; the acceptance tests use
the rejection mode and assert its marker never runs. Pin environment inputs
which can replace tools or code: `MAKEFLAGS`, `GNUMAKEFLAGS`, `MAKEFILES`,
`SHELL`, Python import/startup settings, Git config/replace-object controls,
OCaml/findlib configuration, and dynamic-loader overrides. Use a documented
allowlist, not the ambient environment plus selected overrides. Preserve only
explicit authority values, locale, necessary Nix runtime values and deadline
and process-lineage transport. A tool-policy update is a new reviewed input.

The trusted session owns its scratch roots, retained bytes and journal.
Commands receive no journal mutation API. Candidate outputs and receipt files
are untrusted. The boundary assumes the selected reviewed tools and supervisor
are trusted programs; it is not a sandbox for arbitrary same-user native code
which can modify the supervisor. Do not advertise such isolation.

## 3. Data model and causal links

Implement the following small types in `execution_evidence.py`. Constructors
for witnessed objects belong to the supervisor. Deserialization constructs only
untrusted receipt data. An integer/string session ID is an audit label, never a
capability; validation requires the actual session object owned by the entry.

```text
ByteRef { id, bytes, sha256 }       # id addresses supervisor-retained bytes
FileRef { relative_path, git_blob?, mode, content: ByteRef }
ToolRef { policy_id, invocation_path, resolved_path, content: ByteRef,
          interpreter_or_runtime_policy?, build_event? }
RootRef { id, kind, canonical_path, device, inode, creation_event }
Materialization { id, source_authority, source_commit, root,
                  ordered_files: [FileRef], complete }
Execution { id, role, generation?, argv, executable: ToolRef,
            tool_inputs: [FileRef|ToolRef], environment,
            cwd: RootRef, input_events, start_monotonic, finish_monotonic,
            deadline_monotonic, command_timeout_seconds,
            stdout: ByteRef, stderr: ByteRef, returncode,
            termination_reason, cleanup, outputs: [FileRef] }
Extraction { id, archive_event, archive: ByteRef, root: RootRef,
             ordered_input_files: [FileRef], input_manifest_sha256,
             complete }
ExecutionSession { trusted_context, roots, bytes, append_only_events }
Preflight { session_identity, submitted_event_ids, authenticated_inputs,
            extraction_expectations[2], expected_outputs, complete }
VerifiedReproduction { session_identity, preflight, historical_events[6],
                       replay_events[6], comparisons, complete }
```

`cleanup` records the original command exit, the leader's wait/reap result,
every observed process identity, scanner outcomes, termination actions and the
final absence checks. Do not replace a failure with a later zero exit.
Use an enum for termination reason: normal, nonzero, command-timeout,
aggregate-timeout, signal, exception, scanner-error or cleanup-incomplete.

The reproduction projection schema is
`cardalog-stage0-reproducibility-r7a29-v1`. Its required top-level fields are
`schema`, `session_id`, `pin`, `candidate_commit`, `verifier_commit`,
`toolchain_policy_id`, `provenance`, `receipt_order`, `receipts`,
`clean_generations`, `archive_sha256`, `inventory_sha256`. Remove self-asserted
`deterministic`, `current_candidate_bound` and success labels as acceptance
inputs. The serializer may print the supervisor's verdict in a separate audit
result. The six receipt slots are exactly G1, G2, A1, I1, A2, I2. Each carries
its witnessed `event_id`, role and ordinal, exact argv/tool/input/root/stream/
exit/deadline/output projections and referenced materialization/extraction IDs.
Every receipt field has a single witnessed counterpart. Missing, null, extra,
duplicate or wrong-type fields refuse. Booleans are not numeric budgets or
exits. Reject duplicate JSON keys and nonfinite JSON numbers.

There are additional journal events for authentication, materialization,
compilation and extraction. The six public receipts are a projection, not a
claim that only six processes ran. No backward pathless root identity remains.

The fact supplier is exact:

| Fact | Supplier and required consumption |
|---|---|
| Candidate/source bytes | Current authorized Git reads of the independently pinned commits; retain mode, Git blob, bytes, length and SHA-256. Materialize from these bytes. Never copy the mutable candidate Makefile and label it pinned. |
| G1/G2 command and Make identity | The supervisor's approved command plan and actual `Popen` of authorized Make, in that event's freshly created empty generation root. Record absolute executable argv and the approved Makefile input. |
| Generation tool closure | The authorized executable policy, authenticated generator files and fixed Make recipe/environment. No extra Makefile, cache, preexisting output or caller override is admitted. The reviewed Make recipe supplies the compilation causal step; do not pretend to have traced arbitrary descendants. |
| Generated analyzer identity | The bytes produced in the witnessed build, linked to the compiler/toolchain and `analyzer.ml` inputs. Open and retain them before the build root is removed. Inventory executes this binary, never an arbitrary `root/build/analyzer`. |
| A1/A2 archive command and bytes | Current authorized Git `-C authority archive --format=tar PIN`; capture exact stdout/stderr, exit and archive bytes. Link each archive to its authenticated source tree. |
| Extraction and input digest | Trusted extraction of that archive's retained bytes into a distinct new root. Validate paths, member types and authenticated files; compute the ordered manifest from bytes actually supplied to inventory. |
| I1/I2 command and source | Actual execution of the witnessed analyzer with the extraction's canonical root and the authenticated ordered OCaml path vector. Its input edge names that extraction event. |
| cwd/root | Supervisor creation/canonicalization before execution, recorded device/inode and root ID. Receipt paths do not create roots or causality. |
| stdout/stderr and exit | The supervisor's stream capture and direct child status, completed only after cleanup. Log paths are storage references to the retained bytes, never a source of execution authority. |
| Output files | Supervisor opens the declared regular files after the relevant command and cleanup, before deletion. Exact bytes, file set and causal event are retained. |

The analyzer opening in `hashes-counts-opens.json` is mandatory, non-null and
well formed; it must equal the witnessed build's binary identity. The same
applies to the independent inventory binary and compiler opening. A matching
opening supplied by a caller does not authorize a tool. For the source audit,
independent inventory uses its own witnessed build and preserves existing
independent-checker semantics.

## 4. Root and extraction rules

Normalize entry paths once, relative to the real entry cwd, with strict
resolution while they exist. Keep `verifier_root`, `candidate_repo`,
`authority_repo`, output root and execution cwd as distinct fields. Normal
`Path('.')`, an absolute root, and a separately located candidate repository
must work without changing module globals.

Create each scratch directory through the supervisor. Record its strict
canonical path, device/inode and a unique session-local root ID. No prefix,
suffix length, allowed-character regex or hash of a path establishes ownership.
Actual underscore temporary names and arbitrary legal temporary basenames work.
Require G1/G2 roots and I1/I2 extraction roots to be distinct and disjoint by
canonical component ancestry and device/inode. Also disallow scratch overlap
with the authority, verifier and submitted-output roots. Where a filesystem
alias cannot be resolved safely, refuse before execution.

For a submitted historical root, compare its serialized canonical string and
root ID **exactly** with the session record. Do not resolve that path again or
require it still to exist. A dot, parent-component or symlink spelling in a
receipt is not the recorded canonical string and refuses. A root path initially
given to the supervisor through a symlink can be resolved to its canonical
entry identity; two aliases cannot become two independent generations.
Deleting the historical directories changes none of these comparisons.

Archive handling is not an unchecked `extractall`. Extract only directories and
regular files needed by the authenticated inventory manifest; reject absolute paths,
empty/dot/parent components, duplicate destinations, links, devices, fifos and
overlapping file/directory destinations in that extraction. Authenticate the
other archive entries against the pinned Git tree without materializing them.
The pinned tree has an `AGENTS.md` symlink outside the inventory inputs; it is
not an input file or an extraction parent and need not be materialized. Refusing
all archives merely because this authenticated unrelated symlink exists would
break the pinned-source positive. No selected file or parent may be a link.
Do not follow existing symlinks.
Extract incrementally, compare every selected file's bytes and mode with its
authenticated Git object, and record the full archive validation. The digest
for inventory is SHA-256 of canonical UTF-8 JSON for the ordered list
`[{path, bytes, sha256}, ...]`, with sorted object keys and compact separators.
The order comes from the independently authenticated scope, not the receipt.
Compute **both** expected extraction digests before either generation replay.

## 5. Complete preflight and acceptance order

`validate_reproduction_evidence(..., session, deadline)` has no authority-free
acceptance branch. It returns `VerifiedReproduction`; a dict with six entries
is insufficient. The following order is normative:

1. Validate the finite absolute deadline and every supplied timeout before any
   subprocess. Reject absent authority/session, invalid pins and invalid JSON
   shape. Validate all six roles, ordinals, field sets, values, paths, log
   references and event IDs before performing receipt-driven work.
2. Resolve each event ID in the supplied trusted session. Require its context,
   role, ordinal and full receipt projection to match. Reject a copied session
   label without the live session, caller-created evidence objects, absent
   events and changed command/tool/input/root/stream/exit/output facts.
3. Authenticate the current candidate and source inputs under the same
   deadline. Check the complete generator manifest, toolchain policy and every
   mandatory binary opening. Validate all current output bytes and the exact
   declared compare-file set against the witnessed originals.
4. Validate G1 and G2 plans and materializations. Validate A1 and A2 against
   current authenticated Git archive bytes, then validate both extractions and
   both I1/I2 path vectors, roots, digests, binary-build links and output/stream
   bindings. Archive/authentication work is counted explicitly; no inventory
   command is needed merely to derive an extraction digest.
5. Finish every preflight check for **both** members of each pair. Only now
   create a `Preflight(complete=True)`. No generation replay has launched.
6. Run two verifier-owned generations from authenticated bytes in new roots,
   then the two archive/inventory replay pairs, all through the same supervisor
   and deadline. Compare output identities with the originals and current
   candidate bytes. Compare commands through their approved plans and explicit
   root references; two different executions are never declared the same
   execution merely because their streams agree.
7. Build a complete typed result linking each submitted event to its witnessed
   original and each reproduction comparison to its fresh replay. Recheck the
   deadline after comparison and cleanup. Return only after every owned command
   is accounted for and all stream bytes are captured.
8. `main` calls `accept_foundation(result, current_artifacts, session, context)`. It
   resolves every result event back into the session, checks exact role maps,
   pins, tool policy, materialization/extraction edges, both generation output
   maps, both inventory results, stream bytes, exit/termination/cleanup state
   and all comparisons. It then performs the retained source/Dune/independent
   inventory checks and final deadline check. Only this path emits acceptance.
   A missing result, forged result, reordered event, partial comparison or
   changed individual fact must fail. There is no `len(...) == 6` acceptance.

“Zero launch” has two precise counters. `all_launches == 0` applies to invalid
deadline/budget/entry authority and schema/projection failures which require
no subprocess. `generation_replay_launches == 0` applies to every invalid
receipt, opening and extraction digest, including each second receipt, even
where fresh Git authentication/archive work is required. Test fixtures may
have produced their original witnessed history before the measured helper
call; those setup launches are recorded separately, never hidden in the zero
counter. The complete helper retains its original 120-second caller budget.

An actual copy-history run cannot pass this contract. If it used altered
Makefile bytes, the recorder captures/refuses those bytes against its pinned
plan. If it ran outside the recorder, it has no witnessed event. Copying all
outputs and publicly recomputable receipt hashes supplies neither. Replacing
Make fails executable policy before execution. Replacing the analyzer fails
the witnessed-build identity before generation replay, with or without a
coherently changed opening. Invented roots and streams fail comparison with
the recorded event, before a correct fresh generation can obscure the fraud.

## 6. One deadline and one process owner

Put shared mechanics in `foundation_runtime.py`; do not retain diverging
cleanup implementations in `reproduce_foundation.py` and `test_foundation.py`.
Keep thin public adapters so the tests still exercise their actual entry
points. `r7a4_attacks.run_bounded` uses the same owner while preserving its
result/status API and original two-second stream controls.

`Deadline` captures `time.monotonic()` at entry, before argument parsing,
candidate imports, file reads or authentication. Parse an inherited decimal
environment string once. Explicit values, inherited values and timeout values
must be finite, strictly positive where durations, and unexpired where absolute.
Reject empty supplied values, NaN, both infinities, booleans, malformed strings
and overflow. If multiple valid restrictions apply, use their minimum. No
supplied value may enlarge an inherited restriction. A standalone `_run` with
no caller deadline gets `entry_time + timeout`, including its cleanup.

The ordinary `make check` recipe becomes a single call to the trusted Python
dispatcher. It has no generating prerequisites and no `$(shell git ...)`
default commit lookup. The dispatcher establishes the deadline before launching
any inner Make or phase, and retains the session through generation and final
validation. Direct `analyze`, `evidence`, `reproduce`, `test`, `mutate` and
`verify` Make routes enter the same dispatcher. The external user's initial
Make invocation is transport; the measured product entry is its first Python
dispatcher instruction. If elapsed time from before starting that external Make
must also count, the caller supplies the absolute deadline to Make. Do not claim
that a deadline first made inside Python measured earlier Make startup.

The existing per-command caps remain upper limits: generation 900 seconds,
archive/inventory 120 seconds and existing phase caps. Pass the same absolute
deadline string to every child; retain local caps separately. No phase, Git
call, scanner, drain, signal handler or cleanup computes a replacement
`now + allowance` beyond that deadline. Preserve existing default entry caps;
the new complete dispatcher has one explicit documented aggregate cap (1800
seconds for the current production check proposal), subject to controller
scheduling. It is not a production lease or a measurement that the full gate
fits. An insufficient cap fails; it is not automatically extended.

`run_entry` has a concrete watchdog boundary: a minimal trusted parent records
entry time, parses the deadline and launches the selected trusted verifier
worker through `ProcessOwner`. The worker owns the live journal, all generation
steps and the final in-process `accept_foundation` call. The parent observes the
worker separately from its streams, kills its owned tree on deadline/signal,
and publishes the worker's success only after successful worker exit, complete
stream/result transfer, parent cleanup and a final deadline check. The worker
gets an explicit context over a parent-owned pipe; no candidate output file
provides that context. A standalone caller-created `--worker` invocation is
not evidence for another parent's session. The parent trusts this worker
because it selected its executable and reviewed verifier bytes before launch;
it does not accept a generic child's self-reported success as verification.
This backstop bounds worker imports and blocked file/parser operations; the
worker still uses the same deadline and owner for every command it starts.

The worker calls validation with its session in-process. A nested Python
phase does not inherit execution authority from an environment session ID.
Ordinary phase subprocesses receive only the deadline/process lineage. The
foundation verification step in `test_foundation` uses the trusted in-process
callback when inside the dispatcher. A standalone phase verifier can establish
its own fresh session but cannot validate a previous unsigned history. Keep
test phase command seams usable; do not impersonate a session through them.

Implement `ProcessOwner`, `run_command`, `scan_owned`, `capture_streams`,
`terminate_and_reap`, `run_entry` and bounded byte/file/archive helpers:

- Construct ownership state and the outer `try/finally` before `Popen`. The
  successful assignment of the returned handle is immediately within cleanup
  coverage. The very first following source-line exception must kill and reap
  that handle. Capture/restore prior SIGINT/SIGTERM handlers on spawn failure,
  successful return, timeout, signal and every `BaseException`.
- The leader PID/process group is always owned, even with no descendants.
  Retain a monotonic union of observed descendants with their observation
  identity and lineage. Never overwrite it with a later empty scan. Preserve
  caller/ancestor exclusions for nested invocations and unrelated sentinels.
  Revalidate process identity before signalling to avoid a recycled PID; an
  uncertain identity is a cleanup failure, not permission to signal it.
- Poll/wait for the command independently from stdout/stderr EOF. Use
  nonblocking selector drains or equivalent bounded drains while polling the
  leader. When the leader exits, record its exact status immediately and start
  descendant cleanup immediately. Do not wait for inherited pipes to time out.
  Drain remaining bytes after owned writers are stopped. Never truncate or
  fabricate success streams to achieve a budget.
- Scanner work uses a short sub-limit inside the current deadline and must not
  monopolize the event loop or cleanup reserve. Register scanner children for
  their own cleanup, without recursively scanning the scanner. A failed,
  malformed, denied or timed-out scan marks the operation failed. Immediately
  terminate the leader/group and all already observed identities **before**
  considering another scan. Preserve the original observation set and error.
- Use one cleanup state machine: not-started, active, complete, failed. A
  reentrant signal or exception cannot turn a previous failed cleanup into
  success merely because a `cleaned` flag is set. Kill known descendants and
  the leader/group on timeout, cancellation and exception; reap the direct
  child with `wait`. For nonchildren, retain exit/absence observations; do not
  claim `waitpid` reaped a process which is not a child.
- Stop ordinary work early enough to finish within the same deadline. A small
  bounded reserve may be a fraction of remaining time, capped at 0.05 seconds;
  it must not exclude useful subsecond launches. There is no fixed one-second
  tax, post-deadline scanner allowance, unconditional sleep or second drain
  budget. All waits use `max(0, deadline-now)`; do not replace zero with 0.1 or
  1.0 seconds. An expired deadline permits immediate nonblocking kill/poll
  attempts and a failure result, never more successful work.
- A leader which was still running at its command limit is a timeout even if
  it later exits zero. A leader observed exited zero before the limit may
  succeed after prompt cleanup/drain within the aggregate deadline. Nonzero
  status stays nonzero. Signal/exception/scan failure always prevents success.
- File reads/hashes, materialization, safe extraction, JSON processing, writes,
  comparison and acceptance check the same deadline between bounded chunks and
  before/after indivisible operations. The normal dispatcher also supervises
  its work so a blocked parser/read cannot bypass the aggregate deadline.
  Limit input sizes/depths explicitly; report exceeded limits as unsupported
  evidence. No signal handler performs unbounded Python file work.

These are correctness requirements, not claimed timing measurements. The
unchanged 0.1/0.65 leader control, one-second positive, original subsecond
positives and 1.8-second ready-child/pipe positive are acceptance oracles. A
subsecond test which never launches its intended child is not a positive.
The allowed test observation slack must remain the frozen slack; it is not
extra runtime budget. If scheduling or the OS prevents completed cleanup by
the deadline, retain failure and observed ownership and stop qualification.
Do not silently claim both a hard completion guarantee and unresolved children.

## 7. Dune: associations and nonempty ownership per package

Remove `package_attached: bool` and the synthetic `support_bytes` branch from
both production paths. Parse authenticated bytes into independent producer and
checker representations. Retain both implementations; do not make the checker
call the producer's semantic routine.

Build these two relations, keyed by a **declared package name**:

```text
PackageDecl { name, allow_empty, metadata, source_occurrence }
PackageUse { package_name, stanza_occurrence, association_kind }
PackageAttachment { package_name, stanza_occurrence,
                    installed_item_kind, derivation }
PackageGraph { dune_language, declarations, uses, attachments }
```

A `PackageUse` may govern a rule or test without creating any installed item.
For Dune language >= 3.0, each declared package without `allow_empty` needs at
least one supported `PackageAttachment`. A count of uses is not sufficient.
For language < 3.0, preserve Dune's distinction that the empty-package condition
is a warning; `allow_empty` itself requires >= 3.0. Compare version pairs as
integers and reject language versions outside the authenticated executable's
supported range.

This distinction is verified in Dune 3.18.2's
[installation check](https://github.com/ocaml/dune/blob/3.18.2/src/dune_rules/install_rules.ml),
which checks for user installation entries. Its
[stanza package mapping](https://github.com/ocaml/dune/blob/3.18.2/src/dune_rules/stanzas/stanzas.ml)
also includes rules and tests; the two relations must not be collapsed.

Use the full authenticated, supported Dune input closure: governing files,
physical scope Dune files and allowed includes. Expand includes in their
actual occurrence order and enclosing directory. Do not scan only `dune`,
`src/dune` and `test/dune`, and miss the real public library in
`src/cardalog/dune`. A stanza's identity includes its source bytes, byte span,
include occurrence chain and effective directory. Repeated include occurrences
are not silently deduplicated. Existing directory/include exclusions remain.
This is a certificate of that declared closure, not a claim that an arbitrary
unexamined part of the repository has been parsed.

The supported ownership rules are:

| Supported stanza | Binding and nonempty contribution |
|---|---|
| `library` with only `name` | Private and unattached. Its name does not select a same-named package. |
| `library` with `package p`, no `public_name` | `p` must be declared; language >= 2.8. It is an installed private library and attaches to `p`, including a legal `(modules)` library. |
| `library` with `public_name p` or `p.sub` | Resolve the first dot-separated public-name component to declared package `p`; attach there. Do not use longest prefix or local `name`. `package` plus `public_name` refuses, even when both name `p`. |
| `executable`/`executables` without public names | Private and unattached. A `package` field without public name(s) refuses. |
| Public `executable`/`executables` | Use explicit declared `package p`, otherwise the sole declared package. Zero/multiple candidate packages without explicit binding refuse. Public executable names do not imply package names. Require matched name/public-name vector lengths. Only installed entries contribute. |
| `test`/`tests` with `package p` | Validate that `p` exists; record the association. It does not satisfy nonempty-package ownership. Without `package`, record no association. Existing supported test action/mode grammar remains. |
| `rule` with `package p` | Validate `p` and require language >= 3.8 for this admitted form. Record association only. It never satisfies nonempty-package ownership, whether its action echoes, writes or aliases. |
| `env`, include/directory forms, `copy_files`, `ocamllex`, empty `cram`, `foreign_library` | No package attachment is inferred. Arbitrary support JSON or ML bytes cannot supply an attachment. |

These library/executable rules follow the pinned
[library decoder](https://github.com/ocaml/dune/blob/3.18.2/src/dune_rules/stanzas/library.ml)
and [executable decoder](https://github.com/ocaml/dune/blob/3.18.2/src/dune_rules/stanzas/executables.ml).
The rule-language restriction is explicit in the
[rule constructor grammar](https://github.com/ocaml/dune/blob/3.18.2/src/dune_rules/stanzas/rule_conf.ml).
The certificate must record association and attachment derivations so independent
comparison can reject a moved stanza, wrong package, wrong derivation or omitted
second declaration.

Keep the existing bounded subset. Do not add `install`, Dune-file documentation
stanzas, arbitrary OPAM discovery, new package metadata expressions, Menhir/Coq
stanzas, or nonempty cram. `dune-project` documentation remains distinct and
supported. Explicitly refuse dependence on an unsupported package declaration
source or ownership constructor. Dune-legal constructs outside the subset are
“unsupported,” not “malformed.” For `executables`, admit `-` public-name entries
only with the actual Dune vector semantics: they create no installed item;
an all-`-` vector cannot satisfy nonemptiness. If this cannot be represented in
the existing parser, mark that form unsupported and seek review rather than
counting it as an attachment.

For package fields, distinguish absent, present-empty and an empty string/list
value. `name` is required exactly once. Dune < 3.11 uses a nonempty string;
>= 3.11 requires ASCII letters/digits/`-`/`_`/`+` with at least one letter. This
is not the OCaml library-local-name grammar. Keep path-safety checks on any
derived filesystem path separate from package-name decoding. `synopsis` and
`description` are optional single strings; `()` supplies
no argument and refuses. Preserve Dune-legal quoted empty strings. `tags`
requires its list argument; `(tags)` refuses, while `(tags ())` is a list value
and accepts. The pinned
[package decoder](https://github.com/ocaml/dune/blob/3.18.2/src/dune_lang/package.ml)
uses `enter (repeat string)` for tags and a single string for synopsis and
description; add these exact legal neighbors to the Dune oracle matrix.
`allow_empty` takes no arguments and cannot excuse an undefined package use.
Duplicate package names/fields refuse. Existing literal dependency support
remains; complex dependency expressions stay unsupported. Dune's
[package reference](https://dune.readthedocs.io/en/stable/reference/dune-project/package.html)
defines the required name and the language-3.0 `allow_empty` boundary.

No broad source-grammar narrowing is approved here. The specific conservative
rule-language gate and unsupported ownership sources above are deliberate.
If an existing admitted legal neighbor would be refused, retain its test,
record the exact source and Dune result, and stop for review. Do not weaken
the test or add a metadata flag to special-case its call path.

## 8. Frozen red matrix and oracles

Add new tests; do not edit existing tests. Each negative is an independently
invocable leaf, run against the red-only commit and the final candidate. Record
its reason, actual exit, launches, readiness, elapsed time and file/process
observations. An import error, missing new helper, malformed fixture, skipped
child or an earlier failing assertion does not establish the intended red.
Already-green controls remain labeled regression controls.

| Group | Positive / negative leaves and exact oracle |
|---|---|
| Complete roots | Real absolute, normal `Path('.')`, separate verifier/candidate roots, natural underscore roots, and historical roots deleted after witnessed execution all accept. Coherent invented generation/extraction roots, changed root IDs, dot/parent spellings and equal/symlink aliases refuse. Compare to session records; assert zero generation replay. |
| Real history | Trusted fixed Makefile runs the generator; negative really runs a copying Makefile and retains a copy marker. Both produce equal outputs. Only the witnessed pinned generation accepts. An unwitnessed history with completely recomputed hashes refuses before replay. |
| Executables | Authorized Make and witnessed analyzer accept. Real replacement Make/analyzer with matching retained output/streams refuse; marker files prove the rejected tool never became an accepted execution. Cover missing, malformed, null and coherently substituted openings. |
| Both receipts | Independently mutate every field of G2, A2 and I2: role/ordinal/event, argv, authority, candidate pin, tool policy/hash, input vector, archive digest, extraction digest/ID/root, cwd, exit, timeout/deadline, both streams/log references and output map. Repeat representative G1/A1/I1 mutations. Every invalid receipt refuses with zero generation replay; coherent fake streams must not wait for two good replays. |
| Result consumption | Use genuine six-event results, then change/drop/swap one event or edge, comparison, tool, root, input, stream, output or cleanup verdict. `main` refuses each. A six-element arbitrary list and a deserialized lookalike are explicit negatives. No mocking `accept_foundation` or authentication. |
| Deadline entry | Actual `main`, Make dispatcher and helper entries accept a valid inherited decimal string; reject NaN, infinities, empty/malformed strings, expired absolute values, nonfinite/zero/negative timeout and contradictory larger child budgets. Count every `Popen`: zero for invalid entry. |
| Aggregate work | Record one exact deadline through auth, materialization, both generations, archives, inventory, phases and cleanup. Pause at each real boundary, including final acceptance, until it expires; require refusal without a new deadline. Include archive/file/hash/log-write work and imports formerly doing I/O. |
| Leader ownership | Real success and exit 7; 0.65-second delayed marker with 0.1-second command limit; SIGINT/SIGTERM after readiness; real spawn failure; trace exception at the first source line after actual `Popen`, then each later lifecycle boundary. Assert leader gone/reaped, correct failure, restored handler identity and no delayed marker. |
| Descendants | Direct/nested ready detached children; observed child followed by external scanner delay/failure; scanner failure is not an empty listing. Assert retained observed identities killed despite failed scans. Preserve unrelated sentinel and caller. Keep original 0.5/subsecond and 1.8-second budgets and the inherited-pipe success case. A failure return with live child is a failed test. |
| Streams/status | Original million-byte direct/nested stdout/stderr hashes; inherited writers closed by cleanup; original two-second attack-runner controls; nonzero command followed by clean pipes stays nonzero. No deadline restart or stream truncation. |
| Packages | Absent metadata vs each present-empty field; one private installed library; one public library; local-name-only unattached library; second unattached package; second `allow_empty` package; undefined explicit/public package; library public+package conflict; public executables with one package and explicit multi-package binding; ambiguity and vector mismatch; package-only private executable; test/rule associations without attachment; rule 3.0 refusal and 3.8 legal neighbor with `allow_empty` or a separate real attachment. |
| Independent Dune evidence | Each package source goes through real authenticated producer, independent reconstruction and certificate comparison. Dune 3.18.2 tiny-root `describe rules` is the validity oracle, with `--no-config --cache=disabled -j 1` and a 10-second bound. Preserve all prior metadata/mode/ocamllex/cram/unsupported/quoting/include/source-order/UTF-8 and fourteen context mutation controls. |

Use exact retained adversarial drivers from
`/tmp/cardalog-r7a28-astra-review` as source evidence for fixtures. Copy them
into new test code only after identifying their setup and intended assertion.
Do not alter the archived drivers. In particular preserve the original
1.8-second pipe/timeout and immediate-post-Popen traces; their budgets and
readiness must not be replaced by a nearby easier case. The existing real
copy controls must still execute copies, not just edit a receipt field.

## 9. Exact Luna work order and ACL

**WO-CARDALOG-STAGE0-R7A29-EXECUTION:** implement sections 2–8 in the prepared
successor only, under section 1's controller-accepted evidence migration.
Use `gpt-5.6-luna` under the locked goal. Freeze new paired tests first and
commit the red-only state. Implement in bounded commits. Obtain fresh immutable
Astra review before integration. Do no heavy work without the controller lease.

Allowed writes, relative to `/tmp/cabol-cardalog-stage0-r7a29-luna`, are exactly:

```text
Makefile
reproduce_foundation.py
test_foundation.py
validate_foundation.py
artifact_evidence.py
support_manifest.py
dune_checker.py
freeze_scope.py
run_inventory.py
r7a4_attacks.py
foundation_runtime.py          (new)
execution_evidence.py          (new)
foundation_toolchain.json      (new)
r7a29_red_tests.py             (new)
```

This expands the former core-file repair scope only for necessary entry/auth/
tool-policy/runner plumbing. No frontend source, shared checker, existing test
file, `source/`, `scope.json`, generated output, historical receipt/seal/report,
controller ledger, goal or plan is writable. `r7a4_attacks.py` changes only its
runner/deadline plumbing, never mutation definitions or semantic expectations.
Changes to `freeze_scope.py` and `run_inventory.py` are limited to early entry,
authorized executable use, bounded I/O and deadline transport. No scope census
or inventory algorithm changes are authorized.

Reconcile existing functions as follows:

| File | Required replacement |
|---|---|
| `reproduce_foundation.py` | `_run` becomes a thin adapter over the shared owner; `_clean_generation` materializes authenticated inputs; `_archive_inventory` produces linked witnessed events; `main` creates/uses a session. Remove receipt mutation that upgrades unobserved data. |
| `validate_foundation.py` | Replace `_causal_evidence`, `_same_execution`, prefix/root-ID compatibility and six-record consumption with sections 3–5. Preserve explicit candidate pin and actual authentication. Bound the later compiler/Git/blob/independent-inventory calls as well. |
| `test_foundation.py` | Keep phase labels/status semantics, parse inherited strings correctly, delegate process lifecycle and keep the same deadline. The dispatcher owns the in-process verification callback. |
| `artifact_evidence.py` | Remove import-time report reads; initialize deadline first; finite-check public helpers and use bounded authorized Git/compiler calls. Keep byte openings distinct from execution authority. |
| `support_manifest.py`, `dune_checker.py` | Independently derive package graphs from real authenticated context; no `support_bytes`/Boolean attachment. Bound their Git/Dune calls or execute them within the supervised deadline-aware worker. |
| `Makefile` | Add documented `r7a29-red`/`r7a29-focused`; centralize normal entry under one dispatcher, remove parse-time Git/default pin inference, keep fixed caps and serial execution. No test expectation comments which masquerade as executable authority. |

Update the authenticated tool-file lists consistently to include each new
runtime/policy dependency. The current seventeen-file set is not sacred when
the verifier imports more files. Do not omit a dependency to keep an old
artifact green. Preserve the existing compare-output file set unless review
finds a concrete required change. Legacy artifacts remain stale historical
evidence; do not rewrite them during this work order.

Migration sequence:

1. Controller confirms clean successor/base/ACL and carries forward the
   accepted live-session history boundary. Freeze baseline file hashes and the
   held-file set. Preserve R7a28 and all evidence.
2. Add independently runnable new controls, including real copy/replacement and
   immediate-post-Popen/observed-scanner pairs first. Run each at the unchanged
   implementation; retain reason-specific reds and already-green controls.
3. Implement shared deadline/process ownership, with lifecycle tests before
   using it as evidence authority. Keep all original short-budget positives.
4. Implement trusted context, policy, journal and exact receipt/result
   consumption; integrate normal entry without an unsigned-history fallback.
5. Implement the two independent package graphs and actual-path package tests.
6. Run `make --no-print-directory -j1 r7a29-focused`, then every non-held focused
   gate from R7a28 section 8 serially in a disposable copy. Include
   `python3 -B test_r7a4_instrumentation.py` and `python3 -B tdd_red_tests.py`.
   Keep original recipe bounds and a 260-second outer bound per retained
   focused command. Use `git diff --check <base>..HEAD`; inspect actual Make
   entry order with a dry run and tiny real recipe probes.
7. Freeze the final commit and full file hashes. Report all failures, retries,
   commands and limits. Request fresh Astra review of that immutable candidate.

The held files/targets remain untouched and unrun: `r7a6_red_tests.py`,
`r7a9_red_tests.py`, `r7a14_red_tests.py`, `test_harness_budgets.py`, and
`r7a22_red_tests.py`. Their pending expectation/fixture corrections are separate
approval dependencies. Preserve shared C–F, R7b/R7c, Stage 0 closure, the two
copied-unit/copy-byte obligations, generated-target and installed-client
contexts, artifact refresh and production qualification as separate gates.

Stop and escalate on an ACL need, required existing-test change, unavailable
trusted tool policy/closure, unwitnessed-history compatibility demand, failed
short-budget cleanup, unobservable live descendant, unsafe archive member,
new legal grammar narrowing, independent producer/checker disagreement, or
unresolved recipe/worker deadline escape. Do not broaden to OS sandboxing,
attestation infrastructure or a frontend change under this work order. No push,
deployment, full mutation/corpus gate, production generation or heavy build is
authorized by this decision.

## 10. Design-only checks and preservation

This turn read candidate files and reviews, inspected the exact tool paths and
their SHA-256 bytes, and consulted primary Dune 3.18.2 source/documentation.
It ran no Dune command, compiler, test suite, production reproduction or process
attack. The tool-path hashes above came from a Python read-only file hash loop;
they are not tool-execution receipts. No candidate file or test was changed.

Controller pre-write HEAD was `3805731dd86624ad9c5f4fea1f82fdee226fe670` on
`integration/four-language-completion-20260908`. Preserve these unrelated bytes:

| Existing file | SHA-256 |
|---|---|
| `migration-ledger.json` | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |
| `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.goal` | `3c3d39c1e7a68a06379724448702465e1c0df153455bf28d29eb64014cc1a169` |
| `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` | `db1f7131522e5bed506d6d5d9f50784423cb6b16b917fd47d5142bb83d84eb51` |

Commit only this decision with `git commit --only`. A design commit does not
qualify an implementation or authorize held corrections. The live-session and
portable-process boundaries in section 1 are accepted for implementation
planning; actual implementation acceptance still needs the frozen tests and a
fresh immutable Astra review.
