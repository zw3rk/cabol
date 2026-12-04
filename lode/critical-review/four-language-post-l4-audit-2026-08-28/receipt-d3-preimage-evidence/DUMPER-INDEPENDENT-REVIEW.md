Independent review: private D3 preimage diagnosis

Result: PASS for the bounded synthetic-fixture diagnosis. No blocking dumper, serializer-copy, provenance, or propagation defect found. This review does not approve a golden change, an API change, maps, runtime evidence, or a full gate.

Reviewed baseline a43ba5f273fca32133c0e7b2c3bcede4432303ab and current f7c6e047e6c42c86daef2795158a3109ce7a8f8e. Reviewed prepare.py, run.py, dumper.ml.inc, both source manifests, original concatenations, copied serializers, source snapshots, build/run records and streams, all eight capture manifests, installed-attestation.json, and verify.py/verification.json. All commands were read-only inspection or in-memory Python checks, except creation of this review file. No builds, OCaml reruns, providers, network, full gates, or tracked writes were used.

Source and test preservation

- Each side's 10 source-manifest entries matches the exact revision's git blob, SHA-256, and length. The original concatenation equals the production file plus the five original test seams byte for byte. The compiled module source equals that original concatenation followed only by copied serializers and the dumper. The D3 driver is unchanged.
- The entire D3 test seam is identical between revisions. All 10 test cases, their assertions, and the original golden remain intact. Appended diagnostic modules do not replace or rebind the original serializer functions or the already-defined suite.
- Build/run source, driver, executable, stdout, and stderr hashes match retained files. Retained results: before exit 0, 10/10 tests pass; after exit 1, 10 tests tried, 0 errors, 1 failure, solely the original v1 fact-root golden. Both run stderr files are empty. The recorded commands use a 120-second timeout and the sequential OUnit runner.

Serializer and typed-value review

- Independent extraction/diff verified all 10 serializer-copy entries and hashes on both sides: 3 append helpers are verbatim; 7 serializer functions change only their final digest/bytes return to finish buffer. Every append sequence, order, tag, value conversion, and domain remains the original one.
- All five original append_u64/append_part implementations are identical. Diag_frame adds only a separate record operation before the unchanged framing sequence and delegates byte writes to the original Buffer.
- The dumper compares each reconstructed preimage hash with the stored original typed digest accessor. R2 candidate comparison uses receipt.r2_candidate.candidate_group_sha256, the retained candidate field, rather than accepting a recomputed candidate hash as the expected value. The profile also compares exact original profile_payload bytes.
- Retained data covers the generation; seven R2 file facts with path, bytes, length, and generation; invalid-source code/span; complete profile fields; all 11 vector IDs, purpose, route profile, expected/actual outcomes, tool facts, exact input/context bytes and bindings; R4 cost state, CPU, memory, era, model digest, reason and tool facts; all three serialization byte sets and bindings per vector; and set/root membership and digests. All 11 binding rows are distinct and exactly cover the selected fixture IDs; each has three serialization tool bindings.
- The cost-model literal is explicitly labelled as a synthetic source fixture input. It is not presented as retained runtime model bytes. The other synthetic fixture bytes and claimed tool versions/outcomes are likewise unit-fixture data, never runtime or ledger evidence.

Independent data and control checks

- In-memory Python/hashlib checks passed for all 216 preimages and 512 leaf records across the eight captures, including lengths, stored digests, and agreement between per-preimage JSON and its manifest record.
- On each side, identical and reversed controls have exactly equal complete manifests. The changed-R4 control changes only fc01-claim-accept cost-cpu from some:123456 to some:123457 and the resulting D3 r4-sha256 reference. All leaf records and typed bindings remain equal in that control.
- Reviewed verify.py's independent length framing, decoder, typed scalar reconstruction, domains, chain edges, positive controls, changed-R4 control, and missing-domain-NUL negative control. Prediction uses only before fields/domains and prior predicted digests; after data is used for equality checks, not prediction construction.
- A separate reviewer implementation constructed all 27 predictions from before data before reading any after preimage for comparison. Changing only the five slot.path-policy values from private-route-output to private-route-output-leaf-cwd and propagating the named dependency digests reproduced every after preimage byte for byte. It independently produced the root 7c7c71fe8d37193f639aecf4fbf4efd29a72a18483048fb72f6d4c4c0e3599e0. The before root remains 186ef488c04065e684ad29b085a25712e73e69f3cfc6bcec7cfa5099a9108a50.

Provenance limits and nonblocking note

- All 81 frozen common files match attested lengths/hashes and their resolved installed files. The copied META selects common/cabol_common.cmxa and requires digestif.ocaml/unix. Recorded build commands compile the local evidence/test module and request cabol.common, yojson, unix, ounit2; they do not link an installed family-evidence package. OCAMLPATH puts the frozen scratch library first.
- The common source tree is unchanged from install head 33e070788278e87b6b47f7fd66416b512d15ea4b to current. It is not wholly unchanged from baseline: secure_os_stubs.c differs by session-observation diagnostics. All common OCaml .ml files, including sha256.ml, are unchanged from baseline. Therefore these runs are baseline/current local evidence sources linked to one frozen current common library, not full historical binary reconstructions. The diagnosis's hash path is covered by unchanged SHA-256 source and independent Python/hashlib verification.
- At inspection, verify.py reported typed_bindings counts without asserting the exact selected-ID set or three serialization-tool rows. The actual eight manifests satisfy both, independently checked above. Adding those assertions would strengthen repeatability; their absence does not invalidate the captured diagnosis.

The root cause established here is limited to this synthetic FC01 D3 golden: five descriptor values change the profile digest, which propagates through the original receipt hash chain. The review makes no claim that any real compiled artifact, runtime execution, ledger fact, or broader language gate has been validated.

Reviewed script SHA-256 values:

- prepare.py: 5e82155f3151e24fc41e87ed4c9b973fd26a308ce4382bd60fae24c39b204e7b
- run.py: 925e0bb779950c75c126b048e9f461bff90686ba56f8dc29065309dc3fd3224f
- dumper.ml.inc: bd0febbf9e6e365c4543fa09ee9e6bccc95ae986f544e36051e0ca5da4e10b6d
- verify.py: 0601b48d920a4c0a26116db1914676090f258c7456cc0a3aba1b81dcef761385

Follow-up — 2026-09-08 04:40:49 UTC: The nonblocking completeness suggestion above is resolved. Read-only inspection confirms explicit guards for 27 unique preimage entries, 64 unique leaf entries, typed binding IDs equal to the sorted selected IDs, and exactly three serialization tool bindings per row. Final verify.py SHA-256: 0601b48d920a4c0a26116db1914676090f258c7456cc0a3aba1b81dcef761385. This follow-up ran no verifier, build, or test, and changed only this review.
