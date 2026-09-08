# Receipt D3 golden diagnosis — read-only checkpoint

Date: 2026-09-08. Source: `/Users/angerman/Projects/zw3rk/cabol-four-language-final-20260908`.
Inspected HEAD: `f7c6e047e6c42c86daef2795158a3109ce7a8f8e`, clean at the start and final source check.

## Result and limits

The checked golden and the failed result are exact, but this checkpoint does **not** independently reproduce the failed root from captured OCaml typed facts. Do not refresh the golden from this report.

The smallest verified change on the source-level input path is five output-slot descriptor values, each changing `private-route-output` to `private-route-output-leaf-cwd`, in the enrolled `pascard.fc01.claim.compile` profile. The selected eleven vector IDs/outcomes and the R2/R3/R4/D3 implementation modules are unchanged relative to the commit that installed the checked golden. This establishes a concrete dependency and a tightly bounded next probe. It does not substitute for the missing before/after typed payload capture and complete independent recomputation.

No source or test file was edited. No build, receipt test, compiler, provider dispatch, push, or exporter work was run. Only bounded Git/source/log reads, small Python source comparisons, and SHA-256/length-prefix inspection of two existing profile payloads were performed. Python used `hashlib`, not new cryptographic code. This report is outside the source tree and separate from any `-o` final-output file.

Read `CLAUDE.md`. Repository `rg --files --hidden -g CONTEXT.md -g AGENTS.md -g '!_build' -g '!.git'` found no files. Explicit ancestor `CONTEXT.md` checks through `/Users/angerman/Projects/zw3rk` found none. User-supplied project rules apply. No broad or security review was conducted.

## Exact failure and prior checked root

Evidence: `/private/tmp/cabol-completion-20260908/four-language-receipt-driver-packages.log`, lines 9–24:

- Test: `receipt_d3_input:8:v1 fact-root golden`.
- Expected: `186ef488c04065e684ad29b085a25712e73e69f3cfc6bcec7cfa5099a9108a50`.
- Got: `7c7c71fe8d37193f639aecf4fbf4efd29a72a18483048fb72f6d4c4c0e3599e0`.
- Ten tried, one failure, zero errors/skips/todos/timeouts; elapsed 0.09 seconds.
- Make stopped at `Makefile:235`, the executable invocation. The later installed receipt API script in this target was not reached in this invocation.

`test/family/receipt_d3_input_test_seam.ml.inc:194` constructs the FC01 facts and asserts the expected string at line 198.

`git log -- test/family/receipt_d3_input_test_seam.ml.inc` identifies these revisions:

1. `91e1aeeaf6223e2a1585f28bd1c07b40ce0f1eb5`: introduced complete D3 inputs.
2. `09ad914dc0403dd86b8458347ac8673d6dfdf7be`: bound R3 to frozen route corpus.
3. `a43ba5f273fca32133c0e7b2c3bcede4432303ab`: bound R3 to exact route identities; changed this golden from `8d9c4b8b424f4e80200b1943e403d17858f6a636d435fbc0e7bdfbe3700108db` to `186ef488c04065e684ad29b085a25712e73e69f3cfc6bcec7cfa5099a9108a50`.

The seam has no later changes through inspected HEAD. The root dossier `CHECKLIST.md:187–192` records GREEN `a43ba5f2` and a fresh review after R3 17/17, R4 13/13, D3-input 10/10, R5 6/6, and `@install` passed. `D123-LIVE-R1-CLEARED-REVIEW-2026-09-01.md:117` separately records D3-input 10/10, with review head `5646594793c4a5ccbb9f59977d0bc0b52ef01572`. These are retained historical reports, not tests rerun here. The original typed D3 payload accompanying that checked root was not located in these bounded reads.

## Source lineage and exact input path

Dune (`test/family/dune:155–173`) concatenates the production implementation, then the private R1A1, R2, R3, R4, and D3 seams into `cabol_family_evidence_d3_input_testable.ml`. The executable invokes only `test_d3_input`; including the R1/R3/R4 helpers does not execute their whole test suites.

The golden follows this path:

1. `complete_r3 "fc01"` calls `complete_set` and `R3.Complete_set.seal` (`receipt_d3_input_test_seam.ml.inc:10`).
2. `complete_set` selects `complete_route_set (default_spec "fc01")`; `default_spec` selects PasCard FC01 **claim**, not port or refund (`receipt_r3_test_seam.ml.inc:398–420`).
3. Generation bytes are exactly `r3-generation-pascard.fc01.claim.compile`.
4. `accepted_for_spec` uses `Route_authority.lookup` for `pascard.fc01.claim.compile` (`receipt_r3_test_seam.ml.inc:299`). This path uses the production profile, not `r2_profile`'s synthetic profile.
5. `ok_candidate` retains fixed synthetic source/artifact bytes (`receipt_r2_test_seam.ml.inc:90–128`). Examples include `valid source`, `invalid source`, `(program 1.1.0 (con unit ()))`, `(program 1.1.0(con unit()))`, `{"version":3,"sources":["valid.pascard"]}`, `fingerprint-v1`, and `blueprint-v1`. Paths are fixed `examples/family/valid.pascard`, `examples/family/invalid.pascard`, and `artifacts/out.*` paths. The diagnostic is `PASC-E1001`, span 2:3–2:9.
6. `frozen_vectors_for_spec` reads the selected rows from `test/family/frozen_semantic_cases.json`, using only `id`, `policy`, `variant`, and `expected`. It selects `FC01` / `vesting-claim`, semantic rows then ABI rows (`receipt_r3_test_seam.ml.inc:252–297`). It does not consume their ledger `input` or `input_sha256` fields.
7. Each R3 input is the literal string `input:` followed by its ID; each context is `context:` followed by its ID. Actual is derived from expected. R3 tool is `pluc`, version `1.2.3`, supported (`receipt_r3_test_seam.ml.inc:60–96,385–395`). No actual PluC execution occurs in this unit fixture.
8. `r4_facts` maps `ok_r4_bundle`: measured CPU `123456`, memory `789`, era `conway`, cost-model SHA-256 of `r4-cost-model`; tool `pluc` version `2.0.0`, available; observed bytes `raw-flat`, `validated-flat`, and `double-cbor`; reasons absent (`receipt_r4_test_seam.ml.inc:13–119`).
9. D3 seals and sorts the facts by vector ID before hashing.

Selected rows were compared by parsing the JSON at `a43ba5f27` and HEAD and projecting exactly the four consumed fields. Result: identical, including order, eleven rows. Accepted semantic IDs are `fc01-claim-accept` and `fc01-claim-payment-noninterference`; the other nine reject:

- `fc01-claim-early`
- `fc01-claim-missing-beneficiary`
- `fc01-claim-wrong-signer`
- `abi-vesting-claim-wrong-known-purpose`
- `abi-vesting-claim-unknown-scriptinfo-tag`
- `abi-vesting-claim-short-scriptinfo-fields`
- `abi-vesting-claim-long-scriptinfo-fields`
- `abi-vesting-claim-malformed-outer-scriptcontext`
- `abi-vesting-claim-malformed-consumed-txinfo-or-scriptinfo-field`

The JSON file itself differs between revisions. Its whole-file difference is not evidence of a change to this fixture's inputs; the consumed projection comparison is the relevant check.

## Verified descriptor delta and digest chain

Production change: `fe45a198fc00062481e0a6e7214dadaae9503e63`, `fix(family): seal output leaves with accepted route directories`. Immediate parent: `c461d2b3d22f9f34c4bdbd80b187dd6fec1408af`.

A prior test-client commit, `6886108d9770fd8f5263739b5c1a07405a44d978`, added the new private-output labels/expectations before production implementation. Those changes are inside R1 test functions outside this golden's call path. The pre-RP01 immediate parent therefore need not be assumed to be a buildable D3 baseline. Use the checked `a43ba5f27` baseline for the proposed paired capture.

`git diff a43ba5f27 HEAD -- src/family_evidence/cabol_family_evidence.ml` shows only RP01 changes within `Route_profile_d1_internal`. The R2, R3, R4, and D3 module text was separately extracted and compared: all four byte-identical. `receipt_r2`, `receipt_r3`, `receipt_r4`, and `receipt_d3_input` seam files and `src/common/sha256.ml` also have no diff. R1 test helper changes do not change the selected production authority construction.

Existing retained files inspected:

| Payload | Bytes | SHA-256 |
| --- | ---: | --- |
| `/private/tmp/cabol-completion-20260908/astra-rp01-profile-before/pascard.fc01.claim.compile.bin` | 2929 | `ce392b128ea10d7680c7502c129d458a0d2ee42c26c1787da502090da87e0af0` |
| `/private/tmp/cabol-completion-20260908/astra-rp01-profile-after/pascard.fc01.claim.compile.bin` | 2974 | `4d09b002b955bfc99d716aec55c330c9414f93afc30a335eb7f8d6a9acbe13d3` |

A small Python `struct.unpack_from('>Q', ...)` decoder and `hashlib.sha256` inspection independently found:

- Same `cabol.family.route-profile/v2\000` domain; 70 tagged pairs in both.
- Only zero-based pairs 28, 33, 38, 43, and 48 differ.
- Each is `slot.path-policy`: `private-route-output` → `private-route-output-leaf-cwd`.
- Five additional `-leaf-cwd` suffixes, nine bytes each; total +45 bytes, with the corresponding encoded value lengths changed.
- The five slots in production construction are pretty, compact, map, fingerprint, and blueprint. Identities, template tokens, other descriptor values, and framing match in these two retained files.

The hashes and lengths agree with `APPROVAL-PACKET.md:1831`. These retained profile files are not a replacement for capturing the exact authority from the failing typed fixture.

The dependency is explicit in `src/family_evidence/cabol_family_evidence.ml`:

| Stage | Location | Relevant commitment |
| --- | --- | --- |
| Profile | 514, 890–914 | v2 canonical transcript → profile SHA-256 → identity |
| Candidate R2 | 1614 | generation, fixed file facts, invalid diagnostic/span → artifact-facts digest |
| Accepted R2 | 1744 | full identity including `route-profile-sha256`, plus `artifact-facts-sha256` |
| R3 vector | 2078 | accepted R2 digest, generation, ID/purpose/route, input/context facts, outcomes, tool |
| R3 complete set | 2430 | accepted R2 digest and lexically sorted IDs/vector digests |
| R4 | 2870 | R3 vector digest plus typed cost/serialization observations |
| D3 | 3038 | accepted R2 digest, generation digest, R3 set digest, sorted ID/vector/R4 triples |

The D3 domain remains `cabol.family.publication-input-d3/v1\000` (a trailing NUL). Every tag/value is framed as unsigned 64-bit big-endian byte length, bytes, unsigned 64-bit big-endian byte length, bytes. Digest values in the transcript are 64-character hex text, not 32 raw digest bytes. There is no added JSON encoding or newline. Sorting remains `String.compare` on vector IDs before construction.

No domain, framing, sorting, or SHA-256 algorithm change was found between the checked golden commit and HEAD. `Cabol_common.Sha256.hex_string` / `hex_bytes` directly use `Digestif.SHA256`; that file is unchanged. This finding is scoped to the source examined, not an independent attestation of the executable used by the controller's log.

## RP-01 exact approval scope

Root dossier: `lode/critical-review/four-language-post-l4-audit-2026-08-28/APPROVAL-PACKET.md`.

- Lines 24–52 record supervisor approval under user delegation, followed by the Astra-only override, and retain later exact map/golden review boundaries.
- RP-01, lines 1379–1438, approves the accepted process cwd plus relative output leaf; required `route_cwd` and `argv_token` alongside `absolute_path`; `Invocation.cwd : string option`; no-output behavior; source-client rebuild, corresponding tests/docs, and descriptor re-enrollment if needed to record this policy.
- Its restriction is explicit: “Any resulting generated profile/evidence delta must be recorded and independently checked before integration”. It does not authorize R5 normalization, retained-map postprocessing, fixed allocator names, arbitrary flags, changed vector verdicts, or automatic promotion.
- Lines 1783–1796 record the measured five-value/45-byte re-enrollment and independent descriptor transform. That appendix alone does not approve integration or maps.

No row specifically approving `186ef488…` → `7c7c71fe…` was identified. Descriptor/API authorization does not, by itself, approve this golden edit. The required independent evidence check and delegated review remain the boundary.

## Smallest diagnostic plan — proposed, not executed

Keep the existing golden assertion and all ten test cases unchanged. Prepare any instrumentation as an **unapplied scratch patch**, reviewed before use, confined to `test/family/receipt_d3_input_test_seam.ml.inc`. No public API or production serializer change is needed: the concatenated private seam already sees all internal typed facts.

1. In two isolated scratch snapshots, use exact revisions `a43ba5f273fca32133c0e7b2c3bcede4432303ab` and `f7c6e047e6c42c86daef2795158a3109ce7a8f8e`. Retain source revision, the six concatenated source file hashes, selected JSON rows, build command, and binary hash. Do not reuse the controller's active `_build` directory. Do not use the mismatched pre-implementation parent as the only baseline.
2. Add an opt-in test-local dump before the golden assertion. Obtain the accepted R2 receipt, accepted R3 complete set, and **accepted sorted R4 facts** via `D3_input.Accepted`; retain their typed scalar fields and exact bytes, including generation, authority profile payload, every candidate file, every retained input/context, cost/tool options, and each serialization's bytes/options. Do not use `Marshal` as the portable payload format or retain only pretty-printed records.
3. Retain the exact hash preimages as separate binary files: `profile.bin`, `r2-candidate.bin`, `r2-accepted.bin`, `r3-set.bin`, `d3.bin`, and `r3-<id>.bin` / `r4-<id>.bin` for all eleven IDs. For existing serializers that do not expose a preimage, make test-local copies of their unchanged append sequence with only the final hash return replaced by `Buffer.contents`. Compare each copied-preimage digest, through existing `Cabol_common.Sha256`, against the actual typed accessor digest. This equality is mandatory; reconstructed bytes alone are not a capture of the production hash input.
4. Retain an ordered decoded tag/value representation alongside each binary, with escaped or hex bytes, lengths, and existing-implementation digests. Keep before and after in separate directories. A minimal D3 manifest has the three leading digest fields followed by eleven `vector-id`, `vector-sha256`, `r4-sha256` triples in accepted order.
5. Independently hash each binary with Python `hashlib.sha256`. Decode its framing, then rebuild it from the retained ordered typed fields. Require byte equality before comparing roots. Check leaf-byte digests and every link in the table above. The before D3 bytes must hash to `186ef488…`; the after D3 bytes must hash to `7c7c71fe…`. If either fails, retain the mismatch and stop the attribution.
6. Apply only the five descriptor-value substitutions to the captured before transcript, re-encode lengths, and propagate the resulting profile digest through the retained before R2/R3/R4/D3 typed fields using the same documented framing and Python hashlib. Require every predicted preimage/digest to equal the independently captured after chain. This is the missing sufficiency proof. Decode and report the minimal changed fields at every layer, including unchanged generation/candidate facts; do not infer them from root differences.

Paired controls for the reviewed test-only proposal:

- Positive: identical typed payloads reproduce the checked before root; OCaml and Python agree on every preimage digest.
- Positive: reverse the caller's R4 array, seal it, and require the exact same accepted sorted preimage bytes/root. Existing canonical-order test remains.
- Negative: change only R4 CPU `123456` → `123457`, as the existing fact-root test does. Capture it and require the changed R4 and D3 preimages/roots, with unchanged R2/R3 inputs. This demonstrates observation binding separately from profile binding.
- Negative: preserve same-ID vector substitution, cross-generation/cross-receipt, missing/duplicate/extra rejection tests and their exact error expectations. Do not alter expected outcomes to get a passing baseline.
- Negative independent framing control: retaining the same fields but omitting the domain NUL must not reproduce either accepted root. This is a serialization check using existing hashlib, not a new hash implementation.

No executable patch was prepared or applied in this checkpoint. The capture plan needs a small reviewed private-seam patch before the following capture commands can produce files.

### Precise bounded execution request for controller scheduling

After delegated review of that patch and preparation of the two isolated snapshots, run the following in each snapshot, in an already provisioned project shell. Proposed snapshot names are `/private/tmp/cabol-completion-20260908/receipt-d3-before-source` and `receipt-d3-after-source`; proposed patch flag is `CABOL_D3_DIAG_DIR`. These paths/flag do not claim to exist yet.

```sh
# Run sequentially in each approved scratch snapshot; no @install.
timeout 60 dune build -j 1 test/family/test_receipt_d3_input.exe
CABOL_D3_DIAG_DIR=/private/tmp/cabol-completion-20260908/receipt-d3-before-payloads \
  timeout 10 _build/default/test/family/test_receipt_d3_input.exe -runner sequential
# In the after snapshot, use receipt-d3-after-payloads for CABOL_D3_DIAG_DIR.
```

Expected test result: before 10/10; after retains the known one golden failure, while exporting facts before the assertion. Any other failure is new evidence, not permission to modify a test. Resource request: one Dune worker, one sequential small OUnit process; at most 60 seconds for each build and 10 seconds for each run. The observed current suite took 0.09 seconds, but cold build time is unknown. A 60-second build timeout is inconclusive; stop and report instead of expanding or joining packaging gates. No compiler route, PluC, Lean, installed-package gate, network provisioning, or parallel lane test is needed.

Once the reviewed dumper has produced each `d3.bin`, this exact bounded read-only command independently checks the two top-level hashes:

```sh
timeout 5 python3 - <<'PY'
from pathlib import Path
from hashlib import sha256
root = Path('/private/tmp/cabol-completion-20260908')
for side, expected in [
    ('before', '186ef488c04065e684ad29b085a25712e73e69f3cfc6bcec7cfa5099a9108a50'),
    ('after', '7c7c71fe8d37193f639aecf4fbf4efd29a72a18483048fb72f6d4c4c0e3599e0'),
]:
    payload = (root / f'receipt-d3-{side}-payloads' / 'd3.bin').read_bytes()
    actual = sha256(payload).hexdigest()
    print(side, len(payload), actual, flush=True)
    assert actual == expected, (side, actual, expected)
PY
```

The top-level command alone is insufficient for attribution: retain and compare the intermediate preimages and the five-field-only propagation control described above. An exact golden proposal can follow only after that evidence and delegated independent review. Until then, the gate remains failed.

## Commands performed and outcomes

- `git status --short`; `git rev-parse HEAD`: clean, exact supplied revision, both initial and final source checks.
- `cat CLAUDE.md`, applicable-context discovery, focused `sed`/`rg`: source rules, private helper chain, Make/Dune wiring, failure excerpt, and approval boundaries read.
- `git log` / `git show a43ba5f27 -- test/family/receipt_d3_input_test_seam.ml.inc`: located last golden transition.
- `git diff a43ba5f27 f7c6e047e --` scoped implementation and seam paths: isolated RP01 production delta; no R2/R3/R4/D3/helper/SHA source change.
- Python read-only JSON projection and exact module-text comparison: eleven consumed rows equal; four modules equal.
- Python read-only decode/hash of the two retained PasCard claim profile payloads: 70 pairs each, exactly five differences, +45 bytes, hashes shown above.
- An attempted line diff of the one-line frozen JSON produced large tool output and was truncated. It was not used to establish the input delta; the bounded parsed-field comparison supersedes it. No giant headless logs were reread.
- Builds/tests: skipped by explicit task scope and concurrent controller packaging. The smallest useful next check is the reviewed paired private capture above, not `make test-receipt-d3-input` (which also builds `@install` and runs an API boundary script).

Outstanding uncertainty: no captured before/after full typed fact preimages, no independent complete root recomputation, no binary provenance revalidation, and no exact golden-change approval. No speculative root cause is asserted.
