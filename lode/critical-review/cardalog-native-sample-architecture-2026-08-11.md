# CardaLog native-sample architecture review

CardaLog’s native-showcase implementation is actionable now, but final Phase-0 promotion is blocked by a controller contract mismatch, not by S-02B.1 or L-C3D.

## Decision

Use the bounded-authorization route. It already supports genuine positive and negative evaluation of one retained artifact:

- Positive: an authorized, unblocked signer.
- Negative: an unauthorized or blocked signer.
- The classifier is already strict: only `Success Unit` accepts; machine failure rejects; non-Unit success and unsupported evaluation are errors.
- Cost can honestly remain typed `Uncosted`.
- Flat states can remain typed `Unavailable`.
- Do not use the current shell-based PluC seam. It does not meet the required process-supervision boundary.

Do not use the legacy rule/NAF stand-in. Its compiled artifact embeds the facts and ignores the runtime context, so one artifact cannot produce honest positive and negative runtime results.

The existing bounded-authorization source is human-written, not generated:

`test/cardalog/fixtures/lc2_bounded_auth.clog`

It was committed as literal source in `1827f21e`. However, it is test-only because it lives under `test/`. Move it, do not copy it, to:

`examples/cardalog/native/bounded_authorization.clog`

## Phase-0 identity-rule finding

The goal says:

> “Do not force identical syntax or byte-identical UPLC across different languages.”  
> “Require identical semantic portfolio cases, test vectors, evidence schema, and acceptance strength.”

It then defines native showcases with deliberately different semantics:

> “PasCard Wirth/pattern… AdaBasic structured control… CardaLog rule/NAF/bounded authorization… Karda schema/table/array fold.”

But the checker applies one exact input-file identity rule to every category, including `native-showcase`:

- Lines 311–320 require every vector to use a distinct input path and digest.
- Lines 323–334 require the same `(path, length, SHA-256)` across languages.
- Lines 410–420 require `{runtime_input}` under `examples/family/vectors/`.
- Lines 753–772 apply those checks to every example cell.
- Lines 1089–1114 always execute `source_paths[0]`.

The manifest describes native vectors only as:

> “language-native showcase accepts its positive input”  
> “language-native showcase rejects its negative input”

Therefore, exact shared native input bytes are a goal-model mismatch unless the controller first defines a genuine typed envelope that every language consumes. An ignored common token would be ceremonial and must not pass.

### Smallest sound controller correction

Keep exact shared path/length/SHA binding for FC01, FC03, and FC05 only.

For `native-showcase`, require a typed runtime binding:

```text
file(path, length, sha256)
source(path, length, sha256)
arguments(canonical argv, sha256)
```

The route must actually consume the binding. Keep identical vector IDs, outcome kinds, evidence fields, and acceptance strength across languages, but do not require identical native bytes.

For CardaLog:

- Positive binding: `arguments(["--tx-signer", "alice"])`
- Negative binding: `arguments(["--tx-signer", "mallory"])` or blocked `bob`

If identical shared bytes remain mandatory, the controller must first freeze a versioned typed envelope whose per-language slots are parsed and semantically consumed. No such envelope exists today, and PasCard’s current Unit route has no runtime input.

This checker change alters the acceptance boundary and needs fresh Sol review.

## Paste-ready Luna work order

```markdown
# WORK ORDER — CardaLog native-showcase public evidence

Base: recorded controller HEAD. Fresh isolated CardaLog worktree.
Goal: make bounded authorization a human public sample with one retained artifact,
real positive/negative evaluation, exact evidence, located invalid diagnostics,
and deterministic public CLI behavior. Do not mark the Phase-0 cell `example`;
controller runtime-binding law remains unresolved.

Do not implement FC01/03/05, S-02B.1, L-C3D, shared vectors, matrix/checker
changes, product-default changes, or a new evaluator. Never push. TDD. Hard
timeouts. No attribution trailers.

ACL:
- src/cardalog/dune
- src/cardalog/cardalog_main.ml
- src/cardalog/cardalog_tooling.ml
- src/cardalog/cardalog_tooling.mli
- optional new src/cardalog/public_evidence.{ml,mli}
- test/cardalog/dune
- test/cardalog/test_bounded_auth.ml
- test/cardalog/test_tooling_cli.ml
- optional new test/cardalog/test_public_evidence_cli.ml
- test/cardalog/fixtures/lc2_bounded_auth.clog (delete after move)
- examples/cardalog/native/bounded_authorization.clog
- examples/cardalog/invalid/bounded_authorization_unsafe_naf.clog
- examples/cardalog/README.md

Red tests first:
1. Bounded-auth authority is test-only; move it to examples and update all users.
2. Public evidence route is absent.
3. One preparation does not yet retain exact pretty UPLC, compact UPLC, source
   map, fingerprint, source digest, route/version, runtime result, cost state,
   Flat states, and determinism receipt together.
4. Positive signer must exit 0 only for evaluator `Success Unit`.
5. Unauthorized/blocked signer must exit 2 only for actual evaluator Failure.
6. Unsupported or successful non-Unit results must exit 3; never classify accept.
7. Invalid human source must fail with exact code, path, line, and column and
   produce no artifact.
8. Serial x2 and concurrent x2 outputs must be byte-identical.
9. Pre-existing, aliased, colliding, or partial output paths must fail closed.
10. Existing compile/check/format/plan/explain/eval/cost/map bytes, exits,
    stdout, stderr, and diagnostics must not regress.

Implementation:
- Add the smallest additive public evidence command for `--native bounded-auth`.
- Prepare exactly once. Derive pretty, compact, map, fingerprint, evaluator
  outcome, and evidence from that retained object.
- Prove public compile/map/eval/cost results agree with the retained evidence.
- Preserve signer order and duplicates exactly at the input boundary.
- Record typed cost:
  `{"status":"Uncosted","reason":"..."}`.
- Record raw Flat, validated Flat, and double-CBOR as typed `Unavailable` with
  reasons. Do not fabricate bytes or invoke PluC.
- Do not use `Relcore.pluc_cost_of_uplc`; it shells through `Sys.command` and
  lacks the required supervision contract.
- Use private output directories and atomic publication. No shared `/tmp` names.
- The CLI itself starts no child process. Controller probes supply bounded
  session/process-group cleanup.
- Move the human source; do not leave duplicate source authority.
- Add one human invalid bounded-auth source with a stable located diagnostic.

Commands:
- timeout 120 dune build src/cardalog/cardalog_main.exe \
    test/cardalog/test_public_evidence_cli.exe
- timeout 300 dune exec test/cardalog/test_public_evidence_cli.exe -- \
    -runner sequential
- timeout 1200 make test-cardalog
- timeout 1200 make test-family-native-identity
- timeout 1200 make test-family-portfolio
- timeout 1200 make test-language-sample-parity-audit
- git diff --check
- ACL, prohibited-proof, and attribution scans

Report `make examples-cardalog` as controller follow-up if its current
non-recursive driver cannot see native/invalid subdirectories. Do not edit the
root Makefile in this lane.

Stop and report—do not improvise—if:
- valid bounded-auth produces Unsupported or non-Unit success;
- public commands cannot reproduce the same retained artifact/map/fingerprint;
- exact source-map or fingerprint provenance cannot be established;
- positive/negative behavior would require recompiling different artifacts;
- progress requires shared-vector/checker/matrix changes;
- a fake or ignored runtime input would be needed;
- legacy public bytes, exits, or diagnostics change;
- the final independent Sol review does not pass.

Required result:
- reviewed focused commit(s);
- no push;
- CardaLog native evidence ready for controller integration;
- Phase-0 state remains `test-only` until the controller fixes and reviews the
  native runtime-binding law.
```

No files were edited and no heavyweight commands were run during this review.
