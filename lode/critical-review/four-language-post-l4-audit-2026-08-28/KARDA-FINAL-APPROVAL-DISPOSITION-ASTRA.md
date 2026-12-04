APPROVE — the prior compiled-API HOLD is discharged by recorded decision K-CMI-REBUILD-01. The previously pending full Karda gate is satisfied for exact candidate `c74fed19dcd48ad145ebf5783a1280f3206d5692` by the preserved GREEN evidence. No remaining gap exists within this bounded decision-disposition scope. The prior approval of the exact protected test/golden patch remains valid.

This separate addendum dated 2026-09-08 applies the explicit supervisor decision to the completed independent review. It does not reopen that review or grant new API permission. The prior report remains immutable, including its historically accurate HOLD and queued-gate statements at handoff.

Authority and exact disposition

Read verbatim the root-preserved `KARDA-FINAL-ARTIFACT-API-INDEPENDENT-ASTRA-REVIEW.md` under `/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/four-language-post-l4-audit-2026-08-28/`. Its freshly checked SHA-256 is exactly `bb7c601ebf0e5244c3f0ef35c12ec48d5a884a9e6e9771acb00f9edf3a80a98d`, as specified by the task.

Read the APPROVAL-PACKET change at root commit `2a9c60d4a3b2c35c326e508f5f7f045525300d64`. K-CMI-REBUILD-01 explicitly accepts the following measured compiled-interface boundary and requires client rebuilds:

| Installed unit | Approved baseline self CRC | Approved candidate self CRC |
| --- | --- | --- |
| `Cabol_karda__Fc05_cps` | `87ee8251e9d7adb97be0d8be5325e0bf` | `641d631b29343921087a0047a2f8c267` |
| `Cabol_karda__Smoke` | `14dc3d1d4c509916909876bfb5a362ea` | `61900a4748c1dd1b64b5caf3d340773a` |

These are exactly the two transitions held by the prior review: baseline `969d5ef5acd98749e6a06bb28bb5a7566dd8fe94` to candidate `d87afcd8a93f3bd2fa491f4552bb9830818d5b9a`, whose production source is unchanged in test-only descendant `c74fed19d`. Current worktree HEAD is that exact descendant and its status is clean. The read-only diff summary between those candidate commits contains only the three previously approved test/golden files.

The approval is a recorded supervisor selection under user delegation, not a claim that the user personally selected the CRC values verbatim. It supplies the separate decision the prior report required. This addendum recognizes that existing authority; it does not expand K-ARTIFACT-TEST-01 or authorize any other CRC, API oracle edit, source API expansion or test refresh.

The root-preserved `karda-final-client-boundary/client-boundary-runs.json` freshly hashes to `accff2a07efc71ec57283b62bea8e5a213ea47ce59090a7fa324e2d2e231f17f`, matching both the task and recorded approval. The prior independent review and supervisor verification establish successful baseline and rebuilt-candidate compile/link/run controls, identical complete inferred interfaces, and two expected stale-client link failures naming the changed interfaces. The supervisor records verification of every retained stdout/stderr hash with zero mismatches. This addendum relies on that completed verification and does not rerun it.

The unchanged 34-unit public inventory, 29 explicit MLI files and Dune inventory, and 86 identical shared-substrate CMIs remain the prior review's findings. Exactly 32 public self CRCs are stable; two have the explicitly accepted changes above. Affected consumers must recompile against the candidate. Neither 34/34 CMI stability nor reuse of old compiled consumer objects is approved. The bytecode probes do not establish compatibility for every external client, native-link scenario or already linked executable. No CRC root cause is inferred.

Full gate disposition

Read the preserved native-writer handoff `KARDA-APPROVED-ARTIFACT-APPLICATION-ASTRA-HANDOFF.md`, including its final serialized gate follow-up, and the start/result records, final attestation, census excerpts and complete merged gate/example logs in `karda-final-full-gate/`. Root commit `e19e972ae83a222fdbf99edf54cb2f5889597674` preserves these files. A read-only Git diff against that commit for the gate directory and handoff is empty.

| Previously executed command | Preserved outcome at c74fed19d |
| --- | --- |
| `timeout --kill-after=30s 900s make test-karda` | Exit 0; 62.743504 seconds; start and final HEAD exact, status clean |
| `timeout --kill-after=30s 900s make test-karda-examples` | Exit 0; 5.091269 seconds; HEAD exact, status clean |

The full gate records 44 visible passing OUnit summaries and 875 reported cases without skips. It includes the public-profile and WO-named L4 executions, each with 26 cases, and the one-case L4 executable wrapper. The wrapper additionally requires a successful 26-case nested subprocess. Keep that nested execution separate from the 875 visible count: its successful captured stdout is discarded by the existing helper, so it is supported by wrapper success and the preserved census/handoff, not by an additional visible summary. These are execution counts, not a claim of unique assertions.

The preserved gate includes the 18-case public publication suite and the 13-case RB-01 suite. The example target separately compiles all five listed examples: `shared_paid_to`, `shared_signer`, `shared_signer_count`, `shared_valid_from`, and `vault_s3_cancel`. Structural warnings remain visible; all five report success. A passing publication test suite is not qualification of published artifacts.

The attestation records hashes for 46 native test/CLI executables, retained copies of five example UPLC outputs and logs. The census records 43 available per-suite OUnit logs; shared suite naming explains why this differs from 44 visible executions. `dune.log` represents the final example invocation, not the preceding full gate. This addendum does not rehash installed binaries, replay per-suite evidence or claim fresh execution. It checks the preserved gate records and their log identity.

Fresh SHA-256 checks of root-preserved gate files:

| File | SHA-256 |
| --- | --- |
| `start.json` | `d15b8f5357f08023d6612effd0f4cea673b379ab695bb25a99ba7e442b7eb041` |
| `result.json` | `c337acecbb52455688d02011c3da8164ba9fbe61b5a5bfe9063238f78f67233f` |
| `full.log` | `83e15770fc4ff1b1e370407ba81e9eb70a67398cddc0e890412d063c166ffc57` |
| `examples-result.json` | `9ef39f455b626dfac8bb0637b6d11796711d337931e7ceadfb75119622d3bea5` |
| `examples.log` | `388fd763e6c19af8c007796577540770e716cc7190bb202006651ac49e75b038` |
| `census.json` | `c58d2b0e4783afa9814a78d8c9464d005cad7692b14e68c3259012b1d7d85af3` |
| `final-attestation.json` | `7034571507add63a510edf3b04ecb6b554cace6eb46805737ea38ba91dbe33f7` |

Both freshly checked merged-log hashes equal their entries in the final attestation. The commit comparison binds the current preserved records to the named evidence commit. Together with the prior scoped review and the explicit decision, this closes the prior report's two stated follow-up requirements for this candidate.

Actions and limits

Only file reads/searches, SHA-256 checks and read-only Git inspection were performed, followed by writing this separate requested addendum. No applicable CONTEXT.md was found in the searched worktree or root lode tree. The decisive read-only Git commands were `git -C /Users/angerman/Projects/zw3rk/cabol show 2a9c60d4a -- lode/critical-review/four-language-post-l4-audit-2026-08-28/APPROVAL-PACKET.md`, `git -C /Users/angerman/Projects/zw3rk/cabol diff e19e972ae -- lode/critical-review/four-language-post-l4-audit-2026-08-28/karda-final-full-gate lode/critical-review/four-language-post-l4-audit-2026-08-28/KARDA-APPROVED-ARTIFACT-APPLICATION-ASTRA-HANDOFF.md`, `git rev-parse HEAD`, `git status --short`, and `git diff --stat d87afcd8a c74fed19d`. They completed successfully; the preservation diff and status were empty. SHA checks used `shasum -a 256` on the files identified above.

Completed compiler/API measurements and tests were deliberately not rerun, as instructed. No source edits, builds, product executions, providers, nested agents, commits, pushes or whole-repository review occurred. No further measurement is needed to dispose of this specific HOLD. Approval is limited to the exact reviewed Karda candidate, the existing protected-patch approval, the explicitly accepted rebuild boundary and the preserved local full-gate result. It does not qualify all-four D123, publication artifacts/maps, PREP_CEK, Wave 6 or programme completion.
