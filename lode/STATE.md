# CABOL Implementation State

> Last updated: 2026-06-15 (Tiers 1–4 shipped + the full
> post-Tier-4 plan + five quick wins + post-QW bug fixes &
> compiler extensions. All six V3 script purposes wired
> end-to-end; nested-Constr Data destructuring (incl. raw-Data
> field projection) shipped; the COMPUTE direct-assignment unwrap
> bug fixed at root — workarounds removed from crowdsale_pool,
> multisig_rotation, and bonding_curve_sale. CIP-0171 source
> manifest generation is available via `cabol cip171`; the 2026-06-05
> syntax UX round added helper `FUNCTION` aliases, `USAGE DATA`,
> continuing-output assertions, threshold signatures, assertion
> reasons, numeric separators, `USAGE BPS`, optional dummy context
> records, ignored matching binders, and Blaster theorem
> annotation / project-generation support, including certifying
> current-certificate, proposing current-proposal/action, rewarding
> current-stake-cred, and voting current-voter data-field predicates
> plus whole-current-object linkage equalities.)

**Snapshot:** 52 example contracts in `examples/complex/` +
2 at top-level + 345 unit/regression test contracts in
`test/contracts/` ; latest local `pluc` 0.2.0 integration probe
on 2026-06-14 reports **621 passed / 62 failed / 0 skipped**
(683 total), with failures concentrated in existing complex
valid-path scenarios reporting "Type mismatch: Expected bytestring
constant" ; **all dune tests pass** ; **44 contracts in
`examples/complex/` production-tested end-to-end in CI** ;
**5 / 5 property tests pass** (determinism / O1-O3 idempotence
/ corpus totality).

All six V3 script purposes are now wired end-to-end:
SPENDING, MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING.

Latest commits (since 2026-06-01)
---------------------------------
Current 2026-06-05 syntax / maintenance round:

  - Syntax UX round shipped across `112ba2b`, `2b6d921`,
    `97f0197`, and `298bc7e`: numeric separators; `USAGE DATA`;
    `USAGE BPS`; optional dummy context records; helper
    `FUNCTION` aliases for common ScriptContext queries;
    `ASSERT ... BECAUSE`; `ASSERT CONTINUING OUTPUT ...` with
    `COUNT`, record-based `HAS-DATUM FROM ... REPLACING ...`, and
    aggregate `HAS-VALUE` clauses; `VALIDATE SIGNATURES ... AT LEAST ...` with optional
    `WHERE` present flags; and `_` ignored binders for
    `EVALUATE MATCHING`.

  - CIP-0171 source-verification manifest generation shipped as
    `cabol cip171` (alias: `cabol manifest`). The command emits the
    JSON manifest consumed by `uplx cip171 encode`: explicit CABOL
    `constructorId` 6, `compiler: "CABOL"`, `sourceUrl`,
    `commitHash`, `sourcePath`, and `compilerVersion`. Defaults are
    pulled from `git remote.origin.url`, `git rev-parse HEAD`, and
    the repo-relative source path; every field has a CLI override.
    `scripts/test_cip171.sh` validates the JSON and, when the
    adjacent `uplx` binary is available, round-trips through
    `uplx cip171 encode` + `inspect`.
  - Local verification hygiene restored: `dune build @check`
    succeeds after isolating the `test/integration` Dune stanzas
    by module.
  - EXT2 threshold-sig helper shipped as
    `CALL "count-signatures-in" USING present signer ...
    RETURNING n`; `multisig_rotation` now uses it and
    `count_signatures_in_test.cabol` covers the focused behavior.

  - `919824a` decodes Blaster theorem references to `*-REDEEMER`
    linkage-record fields through `ctx.scriptContextRedeemer`,
    rejects ambiguous datum/redeemer theorem leaf names, and adds a
    corpus fixture plus smoke checks for nested redeemer fields.
  - Blaster theorem field predicates now accept COBOL-qualified
    operands such as `BENEFICIARY-PKH OF CLAIM-DATUM` and
    `CLAIM-AFTER-TIMESTAMP OF CLAIM OF CLAIM-REDEEMER`, so duplicate
    datum/redeemer leaf names can be disambiguated without renaming
    contract data.
  - Source-map repeated-use precision improved: the source-map
    printer now consumes split use-site queues for source-level
    `Var` spans instead of pinning every repeated identifier use to
    one `List.assoc_opt` result.
  - `scripts/bench_opt_levels.sh` / `make bench-opt-levels` add a
    representative O0/O1/O3 pluc cost table with baseline at
    `bench/opt-levels-baseline.txt`.
  - Parser conflict audit refreshed: current Menhir output is 3
    shift/reduce states and 6 reduce/reduce states (162 total
    reduce/reduce conflicts), documented in
    `docs/PARSER-CONFLICTS.md`.
  - Blaster theorem annotations are now accepted in a
    `VERIFICATION DIVISION` / `BLASTER SECTION` inside `.cabol`
    contracts. `cabol compile --blaster DIR` emits a focused
    Lake project scaffold with textual UPLC, flat bytes,
    single-CBOR hex, `manifest.json`,
    `CabolBlaster/Spec.lean`, `CabolBlaster/Prepared.lean`,
    `CabolBlaster/Obligations.lean`, `CabolBlaster/Theorems.lean`,
    and `CabolBlaster/Diagnostics.lean`.
    The generated Lean now uses the
    current V3 `ScriptContext` API, emits reusable predicate helpers
    for selected UTxO consumption, current-policy mint asset counts,
    current-policy mint quantity, exact current-policy mint asset
    quantities, validity-range start-after checks, and
    validity-range end-before checks, then
    writes theorem declarations discharged with `by blaster`. The
    theorem language also accepts `IF SCRIPT ACCEPTS THEN TRUE.`
    for proof-pipeline smoke obligations, now covered by the strict
    smoke gate, and
    `IF ... THEN SCRIPT ACCEPTS.` for exploit/defect-style
    acceptance obligations with predicate antecedents. Validity-window
    theorem predicates now cover `START IS BEFORE` and `END IS AFTER`
    in addition to the original `START IS AFTER` / `END IS BEFORE`
    checks, which is enough to encode the CTF level 02 early-unlock
    vesting defect. Runtime validation also accepts
    `VALIDATE VALIDITY-RANGE END IS AFTER ...` for that upper-bound
    pattern. Output predicates can now assert
    `OUTPUTS AT ADDRESS ... COUNT ...` and
    `OUTPUTS AT ADDRESS ... WITH LOVELACE AT LEAST ... COUNT ...`,
    decoding the expected address from raw datum/redeemer `Data` and
    using `lovelaceOf` over `txInfoOutputs`; the matching runtime
    helper is
    `CALL "count-tx-outputs-at-address-with-lovelace-at-least"`.
    Address-filtered theorem predicates can also count inline datum
    fields on inputs, reference inputs, and outputs with
    `... AT ADDRESS ... WITH DATUM-FIELD N EQUAL TO ... COUNT ...`
    and `... AT ADDRESS ... WITH DATUM-FIELD N CONSTR-TAG IS ...
    COUNT ...`, using the same raw-`Data` address decoder and inline
    datum helpers as the script-hash predicates. They can also count
    whole inline datums synthesized from linkage records with
    `... AT ADDRESS ... WITH DATUM FROM ... REPLACING ... BY ...
    COUNT ...`, and count datum-hash-bearing inputs, reference inputs,
    and outputs at a decoded address with
    `... AT ADDRESS ... WITH DATUM-HASH ... COUNT ...`.
    This is enough to encode the local CTF level 01 shared-payment
    NFT-sale defect. Minting theorems can
    assert `CURRENT-POLICY-ID IS ...` against decoder-backed redeemer
    bytes fields or literal policy ids. Certifying theorems can assert
    `CURRENT-CERT-INDEX IS ...` against literal values or
    decoder-backed integer fields, and
    `CURRENT-CERTIFICATE CONSTR-TAG IS ...` against literal values or
    decoder-backed integer fields. They can also assert
    `CURRENT-CERTIFICATE IS ...`, comparing the whole current
    certificate's raw Plutus `Data` against a literal, selected, or
    decoder-backed raw `Data` operand, including the top-level
    `CERTIFICATE` / `*-CERTIFICATE` linkage record. They can also assert
    `CURRENT-CERTIFICATE DATA-FIELD N EQUAL TO ...` and
    `CURRENT-CERTIFICATE DATA-FIELD N CONSTR-TAG IS ...`, comparing a
    field inside the current certificate's raw Plutus `Data` against
    a literal, decoder-backed datum/redeemer `Data` operand, or
    decoder-backed `CERTIFICATE` / `*-CERTIFICATE` linkage field, and
    comparing that field's constructor tag against a literal,
    decoder-backed integer operand, or decoder-backed current-certificate
    integer field. `CURRENT-CERT-INDEX` also supports
    `IS LESS THAN`, `IS GREATER THAN`, `IS NOT LESS THAN`, and
    `IS NOT GREATER THAN` against literal or decoder-backed integer
    operands. Proposing theorems can assert
    `CURRENT-PROPOSAL-INDEX IS ...`,
    `CURRENT-PROPOSAL-INDEX IS LESS THAN ...`, `IS GREATER THAN`,
    `IS NOT LESS THAN`, and `IS NOT GREATER THAN`,
    `CURRENT-PROPOSAL CONSTR-TAG IS ...`, and
    `CURRENT-PROPOSAL ACTION CONSTR-TAG IS ...` the same way. They
    can also assert `CURRENT-PROPOSAL IS ...`, comparing the whole
    current proposal procedure's raw Plutus `Data` against a literal,
    selected, or decoder-backed raw `Data` operand, including the
    top-level `PROPOSAL` / `*-PROPOSAL` linkage record. They
    can also assert `CURRENT-PROPOSAL-ACTION IS ...`, comparing the
    whole governance action raw Plutus `Data` against a literal,
    selected, or decoder-backed raw `Data` operand, including the
    top-level `PROPOSAL-ACTION` / `*-PROPOSAL-ACTION` linkage record.
    Syntax decision recorded 2026-06-07: use this single-token
    `CURRENT-PROPOSAL-ACTION` spelling for whole action equality rather
    than `CURRENT-PROPOSAL ACTION IS ...`, so `ACTION` remains usable as
    a normal field name and the theorem grammar does not collide with
    two-word predicates such as `VALIDITY-RANGE START IS ...`. They
    can also assert `CURRENT-PROPOSAL ACTION DATA-FIELD N EQUAL TO ...`
    and `CURRENT-PROPOSAL ACTION DATA-FIELD N CONSTR-TAG IS ...`,
    comparing fields inside the current proposal's governance action.
    They can also assert `CURRENT-PROPOSAL DATA-FIELD N EQUAL TO ...`
    and `CURRENT-PROPOSAL DATA-FIELD N CONSTR-TAG IS ...`,
    comparing fields inside the current proposal procedure's raw
    Plutus `Data`. Proposing theorem operands from
    `PROPOSAL-ACTION` / `*-PROPOSAL-ACTION` and `PROPOSAL` /
    `*-PROPOSAL` linkage records are decoded from those same current
    `ScriptInfo` values. Rewarding theorems
    can assert `CURRENT-STAKE-CRED CONSTR-TAG IS ...` against
    literal values or decoder-backed integer fields, and
    `CURRENT-STAKE-CRED KEY-HASH IS ...` against literal,
    decoder-backed, selected, or explicit-parameter `PubKeyHash`
    operands for pubkey stake credentials, and
    `CURRENT-STAKE-CRED SCRIPT-HASH IS ...` against
    decoder-backed bytes fields or literal hashes. They can also assert
    `CURRENT-STAKE-CRED IS ...`, comparing the whole current stake
    credential's raw Plutus `Data` against a literal, selected, or
    decoder-backed raw `Data` operand, including the top-level
    `STAKE-CRED` / `*-STAKE-CRED` linkage record. They can also assert
    `CURRENT-STAKE-CRED DATA-FIELD N EQUAL TO ...` and
    `CURRENT-STAKE-CRED DATA-FIELD N CONSTR-TAG IS ...`, comparing fields
    inside the current stake credential's raw Plutus `Data`. Rewarding
    theorem operands from `STAKE-CRED` / `*-STAKE-CRED` linkage records
    are decoded from that same current credential. Voting theorems can
    assert `CURRENT-VOTER CONSTR-TAG IS ...`,
    `CURRENT-VOTER COMMITTEE SCRIPT-HASH IS ...`,
    `CURRENT-VOTER COMMITTEE KEY-HASH IS ...`,
    `CURRENT-VOTER DREP SCRIPT-HASH IS ...`,
    `CURRENT-VOTER DREP KEY-HASH IS ...`, and
    `CURRENT-VOTER STAKE-POOL KEY-HASH IS ...` against literal,
    decoder-backed, selected, or explicit-parameter `PubKeyHash`
    operands, covering both
    script and pubkey committee/DRep credentials plus stake-pool key
    hashes. They can also assert `CURRENT-VOTER IS ...`, comparing
    the whole current voter's raw Plutus `Data` against a literal,
    selected, or decoder-backed raw `Data` operand, including the
    top-level `VOTER` / `*-VOTER` linkage record. They can also assert
    `CURRENT-VOTER DATA-FIELD N EQUAL TO ...` and
    `CURRENT-VOTER DATA-FIELD N CONSTR-TAG IS ...`, comparing
    fields inside the current voter's raw Plutus `Data`. Voting theorem
    operands from `VOTER` / `*-VOTER` linkage records are decoded from
    that same current voter. Script-hash-shaped current-object
    predicates use `ScriptHash` operands directly, so these facts can
    use string literals, decoder-backed bytes fields, named
    `SELECT ... ASSIGN TO SCRIPT-HASH ...` bindings, or explicit
    `PARAMETER ... USAGE SCRIPT-HASH` theorem parameters; the
    `blaster_stake_credential_external_script_hash_theorem_test`,
    `blaster_voter_committee_external_script_hash_theorem_test`, and
    `blaster_voter_drep_external_script_hash_theorem_test` fixtures
    exercise that explicit-parameter path through generated
    `Spec.lean`, `Theorems.lean`, `manifest.json`, and README
    artifacts. Selected key-hash
    constants via `SELECT ... ASSIGN TO KEY-HASH ...` are valid
    `PubKeyHash` operands for transaction-signature predicates and
    current-object key-hash predicates, alongside explicit
    `PARAMETER ... USAGE PUBKEY-HASH` theorem parameters. Selected
    key-hash helpers consistently lower to the emitted
    `cabolPubKeyHash_*` Lean namespace, not a stale key-hash-only
    helper name. The
    `blaster_stake_credential_external_key_hash_theorem_test`,
    `blaster_voter_committee_external_key_hash_theorem_test`,
    `blaster_voter_drep_external_key_hash_theorem_test`, and
    `blaster_voter_stake_pool_external_key_hash_theorem_test` fixtures
    exercise that explicit-parameter path through generated
    `Spec.lean`, `Theorems.lean`, `manifest.json`, and README
    artifacts. Selected
    `POLICY-ID` constants are valid bytes operands for Blaster theorem
    predicates; selected `ASSET-NAME` constants are valid bytes
    operands and also valid `TokenName` operands for asset predicates.
    Selected `DATUM-HASH` constants lower as first-class `DatumHash`
    operands for `WITH DATUM-HASH ...` predicates rather than generic
    `CurrencySymbol` bytes. Selected `DATUM` constants lower as `Data.B`
    operands for raw `Data` theorem predicates such as
    `CURRENT-REDEEMER DATA-FIELD N EQUAL TO ...`. Selected
    `UTXO-REFERENCE` constants decode their tx-id hex into binary
    `ByteString` data in generated Blaster specs, matching runtime
    `SELECT UTXO-REFERENCE` lowering instead of modeling the hash as
    ASCII hex text. `INPUTS CONTAIN ...
    COUNT ...` can target either selected UTxO constants or
    decoder-backed datum/redeemer `TxOutRef` groups whose first two
    serialized fields are bytes tx-id and integer output index.
    `REFERENCE-INPUTS CONTAIN ... COUNT ...` supports the same
    selected or decoder-backed `TxOutRef` operands against
    `txInfoReferenceInputs`.
    `SELECT ... ASSIGN TO REFERENCE-INPUT AT SCRIPT-HASH ...`
    selectors are now theorem operand sources when a matching linkage
    record exists: the selected record itself lowers as whole raw
    `Data`, and `FIELD OF SELECTED-REFERENCE` lowers through a
    generated reference-input inline-datum decoder for bytes, integer,
    raw `Data`, and grouped `TxOutRef` fields. The generated decoder
    also honors selector filters (`CONTAINING ASSET ... ...`,
    `WITH DATUM-FIELD N EQUAL TO ...`,
    `WITH DATUM-FIELD N IS LESS/GREATER/NOT LESS/NOT GREATER THAN ...`,
    and `WITH DATUM-FIELD N CONSTR-TAG IS ...`) using literal, selected,
    or decoder-backed filter operands; filters that depend on selected
    reference-input fields or whole selected reference-input records
    are rejected to avoid circular selector definitions. Literal
    filter operands are validated through the same kind checks as
    decoder-backed fields, so bytes/token-name/data/integer literals
    lower directly while invalid forms such as an integer policy-id
    fail before Lean generation. Whole selected
    reference-input datum equality is covered by generated Blaster
    project fixtures, including a predicate-implies-accepts fixture,
    not only by generator unit tests. A 2026-06-14 focused strict
    proof probe for that predicate fixture built `CabolBlaster.Spec`
    and then stalled in `CabolBlaster.Prepared`, so it is intentionally
    not part of the strict smoke set yet. Theorem predicates can also assert
    threshold transaction signatures with
    `TRANSACTION SIGNED BY signer-0, signer-1, ... AT LEAST n`,
    decoding signer fields as `PubKeyHash` and the threshold as an
    integer. They can also assert transaction-fee equality and
    integer bounds with `TRANSACTION FEE IS ...` and
    `TRANSACTION FEE IS LESS/GREATER/NOT LESS/NOT GREATER THAN ...`,
    lowering over `txInfoFee` without using the deferred transaction
    balance helpers. A separate acceptance fixture reads `txInfoFee`
    through `FIELD-INDEX FEE` and states
    `TRANSACTION FEE IS ... THEN SCRIPT ACCEPTS`, so the predicate is
    covered in the defect/proof direction as well as the
    `SCRIPT ACCEPTS THEN ...` assertion direction.
    Verified 2026-06-14: `BLASTER_SMOKE_CASES=transaction-fee-accepts
    make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`.
    A companion comparison fixture states
    `TRANSACTION FEE IS NOT LESS THAN ... THEN SCRIPT ACCEPTS`,
    covering the generated `CabolIntegerComparison.notLessThan`
    fee-bound helper in the same direction. Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=transaction-fee-compare-accepts
    make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`.
    The matching upper-bound
    fixture states `TRANSACTION FEE IS NOT GREATER THAN ... THEN
    SCRIPT ACCEPTS`, covering `CabolIntegerComparison.notGreaterThan`.
    Verified 2026-06-14: `BLASTER_SMOKE_CASES=transaction-fee-upper-bound-accepts
    make test-blaster-smoke-strict` built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`.
    `REFERENCE-INPUTS AT SCRIPT-HASH ... COUNT ...`,
    `REFERENCE-INPUTS AT SCRIPT-HASH ... WITH DATUM-FIELD N EQUAL TO ...
    COUNT ...`, `REFERENCE-INPUTS AT SCRIPT-HASH ...
    WITH DATUM-FIELD N CONSTR-TAG IS ... COUNT ...`,
    `REFERENCE-INPUTS AT SCRIPT-HASH ... WITH DATUM FROM ... REPLACING ...
    BY ... COUNT ...`, and
    `REFERENCE-INPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... ...
    TOTAL-QUANTITY ...`, plus `REFERENCE-INPUTS AT SCRIPT-HASH ...
    WITH LOVELACE AT LEAST ... COUNT ...` and
    `REFERENCE-INPUTS AT SCRIPT-HASH ... WITH LOVELACE
    TOTAL-QUANTITY ...`, lower over resolved reference inputs,
    covering oracle/config proof predicates without requiring a
    preselected UTxO.
    Spending theorems can assert `CURRENT-SPENDING-UTXO IS ...`
    against the same `TxOutRef` operands. Theorem predicates can also
    assert `INPUTS AT SCRIPT-HASH ... COUNT ...` over resolved
    spending inputs, and can count matching inline datum fields with
    `INPUTS AT SCRIPT-HASH ... WITH DATUM-FIELD N EQUAL TO ...
    COUNT ...` or constructor tags with `INPUTS AT SCRIPT-HASH ...
    WITH DATUM-FIELD N CONSTR-TAG IS ... COUNT ...`. They can also
    assert `INPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... ...
    TOTAL-QUANTITY ...` over resolved spending inputs, with selected
    `SCRIPT-HASH` constants, decoder-backed policy-id / asset-name
    fields, and decoded integer expected quantities. They can also
    assert `INPUTS AT SCRIPT-HASH ... WITH LOVELACE AT LEAST ...
    COUNT ...` and `INPUTS AT SCRIPT-HASH ... WITH LOVELACE
    TOTAL-QUANTITY ...` over resolved spending inputs. Together with
    runtime `CALL "read-input-datum-field-data"` and
    `CALL "data-equals"`, this covers the CTF level 03
    multisig-treasury forged-multisig transcription.
    Theorem predicates can also
    assert `OUTPUTS AT SCRIPT-HASH ... COUNT ...` over
    `txInfoOutputs`, using either selected `SCRIPT-HASH` constants or
    decoder-backed datum/redeemer bytes fields for the script hash and
    literal or decoded integer counts. They can also assert
    `INPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... ... COUNT ...`,
    `REFERENCE-INPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... ...
    COUNT ...`, and `OUTPUTS AT SCRIPT-HASH ... CONTAINING ASSET ...
    ... COUNT ...`, counting resolved inputs/reference inputs or
    outputs whose matching value contains a non-zero quantity of the
    named asset. They can also assert
    `OUTPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... ...
    TOTAL-QUANTITY ...` over matching output values, with selected
    `SCRIPT-HASH` constants, decoder-backed policy-id / asset-name
    fields, and decoded integer expected quantities. They can assert
    `OUTPUTS AT SCRIPT-HASH ... WITH LOVELACE AT LEAST ... COUNT ...`
    and `OUTPUTS AT SCRIPT-HASH ... WITH LOVELACE TOTAL-QUANTITY ...`
    over matching output lovelace, and can also count inline output
    datum-field matches with
    `OUTPUTS AT SCRIPT-HASH ... WITH DATUM-FIELD N EQUAL TO ...
    COUNT ...`, lowering expected values as raw Plutus `Data` from
    literals or decoder-backed datum/redeemer fields. Input,
    reference-input, and output predicates can also compare integer
    inline datum fields with `... WITH DATUM-FIELD N IS LESS THAN ...
    COUNT ...`, `IS GREATER THAN`, `IS NOT LESS THAN`, and
    `IS NOT GREATER THAN` over both script-hash-filtered and
    address-filtered resolved UTxOs; the inline field must be
    `Data.I`, and expected/count operands are decoded as integers.
    This gives bank-style negative-balance or bound-check defects a
    direct theorem shape without forcing the exact bad balance through
    a redeemer equality. Current raw-`Data` field predicates can use
    the same comparison words with `CURRENT-REDEEMER DATA-FIELD N
    ...`, `CURRENT-CERTIFICATE DATA-FIELD N ...`,
    `CURRENT-PROPOSAL ACTION DATA-FIELD N ...`,
    `CURRENT-PROPOSAL DATA-FIELD N ...`,
    `CURRENT-STAKE-CRED DATA-FIELD N ...`, and
    `CURRENT-VOTER DATA-FIELD N ...`, comparing `Data.I` fields to
    literal or decoder-backed integer operands. Current cert/proposal
    index predicates can likewise compare `CURRENT-CERT-INDEX` and
    `CURRENT-PROPOSAL-INDEX` with those same comparison words. The
    matching
    runtime raw-Data helper is
    `CALL "read-output-datum-field-data"`, symmetric with
    `CALL "read-input-datum-field-data"`. Minting theorems
    can assert `MINT CONTAINING ASSET ... ... TOTAL-QUANTITY ...`
    over `txInfoMint` with decoder-backed policy-id / asset-name
    fields and decoded integer expected quantities. Output predicates
    can count inline datum fields with a specific constructor tag via
    `OUTPUTS AT SCRIPT-HASH ... WITH DATUM-FIELD N CONSTR-TAG IS ...
    COUNT ...`, with selected script-hash constants and literal or
    decoder-backed integer tag/count operands. Output predicates can
    also count full inline datums built from a linkage record with
    runtime-style replacement syntax via
    `OUTPUTS AT SCRIPT-HASH ... WITH DATUM FROM ... REPLACING ... BY ...
    COUNT ...`; the shared replacement parser also accepts a bare
    `REPLACING FIELD-NAME` item as shorthand for
    `REPLACING FIELD-NAME BY FIELD-NAME` and canonicalizes generated
    comments / pretty-printed source to the explicit form. Generated
    Lean synthesizes the expected `Data.Constr 0`
    from decoded record leaves plus replacement operands, then counts
    outputs whose script hash and whole inline datum both match.
    Input, reference-input, and output predicates can use the same
    whole-inline-datum replacement syntax at decoded raw-`Data`
    addresses with
    `... AT ADDRESS ... WITH DATUM FROM ... REPLACING ... BY ...
    COUNT ...`.
    Input, reference-input, and output predicates can count
    datum-hash-bearing resolved outputs with
    `INPUTS AT SCRIPT-HASH ... WITH DATUM-HASH ... COUNT ...`,
    `REFERENCE-INPUTS AT SCRIPT-HASH ... WITH DATUM-HASH ... COUNT ...`,
    and `OUTPUTS AT SCRIPT-HASH ... WITH DATUM-HASH ... COUNT ...`,
    using selected script-hash constants and literal or decoder-backed
    datum-hash bytes operands. Input, reference-input, and output
    predicates can also count datum-hash-bearing resolved outputs at a
    raw-`Data` address with
    `... AT ADDRESS ... WITH DATUM-HASH ... COUNT ...`. Input,
    reference-input, and output predicates can also count payments to
    datum/redeemer-carried addresses with
    `... AT ADDRESS ... COUNT ...`; output predicates additionally
    support `OUTPUTS AT ADDRESS ... WITH LOVELACE AT LEAST ... COUNT ...`,
    decoding the expected address from raw `Data` and comparing
    `lovelaceOf output.txOutValue`. They can also sum address-held
    lovelace with `OUTPUTS AT ADDRESS ... WITH LOVELACE
    TOTAL-QUANTITY ...`, count address-held native-asset UTxOs with
    `OUTPUTS AT ADDRESS ... CONTAINING ASSET ... ... COUNT ...`, and
    sum address-held native assets with
    `OUTPUTS AT ADDRESS ... CONTAINING ASSET ... ...
    TOTAL-QUANTITY ...`, decoding the expected address from raw
    `Data` and comparing matching quantities in `txInfoOutputs`.
    Input and reference-input predicates can assert
    the matching `INPUTS AT ADDRESS ... WITH LOVELACE AT LEAST ...
    COUNT ...` / `REFERENCE-INPUTS AT ADDRESS ... WITH LOVELACE AT
    LEAST ... COUNT ...`, `INPUTS AT ADDRESS ... WITH LOVELACE
    TOTAL-QUANTITY ...` / `REFERENCE-INPUTS AT ADDRESS ...
    WITH LOVELACE TOTAL-QUANTITY ...`, `INPUTS AT ADDRESS ...
    CONTAINING ASSET ... COUNT ...` / `REFERENCE-INPUTS AT ADDRESS
    ... CONTAINING ASSET ... COUNT ...`, and `INPUTS AT ADDRESS ...
    CONTAINING ASSET ... TOTAL-QUANTITY ...` /
    `REFERENCE-INPUTS AT ADDRESS ... CONTAINING ASSET ...
    TOTAL-QUANTITY ...` forms over resolved spending and reference
    inputs.
    The matching runtime helpers are
    `CALL "count-tx-outputs-at-address-with-lovelace-at-least"` and
    `CALL "sum-output-value-at-address"`; `CURRENT-POLICY-ID`
    remains a special policy operand lowered through `ownCurrencySymbol`.
    `FUNCTION SERIALISE-DATA(...)` now lowers to the UPLC
    `serialiseData` builtin after lifting native integer/bytes
    operands into Plutus `Data`, so cheque-style signature payloads can
    be computed from the source amount instead of supplied as separate
    redeemer bytes. Spending datum fields from
    `*-DATUM` linkage records, including nested group fields, are
    decoded into generated Lean accessors via path-aware `Data.Constr`
    traversal. Redeemer fields from `*-REDEEMER` linkage records,
    including nested group fields, are decoded through
    `ctx.scriptContextRedeemer`. Theorem predicates can also inspect
    the raw current spending datum with `CURRENT-DATUM IS ...`,
    `CURRENT-DATUM CONSTR-TAG IS ...`, `CURRENT-DATUM DATA-FIELD N
    EQUAL TO ...`, `CURRENT-DATUM DATA-FIELD N IS LESS THAN ...` /
    `IS GREATER THAN ...` / `IS NOT LESS THAN ...` /
    `IS NOT GREATER THAN ...`, and
    `CURRENT-DATUM DATA-FIELD N CONSTR-TAG IS ...`; these predicates
    are spending-purpose only and read the datum from `ScriptInfo`.
    Theorem predicates can also inspect
    the raw current redeemer with `CURRENT-REDEEMER DATA-FIELD N
    EQUAL TO ...` and `CURRENT-REDEEMER DATA-FIELD N CONSTR-TAG IS
    ...`. Certifying theorem operands from
    `CERTIFICATE` / `*-CERTIFICATE` linkage records are decoded from
    the current certificate carried in `ctx.scriptContextScriptInfo`.
    Proposing theorem operands from `PROPOSAL-ACTION` /
    `*-PROPOSAL-ACTION` and `PROPOSAL` / `*-PROPOSAL` linkage records,
    rewarding theorem operands from `STAKE-CRED` / `*-STAKE-CRED`
    linkage records, and voting theorem operands from `VOTER` /
    `*-VOTER` linkage records are also decoded from their matching
    current `ScriptInfo` values. Whole governance action equality uses
    `CURRENT-PROPOSAL-ACTION IS ...`.
    Theorem predicates can use normal
    COBOL qualification (`FIELD OF GROUP OF RECORD`) to select a
    theorem field explicitly; ambiguous unqualified duplicate theorem
    field names across supported theorem linkage records fail with an
    actionable generator error. Selected address constants via
    `SELECT ... ASSIGN TO ADDRESS AT SCRIPT-HASH ...` and
    `SELECT ... ASSIGN TO ADDRESS AT KEY-HASH ...` lower as full Plutus
    `Address` Data with a no-staking credential and are valid raw `Data`
    operands for `... AT ADDRESS ...` theorem predicates. Unsupported
    theorem operands now fail with an actionable generator error instead
    of silently becoming unconstrained opaque Lean declarations.
    Explicit theorem parameters can be declared inside a `THEOREM`
    block with `PARAMETER NAME USAGE KIND.`, where `KIND` covers
    `PUBKEY-HASH`, `BYTESTRING`, `TOKEN-NAME`, `INTEGER`, `DATA`,
    `ADDRESS`, `SCRIPT-HASH`, `DATUM-HASH`, and `UTXO-REFERENCE`; declared
    parameters lower to explicit `opaque` Lean declarations and are
    recorded in `manifest.json` with their source `usage`, generated
    `leanName`, and Lean type both in each source theorem entry and in
    the top-level `theoremParameters` registry. `ADDRESS` remains a
    semantic source usage but records Lean type `Data`, matching the
    address predicate helper representation, and those parameters are
    also valid raw Plutus `Data` operands in theorem predicates.
    Generated Blaster project
    READMEs include a `Theorem Parameters` section with the same
    source usage and Lean name/type mapping for human proof runbooks.
    Undeclared unresolved-operand errors name the source theorem and
    include the theorem block's CABOL source span.
    `FUNCTION DATA-CONSTR-TAG(...)` now lowers as an integer theorem
    operand by validating one Data-compatible argument and emitting a
    generated `cabolDataConstrTag` helper before dependent operand
    declarations; the function-integer fixture is covered by generator
    unit tests, `make test-blaster` artifact/manifest checks, and a
    focused Lake `CabolBlaster.Spec` / `CabolBlaster.Obligations`
    typecheck. `FUNCTION DATA-CONSTR-FIELD-DATA(data, index)` and
    `FUNCTION DATA-CONSTR-FIELD-INT(data, index)` lower as Data and
    Integer theorem operands, and
    `FUNCTION DATA-CONSTR-FIELD-BYTES(data, index)` lowers in byte-like
    theorem operand positions (`BYTESTRING`, `PUBKEY-HASH`,
    `TOKEN-NAME`, `SCRIPT-HASH`, and `DATUM-HASH`), when the source is
    Data-compatible and the index is a non-negative integer literal.
    Nested field extraction under `FUNCTION DATA-CONSTR-TAG(...)` and
    hash functions over `DATA-CONSTR-FIELD-BYTES(...)` are covered by
    generator unit tests. `FUNCTION APPEND-BYTESTRING(left, right)`
    lowers in byte-like theorem operand positions and validates both
    arguments through the same byte operand path, including nested
    field-extraction or hash operands. `FUNCTION
    SLICE-BYTESTRING(start, length, bytes)` lowers in byte-like
    theorem operand positions and validates the first two arguments
    through the integer operand path and the payload through the byte
    operand path. `FUNCTION
    LENGTH-BYTESTRING(bytes)` lowers as an integer theorem operand and
    validates its argument through the same byte operand path, including
    nested append or field-extraction operands. `FUNCTION
    BYTESTRING-TO-INTEGER(endian, bytes)` lowers as an integer theorem
    operand for `TRUE` / `FALSE` endian flags and validates the byte
    payload through that same path. Byte-like theorem helper
    declarations for `PUBKEY-HASH`, `TOKEN-NAME`, `SCRIPT-HASH`, and
    `DATUM-HASH` operands that depend on integer-producing byte
    functions are emitted after their generated integer prerequisites,
    matching the same dependency order used for raw byte helpers and
    selected-reference filter helpers. `FUNCTION TX-VALID-FROM()` and
    `FUNCTION TX-VALID-TO()` lower as zero-argument integer theorem
    operands, reading the same serialized validity-range field and
    finite endpoint decoder as the `VALIDITY-RANGE START/END ...`
    theorem predicates; missing or non-finite endpoints totalize to
    `0` in generated helpers. The same endpoint `FUNCTION` spellings
    are covered in procedure-side CPS tests, and the theorem fixture is
    now selectable in strict Blaster smoke as
    `tx-valid-endpoint-function`. `FUNCTION
    VALUE-OF-MINT-ASSET(policy, name)` lowers as an integer theorem
    operand over `txInfoMint`, validating the policy through the
    byte/policy-id operand path and the asset name through the
    token-name operand path, including decoder-backed linkage fields.
    `FUNCTION VALUE-OF-OUTPUT-ASSET(index, policy, name)` lowers as
    an integer theorem operand over the indexed transaction output's
    `txOutValue`, requiring a non-negative integer-literal output
    index, validating policy and asset-name arguments through the same
    operand paths, and totalizing missing output indices to `0`.
    `FUNCTION VALUE-SPENT-OF-ASSET(policy, name)` lowers as an integer
    theorem operand over all resolved transaction inputs'
    `txOutValue`s, validating policy-id and token-name arguments
    through the same decoder-backed operand paths.
    `blaster_value_spent_of_asset_function_accepts_theorem_test`
    adds the matching predicate-implies-accepts fixture so this operand
    has a proof-friendly strict smoke target, not only generated-text
    coverage. Verified 2026-06-15:
    `BLASTER_SMOKE_CASES=value-spent-of-asset-function-accepts scripts/test_blaster_smoke_strict.sh`
    built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
    build reported `✅ Valid`. `FUNCTION
    VALUE-PAID-TO-PUBKEY(pubkey-hash, policy, name)` lowers as an
    integer theorem operand over outputs paid to the given public key
    hash, using Blaster's `hasPubKeyAddress` helper and validating
    pubkey-hash, policy-id, and token-name arguments before Lean
    generation. `blaster_value_paid_to_pubkey_function_accepts_theorem_test`
    adds the matching predicate-implies-accepts fixture so this operand
    has a proof-friendly strict smoke target, not only generated-text
    coverage. Verified 2026-06-15:
    `BLASTER_SMOKE_CASES=value-paid-to-pubkey-function-accepts scripts/test_blaster_smoke_strict.sh`
    built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
    build reported `✅ Valid`.
    `FUNCTION COUNT-SIGNATURES-IN(present-flag, signer, ...)` now
    lowers as an integer theorem operand and as a runtime
    `MOVE FUNCTION` expression using the same present/signer pair
    semantics as `CALL "count-signatures-in"`. Blaster validates that
    the argument list is non-empty and even, validates present flags as
    integers and signers as `PubKeyHash`, emits decoded signer helpers
    instead of opaques, and models an enabled-but-unsigned signer as
    `-1` so threshold comparisons do not accidentally ignore the
    runtime rejection path. The `count-signatures-in-function` strict
    smoke selector covers generated Lean and full proof builds.
    Verified 2026-06-15:
    `BLASTER_SMOKE_CASES=count-signatures-in-function make test-blaster-smoke-strict`
    built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
    build reported `✅ Valid`.
    `FUNCTION SUM-INPUT-VALUE-AT-ADDRESS(address, policy, name)` and
    `FUNCTION SUM-OUTPUT-VALUE-AT-ADDRESS(address, policy, name)`
    lower as integer theorem operands over resolved inputs or outputs
    whose full address matches the address Data operand, and
    `FUNCTION COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST(address,
    minimum)` plus the matching `COUNT-TX-OUTPUTS...` spelling lower
    as integer theorem operands over input/output lovelace threshold
    counts. Runtime `FUNCTION` lowering maps those same spellings to
    input/output address walkers. The
    `blaster_address_value_function_theorem_test.cabol` fixture covers
    generated Lean, manifest metadata, optional Lake Spec/Obligations
    hooks, and strict proof-smoke validation.
    `FUNCTION SUM-INPUT-VALUE-AT-SCRIPT(script-hash, policy, name)`
    and `FUNCTION SUM-OUTPUT-VALUE-AT-SCRIPT(script-hash, policy,
    name)` lower as integer theorem operands through the existing
    script-hash asset-total helpers, preserving selected script-hash
    constants and validating script-hash, policy-id, and token-name
    operands before Lean generation. Regression coverage now also
    exercises nested byte-producing function operands in the value
    helper argument positions: function-valued policy ids, token
    names, public key hashes, and script hashes lower to typed Lean
    helpers instead of opaque placeholders, while integer-valued
    functions used as token names remain actionable errors.
    `blaster_value_function_nested_operands_theorem_test.cabol` is the
    checked-in CLI fixture for that path; `make test-blaster` validates
    its generated Lean helpers, theorem references, manifest metadata,
    and, when `lake` is available, its `CabolBlaster.Spec` /
    `CabolBlaster.Obligations` targets. `FUNCTION
    COUNT-TX-INPUTS-AT-SCRIPT(script-hash)` and `FUNCTION
    COUNT-TX-OUTPUTS-AT-SCRIPT(script-hash)` lower as integer theorem
    operands through the existing script-hash input/output count
    helpers, with selected script-hash constants and decoder-backed
    script-hash operands validated before Lean generation.
    `FUNCTION ADD-INTEGER(left, right)`, `SUBTRACT-INTEGER`,
    `MULTIPLY-INTEGER`, `DIVIDE-INTEGER`, `QUOTIENT-INTEGER`,
    `REMAINDER-INTEGER`, and `MOD-INTEGER` lower as integer theorem
    operands over Blaster's matching integer helpers, validating both
    arguments through the integer operand path and preserving nested
    integer-producing helper dependencies. Runtime `FUNCTION` lowering
    now maps the same spellings to the matching UPLC integer builtins.
    `FUNCTION EQ-INTEGER` / `EQUALS-INTEGER`, `LT-INTEGER` /
    `LESS-THAN-INTEGER`, and `LE-INTEGER` /
    `LESS-THAN-EQUALS-INTEGER` lower as boolean theorem predicates
    over Blaster's integer comparison helpers, validate both arguments
    through the integer operand path, and share the same runtime
    dispatch to UPLC integer comparison builtins.
    `FUNCTION I-DATA(integer)`, `FUNCTION B-DATA(bytes)`, variadic
    `FUNCTION LIST-DATA(...)`, `FUNCTION CONSTR-DATA(tag,
    field-list)`, `FUNCTION HEAD-LIST(data)`, and
    `FUNCTION TAIL-LIST(data)` now lower as raw `Data` theorem
    operands, and `FUNCTION NULL-LIST(data)` lowers as a boolean
    theorem predicate, while
    `FUNCTION UN-I-DATA(data)` / `FUNCTION UN-B-DATA(data)` lower as
    integer and byte-like theorem operands via totalized generated
    helpers. Runtime `FUNCTION` lowering maps those same spellings to
    the existing UPLC Data wrapper/unwrapper, list-data,
    list-accessor, and constr-data builtins. The
    `blaster_data_wrapper_function_theorem_test.cabol`,
    `blaster_list_data_function_theorem_test.cabol`, and
    `blaster_constr_data_function_theorem_test.cabol`, and
    `blaster_list_accessor_function_theorem_test.cabol` fixtures cover
    generated Lean helpers, theorem references, manifest metadata, and
    focused Lake Spec/Obligations typechecking when Lake is available;
    the list-data, constr-data, and list-accessor fixtures are also in
    the strict smoke selector set for full Blaster proof coverage.
    `FUNCTION
    INTEGER-TO-BYTESTRING(endian, size, value)` lowers in byte-like
    theorem operand positions for `TRUE` / `FALSE` endian flags,
    validates both numeric arguments through the integer operand path,
    and turns Blaster's `Except String String` result into a total
    byte-string placeholder. `FUNCTION CONS-BYTESTRING(byte, bytes)`
    and `FUNCTION REPLICATE-BYTE(length, byte)` also lower in
    byte-like theorem operand positions, validate integer/byte
    arguments through the same theorem operand paths, and totalize
    Blaster's `Except` byte results. The append-bytestring,
    length-bytestring, index-bytestring, bytestring-to-integer,
    integer-arithmetic, data-wrapper, integer-to-bytestring,
    construct-bytes, slice-bytestring, data-field-function, and
    byte-field-function fixtures cover
    generated Lean text, manifest metadata, and focused Lake
    Spec/Obligations typechecking. Update 2026-06-15: the
    append-bytestring fixture is also in the strict smoke selector and
    reaches Blaster `Valid` for `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`, covering nested byte-producing
    function operands in script-hash, asset, datum-hash, and signer
    theorem predicates. The construct-bytes fixture is also in the
    strict smoke selector and reaches Blaster `Valid` for the same
    four modules, covering `FUNCTION CONS-BYTESTRING(...)` and
    `FUNCTION REPLICATE-BYTE(...)` operands in script-hash and signer
    theorem predicates. The length-bytestring fixture is also in the
    strict smoke selector and reaches Blaster `Valid` for the same
    four modules, covering `FUNCTION LENGTH-BYTESTRING(...)` as an
    integer-valued theorem operand in validity-range and datum-field
    comparison predicates. The index-bytestring fixture is also in the
    strict smoke selector and reaches Blaster `Valid` for the same
    four modules, covering `FUNCTION INDEX-BYTESTRING(...)` as an
    integer-valued theorem operand with both literal and function-
    derived index operands. The bytestring-to-integer fixture is also
    in the strict smoke selector and reaches Blaster `Valid` for the
    same four modules, covering `FUNCTION BYTESTRING-TO-INTEGER(...)`
    with both big- and little-endian flags over literal-derived and
    datum-field-derived byte operands. The integer-to-bytestring
    fixture is also in the strict smoke selector and reaches Blaster
    `Valid` for the same four modules, covering `FUNCTION
    INTEGER-TO-BYTESTRING(...)` as a byte-producing theorem operand
    with both literal and function-derived size and value operands.
    The byte-field-function fixture is also in the strict smoke
    selector and reaches Blaster `Valid` for the same four modules,
    covering `FUNCTION DATA-CONSTR-FIELD-BYTES(...)` as script-hash,
    policy-id, token-name, datum-hash, and signer theorem operands,
    including nested hash-function operands.
    The `cabol compile --blaster` CLI catches those
    generator failures at the Blaster boundary and reports them as
    `Blaster generation error: ...` diagnostics rather than relying on
    the generic top-level failure handler.
    `make test-blaster` now checks the
    rich generated Blaster project surface and, when `lake` is
    available on PATH, typechecks the rich predicate-bearing vesting,
    accepts-from-predicates, CTF 01 sell-nft shared-payment defect,
    CTF 02 vesting defect, CTF 03 multisig-treasury forged-multisig
    defect, CTF 04 tipjar unbounded-message defect, CTF 05
    purchase-offer shared-sale defect, CTF 06 tipjar-v2 token-bloat
    defect, CTF 07 multisig-treasury-v2 validation-token escape
    defect, CTF 08 lending missing-borrower-payment defect, CTF 09
    multisig-treasury-v3 validation-token double-satisfaction defect,
    CTF 10 king-of-cardano extra-continuation defect, bank 00
    core-invariant overdraw defect, bank 01 deposit owner-takeover
    defect, bank 02 mutual-exclusion increase-branch defect,
    bank 03 increase-balance without-deposit defect,
    bank 04 lifecycle forged-account defect,
    bank 05 misconfiguration fake-config defect,
    bank 06 free-mint extra-account-token defect,
    bank 07 no-mint token-escape defect,
    bank 08 self-collision token-escape defect,
    bank 09 twin-bank double-satisfaction defect,
    bank 10 transfer negative-second-output defect,
    bank 11 cheques unbound-key defect,
    bank 12 free-pass replay defect,
    bank 13 almost-there cheque-id defect,
    decoder-backed input-UTxO, inputs-at-script datum-field,
    inputs-at-script datum-from, inputs-at-address count/lovelace/asset,
    threshold signatures, threshold-signatures predicate-accepts,
    count-signatures-in-function,
    transaction fee, transaction-fee accepts,
    transaction-fee compare-accepts,
    transaction-fee upper-bound-accepts,
    reference-input-UTxO, reference-inputs-at-address count/lovelace/asset,
    outputs-at-address count/lovelace-total,
    address asset-total predicate-accepts,
    address datum-hash predicate-accepts,
    address datum-field predicate-accepts,
    address datum-field comparison predicate-accepts,
    address datum-from predicate-accepts,
    script-hash datum-from predicate-accepts,
    script-hash datum-hash predicate-accepts,
    script-hash datum-field predicate-accepts,
    script-hash datum-field comparison predicate-accepts,
    script-hash count predicate-accepts,
    script-hash lovelace thresholds/totals and predicate-accepts,
    script-hash asset-total predicate-accepts,
    reference-inputs-at-script, selected-reference compare-filter
    accept/predicate, selected-reference literal-filter,
    selected-reference function-filter,
    selected-reference whole-datum, range-accepts, external-parameters,
    value-function-nested-operands,
    current-spending-UTxO, current-redeemer equality/data-field,
    current-redeemer selected-datum, current-datum,
    mint asset-total, mint-selected-policy-asset,
    mint-selected-policy-asset predicate-accepts,
    mint-current-policy predicate-accepts,
    outputs-at-script-hash, output datum-field,
    output datum-from, output datum-field-tag,
    input/reference-input/output datum-hash, output selected-datum-hash,
    address datum-from,
    address datum-hash,
    input asset-total,
    reference-input address, output asset-total,
    cert-data-field, cert-current-certificate,
    cert-current-certificate accepts, proposal-index comparison, proposal-tag,
    proposal-action-data-field, proposal-action-data-field-tag,
    proposal-data-field, proposal-current-fields,
    proposal-current-proposal accepts, stake-credential-key-hash,
    stake-credential-tag, stake-credential-data-field,
    stake-credential-current-fields, stake-credential-current-stake accepts,
    voter-drep-selected-script,
    voter-drep-key-hash, voter-drep-selected-key-hash, voter-tag,
    voter-data-field, voter-data-field-tag, voter-current-fields,
    voter-current-voter accepts,
    and voter-committee-key-hash
    `CabolBlaster.Spec`
    projects before fully building a generated
    `blaster_true_theorem_test` Lake project with lowered
    `--blaster-prep-fuel`; Blaster reports the generated smoke theorem
    valid. `make audit-cardano-ctf` verifies the 24 local CTF/bank
    defect transcriptions carry in-source Blaster theorems and are
    generated by `scripts/test_blaster.sh`; with
    `CARDANO_CTF_DIR=/path/to/cardano-ctf`, it also checks an upstream
    checkout for new defect challenge folders. The Lake calls in `test-blaster`
    are bounded by `BLASTER_LAKE_TIMEOUT_SECONDS` (default: 1200),
    because Blaster's tactic `timeout` only bounds the backend SMT
    solver and does not bound Lean elaboration / optimization. The
    optional Lake phase now includes the selected-reference
    compare-filter accept and predicate-accepts fixtures at
    `CabolBlaster.Spec` / `CabolBlaster.Obligations`, so their
    decoder-backed reference-input selector filters are checked when
    `lake` is available. It also includes the selected-reference
    literal-filter and function-filter fixtures at
    `CabolBlaster.Spec` / `CabolBlaster.Obligations`; update
    2026-06-15: the function-filter fixture covers
    direct and nested integer-dependent byte and token-name operands in
    `CONTAINING ASSET FUNCTION SHA-256(FUNCTION
    INTEGER-TO-BYTESTRING(...)) FUNCTION INTEGER-TO-BYTESTRING(...)`
    and the same byte-producing function as a raw `Data` datum-field
    filter, with selected filter integer helpers generated before
    their dependent byte, token-name, and selected-reference matcher
    helpers. A focused 2026-06-15 probe of the selected-reference
    whole-datum predicate-accepts fixture built `CabolBlaster.Spec`
    but was still in `CabolBlaster.Prepared` after 153 seconds, so
    selected-reference theorem fixtures remain obligations/typecheck
    coverage rather than default strict-smoke proof targets. It also
    includes the external-parameters fixture at `CabolBlaster.Spec` /
    `CabolBlaster.Obligations`, so
    explicit theorem `PARAMETER` declarations and their lowered predicate
    uses are checked when Lake is available, including an `ADDRESS`
    parameter used both by an `... AT ADDRESS ...` predicate and by
    `CURRENT-REDEEMER IS ...` as raw Plutus `Data`; it is also in
    the strict smoke proof selector for end-to-end theorem validation.
    External `DATA` / `ADDRESS` / `UTXO-REFERENCE` parameters emit
    Lean `axiom` declarations instead of `opaque` declarations because
    Blaster's imported `Data` / `TxOutRef` types do not provide the
    `Inhabited` instances Lean requires for bare `opaque` constants.
    Generated
    Lake projects now pin Lean 4.24.0 plus exact `PlutusCoreBlaster`,
    `CardanoLedgerApiBlaster`, and `Lean-blaster` revisions in both
    `lakefile.lean` and `manifest.json`. The strict smoke theorem is
    now validator-backed and predicate-bearing
    (`blaster_deadline_accepts_theorem_test`): it proves
    `VALIDITY-RANGE START IS AFTER DEADLINE-TIMESTAMP THEN SCRIPT
    ACCEPTS` against a validator that performs
    `VALIDATE TIME-RANGE IS AFTER DEADLINE-TIMESTAMP`, and reaches
    Blaster `Valid` with `--blaster-prep-fuel 10000`; richer
    multi-predicate vesting/minting theorems are still generated but are
    not yet reliable default proof targets. Generated theorem declarations use
    `blaster (timeout: 10)` by default so solver failures are bounded
    once the tactic reaches the backend; `cabol compile
    --blaster-solver-timeout N` writes `blaster (timeout: N)` and
    records `lean.solverTimeoutSeconds` in `manifest.json`.
    Transaction-signed theorem predicates
    and Boolean validity-range endpoint helpers now lower through
    generated `cabolBoolHolds` / `cabolTxSignedBy` Prop wrappers
    instead of exposing direct `... = true` assumptions to Blaster.
    Count, total-quantity, and integer cardinality theorem predicates
    now lower through `cabolIntegerEquals`, a proof-friendly wrapper
    around paired `lessThanEqualsInteger` comparisons, instead of
    direct Lean Prop equality on integers. Threshold signer counts now
    lower through `cabolIntegerAtLeast`, again via
    `lessThanEqualsInteger`. A generated
    `blaster_outputs_at_script_theorem_test` obligations project was
    checked under Lake on 2026-06-07 to confirm the equality-heavy
    emitted obligations compile.
    A focused `blaster_signature_accepts_theorem_test` fixture now
    records the next proof-promotion target: a validator that performs
    `VALIDATE SIGNATURE OF BENEFICIARY-PKH` and states
    `TRANSACTION SIGNED BY BENEFICIARY-PKH THEN SCRIPT ACCEPTS`.
    Artifact checks validate the generated theorem, helper, and
    manifest text. After the `Prepared.lean` / `Obligations.lean`
    split, a 2026-06-07 Lake run built
    `CabolBlaster.Obligations` in a few seconds but spent several
    minutes in `CabolBlaster.Prepared`; do not promote it to the strict
    proof gate until `#prep_uplc` preparation completes within the
    bounded Lake window or the validator lowering is reduced. A
    2026-06-14 rerun with `--blaster-prep-fuel 10000` and solver
    timeout 3 built `CabolBlaster.Spec`, then remained in
    `CabolBlaster.Prepared` for several minutes before the probe was
    stopped; this confirms the fixture is still a preparation
    bottleneck rather than a routine strict-smoke target.
    `blaster_signature_predicate_accepts_theorem_test` is the strict
    proof target for the signer predicate itself: the validator accepts
    unconditionally, the source theorem states
    `TRANSACTION SIGNED BY BENEFICIARY-PKH THEN SCRIPT ACCEPTS`, the
    generated UPLC is nonrecursive, and the proof reaches Blaster
    `Valid` under Lake. This keeps strict coverage on
    `cabolTxSignedBy` lowering while the runtime `VALIDATE SIGNATURE`
    validator remains a separate preparation-performance target.
    `blaster_mint_selected_policy_asset_total_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to
    `MINT CONTAINING ASSET ... ... TOTAL-QUANTITY ...` with selected
    policy-id and asset-name constants. The minting validator accepts
    unconditionally, the generated UPLC is nonrecursive, and the proof
    reaches Blaster `Valid` under Lake.
    `blaster_mint_current_policy_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to
    `MINT CONTAINS CURRENT-POLICY-ID ASSET-COUNT ...`,
    `MINT CONTAINS CURRENT-POLICY-ID TOTAL-QUANTITY ...`, and
    `MINT CONTAINING ASSET CURRENT-POLICY-ID ... TOTAL-QUANTITY ...`.
    The minting validator accepts unconditionally, the generated UPLC
    is nonrecursive, and the proof reaches Blaster `Valid` under Lake.
    `blaster_output_count_accepts_theorem_test` adds the analogous
    validator-backed proof-promotion fixture for output cardinality:
    the validator calls `count-tx-outputs-at-script`, rejects unless
    the selected script hash has exactly one output, and states
    `OUTPUTS AT SCRIPT-HASH POOL-SCRIPT COUNT 1 THEN SCRIPT ACCEPTS`.
    Artifact checks validate that this lowers through
    `cabolIntegerEquals (cabolOutputsAtScriptHashCount ...) (1)` and
    records theorem diagnostics in the generated manifest. A
    2026-06-07 post-split Lake run likewise built
    `CabolBlaster.Obligations` quickly but then sat in
    `CabolBlaster.Prepared`; it is not yet a strict proof target.
    `blaster_output_count_predicate_accepts_theorem_test` is the
    strict proof target for the output-count predicate itself: the
    validator accepts unconditionally, the source theorem states
    `OUTPUTS AT SCRIPT-HASH POOL-SCRIPT COUNT 1 THEN SCRIPT ACCEPTS`,
    the generated UPLC is nonrecursive, and the proof reaches Blaster
    `Valid` under Lake. This keeps strict coverage on
    `cabolOutputsAtScriptHashCount` / `cabolIntegerEquals` antecedent
    lowering while the runtime `count-tx-outputs-at-script` validator
    remains a separate preparation-performance target.
    `blaster_output_datum_field_predicate_accepts_theorem_test` extends
    that strict predicate-only coverage to
    `OUTPUTS AT SCRIPT-HASH ... WITH DATUM-FIELD ... COUNT ...` with
    redeemer-backed expected datum and count operands. The validator
    accepts unconditionally, the generated UPLC is nonrecursive, and
    the proof reaches Blaster `Valid` under Lake.
    `blaster_output_datum_from_predicate_accepts_theorem_test` extends
    that strict predicate-only coverage to
    `OUTPUTS AT SCRIPT-HASH ... WITH DATUM FROM ... REPLACING ... BY ...
    COUNT ...` with decoder-backed datum fields and a redeemer-backed
    replacement operand. The validator accepts unconditionally, the
    generated UPLC is nonrecursive, and the proof reaches Blaster
    `Valid` under Lake.
    `blaster_output_datum_hash_predicate_accepts_theorem_test` extends
    that strict predicate-only coverage to
    `OUTPUTS AT SCRIPT-HASH ... WITH DATUM-HASH ... COUNT ...` with a
    selected datum-hash constant. The validator accepts unconditionally,
    the generated UPLC is nonrecursive, and the proof reaches Blaster
    `Valid` under Lake.
    `blaster_output_asset_predicate_accepts_theorem_test` extends that
    strict predicate-only coverage to
    `OUTPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... COUNT ...` with
    selected policy-id and asset-name constants. The validator accepts
    unconditionally, the generated UPLC is nonrecursive, and the proof
    reaches Blaster `Valid` under Lake.
    `blaster_script_hash_asset_total_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to script-hash-filtered
    inputs, reference inputs, and outputs with `CONTAINING ASSET ...
    TOTAL-QUANTITY ...` predicates. The validator accepts
    unconditionally, the generated UPLC is nonrecursive, and the proof
    reaches Blaster `Valid` under Lake.
    `blaster_output_address_asset_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to
    `OUTPUTS AT ADDRESS ... CONTAINING ASSET ... COUNT ...` with a
    selected address plus selected policy-id and asset-name constants.
    The validator accepts unconditionally, the generated UPLC is
    nonrecursive, and the proof reaches Blaster `Valid` under Lake.
    `blaster_address_asset_total_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to address-filtered inputs,
    reference inputs, and outputs with `CONTAINING ASSET ...
    TOTAL-QUANTITY ...` predicates. The validator accepts
    unconditionally, the generated UPLC is nonrecursive, and the proof
    reaches Blaster `Valid` under Lake.
    `blaster_address_datum_hash_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to address-filtered inputs,
    reference inputs, and outputs with `WITH DATUM-HASH ... COUNT ...`
    predicates. The validator accepts unconditionally, the generated
    UPLC is nonrecursive, and the proof reaches Blaster `Valid` under
    Lake.
    `blaster_address_datum_field_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to address-filtered inputs,
    reference inputs, and outputs with `WITH DATUM-FIELD ... EQUAL TO
    ... COUNT ...` and `WITH DATUM-FIELD ... CONSTR-TAG IS ... COUNT
    ...` predicates. The validator accepts unconditionally, the
    generated UPLC is nonrecursive, and the proof reaches Blaster
    `Valid` under Lake.
    `blaster_output_address_lovelace_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to
    `OUTPUTS AT ADDRESS ... WITH LOVELACE AT LEAST ... COUNT ...` with
    a selected address plus literal lovelace threshold and count
    operands. The validator accepts unconditionally, the generated UPLC
    is nonrecursive, and the proof reaches Blaster `Valid` under Lake.
    `blaster_output_address_count_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to
    `OUTPUTS AT ADDRESS ... COUNT ...` with a selected address and
    literal count operand. The validator accepts unconditionally, the
    generated UPLC is nonrecursive, and the proof reaches Blaster
    `Valid` under Lake.
    `blaster_output_address_lovelace_total_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to
    `OUTPUTS AT ADDRESS ... WITH LOVELACE TOTAL-QUANTITY ...` with a
    selected address and literal lovelace total operand. The validator
    accepts unconditionally, the generated UPLC is nonrecursive, and
    the proof reaches Blaster `Valid` under Lake.
    `blaster_reference_input_utxo_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to
    `REFERENCE-INPUTS CONTAIN ... COUNT ...` with a selected UTxO
    reference constant. The validator accepts unconditionally, the
    generated UPLC is nonrecursive, and the proof reaches Blaster
    `Valid` under Lake.
    `blaster_input_utxo_predicate_accepts_theorem_test` adds the
    matching strict predicate-only coverage for
    `INPUTS CONTAIN ... COUNT ...` with a selected UTxO reference
    constant. The validator accepts unconditionally, the generated UPLC
    is nonrecursive, and the proof reaches Blaster `Valid` under Lake.
    `blaster_input_asset_predicate_accepts_theorem_test` extends strict
    predicate-only coverage to
    `INPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... COUNT ...` with
    selected script hash, policy-id, and asset-name constants. The
    validator accepts unconditionally, the generated UPLC is nonrecursive,
    and the proof reaches Blaster `Valid` under Lake.
    `blaster_input_address_count_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to
    `INPUTS AT ADDRESS ... COUNT ...` with a selected address and
    literal count operand. The validator accepts unconditionally, the
    generated UPLC is nonrecursive, and the proof reaches Blaster
    `Valid` under Lake.
    `blaster_input_address_lovelace_total_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to
    `INPUTS AT ADDRESS ... WITH LOVELACE TOTAL-QUANTITY ...` with a
    selected address and literal lovelace total operand. The validator
    accepts unconditionally, the generated UPLC is nonrecursive, and
    the proof reaches Blaster `Valid` under Lake.
    `blaster_input_address_asset_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to
    `INPUTS AT ADDRESS ... CONTAINING ASSET ... COUNT ...` with a
    selected address plus selected policy-id and asset-name constants.
    The validator accepts unconditionally, the generated UPLC is
    nonrecursive, and the proof reaches Blaster `Valid` under Lake.
    `blaster_input_address_lovelace_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to
    `INPUTS AT ADDRESS ... WITH LOVELACE AT LEAST ... COUNT ...` with
    a selected address plus literal lovelace threshold and count
    operands. The validator accepts unconditionally, the generated UPLC
    is nonrecursive, and the proof reaches Blaster `Valid` under Lake.
    `blaster_reference_input_asset_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to
    `REFERENCE-INPUTS AT SCRIPT-HASH ... CONTAINING ASSET ... COUNT ...`
    with selected script hash, policy-id, and asset-name constants. The
    validator accepts unconditionally, the generated UPLC is nonrecursive,
    and the proof reaches Blaster `Valid` under Lake.
    `blaster_reference_input_address_count_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to
    `REFERENCE-INPUTS AT ADDRESS ... COUNT ...` with a selected address
    and literal count operand. The validator accepts unconditionally, the
    generated UPLC is nonrecursive, and the proof reaches Blaster
    `Valid` under Lake.
    `blaster_reference_input_address_lovelace_total_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to
    `REFERENCE-INPUTS AT ADDRESS ... WITH LOVELACE TOTAL-QUANTITY ...`
    with a selected address and literal lovelace total operand. The
    validator accepts unconditionally, the generated UPLC is
    nonrecursive, and the proof reaches Blaster `Valid` under Lake.
    `blaster_reference_input_address_asset_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to
    `REFERENCE-INPUTS AT ADDRESS ... CONTAINING ASSET ... COUNT ...`
    with a selected address plus selected policy-id and asset-name
    constants. The validator accepts unconditionally, the generated UPLC
    is nonrecursive, and the proof reaches Blaster `Valid` under Lake.
    `blaster_reference_input_address_lovelace_predicate_accepts_theorem_test`
    extends strict predicate-only coverage to
    `REFERENCE-INPUTS AT ADDRESS ... WITH LOVELACE AT LEAST ... COUNT
    ...` with a selected address plus literal lovelace threshold and
    count operands. The validator accepts unconditionally, the generated
    UPLC is nonrecursive, and the proof reaches Blaster `Valid` under
    Lake.
    `blaster_redeemer_tag_accepts_theorem_test` is now the second
    strict validator-backed predicate proof target: it branches on the
    current redeemer constructor with `EVALUATE MATCHING`, states
    `CURRENT-REDEEMER CONSTR-TAG IS 1 THEN SCRIPT ACCEPTS`, and
    reaches Blaster `Valid` under Lake.
    `blaster_redeemer_field_tag_accepts_theorem_test` is the third
    strict validator-backed predicate proof target: the validator binds
    the current redeemer with nested `EVALUATE MATCHING`, accepts only
    when redeemer field 1 has constructor tag 2, states
    `CURRENT-REDEEMER DATA-FIELD 1 CONSTR-TAG IS 2 THEN SCRIPT
    ACCEPTS`, and reaches Blaster `Valid` under Lake. Keep this
    binder-based shape for current-redeemer field-tag proofs; an
    exploratory version that used `CALL "data-constr-field-data"` on
    the linkage record name instead of the matching binder produced a
    genuine Blaster counterexample because that procedure path does
    not currently constrain exactly the same raw-current-redeemer field
    as the theorem predicate.
    `blaster_redeemer_field_equals_accepts_theorem_test` is the fourth
    strict validator-backed predicate proof target: the validator binds
    two raw redeemer fields with `EVALUATE MATCHING`, checks them with
    `CALL "data-equals"`, states
    `CURRENT-REDEEMER DATA-FIELD 1 EQUAL TO EXPECTED-PAYLOAD OF
    EQ-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
    under Lake. This gives the first strict proof target for
    current-redeemer raw `DATA-FIELD ... EQUAL TO ...` predicates.
    `blaster_redeemer_field_compare_accepts_theorem_test` is the fifth
    strict validator-backed predicate proof target: the validator binds
    the current redeemer's integer payload with `EVALUATE MATCHING`,
    accepts only when it is not below the decoded lower bound, states
    `CURRENT-REDEEMER DATA-FIELD 1 IS NOT LESS THAN LOWER-BOUND OF
    CMP-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
    under Lake. This promotes current-redeemer raw `DATA-FIELD ...`
    integer-comparison predicates into the strict proof smoke set.
    `blaster_redeemer_field_upper_bound_accepts_theorem_test` is the
    sixth strict validator-backed predicate proof target: the validator
    binds the current redeemer's integer payload with
    `EVALUATE MATCHING`, accepts only when it is not above the decoded
    upper bound, states `CURRENT-REDEEMER DATA-FIELD 1 IS NOT GREATER
    THAN UPPER-BOUND OF BOUND-REDEEMER THEN SCRIPT ACCEPTS`, and
    reaches Blaster `Valid` under Lake. This covers the upper-bound
    side of current-redeemer raw `DATA-FIELD ...` integer-comparison
    acceptance proofs.
    `blaster_redeemer_equals_accepts_theorem_test` is the seventh strict
    validator-backed predicate proof target: the validator compares the
    whole raw redeemer with the spending datum via `CALL "data-equals"`,
    states `IF SCRIPT ACCEPTS THEN CURRENT-REDEEMER IS EQ-DATUM`, and
    reaches Blaster `Valid` under Lake. This covers whole-current-redeemer
    equality in the success-implies-predicate direction.
    `blaster_policy_id_accepts_theorem_test` is the eighth strict
    validator-backed predicate proof target: the minting validator
    accepts only when `CURRENT-POLICY-ID` equals the decoder-backed
    redeemer policy field, states `CURRENT-POLICY-ID IS
    EXPECTED-POLICY-ID OF POLICY-REDEEMER THEN SCRIPT ACCEPTS`, and
    reaches Blaster `Valid` under Lake. The supporting CPS fix treats
    procedure-level `CURRENT-POLICY-ID` byte comparisons as
    Data-backed bytestring comparisons, unwrapping the preamble-bound
    `Data.B` value before `equalsByteString`.
    `blaster_spending_utxo_accepts_theorem_test` is the fortieth
    strict validator-backed predicate proof target: the spending
    validator binds `CURRENT-SPENDING-UTXO` from the V3
    `SpendingScript` preamble, accepts only when it equals selected
    UTxO `EXPECTED-UTXO`, states `CURRENT-SPENDING-UTXO IS
    EXPECTED-UTXO THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
    under Lake. This adds strict proof coverage for
    current-spending-UTxO acceptance from selected-UTxO assumptions.
    The validator body uses field-wise TxOutRef checks because
    Blaster preparation currently rejects the simplified Boolean shape
    produced by whole-TxOutRef `equalsData`; direct procedure-side
    TxOutRef `equalsData` lowering is covered by compiler unit and
    negative tests.
    `blaster_cert_index_accepts_theorem_test` is the ninth strict
    validator-backed predicate proof target: the certifying validator
    accepts only when `CURRENT-CERT-INDEX` equals the decoder-backed
    redeemer integer field, states `CURRENT-CERT-INDEX IS
    EXPECTED-CERT-INDEX OF CERT-REDEEMER THEN SCRIPT ACCEPTS`, and
    reaches Blaster `Valid` under Lake. This adds strict proof coverage
    for the certifying script-purpose preamble bindings.
    `blaster_cert_index_compare_accepts_theorem_test` is the
    thirty-eighth strict validator-backed predicate proof target: the
    certifying validator accepts only when `CURRENT-CERT-INDEX` is not
    greater than the decoder-backed redeemer integer field, states
    `CURRENT-CERT-INDEX IS NOT GREATER THAN MAX-CERT-INDEX OF
    CERT-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
    under Lake. This adds strict proof coverage for certifying
    script-purpose index integer-comparison predicates.
    `blaster_proposal_index_accepts_theorem_test` is the tenth strict
    validator-backed predicate proof target: the proposing validator
    accepts only when `CURRENT-PROPOSAL-INDEX` equals the
    decoder-backed redeemer integer field, states
    `CURRENT-PROPOSAL-INDEX IS EXPECTED-PROPOSAL-INDEX OF
    PROPOSAL-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster
    `Valid` under Lake. This records the selected proposal-index
    binding support for proposing scripts and should not be re-opened
    without a concrete compiler or Blaster modeling issue.
    `blaster_proposal_index_compare_accepts_theorem_test` is the
    thirty-ninth strict validator-backed predicate proof target: the
    proposing validator accepts only when `CURRENT-PROPOSAL-INDEX` is
    not less than the decoder-backed redeemer integer field, states
    `CURRENT-PROPOSAL-INDEX IS NOT LESS THAN MIN-PROPOSAL-INDEX OF
    PROPOSAL-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster
    `Valid` under Lake. This adds strict proof coverage for proposing
    script-purpose index integer-comparison predicates.
    `blaster_stake_credential_key_hash_accepts_theorem_test` is the
    eleventh strict validator-backed predicate proof target: the
    rewarding validator pattern-matches `CURRENT-STAKE-CRED` as a
    public-key credential, accepts only when the nested key hash equals
    the decoder-backed redeemer bytes field, states
    `CURRENT-STAKE-CRED KEY-HASH IS EXPECTED-STAKE-KEY-HASH OF
    REWARD-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
    under Lake. This adds strict proof coverage for rewarding
    script-purpose preamble bindings and the stake credential Data
    shape.
    `blaster_stake_credential_script_hash_accepts_theorem_test` is the
    twelfth strict validator-backed predicate proof target: the
    rewarding validator pattern-matches `CURRENT-STAKE-CRED` as a
    script credential, accepts only when the nested script hash equals
    the decoder-backed redeemer bytes field, states
    `CURRENT-STAKE-CRED SCRIPT-HASH IS EXPECTED-STAKE-SCRIPT-HASH OF
    REWARD-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
    under Lake. This adds strict proof coverage for the script
    credential branch of rewarding script-purpose preamble bindings.
    `blaster_voter_committee_script_hash_accepts_theorem_test` is the
    thirteenth strict validator-backed predicate proof target: the
    voting validator pattern-matches `CURRENT-VOTER` as a committee
    voter with a script credential, accepts only when the nested script
    hash equals the decoder-backed redeemer bytes field, states
    `CURRENT-VOTER COMMITTEE SCRIPT-HASH IS
    EXPECTED-COMMITTEE-SCRIPT-HASH OF VOTE-REDEEMER THEN SCRIPT
    ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds strict
    proof coverage for the nested committee script credential branch
    of voting script-purpose preamble bindings.
    `blaster_voter_committee_key_hash_accepts_theorem_test` is the
    fourteenth strict validator-backed predicate proof target: the
    voting validator pattern-matches `CURRENT-VOTER` as a committee
    voter with a public-key credential, accepts only when the nested
    key hash equals the decoder-backed redeemer bytes field, states
    `CURRENT-VOTER COMMITTEE KEY-HASH IS
    EXPECTED-COMMITTEE-KEY-HASH OF VOTE-REDEEMER THEN SCRIPT ACCEPTS`,
    and reaches Blaster `Valid` under Lake. This adds strict proof
    coverage for the nested committee key credential branch of voting
    script-purpose preamble bindings.
    `blaster_voter_drep_script_hash_accepts_theorem_test` is the
    fifteenth strict validator-backed predicate proof target: the
    voting validator pattern-matches `CURRENT-VOTER` as a DRep voter
    with a script credential, accepts only when the nested script hash
    equals the decoder-backed redeemer bytes field, states
    `CURRENT-VOTER DREP SCRIPT-HASH IS EXPECTED-DREP-SCRIPT-HASH OF
    VOTE-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
    under Lake. This adds strict proof coverage for the nested DRep
    script credential branch of voting script-purpose preamble
    bindings.
    `blaster_voter_drep_key_hash_accepts_theorem_test` is the sixteenth
    strict validator-backed predicate proof target: the voting
    validator pattern-matches `CURRENT-VOTER` as a DRep voter with a
    public-key credential, accepts only when the nested key hash equals
    the decoder-backed redeemer bytes field, states
    `CURRENT-VOTER DREP KEY-HASH IS EXPECTED-DREP-KEY-HASH OF
    VOTE-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
    under Lake. This adds strict proof coverage for voting
    script-purpose preamble bindings and the nested voter credential
    Data shape.
    `blaster_voter_stake_pool_key_hash_accepts_theorem_test` is the
    seventeenth strict validator-backed predicate proof target: the
    voting validator pattern-matches `CURRENT-VOTER` as a stake-pool
    voter, accepts only when the stake-pool key hash equals the
    decoder-backed redeemer bytes field, states `CURRENT-VOTER
    STAKE-POOL KEY-HASH IS EXPECTED-STAKE-POOL-KEY-HASH OF
    VOTE-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
    under Lake. This adds strict proof coverage for the stake-pool
    voter branch of voting script-purpose preamble bindings.
    `blaster_cert_tag_accepts_theorem_test` is the eighteenth strict
    validator-backed predicate proof target: the certifying validator
    extracts `CURRENT-CERTIFICATE`'s constructor tag with
    `CALL "data-constr-tag"`, accepts only when it equals the
    decoder-backed redeemer integer field, states
    `CURRENT-CERTIFICATE CONSTR-TAG IS EXPECTED-CERT-TAG OF
    CERT-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
    under Lake. This adds strict proof coverage for the current
    certificate's raw `Data` shape and tag predicate.
    `blaster_proposal_tag_accepts_theorem_test` is the nineteenth
    strict validator-backed predicate proof target: the proposing
    validator extracts `CURRENT-PROPOSAL`'s constructor tag with
    `CALL "data-constr-tag"`, accepts only when it equals the
    decoder-backed redeemer integer field, states `CURRENT-PROPOSAL
    CONSTR-TAG IS EXPECTED-PROPOSAL-TAG OF PROPOSAL-REDEEMER THEN
    SCRIPT ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds
    strict proof coverage for the current proposal's raw `Data` shape
    and tag predicate.
    `blaster_proposal_action_tag_accepts_theorem_test` is the twentieth
    strict validator-backed predicate proof target: the proposing
    validator projects `CURRENT-PROPOSAL` field 2 with
    `CALL "data-constr-field-data"` to obtain the governance action,
    extracts its constructor tag with `CALL "data-constr-tag"`, accepts
    only when it equals the decoder-backed redeemer integer field,
    states `CURRENT-PROPOSAL ACTION CONSTR-TAG IS EXPECTED-ACTION-TAG
    OF PROPOSAL-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster
    `Valid` under Lake. This proves the typed Blaster governance-action
    predicate matches the compiled raw `Data` proposal field projection.
    `blaster_stake_credential_tag_accepts_theorem_test` is the
    twenty-first strict validator-backed predicate proof target: the
    rewarding validator extracts `CURRENT-STAKE-CRED`'s constructor tag
    with `CALL "data-constr-tag"`, accepts only when it equals the
    decoder-backed redeemer integer field, states `CURRENT-STAKE-CRED
    CONSTR-TAG IS EXPECTED-STAKE-CRED-TAG OF REWARD-REDEEMER THEN
    SCRIPT ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds
    strict proof coverage for the current stake credential's raw `Data`
    shape and tag predicate.
    `blaster_voter_tag_accepts_theorem_test` is the twenty-second
    strict validator-backed predicate proof target: the voting validator
    extracts `CURRENT-VOTER`'s constructor tag with
    `CALL "data-constr-tag"`, accepts only when it equals the
    decoder-backed redeemer integer field, states `CURRENT-VOTER
    CONSTR-TAG IS EXPECTED-VOTER-TAG OF VOTE-REDEEMER THEN SCRIPT
    ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds strict
    proof coverage for the current voter's raw `Data` shape and tag
    predicate.
    `blaster_voter_data_field_accepts_theorem_test` is the twenty-third
    strict validator-backed predicate proof target: the voting validator
    extracts `CURRENT-VOTER` field 0 with
    `CALL "data-constr-field-data"`, accepts only when `CALL
    "data-equals"` reports that it equals the decoder-backed redeemer
    data field, states `CURRENT-VOTER DATA-FIELD 0 EQUAL TO
    EXPECTED-VOTER-CREDENTIAL OF VOTE-REDEEMER THEN SCRIPT ACCEPTS`,
    and reaches Blaster `Valid` under Lake. This adds strict proof
    coverage for current-voter data-field equality, not just its raw
    constructor tag.
    `blaster_voter_data_field_compare_accepts_theorem_test` is the
    thirty-seventh strict validator-backed predicate proof target: the
    voting validator extracts `CURRENT-VOTER` field 0 with `CALL
    "data-constr-field-int"`, accepts only when it is not less than the
    decoder-backed redeemer integer field, states `CURRENT-VOTER
    DATA-FIELD 0 IS NOT LESS THAN VOTER-CREDENTIAL-LOWER-BOUND OF
    VOTE-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster `Valid`
    under Lake. This adds strict proof coverage for current-voter
    data-field integer-comparison predicates.
    `blaster_proposal_data_field_accepts_theorem_test` is the
    twenty-fourth strict validator-backed predicate proof target: the
    proposing validator extracts `CURRENT-PROPOSAL` field 1 with
    `CALL "data-constr-field-data"`, accepts only when `CALL
    "data-equals"` reports that it equals the decoder-backed redeemer
    data field, states `CURRENT-PROPOSAL DATA-FIELD 1 EQUAL TO
    EXPECTED-RETURN-ADDRESS OF PROPOSAL-REDEEMER THEN SCRIPT ACCEPTS`,
    and reaches Blaster `Valid` under Lake. This adds strict proof
    coverage for current-proposal data-field equality, complementing the
    current-proposal tag and action-tag acceptance targets.
    `blaster_proposal_data_field_compare_accepts_theorem_test` is the
    thirty-fourth strict validator-backed predicate proof target: the
    proposing validator extracts `CURRENT-PROPOSAL` field 1 with `CALL
    "data-constr-field-int"`, accepts only when it is not greater than
    the decoder-backed redeemer integer field, states
    `CURRENT-PROPOSAL DATA-FIELD 1 IS NOT GREATER THAN
    PROPOSAL-UPPER-BOUND OF PROPOSAL-REDEEMER THEN SCRIPT ACCEPTS`,
    and reaches Blaster `Valid` under Lake. This adds strict proof
    coverage for current-proposal data-field integer-comparison
    predicates.
    `blaster_proposal_action_data_field_accepts_theorem_test` is the
    twenty-fifth strict validator-backed predicate proof target: the
    proposing validator extracts `CURRENT-PROPOSAL` field 2 as the
    governance action, extracts that action's field 0 with
    `CALL "data-constr-field-data"`, accepts only when `CALL
    "data-equals"` reports that it equals the decoder-backed redeemer
    data field, states `CURRENT-PROPOSAL ACTION DATA-FIELD 0 EQUAL TO
    EXPECTED-ACTION-DESTINATION OF PROPOSAL-REDEEMER THEN SCRIPT
    ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds strict
    proof coverage for current-proposal governance-action data-field
    equality.
    `blaster_proposal_action_data_field_compare_accepts_theorem_test`
    is the thirty-fifth strict validator-backed predicate proof target:
    the proposing validator extracts `CURRENT-PROPOSAL` field 2 as the
    governance action, extracts that action's field 0 with `CALL
    "data-constr-field-int"`, accepts only when it is greater than the
    decoder-backed redeemer integer field, states `CURRENT-PROPOSAL
    ACTION DATA-FIELD 0 IS GREATER THAN ACTION-LOWER-BOUND OF
    PROPOSAL-REDEEMER THEN SCRIPT ACCEPTS`, and reaches Blaster
    `Valid` under Lake. This adds strict proof coverage for
    current-proposal governance-action data-field integer-comparison
    predicates.
    `blaster_proposal_action_data_field_tag_accepts_theorem_test` is
    the twenty-sixth strict validator-backed predicate proof target: the
    proposing validator extracts `CURRENT-PROPOSAL` field 2 as the
    governance action, extracts that action's field 0, extracts the
    nested field's constructor tag with `CALL "data-constr-tag"`,
    accepts only when it equals the decoder-backed redeemer integer
    field, states `CURRENT-PROPOSAL ACTION DATA-FIELD 0 CONSTR-TAG IS
    EXPECTED-ACTION-DESTINATION-TAG OF PROPOSAL-REDEEMER THEN SCRIPT
    ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds strict
    proof coverage for current-proposal governance-action data-field
    constructor-tag predicates.
    `blaster_cert_data_field_accepts_theorem_test` is the
    twenty-seventh strict validator-backed predicate proof target: the
    certifying validator extracts `CURRENT-CERTIFICATE` field 0 with
    `CALL "data-constr-field-data"`, accepts only when `CALL
    "data-equals"` reports that it equals the decoder-backed redeemer
    data field, states `CURRENT-CERTIFICATE DATA-FIELD 0 EQUAL TO
    EXPECTED-CERT-PAYLOAD OF CERT-REDEEMER THEN SCRIPT ACCEPTS`, and
    reaches Blaster `Valid` under Lake. This adds strict proof coverage
    for current-certificate data-field equality, complementing the
    current-certificate constructor-tag acceptance target.
    `blaster_cert_data_field_compare_accepts_theorem_test` is the
    thirty-third strict validator-backed predicate proof target: the
    certifying validator extracts `CURRENT-CERTIFICATE` field 0 with
    `CALL "data-constr-field-int"`, accepts only when it is not less
    than the decoder-backed redeemer integer field, states
    `CURRENT-CERTIFICATE DATA-FIELD 0 IS NOT LESS THAN
    MIN-CERT-VALUE OF CERT-REDEEMER THEN SCRIPT ACCEPTS`, and reaches
    Blaster `Valid` under Lake. This adds strict proof coverage for
    current-certificate data-field integer-comparison predicates.
    `blaster_cert_data_field_tag_accepts_theorem_test` is the
    twenty-eighth strict validator-backed predicate proof target: the
    certifying validator extracts `CURRENT-CERTIFICATE` field 0 with
    `CALL "data-constr-field-data"`, extracts that nested field's
    constructor tag with `CALL "data-constr-tag"`, accepts only when it
    equals the decoder-backed redeemer integer field, states
    `CURRENT-CERTIFICATE DATA-FIELD 0 CONSTR-TAG IS
    EXPECTED-CERT-PAYLOAD-TAG OF CERT-REDEEMER THEN SCRIPT ACCEPTS`,
    and reaches Blaster `Valid` under Lake. This adds strict proof
    coverage for current-certificate data-field constructor-tag
    predicates.
    `blaster_stake_credential_data_field_accepts_theorem_test` is the
    twenty-ninth strict validator-backed predicate proof target: the
    rewarding validator extracts `CURRENT-STAKE-CRED` field 0 with
    `CALL "data-constr-field-data"`, accepts only when `CALL
    "data-equals"` reports that it equals the decoder-backed redeemer
    data field, states `CURRENT-STAKE-CRED DATA-FIELD 0 EQUAL TO
    EXPECTED-STAKE-CREDENTIAL OF REWARD-REDEEMER THEN SCRIPT ACCEPTS`,
    and reaches Blaster `Valid` under Lake. This adds strict proof
    coverage for current-stake-cred data-field equality, complementing
    its key-hash, script-hash, and constructor-tag acceptance targets.
    `blaster_stake_credential_data_field_compare_accepts_theorem_test`
    is the thirty-sixth strict validator-backed predicate proof
    target: the rewarding validator extracts `CURRENT-STAKE-CRED` field
    0 with `CALL "data-constr-field-int"`, accepts only when it is
    greater than the decoder-backed redeemer integer field, states
    `CURRENT-STAKE-CRED DATA-FIELD 0 IS GREATER THAN
    STAKE-CREDENTIAL-LOWER-BOUND OF REWARD-REDEEMER THEN SCRIPT
    ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds strict
    proof coverage for current-stake-cred data-field integer-comparison
    predicates.
    `blaster_proposal_data_field_tag_accepts_theorem_test` is the
    thirtieth strict validator-backed predicate proof target: the
    proposing validator extracts `CURRENT-PROPOSAL` field 1 with
    `CALL "data-constr-field-data"`, extracts that nested field's
    constructor tag with `CALL "data-constr-tag"`, accepts only when it
    equals the decoder-backed redeemer integer field, states
    `CURRENT-PROPOSAL DATA-FIELD 1 CONSTR-TAG IS
    EXPECTED-RETURN-ADDRESS-TAG OF PROPOSAL-REDEEMER THEN SCRIPT
    ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds strict
    proof coverage for current-proposal data-field constructor-tag
    predicates.
    `blaster_proposal_current_proposal_accepts_theorem_test` is the
    forty-second strict proof target: the proposing validator accepts,
    the source theorem states `IF SCRIPT ACCEPTS THEN CURRENT-PROPOSAL
    IS PROPOSAL`, and reaches Blaster `Valid` under Lake. This adds
    strict proof coverage for the top-level current-proposal linkage
    binding.
    `blaster_stake_credential_data_field_tag_accepts_theorem_test` is
    the thirty-first strict validator-backed predicate proof target:
    the rewarding validator extracts `CURRENT-STAKE-CRED` field 0 with
    `CALL "data-constr-field-data"`, extracts that nested field's
    constructor tag with `CALL "data-constr-tag"`, accepts only when it
    equals the decoder-backed redeemer integer field, states
    `CURRENT-STAKE-CRED DATA-FIELD 0 CONSTR-TAG IS
    EXPECTED-STAKE-CREDENTIAL-TAG OF REWARD-REDEEMER THEN SCRIPT
    ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds strict
    proof coverage for current-stake-cred data-field constructor-tag
    predicates.
    `blaster_stake_credential_current_stake_accepts_theorem_test` is
    the forty-third strict proof target: the rewarding validator
    accepts, the source theorem states `IF SCRIPT ACCEPTS THEN
    CURRENT-STAKE-CRED IS REWARD-STAKE-CRED`, and reaches Blaster
    `Valid` under Lake. This adds strict proof coverage for the
    top-level current-stake-credential linkage binding.
    `blaster_voter_data_field_tag_accepts_theorem_test` is the
    thirty-second strict validator-backed predicate proof target: the
    voting validator extracts `CURRENT-VOTER` field 0 with
    `CALL "data-constr-field-data"`, extracts that nested field's
    constructor tag with `CALL "data-constr-tag"`, accepts only when it
    equals the decoder-backed redeemer integer field, states
    `CURRENT-VOTER DATA-FIELD 0 CONSTR-TAG IS
    EXPECTED-VOTER-CREDENTIAL-TAG OF VOTE-REDEEMER THEN SCRIPT
    ACCEPTS`, and reaches Blaster `Valid` under Lake. This adds strict
    proof coverage for current-voter data-field constructor-tag
    predicates.
    `blaster_voter_current_voter_accepts_theorem_test` is the
    forty-fourth strict proof target: the voting validator accepts, the
    source theorem states `IF SCRIPT ACCEPTS THEN CURRENT-VOTER IS
    VOTE-VOTER`, and reaches Blaster `Valid` under Lake. This adds
    strict proof coverage for the top-level current-voter linkage
    binding.
    The strict smoke script
    proves the deadline/time-range acceptance, predicate-only
    validity-range antecedent acceptance, transaction-signature
    predicate acceptance, function-derived public-key-hash signature
    predicate acceptance, output-count predicate acceptance,
    output datum-field predicate acceptance,
    redeemer-tag acceptance,
    redeemer-field-tag acceptance, redeemer-field-equality acceptance,
    redeemer-field integer-comparison acceptance, whole-redeemer
    equality safety, current-policy-id acceptance,
    selected-policy mint asset-total predicate acceptance,
    current-policy mint asset-count / total-quantity / asset-total
    predicate acceptance, current-cert-index
    acceptance, current-cert-index integer-comparison acceptance,
    current-certificate tag acceptance,
    current-certificate data-field equality acceptance,
    current-certificate data-field integer-comparison acceptance,
    current-certificate data-field constructor-tag acceptance,
    whole-current-certificate linkage equality,
    current-proposal-index acceptance, current-proposal tag acceptance,
    current-proposal action tag acceptance, current-proposal action
    data-field equality acceptance, current-proposal action data-field
    integer-comparison acceptance, current-proposal action data-field
    constructor-tag acceptance, current-proposal data-field
    equality acceptance, current-proposal data-field integer-comparison
    acceptance, current-proposal data-field constructor-tag
    acceptance, whole-current-proposal linkage equality,
    current-stake-cred key-hash
    acceptance, current-stake-cred script-hash acceptance,
    current-stake-cred tag acceptance, current-stake-cred data-field
    equality acceptance, current-stake-cred data-field constructor-tag
    acceptance, whole-current-stake-credential linkage equality, and
    current-voter committee script-hash, committee key-hash, DRep
    script-hash, DRep key-hash, stake-pool key-hash, and tag
    acceptance, plus current-voter data-field equality,
    constructor-tag acceptance, and whole-current-voter linkage
    equality theorems.
    Generated validity-range endpoint theorem predicates now require
    finite lower/upper bounds and compare the extracted endpoint
    timestamp, matching the current compiled `VALIDATE TIME-RANGE`
    operational behavior instead of broader interval-inclusion helpers.
    Generated theorem obligations now always include the theorem's
    `FOR ...` script-purpose guard plus purpose-specific script-shape
    guards such as the spending own-input and datum checks. `ASSUME
    VALID LEDGER CONTEXT` adds proof-friendly `cabolValidTxRange` /
    `cabolValidSignatories` wrappers, the non-empty-input
    `cabolHasTxInputs` transaction-shape guard, the current-redeemer
    map guard `cabolCurrentRedeemerPresent`, non-balance `validTxInfo`
    shape guards (`cabolValidInputs`, `cabolValidReferenceInputs`,
    `cabolValidOutputs`, `cabolPositiveFee`, `cabolValidMintValue`,
    `cabolValidWithdrawals`, `cabolValidRedeemerMap`,
    `cabolValidDatumMap`, `cabolValidVoterMap`,
    `cabolValidTreasuryAmount`, `cabolValidTreasuryDonation`), the
    `cabolValidScriptInfo` guard, a spending-specific
    `cabolSpendingOwnInputPresent` guard, a spending datum-shape
    `cabolSpendingInputDatumValid` guard, and generated datum/redeemer
    linkage-shape guards for the CABOL record model instead of the
    upstream `validScriptContext` predicate. Linkage-shape guards now
    keep broad root constructor assumptions for datum/redeemer records,
    but leaf field presence/type guards are theorem-specific: they are
    emitted only for fields referenced by theorem operands or needed to
    synthesize `... WITH DATUM FROM ...` predicates. This avoids
    irrelevant filler datum/redeemer guards in fixtures such as
    output-count acceptance while preserving the root redeemer
    constructor guard needed by current-redeemer field predicates; a
    targeted Lake rerun of
    `blaster_redeemer_field_tag_accepts_theorem_test` still reaches
    Blaster `Valid`. The
    remaining `validTxInfo` piece, exact transaction balance, is still
    deferred because direct `isBalanced`, fee-coverage, and
    order-based lovelace equality helper experiments currently hit
    Blaster's unsupported `Eq` path. This is separate from
    theorem-level integer count/total comparisons, which now avoid
    direct Prop equality.
    Single-signer and validity-range theorem predicate helpers now
    mirror the compiled UPLC's serialized TxInfo access paths:
    signatories are read from TxInfo field 8 and validity range
    endpoints from TxInfo field 7 instead of relying only on
    higher-level typed Ledger API predicates.
    A lowered-fuel proof spike on
    `blaster_deadline_accepts_theorem_test` can falsify at
    `CabolBlaster.Theorems` when generated with
    `--blaster-prep-fuel 200`, but reaches `Valid` at prep fuel 10000
    for the same source-level validity-range-acceptance obligation;
    treat the 200-fuel counterexample as CEK fuel exhaustion unless it
    reproduces at a sufficient prep fuel. A 2026-06-15 post-split full
    proof probe of `blaster_accepts_from_predicates_theorem_test` with
    prep fuel 10000, solver timeout 3, and
    `BLASTER_LAKE_TIMEOUT_SECONDS=1200` built `CabolBlaster.Spec`, then
    timed out with status 124 while building `CabolBlaster.Prepared`.
    Keep this fixture out of the strict smoke set until generated UPLC
    preparation is reduced or Blaster handles this validator shape
    faster.
    A 2026-06-07 exploratory run of
    `blaster_signature_accepts_theorem_test` with prep fuel 10000 and
    solver timeout 3 now builds `CabolBlaster.Obligations` quickly
    after the module split, but a full proof run spent several minutes
    in `CabolBlaster.Prepared`, despite the source theorem containing
    only the single-signature predicate mirrored by
    `VALIDATE SIGNATURE`. A 2026-06-14 rerun built `CabolBlaster.Spec`
    but again remained in `CabolBlaster.Prepared` for several minutes;
    keep this fixture out of the strict smoke set until preparation is
    reduced or Blaster handles the generated validator shape faster.
    Direct proof-friendly balance lowering remains deferred because
    `isBalanced`, fee-coverage, and order-based lovelace equality
    helpers still hit Blaster's unsupported `Eq` path, but balance is
    not currently proven to be the cause of this narrow lowered-fuel
    falsification. Structural Data/script-hash equality remains a
    separate proof-lowering concern from integer count/total predicate
    comparisons. The Nix dev
    shell includes `elan`, `lake`, `cvc5`, and `z3` for the generated
    `lean-toolchain`, Lake build, and solver backend. Generated Blaster projects
    now expose `cabol compile --blaster-prep-fuel N`, recorded as
    `lean.prepFuel` in `manifest.json`, so proof runs can lower the
    `#prep_uplc` fuel when isolating Lean elaboration or Blaster
    tactic failures without hand-editing generated Lean. They also
    expose `cabol compile --blaster-solver-timeout N`, recorded as
    `lean.solverTimeoutSeconds`, to tune the generated
    `blaster (timeout: N)` tactic backend bound. They also emit
    `CabolBlaster/Prepared.lean`, which owns `#import_uplc`,
    `#prep_uplc`, and `cabolBlasterPrepFuel`, plus
    `CabolBlaster/Obligations.lean`, which deliberately avoids UPLC
    preparation and owns the named lowered source obligations shared by
    proofs and diagnostics. The per-theorem helpers are
    `cabolBlasterDiagnostic_<theorem>_hypotheses`,
    `cabolBlasterDiagnostic_<theorem>_goal`, and
    `cabolBlasterDiagnostic_<theorem>_obligation`; the obligation takes
    `scriptAccepts : Prop` explicitly so `Obligations.lean` can build
    without preparing the validator. `CabolBlaster/Theorems.lean`
    imports `Prepared` and passes
    `isSuccessful (applied_<contract>.prop ctx)` into those named
    obligations after unfolding the shared definitions, while preserving
    the expanded lowered obligation in theorem comments for review.
    `CabolBlaster/Diagnostics.lean` imports the prepared and shared
    obligations modules and exposes
    `cabolBlasterDiagnosticExecState ctx`,
    `cabolBlasterDiagnosticExecSuccessful ctx`, and
    `cabolBlasterDiagnosticPropSuccessful ctx` for comparing concrete
    `.exec` behavior with the symbolic `.prop` path used by generated
    theorems. `manifest.json` records these theorem-specific diagnostic
    definition names and their owning module under
    `theoremDiagnostics`, records generated Lean theorem declaration
    module/name metadata under `theoremDeclarations`, records source theorem metadata
    under `sourceTheorems` (source location, source purpose, whether
    that purpose was explicit or defaulted from the contract, `ASSUME
    VALID LEDGER CONTEXT` status, accepts-implies vs
    predicates-imply-accepts direction, conclusion text, and predicate
    text), records unique explicit theorem parameter metadata under
    `theoremParameters`, with the shared manifest validator checking
    that the top-level registry matches the deduplicated per-theorem
    parameter metadata, records the CABOL source filename under
    `source.filename`, records the prepared module as
    `lean.prepared`, records the obligations module as
    `lean.obligations`, and generated `CabolBlaster.lean` imports
    `Spec`, `Prepared`, `Obligations`, `Theorems`, and `Diagnostics`.
    Manifest string values are emitted with JSON-aware escaping, and
    generator tests parse representative manifests with Yojson,
    including artifact paths containing quotes, backslashes, and
    newlines. It also records those Lake module build targets under
    `lean.buildTargets`, so external proof runners can drive generated
    projects from `manifest.json` without scraping README text, and
    records the aggregate package build as `lean.rootTarget`, plus
    proof-build requirements under `requirements`, including
    the manifest runner path, required `lake` / `git` / `cvc5` / `z3`
    commands, the `nix develop . --command lake` fallback, and the
    `BLASTER_LAKE_TIMEOUT_SECONDS` timeout knob. Each
    `sourceTheorems` entry also embeds its generated Lean theorem
    module/name and generated diagnostic hypotheses/goal/obligation
    module/name metadata, so proof automation can resolve a source
    theorem without cross-referencing the top-level registry arrays.
    The top-level registry arrays intentionally carry the same
    module/name and source-location metadata, so tools can start from
    either the source-theorem view or the registry view. Generator
    tests parse representative manifests and assert `sourceTheorems`,
    `theoremDeclarations`, and `theoremDiagnostics` source-location
    metadata as structured JSON, including filename and line/column
    span fields, and assert top-level declaration and diagnostic
    module/name metadata.
    `scripts/run_blaster_manifest.sh` is the manifest-driven runner for
    that field: it runs `lake update` and each recorded
    `lake build <target>`, supports a dry-run mode for CI checks, and
    falls back to `nix develop ... --command lake` when ambient `lake`
    is unavailable. Target overrides are checked against
    `lean.buildTargets` and `lean.rootTarget` unless explicitly
    bypassed for local experiments. The runner now parses
    `manifest.json` once up front and reports malformed JSON as an
    explicit manifest error, instead of printing Python tracebacks or
    falling through to an empty-target diagnostic.
    It also records `proofPreparation.recursiveUplc`,
    `proofPreparation.recursiveListWalker`, and
    `proofPreparation.preparedPhase`; generated `Prepared.lean` carries
    a matching warning when the imported UPLC contains CABOL's inlined
    strict fix-combinator plus list-walker builtins. This makes the
    current Blaster preparation bottleneck explicit for recursive ledger
    scans without changing generated validator semantics.
    Blaster project generation
    now rejects duplicate theorem names after Lean sanitization before
    emitting duplicate Lean declarations; manifest-only generation runs
    the same theorem validation. It also rejects duplicate selected
    binding names across `REFERENCE-SCRIPT-CONTROL` and
    `REFERENCE-INPUT-CONTROL` before theorem operands can resolve by
    declaration order. Theorem validation errors for
    duplicate Lean names, explicit purpose mismatches, and
    current-purpose predicate mismatches include CABOL source spans.
    Linkage-field kind mismatches and selected-binding kind mismatches
    now carry the same source spans, so type errors in theorem
    operands point directly to the relevant `THEOREM` block. Ambiguous
    and missing theorem linkage-field lookups now use the same
    source-located validation path. `FUNCTION ...` theorem operands
    now fail through that same path with an explicit "not yet supported
    by Blaster theorem lowering" diagnostic instead of a misleading
    missing-field or missing-binding error. Supported byte-string hash
    calls (`SHA-256` / `SHA2-256`, `SHA3-256`, `BLAKE2B-224`,
    `BLAKE2B-256`, and `KECCAK-256`) now lower to generated Lean
    helpers when used as bytes, `PUBKEY-HASH`, `TOKEN-NAME`,
    `SCRIPT-HASH`, or `DATUM-HASH` theorem operands, with one
    byte-compatible argument validated through the same source-span path. `FUNCTION
    SERIALISE-DATA(...)` now lowers in
    those same byte-string theorem operand positions by validating one
    Data-compatible argument and emitting a generated wrapper over
    `PlutusCore.Cbor.encodeData`, including nested hash-of-serialised-
    data datum-hash predicates. Byte-producing theorem operands now
    also include `FUNCTION APPEND-BYTESTRING`, `SLICE-BYTESTRING`,
    `INTEGER-TO-BYTESTRING`, `CONS-BYTESTRING`, and `REPLICATE-BYTE`.
    Runtime `FUNCTION` lowering now accepts the matching shorter
    `*-BYTES` aliases already recognized by Blaster theorem lowering
    (`APPEND-BYTES`, `SLICE-BYTES`, `LENGTH-BYTES`, `EQ-BYTES`,
    `LT-BYTES`, `LE-BYTES`, `CONS-BYTES`, the bitwise `*-BYTES`
    family, `TEST-BIT-BYTES`, `WRITE-BIT-BYTES`,
    `INTEGER-TO-BYTES`, and `BYTES-TO-INTEGER`) and maps them to the
    same UPLC bytes builtins as the `*-BYTESTRING` spellings. Blaster
    theorem regression coverage now exercises those aliases directly in
    byte, integer, and boolean predicate positions, including
    `BYTES-TO-INTEGER`, `TEST-BIT-BYTES`, `EQ-BYTES`, `LE-BYTES`, and
    `INTEGER-TO-BYTES`; the checked-in
    `blaster_bytes_alias_function_theorem_test.cabol` fixture and
    `bytes-alias-function` strict smoke selector keep this alias path
    proof-checked through generated Blaster projects.
    `INDEX-BYTESTRING` now lowers as an integer theorem operand over a
    byte operand and integer index, totalizing Blaster's
    `indexByteString` `.error` result to `0` for theorem helper
    generation. `TX-VALID-FROM()` and `TX-VALID-TO()` now lower as
    zero-argument integer theorem operands over the serialized
    TxInfo validity-range endpoint decoders; the strict smoke selector
    `tx-valid-endpoint-function` keeps that generated theorem path
    proof-checked. `VALUE-OF-MINT-ASSET`
    now lowers as an integer theorem operand over `txInfoMint`, with
    decoder-backed policy-id and asset-name argument support.
    `VALUE-OF-OUTPUT-ASSET` now lowers as an integer theorem operand
    over an indexed output's `txOutValue`, with the same policy-id and
    asset-name argument support and explicit non-negative literal
    output-index validation. `VALUE-SPENT-OF-ASSET` now lowers as an
    integer theorem operand over all resolved input values, with
    decoder-backed policy-id and asset-name argument support. The
    `value-spent-of-asset-function-accepts` strict smoke selector covers
    the predicate-implies-accepts proof direction for that operand and
    reaches Blaster `Valid` under Lake.
    `VALUE-PAID-TO-PUBKEY` now lowers as an integer theorem operand
    over outputs paid to a public key hash, with decoder-backed
    pubkey-hash, policy-id, and asset-name argument support. The
    `value-paid-to-pubkey-function-accepts` strict smoke selector covers
    the predicate-implies-accepts proof direction for that operand and
    reaches Blaster `Valid` under Lake.
    `SUM-INPUT-VALUE-AT-ADDRESS`, `SUM-OUTPUT-VALUE-AT-ADDRESS`,
    `COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST`, and
    `COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST` now lower as
    integer theorem operands over input/output address asset totals and
    lovelace threshold counts, with selected address constants,
    decoder-backed policy-id and asset-name operands, and integer
    minimum operands validated before Lean generation. The
    `address-value-function` strict smoke selector reaches Blaster
    `Valid` under Lake.
    `SUM-INPUT-VALUE-AT-SCRIPT` and
    `SUM-OUTPUT-VALUE-AT-SCRIPT` now lower as integer theorem operands
    over the generated script-hash asset-total helpers, with selected
    script-hash constants plus decoder-backed policy-id and asset-name
    argument support. `COUNT-TX-INPUTS-AT-SCRIPT` and
    `COUNT-TX-OUTPUTS-AT-SCRIPT` now lower as integer theorem operands
    over the generated script-hash input/output count helpers.
    Byte-producing theorem operands now also include
    the byte-producing bitwise family (`AND-BYTESTRING`,
    `OR-BYTESTRING`, `XOR-BYTESTRING`, `COMPLEMENT-BYTESTRING`,
    `SHIFT-BYTESTRING`, `ROTATE-BYTESTRING`, and
    `WRITE-BIT-BYTESTRING`) with source-span validation for byte,
    integer, and `TRUE` / `FALSE` flag arguments.
    `TEST-BIT-BYTESTRING` now lowers as a boolean theorem predicate
    with `FUNCTION TEST-BIT-BYTESTRING(bytes, index) IS TRUE` / `IS
    FALSE`, validating the byte operand and integer index and emitting
    a Prop-level match over Blaster's `readBit` through the generated
    `Spec.lean` / `Theorems.lean`; `.error` does not satisfy either
    truth value. Byte-string boolean predicates now lower through the
    same `FUNCTION ... IS TRUE` / `IS FALSE` theorem shape:
    `EQ-BYTESTRING`, `LESS-THAN-BYTESTRING`, and
    `LESS-THAN-EQUALS-BYTESTRING` validate both byte operands and emit
    Blaster `equalsByteString`, `lessThanByteString`, and
    `lessThanEqualsByteString` propositions. Runtime CABOL
    `FUNCTION LESS-THAN-EQUALS-BYTESTRING(left, right)` now lowers to
    the matching UPLC `lessThanEqualsByteString` builtin as well, so
    normal procedure code and theorem predicates share the same
    byte-string comparison surface. Signature-verification
    boolean predicates now lower through the same explicit theorem
    shape: `VERIFY-ED25519` / `VERIFY-ED25519-SIGNATURE`,
    `VERIFY-ECDSA-SECP256K1-SIGNATURE`, and
    `VERIFY-SCHNORR-SECP256K1-SIGNATURE` validate their public-key,
    message, and signature byte operands and emit Prop-level matches
    over Blaster's Ed25519 / secp256k1 verification functions; `.error`
    results satisfy neither `IS TRUE` nor `IS FALSE`. The checked-in
    strict fixture uses the short `VERIFY-ED25519` spelling so the
    runtime alias cannot drift away from theorem lowering. BLS12-381
    boolean theorem predicates now support `BLS12-381-G1-EQUAL`,
    `BLS12-381-G2-EQUAL`, and `BLS12-381-FINALVERIFY` through the same
    `FUNCTION ... IS TRUE` / `IS FALSE` theorem shape, including nested
    `UNCOMPRESS`, `HASHTOGROUP`, `ADD`, `NEG`, `SCALARMUL`,
    `MILLERLOOP`, and `MULMLRESULT` expressions. Generated Lean uses
    explicit `Except.ok` / `Except.error` propagation so malformed BLS
    inputs satisfy neither truth value. Byte-producing BLS theorem
    operands now support `BLS12-381-G1-COMPRESS` and
    `BLS12-381-G2-COMPRESS` over nested G1/G2 expressions anywhere a
    byte-string theorem operand is valid, including byte-string
    boolean predicates; invalid compression operands are rejected
    before Lean generation, while Blaster `Except.error` results
    totalize to the empty byte string like the existing byte-function
    theorem operands. The
    `blaster_bls_bool_function_predicate_theorem_test` fixture
    is in the strict smoke list and reaches Blaster `Valid` for
    `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`
    against the pinned Blaster dependencies. The
    `FUNCTION EQ-DATA`, `FUNCTION EQUALS-DATA`, and
    `FUNCTION DATA-EQUALS` theorem predicates now lower over raw
    `Data` operands, including nested
    `FUNCTION DATA-CONSTR-FIELD-DATA(...)`, through the same explicit
    `IS TRUE` / `IS FALSE` theorem shape. Procedure-side
    `FUNCTION EQ-DATA(...)`, `FUNCTION EQUALS-DATA(...)`, and
    `FUNCTION DATA-EQUALS(...)` now lower to the same UPLC
    `equalsData` builtin, keeping executable CABOL and theorem
    predicates aligned. Raw `Data` operands for these predicates also
    accept byte-producing theorem functions such as `FUNCTION SHA-256(...)`,
    lowering them as `Data.B (...)`, and integer-producing theorem
    functions such as `FUNCTION DATA-CONSTR-TAG(...)`, lowering them as
    `Data.I (...)`.
    Whole-current-redeemer predicates such as
    `CURRENT-REDEEMER IS ...` now carry regression coverage for those
    same byte- and integer-function raw `Data` operands, including
    generated helper ordering and unsupported-function diagnostics.
    Selected reference-input datum-field equality filters now carry
    the same byte-function raw `Data` regression coverage, so
    `WITH DATUM-FIELD N EQUAL TO FUNCTION SHA-256(...)` lowers through
    a generated `Data.B (...)` helper instead of an opaque Lean
    placeholder, with unsupported functions rejected before Lean
    generation.
    Selected reference-input datum-field comparison filters now also
    carry integer-function regression coverage, so
    `WITH DATUM-FIELD N IS NOT LESS THAN FUNCTION LENGTH-BYTESTRING(...)`
    collects the function's byte dependencies, emits the integer helper
    after those dependencies, and preserves targeted diagnostics for
    malformed integer functions such as bad `BYTESTRING-TO-INTEGER`
    endianness arguments.
    The
    `blaster_data_bool_function_predicate_theorem_test` fixture is in
    the strict smoke list and reaches Blaster `Valid` for
    `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`. The
    `blaster_bool_function_predicate_theorem_test` fixture is now
    also in the strict smoke list and reaches Blaster `Valid` for the
    same four modules under
    `USE_NIX_LAKE=1 BLASTER_LAKE_TIMEOUT_SECONDS=1200`, covering
    positive and negative `FUNCTION TEST-BIT-BYTESTRING` theorem
    predicates. The
    `blaster_bytestring_bool_function_predicate_theorem_test` fixture
    is now also in the strict smoke list and reaches Blaster `Valid`
    for the same four modules under
    `USE_NIX_LAKE=1 BLASTER_LAKE_TIMEOUT_SECONDS=1200`, covering
    `FUNCTION EQ-BYTESTRING`, `FUNCTION LESS-THAN-BYTESTRING`, and
    `FUNCTION LESS-THAN-EQUALS-BYTESTRING` boolean theorem predicates.
    The
    `blaster_integer_bool_function_predicate_theorem_test` fixture is
    now also in the strict smoke list and reaches Blaster `Valid` for
    the same four modules under
    `USE_NIX_LAKE=1 BLASTER_LAKE_TIMEOUT_SECONDS=1200`, covering
    `FUNCTION EQ-INTEGER`, `FUNCTION LESS-THAN-INTEGER`, and
    `FUNCTION LE-INTEGER` boolean theorem predicates, including both
    the positive and negative `EQ-INTEGER` branches, against the pinned
    Blaster dependencies. The
    `blaster_signature_bool_function_predicate_theorem_test` fixture is
    promoted to strict smoke coverage and reaches Blaster `Valid` for
    `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`. `WITH
    DATUM FROM ... REPLACING ...`
    source-record and replacement-field validation also runs before
    placeholder collision analysis and reports the source theorem span.
    Plain `make test-blaster` also parses every generated
    `manifest.json` and checks theorem registry consistency between
    `theorems`, `sourceTheorems`, `theoremDeclarations`, and
    `theoremDiagnostics`, including source-location agreement, via
    `scripts/validate_blaster_manifest.py`, and checks
    `theoremParameters` against per-theorem parameter metadata, so
    manifest field assertions are backed by a whole-corpus metadata
    validity check. The shared validator also checks that generated
    Lean build targets and proof-runner requirements include the
    expected Blaster modules, manifest runner, required proof commands,
    Nix Lake fallback, and timeout environment knob. It also validates
    top-level source/artifact path metadata, proof-preparation profile
    consistency, and the exact pinned Blaster dependency URLs and
    revisions used by generated Lake projects.
    Generated Blaster projects now
    include a `README.md` runbook listing source theorem names, Lean
    theorem names, source locations, generated artifacts, default
    fuel/timeout settings, the preferred manifest-runner command, and
    the raw Lake targets to build; the same smoke target checks that
    every generated project has that README.
    `make test-blaster-manifest-validator` covers the standalone
    manifest validator with a valid manifest, mismatched registry
    metadata, bad module metadata, and malformed JSON.
    `make test-blaster-manifest-runner` exercises the standalone
    manifest runner in dry-run mode, including manifest target
    overrides, root-target overrides, undeclared-target rejection, and
    missing-target validation. The optional Lake phase of
    `scripts/test_blaster.sh` and the required Lake phase of
    `scripts/test_blaster_smoke_strict.sh` now delegate to that same
    manifest runner, so CI and external proof runners consume one
    build-target interface.
    `make test-blaster-strict` now falls back to
    `nix develop ... --command lake` when `lake` is absent from the
    ambient PATH, while plain `make test-blaster` keeps the fast
    artifact-only default unless ambient `lake` exists or
    `USE_NIX_LAKE=1` is set. When that flag is set, the manifest runner
    deliberately ignores ambient `lake` and uses the flake command path.
    The strict/full path uses the manifest
    runner to build both
    `CabolBlaster.Spec` and `CabolBlaster.Obligations` for the rich
    generated theorem corpus before reserving actual theorem proof
    builds for the smoke/custom-fuel fixtures. `make test-blaster-smoke-strict` is the
    routine strict proof gate: it generates
    `blaster_true_theorem_test`,
    `blaster_deadline_accepts_theorem_test`,
    `blaster_range_accepts_theorem_test`,
    `blaster_signature_predicate_accepts_theorem_test`,
    `blaster_output_count_predicate_accepts_theorem_test`,
    `blaster_output_datum_field_predicate_accepts_theorem_test`,
    `blaster_output_datum_from_predicate_accepts_theorem_test`,
    `blaster_output_datum_hash_predicate_accepts_theorem_test`,
    `blaster_output_asset_predicate_accepts_theorem_test`,
    `blaster_transaction_fee_accepts_theorem_test`,
    `blaster_transaction_fee_compare_accepts_theorem_test`,
    `blaster_transaction_fee_upper_bound_accepts_theorem_test`,
    `blaster_redeemer_tag_accepts_theorem_test`,
    `blaster_redeemer_field_tag_accepts_theorem_test`,
    `blaster_redeemer_field_equals_accepts_theorem_test`,
    `blaster_redeemer_field_compare_accepts_theorem_test`, and
    `blaster_redeemer_field_upper_bound_accepts_theorem_test`, and
    `blaster_redeemer_equals_accepts_theorem_test`, and
    `blaster_policy_id_accepts_theorem_test`, and
    `blaster_cert_index_accepts_theorem_test`, and
    `blaster_cert_index_compare_accepts_theorem_test`, and
    `blaster_cert_tag_accepts_theorem_test`, and
    `blaster_cert_data_field_accepts_theorem_test`, and
    `blaster_cert_data_field_compare_accepts_theorem_test`, and
    `blaster_cert_data_field_tag_accepts_theorem_test`, and
    `blaster_cert_current_certificate_accepts_theorem_test`, and
    `blaster_proposal_index_accepts_theorem_test`, and
    `blaster_proposal_tag_accepts_theorem_test`, and
    `blaster_proposal_action_tag_accepts_theorem_test`, and
    `blaster_proposal_action_data_field_accepts_theorem_test`, and
    `blaster_proposal_action_data_field_compare_accepts_theorem_test`, and
    `blaster_proposal_action_data_field_tag_accepts_theorem_test`, and
    `blaster_proposal_data_field_accepts_theorem_test`, and
    `blaster_proposal_data_field_compare_accepts_theorem_test`, and
    `blaster_proposal_data_field_tag_accepts_theorem_test`, and
    `blaster_proposal_current_proposal_accepts_theorem_test`, and
    `blaster_stake_credential_key_hash_accepts_theorem_test`, and
    `blaster_stake_credential_script_hash_accepts_theorem_test`, and
    `blaster_stake_credential_tag_accepts_theorem_test`, and
    `blaster_stake_credential_data_field_accepts_theorem_test`, and
    `blaster_stake_credential_data_field_compare_accepts_theorem_test`, and
    `blaster_stake_credential_data_field_tag_accepts_theorem_test`, and
    `blaster_stake_credential_current_stake_accepts_theorem_test`, and
    `blaster_voter_tag_accepts_theorem_test`, and
    `blaster_voter_data_field_accepts_theorem_test`, and
    `blaster_voter_data_field_compare_accepts_theorem_test`, and
    `blaster_voter_data_field_tag_accepts_theorem_test`, and
    `blaster_voter_current_voter_accepts_theorem_test`, and
    `blaster_voter_committee_script_hash_accepts_theorem_test`, and
    `blaster_voter_committee_key_hash_accepts_theorem_test`, and
    `blaster_voter_drep_script_hash_accepts_theorem_test`, and
    `blaster_voter_drep_key_hash_accepts_theorem_test`, and
    `blaster_voter_stake_pool_key_hash_accepts_theorem_test`, and
    `blaster_current_datum_accepts_theorem_test`, and
    `blaster_current_datum_fields_accepts_theorem_test`, and
    `blaster_reference_input_utxo_predicate_accepts_theorem_test`, and
    `blaster_input_utxo_predicate_accepts_theorem_test`, and
    `blaster_input_asset_predicate_accepts_theorem_test`, and
    `blaster_input_address_count_predicate_accepts_theorem_test`, and
    `blaster_input_address_lovelace_total_predicate_accepts_theorem_test`, and
    `blaster_input_address_asset_predicate_accepts_theorem_test`, and
    `blaster_input_address_lovelace_predicate_accepts_theorem_test`, and
    `blaster_output_address_asset_predicate_accepts_theorem_test`, and
    `blaster_address_asset_total_predicate_accepts_theorem_test`, and
    `blaster_address_datum_hash_predicate_accepts_theorem_test`, and
    `blaster_address_datum_field_predicate_accepts_theorem_test`, and
    `blaster_address_datum_from_predicate_accepts_theorem_test`, and
    `blaster_script_hash_datum_from_predicate_accepts_theorem_test`, and
    `blaster_script_hash_datum_hash_predicate_accepts_theorem_test`, and
    `blaster_output_address_lovelace_predicate_accepts_theorem_test`, and
    `blaster_output_address_count_predicate_accepts_theorem_test`, and
    `blaster_output_address_lovelace_total_predicate_accepts_theorem_test`, and
    `blaster_script_hash_asset_total_predicate_accepts_theorem_test`, and
    `blaster_reference_input_asset_predicate_accepts_theorem_test`, and
    `blaster_reference_input_address_count_predicate_accepts_theorem_test`, and
    `blaster_reference_input_address_lovelace_total_predicate_accepts_theorem_test`, and
    `blaster_reference_input_address_asset_predicate_accepts_theorem_test`, and
    `blaster_reference_input_address_lovelace_predicate_accepts_theorem_test`, and
    `blaster_script_hash_lovelace_predicate_accepts_theorem_test`, and
    `blaster_mint_selected_policy_asset_total_predicate_accepts_theorem_test`, and
    `blaster_mint_current_policy_predicate_accepts_theorem_test`
    with prep fuel 10000 and
    requires Lake through the manifest runner,
    via the flake when needed, to build `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for all
    ninety-four projects, which validates one proof-pipeline smoke theorem
    plus the current predicate-bearing theorem suite while
    reporting whether a future failure is in UPLC preparation, source
    obligation lowering, theorem proving, or diagnostics. Set
    `BLASTER_SMOKE_CASES=deadline-accepts` (or a comma-separated subset
    of the ninety-four smoke labels) to run one focused strict project when
    investigating Lake performance. Set `BLASTER_SMOKE_CASES=list` to
    print the generated strict-smoke label list without requiring a
    built `cabol` executable or invoking Lake. Verified 2026-06-14: a
    direct manifest run for `blaster_true_theorem_test` with prep fuel
    10000 and solver timeout 3 built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`
    for the `SCRIPT ACCEPTS THEN TRUE` proof-pipeline baseline.
    Verified 2026-06-14: a direct manifest run for
    `blaster_signature_predicate_accepts_theorem_test` with prep fuel
    10000 and solver timeout 3 built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`
    for a single-signer predicate antecedent implying acceptance.
    Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=threshold-signatures-predicate-accepts make test-blaster-smoke-strict`
    built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for
    `blaster_threshold_signatures_predicate_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for a threshold-signer-count
    predicate antecedent implying acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_output_count_predicate_accepts_theorem_test` with prep fuel
    10000 and solver timeout 3 built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`
    for a script-hash output-count predicate antecedent implying
    acceptance.
    Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=script-hash-count-predicate-accepts make test-blaster-smoke-strict`
    built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for
    `blaster_script_hash_count_predicate_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for all three input,
    reference-input, and output script-hash count predicate antecedents
    implying acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_output_datum_field_predicate_accepts_theorem_test` with
    prep fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`
    for an output datum-field count predicate antecedent implying
    acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_output_datum_from_predicate_accepts_theorem_test` with
    prep fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`
    for an output datum-from count predicate antecedent implying
    acceptance.
    Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=script-hash-datum-from-predicate-accepts make test-blaster-smoke-strict`
    built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for
    `blaster_script_hash_datum_from_predicate_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for all three input,
    reference-input, and output script-hash datum-from count predicate
    antecedents implying acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_output_datum_hash_predicate_accepts_theorem_test` with
    prep fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`
    for an output datum-hash count predicate antecedent implying
    acceptance.
    Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=script-hash-datum-hash-predicate-accepts make test-blaster-smoke-strict`
    built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for
    `blaster_script_hash_datum_hash_predicate_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for all three input,
    reference-input, and output script-hash datum-hash count predicate
    antecedents implying acceptance.
    Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=script-hash-datum-field-predicate-accepts make test-blaster-smoke-strict`
    built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for
    `blaster_script_hash_datum_field_predicate_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for all six input,
    reference-input, and output script-hash datum-field equality/tag
    count predicate antecedents implying acceptance.
    Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=script-hash-datum-field-compare-predicate-accepts make test-blaster-smoke-strict`
    built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for
    `blaster_script_hash_datum_field_compare_predicate_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for all six input,
    reference-input, and output script-hash datum-field integer
    comparison count predicate antecedents implying acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_output_asset_predicate_accepts_theorem_test` with prep fuel
    10000 and solver timeout 3 built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`
    for an output asset-count predicate antecedent implying acceptance.
    Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=script-hash-asset-total-predicate-accepts make test-blaster-smoke-strict`
    built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for
    `blaster_script_hash_asset_total_predicate_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for all three input,
    reference-input, and output script-hash asset-total predicate
    antecedents implying acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_output_address_asset_predicate_accepts_theorem_test` with
    prep fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`
    for an output-address asset-count predicate antecedent implying
    acceptance.
    Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=address-asset-total-predicate-accepts make test-blaster-smoke-strict`
    built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for
    `blaster_address_asset_total_predicate_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for all three input,
    reference-input, and output address asset-total predicate
    antecedents implying acceptance.
    Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=address-datum-hash-predicate-accepts make test-blaster-smoke-strict`
    built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for
    `blaster_address_datum_hash_predicate_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for all three input,
    reference-input, and output address datum-hash count predicate
    antecedents implying acceptance.
    Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=address-datum-field-predicate-accepts make test-blaster-smoke-strict`
    built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for
    `blaster_address_datum_field_predicate_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for all six input,
    reference-input, and output address datum-field equality/tag count
    predicate antecedents implying acceptance.
    Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=address-datum-field-compare-predicate-accepts make test-blaster-smoke-strict`
    built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for
    `blaster_address_datum_field_compare_predicate_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for all six input,
    reference-input, and output address datum-field integer-comparison
    count predicate antecedents implying acceptance.
    Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=address-datum-from-predicate-accepts make test-blaster-smoke-strict`
    built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for
    `blaster_address_datum_from_predicate_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for all three input,
    reference-input, and output address datum-from count predicate
    antecedents implying acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_output_address_lovelace_predicate_accepts_theorem_test`
    with prep fuel 10000 and solver timeout 3 built
    `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
    build reported `✅ Valid` for an output-address lovelace-at-least
    count predicate antecedent implying acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_output_address_count_predicate_accepts_theorem_test` with
    prep fuel 10000 and solver timeout 3 built
    `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
    build reported `✅ Valid` for an output-address count predicate
    antecedent implying acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_output_address_lovelace_total_predicate_accepts_theorem_test`
    with prep fuel 10000 and solver timeout 3 built
    `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
    build reported `✅ Valid` for an output-address lovelace-total
    predicate antecedent implying acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_reference_input_utxo_predicate_accepts_theorem_test` with
    prep fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`
    for a reference-input UTxO-count predicate antecedent implying
    acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_input_utxo_predicate_accepts_theorem_test` with prep fuel
    10000 and solver timeout 3 built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`
    for an input UTxO-count predicate antecedent implying acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_input_asset_predicate_accepts_theorem_test` with prep fuel
    10000 and solver timeout 3 built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`
    for an input asset-count predicate antecedent implying acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_input_address_count_predicate_accepts_theorem_test` with
    prep fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`
    for an input-address count predicate antecedent implying acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_input_address_lovelace_total_predicate_accepts_theorem_test`
    with prep fuel 10000 and solver timeout 3 built
    `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
    build reported `✅ Valid` for an input-address lovelace-total
    predicate antecedent implying acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_input_address_asset_predicate_accepts_theorem_test` with
    prep fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`
    for an input-address asset-count predicate antecedent implying
    acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_input_address_lovelace_predicate_accepts_theorem_test`
    with prep fuel 10000 and solver timeout 3 built
    `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
    build reported `✅ Valid` for an input-address lovelace-at-least
    count predicate antecedent implying acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_reference_input_asset_predicate_accepts_theorem_test` with
    prep fuel 10000 and solver timeout 3 built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics`; the theorem build reported `✅ Valid`
    for a reference-input asset-count predicate antecedent implying
    acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_reference_input_address_count_predicate_accepts_theorem_test`
    with prep fuel 10000 and solver timeout 3 built
    `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
    build reported `✅ Valid` for a reference-input-address count
    predicate antecedent implying acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_reference_input_address_lovelace_total_predicate_accepts_theorem_test`
    with prep fuel 10000 and solver timeout 3 built
    `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
    build reported `✅ Valid` for a reference-input-address
    lovelace-total predicate antecedent implying acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_reference_input_address_asset_predicate_accepts_theorem_test`
    with prep fuel 10000 and solver timeout 3 built
    `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
    build reported `✅ Valid` for a reference-input-address asset-count
    predicate antecedent implying acceptance.
    Verified 2026-06-14: a direct manifest run for
    `blaster_reference_input_address_lovelace_predicate_accepts_theorem_test`
    with prep fuel 10000 and solver timeout 3 built
    `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
    build reported `✅ Valid` for a reference-input-address
    lovelace-at-least count predicate antecedent implying acceptance.
    Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=script-hash-lovelace-predicate-accepts make test-blaster-smoke-strict`
    built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for
    `blaster_script_hash_lovelace_predicate_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for all six input,
    reference-input, and output script-hash lovelace threshold and
    total predicate antecedents implying acceptance.
    Verified 2026-06-07: with ambient
    `lake` absent, the Nix fallback generated
    `blaster_deadline_accepts_theorem_test` and built
    `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
    build reported `✅ Valid` for the generated deadline acceptance
    theorem. Verified 2026-06-14: a direct manifest run for
    `blaster_range_accepts_theorem_test` with prep fuel 10000 and solver
    timeout 3 built `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`; the theorem
    build reported `✅ Valid` for a predicate-only validity-range
    antecedent implying acceptance. Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=redeemer-tag-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_redeemer_tag_accepts_theorem_test`; the theorem
    build reported `✅ Valid` for the current-redeemer constructor-tag
    acceptance theorem. Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=redeemer-field-tag-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_redeemer_field_tag_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-redeemer
    data-field constructor-tag acceptance theorem. Verified 2026-06-07
    as well: `BLASTER_SMOKE_CASES=redeemer-field-equals-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_redeemer_field_equals_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for the current-redeemer
    data-field equality acceptance theorem. Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=redeemer-field-compare-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_redeemer_field_compare_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for the current-redeemer
    data-field integer-comparison acceptance theorem. Verified
    2026-06-07 as well:
    `BLASTER_SMOKE_CASES=redeemer-field-upper-bound-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for
    `blaster_redeemer_field_upper_bound_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-redeemer
    data-field upper-bound acceptance theorem. Verified 2026-06-07 as well:
    a focused manifest run built `CabolBlaster.Prepared`,
    `CabolBlaster.Obligations`, `CabolBlaster.Theorems`, and
    `CabolBlaster.Diagnostics` for
    `blaster_redeemer_equals_accepts_theorem_test`; the theorem build
    reported `✅ Valid` for the whole-current-redeemer equality safety
    theorem. Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=policy-id-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_policy_id_accepts_theorem_test`; the theorem
    build reported `✅ Valid` for the current-policy-id acceptance
    theorem. Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=mint-selected-policy-asset-total-predicate-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for
    `blaster_mint_selected_policy_asset_total_predicate_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for the selected-policy mint
    asset-total predicate acceptance theorem. Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=mint-current-policy-predicate-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_mint_current_policy_predicate_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for current-policy mint
    asset-count, total-quantity, and asset-total predicate acceptance
    theorems. Verified 2026-06-08:
    `BLASTER_SMOKE_CASES=spending-utxo-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_spending_utxo_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-spending-UTxO
    acceptance theorem. Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=current-datum-accepts,current-datum-fields-accepts
    BLASTER_LAKE_TIMEOUT_SECONDS=1200 make test-blaster-smoke-strict`
    used the Nix fallback because ambient `lake` was absent, built
    `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics` for
    `blaster_current_datum_accepts_theorem_test` and
    `blaster_current_datum_fields_accepts_theorem_test`; the theorem
    builds reported `✅ Valid` for whole-current-datum equality and
    current-datum data-field equality/comparison/tag acceptance
    predicates. Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=cert-index-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_cert_index_accepts_theorem_test`; the theorem
    build reported `✅ Valid` for the current-cert-index acceptance
    theorem. Verified 2026-06-08:
    `BLASTER_SMOKE_CASES=cert-index-compare-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_cert_index_compare_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-cert-index
    integer-comparison acceptance theorem. Verified 2026-06-08:
    `BLASTER_SMOKE_CASES=cert-tag-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_cert_tag_accepts_theorem_test`; the theorem
    build reported `✅ Valid` for the current-certificate constructor-tag
    acceptance theorem. Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=cert-data-field-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_cert_data_field_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-certificate
    data-field equality acceptance theorem. Verified 2026-06-08:
    `BLASTER_SMOKE_CASES=cert-data-field-compare-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_cert_data_field_compare_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for the current-certificate
    data-field integer-comparison acceptance theorem. Verified
    2026-06-08:
    `BLASTER_SMOKE_CASES=cert-data-field-tag-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_cert_data_field_tag_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-certificate
    data-field constructor-tag acceptance theorem. Verified 2026-06-07
    as well:
    `BLASTER_SMOKE_CASES=cert-current-certificate-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for
    `blaster_cert_current_certificate_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for whole-current-certificate
    linkage equality. Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=proposal-index-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_proposal_index_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-proposal-index
    acceptance theorem. Verified 2026-06-08:
    `BLASTER_SMOKE_CASES=proposal-index-compare-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_proposal_index_compare_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for the current-proposal-index
    integer-comparison acceptance theorem. Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=proposal-tag-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_proposal_tag_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-proposal
    constructor-tag acceptance theorem. Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=proposal-action-tag-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_proposal_action_tag_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-proposal
    governance-action constructor-tag acceptance theorem. Verified
    2026-06-07 as well:
    `BLASTER_SMOKE_CASES=proposal-action-data-field-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for
    `blaster_proposal_action_data_field_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-proposal
    governance-action data-field equality acceptance theorem. Verified
    2026-06-07 as well:
    `BLASTER_SMOKE_CASES=proposal-action-data-field-compare-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for
    `blaster_proposal_action_data_field_compare_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for the current-proposal
    governance-action data-field integer-comparison acceptance theorem.
    Verified 2026-06-08:
    `BLASTER_SMOKE_CASES=proposal-action-data-field-tag-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for
    `blaster_proposal_action_data_field_tag_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-proposal
    governance-action data-field constructor-tag acceptance theorem.
    Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=proposal-data-field-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_proposal_data_field_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-proposal
    data-field equality acceptance theorem. Verified 2026-06-08:
    `BLASTER_SMOKE_CASES=proposal-data-field-compare-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for
    `blaster_proposal_data_field_compare_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-proposal
    data-field integer-comparison acceptance theorem. Verified
    2026-06-08:
    `BLASTER_SMOKE_CASES=proposal-data-field-tag-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_proposal_data_field_tag_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for the current-proposal
    data-field constructor-tag acceptance theorem. Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=proposal-current-proposal-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for
    `blaster_proposal_current_proposal_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for whole-current-proposal linkage
    equality. Verified 2026-06-07
    as well:
    `BLASTER_SMOKE_CASES=stake-credential-key-hash-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_stake_credential_key_hash_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for the current-stake-cred
    key-hash acceptance theorem. Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=stake-credential-script-hash-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for
    `blaster_stake_credential_script_hash_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-stake-cred
    script-hash acceptance theorem. Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=stake-credential-tag-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_stake_credential_tag_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for the current-stake-cred
    constructor-tag acceptance theorem. Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=stake-credential-data-field-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for
    `blaster_stake_credential_data_field_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-stake-cred
    data-field equality acceptance theorem. Verified 2026-06-08:
    `BLASTER_SMOKE_CASES=stake-credential-data-field-compare-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for
    `blaster_stake_cred_data_field_compare_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-stake-cred
    data-field integer-comparison acceptance theorem. Verified
    2026-06-08:
    `BLASTER_SMOKE_CASES=stake-credential-data-field-tag-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for
    `blaster_stake_credential_data_field_tag_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-stake-cred
    data-field constructor-tag acceptance theorem. Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=stake-credential-current-stake-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for
    `blaster_stake_credential_current_stake_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for whole-current-stake-credential
    linkage equality. Verified 2026-06-07
    as well:
    `BLASTER_SMOKE_CASES=voter-committee-script-hash-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for
    `blaster_voter_committee_script_hash_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-voter committee
    script-hash acceptance theorem. Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=voter-committee-key-hash-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for
    `blaster_voter_committee_key_hash_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-voter committee
    key-hash acceptance theorem. Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=voter-drep-script-hash-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_voter_drep_script_hash_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for the current-voter DRep
    script-hash acceptance theorem. Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=voter-drep-key-hash-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_voter_drep_key_hash_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-voter DRep
    key-hash acceptance theorem. Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=voter-stake-pool-key-hash-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for
    `blaster_voter_stake_pool_key_hash_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-voter stake-pool
    key-hash acceptance theorem. Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=voter-tag-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_voter_tag_accepts_theorem_test`; the theorem
    build reported `✅ Valid` for the current-voter constructor-tag
    acceptance theorem. Verified 2026-06-07 as well:
    `BLASTER_SMOKE_CASES=voter-data-field-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_voter_data_field_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for the current-voter data-field
    equality acceptance theorem. Verified 2026-06-08:
    `BLASTER_SMOKE_CASES=voter-data-field-compare-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_voter_data_field_compare_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for the current-voter
    data-field integer-comparison acceptance theorem. Verified
    2026-06-08:
    `BLASTER_SMOKE_CASES=voter-data-field-tag-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_voter_data_field_tag_accepts_theorem_test`;
    the theorem build reported `✅ Valid` for the current-voter
    data-field constructor-tag acceptance theorem. Verified 2026-06-14:
    `BLASTER_SMOKE_CASES=voter-current-voter-accepts
    make test-blaster-smoke-strict` built the same four generated Lean
    modules for `blaster_voter_current_voter_accepts_theorem_test`; the
    theorem build reported `✅ Valid` for whole-current-voter linkage
    equality. Optional `scripts/test_blaster.sh` Lake runs now
    typecheck `CabolBlaster.Spec` / `CabolBlaster.Obligations` for the
    generic external-parameters fixture plus the purpose-specific
    external hash fixtures for current stake credentials and current
    voter committee/DRep/stake-pool hashes, so explicit `SCRIPT-HASH`
    and `PUBKEY-HASH` theorem parameters are checked against generated
    `ScriptHash` / `PubKeyHash` predicates when Lake is available. The
    `blaster-requirements` flake check
    verifies `lake` directly, not just `elan`; the repository flake also
    locks the exact `PlutusCoreBlaster`, `CardanoLedgerApiBlaster`, and
    `Lean-blaster` source revisions used by generated Lake projects, and
    `checks.blaster-source-pins` verifies those lock entries. The
    manifest runner now treats `USE_NIX_LAKE=1` as a force flag, so
    proof builds run through `nix develop ... --command lake` even when
    an ambient `lake` executable is present.
    Explicit theorem `PARAMETER` validation has regression coverage for
    incompatible duplicate declarations, compatible duplicate
    declarations inside the same theorem block, and collisions with
    selected bindings and theorem linkage fields, preventing ambiguous
    generated Lean opaques and manifest metadata. It also rejects
    parameter names that would lower to the same generated Lean helper
    name as a selected binding or theorem linkage field, preventing
    hyphen/underscore spelling variants from reaching Lean as duplicate
    declarations. Selected `REFERENCE-INPUT`
    bindings now participate in the same selected-binding operand
    classification as UTxO, script-hash, key-hash, byte, datum, and
    address bindings, so parameter collisions and invalid scalar
    operand uses report `selected binding is REFERENCE-INPUT` instead
    of falling through to an unresolved linkage operand. Selected
    theorem operand lookup is now case-insensitive across UTxO,
    script-hash, key-hash, byte, datum, address, and reference-input
    bindings, matching CABOL identifier expectations and preventing
    mixed-case theorem predicates from degrading into opaque or
    unresolved operands. Selected bindings that lower to the same
    generated Lean helper name are rejected before project generation,
    preventing hyphen/underscore spelling variants from emitting
    duplicate Lean declarations. The generator also deduplicates
    case-only theorem operand repeats and rejects distinct theorem
    operands that sanitize to the same generated Lean placeholder name,
    including selected-binding versus decoder-backed operand
    collisions before emitting `Spec.lean`. Unqualified theorem linkage-field lookup is
    now case-insensitive as well; mixed-case datum/redeemer field
    references decode from the declared linkage records instead of
    falling through to unsupported or opaque theorem operands.
    Parameter use is theorem-scoped: a parameter declared in one
    `THEOREM` block is rejected if another theorem references it
    without declaring it locally.
    `make audit-cardano-ctf` now shares one upstream-to-local mapping
    table, requires every local CTF/bank defect transcription to close
    its in-source Blaster theorem with `END-THEOREM`, enforces the
    defect-proof direction `THEN SCRIPT ACCEPTS.`, still checks that
    `scripts/test_blaster.sh` generates each transcription, and now
    compiles every transcription with `cabol compile --blaster` so the
    generated manifest must record the same source file, theorem name,
    defect direction, `THEN SCRIPT ACCEPTS` conclusion, source
    location, Lean theorem metadata, declaration entry, and diagnostics
    entry under structured JSON validation.
    `make audit-cardano-ctf-upstream` now fetches
    `https://github.com/Invariant-0/cardano-ctf` into a temporary
    checkout and runs the same upstream folder comparison.
    `make test-blaster-ctf-strict` now provides the dedicated strict
    proof driver for the CTF/bank defect corpus. It shares the same
    mapping table as the audit, supports `BLASTER_CTF_CASES=list` and
    comma-separated focused runs, compiles each selected CABOL
    transcription with `--blaster`, and delegates to the manifest
    runner for `CabolBlaster.Prepared`, `CabolBlaster.Obligations`,
    `CabolBlaster.Theorems`, and `CabolBlaster.Diagnostics`. The CTF
    strict path exposes `BLASTER_CTF_PREP_FUEL` and
    `BLASTER_CTF_SOLVER_TIMEOUT`; the manifest runner's
    `BLASTER_LAKE_TIMEOUT_SECONDS` remains the outer Lake timeout.
    Update 2026-06-15: `BLASTER_CTF_WORKDIR=/path/to/workdir` keeps
    generated CTF Blaster projects and `.uplc` artifacts in a stable
    directory so focused proof reruns can inspect failures and reuse
    Lake build state, while `BLASTER_CTF_KEEP_WORKDIR=1` preserves the
    automatically-created temporary workdir after a failing or timed
    out proof probe. `make test-blaster-ctf-driver` covers these
    driver controls without requiring Lake.
    `make test-blaster-ctf-obligations` is the named source-obligation
    gate for CTF theorem lowering; it builds `CabolBlaster.Spec` and
    `CabolBlaster.Obligations` through the same strict driver while
    leaving `make test-blaster-ctf-strict` as the full
    Prepared/Theorems/Diagnostics proof gate. Verified 2026-06-15:
    a focused `ctf-01-sell-nft` source-obligation run with
    `BLASTER_CTF_WORKDIR=/tmp/cabol-ctf-ctf01-obligations` and
    `BLASTER_CTF_TARGETS=CabolBlaster.Spec,CabolBlaster.Obligations`
    preserved the generated project across two cold-start Lake
    timeouts and then built both generated source targets
    successfully. Also verified 2026-06-15:
    `make audit-cardano-ctf-upstream` fetched
    `https://github.com/Invariant-0/cardano-ctf`, skipped the
    non-defect `00_hello_world` warmup, and audited all 24 mapped
    local CTF/bank transcriptions and their Blaster manifests against
    the current upstream checkout.

Round 5 — quick wins (suite 631 → 668):

  - `2b34518`  QW1 — joint_escrow (2-party + timeout)
  - `fe5bc30`  QW2 — subscription (period claims + cancel)
  - `7b25ad8`  QW3 — crowdsale_pool + crowdsale_mint
  - `eca9d18`  QW4 — multisig_rotation (3-key vault + ROTATE)
  - `bcc9377`  QW5 — data-constr destructuring CALLs +
                     conway_dao_propose (PROPOSING demo)

Post-QW — bug fixes + compiler extensions (suite 668 → 669):

  - `830e47d`  FIX1 — root-cause fix for COMPUTE direct-assignment
                     UnIData/UnBData missing wrap; reverts the
                     `0 + LINKAGE` workarounds in crowdsale_pool
                     and multisig_rotation.
  - `2e4a07c`  EXT1 — CALL "data-constr-field-data"; the new
                     fourth Data-Constr destructuring CALL.
                     Extends conway_dao_propose to drill into
                     CURRENT-PROPOSAL → GovAction tag check
                     (TreasuryWithdrawals).
  - `42103e4`  FIX2 — investigation; the "nested arithmetic
                     parser limit" turned out not to exist.
                     Reverted bonding_curve_sale to the natural
                     inline COMPUTE form.

Map-support round (suite 669 → 683):

  - `015042d`  MAP3 — MAP-OF declarations + MAP-NAME(KEY) lookup
                     syntax. New `map_type` AST variant and
                     `map_decl` record; OpArrayAccess dispatch on
                     ctx.map_fields emits a fix-combinator walker
                     over the Map's entries.
  - `3d1fa94`  MAP4 — PERFORM VARYING KEY, VAL IN MAP iteration.
                     Naturally extends the existing
                     PERFORM VARYING family rather than adding a
                     foreign FOR EACH keyword. Per-iteration
                     key/value unwrap respects the declared
                     MAP-OF types.
  - `6b92777`  MAP5 — conway_treasury_propose demo exercising
                     the full Map surface: data-constr-field-data
                     drill-down + PERFORM VARYING IN MAP iteration
                     + per-recipient + aggregate cap enforcement.
  - `ac674a9`  MAP7 — EVALUATE MATCHING WHEN CONSTR N (binds)
                     pattern match. Sugar over the
                     data-constr-tag + data-constr-field-* CALL
                     family. Bind unwrap inferred from declared
                     PIC type. multi_shape_vault demo handles
                     three datum shapes in one validator.

Compiler additions this round (CertifyingScript + RewardingScript
support across lexer, parser, AST, preamble, CIP-57 blueprint):

  - **AST**: `script_purpose` variant extended with `Certifying`
    and `Rewarding`.
  - **Lexer**: `CERTIFYING` and `REWARDING` tokens added.
  - **Parser**: `SCRIPT-PURPOSE. CERTIFYING.` /
    `SCRIPT-PURPOSE. REWARDING.` accepted.
  - **V3 preamble** (`transform.ml:1719-1745`): destructures
    ScriptInfo for the new purposes —
      * Certifying (Constr 2 [Integer, TxCert]) binds
        `CURRENT-CERT-INDEX` (UnIData'd integer) and
        `CURRENT-CERTIFICATE` (raw Data Constr).
      * Rewarding (Constr 3 [Credential]) binds
        `CURRENT-STAKE-CRED` (raw Data Constr).
  - **CIP-57 blueprint** (`cip57.ml`): new purposes map to
    `"publish"` and `"withdraw"` per the CIP-57 enum; neither
    has a datum field.

LST suite shipped:

  - **Cardano-native LST** (`cardano_lst_pool` +
    `cardano_lst_mint` + `cardano_lst_reward` + `cardano_lst_cert`)
    — four coordinated scripts implementing a Liqwid-style LST:
    DEPOSIT / WITHDRAW / ABSORB-REWARD pool state machine with
    exact-integer NAV cross-multiplication (1:1 genesis anchor,
    NAV-tracked supply after); LST mint policy delegating to the
    pool spend; reward-withdrawal validator requiring the pool to
    be spent in the same tx (so reward absorption is enforced by
    the pool validator); delegation-cert validator gated on admin
    signature. First CABOL contracts exercising the new
    CertifyingScript and RewardingScript purposes end-to-end.

BLS aggregate verify shipped this round (no compiler work —
existing UPLC builtin surface was already exposed through CABOL
FUNCTION syntax in src/cps/transform_expr.ml:587-620):

  - **Lido-style oracle committee** (`lido_oracle`) — single
    pairing-equation check against the committee's aggregated
    BLS_POP public key, plus continuing-output state machine for
    POST-REPORT + ROTATE-COMMITTEE. Real py_ecc fixtures
    (deterministic 3-committee aggregation, valid 3-of-3 +
    adversarial 2-of-3 sig) in scripts/generate_bls_fixture.py.
    On-chain pairing check costs ~1.2B CPU per POST-REPORT;
    ROTATE-COMMITTEE is ~30M (just a signature verify + datum
    shape check).

Tier-4 picks shipped this round:

  - **Centrifuge tranche waterfall** (`centrifuge_tranche_pool`
    + `centrifuge_tranche_mint`) — senior/junior tranches with
    NAV-priced junior issuance, par-priced senior issuance,
    pro-rata senior haircut on undercollateralised exit, and
    a DISTRIBUTE-LOSS admin action. Cross-multiplication used
    throughout; no division-rounding bugs.

  - **ERC-3643 / Tokeny-style compliance registry**
    (`compliance_registry` + `compliance_registry_mint`) —
    Merkle-rooted approved-holder set, depth-4 fixed tree, walked
    in pure CABOL via FUNCTION SHA-256 + FUNCTION APPEND-BYTESTRING.
    Proof-of-existence demo that Merkle-proof verification is
    already expressible end-to-end on the existing builtin
    surface — no new compiler primitive needed. Adversarial tests
    cover wrong sibling, wrong holder, wrong direction bit, mint
    delta mismatch, missing signature, and unauthorised root
    update.

  - **GMX-style stripped perpetual** (`gmx_perp`) — bilateral,
    fully-collateralised LONG/SHORT position priced against an
    oracle reference input. CLOSE-BY-TRADER verifies a
    cross-multiplied PnL equation; LIQUIDATE checks a
    cross-multiplied maintenance-margin inequality and pays a
    keeper bounty. Same "user supplies solution, validator
    verifies equation" idiom as Curve and Centrifuge NAV. 6 happy
    + 7 adversarial scenarios. Lido stETH (full) remains a hard
    skip — needs BLS aggregate verify exposed as a CABOL
    primitive, which is substantial compiler work for one
    contract.

UPLC version is 1.1.0 throughout (Plutus V3 conformance, single
constant `plutus_v3_uplc_version` in
`src/uplc/codegen_textual.ml`).

All four Tier-1 picks from `lode/CONTRACT_RESEARCH.md` shipped
plus the first Tier-3:

  - English + Dutch auction (`auction_english`, `auction_dutch`)
  - DJED-style algorithmic stablecoin (`djed_pool`)
  - JPG-style NFT marketplace (`nft_marketplace`)
  - ENS-style name registry (`name_registry`)
  - **Morpho-style lending position with oracle ref-input
    (`lending_position`) — the first contract to use the new
    reference-input primitive**
  - **Polymarket-style binary prediction market with oracle
    resolution (`prediction_market` + `prediction_market_outcome_mint`)
    — second contract using the new primitive, in a fundamentally
    different category (multi-token CTF coordination vs single-
    position lending)**
  - **Curve StableSwap-2 (`curve_stableswap`) — the n=2 Curve
    invariant in pure-integer inequality form, sidestepping
    Newton iteration on chain via a user-supplied DY-NO-FEE
    that the validator verifies via `f(x, y, D) ≥ 0`**
  - **Opyn-style covered call option
    (`opyn_covered_call` + `opyn_otoken_mint`) — three-action
    lifecycle (WRITE / EXERCISE / REDEEM-EXPIRED) with
    oToken minting policy delegating to the position validator**
  - **USDC/Paxos-style permissioned token
    (`permissioned_token_control` + `permissioned_token_mint`)
    — three-tier role hierarchy (ISSUER / MASTER-MINTER /
    MINTER) with per-minter quota state, global pause flag,
    and six-action governance state machine. Mint-side gating
    follows USDC's model: permissioned mint, permissionless burn**

This round's compiler additions (commit 8059614, +11 pluc
scenarios):

  `CALL "read-reference-input-datum-field-int"   USING H I → V`
  `CALL "read-reference-input-datum-field-bytes" USING H I → V`

  Iterate `txInfo.referenceInputs` (V3 field 1) instead of
  `txInfo.inputs`. Finds the first reference input at the supplied
  script-hash, asserts inline OutputDatum, extracts field I of
  the inner Constr unwrapped via PUnIData / PUnBData. Aborts via
  TError if no matching reference input is found or the datum is
  not inline.

  Canonical use: oracle reads. The oracle UTxO sits at an oracle
  script; consumers reference (don't spend) it to read the
  price. eUTxO + deterministic fees mean many concurrent
  consumers in the same epoch share the oracle without
  contention.

The canonical continuing-output skeleton is now used by 8
contracts (AMM, DJED, lending, auction English/Dutch, marketplace,
name registry, NFT mint policies):

  1. count-tx-outputs-at-script == 1
  2. ASSERT OUTPUT 0 AT SCRIPT-HASH POOL
  3. ASSERT OUTPUT 0 HAS-DATUM FROM record REPLACING ⟨updated fields⟩
  4. sum-output-value-at-script per asset == declared new value
  5. value-of-mint-asset per minted token == expected mint delta

All Tier-3 picks shipped. Future work would be Tier-2 (e.g.
USDC-style permissioned token with per-address allowance
maps; Cardano-native LST with stake-delegation certs) or new
research-driven categories not yet surveyed (e.g. Cardano-
native staking/withdrawal validators, Hydra channel state
machines, decentralised perp DEX models).

For Curve specifically: the inequality form sidesteps Newton
iteration but doesn't let the pool update D after fees
accumulate. Production Curve would compute D off-chain via
Newton/bisection and pass it through the redeemer; the
validator already has the equation-check infrastructure to
verify any user-supplied D.

This round — three new categories landed from
`lode/CONTRACT_RESEARCH.md` Tier-1 picks:

  ─── examples/complex/auction_english.cabol ────────────────

  Ascending-bid auction state machine with BID/CLOSE-WIN/
  CLOSE-NONE actions, continuing-output bid escrow, refund
  chain enforcement, and reserve-met gates. Exercises every
  existing time + value primitive end-to-end.

  ─── examples/complex/auction_dutch.cabol ──────────────────

  Descending-price auction with linear price interpolation
  via tx-valid-from. Conservative time selection (validator
  reads earliest-valid time as `now`) keeps buyers honest
  through tx validity ranges.

  ─── examples/complex/djed_pool.cabol ──────────────────────

  DJED-style algorithmic stablecoin — three tokens (reserve
  ADA + StableCoin + ReserveCoin), four actions (MINT-SC /
  BURN-SC / MINT-RC / BURN-RC), exact integer arithmetic via
  cross-multiplication everywhere, reserve-ratio bounds (MIN
  + MAX BPS) gating mint/burn paths. Same continuing-output
  skeleton as the AMM.

Coverage (+34 pluc scenarios): English 4+8, Dutch 4+6,
DJED 4+8. Suite 390 → 424.

Lessons captured:
  - `VALUE x""` for `PIC X(1)` produces a TRUE empty bytestring
    at runtime (`con bytestring #`) and round-trips correctly
    with pluc's `B #` for Cardano lovelace identification — no
    lovelace-convenience primitive needed. Documented in
    CONTRACT_RESEARCH.md to save the next session the probe.
  - `ASSERT OUTPUT N HAS-DATUM FROM <record> REPLACING ...` over
    a 10-field datum is ergonomically safer than positional fields:
    Djed's mutable reserves and supplies are the only fields named.
  - Cross-multiplication for exact integer arithmetic (avoid
    division-rounding bugs) is the natural CABOL idiom for any
    price / ratio check. Pattern established across AMM, Djed,
    auctions.

Latest round — closes a major production-readiness gap by
shipping output-side counterparts to every existing input-side
fold, then exercising them in a full constant-product AMM:

  ─── New CALL primitives (output-side mirrors) ─────────────

  `CALL "count-tx-outputs-at-script"  USING H        RETURNING N`
  `CALL "sum-output-value-at-script"  USING H POL N  RETURNING V`
  `CALL "read-output-datum-field-int"    USING H I   RETURNING X`
  `CALL "read-output-datum-field-bytes"  USING H I   RETURNING X`

  Together with the existing input-side family and record-based
  `ASSERT OUTPUT N HAS-DATUM FROM ... REPLACING ...`, these unlock
  full continuing-output validation: aggregate value pinning,
  unique-output enforcement, structural datum equality, and
  per-field reads against the post-tx state — all without
  hardcoding txInfo.outputs indices.

  ─── examples/complex/amm_pool — production-grade AMM ──────

  Uniswap-V2-style x*y=k pool with four redeemer actions
  (SWAP A→B, SWAP B→A, DEPOSIT, WITHDRAW). Every action runs
  through five identical continuing-output gates:

    1. count-tx-outputs-at-script(POOL) == 1
    2. ASSERT OUTPUT 0 AT SCRIPT-HASH POOL
    3. ASSERT OUTPUT 0 HAS-DATUM FROM POOL-DATUM REPLACING mutable fields
       (immutable config omitted, mutable reserves+LP-supply
       match the computed transition)
    4. sum-output-value-at-script(POOL, A) == NEW-RESERVE-A
       and likewise for B (no value siphoning)
    5. value-of-mint-asset(LP-POLICY, LP-NAME) == EXPECTED-MINT
       (0 for swaps, +delta for deposit, -delta for withdraw)

  Per-action invariants on top: SWAP enforces k_new ≥ k_old +
  MIN-OUT slippage; DEPOSIT requires in-ratio adds via
  cross-multiplication; WITHDRAW caps LP-burn at LP-SUPPLY and
  pays proportional A/B.

  ─── examples/complex/amm_lp_mint — companion LP policy ────

  Thin minting policy parameterised by the pool script hash.
  Gates LP mint/burn on "a pool UTxO must be spent". The pool
  spending validator does the heavy lifting (mint delta
  matching the action); the policy doesn't reproduce that
  logic. Sound because malicious mint without pool spend hits
  this policy's reject, and any pool spend runs the pool
  validator's full audit.

  ─── Coverage (tests 110-111, +14 pluc scenarios) ──────────

  AMM (12): 4 happy paths + 8 adversarial cases — slippage,
            pool hijack, datum tampering, value siphon, ghost
            mint, wrong-ratio deposit, over-withdraw, duplicate
            pool output.

  LP policy (2): mint-with-pool / mint-without-pool.



Lexer enhancement (latest):

- Signed integer literals at the lexer level. `MOVE -1 TO X`,
  `IF Y = -1`, `COMPUTE Z = -2 * 5` all parse cleanly without
  the old `COMPUTE WS-PLUS-ONE = WS-X + 1` workaround. The
  rule `'-' (digit+)?` reads the previously emitted token
  (tracked in `prev_emitted_token`) and:
  - emits MINUS + (next-lex) INTEGER_LITERAL when prev was
    expression-ending (identifier, integer, RPAREN, level,
    TRUE/FALSE, …) — push-back via lex_curr_pos /
    lex_curr_p.pos_cnum keeps subsequent positions accurate
  - emits a single INTEGER_LITERAL(-n) otherwise
  No new menhir conflicts. test/contracts/negative_literal_test
  locks the matrix in. Two NFT examples (pluts/nft_minting,
  nft-minting-example) drop the BURN-quantity workaround for
  the natural `IF WS-QTY IS NOT EQUAL TO -1`.

Compiler additions (tests 103-108, three new primitives, +21
pluc scenarios):

- VALIDATE SIGNATURE accepts WORKING-STORAGE bytestring
  PKHs, not just LINKAGE fields. The PKH is lifted via
  PBData when it doesn't resolve to a LINKAGE descriptor,
  so the PEqualsData against Data-wrapped signatories
  type-checks for compile-time-constant minter keys.

- `CALL "value-spent-of-asset" USING POLICY NAME
   RETURNING WS-AMOUNT` — folds over txInfo.inputs summing
  the (POLICY, NAME) amount in each input's resolved.value
  Map. Returns 0 when absent. Canonical NFT-authority gate:
  reject when the sum is < 1. Demonstrated by
  examples/complex/nft_gated_treasury.

- `CALL "tx-valid-from" RETURNING WS-NOW` and
  `CALL "tx-valid-to" RETURNING WS-END` — return the tx
  validity range's Finite bounds as raw integers, unlocking
  arithmetic (linear vesting, interest accrual, time-weighted
  price feeds). Both error at runtime if the bound is
  NegInf/PosInf; production validators should require Finite
  bounds at the wallet/tx layer. Demonstrated by
  examples/complex/linear_vesting.

Production-tested examples this turn:
  pluts/vesting, plutustx/vesting, scalus/vesting_validator,
  scalus/token_minting, complex/nft_gated_treasury (new),
  complex/linear_vesting (new).

Hard-bucket contracts landed this round (tests 88-102, 57
new pluc scenarios across 15 contracts):
- complex/token_faucet, complex/token_voting,
  complex/vesting_cliff
- aiken/nft_minting, aiken/fortuna
- opshin/nft_minting, opshin/oracle
- plutarch/nft_minting, plutarch/stake_validator,
  plutarch/multi_validator
- pluts/nft_minting, pluts/oracle
- plutustx/token_minting, plutustx/auction
- nft-minting-example

All on canonical CABOL primitives: integer ACTION tags
(avoids PIC-X padding mismatches), FIELD-INDEX INPUTS/MINT,
SELECT UTXO-REFERENCE for compile-time auth UTxOs,
VALIDATE TIME-RANGE + VALIDATE SIGNATURE, CALL "sha256" for
PoW commitments. (BURN-quantity contracts that originally
needed a COMPUTE WS-QTY-PLUS-ONE workaround now use direct
`IS NOT EQUAL TO -1` thanks to the signed-literal lexer fix.)

Latest compiler enhancements (session continuation):
- transform_evaluate: ValueCond OpLiteral → VByteString
  (was VString); LINKAGE scrutinee auto-unwrap with
  PUnBData/PUnIData based on PIC before TCase so EVALUATE
  on a LINKAGE bytestring/integer field works.
- codegen_textual TCase PValue VByteString → EqualsByteString
  (was falling through to EqualsData which type-mismatched
  the now-native scrutinee). EVALUATE on PIC X fields
  matches against literal strings correctly.

Latest compiler enhancements
- #157 PERFORM mutation persistence: post-loop code now
  sees the loop's final accumulator values via lambda-
  parameter shadowing of WS / LINKAGE accumulators.
- #159 CondContains on LINKAGE Data lists: uses
  with_iter_list (FIELD-INDEX'd OCCURS → UnListData) +
  PEqualsData (type-agnostic). OpArrayAccess on LINKAGE-
  OCCURS-leaves wraps with UnListData before head/tailList.
- #160 PERFORM accumulator LINKAGE auto-unwrap: lambda
  parameter init values are UnIData/UnBData'd based on PIC
  type so ADD/SUB/COMPUTE on LINKAGE accumulators works.
- CondIdentifier 88-level VALUE "STR" → VByteString so
  EVALUATE TRUE WHEN <88-name> dispatches correctly against
  bytestring ACTION fields.
- is_bytestring_expr recognises OpArrayAccess /
  OpQualifiedArray via the array's PIC.

**Phases shipped per `lode/CONTRACTS.md`:**

- Phase 0.1 — REFERENCE-INPUT language surface ✓
- Phase 1   — Oracle feed + consumer (single-admin ed25519
              authentication; positive-path test fixture
              generated via PyNaCl after the #122 flake
              reload). ✓
- Phase 2   — CDP vault v1+v2+v3+v4 — all six redeemer paths
              (DEPOSIT/WITHDRAW/MINT/BURN/LIQUIDATE/CLOSE) +
              iUSD synthetic-asset minting policy with full
              cross-script mint-amount enforcement. ✓
- Phase 3   — Order-book DEX v1+v2+v3+v4+v5 — TX-INPUT
              existence assertion, `value-paid-to-pubkey`,
              `count-tx-inputs-at-script`, order_listing +
              batched_pool with constant-product invariant +
              output-value checks. v5 adds per-script
              aggregate inflow verification via the new
              `sum-input-value-at-script` fold primitive —
              NEW-RESERVE-A must equal OLD-RESERVE-A + Σ
              A-from-orders, closing the v4 loophole where
              batchers could pick any invariant-preserving
              reserves regardless of actual flows. ✓
- Phase 4   — Wormhole-style VAA verifier v1+v2 — 3-of-5
              threshold + per-payload nullifier NFT, with
              both an ed25519 demo (v1) and the production-
              shape secp256k1 ECDSA variant (v2, real
              Wormhole guardian sig scheme). ✓
- Phase 5   — Governance v1+v2+v3+v4+v5 — proposal state
              machine (VOTE/QUEUE/EXECUTE/EXPIRE) + vote-
              receipt NFT policy + cross-script mint
              enforcement on VOTE + token-weighted votes
              (admin attestation over (proposal, voter,
              stake) bound to per-voter STAKE-SIG; tallies
              accumulate by stake). v5 adds the
              execution-payload coupling: a separate
              treasury_withdrawal validator reads the
              coupled proposal input's datum via the new
              read-input-datum-field-{int,bytes} CALLs,
              requires PROP-STATE=QUEUED and PAYLOAD-HASH
              = sha256(recipient || amount), and asserts
              recipient payment. Atomic two-script coupling
              via the payload-hash commitment. ✓
- Phase 6   — NFT marketplace v1 + CIP-68 v2 + v3 — listing
              with BPS-driven royalty + market-fee splits ;
              CIP-68 pair-mint policy (100 + 222 with shared
              suffix) + metadata-update validator ;
              marketplace_listing_cip68 sources royalty from
              the CIP-68 metadata reference UTxO. ✓
- Phase 7   — BLS12-381 pairing smoke test v1 ✓ — composes
              uncompress / scalarMul / millerLoop / finalVerify
              into one nested-FUNCTION expression that verifies
              the bilinearity identity. v2 ✓ — real eth2-style
              BLS aggregate-signature verifier using py_ecc-
              generated test vectors (G1_add for pubkey
              aggregation, G2_hashToGroup with the eth2 DST,
              pairing equation finalVerify). v3 ✓ — Groth16
              zk-SNARK verifier composing the same builtins
              into the standard pairing-check equation
              e(A,B) = e(αG1,βG2)·e(Σ a_i·IC_i, γG2)·e(C,δG2)
              with one public input. Verifying key hardcoded
              in WORKING-STORAGE; proof arrives via redeemer.
              Test vectors via py_ecc with small but mutually-
              consistent scalars; a snarkjs / arkworks proof
              slots into the same redeemer positions.

**Compiler / language additions this stage:**

- `SELECT … ASSIGN TO REFERENCE-INPUT AT SCRIPT-HASH "…"` or
  `AT SCRIPT-HASH <SELECT-SCRIPT-HASH-NAME>` (Phase 0.1).
- `ASSERT TX-INPUT AT SCRIPT-HASH <id>` — fix-walker
  existence check over txInfo.inputs (Phase 3 v1).
- `x"…"` / `X"…"` / `x'…'` hex bytestring literals (#134)
  — binary constants for CIP-68 prefixes, BLS / secp256k1
  pubkeys, raw script hashes.
- Auto-unwrap of LINKAGE Data in FUNCTION/CALL args (#121)
  and in bytestring `CondCompare` (#135). Removes the
  former MOVE-to-WS staging wart.
- Bool-literal short-circuit in `CondCompare`
  (`IF FUNCTION VERIFY-… = TRUE/FALSE`).
- `IF FUNCTION VERIFY-…(…)` / `IF NOT FUNCTION VERIFY-…(…)`
  as bare-condition surface (#123). Parser auto-wraps the
  FUNCTION-call as `CondCompare(fn, Equal, OpBool true)`
  which the existing short-circuit then strips. Legacy
  `IS EQUAL TO TRUE/FALSE` form keeps parsing.
  `condbool_surface_test.cabol` regression guards the
  grammar's file-order-dependent conflict resolution
  against silent drift.
- `MoveStmt` `PUnBData` path for bytestring LINKAGE sources
  (was hardcoded to `PUnIData`).
- `TCase` arms in `has_terminal_unit` /
  `replace_terminal_unit` (#138 fix) — PERFORM-inlined
  paragraphs whose body is an EVALUATE-on-identifier now
  thread the caller's continuation through every WHEN
  branch instead of dropping per-branch mutations.

**New CALL builtins:**

- `value-paid-to-pubkey` (pkh, policy, name) → integer
  — sum across all outputs to PKH (Phase 3 v2).
- `count-tx-inputs-at-script` (script-hash) → integer
  — count of inputs whose script credential matches
  (Phase 3 v3).
- `verify-ecdsa-secp256k1-signature` (pk, msg, sig) → Bool
  — Plutus V3 secp256k1 ECDSA dispatch (#140).
- `verify-schnorr-secp256k1-signature` (xonly_pk, msg, sig) → Bool
  — BIP-340 Schnorr dispatch (#140).
- `sum-input-value-at-script` (script-hash, policy, name) → int
  — fold over txInfo.inputs, sum (policy, name) amount across
  inputs whose payment credential matches the target script-
  hash. Powers the Phase 3 v5 per-script aggregate-flow check.
- `read-input-datum-field-int` (script-hash, field-idx-literal) → int
- `read-input-datum-field-bytes` (script-hash, field-idx-literal) → bytes
- `read-input-datum-field-data` (script-hash, field-idx-literal) → data
  — walk txInfo.inputs, find the FIRST input at the target
  script-hash with an inline datum, pull field [field-idx] of
  the inner Constr and unwrap via PUnIData / PUnBData, or return raw
  Plutus `Data` for the `-data` variant. Aborts
  via TError on no match or non-inline datum. Powers the
  Phase 5 v5 execution-payload coupling.
- `data-equals` (data, data) → int
  — compare two raw Plutus `Data` values via `equalsData`, returning
  1 for equal and 0 otherwise. The procedure-side `FUNCTION`
  spellings `EQ-DATA`, `EQUALS-DATA`, and `DATA-EQUALS` expose the
  same primitive directly and match the Blaster theorem predicate
  spellings.
  **First-match semantics caveat (#156)**: when multiple inputs
  at the target script-hash are spent in the same tx, only the
  first in txInfo.inputs order is consulted. Safe for treasury_
  withdrawal where proposal_validator runs per-input; risky for
  other two-script couplings — pair with
  `count-tx-inputs-at-script` or a unique-NFT pinning trick if
  the partner validator's per-input invariant doesn't hold.

**Tooling:**

- `python3 + pynacl + coincurve + cryptography + py-ecc`
  in the dev shell (#122 + py-ecc add). Used for
  deterministic ed25519 / secp256k1 / BLS12-381 fixture
  generation. Current users:
    - Phase 4 VAA (ed25519 via PyNaCl, seeds 0x00..0x04).
    - secp256k1 ECDSA + Schnorr smoke (coincurve).
    - Phase 7 v2 BLS aggregate sig (py-ecc, seeds
      0x0a..0c, sha256 message, eth2 G2ProofOfPossession
      DST coordination with Plutus's bls12_381_G2_
      hashToGroup).

**Legacy gaps (pre Stage-4 roadmap, captured for context):**

**2026-05 correctness rounds resolved (in order, pre-Stage-4):**
GAP-H8 (INSPECT TALLYING TxInInfo projection), GAP-M10 (SELECT
SCRIPT-HASH), GAP-H9 (static + dynamic array element assignment),
GAP-L7 (parser error accumulation), GAP-L8 (LSP dead-code cleanup),
GAP-N1 (Map-field navigation — nft-mint accepts end-to-end),
GAP-N2 (WS-OCCURS init as Plutus Data list), GAP-N3 (COBOL 1-based
flat-array indexing), GAP-N4 (PERFORM ... THRU paragraph binding),
GAP-N5 (qualified WS field access for MOVE CORRESPONDING),
GAP-N6 (dynamic-index array READ), GAP-N7 (SEARCH / SEARCH ALL via
static unroll), GAP-N8 (UNSTRING result terminator),
GAP-N9 (bytestring equality dispatch), GAP-N10 (INSPECT REPLACING
mutation escape), GAP-N11 (ASSERT identifier wrapping), GAP-N12
(ASSERT outputs iteration as Data).

**Outstanding gaps (deferred):**
- GAP-L3 — Resolved 2026-05-19: corpus-driven QCheck suite at
  `test/property/test_compiler_properties.ml`.
- GAP-L9 — Resolved 2026-05-19: all 46 examples compile after
  LENGTH-OF operator + legacy modernization sweep.
- GAP-L10 — deeper precision: every TVar still resolves via
  name-keyed lookup, so multiple uses of one identifier all return
  the same loc. Statement-level use-site collection covers all 19
  variants as of 2026-05-19; the underlying lookup-keyed-by-name
  limit is what's left.
- DEBT-D2 — desugaring pass refactor.

## Feature Status Legend

- **DONE** — Fully implemented and tested
- **PARTIAL** — Implemented but incomplete or simplified
- **STUB** — Placeholder that compiles but produces wrong results
- **MISSING** — Not implemented

## Parser & Frontend

| Feature | Status | Notes |
|---------|--------|-------|
| IDENTIFICATION DIVISION | DONE | Contract name, author, script purpose |
| ENVIRONMENT DIVISION | DONE | SELECT UTXO-REFERENCE, SCRIPT-HASH (parse only) |
| DATA DIVISION | DONE | WORKING-STORAGE section with level hierarchy |
| LINKAGE SECTION | DONE | Multiple 01-level records for Plutus parameters |
| PROCEDURE DIVISION | DONE | Paragraph-based structure |
| Level numbers 01–49 | DONE | Hierarchical data grouping |
| Level 77 | DONE | Independent items |
| Level 88 | DONE | Condition names |
| PIC clauses | DONE | Numeric (9, S9, V), alphanumeric (X, A), edit chars (Z, *, $, +, -, comma, period, /, B, 0, P) — edit chars are documentation-only at runtime (UPLC has no formatted output). |
| OCCURS | DONE | Fixed-size arrays with INDEXED BY |
| REDEFINES | DONE | Alternate interpretation of same storage |
| FIELD-INDEX | DONE | Explicit txInfo field position override (named or integer) |
| Blockchain types | DONE | PKH, PolicyId, Lovelace, Timestamp, TxHash, ScriptHash, etc. |
| COPY directive | DONE | Via preprocessor with -I search paths |
| REPLACE directive | DONE | Preprocessor text substitution |
| Error reporting | DONE | Location-aware with fuzzy keyword suggestions |

## Statements

| Statement | Status | Notes |
|-----------|--------|-------|
| MOVE | DONE | Simple and CORRESPONDING |
| MOVE CORRESPONDING | DONE | Group-to-group field transfer by matching leaf field names |
| ADD | DONE | TO form, ON SIZE ERROR / NOT ON SIZE ERROR / END-ADD |
| SUBTRACT | DONE | FROM form, ON SIZE ERROR / NOT ON SIZE ERROR / END-SUBTRACT |
| COMPUTE | DONE | Arithmetic expressions, ON SIZE ERROR / END-COMPUTE |
| IF / ELSE | DONE | Nested conditionals |
| EVALUATE / WHEN | DONE | Multi-way branching, WHEN OTHER, WHEN THRU ranges |
| PERFORM paragraph | DONE | Simple paragraph invocation |
| PERFORM VARYING | DONE | Loop with index FROM BY UNTIL, accumulator threading |
| PERFORM UNTIL | DONE | Condition-based loops via fix combinator, accumulator threading |
| PERFORM THRU | DONE | Execute range of paragraphs in declaration order |
| SEARCH (basic) | DONE | Sequential search through table |
| SEARCH ALL | DONE | Iterative list scan via fix combinator (linear — lists don't support random access) |
| SET | DONE | Variable assignment, index manipulation |
| STRING | DONE | Concatenation with DELIMITED BY |
| UNSTRING | DONE | Delimiter splitting via byte-level scan with SliceByteString |
| CALL literal | DONE | Maps to builtins: SHA256, Blake2b, get-current-time |
| CALL identifier | DONE | Compile-time dispatch via equalsByteString comparison chain |
| DISPLAY | DONE | Debug output |
| ACCEPT | DONE | Transaction acceptance (preferred idiom for validator success) |
| REJECT | DONE | Transaction rejection |
| GOBACK | DONE | Return to caller; supports RETURNING clause for explicit values |
| VALIDATE SIGNATURE | DONE | NullList-based iteration via EqualsData, V3 txInfo field 8 |
| VALIDATE TIME | DONE | V3 POSIXTimeRange destructuring from txInfo field 7 |
| ASSERT | DONE | OUTPUT HAS VALUE/DATUM, OUTPUT MATCHES, MINTED VALUE |
| INSPECT (TALLYING) | DONE | Occurrence counting via recursive list traversal |
| INSPECT REPLACING | DONE | Byte-level replacement via fix combinator (ALL/FIRST/LEADING modes) |
| INSPECT ALL | DONE | Recursive occurrence counting via fix combinator with EqualsData |
| INSPECT ANY ASSET | DONE | Inspects txInfo.mint (V3 field 4) via recursive list scan |

## Environment Division

| Feature | Status | Notes |
|---------|--------|-------|
| SELECT UTXO-REFERENCE | DONE | Creates TxOutRef Data constant (Constr 0 [B hash, I index]); Blaster selected-UTxO helpers use the same decoded binary hash bytes. |
| SELECT SCRIPT-HASH | DONE | Binds the named identifier to `B hash_bytes` Data; comparable via PEqualsData against script hashes (GAP-M10) |
| LENGTH OF / LENGTH-OF | DONE | Arithmetic atom; lowers to PListLength on a list-valued identifier via `transform_v3_helpers.with_iter_list` (GAP-M11) |
| CALL "value-of-output-asset" | DONE | Multi-asset Value Map lookup: N, policy, name → Integer amount. Two nested fix-combinator walkers; returns 0 on absent key (GAP-M12, AMM Stage-2). |
| ASSERT OUTPUT N AT SCRIPT-HASH | DONE | Verifies output's payment credential is a ScriptCredential hashing to the SELECT SCRIPT-HASH binding (GAP-M13, AMM Stage-2). |
| ASSERT OUTPUT N HAS-DATUM FROM record REPLACING ... | DONE | Expands record leaves, applies explicit replacements, builds the corresponding Constr inline, and compares against the output's inline datum (GAP-M14 follow-up, AMM Stage-2). Syntax decision recorded 2026-06-05: this is the settled datum-replacement spelling. Update 2026-06-14: bare `REPLACING FIELD` is accepted as shorthand for `REPLACING FIELD BY FIELD` across assertions and Blaster theorem datum-from predicates. |

## CPS Transformation

| Feature | Status | Notes |
|---------|--------|-------|
| Core transform | DONE | All DONE statements above transform correctly |
| Field position tracking | DONE | Via field_analysis.ml |
| REDEFINES support | DONE | Numeric extraction from PIC X |
| Location tracking | DONE | Via `add_locations_enhanced.ml`. `build_split_loc_map` returns (decl, use) maps so the source-map layer can prefer use-site positions over declarations (GAP-L10, 2026-05-17/18) |
| CPS well-formedness validator | DONE | `cps_validator.ml` runs between optimize and codegen. Catches free TVars (with the original CABOL identifier still in scope) AND free continuations (default-on as of 2026-05-19, after CondCompare / CondContains / CondIn / CondIdentifier / PERFORM VARYING transforms were closed under the cont-binding invariant). Codegen TPrimApp fallback removed — unbound conts now fail loudly. |
| Transform error handling | DONE | Descriptive error messages |
| Loop accumulator threading | DONE | Mutated vars threaded through fix combinator |
| Array element assignment | DONE | Static + dynamic index via ListUpdate / fix combinator (GAP-H9) |

## UPLC Code Generation

| Feature | Status | Notes |
|---------|--------|-------|
| Integer constants | DONE | Via Zarith |
| Boolean constants | DONE | Native UPLC Bool constants |
| String/ByteString constants | DONE | Including VByteString for raw bytes |
| Arithmetic builtins | DONE | AddInteger, SubtractInteger, MultiplyInteger, DivideInteger, ModInteger |
| Comparison builtins | DONE | EqualsInteger, LessThanInteger, LessThanEqualsInteger |
| PNeq / PGt / PGte | DONE | Removed from primop type — desugared in CPS transform |
| String builtins | DONE | AppendByteString, LengthOfByteString, EqualsByteString |
| List builtins | DONE | HeadList, TailList, NullList, MkCons, MkNilData |
| Data builtins | DONE | ConstrData, UnConstrData, FstPair, SndPair, ListData, IData, BData |
| Crypto builtins | DONE | Sha2_256, Blake2b_256, VerifyEd25519Signature |
| IfThenElse | DONE | Force/Delay pattern |
| Lambda / Apply | DONE | — |
| Let bindings | DONE | — |
| Continuations | DONE | Compiled as lambda + apply |
| Record field access | DONE | Via HeadList/TailList chains |
| Linkage data access | DONE | Via UnConstrData + SndPair + positional access |
| List operations | DONE | Contains, Length, Nth — special-cased in generate_term |
| V3 ScriptContext destructuring | DONE | Single-param validator with positional role fallback |
| Spending validator preamble | DONE | Extracts datum, redeemer, txInfo from V3 ScriptContext |
| Minting policy preamble | DONE | Extracts CurrencySymbol from V3 ScriptInfo |

## Optimization

| Feature | Status | Notes |
|---------|--------|-------|
| CPS dead code elimination | DONE | O1+ |
| CPS constant folding | DONE | O1+ |
| CPS field access optimization | DONE | O2 |
| CPS array access optimization | DONE | O2 |
| UPLC Force-Delay reduction | DONE | O1+ |
| UPLC beta reduction | DONE | O2 |
| UPLC unused binding removal | DONE | O2 |

## Source Maps

| Feature | Status | Notes |
|---------|--------|-------|
| V3 format generation | DONE | VLQ encoded |
| Span tracking | DONE | Via span_final_complete.ml |
| Position tracking | DONE | Line/column for UPLC output |
| Golden tests | DONE | 43 test cases with reference maps |
| Use-site precision | DONE | Procedure-level identifier uses resolve to use-site (GAP-L10, 2026-05-17). V3-preamble-only LINKAGE bindings now attribute to the entry paragraph (2026-05-18 follow-up). |

## Tooling

| Tool | Status | Notes |
|------|--------|-------|
| LSP server | DONE | Diagnostics, folding, hover, symbols |
| VSCode extension | DONE | Syntax highlighting, LSP integration |
| Source map visualizer | DONE | Single consolidated variant |
| Watch mode | DONE | `cabol watch` via find + entr for auto-recompilation |
| `cabol run` | DONE | Compile + evaluate via pluc with `--` arg forwarding |
| `cabol cip171` | DONE | Emits CIP-0171 source-verification manifest JSON for uplx metadata encoding |
| Type checker | DONE | PIC-type classification, MOVE/arithmetic type warnings |
| Makefile | DONE | Self-documenting with build/test/dev targets |

## Test Coverage

| Category | Count | Type |
|----------|-------|------|
| Contract samples | 146 | .cabol source files in test/contracts/ (all compile) |
| Golden UPLC | 54 | Reference output files in test/golden/ |
| Golden source maps | 43 | Reference .uplc.map files in test/golden/sourcemaps/ |
| Example contracts | 46 | examples/*/*.cabol — all compile after the 2026-05-19 sweep |
| Integration tests | 3 | Compilation pipeline tests |
| Roundtrip tests | 27 | Parse → pretty-print → reparse |
| pluc integration tests | 49 | End-to-end UPLC evaluation via pluc (ASSERTs, AMM Stage-1/2 swap math, multi-asset value lookup, script-hash address check) |
| O3 correctness tests | 49 | Optimized contracts accept/reject parity (includes overflow-safe fold check) |
| CIP-57 blueprint tests | 53 | Blueprint generation + CBOR round-trip per contract |
| CIP-0171 manifest test | 1 | Manifest JSON validation + optional uplx encode/inspect compatibility |
| Cross-language equivalence | 15 | CABOL-vs-Aiken via QCheck + `aiken uplc eval` (non-blocking in CI), including targeted vesting, multisig, and NFT minting accept/reject regimes |
| Property-based tests | 5 | QCheck over the corpus: determinism, optimize-idempotence (O1/O2/O3), totality |
| Cost-profile baseline | 28 | bench/baseline.txt scenarios |
| LSP tests | 22 | 12 build-only smoke + 10 OUnit2 assertion-based regression suites |
| Unit tests | 52 | OUnit2 test cases across modules |
