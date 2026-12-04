# Receipt D3 private preimage evidence — Astra diagnostic

2026-09-08. **PASS: the five profile descriptor-field changes are sufficient to reproduce the exact old-to-current D3 root transition.** This closes the missing independent propagation check in the authoritative starting checkpoint. It does not approve or apply a golden edit. The current unchanged suite remains 9/10.

Old root: `186ef488c04065e684ad29b085a25712e73e69f3cfc6bcec7cfa5099a9108a50`. Current root: `7c7c71fe8d37193f639aecf4fbf4efd29a72a18483048fb72f6d4c4c0e3599e0`.

Baseline evidence source: `a43ba5f273fca32133c0e7b2c3bcede4432303ab`. Current evidence source: `f7c6e047e6c42c86daef2795158a3109ce7a8f8e`. Source repository: `/Users/angerman/Projects/zw3rk/cabol-four-language-final-20260908`. The original `RECEIPT-D3-GOLDEN-ASTRA-DIAGNOSIS.md` was read as the starting checkpoint; its prior giant log was not reread.

All reconstructed facts are **synthetic unit fixtures**. The eleven selected IDs/outcomes are frozen fixture labels. Their retained inputs are literal `input:<id>` and `context:<id>` strings. No compiler route, PluC execution, ledger input vector, cost measurement, or real serialization was invented or run. Only two small native compiles and two sequential unit-suite executions were run; diagnostic captures occur in those same two unit processes before the unchanged suite.

All source copies, dumper code, binary facts, manifests and the unapplied proposal are retained at /private/tmp/cabol-completion-20260908/receipt-d3-preimage-diagnosis. The exact main report and RP01 review are sibling report files requested by the supervisor. No repository source, test, API, serializer, golden or map was written. No commit, push, network/provider call, GLM/Sol dispatch, full Dune build, lane gate, `@install`, D123 gate or environment provisioning ran. Root provider/resource rules were read. This is a bounded diagnostic checkpoint, not programme completion.

The capture implementation is [dumper.ml.inc](/private/tmp/cabol-completion-20260908/receipt-d3-preimage-diagnosis/dumper.ml.inc), with [prepare.py](/private/tmp/cabol-completion-20260908/receipt-d3-preimage-diagnosis/prepare.py) and [run.py](/private/tmp/cabol-completion-20260908/receipt-d3-preimage-diagnosis/run.py). Each original six-file concatenation is retained intact as `before/original-concatenated.ml` and `after/original-concatenated.ml`. The appended private modules copy the exact production append sequences; only the final digest/byte return becomes `(Buffer.contents, ordered typed append arguments)`. The private framing wrapper records each typed tag/value before appending it. Production functions and all existing test functions are untouched. The dumper executes only with `CABOL_D3_DIAG_DIR` set.

The baseline/current source modules and getters are compiled locally, with one frozen copy of the final installed common library. This is a paired evidence-source reconstruction, **not a full old repository executable rebuild**. The installed common attestation records successful install head `33e070788278e87b6b47f7fd66416b512d15ea4b`, exact resolved files, 81 copied file hashes/lengths, and matching installed `.ml` source bytes. Common is unchanged from that install head to current. Relative to the old baseline, common has a C session-observation diagnostic change in `secure_os_stubs.c`; all common `.ml`, including `sha256.ml`, are unchanged. This diagnostic evidence source and its seams reference only `Cabol_common.Sha256`; the changed C path is not used. SHA-256 uses the existing Digestif implementation, then Python independently checks it with `hashlib`. No cryptographic implementation was added.

[Installed snapshot attestation](/private/tmp/cabol-completion-20260908/receipt-d3-preimage-diagnosis/installed-attestation.json) and [toolchain/native archive attestation](/private/tmp/cabol-completion-20260908/receipt-d3-preimage-diagnosis/toolchain-attestation.json) retain the install record, OCaml 5.3.0, immutable Nix package paths and dependency archive hashes. The small compiles emitted the existing findlib duplicate `digestif.cmi` directory warning within the same Nix Digestif package; both compiles succeeded. No Dune/controller slot was needed.

For each accepted D3 value, the dumper reads `D3_input.Accepted.artifact_receipt`, `.retained_vectors`, and the accepted sorted `.r4_facts`. Every preimage hash is checked using existing `Cabol_common.Sha256` against its actual original typed digest: profile accessor, R2 accepted accessor, R3 vector/set accessors, R4 accessor and D3 accessor. R2 Candidate has no separate digest accessor; the diagnostic reads its actual retained private `candidate_group_sha256` field. It does not substitute its copied serializer result for that stored value. Profile bytes also equal the existing `Route_authority.profile_payload` getter byte for byte.

Each capture contains 27 exact `.bin` preimages, 27 `.typed.json` records of separately retained ordered typed append scalars, 27 independent `.decoded.json` records, 64 exact leaf-byte files and a manifest. The leaf manifest retains paths, lengths, digests, generation/vector/role binding scalars. Tool, cost, serialization state and option values are present in typed append fields; extra generation/vector bindings are retained explicitly. The source-literal `r4-cost-model` bytes are labeled as the synthetic fixture input; the original typed cost holds only their digest. All seven candidate files, generation, eleven input/context pairs, and 33 observed serialization byte strings are retained. Raw Flat, validated Flat and double-CBOR labels refer to their synthetic literal byte strings here.

Framing is unchanged: the literal domain ends with one NUL, followed by repeated unsigned 64-bit big-endian byte length + tag bytes + unsigned 64-bit big-endian byte length + value bytes. Digest values are 64-byte lowercase hex text. No JSON or newline is inside the binary preimage. The Python verifier independently decodes framing and rebuilds from the separately retained typed scalars, requires exact byte equality, hashes every preimage and leaf, and checks all dependency edges, profile identities, diagnostic span, vector verdicts, tool options, serialization facts, and canonical ID order.

[verify.py](/private/tmp/cabol-completion-20260908/receipt-d3-preimage-diagnosis/verify.py) produced [verification.json](/private/tmp/cabol-completion-20260908/receipt-d3-preimage-diagnosis/verification.json): **216/216** preimages (27 × four controls × two revisions) and **512/512** exact leaf records verified. The sufficiency computation takes only captured BEFORE fields, the five policy substitutions, documented framing and previously predicted digests. AFTER data is used only for comparison. All **27/27** propagated binary preimages equal the fresh current captures. Predicted binaries are retained under `propagated/`.

The exact minimal profile delta is:

| Zero-based pair | Slot | Output leaf | Value change |
| --- | --- | --- | --- |
| 28 | blueprint | `out.blueprint` | `private-route-output` → `private-route-output-leaf-cwd` |
| 33 | compact | `out.compact.uplc` | `private-route-output` → `private-route-output-leaf-cwd` |
| 38 | fingerprint | `out.fingerprint` | `private-route-output` → `private-route-output-leaf-cwd` |
| 43 | map | `out.uplc.map` | `private-route-output` → `private-route-output-leaf-cwd` |
| 48 | pretty | `out.uplc` | `private-route-output` → `private-route-output-leaf-cwd` |

There are 70 tagged pairs on each side. Those five values add nine bytes each, total +45 bytes. All other profile tags/values and ordering match. Both freshly captured profile binaries also equal the prior `astra-rp01-profile-before` / `astra-rp01-profile-after` retained PasCard claim payloads byte for byte. The R2/R3/R4/D3 module texts, R2/R3/R4/D3 seams, and the consumed eleven `id/policy/variant/expected` rows are unchanged. The wider frozen JSON file is retained but its unused ledger fields do not enter this fixture.

| Stage | Bytes before → current | Old SHA-256 | Current SHA-256 |
| --- | --- | --- | --- |
| profile | 2929 → 2974 | `ce392b128ea10d7680c7502c129d458a0d2ee42c26c1787da502090da87e0af0` | `4d09b002b955bfc99d716aec55c330c9414f93afc30a335eb7f8d6a9acbe13d3` |
| r2-candidate | 1714 → 1714 | `e70c05281b789f45117895bd5dd44cb8be723329950f0455f2519200415a5d15` | `e70c05281b789f45117895bd5dd44cb8be723329950f0455f2519200415a5d15` |
| r2-accepted | 498 → 498 | `5d5aa2726165c388356de648c388d660e8e9de226226e952597e673b14068989` | `41dd02b50978755df077cbed8bc2dba6a8985f804c3370347fe8fc6cdd859a9e` |
| r3-set | 1823 → 1823 | `ddfa695dbd02ff9dc2d929a6d40e8ed140761d8b83eced8e7d8b93976c1f51c8` | `d9f59d729ec91185b3c9c9e4d0760703fe8ab7b282c1751bf2f8b82ce09560ca` |
| d3 | 3006 → 3006 | `186ef488c04065e684ad29b085a25712e73e69f3cfc6bcec7cfa5099a9108a50` | `7c7c71fe8d37193f639aecf4fbf4efd29a72a18483048fb72f6d4c4c0e3599e0` |

Generation and candidate facts do not change. Exactly one field changes in R2 accepted (`route-profile-sha256`); one in each R3 vector (`artifact-group-sha256`); twelve in the R3 set (R2 digest plus eleven vector digests); one in each R4 fact (`retained-vector-sha256`); and 24 in D3 (R2 digest, R3 set digest, eleven vector digests and eleven R4 digests). Every ID, generation field, cost, tool and serialization observation is unchanged between baseline and current. `verification.json` records every changed pair index and exact old/current value, including all 22 vector/R4 intermediate digests. Each corresponding `.bin` and typed/decoded field file is retained in both baseline capture directories.

The controls passed without changing existing assertions:

| Control | Before | Current |
| --- | --- | --- |
| Separate identical fixture construction | All 27 preimages exactly equal baseline | All 27 preimages exactly equal baseline |
| Reversed caller R4 array, resealed | All 27 accepted preimages exactly equal baseline | All 27 accepted preimages exactly equal baseline |
| Only first caller vector CPU `123456` → `123457` | `d609bf1331662e4ec9a52342f1a79fece98c39553d739ac54d2797b1c3a26e7e` | `4c69de9a20250a73a59a5cfcb593fa9aed4c17f2426cd039671acb5eced8293c` |
| D3 domain NUL omitted | `97979684d2229bf04c86f265d90c2f6714240e56bcb5de3cc8bd494a41ccf4fc` | `d16b09be42059cbd2230ef9b65c669bb160e98cfda44a7de83d73115440805a3` |

The changed-R4 control affects only `fc01-claim-accept`: R4 `cost-cpu` and that fact’s D3 `r4-sha256` link change. Its R2, R3, all exact leaf bytes, and every other R4 fact remain unchanged. The missing-NUL hashes reproduce neither accepted root; exact malformed-domain binaries are retained as `d3-no-domain-nul.bin`. These controls separate profile binding, observation binding, ordering and framing.

| Existing suite case, unchanged | Before | Current |
| --- | --- | --- |
| complete cardinality | PASS | PASS |
| canonical order | PASS | PASS |
| missing duplicate extra | PASS | PASS |
| cross generation | PASS | PASS |
| same generation cross receipt | PASS | PASS |
| same ID substitution | PASS | PASS |
| cross receipt | PASS | PASS |
| fact root | PASS | PASS |
| v1 fact-root golden | PASS | FAIL: expected old root, actual current root |
| stable codes | PASS | PASS |

Before: 10 tried, 10 passed, exit 0, suite 0.59s. Current: 10 tried, 9 passed, exactly one golden failure, zero errors/skips/todos/timeouts, exit 1, suite 0.23s. The original same-ID substitution, cross-generation/cross-receipt, and missing/duplicate/extra rejection assertions and exact error codes are preserved. Both original D3 seams have SHA-256 `13aeca22841f1ec6cde92cee4a72a7a2b9a510f31c18543e8649fd2a166d51de`.

Exact bounded build command, executed once per copied side from its private side directory, with private installed `lib` prepended to the provisioned `OCAMLPATH`:

```sh
timeout --kill-after=5s 120s ocamlfind ocamlopt \
  -package cabol.common,yojson,unix,ounit2 -linkpkg \
  cabol_family_evidence_d3_input_testable.ml test_receipt_d3_input.ml -o test.exe
```

Exact suite command pattern, executed from each private `side/source` directory. The expanded argv, cwd, environment paths, exit, elapsed time and stream hashes are retained in each `run.json`:

```sh
CABOL_D3_DIAG_DIR=<scratch>/<side>/captures \
  timeout --kill-after=5s 120s <scratch>/<side>/test.exe \
  -runner sequential \
  -output-file '<scratch>/<side>/oUnit-$(suite_name)-$(shard_id).log'
```

| Side | Native compile wall seconds | Process wall seconds | Native binary SHA-256 |
| --- | --- | --- | --- |
| before | 11.376 | 2.513 | `18056cd13254eeb53e049a8e87b15781f9424d2cacd7ad04db666824859b3759` |
| after | 16.975 | 2.120 | `b1b0c9a20944319baa676b2518b5e590d053e9bd46d6ba65b10f080532b64d1c` |

Independent check command: `python3 /private/tmp/cabol-completion-20260908/receipt-d3-preimage-diagnosis/verify.py` — exit 0, all stated checks PASS. It was rerun after readability and explicit count/binding guard improvements; no native build/test was repeated. `git apply --check /private/tmp/cabol-completion-20260908/receipt-d3-preimage-diagnosis/UNAPPLIED-D3-GOLDEN-ONLY.patch` — exit 0; this was only an applicability check.

The exact golden-only proposal was prepared **after** complete typed/hashlib/five-field proof. It remains **UNAPPLIED**:

- [UNAPPLIED-D3-GOLDEN-ONLY.patch](/private/tmp/cabol-completion-20260908/receipt-d3-preimage-diagnosis/UNAPPLIED-D3-GOLDEN-ONLY.patch) — SHA-256 `ae326ba23d87e1071d3df1bbae5e656eba1e83694b267abe544cbe76c3a5c5f3`.
- [Exact proposal metadata](/private/tmp/cabol-completion-20260908/receipt-d3-preimage-diagnosis/UNAPPLIED-D3-GOLDEN-ONLY.json) — one file, one removed line, one added line; old `186ef488c04065e684ad29b085a25712e73e69f3cfc6bcec7cfa5099a9108a50` → new `7c7c71fe8d37193f639aecf4fbf4efd29a72a18483048fb72f6d4c4c0e3599e0` at `test/family/receipt_d3_input_test_seam.ml.inc:198`.
- The proposed file SHA-256 is `cc5c64d51bf1fd98a3355ba4df7b51a64ac98de5e187c7369052ac162d6b6d42`; the real file remains `13aeca22841f1ec6cde92cee4a72a7a2b9a510f31c18543e8649fd2a166d51de`. No proposed test source was installed or executed.

The supervisor’s explicit instruction still requires delegated exact review for the golden edit. This report supplies the concrete evidence and patch for that review; it does not grant golden/source-API/map acceptance or change the current gate result. After delegated review, the smallest useful execution would be the authorized exact golden change followed by the bounded D3 unit suite; no broader programme claim follows automatically.

Independent Astra review of the private dumper/typed capture and verifier is retained at [DUMPER-INDEPENDENT-REVIEW.md](/private/tmp/cabol-completion-20260908/receipt-d3-preimage-diagnosis/DUMPER-INDEPENDENT-REVIEW.md). The reviewer was separately scoped, read-only against source and evidence, and performed no native build or provider dispatch. Its separate Python reconstruction also predicted all 27 current preimages from BEFORE before consulting AFTER. Its non-blocking count/binding guard suggestion was added to `verify.py` and the check passed again.

The unrelated RP01 candidate review completed first and is retained separately at [RP01-ROUTE-TEST-INDEPENDENT-ASTRA-REVIEW.md](/private/tmp/cabol-completion-20260908/RP01-ROUTE-TEST-INDEPENDENT-ASTRA-REVIEW.md). Scoped PASS for commit `5cf331e097e4ce3372d64cb23e2c24c09463b97e`, exact approved diff SHA-256 `10d24247fd76efba276a5758c38d228c5a66af85c74100e32c2bf18c29206d17`, with independently verified source copy ownership and retained 13/13 stream hashes. A later external packaging commit changes a different validity test; it is outside that review and leaves the reviewed RP01 file unchanged.

Final source verification: the diagnostic repository remains clean at `f7c6e047e6c42c86daef2795158a3109ce7a8f8e`; both retained source snapshots still equal their exact Git blobs, including all ten suite assertions and the untouched driver. [final-source-check.json](/private/tmp/cabol-completion-20260908/receipt-d3-preimage-diagnosis/final-source-check.json) and [artifact inventory](/private/tmp/cabol-completion-20260908/receipt-d3-preimage-diagnosis/artifact-inventory.json) retain source and binary hashes. Reports, dumper source and proposal are separate retained files, not a `codex -o` final-output target.
