# Four-language whole-code remediation plan

**Date:** 2026-08-13
**Audit base:** `5f40788edb7e6ed84c21f1c2f4b8d67dd7d4ad18`
**Controller branch:** `audit/2026-06-17-findings`
**Review archive commit:** `3f170984`
**Scope:** PasCard, AdaBasic, CardaLog, Karda, and their shared compiler seams
**Status:** plan only; no product implementation in this audit

## 1. Outcome

All four languages have useful, real implementations. All four current test
suites and example targets pass. None of the four is the complete language
described by its long-form dossier.

The correct current claim is:

> The repository contains four strong bounded compiler routes over a shared
> Cardano/UPLC substrate. PasCard and AdaBasic have substantial source-language
> fronts. CardaLog and Karda have substantial semantic libraries and exact
> specializations. The full general-purpose language designs remain incomplete.

The historical residual and identity milestones remain valid at their exact
bounded scopes. They must not be read as commercial release readiness or full
language completion.

The repository also contains a real cross-language family corpus. FC00,
FC01, FC03, FC05, and FC07 have source ports in all four languages. This is
useful semantic and test coverage, but it is not yet final-strength public
sample parity: the required FC01/FC03/FC05/native-showcase matrix remains
exactly 0/16 `example`, 16/16 `test-only`, and 0/16 `absent`.

One shared release blocker affects all four languages: current retained
Spending validators do not validate the `ScriptInfo` constructor, arity, and
purpose before business logic. The live programme already records this as
S-02 and authorizes a fail-closed correction without a size-cap increase.

Each language also has at least one independently verified frontend or public
tooling defect:

- PasCard: v1 type/assignment semantics are unsound; source-map publication can
  fail after writing UPLC; v2 artifact version metadata is wrong; public PluC
  calls are unbounded; `make check-pascard` is red.
- AdaBasic: repeated assignment passes the checker but fails in the evaluator;
  enum `SELECT` permits duplicate and missing cases; legacy map failure leaves
  UPLC behind; same-destination canonical publication can mix generations.
- CardaLog: legacy host folding can overflow machine integers and emit the
  wrong validator; comments can select compilation mode; malformed input and
  missing files can escape as uncaught exceptions.
- Karda: stdout compilation appends a status line and produces invalid UPLC;
  the reference evaluator rejects forward references accepted by checking;
  a public table parser silently drops malformed rows; missing files escape as
  uncaught exceptions; a public cost helper builds a shell command.

## 2. Independent review record

Four independent Sol xhigh reviews were run with language-specific,
cleared-context briefs. Each reviewer inspected the complete tracked source,
test, and example tree for one language plus the relevant shared seams. The
PasCard and AdaBasic reviewer slots were then reused with new isolated briefs
for CardaLog and Karda because the collaboration service rejected additional
threads.

The preserved reviews are sources, not instructions:

| Language | Verbatim review | SHA-256 | Bytes |
|---|---|---:|---:|
| PasCard | [`pascard-sol-xhigh-review.md`](../critical-review/four-language-whole-code-audit-2026-08-13/pascard-sol-xhigh-review.md) | `1e75ee4a87d83b014eaf6fe6baabb58710f4f7c8648247e8db40c866c1bf1691` | 28,109 |
| AdaBasic | [`adabasic-sol-xhigh-review.md`](../critical-review/four-language-whole-code-audit-2026-08-13/adabasic-sol-xhigh-review.md) | `c2fe0d3c3c85d5ec9a59d9b503f18338566b4e4096086e4d30b868b0f202f909` | 16,018 |
| CardaLog | [`cardalog-sol-xhigh-review.md`](../critical-review/four-language-whole-code-audit-2026-08-13/cardalog-sol-xhigh-review.md) | `f044a8a68132fab7e459a459e051aea1893954f0e9e247eef677103d354faab7` | 17,422 |
| Karda | [`karda-sol-xhigh-review.md`](../critical-review/four-language-whole-code-audit-2026-08-13/karda-sol-xhigh-review.md) | `3f99c8aeaf28b9fe4200e356de01804d234791342f26773cfdeddf1c1baa4d98` | 15,523 |

The PasCard verbatim file retains five Markdown hard-break spaces from the
reviewer response. `git diff --check` therefore reports those archived lines.
They are not product whitespace defects and must not be edited without
changing the recorded source.

A separate cleared-context Sol xhigh review of the sample-parity dependency
and goal architecture is preserved at
[`sol-xhigh-review.md`](../critical-review/four-language-sample-parity-goal-2026-08-13/sol-xhigh-review.md)
(SHA-256
`9c21b5659d3aab4aed01e02a730868f81b8d889ffc8b939f6ec33d3bef288f88`,
12,832 bytes). It requires a bounded prerequisites goal before the final
sixteen-cell promotion goal.

A fresh cleared-context Sol xhigh review of the “same example contract”
boundary is preserved at
[`same-contract-sol-xhigh-review.md`](../critical-review/four-language-whole-code-audit-2026-08-13/same-contract-sol-xhigh-review.md)
(SHA-256
`23975fcef7ee5658177ca2b4c1aa77b58fd8cc23e8467276b5fdabbb0abf8e97`,
8,231 bytes). It confirms that the four languages share three required
contract families at the source boundary, not one identical example file, and
that no qualified public cell exists yet.

The final cleared-context Sol xhigh review of this audit extension and its
comprehensive successor goal is preserved at
[`same-contract-goal-final-sol-xhigh-review.md`](../critical-review/four-language-whole-code-audit-2026-08-13/same-contract-goal-final-sol-xhigh-review.md)
(SHA-256
`6570336511ce2813103c2635e21db8fd0fec7b2675b417462b786a64bc809012`,
4,211 bytes). It passed the factual boundary, dependency ordering, delegation
law, quartet-atomic promotion rule, and static file/target checks. It did not
rerun heavyweight product suites and does not justify a matrix promotion.

A current-HEAD Sol xhigh follow-up after the final receipt and frontend lane
boundaries is preserved at
[`same-contract-goal-current-sol-xhigh-review.md`](../critical-review/four-language-whole-code-audit-2026-08-13/same-contract-goal-current-sol-xhigh-review.md)
(SHA-256
`5cb337042371f5e334521b515d417a54d3616cd4d464a3961a8f5476942a180a`,
1,374 bytes). It passed the corrected audit, comprehensive goal, durable
CardaLog timeout evidence, clean-room reauthorization rule, exact 0/16 matrix,
and Luna/GLM/Sol delegation boundary. It ran no heavyweight product suites.

A further current-HEAD Sol xhigh source review is preserved at
[`same-contract-goal-refresh-sol-xhigh-review.md`](../critical-review/four-language-whole-code-audit-2026-08-13/same-contract-goal-refresh-sol-xhigh-review.md)
(SHA-256
`c891c97cfb8595aeb2fd10acfc2985cb95f500d3701af9803d1092664c659e80`,
6,643 bytes). It found the additional CardaLog FC01 policy/origin mismatch now
recorded below. Its verdict becomes PASS-scoped for this audit and goal after
that correction; product parity remains Deferred at 0/16 public examples. It
ran no heavyweight product suites.

A fresh review at controller `45bbbe7c7d33` is preserved at
[`same-contract-goal-head45bb-sol-xhigh-review.md`](../critical-review/four-language-whole-code-audit-2026-08-13/same-contract-goal-head45bb-sol-xhigh-review.md)
(SHA-256
`ce282f6516227b3a3668a82b1edc69550aa63061dc09b03ad0554829241073ef`,
11,667 bytes). It independently reran the parity inventory gates, confirmed
the exact 0/16 `example`, 16/16 `test-only`, 0/16 `absent` boundary, and
reviewed the selected FC01, FC03, FC05, and native-showcase routes. It confirms
that there are no missing matrix rows, but no common family has yet crossed
L2/L3/L4. It also requires stronger true-to-form native samples for CardaLog
and Karda, or a narrower honest claim. This is a read-only audit result, not a
promotion.

## 3. Manager verification snapshot

The controller independently ran bounded gates at the audit base.

| Command | Result |
|---|---|
| `timeout 1200 make test-pascard` | PASS; 458 tests |
| `timeout 1200 make examples-pascard` | PASS; one documented fixture-bound skip |
| `timeout 600 make check-pascard` | FAIL; bare fixture glob includes three fixture-injected sources |
| `timeout 1200 make test-adabasic` | PASS; 446 tests and top-level examples |
| `timeout 1200 make examples-adabasic` | PASS; 10 top-level examples |
| `timeout 1200 make test-karda` | PASS; manager log totals 440 tests |
| `timeout 1200 make examples-karda` | PASS; 10 examples |
| `timeout 1200 make test-cardalog` | PASS; 469 tests and examples |
| `timeout 1200 make examples-cardalog` | PASS; 8 examples |
| `timeout 1200 make test-backend` | PASS; 36 + 46 + 24 = 106 tests |
| `timeout 1200 make test-validity-arity-pluc` | PASS; 1 retained PluC matrix test |
| `timeout 1200 make test-family-portfolio` | PASS; 13 tests |
| `timeout 1200 make test-family-native-identity` | PASS; 4 tests |
| `timeout 1200 make test-language-sample-parity-audit` | PASS; current schema truthful |
| `timeout 1200 make test-language-sample-parity` | expected FAIL; 0/16 public cells, all 16 test-only |

The Karda reviewer reported 433 tests from its run. The controller's exact
captured `make test-karda` log sums to 440. Treat the controller log as the
audit snapshot and regenerate future totals mechanically.

Independent manager reproductions also confirmed:

- PasCard `--source-map` can exit 1 after creating UPLC.
- `make check-pascard` fails on `c01_live_case.pascard` before reaching the
  other two fixture-bound files.
- Karda and CardaLog missing-file compilation exits 2 with an uncaught
  `Sys_error`; PasCard and AdaBasic return controlled diagnostics.
- CardaLog host folding of two distinct near-maximum machine integers emits
  `(lam ctx (error))` although their mathematical sum is above threshold.
- The public sample matrix remains exactly 0 `example`, 16 `test-only`, 0
  `absent`, completeness RED.

Post-audit prerequisite review rejected the initial receipt R1-A clean-room
candidate `febbba2f` for installed private-core exposure and an incomplete
profile and nominal boundary. Its final authorized repair, reviewed over
`99b992da6..cb0e4e162`, closed several internal gaps but also failed. It removed
the required installed findlib/native package `cabol.family_evidence`, accepted
leading and trailing JavaScript-style comments as JSON, and made a coherent
located-invalid-source profile unrepresentable through duplicate capability
derivation. The repair budget is exhausted. R1-A remains Deferred; do not
integrate that range or start R1-B, R2-R5, or D1-D3 from it. The complete
review is under `lode/critical-review/receipt-r1-final-2026-08-13/`.

The first PasCard P0-A lane is also Deferred. Its initial GLM dispatch and two
bounded repairs all timed out without a commit. The uncommitted candidate
passes a focused build but fails and hangs in recursive-descent token location,
loses required span and binding identity, and is not mergeable. CardaLog P0-A
R3 was qualified for dispatch, but its first 1,800-second GLM attempt timed out
and left an uncommitted three-file candidate without manager-run candidate
tests or independent review acceptance. These are implementation frontiers,
not reasons to weaken the gates.
Shared S-02 still has no accepted end-to-end commit. Separate staged candidates
and worktree runs are not controller evidence until all four fixture
migrations, identity checks, integration gates, and a fresh Sol xhigh review
pass.

Receipt R1-A remains the first live public-promotion blocker. Preserve the
matrix at 0/16 until a new clean-room candidate and every dependent gate pass.

### Current continuation snapshot (2026-08-13)

At controller `45bbbe7c7d33`, later bounded work narrowed, but did not close,
those prerequisites:

- S-02 is still Deferred end to end. Karda's fixture migration and
  controller-owned native-identity helper have scoped Luna-manager and fresh
  Sol xhigh acceptance, but the four-language integration gate did not pass.
  AdaBasic and PasCard reached honest size/source-map baseline frontiers;
  CardaLog proved the exact `62 -> 59` mapped and `73 -> 76` retained
  transition, but its tooling baseline and full suite remain red. Empty or
  timed-out GLM repairs produced no accepted commits. Do not merge the partial
  S-02 stack or call it PASS;
- all four P0 routes remain Deferred. PasCard exhausted its old bounded lane at
  token-location/span identity. AdaBasic's candidate has route and coverage
  defects. Karda's reference tests do not distinguish the reviewed cardinality
  faults. CardaLog's second clean repair attempt timed out without a commit;
  manager tests then found unsupported `mode: host-fold` syntax in test 193 and
  an invalid untrimmed diagnostic expectation. The dirty four-file candidate
  is forensic evidence only;
- the separately authorized `cabol.common` findlib prerequisite is accepted
  and integrated as `95071975` plus `45bbbe7c`. A private-prefix bytecode and
  native link regression now proves the installed package needs
  `digestif.ocaml` and cannot pass against an ambient fake package. This closes
  packaging only; it is not receipt R1-A acceptance;
- receipt R1-A v2 remains Deferred after two Luna repairs. Repair 2 closed all
  earlier trust-boundary defects except two executable audit probes: its
  undeclared-slot case also omits a declared argv occurrence, and its
  duplicate-slot-ID case also duplicates an argv occurrence. Sol xhigh
  rejected `40abfa63c` because both results depend on validation precedence,
  not isolated mutations. The repair budget is exhausted; do not integrate
  the candidate or start R1-B, R2-R5, or D1-D3. Evidence is under
  `lode/critical-review/receipt-r1a-v2-2026-08-13/`;
- CardaLog L-C3 and Karda K2 remain unclosed at their scoped cells. No public
  sample cell can promote around these prerequisite boundaries.

These narrower results do not change the direct shared-contract answer or the
matrix: `example` remains 0/16, `test-only` remains 16/16, and `absent`
remains 0/16. Future runs must re-audit this snapshot from live HEAD and
preserved evidence rather than assume that an isolated candidate landed.

## 4. Shared-contract sample reality

The family portfolio under `examples/family/contracts/` is the common semantic
baseline. It is stronger than four unrelated example directories, but weaker
than four qualified public product routes.

### Direct answer: do all four languages have the same example contract?

**Yes at the nominal family-source boundary, with partial semantic tests; no
at the normalized-policy or public-product-example boundary.** FC01 and FC03
have cross-four portfolio execution. FC05 has four-language sources but its
shared portfolio currently executes only PasCard. This distinction is part of
the audit claim and must not be collapsed in status summaries.

- FC01 vesting, FC03 2-of-3 multisig, FC05 recovery vault, and FC07 gift have
  human source ports in PasCard, AdaBasic, CardaLog, and Karda.
- FC00 also has four ports, but several routes retain documented teaching or
  honesty limitations.
- FC02 is only a signer approximation in every language. It is not the
  original message-equality policy.
- FC04 and FC06 do not have four-language ports.
- The same *policy* does not mean the same syntax, UPLC bytes, cost, source
  layout, or internal compiler route. Parity requires the same typed semantic
  cases and the same evidence strength while each language remains true to
  its own form.

For the required public matrix, the common contracts are FC01, FC03, and FC05;
the fourth column is deliberately a different language-native showcase. The
authoritative current result remains exactly 0/16 `example`, 16/16
`test-only`, and 0/16 `absent`. Thus, the repository has a genuine common
contract corpus, but it does not yet have one fully qualified public common
sample across all four languages.

The existing common sources must be reused when they are semantically sound.
Creating four new ceremonial copies would not improve parity. A cell can move
from `test-only` to `example` only when its normal public parser/checker/IR and
backend route owns every required typed runtime vector, a located invalid
source, coherent retained artifacts and receipt, strict outcome
classification, and serial/parallel/clean-rebuild identity. Until then, source
presence is inventory evidence only.

#### Four non-substitutable coverage levels

The phrase “the same example exists” is ambiguous unless the coverage level is
named. The audit uses these four ordered levels. A higher level includes, and
does not replace, the lower-level evidence.

| Level | Required fact | Current common-contract result |
|---|---|---|
| **L1 — human source port** | A checked-in, human-readable source file expresses the named policy in each language. | **Yes** for FC00, FC01, FC03, FC05, and FC07. FC02 is explicitly a signer-only approximation; FC04 and FC06 are absent. |
| **L2 — owned compiler route** | The exact checked-in bytes enter that language's normal public parser, checker, typed/domain IR, and backend route. Embedded canonical strings, filename-triggered templates, or an unrelated public example do not count. | **Partial.** FC01 and FC03 have cross-four test routes. FC05 has four-language source material, but the shared portfolio executes only PasCard and stronger evidence is split across language-local exact-specialization tests. Exact source-origin binding is not yet complete. |
| **L3 — normalized live semantics** | All four routes execute the same typed vector IDs and expected outcomes for one frozen policy, with explicit receipt-bound ABI adapters where concrete encodings differ. | **No.** FC01 has a PasCard policy mismatch, FC03 lacks separate duplicate and over-bound observations, and FC05 lacks one common action-dispatch boundary and an exact cross-four unknown-action case. |
| **L4 — qualified public example** | The public example path adds located invalid-source evidence, coherent retained artifacts and typed receipt, strict runtime classification, bounded tools, and serial/parallel/clean-rebuild identity. | **No.** The authoritative matrix is still exactly **0/16 `example`, 16/16 `test-only`, 0/16 `absent`**. |

For the three required common families, the live checked detail is:

| Boundary | FC01 | FC03 | FC05 |
|---|---|---|---|
| **Human source ports** | All four: separate Claim/Refund files plus ports | All four: one threshold port each | All four: separate Claim/Cancel files |
| **Comparable checked semantics** | The family portfolio executes exact checked-in Claim and Refund sources in all four languages. The three Claim observations—mature accept, early reject, and wrong-signer reject—use the Claim artifact; Claim and Refund remain separate compiled artifacts. | The family portfolio executes exact checked-in sources in all four languages, but only 2-of-3 accept and 1-of-3 reject. Separate duplicate-signer and over-bound cases are absent. | The family portfolio executes only PasCard's exact checked-in Claim/Cancel sources. Native-identity tests execute language-local routes for all four, but PasCard/CardaLog use internal canonical sources and AdaBasic/Karda use embedded strings; they are not common-source or public-route evidence and do not test unknown action. |
| **Qualified public product example** | None | None | None |

The exact common-source roots are:

| Contract | PasCard | AdaBasic | CardaLog | Karda |
|---|---|---|---|---|
| **FC01** | `FC01-vesting/pascard/{claim,port,refund}.pascard` | `FC01-vesting/adabasic/{claim,port,refund}.abas` | `FC01-vesting/cardalog/{claim,port,refund}.clog` | `FC01-vesting/karda/{claim,port,refund}.karda` |
| **FC03** | `FC03-multisig-threshold/pascard/port.pascard` | `FC03-multisig-threshold/adabasic/port.abas` | `FC03-multisig-threshold/cardalog/port.clog` | `FC03-multisig-threshold/karda/port.karda` |
| **FC05** | `FC05-vault-claim-cancel/pascard/{claim,cancel}.pascard` | `FC05-vault-claim-cancel/adabasic/{claim,cancel}.abas` | `FC05-vault-claim-cancel/cardalog/{claim,cancel}.clog` | `FC05-vault-claim-cancel/karda/{claim,cancel}.karda` |

All paths in this table are relative to `examples/family/contracts/`. FC00 and
FC07 use the same `<contract>/<language>/port.<ext>` shape. FC02 uses
`port_signer_only.<ext>` beside an explicit `NOT-APPLICABLE.md`; FC04 and FC06
contain only the four `NOT-APPLICABLE.md` frontend records.

The `test/family/language_sample_parity.json` baseline is a historical Phase-0
receipt from `204b14f5...`; the whole-code audit base is `5f40788e...`, and the
controller has advanced again. Future goals must regenerate live paths, counts,
and receipts before promotion. The 0/16 result was rechecked at the addendum
controller state with `timeout 1200 nix develop -c make
test-language-sample-parity-audit` (exit 0). `timeout 1200 nix develop -c make
test-language-sample-parity` exited 2 as designed and listed all sixteen
`test-only` cells. An earlier bare-shell audit invocation exited 2 before the
checker because `digestif` was absent; that was an environment failure, not a
parity result.

The native-identity FC05 routes also expose a concrete ABI difference:
CardaLog uses Claim/Cancel tags 0/1 while Karda uses 1/2. This is allowed only
as an explicit checked, receipt-bound adapter. It is not evidence that the
runtime input bytes are identical.

The target for FC01, FC03, and FC05 is equal **L4 evidence strength** over an
equal normalized policy. It is not textual translation parity. Each source
must remain idiomatic PasCard, AdaBasic, CardaLog, or Karda. Syntax, AST shape,
UPLC bytes, source-map layout, cost, and internal compiler structure may differ
when the semantic vectors and evidence contract agree. The native-showcase
column is deliberately different in policy as well as syntax; only its public
evidence strength is shared.

Every common category must therefore have a stable spec ID, version, component
table, and digest. Each accepted receipt must bind that spec digest, exact
vector IDs, source bytes, ABI adapter, and retained artifact. Policy mutation
controls must show that every required component is load-bearing. Explicitly
declared noninterference, such as FC01's payment amount under the signer-and-time
policy, must also be tested rather than inferred.

Promotion is quartet-atomic per common contract. No one-language success may
be summarized as cross-language parity. A quartet can advance only when all
four exact source paths, route identities, adapters, vectors, artifacts,
receipts, and determinism controls pass together. A failure leaves that whole
quartet `test-only` while independent work on another quartet may continue.

### Semantic normalization is still required

The common-source inventory is not yet a proof that the selected matrix
sources implement one normalized policy. A cleared-context source review found
four concrete gaps that must precede public promotion:

1. The current PasCard FC01 matrix source,
   `examples/pascard/canonical_claim_v2.pascard`, requires
   `ValuePaidToAtLeast(ben, 40)`. The FC01 specification and the four family
   ports define vesting claim as signer plus validity lower bound only. The
   PasCard matrix source is therefore a stronger policy, not currently the
   same FC01 contract.
2. CardaLog's current `compile --flagship fc01` route is also not the checked-in
   FC01 family policy. `src/cardalog/fc01_live_plan.ml` defines the live
   condition from transaction-output sum and validity lower bound and does not
   consume `tx_signatory`, while the matrix names the checked-in signer-plus-
   deadline family source and the route identity names the live-plan modules.
   A registry provenance claim cannot make these two routes equal. CardaLog
   must compile the exact selected source through an idiomatic public route,
   reject the wrong signer, and prove payment noninterference before FC01 can
   normalize across four languages.
3. The FC05 family sources are separate Claim and Cancel programs in every
   language. They do not consume an action value and cannot establish the
   matrix's runtime `unknown-action-reject` case. Existing native routes use
   different dispatch/artifact shapes. Under the current matrix authority, the
   common public contract therefore needs one checked dispatching retained
   artifact (or a public dispatcher at the same validator boundary) per
   language. A two-artifact portfolio plus selector rejection is a different
   schema and cannot satisfy the current runtime vector without a separately
   reviewed and user-approved authority change.
4. Existing action encodings are not uniform. PasCard and CardaLog identity
   evidence uses Claim/Cancel tags 0/1, while Karda uses 1/2. This can be an
   explicit, receipt-bound ABI adapter difference, or it can be normalized by
   an approved route change. It cannot remain implicit while claiming that the
   exact runtime input is shared.

The current family portfolio harness executes FC01 and FC03 across all four
languages, but its FC05 section executes only PasCard. Other FC05 evidence is
spread across language-local and native-identity tests. Some of the stronger
CardaLog/Karda live evidence compiles embedded canonical source rather than the
checked-in family file named by the matrix. Promotion therefore also needs an
origin gate: exact checked-in source bytes must be the bytes passed to the
parser/checker/planner and bound by the receipt.

FC03 also needs two presently missing semantic cases—duplicate signer and
over-bound signer input—run separately from the existing 2-of-3 and 1-of-3
observations. Combined negatives do not prove these cases.

Consequently, the promotion dependency graph now includes an explicit
semantic-normalization gate before the receipt-ready 16-cell plan. That gate
must freeze the policy, artifact/dispatch shape, symbolic vector types, and any
language-specific ABI adapters. Each adapter must be checked against the same
semantic vector and bound in the retained receipt. Evidence-strength work
cannot repair a policy mismatch.

The current comprehensive, paste-ready successor is
[`GOAL-FOUR-LANGUAGE-SAME-CONTRACT-PUBLIC-COVERAGE-2026-08-13.md`](GOAL-FOUR-LANGUAGE-SAME-CONTRACT-PUBLIC-COVERAGE-2026-08-13.md).
It supersedes the separate prerequisite and promotion prompts for one
adequately budgeted run, but retains their hard phase boundary: no cell can
promote until the prerequisite gate passes. It preserves the 0/16 claim
boundary until live receipt-bound evidence permits quartet-atomic promotion.
Its worker law assigns controller and coordination grunt work to Luna,
frontend implementation to GLM through Luna middle-managers, and hard
semantic, trust-boundary, and final reviews to fresh Sol xhigh agents.

| Contract | PasCard | AdaBasic | CardaLog | Karda | Honest status |
|---|---|---|---|---|---|
| FC00 always accept | source port | source port | teaching residual port | teaching residual port | Present in all four; CardaLog, Karda, and PasCard retain documented honesty defects |
| FC01 vesting | claim/refund/port | claim/refund/port | claim/refund/port | claim/refund/port | Real residual programs and shared observations; claim and refund are separate artifacts and use a teaching deadline constant |
| FC02 hello owner | signer-only approximation | signer-only approximation | signer-only approximation | signer-only approximation | Original message-equality policy is not implemented; every lane records `NOT-APPLICABLE` |
| FC03 multisig | 2-of-3 port | 2-of-3 port | 2-of-3 port | 2-of-3 port | Real residual programs with shared positive/negative observations; route remains a privileged specialization |
| FC04 NFT mint | `NOT-APPLICABLE` | `NOT-APPLICABLE` | `NOT-APPLICABLE` | `NOT-APPLICABLE` | No four-language implementation |
| FC05 vault | claim/cancel | claim/cancel | claim/cancel | claim/cancel | Real residual programmes in all four; public sample evidence is incomplete |
| FC06 HTLC | `NOT-APPLICABLE` | `NOT-APPLICABLE` | `NOT-APPLICABLE` | `NOT-APPLICABLE` | No four-language implementation |
| FC07 gift | source port | source port | source port | source port | Shared residual portfolio source exists; it is outside the required 4×4 completion matrix |

The required parity matrix is FC01, FC03, FC05, and one language-native
showcase for each language. Every one of its sixteen cells is currently
`test-only`. “The same example exists” therefore means only that a human or
test source and supporting route material exist. It does not yet mean that the
normal public example target proves the complete contract.

The public-route gaps are asymmetric:

- PasCard has top-level canonical FC01/FC03/FC05 sources, but lacks the full
  public runtime vector, located-invalid-source, retained-receipt, and live
  determinism evidence for each cell.
- AdaBasic keeps the canonical identity sources below `examples/adabasic/identity/`;
  the current non-recursive top-level example target omits them.
- CardaLog and Karda keep FC01/FC03/FC05 human sources in the supplemental
  family corpus, outside their top-level example targets; their ordinary
  examples exercise different legacy or native routes.
- Each language has a native showcase source, but none has the complete public
  positive/negative/invalid/evidence portfolio required for promotion.

Parity must mean equal semantic cases, typed runtime vectors, evidence fields,
and acceptance strength. It must not require identical syntax, output bytes,
costs, or one artificial cross-language language subset.

## 5. True-to-form assessment

| Language | What is true to form now | Principal mismatch |
|---|---|---|
| PasCard | Pascal/Wirth syntax slices, located typed v2 core, nominal forms, branch/case structure, bounded set route | Default v1 is a compatibility DSL with weak typing and lexical shadowing; no unified Pascal semantic core, general modules, SSA locals, source loops, or six-purpose implementation |
| AdaBasic | Case-insensitive structured BASIC, `DIM`, `CONST`, `IF`, `SELECT CASE`, `FOR EACH`, nominal types, definite-assignment framework, explanatory tooling | Legacy teaching DSL and exact canonical templates remain separate; no general BasicCore lowering; several static rules are incomplete |
| CardaLog | Genuine finite relational syntax/checker/planner/reference system with modes, bounds, strata, aggregates, proof provenance, set/bag foundations | Rich language is not generally lowered; public routes are legacy threshold, one native schema, or exact-source flagships; recursion/query/tooling remain partial |
| Karda | Typed table/array vocabulary, named types/axes, Array IR, exact canonical specializations, many residual array builders | Public language is legacy tables plus exact FC routes; generic keyed arrays, lookup/alignment/group/join/fusion, audit-normal form, and C05 batch payout are not one compiled language |

None should be described as fake. None should be described as complete.

## 6. Programme priorities

The work divides into four priority levels.

### P0 — release correctness

1. S-02 canonical `ScriptInfo` validation in shared substrate.
2. CardaLog machine-integer host-fold correction.
3. Karda stdout artifact correction.
4. PasCard v1 type/assignment soundness boundary.
5. AdaBasic checker/evaluator agreement.

### P1 — public compiler and artifact integrity

1. Atomic/fail-closed artifact sets and same-generation receipts.
2. Controlled file and numeric diagnostics on every CLI route.
3. Bounded, argv-based external tool execution.
4. Correct language/route/version/map provenance.
5. Green, meaningful root Make targets.

### P2 — one coherent product route per language

1. Remove name-, literal-, and byte-exact flagship admission as the semantic
   foundation. Retain exact specializations only as checked optimizations.
2. Make each public route pass through its normal parser, checker, domain IR,
   shared semantics, and backend.
3. Give each language one explicit version and selector contract without
   changing defaults until the relevant approval gate passes.

### P3 — complete the language dossiers

1. General non-flagship lowering.
2. Missing type, control, collection, relation, and array semantics.
3. All six Cardano purposes where the dossier still requires them.
4. Complete artifacts, tooling, examples, differential tests, and review.

P0 and P1 are bounded engineering work. P2 and P3 are substantial language
programmes. Do not combine them into one giant implementation lane.

## 7. Dependency order

```text
                    S-02 shared ScriptInfo guard
                       /       |       \
                      /        |        \
      retained live negatives  |    CardaLog L-C3 / Karda K2
                     \         |         /
                      \        |        /
                 shared typed artifact receipt (S-03)
                              |
             recursive/fail-closed example driver (S-04)
                              |
               public sample evidence and 16/16 parity

Independent before S-02:
  PasCard P-P0/P-P1    AdaBasic A-P0/A-P1
  CardaLog C-P0        Karda K-P0
```

S-02 is a prerequisite for claims made by retained ScriptContext evaluation.
It does not block fixing parsers, checkers, reference evaluators, stdout,
filesystem publication, documentation, or host-only arithmetic.

The sample-parity schema has repeatedly failed qualification. Do not restart
M-V3 through M-V8 by copying rejected implementations. First repair the
language/product defects and S-03/S-04. Then freeze a smaller clean-room
receipt/checker architecture against the actual public routes.

## 8. Workstream S — shared substrate and evidence

### S-P0 — canonical Spending `ScriptInfo`

**Owner:** controller substrate.
**Primary ACL:** `src/backend/residual_sc_fragment.{ml,mli}` and focused
backend/family tests.
**Estimated effort:** 3–7 days.
**Risk:** high because the fixed compact/pretty ceilings are already tight.

Red tests first:

1. Wrong constructor tag reaches an accepting business context and must fail.
2. Spending arities 0, 1, and 3 must fail.
3. Non-constructor `ScriptInfo` must fail.
4. Canonical Spending tag 1/arity 2 must retain all current positive outcomes.
5. The matrix must cover all three shared decoder paths and retained
   FC01/FC03/FC05 artifacts in all four languages.

Implementation constraints:

- One closed private validator binding per final fragment.
- Call it after field-2 extraction and before business logic.
- Use the normal freshness allocator; no reused private binder names.
- Fuse the immediate field-head/`unConstrData` chain only when measured.
- Do not raise the strict compact `< 50,000` or pretty `<= 120,000` limits.

Acceptance:

- Focused backend matrix and structural/private-name gates pass.
- `make test-backend`, four FE suites, four example targets, family portfolio,
  native identity, and real PluC validity tests pass.
- Exact artifact deltas are recorded.
- Fresh Sol xhigh review passes.

### S-P1 — typed artifact receipt (S-03 replacement)

**Owner:** controller harness with read-only FE adapters.
**Estimated effort:** 1–2 weeks.
**Prerequisite:** accepted route identities; S-02 for live-context claims.

The receipt must bind, as typed fields rather than prose:

- language, source-language version, route, and purpose;
- exact source path/bytes/SHA-256;
- pretty UPLC, compact UPLC, source map, and exact byte digests;
- runtime input type/digest and strict outcome classification;
- cost state and numeric units when measured;
- raw Flat, validated Flat, and double-CBOR as distinct states;
- compiler/tool versions and clean-rebuild identity.

Reject nominal-slot swapping, path-dependent canonical rendering, wrong
version labels, missing exact retained strings, and free-form evidence fields.

### S-P2 — recursive example driver (S-04 replacement)

**Owner:** controller harness.
**Estimated effort:** 3–5 days.

Required properties:

- checked NUL-delimited manifest;
- recursive discovery with explicit positive, negative, and invalid classes;
- private unique artifact directories;
- no shared `/tmp/_cabol_example.uplc`;
- bare executables resolved once through `PATH`;
- explicit relative and absolute path behavior;
- fail-closed snapshot discovery;
- bounded HUP/INT/TERM handling that never signals the parent test process.

Acceptance includes the complete live corpus, shell syntax, cleanup negatives,
backend/native identity, and fresh review.

### S-P3 — sample parity restart

**Owner:** controller schema/harness, then one FE lane per language.
**Prerequisites:** S-P1 and S-P2; S-P0 for FC retained-context cells.

Retain the target of equal evidence strength, not identical syntax or UPLC.
For FC01/FC03/FC05, use shared typed vectors. For `native-showcase`, use typed
per-language runtime bindings; do not require ceremonial identical input bytes.

Qualification stages:

1. Static typed route registry with exact product-owned profile identifiers.
2. Strict raw-byte receipt parser and origin binding.
3. Bounded supervisor and publication tests.
4. Synthetic matrix through the same public execution path.
5. Real FE lanes and default manifest migration.

No cell is promoted until its public human source, compile route, positive and
negative runtime vectors, located invalid source, retained artifact receipt,
and live determinism all pass. Final state is 16/16 `example`.

## 9. Workstream P — PasCard

All implementation belongs in the isolated PasCard worktree under one
reviewing middle-manager. The controller must not edit PasCard frontend files.

### P-P0 — restore semantic and driver soundness

**Estimated effort:** 3–6 days.

**Current frontier:** Deferred after the initial GLM implementation and two
bounded repairs all timed out without a commit. The rejected worktree candidate
fails and hangs in `nth_token_col` and loses required span and binding
identity. Restart from clean source with a materially different, frozen work
order. Do not copy the candidate or implement the frontend in the controller.

Red tests:

- Boolean local assigned an integer is rejected.
- `ctx` and validator parameters cannot be assigned.
- Uninitialized local use is rejected.
- Branch merge requires assignment on all live paths.
- Ordinary v1 concurrent compilation is byte-deterministic.
- `make check-pascard` has an explicit fixture-aware policy and passes.

Choose and document one short-term assignment contract. The recommended
compatibility repair is to route the Wirth subset through the existing typed
resolver and reject unsupported mutable behavior. Do not pretend lexical
shadowing is Pascal assignment.

### P-P1 — artifact and process correctness

**Estimated effort:** 4–8 days.

- Preflight and stage UPLC/map/blueprint outputs as one fail-closed operation.
- Keep existing output sentinels unchanged on every failed command.
- Propagate the actual source and output names into v1 maps.
- Reject or explicitly mark maps with empty `sources`.
- Derive version from the compiled route; v2 reports version 2 everywhere.
- Replace public `Sys.command` PluC calls with bounded argv-based execution,
  output caps, and verified normal descendant cleanup.
- Define blueprint-without-PluC behavior explicitly; do not report a successful
  release artifact with empty code by accident.

### P-P2 — one typed product language

**Estimated effort:** 3–6 weeks.

- Select one located AST and one checked PasCore.
- Keep v1 compatibility admission explicit.
- Remove magic program names and literal fixture values from route selection.
- Make all name, type, mutability, exhaustion, and flow checks resolver-owned.
- Make parser and lowerer state construction-local.
- Give parse/check/compile/format/explain one consistent version selector.

### P-P3 — dossier completion

**Estimated effort:** 6–12 additional weeks.

- General records, variants, enums, fields, scalar operators, typed functions,
  procedures, and SSA locals.
- Source-declared bounded list/set types and real loop/fold lowering.
- Module/interface/import and schema-lock system.
- Real validators and malformed-purpose tests for six purposes.
- Same-retained-artifact map, manifest, blueprint, cost, Flat, and runtime
  evidence.

## 10. Workstream A — AdaBasic

All frontend implementation belongs in the isolated AdaBasic worktree.

### A-P0 — checker/evaluator agreement

**Estimated effort:** 2–4 days.
**Breaking behavior:** rejection of previously accepted invalid source; record
and obtain confirmation under the project breaking-change rule before landing.

Red tests:

- A second assignment to one `DIM` passes the old checker and fails evaluator.
- Duplicate enum `CASE` labels are rejected.
- Missing enum constructors without a deliberate default are rejected.
- A trailing `ACCEPT` cannot become an accidental missing-case default.
- Checker, evaluator, formatter, and explanation agree on all cases.

Until real SSA assignment exists, reject repeated assignment statically.

### A-P1 — artifact publication and route coherence

**Estimated effort:** 4–8 days.

- Add an exclusive whole-bundle destination lock.
- Test two distinguishable producers targeting the same bundle.
- Publish a SHA-256 manifest last; acceptance requires a matching manifest.
- Reuse staged rollback for the legacy route.
- Ensure legacy `--source-map` failure leaves no new UPLC and preserves any
  existing destination.
- Replace release-significant MD5 identities with SHA-256.

### A-P2 — one explicit language/version family

**Estimated effort:** 1–3 weeks.

- Complete explicit `program` and `contract` command families before changing
  the default.
- Give parse/check/format/explain/compile/eval/cost consistent selectors.
- Assign a real semantic version.
- Preserve legacy behavior until D-A is reconsidered.

### A-P3 — general BasicCore compiler

**Estimated effort:** 8–16 weeks.

- General scalar/function/`IF`/`SELECT`/`REQUIRE` lowering.
- Records, choices, options, sets, bounded lists, and Cardano nominal types.
- Datum/redeemer/context declarations and semantic imports.
- Six-purpose ABI coverage.
- Exact FC templates become checked optimizations, not the only compiler.

LINQ remains a separately deferred feature. Do not insert it into this
correctness programme.

## 11. Workstream C — CardaLog

All frontend implementation belongs in the isolated CardaLog worktree.

### C-P0 — correct the default public route

**Estimated effort:** 3–6 days.
**Compatibility risk:** mode/default behavior is D-C approval-gated.

**Current frontier:** the exact-integer R3 work order passed Sol dispatch
review, but its first 1,800-second GLM implementation attempt timed out. It
left an uncommitted three-file candidate with no manager-run candidate test or
independent source-review acceptance. Diagnose the timeout and restart from
clean source; do not copy or merge the candidate.

Red tests:

- Distinct near-maximum integers must use mathematical, not machine, sums.
- Negative and mixed-sign boundary cases.
- Comments cannot change compilation mode.
- Oversized integers produce located errors, not `Failure("int_of_string")`.
- Missing/unreadable input and unwritable output produce stable diagnostics.
- No partial output on error.

Use `Z.t` throughout language integer semantics. Replace comment substring
mode detection with a parsed directive or explicit selector. Add `--legacy`
before any default migration.

### C-P1 — semantic shape specialization

**Estimated effort:** 3–6 weeks.

- Public rich source follows `Syntax -> Checked -> Planner`.
- Select supported lowerers from checked semantic shape, not exact source
  bytes, names, or constants.
- Preserve current exact FC programs as regression fixtures.
- Complete L-C3 with strict result classification, per-witness
  reference/retained agreement, and independent reference and UPLC mutation
  sensitivity after S-P0.

### C-P2 — relational completion

**Estimated effort:** 8–20 weeks.

- Complete rule-result multiplicity and determinism checks.
- Complete set/bag rule semantics and explicit distinct behavior.
- Support checked aggregate/ground-negation combinations.
- Add bounded positive recursion with termination evidence and real lowering.
- Add source query execution and proof explanation.
- Recheck all off-chain witnesses on-chain.

### C-P3 — tooling and examples

- Uniform parse/check/format/IR/compile/run/test/explain/manifest/blueprint/cost
  commands for the rich language.
- Checked-in native and flagship human examples with both outcomes.
- General source-map and reproducible-path policy.
- Real version and current documentation.

## 12. Workstream K — Karda

All frontend implementation belongs in the isolated Karda worktree.

### K-P0 — public correctness repairs

**Estimated effort:** 4–8 days.

Red tests:

- Compile without `-o`; stdout alone must parse as UPLC.
- Status text goes to stderr when stdout carries an artifact.
- Forward references accepted by checking also evaluate in `Reference`.
- Mixed valid/malformed table text must not drop rows silently.
- Missing/unreadable input and unwritable output have stable diagnostics.
- Public PluC helper passes `apply` as one argv item and is bounded.

Implement topological or memoized reference evaluation while retaining source
order for provenance. Add a result-returning fail-closed table parser; keep a
lossy compatibility wrapper only if explicitly documented.

### K-P1 — finish K2 live tooling

**Estimated effort:** 1–2 weeks.
**Prerequisite:** S-P0 for positive canonical contexts.

- Public live eval/cost without widening the public exhaustive command type.
- Preserve legacy one-argument, `--fixture` filename, plan, audit, default,
  and diagnostic behavior.
- Bound input depth and node count.
- Preserve no-fixture artifact bytes exactly.
- Add integer/status/Data/fingerprint/cleanup/concurrency controls.
- Produce either an accepted FC05 optimization or a measured reviewed no-win
  result.

### K-P2 — decide product identity

This decision must occur before a large implementation:

1. **Exact-specialization product:** keep the current scope and rewrite the
   dossier and product naming to match it.
2. **Keyed-array language:** resume the long-form Karda design.

The review recommends the second only if the project wants a distinct array
language enough to fund it.

### K-P3 — keyed-array completion

**Estimated effort:** 12–24 weeks if selected.

- Compiled lookup and alignment with explicit missing/default policies.
- Real Array Core map/reduce/scan/filter/group/join nodes.
- Fused/unfused/reference differential tests.
- Named-axis and keyed-table guarantees through lowering.
- C05 batch-payout showcase and multi-asset conservation.
- Deterministic audit-normal expansion and cost/cardinality reporting.

Generic K/q/SQL remains a non-goal unless this decision explicitly changes it.

## 13. Cross-language public contract

Before calling any language release-ready, require the same contract:

1. One public version selector across parse/check/format/explain/compile.
2. One retained artifact set per compile.
3. Fail-closed output publication.
4. Actual source identity in maps.
5. Strict runtime classification:
   - accept only `Success Unit`;
   - reject only actual validator failure;
   - `Unsupported` and non-Unit success are evidence errors.
6. Bounded argv-based external tools.
7. Stable, located malformed-input diagnostics.
8. Serial, parallel, and same-destination determinism.
9. Positive, negative, and invalid human examples.
10. Exact claim boundaries for host-fold, fixture residual, retained residual,
    and unavailable evidence.

## 14. Worker and review law

Follow the repository controller/FE split.

- The controller owns shared substrate, harnesses, matrices, integration, and
  status documents.
- Each FE change uses the matching isolated worktree and branch.
- One middle-manager owns one bounded work order and ACL.
- The manager dispatches GLM through the documented `glm-lane` workflow,
  inspects the full output and diff, and independently runs the lane tests.
- No two implementers share one cwd.
- A fresh Sol high/xhigh reviewer audits semantic changes and final claims.
- Dispatcher exit 0 is not acceptance.
- Use TDD: reproduce each defect first; retain positive controls.
- Bound every heavy command. Use Nix/project Make targets.
- Make focused commits. Never add attribution trailers. Never push without
  explicit permission.

Do not dispatch all long-form P3 tracks at once. The near-term programme should
run one controller S-P0 lane plus the four bounded P0 frontend repairs. Large
language-core work begins only after its product-identity decision and work
order are frozen.

## 15. Proposed delivery waves

### Wave R1 — immediate correctness

- S-P0 `ScriptInfo` guard.
- P-P0 PasCard semantic boundary and Make check.
- A-P0 AdaBasic checker/evaluator agreement.
- C-P0 CardaLog integer/mode/I/O corrections.
- K-P0 Karda stdout/reference/table/I/O/process corrections.

Exit: all verified correctness bugs have permanent red/green tests; shared ABI
passes fixed caps.

### Wave R2 — artifact integrity

- P-P1, A-P1, CardaLog/Karda output hardening.
- S-P1 typed receipt.
- Version, map, digest, process, and publication controls.

Exit: every route publishes one coherent, origin-bound artifact set or none.

### Wave R3 — public evidence

- S-P2 recursive example driver.
- Accepted CardaLog L-C3 and Karda K2.
- Human positive/negative/invalid examples.
- Clean-room sample-parity restart.

Exit: 16/16 public example cells or an exact reviewed deferred boundary.

### Wave R4 — coherent language cores

- P-P2, A-P2/A-P3 first slice, C-P1, K-P2 decision.

Exit: each continuing language compiles at least one non-flagship checked
program through its normal general path; exact templates are optional
specializations.

### Wave R5 — dossier completion

- P-P3, remaining A-P3, C-P2/P3, and K-P3 if selected.
- Six-purpose and cross-language corpus expansion.
- Tooling, packaging, LSP decision, human diagnostics study, external review.

Exit: every retained dossier release criterion is implemented, explicitly
removed by an approved scope change, or honestly deferred.

## 16. Decisions requiring explicit approval

No plan item silently grants these decisions:

- D-P: PasCard v2 default or v1 retirement.
- D-A: AdaBasic canonical default or mandatory legacy `END IF`.
- D-C: CardaLog default selector and map-filename policy.
- D-K: Karda default CLI or public package removal.
- Whether AdaBasic repeated assignment is rejected now or supported through a
  new SSA implementation.
- Whether Karda remains an exact-specialization product or resumes the full
  keyed-array dossier.
- Whether the full long-form language dossiers are release commitments or
  north-star research designs.

S-02 canonical Spending validation is already authorized. It does not permit a
cap increase or reuse of rejected prototypes.

## 17. Final acceptance definition

The four-language programme is complete only when:

- no confirmed critical/high compiler correctness defect remains;
- canonical retained validators reject malformed and wrong-purpose context;
- checker/reference/evaluator/lowered semantics agree;
- each language has one coherent public versioned route;
- at least one non-flagship program per language follows the normal complete
  parser/checker/IR/backend path;
- outputs are transactional and receipts are complete;
- all external processes are bounded and status-dominant;
- the recursive human example corpus covers positive, negative, and invalid
  behavior;
- sample parity is 16/16 public or the parity goal is explicitly rescoped;
- live status documents are generated from current evidence;
- a clean checkout passes backend, all four FEs, all examples, family,
  artifact, PluC, and determinism gates;
- a cleared-context integrated-tree review passes;
- tracked state is clean and no push occurred without permission.

Until then, retain the exact bounded-route claims and continue to call the
languages advanced previews or research compilers.
