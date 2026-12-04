# H1 Stage 1 gate result

Candidate: `091d283b548eb2c42a6a796276246c7f6a7cbc6d`

The controller held the serialized campaign build lease. It ran the four commands recorded in `gate-results.json` sequentially. Every command exited 0.

Results:

- Stage 1 contracts: 50 tests passed in 7.515 seconds.
- Host-evidence build: passed.
- Syntax contracts: 13 tests passed with 2 expected failures; 4 additional tests passed.
- Independent checker: 1 test passed.

The `logs` directory contains the complete stdout and stderr for each command. `gate-results.json` binds those streams to their exact commands, exit statuses, byte lengths, and SHA-256 hashes.

The `raw-controls` receipt identifies itself as `evidence_kind=raw-controls` and `qualification=not-evaluated`. It does not claim H1 completion, H2, H3, or product qualification. This gate package is candidate evidence pending independent review.
