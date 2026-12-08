# LIMITATIONS — CU-081-cardano-ctf-aiken-challenges

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- config_policy_id validator parameter (bank.ak:14) has no locked construct; relocated to WS-CONFIG-POLICY-ID PIC X(28) VALUE SPACES disclosed placeholder (CBL-30(3), CU-084/CU-088 posture) — datum relocation would change policy since the source datum/redeemer are unused; unresolved placeholder rejects all paths. — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — exactly the policy-change-refusal case (datum relocation would change policy since the source datum/redeemer are unused); CONFIG-POLICY-ID as a declared leading Data binder with the policy id applied from the sidecar; the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- own_credential — the self script hash (bank.ak:27) — likewise WS-BANK-HASH VALUE SPACES disclosed placeholder; deployment-time substitution required.
- Config reference-input selection diverges: source selects by token presence, quantity 1 of (config policy, "CONFIG") (utils.ak:20); the probe selects the FIRST reference input at the config script address — identical only while the config UTxO is the sole reference input at that address.
- Per-UTxO account-token presence legs (bank.ak:84-104, 119-129, 144-148) are spelled as credential-keyed aggregate sums: exact at the one-input/one-output censuses, fail-open in the two-account transfer flow where a tokenless participant passes the aggregate check.
- Transfer-flow balance conservation b1+b2==o1+o2 (bank.ak:106) is not restated: the read probes return only the FIRST datum at the credential, so the second account input/output datums are unreachable (fail-open); the flow's fund_difference==0 leg (108) is exact.
- Full ConfigDatum/AccountDatum type decode (Aiken expect) is not reproduced: the probes assert the inline datum plus the single read field only, so malformed trailing fields accept (fail-open).
- Own-input identity legs (bank.ak:25-27, output_reference==own_ref, expect Script(...)) are spelled by the script-credential census — the probes count ScriptCredential matches only — exact under the spending boundary, not a literal outRef find.
- Net acceptance relation (CBL-28): weaker than the source on the disclosed fail-open legs; one strengthening direction (config first-match can reject where the source accepts, multiple reference inputs at the config address); the placeholder-unresolved deployment corner rejects everything; no signature, deadline, or amount policy added or dropped (source checks none — A2).

Lane uncertainties for the reviewer: License GPL-3.0 recorded exactly as the work order gives it; the ask flags W7 rows as user-ruling promotions with possibly empty/copyleft corpus license records — recorded verbatim, disclosed here, not independently verified against the corpus. The parse/compile route was NOT run (lane law forbids builds; controller verifies) — locked-surface forms are expected to be route-rejected per the style guide A6 caveat. Probe arg shapes/semantics (first-match, fail-closed, empty-literal-lovelace) were read from src/cps/transform.ml:2645-3470 and 3609-3649, not executed. Conventions absorbed from accepted precedents read this session (CU-007, CU-020, CU-061, CU-084, CU-087, CU-088, CU-152, CU-159, CU-225). Reviewer token stays queued; senior review pending (never self-accept).

## pascard

- Lane w3d3 (FAITHFUL, 2026-12-08, Wave 3d-3): the r27 refusal form is retired and the unit ships an artifact. The bank validator is expressed in full: the config lookup through the reference inputs, the single bank input and output by script credential, and the three account flows (rows acc-deposit-existing-account, acc-withdraw-to-zero, acc-open-account-deposit, acc-transfer-two-accounts accept; rows rej-deposit-balance-not-updated, rej-open-mint-quantity-two, rej-transfer-funds-moved, rej-three-account-inputs, rej-config-missing, rej-two-bank-inputs reject) and the else(_) { fail } arm as the SpendingScript cast (rows rej-purpose-minting, rej-purpose-rewarding reject). The config_policy_id parameter is the typed parameter ConfigPolicyId (sidecar r37-batteries/CU-081.params.json). Battery r37-batteries/CU-081.json value-proves 60/60 rows at default and -O1 with the pinned pluc (14 accepts, 46 rejects, zero disclosed divergences).
- Disclosed out-of-battery corners (lane w3d3): the bank_10_transfer lib files and the stdlib find_script_outputs and tokens were read from the pinned commit and aiken-lang/stdlib tag v2; the unused _redeemer: Void is not read and no row varies it; the config and account datums decode as exact two-field records where the source reads only the fields it touches; a duplicated own out-ref (ledger-unreachable) takes the first match like list.find; like the source, only the first account output is checked for a non-negative balance (row acc-transfer-second-output-negative accepts).
- (retired form, superseded w3d3) Lane l88 r27 (batch C5, verified centrally):
- (retired form, superseded w3d3) RECORDED GAP (lane 88 r27, C5): the unit ships no artifact. The r22 bare-accept shell was fail-OPEN: it accepted a drained bank (no bank script output) and an empty transaction, both rejected by the source's expects (source lines 35-38, :30-34) — value-proven by r27 battery CU-081.prefail (reject rows mismatch at -O1: retired form accepted, source rejects).
- (retired form, superseded w3d3) The whole policy is inexpressible: no reference-input access [CAP:REF-INPUT] [CAP:MINT] [CAP:OUTPUT-SCAN] [CAP:ARITH] [CAP:VALUE-SUM] [CAP:LOOPS], token-quantity predicate, or output scanning/counting (PAS-15(6)/(8)/(12); PAS-12 bars manual output scans); lovelace arithmetic and balance sums have no arithmetic operators (comparison covers >= and =, CU-022/CU-058, PAS-15(11)); the mint name/quantity checks have no accessor (PAS-11; Context.Tx.MintsExactlyOne deliberately not reused — it would also reject the source-legal deposit, withdraw and transfer flows that mint nothing).
- (retired form, superseded w3d3) Honest guard: require(BankFundsConserved(ctx.TxInfo, ctx.Redeemer)) spells the conservation core every flow demands (transfer fund_difference == 0 with conserved balances :72-110, deposit/withdraw balance update :111-133, open-account regime :134-153, global balance >= 0 :158-161). BankFundsConserved has no surface predicate, so check/compile refuse located [PASC-EP-E008] naming it (the redeemer is Void in the source and stands in as the shape placeholder only; no account token name or policy is fabricated, A7).
- (retired form, superseded w3d3) Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is the bank flow's liveness. Review sets the posture (PAS-19).
- (retired form, superseded w3d3) Bare-accept body failed OPEN (retired form) where the source rejects every accounting violation; retired-form guard strictly weaker, acceptance set strictly contained the source-accepted spending set (PAS-19 net relation; recorded deviation, not a silence)
- (retired form, superseded w3d3) get_config_datum reference-input scan for the CONFIG token + ConfigDatum decode (source lines 12-26) unexpressible: no reference-input access or token-quantity predicate (PAS-15(6)/(8)/(12)); account_script_credential therefore unnameable [CAP:REF-INPUT] [CAP:MINT]
- (retired form, superseded w3d3) Single-bank-input/output invariant and Script(own_credential) extraction (source lines 27-35) unexpressible: no output scanning/counting form (PAS-15(6); PAS-12 forbids manual scans) [CAP:OUTPUT-SCAN] [CAP:INPUT-ENUM]
- (retired form, superseded w3d3) Lovelace differential fund_difference = bank_output_value - bank_input_value. fund_difference bank_output_value bank_input_value (source lines 63), unexpressible: no arithmetic operators (comparison covers >= and =, CU-022/CU-058, PAS-15(11)); no lovelace/value read (PAS-15(12)) [CAP:ARITH] [CAP:VALUE-SUM]
- (retired form, superseded w3d3) Account input/output filtering by credential (source lines 40-58) and cross-output AccountDatum balance/owner reads (source lines 6-10) unexpressible: only own-datum access evidenced (PAS-05) and the source ignores the bank's own datum
- (retired form, superseded w3d3) Tx-shape dispatch over 0/1/2 account inputs (source lines 71-155) unexpressible: case exists only over Context.Redeemer (PAS-06); source redeemer is Void - declaring actions would fabricate an ABI (PAS-18 concerns source constructors; none exist)
- (retired form, superseded w3d3) Account-open mint leg (name == "A", quantity == 1 under the account policy, source lines 134-153) and empty-mint checks of the other flows unexpressible (PAS-11 forbids invented mint accessors; PAS-15(9)/(12)); Context.Tx.MintsExactlyOne() deliberately NOT reused - it would also reject the source-legal mint-free deposit/withdraw/transfer flows (CU-084 recorded non-reuse)
- (retired form, superseded w3d3) Balance conservation equations balance fund_difference (source lines 106,108,131,151) and final balance >= 0 (source lines 160) unexpressible: no + or == operators (PAS-15(11)) and the operands live on other outputs' datums [CAP:ARITH] [CAP:OUTPUT-SCAN]
- (retired form, superseded w3d3) Validator parameter config_policy_id unrepresentable: no consuming form exists under spending; neither fabricated as a hex literal nor relocated to the datum (no byte-string field type, PAS-15(10)) - dropped and recorded (PAS-21(3); CU-152 precedent)
- (retired form, superseded w3d3) Source consts account_token_name = "A" and config_token_name = "CONFIG" (source lines 22-26) have no expressible use; not fabricated into checks
- (retired form, superseded w3d3) Aiken else(_) { fail } (source lines 164-166) pins spending; the single-purpose artifact carries the CU-019 purpose-pinning convention.
- (retired form, superseded w3d3) Parse gate not run by this lane (ask forbids parsers/builds); shell-4 route-register forms only, expected to parse; controller verifies per A5/A6
- (retired form, superseded w3d3) Lane uncertainties for the reviewer: License recorded exactly as the work order gives it (GPL-3.0); this W7 row is a user-ruling promotion whose corpus license record may be empty or copyleft - I did not independently verify license provenance and disclose the promotion here per the ask. Parse gate NOT run by this lane (ask forbids parsers/builds/compilers): the shell is expected to parse as route-register shell 4, controller verifies per A5/A6. Reviewer left 'queued'; senior review pending; never self-accepted. Program name CardanoCtfBank derived from the source subject (validator 'bank', bank_10_transfer) per PAS-14; no work order pinned a name. Net acceptance relation: the artifact's bare accept is strictly more permissive than the source (fail-open); PAS-19 leaves the posture to review.
- (retired form, superseded w3d3) Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-081-cardano-ctf-aiken-challenges agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.

## adabasic

- Wave 3d-3 state: FAITHFUL. 74-row dual-verdict battery at default and -O1 (approved pluc, default and -O1 agree): 23 accept/accept, 51 reject/reject, 0 disclosed. Open-world Structured BASIC (`VALIDATOR Bank SPENDING CONTEXT Ctx`) through the shared `Cardano_ir` lowering; the Wave 3a refusal of the retired v0.1.0 spelling is superseded.
- Parameter and wire: `config_policy_id` is the script PARAMETER `ConfigPolicyId AS PolicyId` (bank.ak:14), valued per instance from the --params sidecar. The spent datum (`Option<Data>`) and the redeemer (`Void`, Constr 0 []) are ignored (bank.ak:15-20), so datum-less and any-datum spends accept alike. `ConfigDatum` (Constr 0 [bank_script_credential, account_script_credential]) and `AccountDatum` (Constr 0 [balance, owner]) are exact two-field records read inline from the config reference input and the account inputs/outputs.
- Flows (bank.ak:25-161): the first reference input holding exactly one (ConfigPolicyId, "CONFIG") token is final and supplies the account credential; the spent input must be at a script credential (`Ctx.OwnScriptHash`), the only input at it, with exactly one output at it (stake parts ignored); fund_difference is bank lovelace only (other native tokens are not read); the number of account inputs selects open (0, one "A" token minted, `Ctx.MintData` under the account policy), deposit/withdraw (1) or transfer (2); three or more account inputs reject; the first account output's balance must be >= 0. Other purposes reject (bank.ak:164-166).
- Not battery-witnessed and not claimed: ConfigDatum/AccountDatum with extra trailing fields or a non-byte owner (the artifact decodes exact two-field records; the source reads only the fields it touches); a duplicated own out-ref (ledger-unreachable, first match like list.find); a redeemer other than Void.
- Fail-open audit: no battery row where the original rejects and the artifact accepts; no row where the original accepts and the artifact rejects.

## karda

- Whole policy inexpressible on the locked surface: KRD-17(b) fail-closed reject-all — bankLogic never admits; net acceptance relation strictly stronger than the source (accepts nothing the source accepts).
- Reference-input ConfigDatum fetch incl. CONFIG-token quantity==1 find and inline-datum decode (bank.ak:23-24; utils.ak:12-26) unexpressed — no reference-input/datum views (KRD-15(6)).
- Own-input lookup by OutputReference and Script(own_credential) payment-credential unwrap (bank.ak:25-27) unexpressed — no input-list view, no credential spelling (KRD-15(5); CU-083 wrap disposition).
- Exactly-one bank script input/output count checks (bank.ak:30-35) unexpressed — no ledger traversal or list counting (KRD-15(5)).
- lovelace_of value reads and fund_difference subtraction (bank.ak:37-38,63) unexpressed — no value views and no arithmetic in the sanctioned construct set.
- Account input/output filtering by account script credential and other-output inline AccountDatum reads (bank.ak:40-59) unexpressed (KRD-15(5)).
- Mint inspection — tokens(policy) filter to name/quantity pairs (bank.ak:65-66) unexpressed — mint view is pre-lock route only (KRD-15(6); CU-084 Value-traversal gap).
- Dispatch on account-input count (transfer/deposit-withdraw/open, more-than-two fail, bank.ak:71-155) unexpressed — guard-clause require only, no branching (KRD-07).
- Per-flow legs: summed balance conservation, balance+fund_difference, balance==fund_difference, minted name=="A"/quantity==1, fund_difference>=0, balance>=0 (bank.ak:106-161) unexpressed.
- Parameter config_policy_id relocated to datum field configPolicyId (KRD-19(3)) — instance/trust-model change (per-UTxO datum instead of script creation); PolicyId byte-string field type has no sanctioned constrType spelling (KRD-12/KRD-15(1)); field unread (CU-149/CU-152 precedent).
- Datum-presence deviation: a spend requires a Just datum decoding to BankDatum; the source accepted any Option<Data> and ignored it (bank.ak:16; KRD-15(3)).
- Constants account_token_name="A" and config_token_name="CONFIG" (types.ak:22,25) unrepresented — no byte-array literal spelling (KRD-12); their only consumers are unexpressed constructs (CU-021/CU-207 precedent).
- account.ak account validator and AccountRedeemer (types.ak:16-19) not translated — a different script outside this unit's source path.

Lane uncertainties for the reviewer: License GPL-3.0 is recorded verbatim as the work order gives it (W7 user-ruling promotion; caveat disclosed). I additionally confirmed the pinned source states it: bank_10_transfer/aiken.toml carries license = "GPL-3.0". Reviewer is `queued`; senior review pending — never self-accepted. Syntax route NOT run by this lane (lane law: no builds/parsers; controller verifies); the artifact carries the A6 accepted-pending-route note since the style guide's verification note (2026-09-22) records the campaign-base route rejecting locked forms — same-wave CU-083 karda does the same. BankDatumV1 follows the CU-152/CU-207 convention of a stand-in datum module resolved from the installed module set; its constrType contents are described in comments (KRD-14 convention), never declared inline. types.ak/utils.ak are cited for facts only, off-surface.

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. reference-input, count, value and mint legs are inexpressible on the locked surface, so the pre-gap form rejected every source-shaped input including the balance-preserving transfer the source accepts (value-proven: r34 battery CU-081-cardano-ctf-aiken-challenges.prefail, CLAIM-NOT-VERIFIED, default and -O1). The legs cannot be restored on the locked surface (no reference-input, value or mint views); converted to the located KARD-E2905 refusal (BankAccountsBalancePreserved[tx;datum]), no artifact ships. Battery CU-081-cardano-ctf-aiken-challenges.prefail value-proves the gap (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc) and battery CU-081-cardano-ctf-aiken-challenges.json re-verifies the refusal (CLAIM-VERIFIED). The r31 PARTIAL classification (reject-only subset) is superseded.

## cardalog

- Whole policy inexpressible; rejected-shell refused per CU-103(:90-95)/CU-110: a bare spending head would accept every spend at the bank address (CLG-17(b) drainage harm).
- Reference-input config scan + ConfigDatum inline decode (bank.ak:23-24, utils.ak:12-26) - no reference-input or output-datum relation on the surface.
- Own-input re-find by output reference and Script payment-credential expect (bank.ak:25-27) - no tx-input or address-internals relation (CU-152 recorded grep; CU-088 reading).
- find_script_outputs exactly-one bank input/output scans by script credential (bank.ak:29-35, 40-58) - no script-output relation; pre-lock tx_output/2 exposes only pkh payee + lovelace (CU-110 leg 2).
- lovelace_of reads and fund_difference subtraction (bank.ak:37-38, 63) - no value algebra; arithmetic construction beyond ground comparisons unattested (CU-110 legs 4/7).
- Mint read under the account policy and no-mint legs (bank.ak:65-66, 82, 117) - tx mint field unexposed (CU-084/CU-104/CU-108/CU-113 recorded disposition).
- Minted-token name/quantity equalities (bank.ak:141-142) - ride the unexposed mint field.
- quantity_of token-presence checks (bank.ak:84-104, 119-129, 144-148) - no value-quantity predicate (CU-050/CU-026 value census).
- Account balance equations (bank.ak:106, 131, 151, 160) - combine the gapped value algebra and the gapped other-output datum decodes.
- List-shape dispatch over 2/1/0 account inputs and the >2 fail (bank.ak:71-154) - no list-pattern/length dispatch; dispatch is transaction-shape-driven and the redeemer is Void, so no redeemer tag facts exist to carry.
- config_policy_id validator parameter has no locked construct - recorded per CLG-19.3/CU-152: no call site, no fabricated policy-id literal; datum relocation refused because the source ignores its own Option<Data> datum (bank.ak:16).
- Source constants account_token_name "A" and config_token_name "CONFIG" (types.ak:22,25) feed only gapped checks - recorded in the header, not fabricated into checks.
- Fail diagnostics (bank.ak:154, 165) are message-less ordinary failure here - presentation deviation only (CU-033 reading).
- Net acceptance relation: strictly stronger than the source - every deposit/withdrawal/transfer/account-opening context rejects; recorded in the header per CLG-17.
- Accepted-pending-route per A6: locked forms not checkable by today's pre-lock route; route not exercised in-lane (prohibited by the work order; controller verifies).

Lane uncertainties for the reviewer: License recorded verbatim as GPL-3.0 per the work order's user-ruling promotion caveat; independently grounded: the pinned checkout's LICENSE file is GNU GPL v3, so the value matches upstream, but the promotion ruling is disclosed as instructed. Posture divergence inside the unit: the pascard sibling rendered the spending shell as a fail-open accept (weaker than source) under PAS law, while cardalog law CLG-17(b) with the CU-103/CU-110 whole-policy precedent directs reject-all (strictly stronger); both disclosed in the artifact header for controller reconciliation. The check route was NOT exercised in-lane (work order prohibits running the compiler); A6 accepted-pending-route applies and the controller verifies. Sibling-language artifacts appeared in the unit directory from concurrent lanes during this session; this lane wrote only the .clog.

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cabol #3: - Config reference-input selection diverges: source selects by token presence, quantity 1 of (config policy, "CONFIG") (utils.ak:20); the probe selects the FIRST reference input at the config script address — identical only while the config UTxO is the sole reference input at that address.
- cabol #8: - Net acceptance relation (CBL-28): weaker than the source on the disclosed fail-open legs; one strengthening direction (config first-match can reject where the source accepts, multiple reference inputs at the config address); the placeholder-unresolved deployment corner rejects everything; no signature, deadline, or amount policy added or dropped (source checks none — A2).
- pascard #2: - get_config_datum reference-input scan for the CONFIG token + ConfigDatum decode (utils.ak:12-26) unexpressible: no reference-input access or token-quantity predicate (PAS-15(6)/(8)/(12)); account_script_credential therefore unnameable
- adabasic #1: - Entire bank accounting policy inexpressible on the locked adabasic surface (no reference-input, input/output, value/mint, other-output-datum, or arithmetic constructs; ABA-08/ABA-13/ABA-20) - artifact is the spending shell plus one fail-closed REJECT; net relation strictly stronger (accepts nothing).
- adabasic #2: - Validator parameter config_policy_id dropped, not datum-relocated: its only consumer is the inexpressible reference-input lookup; a datum field would be dead payload (ABA-24(3); CU-152 precedent).
- adabasic #3: - No USES module / datum DIM: the source ignores its own datum (bank.ak:16) and ConfigDatum/AccountDatum sit on a reference input and other outputs this surface cannot reach - no stand-in datum module fabricated (ABA-03).
- karda #2: - Reference-input ConfigDatum fetch incl. CONFIG-token quantity==1 find and inline-datum decode (bank.ak:23-24; utils.ak:12-26) unexpressed — no reference-input/datum views (KRD-15(6)).
- cardalog #2: - Reference-input config scan + ConfigDatum inline decode (bank.ak:23-24, utils.ak:12-26) - no reference-input or output-datum relation on the surface.

Per-language terminal state of the class in this unit (ship-or-record,
WO-R4C-RI; the class = presence/count/fold over the reference-input set):

- cabol — census form LANDED this wave: presence/count
  `count-tx-reference-inputs` / `count-tx-reference-inputs-at-script`
  join the existing fold (`sum-reference-input-value-of-asset`), reads
  (`read-reference-input-datum-field-{int,bytes,data}`) and the
  token-keyed `SELECT ... REFERENCE-INPUT ... CONTAINING ASSET`
  selection (CBL-44 proposal; value-level tests in
  test/test_call_cps.ml). This artifact keeps its recorded posture and
  its bytes; the reference-input census legs of the bullets above are
  surface-expressible as of this landing, and every other named
  co-blocker stands as recorded.
- karda — census form LANDED this wave: the `reference_inputs`
  checked-view domain (KRD-31 proposal) —
  ``tx[`reference_inputs;`count_at(party)]``,
  ``tx[`reference_inputs;`lovelace_at(party)]``,
  ``tx[`reference_inputs;`asset_at(party;cs;tn)]``, and the party-less
  fold ``tx[`reference_inputs;`asset(cs;tn)]`` (read, never spent).
  Reference-input DATUM reads stay recorded (the datum views are
  outputs-only; unblocking: the datum-view extension over the
  reference side). This artifact keeps its recorded posture and its
  bytes; other named co-blockers stand as recorded.
- pascard — RECORDED: the missing form is a `Context.Tx.`
  reference-inputs guard on the PAS-24 value-predicate idiom (e.g.
  `ReferencesScriptAtLeast(cred, n)`); the teaching fixture hard-codes
  the reference-input side empty (field 1 of
  `Sc_fixture.data_txinfo_stub`, src/kernel/sc_fixture.ml) and the
  shared kernel builder is outside a lane's ACL, so the form cannot be
  value-verified this wave. Unblocking: the fixture parameter
  (substrate item) plus the predicate-family extension.
- adabasic — RECORDED: ABA-08 pins context access to
  `Ctx.Signers`/`Ctx.ValidityStart`; the missing form is an ABA-25-family
  REQUIRE predicate over reference inputs (e.g.
  `REFERENCE_INPUTS_AT_SCRIPT_AT_LEAST(cred, n)`); the same shared
  Sc_fixture unblocking as pascard applies.
- cardalog — RECORDED: the missing form is the reference-input relation
  family on the XR/ML reserved-relation idiom
  (`tx_reference_input(script_hash::out)` semidet +
  `reference_input_count(integer::out)` det) with the
  `?reference_inputs` analyze-fixture threading — a carrier design at
  the ML/XL relation-lane scale. Unblocking: a future relation-family
  lane.
