**REQUEST_CHANGES — independent bounded source/test review of private qualification commit 968c5a038.**

Review date: 2026-09-08. Reviewer: gpt-6-astra, xhigh. Exact reviewed range: `f7c6e047e6c42c86daef2795158a3109ce7a8f8e..968c5a0381308788054a86ff36412b54d7f73fbc`. Reviewed commit tree: `f37079097b2f43bd933fad1695fd61f823044fc2`. Source repository: `/Users/angerman/Projects/zw3rk/cabol-family-qualification-20260908`.

The private typed core is a useful bounded implementation. The exact-source selected native test has recorded GREEN evidence. Three concrete controls still need repair: generation-to-process binding, numeric-overflow rejection at the strict JSON boundary, and truthful handling of finalization failure after publication. The later preview, private checker adapter, 53-source join, full40 orchestration, and acceptance projection are unfinished at this pin. This review does not treat their absence as an undisclosed implementation claim.

This is source/test review. It grants no per-route artifact acceptance, map approval, reviewer signature, census promotion, generated-document projection, full40 execution slot, Wave 6 change, PREP_CEK qualification, provider exception, or push permission.

**1. Authority, isolation, and review method**

Read the controller root `CLAUDE.md`, including the Astra-only provider override and serialized heavy-test scheduling. Read the supplied implementation `HANDOFF.md` and the complete `FINAL-FAMILY-QUALIFICATION-PRODUCER-ARCHITECTURE-ASTRA-REVIEW.md`, including F1–F4. The architecture repair is already authorized; this review imposes no new architecture permission wait. The root agent supplied and independently checked later run-2 evidence during this review.

The Git inventory contained no applicable `CONTEXT.md` along the root, `test/family`, `scripts/test/family`, or inspected family driver/evidence paths. Root `AGENTS.md` is the adapter described by the task rules. No extra agent was spawned. No network, provider dispatch, Dune, installation, compiler/evaluator execution, native test execution, full40 run, or tracked write was performed by this reviewer.

All implementation reads used `git diff`, `git show`, and copied bytes from the exact commit. Copies are retained under `/private/tmp/cabol-completion-20260908/review-private968-source/`. Later author edits and preview files were excluded. The scoped diff changes 12 files, adding 1,020 lines and removing 26. It changes no frontend source, installed family interface, accepted evidence file, SPEC policy bytes, or frozen R3 block.

Read the pinned private core, execution and writer implementations/interfaces, native test additions, seam changes, Python checker/tests, and Make/Dune wiring. Read the relevant pinned runner, D1/D2 getters, R2/R3/R4/R5 implementation, strict JSON helper, manifest, and machine inventory. Static checks used `python3 -B -` heredocs with `signal.alarm(30)` for the actual logic/provenance checks. Source-copy preparation was local Git/file I/O. A first dependency-copy command named a nonexistent wrapped driver file, exited nonzero, and was corrected to the actual `driver_d1.mli`/`driver_d2.mli` files; no build was involved.

**2. Concrete source defects**

**R1 — High: process A/B can be relabeled without binding each capture to its actual accepted generation.**

Location: `test/family/qualification_execution.mli:5`; `qualification_execution.ml:89`, `:119`, `:143`, `:191`, and `:199`; `test_live_d123_composition.ml:410`.

`capture` takes the accepted R5 pair, two D2 snapshots, two frozen retained directories, compiler-before hashes, and job counts as separate arguments. Its inner `generation` checks terminal statuses, route ID, logical source path, artifact bytes, diagnostic bytes, retained input/context, tool hash, and actual outcome. It then writes the generation label obtained from the selected R5 member. It never establishes that the supplied snapshot and retained directory were produced for that member. The output roots are also copied from the separately supplied pair.

Consequently, with the real successful pair used by the selected test, replacing B's snapshot and retained record with A's values has no generation-specific rejection in this code. R5 explicitly requires matching artifact facts, logical file paths, vector semantics, and R4 facts apart from generation (`src/family_evidence/cabol_family_evidence.ml:3355`, `:3495`). Those are the properties that `generation` compares. The same retained directory is accepted twice; there is no distinct-execution check. The resulting JSON would label A's process records as B while retaining the genuine pair roots. Swapping A/B provenance has the same missing association. Checking those roots again in `Bundle.add` cannot recover an association that was never captured.

This is a source-level counterexample, not a claimed native reproduction. No native slot was granted to this reviewer. The inspected D2 snapshot interface has no generation getter, and D1 exposes paths/profile facts rather than retained source bytes, so another getter comparison cannot by itself close this gap.

Required repair: retain one opaque private generation record at the live owner boundary, while the accepted member, snapshot, retained files, source identities, actual compiler hashes and actual jobs are available together. The callback already runs while `bundle` exists. Bind that record to the exact accepted member/generation/root and later require the two records to match `R5.first` and `R5.second` respectively. Preserve their distinct live invocation identities. Do this privately; no installed API or hash-domain change is needed.

Required paired controls: real distinct A/B succeeds; reuse A for B, swap A/B, substitute a same-route record from another successful pair, and change the associated source/profile/tool/job capture fail before completed output. Existing wrong-publication-member tests exercise the typed core and do not test this process substitution.

**R2 — Medium: strict JSON still accepts nonfinite results from overflowing JSON numbers.**

Location: `scripts/test/family/check_family_contract_coverage.py:44`; paired tests at `scripts/test/family/test_qualification_join.py:94`.

The new `parse_constant` callback rejects the nonstandard tokens `NaN`, `Infinity`, and `-Infinity`. It does not handle Python's float conversion of valid JSON numeric syntax. Direct execution of the exact pinned `loads_strict_json` function, extracted with Python AST and supplied only `json` plus its `fail` dependency, produced:

| Input | Pinned result |
|---|---|
| `{"x":1.25}` | Accepted finite value |
| `{"x":NaN}` | Rejected `REVIEW-NONFINITE:NaN` |
| `{"x":Infinity}` / `{"x":-Infinity}` | Rejected |
| `{"x":1e999}` | **Accepted `{'x': inf}`** |
| `{"x":-1e999}` | **Accepted `{'x': -inf}`** |
| `[{"x":1,"\u0078":2}]` | Rejected duplicate decoded key |
| Nested duplicate root key | Rejected |

Required repair: reject nonfinite conversion results as well as named constants, while preserving finite numeric values and recursive decoded-key duplicate rejection. Add positive finite-number and negative positive/negative overflow cases, including nesting in arrays. This changes the private parsing boundary only; it does not authorize a new evidence or hash domain.

**R3 — Medium: failed parent sync leaves a visible completed bundle that `abort` cannot clean or mark incomplete.**

Location: `test/family/qualification_candidate_bundle.ml:149`–`:160`, with `abort` at `:114`.

`finish` writes `completion.json`, syncs the staging directory, renames it to the destination, sets `closed = true`, and only then syncs the parent. If that final sync fails, it raises `Rejected "candidate visible but parent sync uncertain: ..."`. The destination still contains the normal completion manifest. A caller's `Fun.protect` cleanup invokes `abort`, but `abort` does nothing once `closed` is true. No incomplete state is recorded in the visible bundle.

The architecture contract distinguishes completed output from failed finalization and requires incomplete residue to remain explicitly incomplete. The current exception is candid about the sync uncertainty, but its filesystem result is still indistinguishable from the successful completed bundle. This does not create accepted evidence; it violates the completed-candidate failure boundary.

Required repair: define and implement one truthful outcome for this state. An explicit successful published-but-durability-uncertain result with retained provenance, or explicit incomplete-failure handling, can satisfy a reviewed private output contract. Do not erase valid retained evidence merely to hide the uncertainty. Ensure that caller cleanup and the visible state agree with the reported outcome.

Required paired controls: successful finalization; a controlled parent-sync failure after rename; and late failures after candidate/provenance writes. Test actual filesystem residue and pre-existing sentinel preservation with a bounded private writer seam or fault injection. These controls do not require an independently scheduled full40 compiler run. The current native test rejects incomplete route sets before `candidate.json` is written, so it cannot cover this branch.

**3. Implemented controls that the pin does establish**

- The core derives its two accepted inputs from `R5.Reproducible.first` and `.second`. Each D3 handle is revalidated against its own member and checked against its captured receipt bytes. Core capture checks the manifest route against the supplied census, public registry/profile identity, compile operation, selected source hash and accepted source bytes.
- The public L4 object contains exactly the original five fields. It is parsed through the existing public parser, and the additional root helper is used after the independent private checks. The public schema and installed `.mli` remain unchanged. The private provenance marker is separate.
- R2 source/invalid-source/artifact/map/fingerprint/optional-blueprint payloads and publication receipt bytes are copied into private payloads. The invalid diagnostic comes from accepted R2. R3 observations and R4 states, reasons, exact payloads and lengths are retained; unavailable/uncosted states are not fabricated as measured success.
- One private canonical encoder sorts object keys recursively, rejects duplicate keys and unsupported JSON values, and emits one trailing LF. Candidate route rows and vectors have fixed ordering; generations are explicitly A then B. Runtime directories appear in provenance rather than the typed canonical route row.
- The execution layer freezes retained file bytes and rejects subsequent changes, checks exact vector file sets and observation field names, checks evaluator before/after/current executable hashes, and preserves raw stdout/stderr/observation files. Compiler observations carry actual snapshot argv/status/streams and artifact comparisons. These useful checks remain subject to R1's association gap.
- The writer uses a canonical permitted temporary parent, rejects repository/publication ancestry and existing destination entries, requires an owner-held 0700 parent, creates exclusive 0700 staging and 0600 regular files, and uses no-replace publication. Route additions must match the core's route/profile/roots and be unique. Finalization requires exactly the expected 40 route keys. Ordinary abort removes only recorded exporter-owned files and reports cleanup residue.
- The checker adds the manifest-owned route-to-selected-source join for overlay/ledger comparison, rejects duplicate review keys even when an earlier row has no L4 facts, checks both join directions, and rejects L4 facts on unselected sources. FC01's known public names now resolve to the frozen vesting ABI names within `derive_level`. The final completeness predicate requires 40 exact distinct declared routes and L4 for every row; it no longer accepts an empty result vacuously.

The seam's existing `contains_unit` and terminal exit classification predate this range. The new exporter mirrors that behavior. This bounded review does not reopen evaluator semantics or infer that all nonzero exits were independently reclassified as validator rejection.

**4. Required completion work, acknowledged as unfinished at 968**

These are final-composition gates, not additional undisclosed defects attributed to unfinished preview files:

1. **One resolver through promotion.** `publication_source_bindings` is used by ledger/overlay checking, but `promotion_rows` still calls the older independent `evidence_for` selector and keys machine/review rows by the machine `variant` (`check_family_contract_coverage.py:1928`). Reuse the validated selected path/stem binding there. Validate exact machine key/path ownership, not an arbitrary row's variant or first-match preference. The new FC01 test calls `derive_level` directly (`test_qualification_join.py:120`); required claim/port/refund positives and wrong-action/missing/duplicate controls through promotion remain to be added.
2. **Closed private envelope and checker adapter.** Core output is private and public-schema validation is present, but the complete private input/provenance/checker schemas and acceptance-gated projection adapter are absent. `Bundle.start` still accepts arbitrary JSON `inputs` and `provenance`; the selected test passes empty objects. The final producer must require the exact commit/tree/exporter/closure/config/census/frozen-law/policy identities and byte bindings, reject missing/unknown/duplicate fields, and prevent a marker alone from becoming qualifying L4 provenance. Do not feed the enriched checker object back through the closed public parser.
3. **53-source machine observation join.** R2/R3 alone do not supply the emitter's full generic/checker inventory. The installed pretty-UPLC bytes must be joined to separately captured machine observations using the unchanged emitter artifact digest/length and policy/vector/adapter/source bindings. Preserve mismatches and both evaluator streams where required. Compute C32 execution roots with the checker-owned functions. No hash normalization, root substitution, synthetic emitter revival, or fake accepted rows.
4. **Full40 live ownership and output.** The new export path is attached only to the selected native test. The existing forty-route owner does not yet retain and export every real accepted pair/publication/execution handle through this writer. Add the final owner integration, strict final validation, complete producing provenance, stable retained evidence references, and actual successful output tests. No full40 candidate has been produced by this pin.
5. **Filesystem and determinism coverage.** Same-input core and process captures are checked, but successful complete bundle finalization and two permitted destination exports are not exercised. Add same-input byte-identical candidate output, changed-bound-input rejection, exact final file manifests, missing/unknown private provenance, existing directory/symlink/user-publication/checkout destinations, early and late failures, and cleanup failure controls. Keep test-only seams visibly isolated from real qualification and acceptance.
6. **F3 preview and separate acceptance.** The author is implementing the authorized pure UNACCEPTED preview separately. Freeze exact candidate document/SPEC bytes before final policy roots, preserve the R3 block and hash scope, and include derived implementation/cell declaration fields plus the exact generated-document delta in the later packet. A post-acceptance projector must consume explicit acceptance of the candidate/provenance hashes and the exact 40 route/source/root set. Source or test approval cannot stand in for artifact acceptance. Idempotent scratch projection and the separate execution/projection tree identities remain required.

Independently recomputed inventory at the pin: 40 routes, 40 selected source-review keys, 28 declared/source-key aliases, and eight dispatch selections. The manifest contains 153 total source rows; 52 distinct paths are implementation-bound. The machine file contains 53 source records. Its one measured but unbound path is `examples/family/contracts/FC06-htlc-hashlock/cardalog/claim.clog`; all 52 bound paths appear in the machine inventory. Preserve that measurement without attaching route-publication facts to it. “40 routes / 53 machine sources” must not be rewritten as 53 selected sources or 53 manifest bindings.

**5. Evidence and exact proof limits**

Read-only commands included:

```text
git diff --stat f7c6e047e6c42c86daef2795158a3109ce7a8f8e..968c5a0381308788054a86ff36412b54d7f73fbc
git diff f7c6e047e6c42c86daef2795158a3109ce7a8f8e..968c5a0381308788054a86ff36412b54d7f73fbc -- <reviewed paths>
git ls-tree -r --name-only 968c5a0381308788054a86ff36412b54d7f73fbc
git show 968c5a0381308788054a86ff36412b54d7f73fbc:<path>
git rev-parse 968c5a0381308788054a86ff36412b54d7f73fbc^{tree}
python3 -B -  [bounded AST/JSON, inventory, and hash-comparison heredocs]
```

The bounded logic check exited 0 and independently reproduced R2 plus the finite/duplicate positive and negative controls. Inventory/hash checks exited 0. They created only review files in the permitted temporary directory. No accepted reviewer rows were manufactured by this review.

The author/controller recorded the following exact selected run; **this reviewer did not execute it**:

```text
timeout --kill-after=10s 120s /private/tmp/cabol-completion-20260908/family-qualification-implementation/native-execution/test_private_execution.exe -runner sequential -only-test 'live-d123-composition:32:private candidate exports exact accepted pair'
```

Recorded cwd: `/Users/angerman/Projects/zw3rk/cabol-four-language-final-20260908`. Recorded compiler closure: source commit `f7c6e047e6c42c86daef2795158a3109ce7a8f8e`, tree `84cf97a513a573659c9984374b7222fec62e70e6`. The fail-only Dune sentinel was recorded in run preflight. `run-2-result.json` reports exit 0, elapsed `76.20103562483564` seconds. Stdout says `Ran: 33 tests in: 75.49 seconds. OK: Cases: 33 Skip: 32` — one selected case passed. The selected case uses real Karda FC00 A/B, not all40.

Independently compared every one of the 11 `build-4.json` source hashes against both pinned Git bytes and native-execution copied files: all match. Independently hashed the current native executable and matched the run-2 recorded hash: `f6a8e3713e2935230b7774c801a69908e66a0624eb70e3db2095e4336a49c144`. `build-4.json` records a successful bounded copied `ocamlfind ocamlopt` compile (exit 0, `2.96369787491858` seconds). This establishes source/copy/binary/log agreement, not an independent rebuild or runtime execution. Earlier run-1 GREEN predates the final strengthening and is not cited as exact968 execution.

The handoff reports seven new Python tests GREEN and six existing targeted cases with three passes and three `EVIDENCE-STALE` errors reproduced on f7. This reviewer did not rerun those suites or refresh the evidence. The three stale results are not claimed as new regressions or green full-checker evidence.

Independently checked equality from base to pin for 14 protected files: the evidence implementation and public interface, four tracked census/evidence/review/overlay JSON files, and all eight active SPEC files. Full `src/family_evidence/cabol_family_evidence.ml` SHA256 is `48c9102bfea1556b8ee909c33721f51a07991b7695def2843164a21c912b10cd`; its unchanged bytes include the frozen R3 block. No policy-hash scope change or accepted metadata projection occurred in this range.

Review evidence files are retained under `review-private968-source/`:

| File | SHA256 |
|---|---|
| `SOURCE-HASHES.json` | `fff627e1c44041bb6b4f7c2c8dc219b57ef3b462dec4efd9c0b76e61a74aa410` |
| `STATIC-REVIEW-EVIDENCE.json` | `87072a0c975e8c5e090b33fb73a182265cd0dc07332d053eed1dbfbbd64d393b` |
| `PROVENANCE-REVIEW-EVIDENCE.json` | `f4fd9d8de32970fbac7e947bd7d75745234b49e47a168b670de5733fceb41f0d` |

The provenance evidence file records the full 11-source comparison, 14 protected-file hashes, and hashes of all five relevant build/run record files. The source evidence file records byte lengths and Git blob IDs in addition to the SHA256 values below.

**6. Exact changed-file identities**

| Pinned path | SHA256 |
|---|---|
| `Makefile` | `49e0412c77ef74aeb846c1d6b1902b1e16bedaeaa4717306ce75ae302bfecde2` |
| `scripts/test/family/check_family_contract_coverage.py` | `66d98f08836acc9fc5eecd40c649748104047e1e77822f341eff041c18ae8e80` |
| `scripts/test/family/test_qualification_join.py` | `f13fa2e20622d42bc23a9f586e8b9d57fff06e4e32127693b9461d46a27bf9a1` |
| `test/family/dune` | `8aae5bd9615bcfbaf1961d62272c9dd5f8dad595c9a718c30e60c9fdb67c5ddf` |
| `test/family/live_d123_composition_seam.ml` | `9b8987d8defe34f81f688461a26656562aa22a2b7ad17af4a244f8bfdcf3ca98` |
| `test/family/qualification_candidate_bundle.ml` | `d8a5429ce09c5378ebf04e445ce55fa6fc7156cfe5695fbf1933cf39213ffe8b` |
| `test/family/qualification_candidate_bundle.mli` | `daf05380d2fefcb582d7e2ff6ed1e69a7473c6b9bb81452fd61a86b52f868e6f` |
| `test/family/qualification_candidate_core.ml` | `63ca9d009f7df31d06f3290e663336185601f64d049ab7d13b92efd87fb880c7` |
| `test/family/qualification_candidate_core.mli` | `66371c32c2fff17afdbda1c8c820e5232f8d3e47574e38b0bb5bf4621b62b2a3` |
| `test/family/qualification_execution.ml` | `7b7b04825dcebb8a985c53f3b05bba3851ac6a0f503ad4fef36ac8af63a107e4` |
| `test/family/qualification_execution.mli` | `2270739d12fd5633fca548f88ce4df533b1cc0cf4da671063234f8db0792a040` |
| `test/family/test_live_d123_composition.ml` | `467c27279603f86e442eca35665545a0627c52cf70e9bb27ac1a80419404d959` |

**Decision: REQUEST_CHANGES for R1–R3.** Repair these private controls with paired tests, finish the acknowledged authorized composition work, and obtain a review of the resulting exact source before controller-scheduled full40 production. The smallest immediate runtime work is a bounded generation-substitution control and private writer fault-injection slice under controller scheduling; the strict-number repair can use the existing lightweight Python seam. Neither source GREEN nor a completed UNACCEPTED bundle grants artifact acceptance or tracked projection.
