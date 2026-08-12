# Four-language sample parity: reviewed remaining work orders

Date: 2026-08-12

Status: staged M-V5 stopped **DEFERRED at M-V5A after 2/2 rejected Luna
attempts**. M-V5B-E and all downstream lanes were not started. The earlier
M-V3 stopped after 2/2 rejected attempts, and M-V4 exhausted 3/3 attempts. No
schema-v3 product code was accepted. The accepted boundary remains 0
`example` / 16 `test-only`, and completeness remains RED. See the
[`M-V3`](../critical-review/sample-parity-mv3-2026-08-12/README.md) and
[`M-V4`](../critical-review/sample-parity-mv4-2026-08-12/README.md) dossiers,
plus the staged [`M-V5A`](../critical-review/sample-parity-mv5a-2026-08-12/README.md)
record.

This file remains the frozen work-order record; it grants no new schema
attempt. S-02B.1-R5, A/P/C native, L-C3D, K2C, Karda
native, the common FC01/03/05 lanes, and controller promotion were not started
in this continuation because the schema prerequisite did not pass. Rejected
candidates remain forensic evidence only.

## Common boundary

Parity means the same 16 semantic cells and the same acceptance strength, not
identical syntax, UPLC bytes, native inputs, or costs:

- FC01, FC03, FC05, and one native showcase for each of PasCard, AdaBasic,
  CardaLog, and Karda;
- a human source, public compile/evaluate route, positive and negative runtime
  vectors, one located invalid-source diagnostic, retained UPLC/map evidence,
  exact origin binding, cost or typed `Uncosted`, Flat status, and serial plus
  parallel determinism for every distinct artifact;
- FC01/03/05 use the same exact ScriptContext/Data vector bytes across all four
  languages; native showcases use language-specific typed inputs.

The accepted inventory remains 0 `example` / 16 `test-only`. No lane may
promote itself. An FE PASS is only an evidence-ready commit. The controller
later updates the matrix and generated Markdown mechanically under the matrix
authorization, without another FE dispatch, and obtains independent review.

## Manager, budget, and governance law

Each authorized lane gets one reviewing middle-manager. The manager records
the controller base, creates a fresh isolated worktree, freezes the exact ACL,
dispatches Luna, reads its full response/meta/stderr/diff, runs all gates, and
gets a fresh cleared-context Sol high/xhigh review. Use:

```text
PATH="/etc/profiles/per-user/$USER/bin:$PATH"
KICKBACKS_TMUX=1
timeout 2400 .../dispatch-codex.sh --model gpt-5.6-luna --mode impl --effort high
```

All Luna and Sol dispatches are at most 2,400 seconds. Local build/test commands
are at most 1,200 seconds; real PluC commands at most 600 seconds. AdaBasic and
PasCard child processes use a five-second internal deadline and one-MiB stdout
and stderr caps. No unchanged retry is allowed. A second attempt needs a
diagnosed defect and a materially changed work order.

Use TDD. Preserve exact legacy behavior. Accept runtime exit 0 only for
`Success Unit`; exit 2 is semantic `Failure` and still produces complete valid
evidence. `Unsupported`, non-Unit Success, setup/tool/provenance/cleanup errors,
and signal/timeout failures are fatal with a distinct exit and no accepted
receipt (or a typed failure receipt which cannot count). Never push, deploy,
touch Blaster, add attribution trailers, weaken tests/caps, reuse rejected code,
or erase unrelated dirt. Commit product/schema code only after complete PASS.
A failed lane may commit an evidence dossier, never rejected product code.

## M-V3 — typed execution and artifact-group binding

ACL, exactly:

- `test/family/language_sample_parity.json`
- `scripts/test/family/check_language_sample_parity.py`
- `scripts/test/family/test_language_sample_parity.sh`
- `lode/language-family/SAMPLE-CONTRACT-PARITY.md`

Replace schema v2 with v3. Reject v2. Model evidence as:

```text
artifact_groups[id] = {
  program_source, compile_route, pretty, compact, map,
  fingerprint/digests, Flat, serial_determinism, parallel_determinism
}
vectors[id] = {
  artifact_group, typed_input, outcome, cost, route/version_receipt,
  execution_binding_digest, artifact_group_digest
}
typed_input = file(path,length,sha256) | arguments(argv) | unit(cli_tokens)
```

Every distinct source/artifact has one group. Run it at least twice serially
and twice concurrently. Require byte equality across every claimed artifact,
receipt, Flat state/sidecar, binding/group digest, outcome, and cost state.
CardaLog may share one group between signer vectors. AdaBasic and
PasCard positive/reject sources require separate groups. Each live route receipt
must bind the exact group digest and a checker-computed execution-binding digest;
missing tokens reject. FC file identity is exact across languages by
`(cell,vector-id)`. Native inputs can differ across languages, but positive and
negative complete bindings must differ and must be consumed. File/arguments
opposite substitutions must flip the outcome with the same group/skeleton.
Unit requires explicit public CLI tokens, a missing-token negative, and source
review proving the tokens control the result. Force flags outside the binding
reject.

Retain diagnostic, cost/Uncosted, Flat, output-inventory, process-cleanup, map,
and public-route laws. Require `{program_source}` and `{runtime_binding}` once.
Repository inputs are not generated outputs. Add red mutations for swapped
group receipts, maps, fingerprints, Flat facts, missing determinism, v2,
duplicate JSON keys/placeholders, stale Markdown, source/input mutation,
binding mismatch, native identical pairs, FC divergence, fake Unit, differing
argv skeleton, and hidden outcome flags. Keep 0/16 promoted.

Exact gates:

```text
timeout 1200 make test-language-sample-parity-self-test
timeout 1200 make test-language-sample-parity-audit
timeout 1200 make check-language-sample-parity-generated
timeout 1200 make test-family-portfolio
timeout 1200 make test-family-native-identity
```

## S-02B.1-R5 — fused closed ScriptContext-prefix gate

ACL, exactly:

- `src/backend/residual_sc_fragment.ml`
- `test/backend/test_residual_sc_fragment.ml`

If a canonical fixture outside those paths is stale, STOP and request new ACL
authority. Do not expand the ACL during the lane.

Build one closed first-class CPS prefix gate per final fragment with this exact
boundary and order:

```text
decoder: unConstr ScriptContext -> require tag 0 -> obtain sc_fields
gate sc_fields (lambda txinfo. lambda redeemer. decoder_body)
```

The gate, not the decoder, owns Head/Tail exactly three times over `sc_fields`,
the outer final-null check, ScriptInfo unConstr/tag 1, exactly two ScriptInfo
fields, and their final-null check. It then invokes the continuation. TxInfo
tag 0/arity 16 remains in each decoder. Fuse the first ScriptInfo head/unConstr
step to meet the strict size cap. A full-context gate is not authorized.

At finalization, census public/bound names. Allocate the gate and private
binders as deterministic unused legal names. Substitute only reserved free gate
holes. Existing public `a0`/`a1` is a positive case: the private allocator must
skip it without changing any existing binder. Reject a collision in the public
fresh-name allocator, duplicate private identity, invalid/free-hole capture,
equal-history peer aliasing, and any moved/removed/mutated gate.

No rejected r3/r4 code, alpha compaction, binder rewriting, hash naming, global
string replacement, `Result.get_ok`, or silent metadata deduplication. Require
canonical success on wrap-context, decoded-context, callback, M8, and direct
dispatch; wrong tag, arities 0/1/3, non-Constr, Unsupported, and non-Unit fail.
Gate closed; outer binding count 1; exact calls M8=3, callback=1, direct
claim/cancel=5; every call dominates business decoding. Public names, binders,
edges, maps, and evidence names stay byte-identical.

First gates:

```text
timeout 1200 dune exec test/backend/test_residual_sc_fragment.exe -- -runner sequential
timeout 1200 dune build @install
git diff --check
```

Then run:

```text
timeout 1200 make test-backend
timeout 1200 make test-pascard
timeout 1200 make test-adabasic
timeout 1200 make test-karda
timeout 1200 make test-cardalog
timeout 1200 make examples-pascard
timeout 1200 make examples-adabasic
timeout 1200 make examples-karda
timeout 1200 make examples-cardalog
timeout 1200 make test-family-portfolio
timeout 1200 make test-family-native-identity
timeout 600 make test-validity-arity-pluc
timeout 600 make test-pluc-parse
```

PASS requires M8 compact `<50000`, M8 pretty `<=120000`, direct pretty
overhead `<=51000`, all structural controls, and Sol xhigh PASS. S-02B.1
promotes no sample cell.

## A-NATIVE-R3 — AdaBasic native evidence

Prerequisite: M-V3 PASS. ACL, exactly:

- `src/adabasic/adabasic_main.ml`
- `src/adabasic/basic_pluc_measurement.ml`
- `src/adabasic/basic_pluc_measurement.mli`
- `src/adabasic/basic_source_map_evidence.ml`
- `src/adabasic/basic_source_map_evidence.mli`
- `src/adabasic/adabasic_native_evidence.ml` (new)
- `src/adabasic/adabasic_native_evidence.mli` (new)
- `src/adabasic/dune`
- `test/adabasic/test_native_evidence_cli.ml` (new)
- `test/adabasic/fake_native_pluc.sh` (new)
- `test/adabasic/dune`
- `examples/adabasic/structured_property_reject.abas` (new)
- `examples/adabasic/invalid/located_syntax.abas` (new)
- `examples/adabasic/README.md`

`examples/adabasic/structured_property_gate.abas` is read-only input. Create a
human negative using the same structured control and a genuine opposite result.
Use this exact additive artifact flow:

```text
adabasic program compile SOURCE -o ARTIFACT --source-map
adabasic native evidence SOURCE --artifact ARTIFACT \
  --map ARTIFACT.map --input-unit
```

`program compile` alone owns `ARTIFACT` and `ARTIFACT.map`. `native evidence`
opens both read-only, evaluates Unit, and emits one complete canonical
artifact-group/vector receipt to bounded stdout. The matrix runner alone stores
it privately. It never writes product artifacts. Exit 0 is Success Unit, 2 is
Failure with valid evidence, and 3 is fatal/unsupported with no accepted stdout
receipt. Existing commands stay byte-identical. Compile the two sources into
two artifact groups. No residual/ceremonial map can count. Independently
preflight and freeze the invalid source as the known located CONTRACT failure:
`ABAS-E2101`, line 4, column 1, `VALIDATOR requires END VALIDATOR`; exact public
stderr includes its repository path.

Preserve every legacy command byte-for-byte. The new evidence route has no
publication path: it reads the source, artifact, and map as immutable inputs,
rejects symlinks/aliases, records identity and digests before and after runtime,
and fails if any input changes. Bind source, route/version, typed input, runtime
bytes, all artifact digests/sizes, map, fingerprint, cost, and
raw/validated/double-CBOR status. Pin the selector and bounded real PluC tool.
Main-thread signal handlers use a synchronized child process-group registry.
Test missing/mutated/aliased inputs, setup and cleanup failure, broken or capped
stdout, spoofed tools, floods, signals, strict classification, Flat relations,
legacy CLI identity, and at least two serial and two concurrent runs per group.

Run, exactly:

```text
timeout 1200 dune exec test/adabasic/test_native_evidence_cli.exe -- -runner sequential
timeout 1200 make test-adabasic
timeout 1200 make examples-adabasic
timeout 1200 make test-language-sample-parity-self-test
timeout 1200 make test-language-sample-parity-audit
timeout 1200 make check-language-sample-parity-generated
timeout 1200 make test-family-portfolio
timeout 1200 make test-family-native-identity
timeout 600 make test-validity-arity-pluc
```

After controller promotion, run `timeout 1200 make
test-language-sample-parity`. It must exit 2 while another cell remains RED and
exit 0 only at 16/16. PASS yields an evidence-ready commit only.

## P-NATIVE-R3 — PasCard native evidence

Prerequisite: M-V3 PASS. ACL, exactly:

- `src/pascard/dune`
- `src/pascard/pascard_main.ml`
- `src/pascard/flagship_process.ml`
- `src/pascard/flagship_process.mli`
- `src/pascard/public_evidence.ml` (new)
- `src/pascard/public_evidence.mli` (new)
- `test/pascard/dune`
- `test/pascard/fake_pluc.sh`
- `test/pascard/test_public_evidence_cli.ml` (new)
- `examples/pascard/README.md`

These accepted sources are read-only:

- `examples/pascard/wirth_arithmetic_gate.pascard`
- `examples/pascard/wirth_arithmetic_reject.pascard`
- `examples/pascard/invalid/wirth_missing_then.pascard`

Use this exact additive artifact flow:

```text
pascard compile SOURCE --source-map -o ARTIFACT
pascard evidence SOURCE --artifact ARTIFACT --map ARTIFACT.map --input-unit
```

`compile` alone owns the `.uplc` and map. `evidence` opens them read-only and
emits one complete canonical artifact-group/vector receipt to bounded stdout.
The matrix runner alone stores it privately. It never creates or rewrites an
artifact. Exit 0 is Success Unit, 2 is Failure with valid evidence, and 3 is
fatal/unsupported with no accepted stdout receipt. Existing commands remain
byte-identical. Positive and reject sources require separate artifact groups
and explicit Unit CLI-token bindings.
Retain exact source, on-disk pretty bytes including final newline, compact UPLC,
map, fingerprint/mode/digests, output inventory, cost, Flat states, and route.
PluC consumes the retained pathname. Restore legacy `/dev/null` stdin. Status,
setup, close, cleanup, deadline, TERM/KILL/reap, and separate stdout/stderr caps
dominate output. Make no escaped-setsid claim. A broken or partial stdout
receipt cannot count, and cleanup errors propagate.

Pin the invalid source to `PC-PARSE`, `PASC-E2001`, line 9, column 0 from an
independent preflight. Test source/artifact/map/compact/fingerprint/Flat
mutations, missing/pre-existing/alias targets, races/partial and cleanup failure,
Unsupported/non-Unit, floods, real PluC, exact legacy stdin/CLI, and at least
two serial and two concurrent complete runs per group.

Run, exactly:

```text
timeout 1200 dune exec test/pascard/test_public_evidence_cli.exe -- -runner sequential
timeout 1200 make test-pascard
timeout 1200 make examples-pascard
timeout 1200 make test-language-sample-parity-self-test
timeout 1200 make test-language-sample-parity-audit
timeout 1200 make check-language-sample-parity-generated
timeout 1200 make test-family-portfolio
timeout 1200 make test-family-native-identity
timeout 600 make test-validity-arity-pluc
```

After controller promotion, run `timeout 1200 make
test-language-sample-parity`. It must exit 2 while another cell remains RED and
exit 0 only at 16/16. PASS yields an evidence-ready commit only.

## C-NATIVE-R3 — CardaLog native evidence

Prerequisite: M-V3 PASS. ACL, exactly:

- `src/cardalog/dune`
- `src/cardalog/cardalog_main.ml`
- `src/cardalog/cardalog_tooling.ml`
- `src/cardalog/cardalog_tooling.mli`
- `test/cardalog/dune`
- `test/cardalog/test_bounded_auth.ml`
- `test/cardalog/test_tooling_cli.ml`
- `test/cardalog/test_public_evidence_cli.ml` (new)
- `test/cardalog/fixtures/lc2_bounded_auth.clog`
- `examples/cardalog/native/bounded_authorization.clog` (new/moved)
- `examples/cardalog/invalid/bounded_authorization_unsafe_naf.clog` (new)
- `examples/cardalog/README.md`

Do not implement unsafe path publication. Use this exact public flow:

```text
cardalog compile SOURCE --native bounded-auth -o ARTIFACT --source-map
cardalog evidence SOURCE --native bounded-auth --artifact ARTIFACT \
  --map ARTIFACT.map --tx-signer KEY
```

`compile` owns artifact/map. `evidence` reads them and emits one canonical
complete receipt to bounded stdout only; the matrix runner captures it
privately. No FE-side final receipt path exists. Exit 0 is Success Unit, 2 is
Failure with valid evidence, and 3 is fatal/unsupported with no accepted stdout
receipt. This is implementable with the pinned OCaml Unix API and removes the
parent rename/symlink race. One source/artifact group serves
`arguments(["alice"])` Success Unit and `arguments(["mallory"])` (or reviewed
blocked `bob`) Failure. Both bindings consume the signer argument. Pin exact
invalid bytes from the preserved candidate and this independent oracle:
`cardalog evidence: CLOG-E2301: PATH:12:81-12:88: rule \`authorized_now\` has no
mode-safe schedule: goal \`blocked_member\` is blocked (unbound negative input;
variables: Unknown)` plus newline, exit 1, no stdout or artifact.

Keep strict classification and real projection comparisons. Prepare once and
bind source, artifact/map, pretty/compact, fingerprint, route/version, argument
binding, outcome, typed Uncosted, typed Flat Unavailable, and determinism. Test
missing binding tokens, argument substitution, output cap, broken pipes,
cleanup, complete stdout receipt, source/artifact/map mutation, exact legacy
CLI, and at least two serial and two concurrent runs. No shell PluC seam, fake
runtime input, duplicate source authority, filesystem receipt publication, or
FC work.

Run, exactly:

```text
timeout 1200 dune exec test/cardalog/test_public_evidence_cli.exe -- -runner sequential
timeout 1200 make test-cardalog
timeout 1200 make examples-cardalog
timeout 1200 make test-language-sample-parity-self-test
timeout 1200 make test-language-sample-parity-audit
timeout 1200 make check-language-sample-parity-generated
timeout 1200 make test-family-portfolio
timeout 1200 make test-family-native-identity
```

After controller promotion, run `timeout 1200 make
test-language-sample-parity`. It must exit 2 while another cell remains RED and
exit 0 only at 16/16. PASS yields an evidence-ready commit only.

## Controller-only recursive example follow-up

After each reviewed FE commit, the controller separately updates the recursive
example manifest/driver/counts and then the schema-v3 artifact group/vector
entry. `Makefile` is excluded from FE ACLs. These are mechanical integrations
under M-V3 authority and need source review plus the M-V3 gates, but no new Luna
dispatch. A cell changes from `test-only` to `example` only after its complete
public route, artifact group, vectors, invalid diagnostic, and determinism all
pass together.

Reuse or repair the accepted S-03/S-04 common receipt and recursive example
driver only as needed. The common receipt stays path-independent and binds the
nominal language/route/version, exact retained bytes, typed runtime/cost/Flat
states, and clean-rebuild identity. Recursive discovery is fail-closed; bounded
HUP/INT/TERM cleanup must never signal the parent. Any non-mechanical repair
gets its own frozen controller ACL, red test, remaining controller-integration
attempt, and Sol review.

## Remaining dependency order

1. M-V3.
2. S-02B.1-R5 and A/P/C native may run independently after M-V3.
3. Only after S-02B.1: L-C3D and K2C, then the common FC01/03/05 public sample
   lanes and Karda native lane. Freeze each work order from schema v3 plus its
   existing accepted dossier and no-go evidence; do not loosen prior gates.
4. Controller performs mechanical promotion after each accepted lane.
5. Finish only when all 16 cells are `example`, every generated file is current,
   the full bounded suite passes from a clean build, and a cleared-context Sol
   xhigh review passes.
