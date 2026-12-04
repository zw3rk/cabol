# XL REPORT — the certifying, voting, and proposing purpose boundaries

Lane: **XL** (cardalog certifying/voting/proposing) · Worktree
`../cabol-xl-res01` · Branch `family/xl-res01` (base = controller HEAD at
dispatch `320b75b98`, ≥ the R2-exit, includes wave-1 and WO-R3-XL) · Work
order `lode/language-family/residual-closure-2026-10-05/work-orders/WO-R3-XL.md`
· Common laws `work-orders/COMMON-LAWS.md` · Implementing worker:
GLM-5.3-Flash · 2026-10-08.

## 1. Summary

Cardalog now has sanctioned **certifying**, **voting**, and **proposing**
boundaries on the ML wave-1 minting idiom (the ML machinery is the exact
template): three reserved relation families for the three remaining script
purpose heads, shipped into the checked `cardano_plutus_v3` registry
(`src/cardalog/cardano_relations.ml`) with **zero grammar changes** — every
new form is an ordinary exact `pred` declaration plus ordinary goals on the
pre-lock checkable surface:

| Purpose (ScriptInfo shape, `src/cps/transform.ml:5409-5411`) | Relation | Exact declaration | Reads |
|---|---|---|---|
| CERTIFYING `Constr 3 [Integer, TxCert]` | `cert_kind/1` | `(integer::out) is semidet` | the TxCert constructor tag the CertifyingScript carries (which certificate kind) |
| CERTIFYING | `cert_pubkey_credential/1` | `(payment_key_hash::out) is semidet` | the certificate's credential payload when it is a pubkey credential |
| CERTIFYING | `cert_script_credential/1` | `(script_hash::out) is semidet` | the certificate's credential payload when it is a script credential |
| VOTING `Constr 4 [Voter]` | `voter_role/1` | `(integer::out) is semidet` | the Voter constructor tag (which role voted: committee-hot / DRep / stake pool) |
| VOTING | `voter_pubkey_credential/1` | `(payment_key_hash::out) is semidet` | the voter's key payload when it is a pubkey-domain payload |
| VOTING | `voter_script_credential/1` | `(script_hash::out) is semidet` | the voter's key payload when it is a script credential |
| PROPOSING `Constr 5 [Integer, ProposalProcedure]` | `proposal_action/1` | `(integer::out) is semidet` | the GovAction constructor tag the ProposalProcedure carries (which governance action) |
| PROPOSING | `proposal_deposit/1` | `(integer::out) is semidet` | the proposal's lovelace deposit |

WO mission coverage (all three purposes SHIP — none is a recorded posture):

1. **The policy leg** — per purpose the head views read exactly the payload
   the WO names: the certificate (which cert kind, its key — the V3 TxCert
   kinds carry exactly one credential payload, so the pubkey/script split is
   the XR `reward_*_credential` kind idiom), the voter (which role, its key),
   and the proposal (governance action, deposit). Per-purpose gated: a
   wrong-purpose context (no certifying/voting/proposing fixtures)
   materializes zero rows for every family view — the clause fails, the
   validator rejects (tested value-level on concrete fixtures at both
   routes). FAM-2: a source fact defining any family relation is the located
   `CLOG-E2508` reserved-definition refusal (tested at 2:1). Malformed uses
   (wrong arity/type/mode/determinism/multiplicity, malformed fixture tags,
   malformed credential width) are **located** diagnostics at exact spans
   (tested).
2. **Fail-closed wrong-purpose + malformed ScriptInfo** — the GEN-10
   residual route already banked the six-purpose gate (tag + exact field
   count, `src/backend/purpose_gate.ml:22-28`); the lane's group-(d) tests
   pin it per purpose at this HEAD: `purpose(certifying).` /
   `purpose(voting).` / `purpose(proposing).` each compile a residual
   artifact whose matching V3 ScriptInfo accepts, whose other five purpose
   contexts reject, and whose malformed ScriptInfo (wrong field count)
   rejects fail-closed.
3. **Compile stays CLOG-LOCKED-ROUTE** — compile is untouched; the locked
   surface (`src/cardalog/locked_surface.ml`) is untouched; the locked
   route's non-spending-purpose refusal remains the QR-banked posture. The
   lane's terminal state for lowering is the **recorded posture, already
   banked** (CLG-25; the ML report §1.3 wording applies verbatim) — no
   compile code changed.

Files touched (ACL `src/cardalog/`, `test/cardalog/`, + this report):

| File | Change |
|---|---|
| `src/cardalog/cardano_relations.ml` / `.mli` | the eight relation kinds, exact signatures, validation/duplicate codes (`CLOG-E3022..E3071`), the pairing guards (`CLOG-E3040`/`E3059`/`E3072`), the malformed-fixture laws (`CLOG-E3073..E3076` + the shared `CLOG-E2513` width law), fixture validation + materialization (kind/role/action tag rows; credential rows by payload kind; deposit row), `typed_tuple_matches` arms, table re-verification, the three boundary limitations + explain lines, `analyze_source ?certifying_cert ?voter ?proposal_procedure` |
| `src/cardalog/reference_runtime.ml` | eight `table_for_name` arms (match-only addition) |
| `test/cardalog/test_governance_boundary.ml` + dune stanza | new — 20 value-level tests (see §3) |
| `test/cardalog/test_ox_h11_installed_client.ml` | `cardano_relations.mli` digest re-pinned through the test's own pipeline (`dune build @install`, md5 of the installed mli; verified `installed == source`), the ML block extended with the XL block; assertion strength unchanged (the same exact-digest pin) |

Commits (on `family/xl-res01`):

1. `2f8d4ae48` — residual-closure(XL): cardalog certifying/voting/proposing purpose boundary relations
2. (this commit) — lane report

## 2. Semantics table

| Form (surface spelling) | Arguments / types | Return | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|
| `cert_kind(K)` | `integer::out` | the TxCert constructor tag the CERTIFYING ScriptInfo carries | the `~certifying_cert (kind, credential)` fixture materializes exactly one typed Set row `[Integer kind]` (the tag as the fixture states it); goals bind it like any semidet context view | absent fixture (non-certifying/absent context) → zero rows → the clause fails (fail-closed, never a fabricated certificate); negative kind tag `CLOG-E3073`; wrong-shape declarations `CLOG-E3022..E3026`; duplicate `CLOG-E3027`; fixture without the family `CLOG-E3040` |
| `cert_pubkey_credential(P)` / `cert_script_credential(S)` | `payment_key_hash::out` / `script_hash::out` | the certificate's credential payload under the view's kind | the fixture's credential payload canonicalizes to its decoded 28-byte value (the same value a quoted literal decodes to) and materializes one row on the matching kind's view only | wrong-kind view → zero rows (the XR wrong-kind law — the clause fails, never a cross-kind payload); malformed payload width `CLOG-E2513`; wrong-shape declarations `CLOG-E3028..E3032` / `CLOG-E3034..E3038`; duplicates `CLOG-E3033` / `CLOG-E3039` |
| `voter_role(R)` | `integer::out` | the Voter constructor tag (which role voted) | the `~voter (role, key)` fixture materializes exactly one `[Integer role]` row | absent fixture → zero rows; negative role tag `CLOG-E3074`; wrong-shape declarations `CLOG-E3041..E3045`; duplicate `CLOG-E3046`; fixture without the family `CLOG-E3059` |
| `voter_pubkey_credential(P)` / `voter_script_credential(S)` | `payment_key_hash::out` / `script_hash::out` | the voter's key payload under the view's kind | the fixture's payload canonicalizes to its decoded 28-byte value; a stake-pool voter's bare pool key hash is the same 28-byte pubkey-domain bytestring at the ScriptInfo data level, so it rides the pubkey view (disclosed in the registry limitation and §7.1) | wrong-kind view → zero rows; malformed payload width `CLOG-E2513`; wrong-shape declarations `CLOG-E3047..E3051` / `CLOG-E3053..E3057`; duplicates `CLOG-E3052` / `CLOG-E3058` |
| `proposal_action(A)` | `integer::out` | the GovAction constructor tag the ProposalProcedure carries | the `~proposal_procedure (action, deposit)` fixture materializes exactly one `[Integer action]` row | absent fixture → zero rows; negative action tag `CLOG-E3075`; wrong-shape declarations `CLOG-E3060..E3064`; duplicate `CLOG-E3065`; fixture without the family `CLOG-E3072` |
| `proposal_deposit(D)` | `integer::out` | the proposal's lovelace deposit | the same fixture materializes exactly one `[Integer deposit]` row | absent fixture → zero rows; negative deposit `CLOG-E3076` (a deposit is a Coin); wrong-shape declarations `CLOG-E3066..E3070`; duplicate `CLOG-E3071` |

Fixture law (analyze-time, located): each purpose fixture is admissible
exactly when ANY relation of its family is declared, else the located
pairing error (`CLOG-E3040` certifying / `CLOG-E3059` voting / `CLOG-E3072`
proposing, at the program's declaration span, the ML `CLOG-E2979` shape);
credential payloads ride the shared 56-hex width law (`CLOG-E2513`,
canonicalized to the decoded payload exactly like the XR/ML fixture
values, so a quoted typed constant joins bytewise); a negative
kind/role/action tag or deposit is `CLOG-E3073..E3076` at the declaring
statement's span. All 55 assigned codes (`E3022..E3076`) were verified
unused repo-wide, including `lode/`, before assignment (gap walk over the
sorted used-code set: `GAP: 3022..3104` free at this lane's fork).

**Design-constraint compliance.**

- *Carrier (the register names the carrier idiom — the wave-1 lane shows
  it)*: the checked registry, the exact ML idiom. The locked route is
  untouched.
- *FAM-2*: every identity (certificate, voter, proposal) comes from the
  context fixture only; a source fact defining any of the eight relations
  is the located `CLOG-E2508` reserved-definition refusal (tested at 2:1).
- *Per-purpose gating, fail-closed wrong-purpose*: a spending-shaped
  context (no purpose fixtures) leaves every family view at zero rows — the
  same policy module accepts under its purpose's fixture and rejects
  without (tested value-level and on the residual route).
- *Additive-only*: zero grammar/lexer changes; locked surface untouched;
  the cardalog corpus sweep is exit-identical per row to the base run AND
  to `sweep-r3w1-final.jsonl` (§5); the full-tree failure set reproduces
  the recorded 17-signature base with no NEW surviving signature (§3). A
  corpus grep found zero occurrences of the eight new reserved names in
  `examples/` and `test/family/` outside the new test, so no corpus row
  could regress by reserved-name takeover — and none did.

## 3. Test evidence

All commands serialized (`-j 1`, shared dune cache, `DUNE_CACHE=enabled`,
`direnv exec .`), run in this lane at the lane HEAD.

- **Build**: `dune build -j 1` → **exit 0**. (`dune build @install -j 1`
  → exit 0, for the digest re-pin.)
- **New suite**: `dune exec test/cardalog/test_governance_boundary.exe` →
  `Ran: 20 tests in: 0.12 seconds. OK`. Coverage: (a) check-positive
  minimal modules for all eight relations; (b) value-level accept/reject —
  the cert head binds kind tag and pubkey payload (asserted
  `External_typed` provenance), the script view binds script payloads, the
  wrong-kind case rejects, the voter head binds role and key, the pool
  voter rides the pubkey payload domain (disclosed modeling pin), the
  proposal head binds action and deposit, absent fixtures leave every view
  at zero rows, the wrong-purpose case (the same certifying policy under a
  spending-shaped context) rejects, the credential joins a quoted
  `payment_key_hash` constant bytewise (uppercase spelling, lowercase
  fixture payload) and a mismatch rejects, FAM-2 refuses a source
  `cert_kind/2.` fact at 2:1; (c) located diagnostics — the full five-code
  signature matrix for `cert_kind` at exact spans (`CLOG-E3022`@2:6,
  `E3023`@2:16, `E3024`@2:25, `E3025`@2:33, `E3026`@2:41), arity pins for
  the other seven relations at the name span (`E3028`/`E3034`/`E3041`/
  `E3047`/`E3053`/`E3060`/`E3066`@2:6), the `proposal_deposit`
  determinism pin (`E3069`@2:40 — a `det` deposit would turn an absent
  fixture into an error class instead of a fail-closed clause failure),
  fixture-without-declaration `E3040`/`E3059`/`E3072`@1:1, malformed
  fixture tags `E3073..E3076`@2:1, malformed credential width
  `CLOG-E2513` (message: "must be exactly 56 hexadecimal characters"),
  cross-nominal variable `CLOG-E2004`; (d) the residual route per purpose
  on concrete V3 ScriptContext data: `purpose(certifying).`,
  `purpose(voting).`, `purpose(proposing).` each compile a residual
  artifact (`Backend artifacts residual_mode = Residual`); the matching
  ScriptInfo **accepts**; all five wrong-purpose contexts **reject**; a
  malformed ScriptInfo (field count truncated: 1 field for
  certifying/proposing, 0 for voting) **rejects** fail-closed.
- **Whole directory, forced** (the QR round-2 ruling's gate):
  `dune test -j 1 --force test/cardalog/` → **exit 0**, zero
  `FAILED`/`Error` lines, 61 per-runner `OK` blocks — including the new
  governance suite (`Ran: 20 tests … OK`), the sibling minting suite
  (`test_minting_boundary`, `Ran: 22 tests … OK`), and the banked six-way
  purpose-gate suite (`test_gen10_context_purpose`, `Ran: 7 tests … OK`).
- **Full tree**: `dune test -j 1 --force` → exit 1. All **17 recorded
  base signatures reproduce** (`a4g-fc05-residual:12`,
  `adabasic-installed-api:0/1/8`, `constant provenance:6/7`,
  `CPS producer seams:0/1/10/11/12/13`, `flagship-envelope:5`,
  `lsp_compile_helper:5`, `pascard-pc03-installed-api:0`,
  `test_blaster_theorem_keywords:2`, `threshold-v2:15`). Four
  out-of-record outcomes appeared under `--force` and were **all
  discriminated** (the WO's one-rerun law), none surviving as a lane
  break:
  1. `Equivalence Tests:3:vesting_equivalence` — failed in the forced
     run, **OK on the targeted rerun**
     (`dune exec ./test/equivalence/test_equivalence.exe` → `Ran: 15
     tests … OK`): flake.
  2. `reg-c07-lexer-columns:16` — failed in the forced run, **OK on the
     targeted rerun** (`Ran: 17 tests … OK`): flake.
  3. `Midnight backend:36` (official direct external proof tool
     lifecycle) — timed out in the forced run and in the targeted
     full-suite rerun (`Timeouts: 1`), but **passes at the base commit
     run in isolation** and the `test_midnight.exe` binaries at base
     `320b75b98` and at lane HEAD are **byte-identical**
     (md5 `d19ecadf3edc6cd86ea65dbf7643c38a` both); the suite does not
     link `cabol.cardalog` (its dune stanza libraries are
     `cabol_parser cabol_common cabol_validation cabol.midnight
     midnight_test_support ounit2 str unix`). The case runs ~590 s
     against a 600 s per-test timeout (the stanza comment: "the heavy
     midnight lifecycle cases exceed the parallel runner's 600s per-test
     timeout") — wall-clock noise at the timeout boundary, not a lane
     break.
  4. `GENERATED-PROPERTY-FAILED property=generated-model-invalid-renderers
     seed=51888 iteration=0` — deterministic (the suite's fixed seed
     `0xCAB0` = 51888), **reproduces byte-identically at the base
     commit** (`/tmp/xl-base-proof` worktree at `320b75b98`:
     `./_build/default/test/property/test_generated_properties.exe` → the
     same `GENERATED-PROPERTY-FAILED` line), the executable is
     **byte-identical** at base and HEAD (md5 `58f5265856231e373825b0ac2c
     197fdf`), and the suite links `cabol.parser cabol.common
     cabol.midnight` — no cardalog. A pre-existing failure that only
     surfaces under `--force` (the stage-0 base record was captured with
     plain `dune test`); not a lane break.

## 4. Fixture pin check

`shasum -a 256` before (lane start) and after (lane HEAD) — **identical**:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route behavior at this lane's base (the QR-wave record): the five locked
fixtures PASS their routes. Route exits and stdout, before → after —
**identical at every row** (real CLIs, the built executables run by
`_build/default/…` path; in this nix shell `dune exec cabol` resolves to a
PATH banner tool, the XR report's recorded pitfall):

| Command | Before | After |
|---|---|---|
| `cabol.exe parse …cabol` | 0 — `Successfully parsed …` | 0 — byte-identical stdout |
| `pascard_main.exe parse …pascard` | 0 — `name: FamilyVestingClaim …` | 0 — byte-identical |
| `adabasic_main.exe parse …abas` | 0 — `contract: FamilyVestingClaim …` | 0 — byte-identical |
| `karda_main.exe check …karda` | 0 — `ok: …` | 0 — byte-identical |
| `cardalog_main.exe check …clog` | 0 — `cardalog.locked.manifest.v1` manifest | 0 — byte-identical manifest |

## 5. Sweep delta check (WO constraint: 154 rows hold)

`python3 scripts/test/family/route_sweep.py --langs cardalog`:

- At the lane base (before any edit), out to `/tmp/xl-base-sweep.jsonl`:
  `sweep: 154 rows HOLD 154 IMPROVE 0 REGRESS 0 / cardalog HOLD 154
  IMPROVE 0 REGRESS 0`.
- At the lane HEAD, out to `/tmp/xl-post-sweep.jsonl`: **`sweep: 154
  rows HOLD 154 IMPROVE 0 REGRESS 0`** — 0 REGRESS, the WO gate.
- Per-row `current_exit` comparison (scripted): post vs base run —
  **zero diffs**; post vs the WO-named reference
  `sweep-r3w1-final.jsonl` (154 cardalog rows) — **zero diffs** (the
  reference's recorded exits are reproduced exactly at this HEAD).

## 6. Purpose-boundary retirement claim

- Census class **"Non-spending purposes"** is now **closed for cardalog at
  the checked-relation level for all six purposes**: rewarding (XR, CLG-22),
  minting (ML, CLG-26), and as of this lane certifying, voting, and
  proposing (CLG-27 below) — each with its purpose-head identity read
  (FAM-2), its payload views, and fail-closed wrong-purpose semantics on
  both the reference route and the residual purpose gate.
- What remains open (unchanged postures, not touched by this lane): (a) the
  public CLI lowering route — the families check and reference-execute;
  residual UPLC lowering for locked modules stays the CLG-25
  recorded-with-design posture; (b) the locked-surface in-head spellings
  (`certifying_script(...)` etc. beside `spending_script(...)`) — still the
  QR-banked located refusal, pending-route, unchanged; (c) the GEN-10
  record-view directive route (`residual_sc_surface.ml`) still wires
  spending/minting only — its non-spending refusals are the banked located
  posture (the always-accept purpose skeletons for all six purposes are
  the GEN-10 route's banked surface, `test_gen10_context_purpose`).

## 7. Uncertainties / findings

1. **The stake-pool voter rides the pubkey payload domain.** A V3
   `Voter.StakePoolKeyHash` carries a bare 28-byte key hash, not a wrapped
   Credential. At the ScriptInfo data level that is the same
   pubkey-domain bytestring a pubkey credential carries, so the fixture
   models it as `Pubkey_stake` and `voter_pubkey_credential` binds it.
   The registry limitation line and the test
   (`pool voter rides the pubkey payload domain`) pin this disclosed
   modeling; a deployment distinguishing "credential" from "pool key" at
   the type level has no vocabulary for that distinction (recorded as the
   family's granularity, not pursued).
2. **Kind/role/action tags are reported as stated, not validated against
   the V3 constructor tables.** `cert_kind`, `voter_role`, and
   `proposal_action` materialize the fixture's tag. The reference model's
   fixture is host-supplied and the fail-closed law only bounds the
   domain (non-negative); the model does not carry a V3 TxCert/Voter/
   GovAction constructor census to reject a tag no chain shape uses.
   Width-of-trust is the fixture, exactly as the ML mint fixture's
   quantities were. A stricter tag census would be an additive follow-up.
3. **The residual purpose gate validates tag + exact field count; the
   payload decode is the policy-binding legs' demand** (the ML report
   finding 4 wording applies verbatim): the group-(d) malformed pins are
   the truncated-field-count cases, rejected fail-closed by the banked
   gate (`src/backend/purpose_gate.ml:52-115`); a purpose-only
   always-accept skeleton accepts a Certifying ScriptInfo whose TxCert
   field is not a well-formed Constr — the relations that bind the
   payload are reference-model relations and do not lower (CLG-25
   posture). Recorded as the gate's banked scope, not pursued.
4. **Pinned-test update: the `cardano_relations.mli` digest** in
   `test_ox_h11_installed_client.ml` was re-pinned for the eight new
   relation kinds, the three fixture parameters, and the new
   registry/t/limitations fields — disclosed capability flip, identical
   assertion strength (the same exact-digest pin), digest derived through
   the test's own pipeline (`dune build @install`; installed md5
   `a9ad58d56f1bf01464eb17415a685288` verified equal to the source mli).
5. **No codegen impact.** The relations are reference-model semantics with
   no public-CLI lowering change, so the golden/CLI gates are not
   triggered (the WO flags no codegen impact); the forced full-ACL run
   includes the golden/CLI suites unchanged and green.
6. **Design alternatives rejected.** (a) A In-keyed keyed view per
   purpose (e.g. `cert_asset(...)`) — the WO names no transaction-level
   cert/voter/proposal ledger view for cardalog, and inventing one would
   exceed the sanctioned shape; the head + payload views are the WO's
   policy legs. (b) Extending the record-view directive route to the
   three purposes — that route's non-spending refusals are banked
   postures (§6c) and the backend fragment guard type is outside this
   lane's ACL; the GEN-10 route already carries the six-purpose skeletons.
   (c) Separate `det` count views — no WO leg names a count, and the ML
   finding 1 (det turns absent fixtures into error classes) argues
   against inventing one.
7. **`--force` full-tree gate record.** The stage-0 base record was
   captured with plain `dune test`; a `--force` run surfaces four
   additional outcomes (two rerun-recovered flakes, one timeout-boundary
   flake on a byte-identical binary, one deterministic property failure
   that fails byte-identically at the base commit). All four are recorded
   in §3 with their discriminating evidence so the reviewer can check the
   classification without rerunning the 25-minute suite.

## 8. REGISTER PROPOSAL

Verbatim-ready for
`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
(controller applies; this lane does not edit register files).

Amendment to the **CLG-15** gap row (the cardalog bullet in the
per-language gap list):

> **CLG-15 amendment (XL, 2026-10-08) — certifying/voting/proposing
> purpose boundaries (pending-route, checked in the reference model).**
> The "no non-spending purpose constructors" gap no longer holds for any
> purpose at the checked relation level: the imported `cardano_plutus_v3`
> set carries the reserved minting family (CLG-26) and now the reserved
> certifying, voting, and proposing families — `cert_kind/1`,
> `cert_pubkey_credential/1`, `cert_script_credential/1`,
> `voter_role/1`, `voter_pubkey_credential/1`,
> `voter_script_credential/1`, `proposal_action/1`, and
> `proposal_deposit/1` (rule CLG-27 below). The locked-surface in-head
> spellings (`certifying_script(...)` beside `spending_script(...)` in a
> `script_context` head) are still the QR-banked located refusal —
> pending-route, unchanged.

New rule (numbering continues the register's CLG-26; **CLG-27 verified
free at this lane's fork** — the register carries CLG-01..CLG-26; the
controller owns final numbers if same-stage siblings race):

````markdown
### CLG-27 — The certifying, voting, and proposing purpose boundaries:
the certificate, the voter, and the proposal (checked relations,
pending-route)

**DO** state a CERTIFYING, VOTING, or PROPOSING policy with the reserved
purpose-head family — each relation is an exact registry-enforced
declaration, and every identity comes from the transaction context only
(FAM-2), never a literal:

```prolog
pred cert_kind(integer::out) is semidet.
pred cert_pubkey_credential(payment_key_hash::out) is semidet.
pred authority(payment_key_hash::in) is semidet.
authority("3c3c…(56 hex)").                 % the deployment's own authorizer
pred delegate_registered() is semidet.
delegate_registered :- cert_kind(_K),
                      cert_pubkey_credential(P), authority(P).

pred voter_role(integer::out) is semidet.
pred voter_pubkey_credential(payment_key_hash::out) is semidet.
pred committee_voted() is semidet.
committee_voted :- voter_role(_R), voter_pubkey_credential(_P).

pred proposal_action(integer::out) is semidet.
pred proposal_deposit(integer::out) is semidet.
pred funded_proposal() is semidet.
funded_proposal :- proposal_action(_A), proposal_deposit(D), D >= 1.
```

- **Which certificate**: `cert_kind(K)` binds the TxCert constructor tag
  the CERTIFYING ScriptInfo carries; `cert_pubkey_credential(P)` /
  `cert_script_credential(S)` bind the certificate's credential payload
  under its kind (a V3 TxCert carries exactly one credential; the
  wrong-kind view has no row and the policy fails closed). Equality
  against a deployment-declared authority is the CLG-10 fact join over a
  quoted typed constant; the join is **bytewise** on the decoded 28-byte
  payload (uppercase and lowercase hex spellings are the same key).
- **Which voter**: `voter_role(R)` binds the Voter constructor tag
  (committee-hot / DRep / stake pool); `voter_pubkey_credential(P)` /
  `voter_script_credential(S)` bind the voter's key payload. A
  stake-pool voter's bare pool key hash rides the pubkey view (the same
  28-byte pubkey-domain bytestring at the ScriptInfo data level).
- **Which proposal**: `proposal_action(A)` binds the GovAction
  constructor tag; `proposal_deposit(D)` binds the deposit (a Coin —
  non-negative).
- Every view is **semidet** and identity-from-context only: a
  non-matching context materializes zero rows and the clause fails —
  no default certificate, voter, or proposal is ever fabricated.

**DON'T** define any of the eight relations in source (facts or rule
heads are the located `CLOG-E2508` reserved-definition refusal), DON'T
expect a `certifying_script(...)` / `voting_script(...)` /
`proposing_script(...)` head constructor on the locked route (still the
located non-spending-purpose refusal there; the families are the checked
route's spelling), DON'T demand a `det` head view — an absent context
fails the clause, it never reports a default tag — and DON'T span one
variable across an integer tag and a credential nominal (the located
`CLOG-E2004`).
Status: checked and reference-executed; **not yet lowered by a public
CLI route** — artifacts using the families are `accepted-pending-route`
(A6).
````

Minimal DO example (verified in this lane through the library check
surface `Cardano_relations.analyze_source` — the CLG-22/CLG-26 evidence
shape: checks clean, and under a certifying fixture the reference
executor yields exactly one `certified` solution):

```prolog
pred cert_kind(integer::out) is semidet.
pred cert_pubkey_credential(payment_key_hash::out) is semidet.
pred certified() is semidet.
certified :- cert_kind(K), K >= 0, cert_pubkey_credential(_P).
```

DON'T counter-example:

```prolog
% DON'T: fabricate the certificate identity (FAM-2) or cross the
% integer tag nominal with a signer nominal.
cert_kind(2).                              % reserved — CLOG-E2508
clash :- cert_kind(P), tx_signatory(P).    % integer ≠ payment_key_hash — CLOG-E2004
```

— XL lane worker (GLM-5.3-Flash), 2026-10-08.
