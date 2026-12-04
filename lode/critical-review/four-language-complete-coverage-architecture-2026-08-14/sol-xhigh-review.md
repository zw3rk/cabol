## Verdict

**HOLD for specification and trust-boundary repair. Do not dispatch FC source implementation from the present specifications.**

The programme direction is sound, but the current goal is not yet a safe implementation specification. It conflates three authorities:

1. the current 16-cell public-example registry;
2. the proposed 32-cell L1–L4 coverage census;
3. the future receipt registry of executable route profiles.

Those must remain distinct until a reviewed migration joins them.

The live public claim remains exactly **0/16 example, 16/16 test-only, 0/16 absent**. No rejected receipt or driver source is present at HEAD, and `40abfa63c` is not an ancestor of HEAD.

## A. Correct dependency order

The active goal’s “typed receipt first” is correct only for the **pure R1-A type and authority boundary**. It is not correct for executable profiles or live receipts.

Recommended DAG:

```text
32-cell schema + frozen policy/ABI/vector decisions
 ├─► fresh pure R1-A types/parser/closed-empty authority
 │     ├─► D1 static manifest/discovery/path engine with empty registry
 │     │     └─► D2 bounded supervision
 │     └─► R2, R3, R4, R5 pure receipt layers
 │
 ├─► fresh S-02 canonical Spending ScriptInfo decoder
 │     ├─► Spending retained-artifact L3 qualification
 │     ├─► CardaLog L-C3 where needed
 │     └─► Karda K2 where needed
 │
 ├─► separate canonical Minting decoder + real mint fixture
 │     └─► FC04 L3 qualification
 │
 └─► per-language P0/P1 and FC source/route work
       L1 source ► L2 exact normal route ► L3 normalized vectors

accepted cell route + relevant P0/P1 + relevant purpose boundary
  └─► reviewed executable profile enrollment

R2–R5 + D2 + enrolled profiles
  └─► D3 live serial/parallel/race/clean-rebuild evidence
        └─► L4
```

Important consequences:

- R1-A does **not** depend on route population. Its accepted registry is deliberately empty (`WO-RECEIPT-R1-CLEANROOM-2026-08-13.md:108-114`).
- D1 depends only on accepted R1 types/API, not R2–R5 or registry population (`WO-DRIVER-D1-CLEANROOM-2026-08-13.md:66-80`).
- L1 and much L2 frontend work do not depend on receipts or S-02.
- Spending L3 does depend on S-02 because the current compiler does not check the runtime ScriptInfo tag (`src/kernel/script_context.mli:36-39`).
- FC04 requires a separate Minting boundary. S-02’s Spending caps and evidence cannot silently certify it.
- Profile enrollment, live receipts, and L4 must wait for accepted routes and relevant P0/P1 gates.
- It is too strong to block every L1/L2 cell on all four languages’ P0/P1 work. Apply these dependencies per route.
- CardaLog L-C3 is documented as native-only and must not become a global FC blocker (`PREREQUISITE-STAGE0-2026-08-13.md:236`).

The older Stage-0 arrow `accepted registry -> R1` is misleading if “registry” means populated executable profiles (`PREREQUISITE-STAGE0-2026-08-13.md:151-160`). The later accepted D1 architecture and live status correctly establish empty-registry R1/D1 first (`FULL-COMPLETION-STATUS.md:40-41`).

There is also a new architecture mismatch: the frozen R1 work order admits only `fc01`, `fc03`, `fc05`, and `native-showcase` (`WO-RECEIPT-R1-CLEANROOM-2026-08-13.md:67-72`). A fresh R1-A work order must decide nominal IDs for **FC00–FC07 plus native-showcase** before implementation.

## B. Manifest decision

**Keep the 32-cell model in a separate, versioned coverage census until receipt/driver acceptance. Do not extend the current v2 16-cell schema in place.**

Evidence:

- The current checker hard-codes `FC01`, `FC03`, `FC05`, and `native-showcase`, with only `example`, `test-only`, and `absent` states (`check_language_sample_parity.py:25-51`).
- It requires exactly 16 cells (`:703-718`).
- A `test-only` cell must have `public_command: null` and no live probes (`:787-803`).
- Its CLI validator assumes a selector at fixed `argv[5]` (`:337-343`), which the accepted driver architecture rejects.
- The manifest explicitly says final parity is not claimed and defines public-example strength, not L1–L4 maturity (`language_sample_parity.json:2-35`).

Extending it would conflate source/route/semantic maturity with public exposure and risk changing the live 0/16 claim.

The authority split should be:

- New `cabol.family-contract-coverage` v1: canonical authority for all tracked example classifications and the 32 canonical cells, including accepted level 0–4, required variants, evidence references, first missing gate, policy/version/digest, normalized vectors, ABI adapter identity, and source/route inventory.
- Existing `cabol.language-sample-parity` v2: frozen authority for the current 16-cell public claim.
- No overlapping fact should be manually maintained in both. After accepted R1/D1/profile architecture, a reviewed migration can derive the legacy public view from the new census or retire it.

This still respects the goal’s “one canonical machine-readable manifest” for the new programme (`active goal:73-79`) without pretending the legacy public receipt has already migrated.

## C. FC00–FC07 semantic findings

### FC00

Specify: **unconditional success after a well-formed SPENDING ABI envelope has been accepted**.

Otherwise “always accepts” conflicts with the global wrong-purpose rejection requirement. Wrong purpose is an adapter failure, not a policy conjunct.

Do not require malformed unused datum or redeemer payloads to reject. Test noninterference instead. Require malformed outer ScriptContext/TxInfo/ScriptInfo shape and wrong purpose to fail.

The current spec has only one happy vector (`FC00.../SPEC.md:3-10`), and current CardaLog/Karda teaching threshold substitutes cannot qualify as L3.

### FC01

The separate Claim and Refund architecture is acceptable only if the manifest models them as required variants and the cell level is the minimum accepted level across both variants (`FC01.../SPEC.md:31-33`).

Before implementation, freeze whether beneficiary, custodian, and deadline are:

- Spending datum fields;
- compile-time specialization parameters; or
- some reviewed combination.

Current sources mix these models. The PasCard public candidate also adds payment, making it stronger than FC01 (`canonical_claim_v2.pascard:4-6`; remediation plan `:358-363`). CardaLog’s live route checks payment and time but not signer (`fc01_live_plan.ml:51-57`; remediation plan `:364-372`). Karda’s live FC01 source also checks payment and time only (`test_fc01_live.ml:16-25`).

Minimum vectors:

- deadline equality accept;
- deadline minus one reject;
- missing beneficiary signer;
- wrong beneficiary signer;
- Refund correct/missing/wrong custodian;
- Claim payment and Refund time/payment noninterference;
- malformed relevant datum;
- correct-policy wrong purpose.

Do not add an invalid-action vector when Claim and Refund are genuinely separate programs.

### FC02

Replace “bytes/string” with an exact ledger encoding:

- redeemer message is Plutus `B` with the 13 bytes for UTF-8 `"Hello, World!"`;
- state whether owner comes from Spending datum or specialization.

A Plutus byte string does not itself imply Unicode validation.

Minimum vectors:

- exact message + owner;
- wrong message + owner;
- exact message + wrong/missing owner;
- missing exclamation mark;
- extra byte/NUL;
- wrong Data constructor/type;
- malformed relevant owner datum;
- wrong purpose.

Signer-only ports remain below L1 for the frozen complete FC02 policy (`FC02.../SPEC.md:3-12`).

### FC03

The semantic rule is good, but distinguish contract semantics from defensive input bounds.

Minimum vectors:

- `[a1,a2]`, `[a1,a2,a3]` accept;
- `[]`, `[a1]`, `[other]` reject;
- `[a1,a1]` rejects;
- `[a1,a1,a2]` accepts, proving duplicates do not inflate or poison a valid distinct pair;
- `[a1,a2,other]` accepts as unauthorized-signer noninterference.

“Over-bound input reject” is an adapter/resource-cap property, not part of N-of-M policy semantics. Bind the reviewed signatory bound to the ABI/profile version and test it separately.

The current cross-four portfolio tests only 2-of-3 and 1-of-3 (`test_portfolio.ml:183-218`), despite the old manifest requiring duplicate and over-bound vectors.

### FC04

Freeze the V3 Minting boundary before FE work:

- ScriptContext is `Constr 0 [TxInfo, Redeemer, ScriptInfo]`;
- Minting ScriptInfo is tag 0, arity 1, containing current `CurrencySymbol`;
- `TxInfo.mint` is `Map CurrencySymbol (Map TokenName Integer)`.

These layouts are already authoritative (`plutus_v3.ml:10-16,18-37,60-78,141-157`), but the current fixture writes an empty **List** at mint field 4 (`sc_fixture.ml:185-215`). It cannot qualify FC04 vectors.

The policy should say:

- authority TxOutRef appears once in spending inputs;
- under the current policy only, exactly one nonzero token-name entry exists;
- that quantity is exactly 1;
- unrelated assets under other policy IDs are allowed.

Thus “wrong policy rejects” should mean the ScriptInfo current policy has no qualifying own-policy mint. Adding an unrelated other-policy asset beside a valid own-policy NFT should accept.

Classify duplicate input/map-key cases as hostile raw-Data ABI cases; valid ledger inputs/maps already have stronger uniqueness properties.

The CABOL reference has a correctness bug: after counting own-policy assets, it reads `SCR-MINTED-QTY(1)` instead of the matched own-policy entry (`FC04.../cabol/ref.cabol:56-68`).

### FC05

Choose one architecture before work:

- one retained validator with typed Claim/Cancel dispatch; or
- a newly reviewed two-artifact schema with no runtime invalid-action claim.

The present goal requires invalid action rejection, so the existing matrix authority implies one validator boundary.

The CABOL “reference” is not FC05 recovery vault at all. It is a three-datum-shape time/hash/revoke validator (`FC05.../cabol/ref.cabol:7-31,63-86`). It must be replaced or reclassified before source work.

CardaLog’s checked dispatch source contains only action selection (`fc05_dispatch_plan.ml:61-72`) and silently obtains the Claim/Cancel business policies from separately constructed canonical plans (`:383-403`). Under strict L2 exact-source ownership, those source bytes do not express the complete retained policy.

Freeze action adapters explicitly. Existing evidence uses 0/1 in CardaLog and 1/2 in Karda (`remediation plan:326-329`).

Minimum vectors must mutate each Claim conjunct independently, cover deadline/minimum equalities, Cancel signer cases, unknown action, and Claim/Cancel branch noninterference.

### FC06

Freeze:

- Datum fields: buyer, seller, 32-byte hashlock, deadline;
- redeemer action and preimage encoding;
- whether Refund is `lower >= deadline` or strictly `lower > deadline`;
- whether preimage bytes are arbitrary length or intentionally fixed at 32.

SHA-256 accepts arbitrary-length input. The current CABOL declaration `PIC X(32)` is a policy restriction, not a cryptographic necessity.

Minimum vectors:

- correct claim;
- wrong hash;
- wrong/missing buyer;
- refund at the exact chosen boundary and immediately before it;
- wrong/missing seller;
- unknown action;
- malformed action/datum;
- Claim time noninterference;
- Refund preimage/hash noninterference;
- wrong purpose.

### FC07

Freeze whether beneficiary is datum-bound or a compile-time specialization. Current sources and CABOL reference material do not consistently use one model.

Redeemer and unrelated context fields should have explicit noninterference cases. Do not require malformed unused redeemer data to reject unless the ABI declares a redeemer shape.

## D. Shared ABI/vector rules

The blanket requirement that every contract reject malformed datum, redeemer, and context is over-strong (`active goal:94`).

Use a per-contract relevance matrix:

- malformed outer ScriptContext/TxInfo/ScriptInfo and wrong purpose: shared rejection;
- malformed fields consumed by the policy: rejection;
- fields explicitly unused by the policy: noninterference positives unless the frozen ABI deliberately validates them.

Separate vector classes:

1. ledger-valid semantic cases;
2. adversarial raw-Data ABI cases;
3. implementation resource-bound cases.

Each policy also needs:

- stable spec ID and version;
- component table and digest;
- configuration/specialization values;
- variant/artifact topology;
- normalized vector schema and digest;
- typed, versioned per-language adapter identity;
- mutation controls for every conjunct;
- noninterference controls;
- three-way outcome classification: Success Unit / actual validator failure / evidence error.

The current backend validates the outer ScriptContext and TxInfo but does not capture or decode ScriptInfo in `with_decoded_context` (`residual_sc_fragment.ml:1063-1073`). This is the concrete S-02 boundary.

## E. True-to-form and gate findings

Current family evidence is not L2:

- `test/family/test_portfolio.ml` calls frontend library APIs directly (`:42-218`).
- The project documentation explicitly calls it a privileged line route, not a complete normal parser/AST route (`examples/family/PORTFOLIO.md:29-34`; `EXPOSE.md:152-153`).
- FC05 portfolio coverage runs only PasCard (`test_portfolio.ml:254-294`).
- FC00/FC02/FC04/FC06 have no family portfolio semantic test.

Over-strong or wrongly scoped gates:

- Running a separate 8-worker/path-traversal/symlink campaign for every cell is wasteful. Certify generic driver properties once, profile-specific properties per profile, and run one batch parallel identity matrix that reports every cell digest.
- FC03 over-bound rejection is not a policy conjunct.
- FC04 must not reject unrelated mint under another policy.
- Malformed unused datum/redeemer must not automatically reject.
- All languages’ P0/P1 work must not block unrelated L1 source or sound L2 work.

Missing or conflated gates:

- accepted-level evidence must be reviewer-backed; file existence cannot auto-grant L1;
- required variants must not inflate cell count or disappear behind one cell state;
- policy configuration versus datum ABI is not frozen;
- ledger-valid versus hostile Data vectors are not distinguished;
- Spending datum is in V3 ScriptInfo’s `Maybe Datum`, not a separate legacy argument;
- Minting needs its own measured size/correctness caps;
- R1 Cell IDs do not cover the new programme;
- public reject must not collapse Unsupported or non-unit Success into validator rejection;
- per-cell serial identity and aggregate parallel identity need distinct scopes;
- the 32-cell census and 16-cell public claim need a deterministic consistency rule.

## Recommended first three work orders

### 1. `C32-SPEC-CENSUS-V1`

Controller-owned schema/spec/harness only. No FE paths and no parity-v2 state edits.

Deliver:

- separate versioned 32-cell census;
- full example classification;
- exact required variants;
- FC00–FC07 policy/ABI/configuration/vector freeze;
- policy and adapter digest design;
- level evidence and first-missing-gate model;
- self-tests proving no legacy 16-cell claim drift.

Stop if any of these remain ambiguous: datum versus specialization, FC05 dispatch topology, FC06 deadline strictness/preimage length, FC04 unrelated-policy behavior, or raw-Data versus ledger-valid vector classification.

### 2. `R1-A-v3-CLEANROOM-ISOLATED`

Start from fresh source and the accepted architecture only. Do not copy `40abfa63c`.

Deliver:

- nominal IDs updated for FC00–FC07 and native-showcase;
- strict raw parser and closed empty authority;
- corrected undeclared-slot mutation with every declared occurrence preserved;
- corrected duplicate-slot-ID mutation with argv occurrences otherwise unique;
- current parity files byte-identical.

Stop on any conflated mutation, nonempty registry, public constructor/registry injection, old Cell ID restriction, rejected-source reuse, or parity drift.

R1-A PASS must retain the narrow claim in its work order (`WO-RECEIPT...:332-343`).

### 3. `S02-CANONICAL-SPENDING-FRESH`

Fresh controller substrate design only.

Deliver:

- fail-closed non-constructor, wrong-tag, and arity 0/1/3 tests;
- canonical Spending tag 1/arity 2 positives;
- actual ScriptInfo field-2 capture before business logic;
- one fresh private validator binding;
- unchanged fixed size caps and full regression matrix.

Stop on any wrong-purpose acceptance, binder reuse/shadowing, structural false green, compact `>= 50,000`, pretty `> 120,000`, or current positive drift.

The next independent controller work order should be a separate Minting decoder plus real nested-map fixture. The first FE quartet after the policy freeze should be FC00/FC07, dispatched through the four isolated language managers.

## R1-A forensic conclusion

The R1-A v2 candidate remains correctly rejected:

- undeclared-slot mutation also omits a declared occurrence (`sol-xhigh-repair2-review.md:11-12`);
- duplicate-slot-ID mutation also duplicates argv occurrence (`:13`);
- all other reviewed blockers closed (`:15-26`);
- final claim remained 0/16 (`:26`).

`FULL-COMPLETION-STATUS.md:40` explicitly forbids integration and permits only a separately authorized future retry. `src/family_evidence` and `src/family_driver` are absent at reviewed HEAD.

## Commands and outcomes

Reviewed branch/HEAD:

```text
audit/2026-06-17-findings
694da471647e32df49be18118da75ede66be7917
```

Key checks:

- `git merge-base --is-ancestor 40abfa63 HEAD` → exit 1.
- Ambient parity checks failed before audit because `digestif.ocaml` was absent. This was an environment failure.
- `timeout 1200 nix develop -c make test-language-sample-parity-self-test` → PASS.
- `timeout 1200 nix develop -c make test-language-sample-parity-audit` → PASS.
- `timeout 1200 nix develop -c make check-language-sample-parity-generated` → PASS.
- `timeout 1200 nix develop -c make test-language-sample-parity` → expected exit 2, `required_cells=16`, `non_example_cells=16`, all `test-only`.

I also used read-only `rg`, `rg --files`, `nl -ba`, `git status`, file-existence checks, and ancestry checks across the requested documents, FC corpus, routes, tests, checker, and R1 dossier.

No files were edited, staged, committed, or removed. Existing untracked material was preserved.
