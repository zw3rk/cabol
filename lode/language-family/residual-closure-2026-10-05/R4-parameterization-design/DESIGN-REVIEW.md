# Parameterization substrate design review — R4 stage 0

reviewer: GLM-5.3 (parameterization substrate design review, fresh context, 2026-10-12)

Scope: RESIDUAL-CLOSURE 2026-10-05 goal §0.4 / §5 — the 583-bullet
parameterization census class gets a substrate design review (controller +
GLM-5.3) BEFORE any FE dispatch, "a wrong design there poisons four
languages." This dossier is the design-first work order's foundation. All
claims below were re-verified against HEAD this session unless marked
otherwise; every count is reproducible from the described regex method.

---

## 0. Facts verified (not trusted from the brief)

1. **No apply machinery in the substrate.** `grep -ri
   "applyscript|apply_script|scriptparam|script_param"` over
   `src/kernel`, `src/backend`, `src/cps`: **0 hits**. Confirmed.
2. **No UPLC reader.** `src/uplc/uplc_pp.ml` is print-only; there is no
   textual-UPLC parser anywhere in-tree, and `src/backend/pluc_process.mli`
   exposes transport/size/cost only — no apply. A standalone "apply an
   already-compiled `.uplc`" verb would require building a UPLC parser
   first. This is a design-shaping fact (see §3, option i-b).
3. **The corpus**: 154 units under
   `examples/corpus-idiomatic/cardano-2026-08-29/`, each with a
   LIMITATIONS.md (154/154 present).
4. **The census provenance of "583"**: the goal's 583 is the
   GAP-ANALYSIS-2026-10-02 §1 overlap-count (regex bullet-hits, classes
   overlap, "a frequency signal, not a partition"). The campaign's own
   disjoint census (`residual-closure-2026-10-05/census-stage0.json`)
   counts `script-parameterization` = **222** (cabol 53, pascard 30,
   adabasic 48, karda 60, cardalog 31); `higher-order-callbacks` = 25
   (stage-0; 28 at R1-exit). My independent broader sweep (§1) lands at
   **593** — reproducing the ~583 magnitude — so the controller's number
   is honest under its stated method.
5. **Register tails confirmed at R3 exit** (LANGUAGE-READINESS.md header,
   2026-10-12): CBL-40, PAS-25, ABA-34, KRD-28, CLG-27. All five tails are
   *purpose-boundary* entries; nothing in any register sanctions a
   parameter channel. The five parameter-relocation laws are CBL-30(3),
   PAS-21(3), ABA-24(3), KRD-19(3), CLG-19.3 (STYLE-GUIDE.md lines 784,
   2109, 407, 1574, 1229 respectively), each: *relocate to the decoded
   datum by default; where that changes the policy, use the language's
   disclosed-placeholder alternative (cabol `VALUE SPACES`, pascard
   56-zero const, cardalog clauseless deployment fact) or record the gap
   (adabasic/karda have NO placeholder alternative — no sanctioned
   identity-literal spelling, ABA-16 / KRD-12, FAM-2 open decision).*

---

## 1. Taxonomy with counts (own regex, broader than the controller's)

Method: every `- ` bullet in every language section of all 154
LIMITATIONS.md; gate on a parameter-subject regex (validator/policy/script/
compile-time/build-time/applied/contract parameter, the five relocation-law
cites, `payeesData`, apply_parameters, typedValidator,
DataParameterizedValidator, or parameter+{relocat|placeholder|deployment|
instantiat|curry|no surface form|...}); exclude governance-action noise
(`ParameterChange`, `UpdatePoolParameters`, unused positional `_redeemer`
arity notes). Primary sub-shape precedence (b) > (c) > (a), so counts are
near-disjoint; boundary blur is disclosed (a bullet like CU-087-cardalog
names both scalars and callbacks — it counts once, as (b)). Full
classification: per-bullet rows retained by the controller on request.

**Total: 593 parameterization-class bullets across 132 units.**

| sub-shape | cabol | pascard | adabasic | karda | cardalog | TOTAL | units |
|---|---|---|---|---|---|---|---|
| (a) compile-time script parameters | 107 | 106 | 72 | 108 | 62 | **455** | 128 |
| (b) higher-order callbacks / user-defined parameterized subroutines | 17 | 9 | 8 | 13 | 18 | **65** | 18 |
| (c) config-data carriers (payload type has no locked home) | 6 | 23 | 13 | 13 | 18 | **73** | 50 |

Cross-checks: (b) at 65 under a strict callback-subject regex; the
GAP-ANALYSIS's broader 109 additionally sweeps list-helper/recursion gaps
(CU-043/CU-045-style) that the disjoint census assigns to their own
classes. Both magnitudes agree on the concentration (§1b). (a) at 455 vs
the disjoint census's 222: the delta is the relocation-law citations,
instantiation notes and placeholder spellings my wider net admits — same
phenomenon, wider mesh.

### 1a. Sub-shape (a) — compile-time script parameters, 455 bullets

The dominant homes recorded inside these bullets (a bullet can name
several):

| home today | bullets | meaning |
|---|---|---|
| datum relocation (CBL-30(3) default) | 130 | already dispositioned; spending rows where the output datum can carry the param |
| WS / const placeholder (VALUE SPACES, 56-zero, 64-hex) | 135 | fail-closed until deployment substitutes — the class a real carrier unlocks |
| contract-parameter / documentation-only / recorded-not-relocated | 101 | named parameter in comments/banner only (karda "contract parameters", cardalog clauseless facts) |
| instantiation note (placeholder instance, one-instance-rendering) | 45 | a concrete instance was chosen or demanded |
| parametric-schema / hash-per-instance | 15 | the script identity itself is per-instantiation (CU-227 "parametric policy rendered as one instantiation"; CU-148 "each deployment instantiates a distinct program") |
| redeemer relocation | 2 | the param rides the redeemer instead |

**84 of the 455 name identity-literal blocking** (PolicyId / key-hash /
credential / script-hash with no sanctioned literal spelling) — the
intersection with the credential-identity census class and FAM-2.

Direct beneficiaries of a compile-time carrier (placeholder +
instantiation + parametric-hash homes, no datum/redeemer home): **148
bullets**; the contract-param-only remainder: 45; the datum-home 130 are
already terminal by relocation and need nothing.

Most-load-bearing units (bullet count, then centrality):
**CU-057** (fluidswaps, 10), **CU-138** (plutus-apps escrow, 9 —
EscrowParams target list), **CU-031** (simple-wallet scalus, 8),
**CU-148** (plutus-apps pubkey, 8 — hash-per-instance exemplar),
**CU-021** (htlc aiken, 7 — secret/expiration/owner), plus the named
exemplars **CU-104** (opshin lp-minting: "2-arg minting shape =
parameter + context ... deployment-time substitution replaces opshin's
apply_parameters currying"), **CU-111** (opshin simple-script: "Script
tree parameter ... instantiated statically"), **CU-052** (cip-113: four
validator parameters, minting path, no datum to relocate to).

### 1b. Sub-shape (b) — higher-order callbacks, 65 bullets / 18 units

Concentration: **CU-086** (parameter-validation, 10 —
`validator_function`/`parameter_serialiser` caller-supplied fns),
**CU-087** (utxo-indexer, 10 — `validation_logic`, the coercer),
**CU-085** (merkleized-validator, 9 — callback applications), **CU-088**
(linked-list, 9 — `nonce_validated` one-time-authorization parameter),
**CU-084** (transaction-level-minting, 8 — the `mint_validator`
fn(Redeemer, Dict<AssetName,Int>)->Bool callback), **CU-083**
(withdraw-zero-stake, 7). These six units carry 53/65 bullets; the
remaining 12 are single-bullet user-defined-subroutine notes (CBL-25
inlining disclosures, e.g. CU-058, CU-108's `derive_nft_name`).

**CC-0238 posture: CONFIRMED by the counts.** Every load-bearing (b)
bullet's blocking form is a *function-typed* parameter
(`fn(...) -> Bool`, caller-supplied serializer, coercer) or a
parameterized-library pattern whose body is not in the translated file at
all (CU-084: "the arbitrary policy executes at the coupled minting
endpoint"). No data-valued parameter carrier can host a function value
without inventing an interpreter surface — which CC-0238 forbids and the
goal's §5 restates ("do not invent interpreter surfaces"). The honest
terminal remains re-derivation of concrete first-order instances. The
opshin/Aiken "parameter + context" 2-arg shapes are NOT in this class —
their parameters are Data — they are (a) and ARE served by a compile-time
carrier.

### 1c. Sub-shape (c) — config-data carriers, 73 bullets / 50 units

The blocking form is the payload's TYPE, not the channel: the parameter
exists and a home (usually datum) was considered, but the home cannot
spell the payload. Exemplars: **CU-026** (payment-splitter scalus, 5
bullets — `payeesData` List of payee key-hash byte strings: "no locked
home; KRD-19(3) datum relocation needs an unattested list-typed
constrType field"; cardalog: "variable-length list has no datum field
form"), **CU-025** (aiken twin, 3 — `script_hashes` list),
**CU-144/CU-145** (multisig signatory SETS — "set-typed datum field
unevidenced", PAS-15(10)), **CU-113** (wrapping — ByteArray payload, "no
variable-length PIC"), **CU-152** ("no AssetClass/ByteString datum field
type declarable"), **CU-153** (3). Pascard leads (23) because PAS-15(10)
pins datum field types to PaymentKeyHash/Integer; cabol is lowest (6)
because `USAGE DATA` raw-Data fields already absorb most payloads.

Key observation for the design: a **raw-Data compile-time parameter
bypasses the datum-field-type registers entirely** — the payload never
needs a datum field spelling, it is applied Data consumed through the
existing destructuring family (`data-constr-tag`,
`data-constr-field-{int,bytes,data}`) or per-language equivalents. Sub-
shape (c) is therefore served by the same carrier as (a), not by datum
schema work.

---

## 2. Substrate state — how a script reaches UPLC today

Pipeline (all five languages converge here):

```
surface file ──(per-language parse/check)──► CPS program
   Cps_builder.program ~name ~params ~body
   ──► Backend_input.t {program; field_strategy; language_id; purpose; ...}
   ──► Compile.compile_from_cps  (CPS optimize → WF → codegen → UPLC
                                  optimize → structural → print → sourcemap)
   ──► Backend_artifacts.t {uplc_program; uplc_text; source_map_v3;
                            build_fingerprint; residual_mode; ...}
```

- **CLIs**: cabol `compile` (src/cli_args.ml, src/cabol.ml; plus eval/plan
  report verbs); pascard `parse|check|compile` (src/pascard/pascard_main.ml);
  adabasic `parse|check|compile` (src/adabasic/adabasic_main.ml, legacy
  retire guard); karda `check|plan|audit-normalize`
  (src/karda/karda_tooling.ml — `command = Plan | Audit_normalize`,
  report emitters `karda.c8.plan.v1`-style JSON/text, not lowering);
  cardalog `check|plan` (src/cardalog/cardalog_main.ml:726, tooling
  `cardalog.c8.plan.v1`). `plan`/`audit-normalize` are REPORT commands —
  nothing today lowers a parameter.
- **Entry convention**: every frontend finalizes with `params := [ctx]`
  — pascard lower.ml/datum_bound/reward_cred/value_predicates, karda
  fc01_cps.ml and constr_dispatch_impl.ml (plan.context_var), the
  residual/enrolled fragment builders (src/backend/residual_sc_fragment.ml,
  enrolled_sc_fragment.ml). PasCard's locked fixture spells it in the
  surface: `params ctx: PlutusV3.ScriptContext;`
  (test/family/locked_fc01/family_vesting_claim.pascard), and its AST pins
  the header to exactly one ScriptContext argument (ast.ml
  `script_argument`; single `context_name`).
- **Codegen is already curried**: `Uplc_codegen.generate_validator_program
  params body` (src/uplc/codegen_textual.ml:509) wraps the body in one
  UPLC `Lambda` per param, and `Cps_validator.validate_program`
  (src/cps/cps_validator.ml:92) treats `prog.params` as the program
  boundary. **A multi-param entry is expressible in the backend today;
  the single-context shape is a frontend admission convention, not a
  backend limit.** This is the seam a compile-time parameter binds at.
- **Where the script's identity comes from**: nowhere in the compiler.
  The compiled validator is a one-argument lambda over `ScriptContext =
  Constr 0 [TxInfo; Redeemer; ScriptInfo]` (src/kernel/
  script_context.mli:20); redeemer and datum ride INSIDE the context
  (SpendingScript = Constr 1 [TxOutRef; Maybe Datum]); the S-02 purpose
  gate dominates the body (src/backend/purpose_gate.mli). Own identity —
  the minting CurrencySymbol in ScriptInfo, script credentials in
  TxInfo — arrives from the CONTEXT at runtime: FAM-2 ("one typed
  identity rule expressed through native syntax",
  GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal:223).
  Identity literals are unsanctioned (ABA-16/KRD-12 open decisions;
  pascard's 56-zero const and cabol's `VALUE SPACES` are disclosed
  instantiation placeholders, not sanctioned literals). Deployment hash
  is over the finalized artifact (`build_fingerprint`; pluc size
  metrics); there is no hash-after-apply concept because there is no
  apply.

## 2a. Where a parameter COULD bind — the four options

**(i) Compile-time lambda + apply** — declare leading parameter binders;
apply Data values at plan/deploy; the instance is the deployable
artifact and the hash is the hash of the applied term.
  - Two variants. **(i-a) compile-time application from a sidecar**: the
    parameter VALUES ride a deployment file supplied to the compile
    invocation; the compiler emits the applied instance directly (leading
    binders substituted, only `ctx` remains). No UPLC reader needed; one
    compile per instance; exactly matches how the corpus artifacts
    already think ("deployment-time substitution"). **(i-b) standalone
    apply verb over a saved .uplc**: requires a textual-UPLC parser that
    does not exist (§0.2); strictly more surface for the same semantics.
    Defer (i-b); land (i-a).
  - Binder-order law: parameter binders are LEADING; application removes
    leading binders; the deployable instance always ends with exactly
    `[ctx]` as the final binder, because the V3 ledger applies the single
    context argument to the script.
  - FAM-2: intact — parameters are deployment configuration supplied
    OUTSIDE the artifact (sidecar), never identity literals spelled in
    source; owning-policy identity still arrives only from the context.

**(ii) In-datum config** — params ride the spending datum. Zero
substrate change; this IS CBL-30(3)/PAS-21(3)/ABA-24(3)/KRD-19(3)/
CLG-19.3, already the dispositioned state for the 130 datum-home (a)
bullets. Cannot serve: non-spending purposes (no datum — CU-104, CU-052,
CU-111 minting paths), rows where relocation changes the policy
(trust-model refusals: CU-037 seed utxo_ref "would let the datum holder
redefine the state-token identity"; CU-081/CU-149 cardalog "added fields
would be state-rewritable"), and sub-shape (c) where the payload type has
no datum field spelling.

**(iii) Context/reference-input config** — params ride reference inputs.
Overlaps the reference-input census class (122 disjoint bullets / 122
stage-0 overlap-hits) and adds an FAM-2 dependency (locating "the config
UTxO" needs own-policy identity, an open decision) plus runtime datum
parse cost. Serves nothing (i)+(ii) don't already cover for corpus
closure. Leave to the reference-input R4 lane; parameterization must not
build on it.

**(iv) Per-language surface declaration** — how each register would
SPELL a parameter list (needed by (i) regardless of carrier choice;
current tails and natural additive spellings):
  - cabol (tail CBL-40): a new preamble section, e.g.
    `SCRIPT-PARAMETERS. 05 POOL-NFT-CS USAGE DATA.` — leading binders
    above the LINKAGE boundary; consumption through the existing
    data-constr family. (CBL-41 would sanction.)
  - pascard (tail PAS-25): the typed `params` header already exists in
    the locked surface shape — extend admission to further typed params
    (`params ctx: PlutusV3.ScriptContext; fee: PaymentKeyHash;`), types
    from the evidenced set, plus a raw `Data` param type to serve (c)
    past PAS-15(10). (PAS-26.)
  - adabasic (tail ABA-34): `PARAMETER` is today a pre-lock dossier
    sketch (CU-019 adabasic bullet cites ABA-20); ABA-35 would sanction
    the section in the division structure with typed or raw-Data names.
  - karda (tail KRD-28): artifacts already carry named "contract
    parameters" documentation-only (CU-062, CU-161); KRD-29 sanctions a
    parameter block (constrType-typed or raw `0b`-style untyped names,
    matching CU-084's "parameters are untyped" record).
  - cardalog (tail CLG-27): the natural spelling is the declared
    deployment fact (CLG-10 constant-fact lineage, CU-111's
    "deployment-extended clauseless relations"): `param fee_pkh/1`
    facts registered at deployment. NOTE: cardalog's runtime-fact
    identity (CU-225 "identity arrives via regime/treasury reference
    datums at runtime") makes compile-time baking a genuine per-language
    posture question — see §6.

---

## 3. Blast radius per option

**(i-a) compile-time application from sidecar — RECOMMENDED.**
Touched:
  - `src/backend/backend_input.ml(i)` — carry the ordered parameter
    declaration (names) and the applied value list (raw Data) or the
    explicit "declared, unvalued" audit mode.
  - `src/backend/compile.ml` — emit the applied instance (substitute
    leading binders as applied constants; final binder `ctx` only),
    plus the unapplied curried form as an audit artifact when requested.
  - `src/backend/backend_artifacts.ml(i)` — record a parameter digest
    (sha256 over the canonical sidecar) and applied-vs-unapplied mode
    next to `build_fingerprint`.
  - NEW `src/backend/apply_params.ml` (or fold into compile) — the
    substitution pass itself; runs before UPLC optimize so constant
    folding treats params as constants (O3 interactions are then the
    EXISTING optimizer's determinism, already law-bound byte-deterministic).
  - `src/uplc/codegen_textual.ml` — likely unchanged (multi-lambda
    already); may add binder spans for sourcemap.
  - CLIs: `--params <sidecar>` on cabol/pascard/adabasic compile; karda/
    cardalog plan gains a params section (their compile routes per
    CLG-25/KRD lock states).
  - Per-language frontends: the (iv) admissions (five register entries).
  - Tests: value-level instance semantics (applied instance accepts the
    param-derived behavior), located refusals for malformed sidecars
    (arity mismatch, unknown param name, non-Data value), determinism
    golden (same sidecar → byte-identical instance), additive-only
    proof (no-sidecar compiles byte-identical to today).
Breaks-if-wrong:
  - Hash instability: if the applied instance's optimization depends on
    anything but (source, sidecar), instance hashes become
    irreproducible. Mitigation: determinism law + param digest in the
    envelope + "the applied instance is the only deployable artifact"
    (never compare hashes against a mentally-applied unapplied form).
  - FAM-2 breach: if a language admits parameter literals IN SOURCE, the
    placeholder class mutates into fabricated identity. Mitigation:
    values live only in the sidecar; register law states it.
  - Additive-only breach: only if a frontend re-interprets an EXISTING
    form (e.g. pascard widening `script_argument` semantics for current
    programs). The new forms must be fresh spellings; existing artifacts
    compile identically (test-provable via the locked fixtures + 516-row
    sweep).
  - CIP-0171/envelope drift: additive JSON fields only; old readers
    ignore.
Serves: (a)'s 148 direct-beneficiary bullets + most of the 45
contract-param-only remainder + all of (c) via raw-Data params.
Leaves to recorded posture: (b) entirely; the datum-home 130 stay as
already-dispositioned relocations (no forced re-expression — protection
law §0.7); reference-input patterns stay with their own class.

**(ii) in-datum — status quo, no work.** Serves only what it already
serves. Blast radius zero. Wrong only if made mandatory (it cannot serve
no-datum purposes).

**(iii) reference-input config — NOT recommended this stage.** Blast
radius: reference-input reads (a separate 122-bullet class) + own-policy
identity (FAM-2 open) + per-language views. Wrong-design risk: couples
two census classes and bakes a config-locating convention before
identity literals are decided.

**(iv) surface declarations — required adjunct of (i).** Blast radius:
five frontend grammars + five register entries + style-guide sections
(controller-owned files). Wrong only if lanes invent idioms
independently — the exact "poisons four languages" failure. Mitigation:
the design-first WO pins the shared carrier contract (ordered raw-Data
params, leading binders, sidecar outside the artifact, applied-at-compile)
and the five register texts are drafted centrally with the lanes
implementing, not designing.

---

## 4. Recommendation

**Primary carrier: option (i-a) — compile-time parameter application
from a deployment sidecar, with (iv)'s five additive per-language
spellings declaring the parameter list; (ii) remains the recorded
default where it already applies; (iii) is left to the reference-input
lane; (b) closes by CC-0238 recorded posture (confirmed, §1b).**

In three sentences: the codegen already emits curried entries and every
frontend pins `params := [ctx]` by convention, so the smallest honest
carrier is to let a deployment sidecar supply raw-Data values for
declared leading parameters at compile time, emitting an applied
instance whose hash is the deployable hash — no UPLC reader, no
interpreter surface, FAM-2 untouched because values never appear in
source. This serves the 148 direct (a) beneficiaries, most of the 45
documentation-only remainder, and all 73 (c) bullets (raw-Data params
bypass the datum-field-type registers), while the 130 datum-home bullets
and the (b) class keep their existing terminal postures. The residual
risk concentrates in register discipline — the shared carrier contract
and all five register texts must be drafted by the controller BEFORE any
FE dispatch, or four languages drift.

**Staged landing order:**

- **R4-P0 (controller, substrate-only):** parameter-binding core.
  Backend_input param fields; substitution pass; instance + audit-mode
  artifacts; envelope param digest; determinism + binder-order laws
  written into the WO; value-level tests; additive-only proof (locked
  fixtures byte-identical; full sweep HOLD). No FE changes yet.
- **R4-P1 (five FE lanes, one worktree each, additive surface spellings
  per (iv)):** CBL-41 / PAS-26 / ABA-35 / KRD-29 / CLG-28
  implementations + per-language tests + REGISTER PROPOSALS (numbers
  assume sibling races; controller assigns finals). CardaLog's lane also
  answers the baking-vs-runtime-fact posture question (§6) with
  evidence.
- **R4-P2 (corpus re-expression):** residual rows only (102-class
  survivors + accepted-pending-route rows that flip mechanically);
  rewrite artifacts to consume parameters where the source's shape is
  parameterized, with provenance; LIMITATIONS bullets sharpen from
  "no locked home" to the new form or to a named residual reason. The
  516 accepted rows are untouched (goal §0.7) — their disclosed
  deviations stand as history.
- **R4-P3 (posture lane):** CC-0238 recorded-posture re-derivation notes
  for the six (b) units, with the counts above as evidence; no surface
  change.
- **census re-run at campaign close: expected DROP** (recorded
  parameterization limitations finally measure capability) — consistent
  with goal §0.9.

**Design-first WO skeleton (mission bullets, controller-pasteable):**

1. Substrate (controller, R4-P0): extend `Backend_input.t` with an
   ordered `script_params : (name * Data option) list`; when all valued,
   `Compile.compile_from_cps` emits the APPLIED instance (leading
   binders substituted pre-optimize; final binder `ctx`; byte-determinism
   law unchanged); when declared-unvalued, emit the curried audit form
   with a located warning that it is not deployable; record
   `params_digest` + `applied` mode in `Backend_artifacts.t`; NEW
   substitution pass + malformed-sidecar located diagnostics (arity
   mismatch / unknown name / non-Data); tests: instance semantics,
   determinism golden, no-sidecar byte-identity, fixture pins.
2. Sidecar contract: JSON, one file per deployment, `{"params": [{"name":
   "...", "data": <cbor-hex or canonical data literal>}]}`, order =
   declaration order; names must match the artifact's declared list
   exactly; unknown or missing names are hard located errors; the file
   is referenced by CLI flag, never inlined into source.
3. FE lanes (R4-P1, one per language, additive-only): declare parameters
   per the shared contract — cabol `SCRIPT-PARAMETERS` preamble section
   (USAGE DATA names); pascard typed `params` header extended (evidenced
   field types + raw `Data`); adabasic sanctioned `PARAMETER` section;
   karda parameter block (untyped or constrType names); cardalog declared
   `param name/1` deployment facts with the baking-vs-runtime posture
   decided by evidence; each lane ships value-level tests (param consumed
   end-to-end through the applied instance), located refusals, sweep
   hold-or-improve, fixture pins, REGISTER PROPOSAL.
4. Register law (drafted centrally, applied by controller): parameters
   are deployment configuration from the sidecar; never identity
   literals in source (FAM-2 unchanged); the applied instance is the
   only deployable artifact and its hash is the deployment hash;
   datum-relocation remains the default disposition where it does not
   change policy (CBL-30(3) lineage unchanged — the parameter channel is
   the alternative for no-datum purposes and policy-change refusals).
5. Explicitly out of scope: standalone apply verb over saved .uplc
   (needs a UPLC reader — record as non-goal), function-typed parameters
   (CC-0238 posture), reference-input config (owned by the
   reference-input class), any re-expression of accepted rows.

---

## 5. Risks

1. **FAM-2 / trust-model blur (highest).** 84 (a)-bullets already block
   on identity literals; a parameter channel is one flag-day away from
   smuggling policy-ids and key-hashes into source. The register law
   must be explicit (sidecar-only values; identity still from context),
   and reviews must check artifact sources for fabricated identity even
   when a sidecar exists.
2. **Hash/envelope instability.** Applied instances must be
   byte-reproducible from (source, sidecar, config); the O3 force-raise
   rule for residual artifacts could make audit-form and instance differ
   structurally in confusing ways. Law: never hash the unapplied form;
   envelope carries params_digest; determinism goldens in P0, not later.
3. **Four-language idiom drift (the goal's own warning).** If FE lanes
   design spellings independently, the carrier fragments (typed vs
   untyped, datum-shaped vs raw) and the corpus census becomes
   un-comparable across languages. The WO must pin the shared contract
   and central register drafts; lanes implement and propose amendments,
   never invent.
4. **Protection-law friction in re-expression.** Enthusiastic P2 lanes
   rewriting ACCEPTED rows to use parameters would breach §0.7. Scope P2
   to residual rows mechanically (coverage.jsonl disposition filter).
5. **CardaLog semantic fit.** Compile-time baking cuts against its
   runtime-fact identity (CU-225); forcing it could produce a CLG entry
   that misdescribes the language. A recorded "declared-fact convention,
   baking optional" posture for cardalog is acceptable output of P1.
6. **Scheduler/load.** P0+P1 add compile-mode tests; heavyweight builds
   stay `-j 1` serialized per the standing host-load law.

## 6. Open questions for the controller

1. Sidecar value format: canonical CBOR-hex Data vs a small JSON data
   literal grammar? (Recommend CBOR-hex — unambiguous, matches ledger
   serialization; the JSON shell only carries names/order.)
2. Do typed parameter declarations (pascard/adabasic) type-CHECK sidecar
   values at compile time in P1, or is typing surface-only with raw-Data
   binding everywhere and type checks deferred? (Recommend: surface-only
   in P1; a typed-check pass is a cheap later additive.)
3. CardaLog: bake deployment facts at compile (uniform carrier) vs keep
   runtime-fact convention with parameters as declared-fact posture?
   (Recommend deciding inside the cardalog P1 lane with evidence, per
   risk 5.)
4. Is a later standalone apply verb (i-b) wanted for off-chain workflows
   (needs a textual-UPLC parser), or is compile-time application the
   permanent product shape? (Recommend: record non-goal now; revisit
   only when an off-chain apply consumer exists.)
5. Should accepted-pending-route rows whose ONLY gap becomes
   parameterization be re-swept in P2 or left to the campaign-close
   census re-run? (Recommend P2; the census DROP then lands at close as
   the goal expects.)
6. Karda untyped parameters (`0b`-style) vs constrType-typed: the corpus
   record says "parameters are untyped" (CU-084 karda) — confirm the
   KRD-29 draft keeps untyped as the sanctioned default with constrType
   optional.

---

*Method note: bullet counts derive from a regex classification over the
154 LIMITATIONS.md files (parameter-subject gate + noise exclusions +
sub-shape precedence b>c>a), run 2026-10-12; per the GAP-ANALYSIS method,
classes are frequency signals, not partitions. Substrate claims cite
file:line where load-bearing. The classification rows
(/tmp-classified.jsonl equivalent) can be regenerated from the described
regexes on request.*
