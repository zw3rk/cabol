APPROVE the exact protected test/golden patch in `c74fed19d`. No defect or scope expansion was found in that patch. HOLD acceptance of the compiled API boundary pending an explicit decision on the two measured self-CRC transitions below and the resulting consumer rebuild requirement. These are separate decisions. The full Karda gate is queued and is not yet qualified by this review.

This independent, narrow Astra review covers the Karda local compiler evidence, protected tests/goldens, and installed API inventory. It does not approve the whole implementation or conduct a whole-repository security review. No repository edits, provider dispatches, nested agents, commits, pushes, Dune builds, installs, or full-gate reruns were performed. Only the requested report and isolated review controls/evidence were written under `/private/tmp/cabol-completion-20260908/`. The review began at 2026-09-08 03:36:34 UTC and completed within the requested 900 seconds.

Authority and identity

Read the worktree root `CLAUDE.md`. No applicable `CONTEXT.md` was found along the reviewed paths. Read the preserved proposal and the exact `K-ARTIFACT-TEST-01` approval at root commit `5d96e10cc0b09607d17389184e41f246ac5273b9`, before assessing the applied patch. The approval commit records 12:29:19 +09:00; the patch commit records 12:35:34 +09:00. This establishes recorded approval before application; commit timestamps are not an independent audit of who authorized the decision.

- Reviewed worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-astra-completion-20260908`.
- Reviewed HEAD: `c74fed19dcd48ad145ebf5783a1280f3206d5692`, clean at entry and final check.
- Patch parent: `d87afcd8a93f3bd2fa491f4552bb9830818d5b9a`.
- Proposal SHA-256: `5aa29d6a022752d9c33b6c794ccdf70f915e8c3a68cc7a8c80e9d1ddd8752aef`. The temporary proposal and root-preserved `cabol/lode/critical-review/four-language-post-l4-audit-2026-08-28/KARDA-FINAL-ARTIFACT-PROPOSAL.md` are byte-identical.
- Approved patch SHA-256: `7abe1c0fa5a89f16b60684ca3d874f5b419ad12fbb237515dfc60ac9e82bc9db`. The temporary patch equals the patch preserved in root approval commit `5d96e10cc`.
- Approval scope is exactly two FC01 fingerprint assertions and four FC05 map-size observations. It retains semantics, negative assertions, executable fingerprint, raw-map truth, ceilings and status. It expressly excludes unknown CRC permission and still requires independent scoped review and full Karda GREEN, including wrappers.

Exact patch verdict: APPROVE

`git diff --name-only d87afcd8a c74fed19d` contains exactly three files. Independent byte substitutions and recursive JSON comparison confirm exactly these six changes:

| File / field | Before | After |
| --- | --- | --- |
| `test/karda/public_compile_profile_suite.ml:897`, canonical FC01 | `44ca78bfd268c821ccefc94bb54d33a2` | `94e5e4e27c1001c096142070db3049f7` |
| Same file `:900`, mutant FC01 | `7bef4f938c98bfefce0b12ff36f5f3e6` | `9ba2af46adf01bbb20cc83434e9ff0d6` |
| `test/karda/audit_fc05.json.golden`, `/source_map/status/byte_size` | 8767 | 8795 |
| Same JSON, `/ceiling_checks/4/status/actual` (`source-map`) | 8767 | 8795 |
| `test/karda/audit_fc05.text.golden:12`, `source_map.byte_size` | 8767 | 8795 |
| Same text `:73`, source-map ceiling observation `actual` | 8767 | 8795 |

The JSON's lack of final newline is preserved. `git apply --reverse --check` succeeds against the approved exact patch, and `git diff --check d87afcd8a..c74fed19d` exits 0. No other tracked path differs. Thus compiler source, installed API oracle, negative tests, normalized-renderer helper, raw-map truth checks, other goldens, publication fixtures and all other assertions remain unchanged by this patch.

The semantic mutation test still requires one original deadline comparison, absence of the replacement, the exact single mutation, differing pretty UPLC, original rejection before the deadline, and mutant acceptance on the same early context. The raw-map evidence check still rejects a same-length map mutation in `test/karda/test_flagship_envelope.ml:325`. The FC05 map limit remains 11000 with status `within`; executable fingerprint remains `8bbc6ea21c9fafc6b89bbc9c75a04714`. No acceptance condition was weakened to accommodate the new values.

Artifact evidence independently checked

Original evidence: `/private/tmp/cabol-completion-20260908/karda-final-artifacts/`. Reviewed `verify.py`, `run.py`, `runs.json`, `controls.py`, `controls.ml`, `controls-runs.json`, `probe.ml`, comparison results, source hashes, per-side attestations and raw outputs. Recomputed all 567 entries in `SHA256-MANIFEST.json`; every file matches. The native probes, copied CLIs, scoped installed native libraries, Karda source/build copies and recorded source hashes also match their attestations and current installations.

The historical `verify.py` ends with assertions that HEAD is `d87afcd8a` and the patch is unapplied. Those preconditions are intentionally obsolete at `c74fed19d`. I left that file unchanged and executed its evidence-assertion prefix in memory. The independent verifier separately checks clean `c74fed19d`, exact changed content and reverse applicability. I do not claim the historical script ran verbatim successfully on the applied HEAD.

For FC01, freshly recomputed MD5 content fingerprints of retained pretty UPLC equal all four before/after pins. Separately linked API outputs equal the corresponding copied CLI pretty bytes, fingerprint files and blueprint `buildFingerprint`. The original and mutant each retain their exact source and equal before/after configuration. The canonical executable size changes 113197 → 124142 bytes; mutant 91823 → 102437 bytes. This is an executable change from the prior reviewed bounds work, not merely a changed source-map hash.

Re-derived all 46 retained real-pluc decisions from exit codes and raw stdout/stderr rather than trusting stored `passed` booleans. Acceptance requires exit 0 and unit output; rejection requires an evaluation error. The controls contain 32 executions of frozen public FC01 artifacts and 14 FC05 fixture executions:

| Public FC01 context | Canonical baseline / candidate | Mutant baseline / candidate |
| --- | --- | --- |
| Early, matching signer | reject / reject | accept / accept |
| Mature, matching signer | accept / accept | accept / accept |
| Zero signers | reject / reject | reject / reject |
| 1, 7 or 8 matching signers | accept / accept, each | accept / accept, each |
| 9 matching signers, including an early match | accept / reject | accept / reject |
| Wrong-purpose Minting context | reject / reject | reject / reject |

This supports the enrolled S8 guard that `src/karda/surface.ml` calls through `Enrolled.signer_present_bound`. Each public matrix uses the same frozen CLI UPLC with different context arguments. FC05 instead compiles each changed fixture separately: CLAIM and authorized custodian CANCEL accept; unpaid, early, unsigned, unauthorized CANCEL and unknown action reject on both versions. These fixture results are not evidence of a single live FC05 ScriptContext artifact.

For the exact FC05 golden fixture, independently compared stripped CPS (3034 bytes), stripped UPLC (5361 bytes), pretty UPLC (20272 bytes), compact UPLC (11646 bytes), fingerprint and configuration: all equal across baseline/candidate. Map length is exactly 8767 → 8795. Raw audit JSON differs in only the two approved fields even before existing optional-value normalization. All six baseline FC01/FC03/FC05 JSON/text captures equal the pre-patch goldens; all six candidate captures equal current goldens. FC01/FC03 renderer outputs remain equal, although their raw map `mappings` strings also change; no raw-map stability claim is made for them.

FC05 map envelope, all 49 names, one source and total 1949 segments remain equal. Re-decoded the retained VLQ strings independently with strict segment widths. For each side, one leading newline moves exactly all 975 mapped source positions by +1 line, with columns, generated coordinates, names and other segment fields preserved. UPLC and stripped terms remain equal under that source shift.

Checked six actual CPS primitive-origin pairs: output match 2:9–2:40, output addition 4:6–4:17, beneficiary signer 6:20–6:55, custodian signer 7:18–7:51, payment comparison 8:13–8:42 and unlock comparison 9:10–9:44, at `examples/karda/k5-fc05.karda` (one-based lines, zero-based columns). Baseline origins are synthetic; candidate origins match those checked RHS spans, and the two signer origins are distinct. The local compiler path calls the private checked builder through `Fc01_cps.span_of_checked`; its primitives carry those spans directly.

I also ran each retained small native `controls.exe` in a separate copied-input directory under a 120-second wall-clock timeout. Each reproduced all 21 generated files byte-for-byte, including actual CPS-origin extraction, shifted map/UPLC, explicit-configuration checks and context arguments. This supplies fresh execution of those controls without overwriting original evidence or running a full gate. The 46-result pluc matrix itself was verified from preserved evidence, not freshly rerun.

Installed API evidence: exact comparison, with a measured rebuild boundary

Authoritative comparison: `/private/tmp/cabol-completion-20260908/karda-final-api-comparison/`, not the older R2-local comparison.

- Baseline `969d5ef5acd98749e6a06bb28bb5a7566dd8fe94` has Karda source exactly equal to original `d5eb11e31`.
- Candidate `d87afcd8a` has Karda source exactly equal to `50c3ccbad`; the applied `c74fed19d` patch does not change it.
- Shared backend/CPS/UPLC/common/kernel source is equal. All 86 retained shared-substrate CMI hashes equal the actual installed files on both sides and each other.
- Installed public inventory is 34 units on each side, with no additions or removals. All 29 explicit public `.mli` files and `src/karda/dune` are byte-identical.
- Ran fresh `ocamlobjinfo` against every actual installed public CMI: 68 reads. All file hashes and concrete imported CRCs match the retained snapshots. Exactly 32 public self CRCs are equal and exactly two change. Raw public CMI file hashes likewise differ only for these two units.

| Installed unit | Original self CRC | Candidate self CRC |
| --- | --- | --- |
| `Cabol_karda__Fc05_cps` | `87ee8251e9d7adb97be0d8be5325e0bf` | `641d631b29343921087a0047a2f8c267` |
| `Cabol_karda__Smoke` | `14dc3d1d4c509916909876bfb5a362ea` | `61900a4748c1dd1b64b5caf3d340773a` |

Both units are public in the unchanged Dune inventory. Independently re-ran all four complete `ocamlfind ocamlc ... -i` commands with each installation's package root first. Outputs equal the full retained interfaces exactly:

| Interface | Bytes on each side | SHA-256 on each side |
| --- | --- | --- |
| `Fc05_cps` | 349 | `7fc245fbc9e48f07ae9af3c9f8b0c4564e55e6d53c53632329c27ef55948519e` |
| `Smoke` | 416 | `0b3b0fa14aedb32d664fb71766c74f6b07cfa4672112248093a186f689dec332` |

Source API declarations therefore remain equal in this comparison. That is distinct from compatibility of already compiled consumers. I tested the latter with two minimal external bytecode clients, using only the installed public package:

```ocaml
let () = print_int Cabol_karda.Fc05_cps.max_rows
```

```ocaml
let () = print_endline Cabol_karda.Smoke.language_id
```

For each client, baseline compilation, baseline link and baseline execution exit 0. The same source compiled, linked and run against the candidate also exits 0. Output is respectively `8` and `karda` on both sides. However, linking the unchanged baseline `client.cmo` with the candidate installed `cabol_karda.cma` exits 2 in both cases, explicitly reporting:

```text
make inconsistent assumptions over interface "Cabol_karda__Fc05_cps"
make inconsistent assumptions over interface "Cabol_karda__Smoke"
```

Each line belongs to its separate stale-client failure. This is concrete evidence that consumers recording either old interface require recompilation to link this candidate. It is not an inferred concern from a hash count. The positive rebuilt controls distinguish that boundary from a source-level type/signature regression.

Required decision: explicitly accept, or require removal of, exactly the two original-base → candidate CRC transitions above and their demonstrated compiled-consumer rebuild requirement. Under the root breaking-change rule and this task's approval boundary, acceptance requires a separate recorded approval. `K-ARTIFACT-TEST-01` approves only the six test/golden values and supplies no such approval. This review does not grant API permission, relax an API oracle, or authorize any unknown CRC. No 34/34 CMI-stability claim is valid for this baseline.

The two client probes establish a bytecode link boundary for consumers of these two units. They do not test every external client, native-link scenario or already linked executable. Equal inferred text does not prove serialized CMI identity or establish why the compiler produced different self CRCs; no unverified CRC root cause is asserted.

Commands, outcomes and qualification limits

Independent reproducible evidence lives in `/private/tmp/cabol-completion-20260908/karda-final-independent-astra-review/`. Scripts preserve exact argv/cwd and detailed logs where processes run.

| Exact review command | Outcome |
| --- | --- |
| `python3 /private/tmp/cabol-completion-20260908/karda-final-independent-astra-review/verify.py` | exit 0; patch scope, 567 preserved hashes, original evidence assertions, raw logs, goldens, strict map decoding, installed source/CMI provenance pass |
| `python3 /private/tmp/cabol-completion-20260908/karda-final-independent-astra-review/client-boundary.py` | exit 0; 18 sequential subprocess checks, including two expected stale-client exit-2 failures; four complete inferred interfaces reproduced |
| `python3 /private/tmp/cabol-completion-20260908/karda-final-independent-astra-review/copied-controls.py` | exit 0; baseline and candidate each reproduce all 21 generated files |
| `git apply --reverse --check /private/tmp/cabol-completion-20260908/KARDA-FINAL-ARTIFACT-PROPOSAL.patch` | exit 0; read-only |
| `git diff --check d87afcd8a..c74fed19d` | exit 0 |
| `git status --porcelain` / `git rev-parse HEAD` | empty / exact `c74fed19dcd48ad145ebf5783a1280f3206d5692` |

All external compile/link/run controls used `timeout --kill-after=5s 120s`, sequentially. Fresh object-info reads used 10-second subprocess limits. No Dune work was needed. OCaml 5.3.0 and the existing Nix tools were used. The first bytecode setup lacked the installed common-stub lookup path; it failed before a valid link control. Adding the matching installation's `lib/stublibs` to `CAML_LD_LIBRARY_PATH` resolved it. That initial setup failure remains under `setup-failed-*`. Existing duplicate-Digestif findlib warnings are preserved. An initial reviewer parser included alias placeholders in a concrete-CRC dictionary; correcting that comparison to match the snapshot's concrete-CRC domain completed verification. Neither setup issue required a product or test edit.

Checked historical gate-log hashes against `karda-final-artifacts/karda-final-gates-results.json`: baseline install exit 0, candidate install exit 0, and prior full `make test-karda` at `d87afcd8a` exit 2 are preserved accurately. Those historical results do not qualify `c74fed19d`. Per the task handoff, the writer owns focused tests and the full gate is queued. This review neither substitutes for that gate nor claims its outcome. The next required qualification evidence is full Karda GREEN at the applied candidate, including the public wrappers, plus the separate exact compiled-boundary decision.

No conclusion here qualifies final four-lane D123, published artifacts/maps, PREP_CEK, Wave 6, programme completion or a push. Approval of this narrow test patch remains valid independently of those outstanding gates.
