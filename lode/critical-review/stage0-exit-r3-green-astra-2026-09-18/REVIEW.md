# Stage 0 exit R3 GREEN — independent Astra review

**REJECT** candidate `40109768544aaa19bd2efdc655902812265c97a7`, including
`e51b4959c`, `b7f506897`, and `401097685`.

The six accepted R3 regressions pass, but two existing acceptance obligations
remain incomplete: historical R2 validation can still be disabled by a candidate
label, and some pinned questions still lack a relevant construct or edge.
Stage 1 remains closed. This review does not reopen L01–L14, S1, CABOL R19, or
held tests, and does not propose a new leaf matrix.

Authority: CURRENT STEERING; finite-red protocol; accepted Stage 0 exit design;
correction order; GREEN rejections `bad0c21b8` and `b0483e6cd`; R3 RED
`16e22e3f` / `e20ae0c0f` and independent RED ACCEPT `f1764a594`.
Review used a brand-new detached clone at the exact candidate:
`/private/tmp/stage0-exit-r3-green-review-astra-20260918/repo`.
Reviewed both the full range from `a57d97140483521548a7b16696d2404a63ec10ad`
and the R3 correction range from `f785618b7e666b5975073f74eb109b35ef5b40ce`.

## Blocking findings

1. **A candidate work-package label still bypasses immutable R2 requirements.**
   The new checker selects historical row/index pairs correctly, but at
   `scripts/test/family/check_locked_surface_stage0_exit.py:493` it skips the
   entire selected obligation when the candidate has no nonempty ID. The
   delegated row check at line 263 rejects only empty or recognized R2 labels.
   It therefore remains possible to erase every required field and provenance.

   In the unchanged full candidate ledger, replacing dependency 0 on
   `cardalog:docs/family-site/cardalog.html` with
   `{"work_package":"OTHER-OPEN-WORK"}` exits **0**, prints the normal
   3,294-row `accepted: true` response, and has empty stderr. A second probe
   starts with the exact immutable historical dependency used by R3 test 03
   and changes only its `work_package` to that label; it also exits **0** with
   empty stderr. The exact historical spelling without that label change
   correctly rejects. This is the same previously rejected dependence on
   candidate classification, not another semantic leaf.

   Require all fields for each selected immutable historical row/index before
   any candidate-label exemption. Evidence: `cli-probes.json`,
   `probes/r2-candidate-label-bypass.json`, `final-checks.json`, and
   `probes/historical-r2-relabelled.json`.

2. **Authenticated lines do not yet establish every required relevant edge.**
   All 330 structured evidence objects authenticate against their immutable Git
   bytes. That repairs identity and span integrity. It does not satisfy the
   separate relevance obligation accepted in the design and R3 RED review.
   Concrete remaining examples, identified by row ID because the ledger is
   minified to one line:

   | Historical row / pinned line | Submitted evidence | Remaining problem |
   |---|---|---|
   | `cardalog:docs/family-site/cardalog.html`, 113 | `<p>CardaLog · CABOL language family · residual product-hard bar 2026-08-07</p>` | This is footer branding/date text, not the claimed source/build/reference edge. The authentic R3 control at line 42 instead quotes the actual `cardalog compile FILE` command reference. |
   | `cardalog:examples/cardalog/legacy/shared_paid_to.clog`, 5 | `% The same policy is implemented in the other three languages, each in its` | This incomplete shared comment omits the concrete source paths below it. The same truncated comment occurs in seven submitted spans across the two languages. |
   | `cardalog:src/cardalog/planner_types.ml`, 109 | `type t = {` | The span stops before the fields and the actual `Fact_catalog.t` edge on the next line. It names no relevant relationship. Three submitted spans are exactly this generic type opening. |

   The full distribution is **264 `source-edge`, 49 `build-edge`, and 17
   `reference-edge`**, with **330 single-line spans** and no `source-construct`
   classification. It also includes two generic `run_test_tt_main suite`
   runners and 17 language-ID declarations. These counts are inspection
   evidence, not a claim that every member of those classes is invalid.
   All 330 questions retain their earlier generic question prefix; the appended
   evidence must itself identify the relevant construct or relationship.

   Other sampled spans do supply actual evidence: the CardaLog Dune library
   dependencies, PasCard's FC01 deadline requirement, an installed client's
   `Cabol_pascard.Surface_ast` reference, and the documented
   `Surface_resolve`/`Pascore` relationship. Retain those strengths. Correct the
   insufficient selections from pinned source context while keeping semantic
   unknowns unresolved. Evidence: all 330 records in
   `authenticated-evidence.json`, full distribution and sample assessments in
   `evidence-relevance.json`, and retained complete pinned `source-samples/`.

## Independent validation

The required commands ran sequentially with `PYTHONDONTWRITEBYTECODE=1`.
No heavyweight compiler or language build ran.

| Exact command | Exit / outcome | Seconds |
|---|---|---:|
| `timeout 60 make test-locked-surface-stage0-exit-full` | 0; six R3 tests pass | 32.882 |
| `timeout 60 make test-locked-surface-stage0-exit` | 0; unchanged L01–L14 pass | 0.732 |
| `timeout 60 make test-locked-fc01-sources` | 0; three tests and five fixtures pass | 0.314 |
| `timeout 60 python3 -m unittest -q scripts/test/family/test_locked_surface_migration_ledger.py` | 0; unchanged 61 tests pass | 24.775 |
| `timeout 60 python3 scripts/test/family/check_locked_surface_stage0_exit.py --repo .` | 0; submitted full ledger accepts | 2.236 |
| `timeout 60 make audit-locked-surface-migration-stage0` | 2; strict/open, 8,376 stderr lines | 0.432 |
| `timeout 60 make audit-locked-surface-migration-ledger` | 2; strict/open, 33,797 stderr lines | 0.541 |
| `timeout 60 python3 /private/tmp/stage0-exit-r3-green-review-astra-20260918/verify_ledger.py` | 0; final independent structural verification passes | — |
| `git diff --check a57d97140483521548a7b16696d2404a63ec10ad HEAD` | 0 | 0.139 |
| `git diff --check f785618b7e666b5975073f74eb109b35ef5b40ce HEAD` | 0 | 0.150 |
| `git status --porcelain=v1` in each review clone | 0; both empty | — |

Both broad stderr streams match the supplied author's final evidence
byte-for-byte. They remain open; they do not establish final migration closure.

Thirty direct CLI probes each have a 60-second cap. Every named R3 negative
now produces exit 1, empty stdout, and the exact intended diagnostic set:
swapped paths; unstaged and staged source drift; exact historical spelling;
forged source provenance; wrong stable ID; hash-only question; rejected
whole-file template; and a jointly forged excerpt/question. The unchanged
baseline and authentic-span control accept with empty stderr. No setup error,
stale control, timeout, or unrelated diagnostic masks those results.

Further existing-requirement probes reject a newly tracked source, a duplicate
path, an altered added-row hash, the L03 fixture through the production CLI,
missing R2 fields individually, empty controls, missing control ownership,
disposition or open impact, and uncommitted/nonexistent control provenance.
Only the two label-bypass probes described above falsely accept.

Portability passes: an OS sandbox denies reads under the external design
evidence directory. A direct manifest read fails with `PermissionError`;
L01–L14 and the full CLI pass under that same sandbox and 60-second caps.

## Verified preservation and scope

The independent verifier reconstructs the physical union from Git archives and
authenticates the accepted manifest. It confirms:

- **3,294 unique paths = 2,282 historical + 1,012 additions**, with exact
  row-ID/path bindings and all manifest current references, blobs, SHA-256
  values, and byte counts. Added identities and inclusion witnesses match.
- **406 historical R2 obligations = 330 non-occurrence + 76 occurrence**,
  selected independently from immutable historical row/index pairs and the
  occurrence authority: 171 CardaLog and 235 PasCard. Their submitted stable
  IDs, owners, row bindings, work packages, and provenance are correct.
- Every one of the **330** `pinned_evidence` references, blobs, SHA-256 values,
  source byte counts, line spans, exact excerpts, and question citations
  authenticates against Git bytes. This does not cure finding 2.
- **866 unchanged occurrences across 76 hosts**, with exact host/row bindings,
  authority/catalog bytes, occurrence IDs, and citations.
- Every historical field outside authorized dependency normalization remains
  equal, including unresolved route, purpose, ABI, grammar, and runtime facts.
  Complete prior dependencies survive. All **3,294 baselines remain open**.
- Relative to rejected R2, all 406 provenance strings add their authentic blob
  identity; 330 questions add spans and structured evidence. Other row fields
  are unchanged. The one-line **17,747,704-byte** JSON has no duplicate keys or
  semantic loss from minification; R2 was 17,514,418 bytes.
- The exact four controls have controller ownership, supported-positive
  dispositions, row-bound open impacts, and real commit/path/blob/SHA evidence.
  Current census sources match the frozen physical pins except the authorized
  Makefile change, whose committed current identity authenticates separately.
- Both full and R3 ranges contain exactly the four authorized paths: Makefile,
  ledger, dedicated checker, and new full-CLI regression. The GREEN-only range
  from `e20ae0c0f` changes only checker and ledger. R3 tests equal accepted
  `16e22e3f`; L01–L14 equal accepted `a57d9714` byte-for-byte. Frontends, old
  tests/broad checker, authorities/catalog, fixtures, and held material remain
  unchanged. No hidden source-name semantic oracle was found.

Two initial verifier assumptions about the exact textual form of authorized
provenance/question changes were corrected. Their scripts and errors are
retained as reviewer plumbing, not counted as production failures. The final
verifier authenticates the actual changes and passes.

## Evidence and controller preservation

Independent evidence: `/private/tmp/stage0-exit-r3-green-review-astra-20260918/`.
Its index binds **166 files**; repository clones and Git object stores are
excluded. All **13** supplied author artifacts and the index hash verify.

| Artifact | SHA-256 |
|---|---|
| Author `receipt.json` | `bced30f130b25ca5da9bb54d3f23462d7d9895ce0e2043c85fdd6dd3535fce4f` |
| Author `index.json` | `25dc66a560ed2ef36c1575f17db28d94fb50a3550c31fc3e906db4c76df7a25e` |
| Independent `commands.json` | `c38fafb03463fc1a7e69e8f6ac85f037d42bc1075da7cb7fb1e705491adec900` |
| Independent `cli-probes.json` | `c52410e18e4e304f35b7a2241cd9320b1591938f41e9251d2b4335ec123b6332` |
| Independent `verification.json` | `5fef0bb26ebb835ebf201ace1eff80b88e62490854dff1a29e1bf94a9735c182` |
| Independent `authenticated-evidence.json` | `6cb6bdb6f059947d59a00b695d38dde1c1be59157799f1ecd55c83ad0cfa7f05` |
| Independent `evidence-index.json` | `77d32e5d4597990789e6fdea8e76be9c04e41d23b19cc89e6dda1fa81f6f0ec2` |

The controller started at `f1764a594244c5dc2aaffa46e4e0394c75de09d1` on
`integration/four-language-completion-20260908`. Its dirty ledger and both
untracked `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.{goal,plan}` retain
identical bytes and hashes. Only this new review file is committed. No
production edits or push were made.
