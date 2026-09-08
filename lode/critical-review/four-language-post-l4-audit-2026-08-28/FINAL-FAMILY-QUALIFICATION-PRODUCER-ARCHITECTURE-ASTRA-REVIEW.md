**REQUEST_CHANGES — independent architecture review of the bounded family qualification producer/checker design**

Review date: 2026-09-08. Review target: `/Users/angerman/Projects/zw3rk/cabol-four-language-final-20260908`, commit `f7c6e047e6c42c86daef2795158a3109ce7a8f8e`, tree `84cf97a513a573659c9984374b7222fec62e70e6`.

This is a design review, not source implementation approval, per-route artifact acceptance, a reviewer signature, or a qualification result. The bounded repair is needed. Existing accepted getters support its core export path without an installed API change. The proposed design is not yet a sufficient implementation contract for final 40-route acceptance: it misses an FC01 ABI naming defect and the full acceptance-projection boundary, and it leaves the public/private L4 schema adaptation unspecified.

No tracked files were changed by this review. No Dune, compiler run, heavyweight gate, provider dispatch, nested agent, synthetic override, or push was used. The controller's running final D123 gate was not interrupted or treated as finished. The user's report of individually green frontend source/tests is an input to this review, not an artifact approval inferred by this reviewer.

**1. Scope, authority, and verified inputs**

Read root `CLAUDE.md` and its `AGENTS.md` adapter. Checked the applicable root, `test/family`, `scripts/test/family`, `src/family_driver`, `src/family_evidence`, and family example paths for `CONTEXT.md`; none was present along those paths. The Astra-only campaign override, controller ownership boundary, serialized heavy-gate scheduling, and separate source/artifact approval rules apply.

Read the supplied `DESIGN-FOR-INDEPENDENT-REVIEW.md`, `route-review-mapping.json`, `MANIFEST.json`, `existing-json-guard-results.json`, and `tracked-artifact-inventory.json`. All four files listed in the preparation manifest match its byte lengths and SHA256 values. The preparation head is `33e070788278e87b6b47f7fd66416b512d15ea4b`; it must not be relabeled as final-head provenance. A scoped Git comparison found no changes from that head to `f7c6e047` in the reviewed family exporter/checker/driver/evidence/example paths. The intervening changes are in the Karda test lane. Independently recomputed source hashes for every selected route still match the preparation mapping.

Reviewed the actual named producer, seam, test, disabled emitter, and checker sources. Also read the relevant public evidence/driver interfaces, L4 schema implementation, private route runner, strict JSON helpers/tests, checker tests, frozen authority validation, and Make targets. This was not a whole-repository or security review.

Verified inventories:

| Item | Result |
|---|---|
| Declared implementations | 40 |
| Distinct selected source-review keys | 40 |
| Declared route key differs from selected source-review key | 28 |
| Selected routes lacking a legacy review entry | 11 |
| Selected routes with a legacy review entry | 29 |
| Historical accepted ledger entries, including other sources | 36 |
| Historical entries containing all three semantic review roots | 0 |
| Machine source records | 53 |
| Mapping source SHA256/domain-root mismatches at reviewed HEAD | 0 |
| Frozen authority | 77 semantic cases, 54 ABI cases |
| Current manifest declarations | 40 L0 implementations, 32 L0 cells |

The existing helper results are useful JSON characterizations. They do not prove a real producer exists, that publication occurred, or that any candidate was accepted. The larger artifact inventory is an inventory, not permission to refresh those files.

**2. Findings that must change the design**

**F1 — High: the route-review join alone cannot qualify the 12 FC01 routes.**

`promotion_rows` passes the declared variant to `derive_level` (`scripts/test/family/check_family_contract_coverage.py:1930`). `derive_level` then calls `required_abi_ids(declared_variant)` at line 2084. FC01 declares `claim`, `port`, and `refund`; the frozen ABI cases are named `vesting-claim` and `vesting-refund`. Both the machine emitter (`test/family/emit_cell_evidence.ml:190`) and the checker's loader already use that canonical ABI naming.

A read-only comparison found this mismatch for every FC01 route in all four languages. All 12 recorded ABI ID sets match the frozen canonical names and differ from the names that promotion currently demands. Once earlier review gates pass, the current promotion code will still return `L2 / abi case set incomplete`. The existing L0 state hides this defect.

Required change: retain the declared route key for route authority and overlay lookup, and resolve the ABI variant through the existing `abi_variant_for_stem`/semantic mapping. Do not rename frozen cases, duplicate cases, or pass `vesting-claim` as a fabricated public route. Add paired FC01 claim/port/refund tests through the promotion path, including a wrong-action ABI mutation. Tests must establish the positive result as well as continued rejection of missing, duplicated, and wrong-route cases.

**F2 — High: the design needs an explicit private adapter between two incompatible L4 shapes.**

The installed `L4_facts_v1.of_json` accepts exactly `schema`, `publication_input_root`, `reproducibility_root`, `diagnostic`, and `route_enrolled` (`src/family_evidence/cabol_family_evidence.ml:3629`). It rejects extra fields. The Python checker requires an additional `publication_provenance = exact_public_route_v1` field (`scripts/test/family/check_family_contract_coverage.py:2008`). Passing the final checker object directly through the public parser cannot work.

Required change: define a private candidate envelope containing the unchanged public five-field L4 core and a separate provenance marker/binding. Validate the core through the existing public schema. A private projection adapter can produce the checker's existing enriched object by adding its marker after the real provenance checks and separate acceptance. It must not send that enriched object back to the closed public parser. Keep the installed schema and `.mli` unchanged. Define and test the exact allowed fields of both private shapes, including recursive duplicate-key rejection.

Also, `L4_facts_v1.accepts_publication` checks only the two root equalities (`cabol_family_evidence.ml:3683`). It does not establish that the supplied publication is a member of the R5 pair, validate the diagnostic against R2, prove enrollment, or prove that D3 published anything. The private constructor must obtain all of those facts from the actual pair and validated publication handles; this helper is only an additional check.

**F3 — High: the proposed post-acceptance delta omits required census metadata and an input-digest dependency.**

Projecting `cell_evidence.json`, `cell_review.json`, and `l4_facts_overlay.json` is insufficient. `check_declared_levels` checks both level and first-gate fields of all implementations and cells (`check_family_contract_coverage.py:1419`). The current manifest still declares 40 L0 implementations and 32 L0 cells. After real accepted promotion, leaving those declarations unchanged makes audit fail. `generate()` does not update them (`:2323`).

Required change: put an exact proposed delta to `test/family/family_contract_coverage.json` on the later acceptance packet, limited to the derived declaration fields unless another change is separately approved. Compute them from accepted evidence, including the minimum over each cell's implementations. Do not hardcode 40 L4 declarations or silently broaden the current tracked-metadata permission. This review authorizes no such write.

There is a further dependency: the emitter's `policy_root` hashes the whole `SPEC.md` (`emit_cell_evidence.ml:505`), including the generated block that `generate()` rewrites. Updating the generated qualification text therefore changes a policy-root input. The checker currently compares recorded review/evidence policy roots with each other; it does not independently rehash SPEC for that comparison. A passing checker alone would not demonstrate that the accepted policy input still matches the final SPEC bytes.

Required decision before final artifact acceptance: specify how generated documents reach a stable byte boundary before the final roots are accepted, or explicitly retain and identify the exact policy snapshot to which acceptance applies. Do not silently change the existing hash to cover only manual text or substitute a C32 policy root. A new policy-hash scope is a separate reviewed decision. Do not use temporary fake accepted rows to make generation appear successful. If current generator sequencing cannot prepare stable candidate document bytes without that shortcut, stop the projection slice and present the bounded follow-up design.

The generated-write inventory is 20 `DOCS` entries plus the primary coverage report, thus 21 Markdown files, plus the R3 generated block in `src/family_evidence/cabol_family_evidence.ml`. Require the R3 block to remain byte-identical absent separately approved frozen-law changes.

**F4 — Medium: the final-completeness guard must require the exact route set, including in the empty default state.**

`completeness()` uses `all(level == "L4" for level in counts)` at `check_family_contract_coverage.py:2154`. This predicate is true for an empty dictionary. The earlier audit normally catches inconsistent declarations in the current tree, but an absent-evidence manifest honestly declaring L0/census-only can produce no promotion rows. The final predicate itself does not fail closed for that state.

Required change: require exactly the validated 40 declared route keys, no duplicate rows, and an L4 result for each. Preserve the honest empty-overlay/no-review default; it must not become completion. Add paired missing-evidence/empty-result versus exact-complete-set tests. This is a local completion-boundary repair, not permission to weaken the default L0/L2/L3 caps.

**3. Smallest viable implementation slice**

The core exporter can remain entirely private. A new small module under `test/family`, its focused tests, and the existing executable's Dune module list are enough for the typed export portion. A private checker resolver/adapter and additive Python tests cover the join and F1/F4. The disabled synthetic emitter should remain disabled and should not be used as the new producer.

Use the existing forty-route walk as the producer's execution owner. `publish_one` already returns the accepted route bundle, successful D3 publication handle, and retained observations after `D3.validate_against` (`test_live_d123_composition.ml:366`). The current `run_generation` discards the handle and observations and returns only the bundle; the R5 branch then keeps only three roots (`:606`). Preserve those existing private values, plus the private retention locator/snapshot provenance, through an export callback after `R5.seal`. This is a private harness change, not a new frontend or installed evidence API.

A useful private call shape is conceptually:

```
export_route_candidate(
  validated_manifest_route,
  actual_R5_value,
  validated_D3_publication_A,
  validated_D3_publication_B,
  retained_execution_provenance,
  exclusive_candidate_staging)
```

The implementation should derive the A/B publication inputs from `R5.Reproducible.first` and `.second`, so independently supplied bundles cannot drift from the pair. No argument should accept a caller-provided publication root as evidence. The call serializes observed facts; it does not run a compiler, run an evaluator, reseal fabricated captures, select an arbitrary authority, or write acceptance.

For memory use, each completed route can be serialized into an exporter-owned private staging directory while its actual pair is available. Expose a completed candidate only after the exact forty-route batch and all provenance checks succeed. This avoids retaining every large bundle in memory and avoids presenting a successful subset as final evidence.

The current unmodified running gate cannot retroactively yield its OCaml accepted values to a new exporter after they have been discarded. Its roots and retained diagnostic files remain useful review evidence. They are not a typed replay mechanism. After the producer is implemented and reviewed, the controller must schedule the necessary instrumented run, or present a separately reviewed full replay design. Do not evade that decision by deserializing root strings into nominal values or by reusing the synthetic emitter.

**4. Getter and hashing contract**

| Candidate fact | Existing authority/getter | Required check |
|---|---|---|
| Pair members and R5 root | `Reproducibility_r5.Reproducible.first`, `.second`, `.sha256` | Use this exact successfully sealed pair; retain A/B execution provenance. |
| Publication-input root | `Publication_input_d3.Accepted.fact_root` | Choose A explicitly; keep B's root in the candidate/provenance. Do not use D3 content/receipt hashes in this field. |
| Route identity/enrollment | R2 accepted authority, `Route_authority.identity`, identity getters and public registry | Exact declared policy/language/variant, profile, operation, purpose, and profile hash match. Enrollment is observed, not a literal default `true`. |
| Positive/invalid sources and artifact bytes | `Artifact_receipt_r2.Accepted` and `File_fact` getters | Match the selected manifest source bytes and exact staged logical path; retain both repository and staging identities. |
| Located invalid diagnostic | `Accepted.invalid_source`, `Invalid_source.diagnostic_code`, `.diagnostic_span`, `Family_diagnostic_v1.make/to_json` | Derive from accepted R2; match retained actual stderr and D3 validation. |
| Semantic and ABI observations | `Accepted.retained_vectors`, `Complete_set.vectors`, `Vector` and `Exact_bytes` getters | Exact frozen ID/input/context sets; actual outcome remains distinct from expectation. |
| Cost and serialization | `Publication_input_d3.Accepted.r4_facts` and R4 getters | Preserve uncosted/unavailable/observed states, reasons, lengths, and bytes. No inferred ExUnits or unavailable-to-success conversion. |
| Real publication | `Driver_d3.Publication` getters and `validate_against` | Revalidate each publication against its own pair member; retain receipt/content hashes and durability outcome accurately. |
| Source-review and execution roots | Existing emitter digest convention; checker `source_digest`, `current_semantic_root`, `execution_results_root` | Preserve each domain's exact bytes and encoding. Raw SHA256, emitter roots, C32 roots, R2 roots, D3 roots, and R5 roots are different types of fact. |

These getters are sufficient for the accepted core. They do not supply the Git commit/tree, compiler executable hashes, external process stdout/stderr, or the binary hash behind a tool name/version. Obtain those from the existing private closure and live execution capture while available. For a missing private observation, report it as missing or stop the required provenance export. Do not claim that a name/version proves an executable hash. Small private retention additions are sufficient where needed; a public API expansion is not justified by the current evidence.

Do not copy the D3 driver's internal model or its digest construction into a second producer. Use the public accepted getters and canonical receipt bytes. For new canonical JSON output, use one private canonical serializer with a fixed encoding, stable field/key ordering, fixed row ordering, and exactly one trailing LF. The Python stage should call the checker-owned `cjson`/`execution_results_root` rather than reimplement C32 hashing in OCaml.

The emitter's `digest(domain, payload)` uses `domain + 0x1f + payload`; the checker's C32 `digest` uses domain, an eight-byte length, and canonical JSON. They are not interchangeable. If the emitter's existing helper must be reused across private modules, extract that exact helper into a private module with characterization tests; do not introduce a new hash meaning. No new cryptography is needed.

`emit_cell_evidence.ml` supplies 53 source measurements, generic vector results, and parser/checker probes. The accepted D3 sets cover 40 routes and 568 frozen vector observations per generation; they do not contain the emitter's generic twelve-vector suite or all its checker probes. Therefore the minimal core exporter must not claim it can synthesize a complete replacement `cell_evidence.json` from R2/R3 alone.

A complete review candidate may join a separately captured, unaccepted 53-source machine observation file. Validate its source, policy/vector/adapter identities and artifact binding against the actual installed D123 artifact for every selected route. Compute the existing emitter-domain artifact digest over the exact R2 pretty-UPLC bytes, compare length/digest, and retain enough emitter bytes/provenance to support any claimed byte-for-byte comparison. The current emitter JSON alone does not contain the UPLC bytes. If library output and installed output differ, preserve the mismatch; do not trim, normalize, overwrite a digest, or borrow observations from the other artifact. Resolving that mismatch is a separate concrete repair/decision.

Derive candidate semantic/ABI execution rows from actual retained observations, split using the frozen authority, then call `execution_results_root` in the owning Python code. Translate only actual accept/reject to the required Boolean form. Unsupported, unavailable, execution error, and infrastructure error must not collapse into validator rejection. When joining reference-evaluator and PluC evidence, retain which evaluator observed each result and require the intended agreement; do not silently replace one observation stream with the other.

**5. Manifest-owned route-to-review join**

Validate the manifest's shape, exact route set, source ownership, source roles, and source bytes before converting its rows into keyed dictionaries. Use the existing structural topology validation without creating a recursive call from the resolver back into `promotion_rows`.

Resolve each declared route to its selected compile source from the manifest bindings. Use exactly one action-dispatch source for FC05/FC06. Retain their support sources in provenance and the 53-source measurement inventory, but do not attach route publication facts to those support reviews. Check the resolved result against the private route runner's `Route.compile_source` and accepted public profile identity.

The source-review key is `(policy, language, Path(selected_source_path).stem)`. Require the machine row's key/path to equal that result. Do not infer route authority from an overlay key or let an arbitrary machine `variant` rename the source review. An explicit result record should carry declared route, selected source ID/path/role, source-review key, public route profile, semantic variant, and ABI variant. Keep those terms distinct.

Use this same resolver in promotion and ledger/overlay consistency checking. Overlay keys remain declared route keys. Each overlay row must equal the `l4_facts` on its selected source's accepted review after the private schema adaptation. Validate both directions and reject orphan L4 facts, undeclared overlay keys, repeated review keys, repeated route keys, and conflicting payloads. Detect duplicate review keys even if an earlier duplicate lacks `l4_facts`; do not build the duplicate detector only from rows that contain that field.

The present mapping is one-to-one: 40 declared routes, 40 selected source-review keys. There is no need to duplicate acceptance rows for the 28 aliases. Preserve unrelated historical review entries without adding L4 facts to them. If the ledger is preserved in full, replacing 29 existing selected keys and adding the 11 genuinely absent selected keys would leave 47 total historical/selected entries, not an invented 40-row source ledger. The final overlay still has exactly 40 entries. Any historical pruning would be a separate exact delta.

Do not use first-match, lexicographic fallback, or `exact` evidence-row preference to hide two eligible sources or a missing required source. If a future route legitimately requires several qualifying sources, qualification must require all of them. The current single-source L4 projection must reject such a new shape until a reviewed representation exists. Existing FC05/FC06 support pairs retain their L0–L2 cap and cannot replace dispatch.

**6. Exclusive output, candidate bytes, and provenance contract**

Require an explicit, canonical temporary parent and one new destination leaf. No default tracked destination. Resolve the allowed temporary area and repository/worktree boundaries before writing; a path's spelling as `/tmp` is not sufficient. Reject destination escape, parent/leaf symlinks, linked/special existing entries, existing destination, repository metadata paths, and an existing D3/user publication bundle.

Create only an exporter-owned 0700 directory and exclusive 0600 regular files. Reuse the existing private exclusive-write pattern where practical. Do not reuse `write_json` from `test_live_d123_composition.ml:83`, which opens/truncates a path. Do not call `D3.publish` merely to publish the candidate: D3 owns the compiler publication operation already performed.

Write all files privately, bind them in a completion manifest, and expose a completed candidate only after all required writes, validation, and finalization succeed. On failure, remove only newly created exporter-owned partial output. Leave pre-existing destinations, accepted D3 publications, and separately retained diagnostic evidence unchanged. If cleanup itself fails, return a distinct error and identify the residue as incomplete; never label it a completed candidate. Test the actual filesystem behavior, including a late failure after at least one file has been written.

Canonical candidate payload: an explicitly unaccepted schema/status, the 40 exact route/source bindings, actual root facts, selected review-candidate fields, stable payload-relative evidence references, and digests of the precise stable inputs. It must contain no `accepted` collection, manufactured reviewer, `PASS` verdict, completion verdict, or inferred signature. Root strings in this output describe the accepted typed compiler facts; they do not grant independent artifact acceptance.

Separate provenance manifest: exact producing commit/tree, exporter implementation identity, installed frontend and evaluator executable identities, profile/config/census/frozen-law identities, A/B generation labels and jobs, source/invalid-source bytes and their logical/repository paths, retained command/status/stdout/stderr file manifests, publication receipt/content identities, validation results, and R5 binding. Bind this manifest to the SHA256 of the exact candidate bytes. Call it unsigned provenance unless an actual external signature is later supplied.

Runtime absolute paths and timestamps belong in provenance, not canonical candidate rows. Do not introduce a hash cycle between candidate and provenance: the provenance file can bind the candidate, and the later acceptance record can bind both exact files. Preserve retained files long enough for independent review; a candidate pointing only into a success-cleaned `with_temp` workspace is not reviewable. Either copy exact payloads into the exclusive candidate bundle or retain their separately owned location explicitly.

Two exports from the same accepted inputs to different permitted destinations must yield byte-identical canonical candidate files. They must not reexecute the frontends. A/B order must be defined. Independent generation pairs need valid R5 seals; generation-dependent roots/provenance from unrelated runs need not be byte-identical.

**7. Required additive RED/GREEN tests**

Tests must be added before or with each repair. Existing assertions and frozen vectors stay unchanged. The following are implementation requirements, not tests run or artifact approvals granted by this review.

| Boundary | Positive case | Paired negative/mutation case |
|---|---|---|
| Route-review alias | Real FC00/PasCard `always-accept` → `port` selection; exact-key FC01 selection | Declared-key review substituted for source review, wrong policy/language/stem/path/profile, duplicate/extra/missing route |
| FC01 ABI mapping | Claim/port use six `vesting-claim` cases; refund uses six `vesting-refund` cases through promotion | Wrong-action case set, one missing/duplicate case, fabricated declared-name ABI IDs |
| Dispatch/support roles | All eight current FC05/FC06 dispatch selections and retained support inventories | Missing/duplicate dispatcher, support role promoted as compile source, unselected source carrying L4 facts |
| Exact selection | All 40 current bindings have one selected source and matching machine row | Two eligible sources, duplicate source/review rows, missing required selected source; no first-match fallback |
| Typed pair/publication | Real distinct A/B execution, successful D3 publication and validation, real R5 seal | Copied generation, wrong pair member or route, substituted publication root/handle, modified receipt, stale closure receipt |
| Observations | Actual retained source/artifact/input/context/diagnostic/tool/outcome match | Change each independently, including diagnostic code/span/LF/stdout, tool identity and actual outcome; fail before completed candidate output |
| Machine-to-installed join | Exact source and artifact byte identity with the intended policy/vector/adapter boundary | Different library artifact, stale machine file, wrong policy/vector identity; no normalization or digest replacement |
| L4 adaptation | Public five-field core parses, private enriched projection passes private schema | Provenance missing/wrong, marker alone with no validated provenance, unknown fields, diagnostic/enrollment not bound to the accepted route |
| Strict JSON | Valid nested objects and arrays load | Duplicate top-level `l4_facts`, duplicate nested roots/diagnostic/span fields, duplicates inside arrays, escaped-equivalent keys such as `x` and `\u0078` |
| Exclusive output | Two fresh distinct permitted temporary destinations succeed | Existing file/directory/symlink, tracked destination, user publication destination, path escape; existing sentinel bytes unchanged |
| Failure cleanup | Complete bundle contains exact declared files and completion manifest | Failure before first write, after candidate write, during provenance/finalization; no completed partial candidate, unrelated files unchanged |
| Deterministic serialization | Same accepted inputs exported twice yield identical canonical bytes | Changed bound input cannot reuse the old canonical candidate/provenance binding; paths/times cannot leak into canonical bytes |
| Separate acceptance | Actual externally accepted candidate bytes permit exact projection | No approval, stale candidate/provenance digest, source-only/test-only approval, partial route approval claimed as final40, altered roots, unknown acceptance keys |
| Projection idempotence | Apply the same explicitly approved candidate twice in scratch: identical bytes and row keys | Duplicate new row, second `l4_facts` key, changed candidate with old approval, unapproved file delta |
| Default caps/completeness | Exact validated 40-route set can be complete only after all acceptance predicates pass | Empty/missing evidence, empty results, no independent reviewer, synthetic marker/path, unenrolled route, topology cap; none produces completion |
| Final metadata boundary | Derived declaration fields and generated candidate documents agree with the accepted packet | Stale level/first-gate fields, altered SPEC policy input, changed R3 block or manual block, extra tracked-file write |

Use isolated temporary fixture paths for Python mutations. Some existing checker tests write tracked metadata and restore it; that is unsuitable while the controller uses this clean final tree. Run future affected tests in a dedicated scratch checkout or provide isolated file inputs. Native producer tests can attach to the reviewed live seam; fake/test fixtures must remain visibly test data and must never be projected into the real acceptance ledger.

**8. Gates and concrete decisions**

| Gate | Decision |
|---|---|
| Need for private real-evidence exporter | Confirmed. Hash-only diagnostics cannot fill the acceptance gap. |
| Public getter sufficiency | Sufficient for accepted evidence facts. Keep private closure/process provenance separately; stop if a required observation cannot be obtained without a new public capability. |
| Proposed design as a complete work order | REQUEST_CHANGES for F1–F4 and the explicit contracts above. |
| Implementation boundary | Private family test/harness exporter, private checker resolver/adapter, additive tests, and necessary local Make/Dune wiring. No frontend implementation, installed API/schema/hash-domain change, or synthetic emitter revival. |
| Producer execution | After source/test implementation review, controller schedules one bounded instrumented run. Heavy work remains serialized; preserve intentional per-test D2 jobs and existing timeouts. This reviewer runs none. |
| Candidate status | Always unaccepted. Producing 40 rows and passing tests does not accept them. |
| Artifact acceptance | Separate independent review and supervisor acceptance of the exact candidate, provenance, 40 route bindings, and all required proposed roots. All 40 need this; historical source/test reviews do not substitute. |
| Tracked projection | Separate exact-file packet after candidate review. Include the three evidence files, necessary derived census fields, exact generated-document changes, and before/after hashes. Resolve the SPEC input boundary before signing final roots. |
| Compiler-source versus projection tree | Record the actual execution tree and the later projection tree separately. Allow only an explicitly reviewed metadata delta between them; do not relabel old execution as a build of a new HEAD. |
| Wider work | No change to Wave 6, PREP_CEK, API/test/artifact permissions, broader map/golden obligations, or push authorization. |

The post-review projector must consume an explicit acceptance record that names the candidate/provenance hashes and the exact selected route/source/root set. It may fill only those approved ledger fields. It may not infer acceptance from a review file's existence, from a source commit being approved, from a green test count, or from `exact_public_route_v1` text. Keep any rejected or unreviewed row unaccepted and keep final40 incomplete.

Prepare all final file deltas in scratch. After exact acceptance, project mechanically, audit the derived declarations and join, check generated outputs, require complete census, and perform the controller's other already-required gates. A source fix or changed evidence input discovered during that process invalidates the affected proposal and returns it to review; it must not be hidden inside a metadata refresh.

**9. Verification performed and limits**

Read-only Git commands and results:

```
git status --short
git rev-parse HEAD
git rev-parse 'HEAD^{tree}'
git diff --name-only 33e070788278e87b6b47f7fd66416b512d15ea4b..f7c6e047 -- test/family scripts/test/family src/family_driver src/family_evidence examples/family
```

Initial status was empty. HEAD and tree are recorded at the top. The scoped commit diff was empty. An unscoped name-only comparison identified only the three intervening Karda test files; their contents were outside this bounded producer review. At 04:02:28 UTC, a report readback briefly observed tracked UPLC artifact changes outside the reviewed paths. This reviewer neither created nor reverted them and did not investigate their cause. A subsequent check at 04:02:54 UTC found the reviewed paths clean and no `git diff --numstat -- examples test/golden` output. Treat the report as pinned to the stated source commit, not as a claim that the concurrently used workspace was quiescent throughout.

Ran two small `python3 -B -` heredoc logic checks, each setting `signal.alarm(30)` before importing the checker. Both exited 0; reported wall times were about 0.19 seconds and 0.07 seconds. They used existing mapping/manifest/evidence data and neutral JSON objects, not fabricated accepted review rows. They checked:

- All preparation-manifest sizes/hashes, all 40 bindings and selected source-review mappings, current selected source hashes, the 28 aliases, and the 11 missing historical reviews.
- All 12 FC01 declared/canonical ABI mismatches against actual recorded ABI IDs.
- Five strict JSON positive/negative cases, including nested and escaped-equivalent duplicate keys.
- Manifest shape and exact frozen authority, eight dispatch selections with missing/duplicate dispatcher controls, current declaration counts, generated output count, neutral merge byte idempotence, default L0/L2 caps, and the empty completeness predicate.

The pre-existing OCaml diagnostic/vector/source/publication/generation mutation tests were inspected, not executed. The exporter cleanup, two-export byte identity, private schema adapter, repaired FC01 promotion, and post-acceptance projector do not yet exist as verified functionality. No claim is made that the running final D123 gate has passed. The smallest next useful validation after design correction is the focused private resolver/schema/serialization test slice, followed by the controller-scheduled native live-export test; a full existing Make self-test target would exceed this review's allowed scope and includes additional harness jobs.

**Final decision: REQUEST_CHANGES.** Implement the bounded private exporter only under an updated work order that resolves F1–F4 and fixes the candidate/provenance/projection boundaries above. No final artifact or metadata acceptance is granted by this report.
