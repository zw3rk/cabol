Candidate: PASS (bounded candidate gates; not independent acceptance).

- Start: `2678fbcd0bc61a3122f983d8cd3d90b8902863e6`
- Final: `40abfa63c0941e5167eccd2682245c8a9fc9bd46`
- Commit: `Repair receipt R1-A discriminating audit`
- Changed paths: `src/family_evidence/cabol_family_evidence.ml`, `.mli`, `test/family/test_receipt_r1.ml`
- No push performed.

Implemented length-framed hashing, six fixed profile SHA-256 literals, discriminating structural failure classes, independent slot/path/role/cardinality/map/publication controls, and non-conflated case-set experiments. The ignored `domain_controls` pattern was removed.

Preserved RED:

```text
timeout 1200 nix develop -c dune exec test/family/test_receipt_r1.exe -- -runner sequential
exit 1
Error: receipt-r1:11:invariant report
valid path control
Ran: 12 tests
FAILED: Cases: 12 Tried: 12 Errors: 0 Failures: 1
```

Acceptance exits:

```text
dune build @install test/family/test_receipt_r1.exe                 0
dune exec ...test_receipt_r1.exe -- -runner sequential              0
make test-receipt-r1                                                0
make test-receipt-r1-api-boundary                                   0
make test-sha256                                                    0
dune build @install                                                 0
make test-common-findlib-link                                       0
make test-backend                                                   0
make test-language-sample-parity-self-test                          0
make test-language-sample-parity-audit                              0
make check-language-sample-parity-generated                         0
make test-language-sample-parity                                    2
bash -n scripts/test/family/test_receipt_r1_api_boundary.sh         0
```

Parity remains exactly `0 example / 16 test-only / 0 absent`.

Additional checks passed: ACL enforcement, 74 parity-path byte comparisons, root-only installed CMI, sealed API probes, no prohibited imports/authority/trailers, and `git diff --check 3243e171..HEAD`.

Residual dirt: pre-existing untracked `.luna-wo/` only.
