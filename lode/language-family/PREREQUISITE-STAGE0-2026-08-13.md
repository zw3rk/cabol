# Four-language prerequisite Stage 0 — red inventory

> **Dispatch status:** Historical record only; not dispatchable. Any shared
> lane path below records this dated inventory and is not current setup.

**Status:** inventory only. This is not a parity claim and does not promote a
cell. All sixteen required cells remain test-only.

## 1. Boundary and preservation

| Item | Verified value |
|---|---|
| Base / HEAD | 4144ea43729d21211735d19b40c7ccde04d66ce7 |
| Branch | audit/family-prereq-stage0-20260813 |
| Worktree | /Users/angerman/Projects/zw3rk/cabol-family-prereq-stage0-20260813 |
| Tracked state | clean; git status --short reports no tracked changes |
| Existing untracked state | lode/language-family/WO-PREREQUISITE-STAGE0-LUNA-2026-08-13.md was present before this inventory and is preserved unchanged |
| Registered worktrees | 118; other worktrees and their dirt were not cleaned, reset, overwritten, staged, committed, or pushed |

The only untracked path in this worktree at the starting snapshot was the
work-order file above. No unrelated untracked path in this worktree was
modified. The controller/FE ownership law and isolated FE ACLs remain in
CLAUDE.md and .grok/skills/glm-lane/SKILL.md.

Evidence basis: the active remediation goal requires a new red Stage 0
inventory and forbids cell promotion
(GOAL-FOUR-LANGUAGE-PUBLIC-SAMPLE-PARITY-REMEDIATION-2026-08-13.md:176-199);
the whole-code plan records the four verbatim Sol reviews and their hashes
(FOUR-LANGUAGE-WHOLE-CODE-REMEDIATION-PLAN-2026-08-13.md:48-64).

## 2. Recomputed source census

The source census was recomputed from examples/<language> and the FC
directories, not copied from an old report.

### Primary example roots

| Language | Recursive sources | Top-level sources | Nested-only omission | Family supplemental sources | Total language sources |
|---|---:|---:|---|---:|---:|
| PasCard | 40 .pascard | 39 | examples/pascard/invalid/wirth_missing_then.pascard | 9 | 49 |
| AdaBasic | 13 .abas | 10 | examples/adabasic/identity/{multisig_fc03,recovery_vault_fc05,vesting_fc01}.abas | 9 | 22 |
| CardaLog | 8 .clog | 8 | none | 9 | 17 |
| Karda | 10 .karda | 10 | none | 9 | 19 |

The registry's corresponding discovery facts and all listed paths are at
test/family/language_sample_parity.json:60-130, :153-193, :217-250, and
:274-307. The nine supplemental sources per language are the FC00, FC01,
FC02, FC03, FC05, and FC07 family paths listed in those ranges.

### FC00–FC07 family census

source=n is the count of language source files under the FC directory.
N/A=yes means that the language has an explicit NOT-APPLICABLE.md record;
for FC02 this records the signer-only approximation and missing message
equality, while FC04 and FC06 have no language source. The FC specifications
define the policy and intended purpose
(FC00-always-accept/SPEC.md:1-10, FC01-vesting/SPEC.md:1-33,
FC02-hello-owner/SPEC.md:1-12, FC03-multisig-threshold/SPEC.md:1-35,
FC04-nft-mint-one-shot/SPEC.md:1-6, FC05-vault-claim-cancel/SPEC.md:1-9,
FC06-htlc-hashlock/SPEC.md:1-6, FC07-gift-simple/SPEC.md:1-11).

| FC | PasCard | AdaBasic | CardaLog | Karda | Census result |
|---|---|---|---|---|---|
| FC00 | source=1, N/A=no | source=1, N/A=no | source=1, N/A=no | source=1, N/A=no | four source ports |
| FC01 | source=3, N/A=no | source=3, N/A=no | source=3, N/A=no | source=3, N/A=no | four source ports; claim/refund are separate programs |
| FC02 | source=1, N/A=yes | source=1, N/A=yes | source=1, N/A=yes | source=1, N/A=yes | signer-only approximation; original message policy not implemented |
| FC03 | source=1, N/A=no | source=1, N/A=no | source=1, N/A=no | source=1, N/A=no | four source ports |
| FC04 | source=0, N/A=yes | source=0, N/A=yes | source=0, N/A=yes | source=0, N/A=yes | absent in all four languages |
| FC05 | source=2, N/A=no | source=2, N/A=no | source=2, N/A=no | source=2, N/A=no | Claim and Cancel source ports |
| FC06 | source=0, N/A=yes | source=0, N/A=yes | source=0, N/A=yes | source=0, N/A=yes | absent in all four languages |
| FC07 | source=1, N/A=no | source=1, N/A=no | source=1, N/A=no | source=1, N/A=no | supporting source ports; outside the required matrix |

The FC01 separation and current shared observations are confirmed by
FC01-vesting/STATUS.md:6-24; FC03 is explicitly residual/test evidence,
not complete normal-parser evidence, at FC03-multisig-threshold/STATUS.md:6-20.

## 3. Required 4×4 matrix and route inventory

The required matrix is {FC01, FC03, FC05, native-showcase} ×
{pascard, adabasic, cardalog, karda}. The generated report defines
test-only as supporting material without a complete public portfolio and
says that inventory compilation is not cell evidence
(lode/language-family/SAMPLE-CONTRACT-PARITY.md:4-9, :123-140).

The route strings below are registry facts, not accepted final public route
profiles. M is the current Make discovery path. V gives the exact current
registry cardinality followed by the exact later-promotion cardinality. The
current registry uses grouped negatives in several cells; those grouped cases
must be split before promotion.

| Cell | Human source(s); provisional selector | Parser / checker / IR / backend route | M; native showcase candidate | V current → required | Missing evidence / boundary |
|---|---|---|---|---|---|
| PasCard FC01 | examples/pascard/canonical_claim_v2.pascard; compile --language-version 2 | Pascard.Ast -> Lower.to_cps -> Cabol_backend.Compile.compile_from_cps / Residual_sc; Spending, No_fields | make examples-pascard, make test-pascard; canonical v2 vesting | 2: mature + early/wrong → 3: mature, early, wrong | Public runtime vectors, located invalid source, typed receipt, live determinism; test/family/language_sample_parity.json:334-376 |
| PasCard FC03 | examples/pascard/canonical_threshold_v2.pascard; compile --language-version 2 | Pascard.Ast -> Lower.to_cps -> Cabol_backend.Compile.compile_from_cps / Residual_sc; Spending, No_fields | same Make gates; canonical v2 bounded signer set | 2: two-of-three + one/duplicate → 4: two-of-three, one, duplicate, over-bound | Same five gaps; grouped negative is not four-vector evidence; test/family/language_sample_parity.json:378-420 |
| PasCard FC05 | examples/pascard/canonical_recovery_vault.pascard; compile | Pascard.Ast -> Lower.to_cps -> Cabol_backend.Compile.compile_from_cps / Residual_sc; Spending, No_fields | same Make gates; recovery-vault Claim/Cancel | 2: valid Claim/Cancel + unknown/wrong → 5: Claim +/−, Cancel +/−, unknown | Same five gaps; Claim and Cancel remain distinct artifacts; test/family/language_sample_parity.json:422-464 |
| PasCard native | examples/pascard/wirth_arithmetic_gate.pascard, wirth_arithmetic_reject.pascard, invalid/wirth_missing_then.pascard; compile | Pascard.Ast -> Lower.to_cps -> Cabol_backend.Compile.compile_from_cps / No_fields; Spending, No_fields | same Make gates; Wirth/Pascal surface | 2: Wirth accept/reject → 2 | No public eval, located invalid-source check, receipt, live determinism; test/family/language_sample_parity.json:466-507 |
| AdaBasic FC01 | examples/adabasic/identity/vesting_fc01.abas; compile-contract --validator Vesting | Basic_check -> Basic_core -> Basic_fc01_residual -> compile_from_cps; Spending, No_fields | make examples-adabasic omits identity/; make test-adabasic | 2: mature + early/wrong → 3: mature, early, wrong | Public vectors, located invalid source, typed receipt, determinism; nested source omitted; test/family/language_sample_parity.json:511-553 |
| AdaBasic FC03 | examples/adabasic/identity/multisig_fc03.abas; compile-contract --validator Authorize | Basic_check -> Basic_core -> Basic_fc03_residual -> compile_from_cps; Spending, No_fields | same; identity multisig source | 2: two-of-three + grouped reject → 4: two-of-three, one, duplicate, over-bound | Same five gaps and grouped negative; test/family/language_sample_parity.json:555-597 |
| AdaBasic FC05 | examples/adabasic/identity/recovery_vault_fc05.abas; compile-contract --validator Claim (Cancel is second selector) | Basic_check -> Basic_core -> Basic_fc05_residual -> compile_from_cps; Spending, No_fields | same; identity recovery vault | 2: grouped Claim/Cancel + reject → 5: Claim +/−, Cancel +/−, unknown | Same gaps; both selectors and artifacts need route binding; test/family/language_sample_parity.json:599-642 |
| AdaBasic native | examples/adabasic/structured_property_gate.abas; compile | Basic_ir -> Surface.parse_and_compile -> compile_from_cps; Spending, No_fields | make examples-adabasic, make test-adabasic; PROGRAM/DIM/REQUIRE | 2: structured positive + invalid source → 2 | No public runtime, located invalid source, receipt, determinism; test/family/language_sample_parity.json:643-686; README distinguishes host-fold/residual at examples/adabasic/README.md:19-36 |
| CardaLog FC01 | family FC01/{claim,port,refund}.clog; compile --flagship fc01 (test-only) | Fc01_live_plan -> Fc01_live_cps -> compile_from_cps / Residual_sc_fragment; Spending, No_fields | make examples-cardalog only top-level legacy; make test-cardalog; canonical FC01 residual | 2: mature + grouped early/wrong → 3: mature, early, wrong | No public human/command, vectors, located invalid, receipt, determinism; test/family/language_sample_parity.json:688-729 |
| CardaLog FC03 | family FC03/port.clog; compile --flagship fc03 (test-only) | Fc03_live_plan/Fc03_fixture_plan -> Fc03_*_cps -> compile_from_cps / Residual_sc_fragment; Spending, No_fields | same; canonical signer residual | 2: two-of-three + grouped reject → 4: two-of-three, one, duplicate, over-bound | No public human/command, vectors, located invalid, receipt, determinism; test/family/language_sample_parity.json:732-773 |
| CardaLog FC05 | family FC05/{claim,cancel}.clog; compile --flagship fc05 (test-only) | Fc05_dispatch_plan -> Fc05_dispatch_cps -> compile_from_cps / Residual_sc_fragment; Spending, No_fields | same; canonical Claim/Cancel dispatch | 2: grouped Claim/Cancel + unknown → 5: Claim +/−, Cancel +/−, unknown | No public human/command, vectors, located invalid, receipt, determinism; test/family/language_sample_parity.json:776-817 |
| CardaLog native | examples/cardalog/payment_forbid.clog; compile | Surface.parse -> Planner/Relcore -> Surface.compile -> compile_from_cps / Residual list fold; Spending, No_fields | make examples-cardalog, make test-cardalog; FACT/RULE/FORBID | 2: allow/forbid pair → 2 | No public eval, located invalid, receipt, determinism; legacy route has no map; test/family/language_sample_parity.json:820-861; route limits examples/cardalog/README.md:130-150 |
| Karda FC01 | family FC01/{claim,port,refund}.karda; Surface.compile_auto (test-only) | Fc01_live -> Typed/Array_ir -> Surface.compile_auto / compile_from_cps; Spending, No_fields | make examples-karda only top-level legacy; make test-karda; canonical live array | 2: mature + grouped early/wrong → 3: mature, early, wrong | No public human/command, vectors, located invalid, receipt, determinism; K2 rejected; test/family/language_sample_parity.json:865-908 |
| Karda FC03 | family FC03/port.karda; Surface.compile_auto (test-only) | Fc03_live -> Typed/Array_ir -> Surface.compile_auto / compile_from_cps; Spending, No_fields | same; canonical signer array | 2: two-of-three + grouped reject → 4: two-of-three, one, duplicate, over-bound | No public human/command, vectors, located invalid, receipt, determinism; test/family/language_sample_parity.json:909-952 |
| Karda FC05 | family FC05/{claim,cancel}.karda; Surface.compile_auto (test-only) | Fc05_live -> Typed/Array_ir -> Surface.compile_auto / compile_from_cps; Spending, No_fields | same; canonical recovery-vault array | 2: grouped Claim/Cancel + unknown → 5: Claim +/−, Cancel +/−, unknown | No public human/command, vectors, located invalid, receipt, determinism; K2 not accepted; test/family/language_sample_parity.json:953-996 |
| Karda native | examples/karda/schema_constraint.karda; compile | Surface.parse -> Array_core/Array_ir -> Surface.compile_auto -> compile_from_cps; Spending, No_fields | make examples-karda, make test-karda; SCHEMA/TABLE/ROW/ASSERT | 2: schema accept + grouped reject → 2 | No public runtime, located invalid, receipt, determinism; residual label is HOST-FOLD; test/family/language_sample_parity.json:997-1035 |

The public examples use top-level globs and compile-only artifact checks:
PasCard Makefile:125-143, AdaBasic :154-168, Karda :174-189, and CardaLog
:197-204. AdaBasic's three identity files are omitted by the target. PasCard's
nested invalid file is omitted, while c01_deadline_alias.pascard is top-level
but explicitly skipped by Makefile:127-132. CardaLog and Karda have no nested
primary omission, but all nine supplemental family files per language remain
outside their top-level example targets. No current target proves the required
public eval vectors, located invalid source, receipt, or determinism portfolio.

## 4. Confirmed P0/P1 defects and owners

These are confirmed audit defects or open evidence blockers, not speculative
language-completeness work. The remediation plan's P0/P1 inventory is
FOUR-LANGUAGE-WHOLE-CODE-REMEDIATION-PLAN-2026-08-13.md:179-191 and :211-240;
detailed red cases are at :342-372, :401-427, :456-484, and :509-538.

| Owner | Confirmed defect / missing safety property | Priority and current status |
|---|---|---|
| Controller S-02 | Shared Spending decoder does not fail closed on non-constructor ScriptInfo, wrong tag, or arity 0/1/3 before business logic. | P0; open. S-02A integrated but S-02B.1 rejected for size, structure, and binder freshness (lode/FULL-COMPLETION-STATUS.md:38-40). |
| PasCard P-P0 | Default Wirth route accepts Boolean := Integer, permits assignment to ctx/validator inputs, does not model uninitialized locals, and needs fixture-aware green check-pascard; ordinary v1 compilation needs determinism proof. | P0-A DEFERRED after all three bounded GLM attempts timed out. The uncommitted candidate's focused test fails/hangs in `nth_token_col`, loses required span/binding identity, and has no mergeable commit. Evidence: `lode/critical-review/pascard-prerequisite-architecture-2026-08-13/p0a-final-manager-rejection.md`. |
| PasCard P-P1 | Failed map requests can leave UPLC behind; v1 maps lack source identity/contain empty sources; v2 metadata reports the wrong version; public PluC/Flat helpers are unbounded and blueprint failure can look successful. | P1; open artifact/process lane; controls FOUR-LANGUAGE-WHOLE-CODE-REMEDIATION-PLAN-2026-08-13.md:360-372. |
| AdaBasic A-P0 | Repeated DIM assignment passes checking but fails evaluation; duplicate enum cases are accepted; missing enum constructors can fall through to a trailing ACCEPT. | P0; open red lane; FOUR-LANGUAGE-WHOLE-CODE-REMEDIATION-PLAN-2026-08-13.md:401-415. |
| AdaBasic A-P1 | Same-destination bundles can mix generations; legacy map failure needs rollback/no-new-UPLC; publication needs an exclusive bundle lock and last-written SHA-256 manifest; release identity must not rely on MD5. | P1; open artifact lane; FOUR-LANGUAGE-WHOLE-CODE-REMEDIATION-PLAN-2026-08-13.md:417-427. |
| CardaLog C-P0 | Host folding can overflow machine integers; comments can select a mode; oversized integers and missing/unreadable/unwritable files need located controlled diagnostics; errors must publish no partial artifact. | P0; exact-integer R3 was Sol-qualified for dispatch, then its first 1,800-second GLM attempt timed out. The uncommitted three-file candidate has no independent test or review acceptance and must not be merged. C-P0b/C-P0c and the remaining default-route gates remain open. L-C4's separate legacy map partial-write fix is closed (lode/FULL-COMPLETION-STATUS.md:34). |
| CardaLog C-P1 / L-C3 | Only Success Unit is acceptance, actual validator Failure is rejection, and Unsupported/non-Unit success are evidence errors; reference/retained agreement and mutation sensitivity must be independent. | P1; L-C3 remains rejected/open (lode/FULL-COMPLETION-STATUS.md:33; goal:296-313). |
| Karda K-P0 | Compile-to-stdout is contaminated by status text; checker-accepted forward references fail in Reference; malformed table rows can be silently dropped; file diagnostics are uncontrolled; public PluC helper uses shell construction/unbounded execution. | P0; open red lane; FOUR-LANGUAGE-WHOLE-CODE-REMEDIATION-PLAN-2026-08-13.md:509-524. |
| Karda K-P1 / K2 | Public retained-artifact eval/cost must be bounded and additive without changing legacy variants/diagnostics/no-fixture bytes; it needs canonical ScriptInfo, bounded Data/JSON, cleanup, status, integer, fingerprint, and concurrency controls. | P1; K2C rejected/unintegrated and waits for S-02 (lode/FULL-COMPLETION-STATUS.md:35-36; FOUR-LANGUAGE-WHOLE-CODE-REMEDIATION-PLAN-2026-08-13.md:526-538). |
| Controller S-03 | R1-A0 R2 is integrated as `6ee403e1`…`4df3e1ed`: strict typed parsing, opaque nominal identities, canonical transcripts, defensive copies, and a literal-empty installed authority. Fresh Sol xhigh passed the repaired discriminating controls; controller receipt/API/findlib/SHA/install/backend/parity-honesty gates passed. Evidence: `lode/critical-review/receipt-r1a0-cleanroom-2026-08-14/` and `aaf96eee`. | R1-A0 PASS is only the nominal typed empty-authority/receipt API boundary. It does not expose the typed profile template, slots, roles, capabilities, or complete-template instantiator required by D1. No route or receipt is accepted, S-03 remains open, and parity remains `0 example / 16 test-only / 0 absent`. Accept a narrow additive R1-A1 binding API before D1; route enrollment and R2–R5/D2–D3 remain pending. |
| Controller S-04 | Current driver shares /tmp/_cabol_example.uplc; recursive discovery and signal/descendant cleanup are not fail-closed; bare executable resolution is wrong. | P1; open; lode/FULL-COMPLETION-STATUS.md:41. |

## 5. Frozen dependency graph and provisional invariants

The dependency graph is frozen as follows:

~~~
S-02 ───────────────────────────────┬── CardaLog L-C3 (native only)
                                   └── Karda K2 (FC live routes)

PasCard P0 ──► P1 ─┐
AdaBasic P0 ─► P1 ─┼──► accepted prerequisite-profile registry
CardaLog P0 ─► P1 ─┤              ▲
Karda P0 ────► P1 ─┘              ├── accepted L-C3 profile facts
                                  └── accepted K2 profile facts

accepted registry ─► R1 typed parser, nominal IDs, and closed profile authority
accepted R1 typed binding API ─► D1 generic manifest/discovery/path engine
                              ─► D2 bounded supervision and cleanup

R1 ─► R2 artifact-group origin/bytes/digests
   ─► R3 typed runtime input/outcome
   ─► R4 cost and serialization states
   ─► R5 pure bundle comparison/publication

R2–R5 + accepted D2 ─► D3 live serial/parallel/race/clean-rebuild integration

all accepted prerequisites ─► evidence-ready matrix and follow-on work orders
                           ─► later, separate 16-cell promotion goal
~~~

This is the corrected acceptance DAG from the preserved cleared-context Sol
review at
`lode/critical-review/four-language-prerequisites-architecture-2026-08-13/sol-xhigh-review.md`.
It removes two cycles in the original goal text. The prerequisites goal closes
only an accepted registry over routes that exist and pass P0/P1/L-C3/K2. It
does not pre-accept planned cell routes reserved for the promotion goal.
Receipt R5 compares already captured validated bundles; it does not run live
commands. Live serial, parallel, same-target, and clean-rebuild identity moves
to D3 and must use the single qualified driver.

Provisional route invariants, before final profiles:

1. A candidate route must name the human source, selector, language version,
   purpose, parser/checker/domain-IR/backend path, and exact artifact group.
2. Route selection must use accepted semantic shape or an explicitly recorded
   bounded specialization. A source name or literal alone is not a public
   semantic proof.
3. A promoted cell must have the exact cardinality above, separate canonical
   runtime inputs, positive and negative outcomes, one located invalid source,
   origin-bound receipt, strict runtime classification, and byte determinism.
4. Publication is all-or-none for UPLC, compact UPLC, map, Flat states, and
   receipt. Failed commands preserve pre-existing sentinels.
5. Public artifact output is separate from status; external commands use bounded
   argv execution; Uncosted and Unavailable remain typed facts.
6. `LanguageId`, `LanguageVersion`, `RouteProfileId`, `CellId`, `Purpose`,
   `Operation`, and optional specialization/configuration are separate nominal
   types. A route profile owns its complete argv template, outputs, route
   provenance, exit policy, and capabilities. No checker may infer identity
   from a fixed argv position.
7. Final executable prerequisite profiles are deferred until the relevant
   P0/P1 and L-C3/K2 gates pass. Missing cell routes remain planned profiles
   for the promotion goal and cannot satisfy executable or receipt gates.

The accepted prerequisite-profile registry is therefore a later milestone. It
is not the current JSON registry: the checker intentionally requires
`public_command: null` for every test-only cell
(scripts/test/family/check_language_sample_parity.py:753-803). The current
parity checker also assumes a fixed selector position and cannot represent
AdaBasic's nested command family; D1 and the registry must use opaque profile
IDs and complete argv templates instead.

## 6. Bounded work-order index

Every implementation slice below is bounded to one ACL and one reviewable
commit or small commit series. Frontend slices are assigned to a Luna
middle-manager. That manager must load glm-lane, dispatch GLM in the matching
isolated worktree, wait, inspect the complete diff, run the lane Make gate, and
obtain Sol review before reporting PASS. The controller does not implement
frontend paths. This is the mandatory middle-manager sequence in
.grok/skills/glm-lane/SKILL.md and its protocol.

| ID / owner | ACL | Positive gate | Negative gate and stop condition | Required review |
|---|---|---|---|---|
| S-02 / controller | src/backend/residual_sc_fragment.{ml,mli} and focused backend tests only | Reject non-constructor, wrong tag, arity 0/1/3; retain canonical tag 1/arity 2 and FC01/03/05 positives; decode once; fresh private binders; compact <50,000, pretty <=120,000; full backend/FE/family/PluC gates | Any size/structural/private-name failure, false green, or missing decoder path stops S-02 and retained-context dependents | Fresh Sol xhigh after focused and full gates |
| P-P0 / Luna→GLM PasCard manager | /Users/angerman/Projects/zw3rk/cabol-pascard: src/pascard, test/pascard, examples/pascard | Negative/positive type, immutable-input, flow, determinism, fixture-aware Make tests; make test-pascard, make examples-pascard, make check-pascard | Any frontend ACL breach, test theater, or remaining accepted invalid assignment stops PasCard route work | Manager review plus fresh Sol xhigh |
| A-P0 / Luna→GLM AdaBasic manager | /Users/angerman/Projects/zw3rk/cabol-adabasic: src/adabasic, test/adabasic | Repeated assignment, duplicate/missing enum, trailing-ACCEPT controls; make test-adabasic, make examples-adabasic | Any checker/evaluator disagreement or unapproved breaking-scope change stops AdaBasic route work | Manager review plus fresh Sol xhigh |
| C-P0 / Luna→GLM CardaLog manager | /Users/angerman/Projects/zw3rk/cabol-cardalog: src/cardalog, test/cardalog | Z.t boundary tests, comment/mode independence, located numeric/I/O errors, no partial artifact; make test-cardalog, make examples-cardalog | Any machine overflow, mode ambiguity, uncaught diagnostic, or partial output stops CardaLog route work | Manager review plus fresh Sol xhigh |
| K-P0 / Luna→GLM Karda manager | /Users/angerman/Projects/zw3rk/cabol-karda: src/karda, test/karda | stdout parses as UPLC, status only on stderr, forward-reference eval, fail-closed rows, controlled I/O, bounded argv PluC; make test-karda, make examples-karda | Any stdout contamination, silent row loss, shell execution, or nondeterministic gate stops Karda route work | Manager review plus fresh Sol xhigh |
| P-P1 / same PasCard manager | PasCard ACL above | Atomic staged UPLC/map/blueprint, source/map identity, v2 version, bounded process, sentinel preservation | Any mixed-generation/partial bundle or wrong provenance stops registry inclusion | Sol xhigh artifact/process review |
| A-P1 / same AdaBasic manager | AdaBasic ACL above | Exclusive bundle lock, two-producer race, last SHA-256 manifest, map rollback, sentinel preservation | Any mixed-generation bundle or MD5 release identity stops registry inclusion | Sol xhigh artifact/process review |
| C-P1 / same CardaLog manager | CardaLog ACL above | C-P0 transactional route/version/map/process hardening | Any partial publication, wrong route label, or unbounded external process stops accepted CardaLog profiles | Sol xhigh artifact/process review |
| K-P1 / same Karda manager | Karda ACL above | K-P0 transactional route/version/map/process hardening | Any partial publication, wrong route label, or unbounded external process stops accepted Karda profiles | Sol xhigh artifact/process review |
| R1 / controller receipt | New controller-owned harness paths only; no FE ACL writes | Accepted prerequisite-profile registry and strict typed raw-byte receipt parser reject unknown/duplicate/wrong fields and nominal swaps | Any caller-created profile authority, free-form digest, path-dependent identity, or mixed-generation acceptance stops receipt | Sol xhigh receipt trust-boundary review |
| R2 / controller receipt | Same receipt ACL | Origin-bound artifact group binds exact source/artifact/map bytes, lengths, SHA-256, and publication generation | Any forged digest/length, path dependence, or partial publication stops | Sol xhigh artifact-group review |
| R3 / controller receipt | Same receipt ACL | Typed runtime input and strict Success Unit/actual Failure/evidence-error states | Any unsupported/non-unit false green or vector lending stops | Sol xhigh runtime-boundary review |
| R4 / controller receipt | Same receipt ACL | Typed cost units/status and distinct raw Flat, validated Flat, double-CBOR states | Any fabricated measurement or state conflation stops | Sol xhigh receipt review |
| R5 / controller receipt | Same receipt ACL | Pure comparison and atomic publication over already captured validated bundles | Any byte/digest/source/map mismatch or live process execution in the receipt layer stops | Sol xhigh identity review |
| D1 / controller driver | New controller-owned driver paths only | One generic profile-ID-driven engine with checked recursive NUL manifest, omission/unexpected-file detection, relative/absolute paths, and private outputs | Any shared /tmp artifact, fixed-position selector inference, unchecked discovery, or omission false green stops | Sol xhigh driver trust-boundary review |
| D2 / controller driver | Same driver ACL | Bounded child/descendant supervision, HUP/INT/TERM, timeout, cleanup, no parent signalling | Any parent signal, stale child, timeout leak, or cleanup race stops | Sol xhigh driver review |
| D3 / controller integration | Receipt and driver test ACLs only | Qualified driver feeds exact raw receipts to R1; serial/parallel/same-target/clean-rebuild identity passes | Any second runner, unparsed receipt, byte mismatch, race, or cleanup failure stops live evidence | Sol xhigh integrated trust review |
| L-C3 / CardaLog manager after S-02 | CardaLog ACL above | Exact strict outcome classifier, per-witness reference/retained agreement, independent mutation sensitivity | Any collapsed outcome or reference OR retained gate stops CardaLog native-showcase only; it neither closes nor blocks flagship FC routes | Fresh Sol xhigh required |
| K2 / Karda manager after S-02 | Karda ACL above | Accepted additive eval --fixture/cost --fixture, bounded Data/JSON, status-dominant process, cleanup/concurrency, FC05 optimization or reviewed no-win | Any legacy variant/diagnostic drift, stale ScriptInfo, unbounded parse, or failed full gate stops | Fresh Sol xhigh required |
| Promotion later / four Luna managers | Isolated FE ACLs only; never this controller tree | All prerequisites accepted; per-cell human source, public route, exact vectors, invalid source, receipt, determinism; atomic state change | Any missing slice leaves every affected cell test-only; no promotion in Stage 0 | Fresh Sol integrated review, then final promotion review |

No slice may change `test/family/language_sample_parity.json` cell states in
Stage 0. Planned cell routes remain distinct from accepted executable
prerequisite profiles. The sixteen-cell promotion is a later deliverable.

## 7. Supplied fresh baseline

The manager supplied the following serial baseline. The accidental concurrent
Dune-lock failures are orchestration noise; the serial rerun is authoritative.

| Check | Outcome |
|---|---|
| make test-language-sample-parity-self-test | exit 0, PASS |
| make test-language-sample-parity-audit | exit 0 |
| make check-language-sample-parity-generated | exit 0 |
| make test-language-sample-parity | exit 2, expected RED: 0 example / 16 test-only / 0 absent |

These target definitions are verified at Makefile:213-226. The completeness
checker intentionally reports RED while any cell is not example
(scripts/test/family/check_language_sample_parity.py:1270-1284). This baseline
does not change any cell state.

## 8. Stage 0 conclusion

Stage 0 is a red inventory, not parity. It establishes the exact source
boundary, current route candidates, current Make omissions, vector deficit,
defect owners, dependencies, and bounded review gates. It does not claim that
any language is complete, that any provisional selector/version profile is
final, or that any of the sixteen required cells is a public example.
