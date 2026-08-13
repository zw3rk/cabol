FAIL — do not integrate `40abfa63c`. R1-A remains Deferred.

The Luna candidate passed all executable gates, and manager review initially assessed it as PASS. The final independent Sol review found two remaining conflated probes. That FAIL overrides the green gates and the initial assessment.

## Exact blockers

At `src/family_evidence/cabol_family_evidence.ml:1030`, the undeclared-slot probe replaces the valid source argv reference with `Typed_slot "undeclared"`. It therefore combines an undeclared argv slot with omission of the declared source slot. `Undeclared_slot` wins only because validation checks it before occurrence validity.

At line 1035, the duplicate-slot-ID probe renames the artifact slot to `source` and also places `source` twice in argv. It therefore combines duplicate declared slot IDs with duplicate argv occurrences. `Duplicate_slot_id` again wins only by precedence.

All other reviewed blockers are closed, including fixed profile digests, distinct case-set controls, map-only rejection, non-atomic publication, missing output, direction, role, cardinality, nominal validation, authorization, and `Accepted` secrecy.

## Candidate and evidence

- Start: `2678fbcd0bc61a3122f983d8cd3d90b8902863e6`
- Tip: `40abfa63c0941e5167eccd2682245c8a9fc9bd46`
- Commit: `Repair receipt R1-A discriminating audit`
- Changed paths: `cabol_family_evidence.ml`, `.mli`, and `test_receipt_r1.ml`
- Tracked worktree: clean
- Residual dirt: pre-existing untracked `.luna-wo/`
- No push or integration

Direct corrected Luna execution:

- `timeout 2400 codex exec -m gpt-5.6-luna -c 'model_reasoning_effort="high"' --dangerously-bypass-approvals-and-sandbox ...`
- exit 0
- response: `/tmp/receipt-r1a-repair2-luna.oSu5FO/response.md`, 2,140 bytes, SHA-256 `639c326e1d8973be1596356734402fe9bbfe2eb576e7e171f24b102c08b6c28a`
- transcript: `/tmp/receipt-r1a-repair2-luna.oSu5FO/stderr.log`, 3,293,671 bytes, SHA-256 `7cdeb8e8c9536cd4f368702c8b7a9d3de842cf6f10c581d25d524421532d86e8`
- work order: `.luna-wo/REPAIR2.md`, 7,972 bytes, SHA-256 `6696fb2923a54bd1fb0da624540f170d0ea6b91ca7524568290d692904f01131`

The preserved RED was the focused receipt suite at exit 1 with one failure, `valid path control`. All required manager commands then passed, except the required completeness probe, which exited 2 at `0 example / 16 test-only / 0 absent`. ACL, six fixed digest literals, root-only installed CMI, external API boundaries, parity byte identity, prohibited-import scans, diff checks, and trailer scans passed.

The final Sol FAIL overrides these green results. The authorized repair budget is exhausted.
