# M-V4 attempt 1 manager verdict

Status: **FAIL — rejected product candidate; no commit**

Base/HEAD: `5bf7e9500289562156b4ef9e8b08854ddd848345`

The candidate passed its own static checks, synthetic self-test, accepted
inventory gates, and current-boundary checks. Those green results do not prove
promotability because the checker admits material false greens:

1. `v3_validate_receipt` omits artifact-group ID, vector ID, artifact-group
   digest, and execution-binding digest from the public receipt. `v3_run_vector`
   adds them afterward from manifest authority. The receipt is not origin-bound.
2. The synthetic 16/16 schema and live run have no independent invalid-source
   authority or public syntax-check route. A semantic runtime Failure with a
   located diagnostic is not the required invalid-source diagnostic.
3. Unit `source_review` scans the program contract source. The fixture plants
   marker strings in that source. Replacing all four alleged seam patterns by
   the generic `PROGRAM=` marker and recomputing dependent digests still passes
   all 16 schema cells.
4. Opposite-binding trials mutate the original vector copy's typed input and
   expected result. They do not preserve the original expected authority and do
   not carry a receipt-bound trial execution identity.
5. `cleanup_all` unregisters a process in `finally`, even when `_stop` reports
   a surviving group. A later restore can see an empty registry after cleanup
   failed.
6. The self-test omits many mandatory runtime mutations while its summary claims
   receipt, outputs, determinism, and supervisor-cleanup coverage broadly.
7. The literal route whitelist rejects planned AdaBasic/PasCard/CardaLog public
   argv shapes while accepting wrongly ordered combinations of allowed tokens.
8. Live execution selects only `samples[0]`; later validated samples are not run.
   Typed input variants accept unknown fields and silently drop them from identity.
9. Receipt cost/fingerprint/Flat values are not type-checked. Canonically echoed
   `null` values can satisfy the live equality checks.
10. The signal handler calls lock-taking cleanup directly and can deadlock if a
    signal arrives while the main thread owns the non-reentrant registry lock.

Manager structured reproduction:

```text
FALSE-GREEN invalid-source: schema accepts 16/16 with no invalid-source authority
FALSE-GREEN Unit review: all four seam patterns replaced by generic contract marker in 6 groups; manifest accepted
FALSE-GREEN origin receipt: missing=artifact_group_digest,artifact_group_id,execution_binding_digest,vector_id
manager structured false-green controls: PASS
```

Independent Sol xhigh verdict: **FAIL**. Response SHA-256:
`75b83d37df3d391379a533d0d9062877f1eaac5be2408ba959ece7492b56e0b8`.
The reviewer made no edits and ran no commands.
