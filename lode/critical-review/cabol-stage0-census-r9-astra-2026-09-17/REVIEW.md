**REJECT — CABOL Stage-0 census R9.** The submitted bytes preserve the accepted physical-file foundation, but the candidate does not establish the requested logical source and consumer census. Its verifier also accepts fabricated source evidence. Do not integrate this as CABOL census acceptance, discharge the 526 prior source/copybook obligations, or close Stage 0.

Reviewed immutable commit `faa27038c16cfe07ab44773787f2b65fa2d5b970`, tree `5fcff4f009dfe265ba0faa26ffb3583f9b3bef77`, in `/tmp/cabol-stage0-census-r9-work`. The complete range is `dd542b4ba93cf1b245ff2ba26a45a490d7e7e45d..faa27038c16cfe07ab44773787f2b65fa2d5b970`: eight changed paths, including the added data files and schema copy. The candidate remained clean and all 49 tracked file contents still match its Git tree.

The review used the active five-language locked-surface goal, the accepted [R8 foundation review](../cabol-stage0-census-r4-foundation-r8-astra-2026-09-16/REVIEW.md), the accepted partial [semantic R8 review](../cabol-stage0-semantic-r8-astra-2026-09-16/REVIEW.md), and the integrated schema-v2 validator and catalog loader. The R8 acceptances remain bounded foundation/partial-tranche acceptances; neither authorized replacing semantic occurrences with whole-file placeholders.

1. **P1 — Whole-file rows and blanket dependencies replace the required logical census.**

   In [census.py](/tmp/cabol-stage0-census-r9-work/census.py:226), the sole construction loop iterates over physical paths. Each path gets exactly one occurrence, spanning `[0, file length)`, with a `git-tree-entry` producer and a `denominator-row` consumer. These are file membership identities, not source-derived producer, invocation, binding, or use identities. All 1,454 occurrences have this shape.

   Every occurrence has empty IDs for embedded sources, generated sources, public routes, build registrations, artifacts, source maps, runtime vectors, and shared dependencies. Every row receives the same 11 blocking fields and the same question template. The resulting 15,994 dependencies are the Cartesian product of physical paths and field names. Changing `pending-provenance` to `open:<field>-evidence` does not resolve or identify an obligation. The main census rows/dependencies also lack the required per-occurrence owner and work-package bindings. Every row is assigned `legacy-migration-input` from denominator membership alone, without the source-derived supported-positive/negative or corpus-role classification required by the goal.

   The exact **526** figure is **512 `.cabol` paths plus 14 `.cpy` paths**. It is not a count of logical programs, embedded/generated assemblies, COPY uses, or consumers. Their complete count remains unestablished. Concrete source counterexamples require no inference from filenames or comments:

   - At pinned `test/test_negative.ml` bytes `[32721,33470)`, the ordinary `neg_lit_contract` binding calls `Printf.sprintf` with a CABOL source template. Eight actual call expressions at `[33585,33633)`, `[33708,33758)`, `[33873,34006)`, `[34189,34249)`, `[34364,34426)`, `[34706,34761)`, `[34893,34951)`, and `[35135,35192)` construct eight distinct source programs and pass them to `assert_parses`. The already accepted semantic R8 tranche retains their complete assemblies and assertion edges. R9 instead has one `[0,43841)` occurrence for the entire OCaml file and no generated-source IDs. I reread these expressions in the pinned source; their existence is not inferred from their test names.
   - `test/contracts/test_copy_suppressing.cabol` and `test/golden/sourcemaps/test_copy_suppressing/test_copy_suppressing.cabol` each contain the actual `COPY test_suppress SUPPRESSING ==DEBUG==.` statement at line 13. R9 records physical files, not either COPY occurrence, its search context, or its expansion dependency. This review does not infer the selected copybook merely from the spelling.
   - At pinned `scripts/test_pluc_integration.sh` bytes `[187892,188101)`, the actual compile invocation names the CABOL source, UPLC output, source-map option/path, optimization option, and redirections. The four actual `run_test` calls at `[188199,188404)`, `[188658,188852)`, `[188852,189046)`, and `[189046,189242)` contain distinct raw redeemer vectors and true/false expectations. R9 folds all of them into one whole-script occurrence with empty route, artifact, source-map, and vector IDs. Runtime rejection here is not evidence of a source-retirement negative.

   R9 neither consumes nor preserves the semantic R8 tranche's eight assemblies, one compile-command occurrence, four vector assertions, and product edges. The shipped completeness test at `test_census.py:41` explicitly asserts `occurrences == physical hosts` and `dependencies == physical hosts * 11`, so it tests the deficient representation rather than an independently discovered logical denominator.

2. **P1 — The inherited physical denominator is not the complete dependency closure.**

   The submitted set exactly preserves the accepted R8 physical membership. That is a useful fact, but it cannot become a closed expected set for the next semantic package. A known missing host is **`test/dune`**. At the pinned source commit it is 10,116 bytes and contains the actual `(name test_negative)` registration at `[2860,2882)`, line 106. It is already a physical host in the accepted semantic R8 tranche. It appears in neither R9's 1,454-host census nor its authority.

   The generator uses the old foundation's root/suffix and shared-membership classification, while the verifier trusts the frozen foundation path lists as final coverage. There is no traversal from the actual consumer to its build registration and support closure. A source-discovered extension to this physical set is required; preserving the accepted foundation does not justify omitting later-discovered dependencies. The first reviewer facts probe exposed this absence with `KeyError: 'test/dune'`; the corrected reviewer probe records the omission explicitly instead of assuming membership.

3. **P1 — Verification does not authenticate census source bytes or semantic fields and accepts coherent forgery.**

   At `census.py:345`, `validate_document()` checks frozen path membership, selected identity strings, whole-file spans, and the expected occurrence/field dependency IDs. It does not decode or hash census host content, authenticate the claimed Git blob against the pin, reconstruct structural evidence, validate the dependency question/closure/row/field, or constrain disposition values. The `repo` argument is unused. The accepted membership checker runs during generation only; its presence and hash do not supply an independent occurrence checker.

   The CLI at `census.py:494` checks the submitted census, then separately validates the local authority and catalog. It does not compare the submitted census bytes to the catalog's `source_report_sha256`, or bind census hosts/occurrences/dependencies to authority records. Focused independent probes, each preceded by an unchanged positive, produced these results:

   | Probe | Actual result |
   | --- | --- |
   | Remove one host | Rejected with host/occurrence coverage errors; negative control works. |
   | Change one byte of `test/test_negative.ml`, recompute its SHA-256 and Git blob ID, and update matching occurrence hashes | Direct validator returns no errors; the actual `--verify` CLI returns **exit 0**, `status: valid`. The catalog still pins the original census digest. |
   | Delete one occurrence's evidence questions, producer, consumers, source-derived fields, and evidence | No errors. |
   | Change one dependency to invented row/field/evidence, empty question, arbitrary reason, and `closure: closed` | No errors. |
   | Set one row's disposition to `invented-not-a-disposition` | No errors. |
   | Declare the archive fence live and replace its digest with zeros while retaining its path list | No errors. |

   The original supplied content is authentic; this finding concerns the verifier's acceptance boundary. It must reject false replacement evidence as well as missing physical rows. A standalone schema validator supplied with candidate-defined records cannot establish source-derived completeness or authenticity.

4. **P1 — The schema-v2 bundle omits most census rows and fails the integrated loading contract.**

   At `census.py:303`, authority construction filters to the 526 physical `.cabol`/`.cpy` hosts. It excludes **928** census rows: 214 owned consumers, 545 artifact files, and 169 other shared-projection files. It emits only six of the eleven dependency categories for the 526 included hosts: **3,156** authority dependencies against **15,994** census dependencies. Producers, products, proofs, predicates, evidence, projections, and artifacts are all empty. All 526 authority occurrences are marked `non_invocation: true`, `classification: not-applicable`, with empty arguments and synthetic `git-tree-source-host` sinks. This cannot attest their actual invocations, products, or consumers.

   The copied schema file is byte-identical to the integrated schema-v2 file. Its local validation succeeds because the caller supplies no trusted source bytes or independent complete occurrence requirement, and no census-to-authority coverage check. The schema's validity result is not language-census acceptance.

   There is also a concrete adapter defect: the catalog declares `census_commit` and `source_report_sha256`, but `authority.json` supplies `source_commit` and omits both required metadata fields. A tiny probe provisionally supplied this catalog to the actual integrated `_load_catalog_authority(..., validate=False)` without changing production files or enrolling it. The loader returned exactly:

   ```text
   trusted catalog authority cabol-r9 metadata census_commit differs
   trusted catalog authority cabol-r9 metadata source_report_sha256 differs
   ```

   The existing trusted controller catalog does not enroll CABOL R9. Its `pending:cabol-stage0-census-r9-astra` review reference is not an acceptance receipt. Fixing metadata alone will not repair the missing structural rows or verifier boundary.

The independently verified physical facts are retained. Source commit `e6827f7ef3aca40b685f08f7de10c36af280540e` contains 4,896 tracked paths. The R9 denominator has 740 owned paths and 714 shared-projection paths, with a disjoint union of 1,454. Its exact membership matches the original accepted R8 inventory, authenticated by R8 manifest SHA-256 `b6b32d5e0bc812be4617fc86372228d00413bbdf36e4721ae46ce198ce7a6d86`. All 1,454 decoded host contents have the claimed length and SHA-256 and independently compute to their pinned Git blob IDs and modes. The 102 fenced `lode/**/*.cabol` paths match the pinned tree and are absent from the physical live set. The accepted classifier at `4165d737020635cc9ba6d8843b897ef8ef87382a` has SHA-256 `5fa1ea5d3ee41ad59476d4df40b50020d5d5a05ea1474accf603481c5867b99d`. These findings accept neither the blanket dispositions nor semantic completeness.

Exact changed-file SHA-256 values:

| File | SHA-256 |
| --- | --- |
| `Makefile` | `d1c0d6fd10981f8e3486c1ad714bb8b53519830aa9a7c8cff71164f3df12f025` |
| `authority.json` | `1a16d83c9e215210e836431cbf98cbafd78729abcde1feb75ef1973e0b989fdf` |
| `census.json` | `7d5e6a6b724973e925ac23d37b9b3cf290134cb4f9962ed236a6ab6a53ce934f` |
| `census.py` | `e6bbfa7adc63e9c9dc4e3afb13be35836ccb56217e0401ab9d552536582ac99c` |
| `foundation-inventory-r8.json` | `aaf1fd2f20ec0d07c76c36a36e9f476afd5335ddd279fcda7e30d07c90d9556f` |
| `locked_surface_occurrence_schema.py` | `0877d78f94b65561b871bcc91979f0095e8e4516cdc895cbe714f02f3bcd49ae` |
| `occurrence-authorities.json` | `b505f3fec64dd074529966c752a91658cf67d09e8443f30adab74b5ef4ec0c6c` |
| `test_census.py` | `70c8f5673b467f9c3d90e095f45db20e84de1b28007cdba9b2addc428f1619b2` |

The bounded commands were:

```text
git -C /tmp/cabol-stage0-census-r9-work diff --check dd542b4..faa2703
timeout 30 python3 -B /tmp/cabol-r9-independent-review-20260917/facts.py
timeout 45 python3 -B /tmp/cabol-r9-independent-review-20260917/tiny_controls.py
```

All final commands returned **0**. The facts probe took 4.27 seconds and the focused controls took 8.14 seconds. Each subprocess within them had a 15-second limit. The controls ran the real CLI on unchanged and forged inputs and retained both outputs. An independent Python audit hook denied all repository-file opens and subprocess creation; an explicit forbidden source read confirmed that the denial was active before unchanged `--verify` still passed. Thus frozen verification really can run without source reads. That proves neither independent source reconstruction nor semantic completeness, and it does not repair the forgery above. The shipped invalid-`REPO`/mocked-`denominator` check alone did not establish this stronger denial condition.

No Dune build, compiler helper build, full mutation suite, corpus generation, regeneration/reproducibility campaign, or integration gate ran. The controller's shared heavy-build lease remained with PasCard; bounded source analysis and the single-record controls above suffice to reject this candidate. The exact next useful check is a red source-derived extraction test for the eight real builder calls and `test/dune` registration, paired with rejection of the retained forged census at the public CLI.

Raw pinned excerpts, probes, the forged input, complete probe results, omission list, all 49 immutable-file hashes, commands, and protected-ledger metadata are retained at [the independent review directory](/tmp/cabol-r9-independent-review-20260917). Its `SHA256SUMS` has SHA-256 `5609afba535d348e00cb345f0505a36845c970c7534d5ff5c3a79384e1ed3878`.

Required residual packages are: source-derived logical occurrence and COPY/consumer discovery with physical support-closure expansion; complete route/build/product/golden/source-map/vector/shared-dependency records with exact open questions; independently reconstructed and authenticated verification with coherent mutations and real read-denial controls; then complete schema-v2 projection/catalog integration and serialized reproduction. Preserve and extend the accepted semantic R8 evidence rather than replacing it with generic gaps. Parser acceptance, artifact reproduction, runtime execution, and the later language implementation gates remain separately open.

The protected controller ledger remains **11,628,007 bytes**, inode **233350408**, mtime_ns **1789392383807807861**, SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`. Its pre-existing dirty state is preserved. Only this requested report is written and committed in the controller repository. No candidate edit, integration, push, deployment, or stage advancement occurred.
