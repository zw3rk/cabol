# LIMITATIONS — CU-169-marlowe-example-zero-coupon-bond

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Lender-deposit arm rejects fail-closed after its expressible prefix: the 50 ADA role-payout pin (output at the role-payout validator with datum rolesCurrency/BorrowerRoleToken, Run.hs:779-780) has no probe (CBL-28(b)).
- Lender-deposit arm: continuation state tag is unreadable (no output-datum tag probe; the CU-142 gap) - second keyed fail-closed leg.
- Borrower-deposit arm rejects fail-closed after its prefix: the 53 ADA repayment payout pin (same gap class); without it the source's repay leg would be unverifiable (borrower could reclaim and leave the lender unpaid).
- Marlowe input lists collapse to one redeemer per transaction; every source-accepted multi-input tx includes a deposit and lands in a keyed-reject arm (disclosed; net acceptance relation unaffected).
- Conservation/close-census probes read lovelace and own-script outputs only (CU-040 ADA-only gap class; instance-blind output probes - recorded narrowing, single-output census).
- WS-ROLE-CURRENCY (MarloweParams{rolesCurrency}) and WS-OWN-HASH are CBL-30(3) deployment placeholders; as shipped the deposit arms reject fail-closed and the close arms stay decision-exact. — R4-P2 (2026-10-13): WS-ROLE-CURRENCY (the roles currency) is external configuration — the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS; WS-OWN-HASH — this placeholder is the script's OWN identity (hash/policy id) — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- accounts/choices/boundValues are pinned by value legs instead of carried in the datum (statically empty per giveMoney and the golden trace); State.minTime is carried.
- LIMITATIONS.md not written by this lane (lane law: exactly one artifact file); gap content is banner-recorded and handed to the controller here.

Lane uncertainties for the reviewer: The compiled marlowe-semantics validator is a precompiled blob in the pinned snapshot (Scripts.hs:9-10), so role authorization and payout delivery are rendered from the pinned repo's own CLI role-extraction/payout code (Run.hs:1070-1076, 1092, 779-780) plus the reference semantics module, not from validator source; a reviewer may weigh that basis differently. The ambiguity-span equivalence (both fences reject where Marlowe errors TEAmbiguousTimeIntervalError) rests on the effective-endpoint identity with Marlowe's inclusive TimeInterval (Types.hs:151-152). Parse was NOT run (lane law L-4; controller verifies): locked-surface forms (USAGE DATA TAG, EVALUATE MATCHING, POSIX-TIME-RANGE) are expected to be rejected by the pre-lock route per A6, so the cell should land accepted-pending-route with the reproduced diagnostic.

## pascard

- Role-token authorization (one token under rolesCurrency per role-party input, Transaction.hs:167-175) has no surface carrier — substituted by datum-key SignedBy; neither subsumes the other
- Both timeout fences are upper-bound requirements (interval end strictly before timeout, Semantics.hs:620-630); no upper-bound Validity predicate evidenced — dropped, arms fail-open in time; timeout_continuation close consequences unenforceable
- Deposit match and pay transfer are exact and balance-capped (Semantics.hs:684-697,600-612); ValuePaidToAtLeast is a recorded widening per PAS-12, never a silent tighten
- add(50000000, 3000000) folded to repaymentDue literal 53000000 — no arithmetic operators (PAS-15(11)); interestAmount carried unread for datum fidelity
- Ada token pin (currency_symbol "", token_name "") has no token-identity carrier; role names have no field type (evidenced types PaymentKeyHash/Integer only, PAS-15(10) context)
- Marlowe state machinery (datum-carried contract/state hash, accounts, role-payout outputs, merkleization) untranslated — artifact datum is a campaign stand-in ABI, not the Marlowe datum
- Continuation advance (outer When -> repayment When) unenforceable: no datum-carried contract/state hash on this surface (umbrella 'Marlowe state machinery' clause), so both redeemer arms are independently reachable — the artifact accepts a BorrowerRepay spend with no preceding LenderDeposit, which the source rejects (no matching case at the outer When); strictly weaker on this axis
- Role-token Mint operation (yaml:19-25) unmapped — a second program is not spellable (CU-092 precedent); driver/withdraw/balance ops are off-chain scenario machinery
- POSIX millisecond deadlines kept as Integer fields (no PosixTime, PAS-15(10))
- Net acceptance relation (PAS-19): neither weaker nor stronger — strictly weaker in time and in arm sequencing (BorrowerRepay reachable without a preceding LenderDeposit), incommensurable on authorization and settlement
- Parse gate not run (ask forbids parsers/builds/compilers) — controller verifies per A5/A6; only static conformance checks run in this lane

Lane uncertainties for the reviewer: Auth judgment: SignedBy on relocated datum keys substitutes role-token presentation (incommensurable, disclosed); a reviewer could prefer dropping SignedBy (strictly weaker) since the source has no key material — PAS-21(3) datum default chosen over the 56-zero-const alternative (relocation buys enforceable legs; consts would bind a phantom key). No time guard rendered: both Marlowe When fences are upper-bound requirements (Semantics.hs:620-630, grounded this session) and no upper-bound Validity predicate is evidenced — StartsAtOrAfter/StartsAfter would invert the fence; PAS-16 pins no helper here (CU-139 notLapsed precedent). Sibling-file grounding (Semantics.hs, Transaction.hs) is in-session, outside the row-pinned hash. Parse gate NOT run (ask forbids parsers/builds/compilers) — route-register shell 2 expected to parse; controller verifies per A5/A6. Reviewer token left queued per PAS-21(1).

## adabasic

- Role-token party authorization (LenderRoleToken/BorrowerRoleToken): no locked-surface role construct; nearest leg, signer membership (ABA-15), not rendered - both arms reject unconditionally.
- Exact-deposit verification (account/party/token/amount match, Semantics.hs:684-694): inexpressible - no transaction input/value access (ABA-08, ABA-20).
- Payment legs (Pay 50/53 ADA from account to role party -> role-payout effect, Semantics.hs:599-616): inexpressible - no output/value/payout predicates (ABA-20).
- Continuation advance (outer When -> repayment When; merkleized continuation): inexpressible - no output-datum/continuation enforcement (ABA-20).
- Timeout windows (strict Ctx.ValidityStart < 1929587625000 / 1961123625000 per Semantics.hs:620-630): expressible as comparisons but unrendered - dead gates before unconditional REJECTs; documented in the artifact header.
- No USES/DIM: the Marlowe state datum (accounts, bound values, choices, minTime + merkleized continuation) has no stand-in record shape; policy constants (50/53 ADA, both timeouts) stay documented source literals, not relocated datum fields (ABA-24(3) not triggered).
- Boundary gaps: role-token mint (YAML :19-25) is the one true minting-purpose gap with no locked spelling (ABA-20); role-payout withdrawals (YAML :140,:198) run on a separate role-payout spending validator script (role token required in valueSpent; withdrawn by spending the payout UTxO, Run.hs withdrawFunds) whose legs are inexpressible (ABA-08/ABA-20: no value access, no pair-datum schema); artifact is spending-only.
- Redeemer stand-in naming: source inputs are IDeposit records; CASE labels Lend/Repay are disclosed PascalCase stand-ins; CASE ELSE covers all other input classes incl. timeout-close refunds (Semantics.hs:594-598).
- Net acceptance relation: artifact strictly stronger than source - accepts nothing; source accepts the lend class (lender role deposits 50 ADA strictly before t1), the repay class (borrower role deposits 53 ADA strictly before t2), and timeout-close refunds.
- Off-chain lifecycle in the YAML (wallet creation, mint, prepare/autorun, withdrawals, balance checks, :3-214): driver/test content with no on-chain counterpart - untranslated.

Lane uncertainties for the reviewer: Posture is the main judgment call: both arms fail closed (ABA-22 rung b) because signer/timeout gates alone would authorize unverified state transitions (deposit, pay, and continuation all unenforceable); CU-017/CU-142 and CU-212's accept arm support this, but a reviewer could argue rung-a gates-only accepts. The strict-< timeout reading is grounded in the pinned V1 semantics (timeout <= startTime expires the When, Semantics.hs:620-630) but is documented, not rendered. Header purpose leads with the corpus row's literal value "Marlowe contract" plus built-as-spending disclosure (CU-167/CU-142 pattern); reviewer may prefer bare "spending". CASE labels Lend/Repay are disclosed stand-ins for IDeposit input classes. Parse gate not run by this lane (L-4); expected pre-lock route rejection at TARGET (ABAS-E2101, accepted-pending-route path as in the W5 cells).

## karda

- No input/redeemer dispatch on the locked surface (KRD-15(4)): the three-way arm semantics collapse to one redeemer-blind body.
- Only the effective lower-bound validity view exists (KRD-15(5),(6)): the deposit arms' upper-bound fences (pinned Semantics.hs:623) have no spelling.
- Role-token presence authorization reads tx value/mint (pinned Safety/Transaction.hs:167-171, 241-247): unexpressible, recorded.
- A minting combinator is sanctioned (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired): the scenario's role-token mint (yaml:19-25) still has no carrier (recorded gap stands) — re-derivation against the landed boundary is open, not pursued in this lane.
- MarloweData field types (CurrencySymbol, State, Contract AST) have no attested locked spellings: product datum library implementation contract, gaps recorded.
- Validator parameter rolesCurrency (pinned Semantics.hs:430) has no locked construct: recorded gap, not relocated, not left unresolved (KRD-19(3)); already datum-carried in the source. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Off-chain CLI operations (wallets, mint, Prepare/AutoRun, Withdraw, CheckBalance) are host machinery with no on-chain representation here.
- Posture KRD-17(b) fail-closed: body is `0b`; net acceptance relation strictly stronger — the artifact rejects every transaction, accepting nothing the source accepts and nothing it rejects.
- Syntax route check not run (ask forbids parsers/compilers; base route rejects the locked surface per the style guide's A6 note) - controller verifies at the wave gate.

Lane uncertainties for the reviewer: Fail-closed follows the CU-135/CU-138/CU-145 precedent: no expressible leg is sound redeemer-blind (every fence is arm-specific and the deposit fences are upper-bound, KRD-15(5),(6)); a reviewer accepting an upper-bound view or a partial body would change the posture. The syntax route check was NOT run: the ask forbids parsers/compilers, and the style guide's verification note records the campaign base route rejects the locked surface anyway (A6 accepted-pending-route; re-verification belongs to the wave integration gate). Lane id w6-cu-169-karda follows the W2/W4 prefix convention attested under KRD-19(2). No sibling CU-169 language artifacts exist yet, so cross-language consistency is left for controller reconciliation.

## cardalog

- Both legs fail-closed: carriers have no defining clauses, so no context yields a solution; net acceptance relation is stronger than the source (rejects contexts the source accepts) - sentence recorded per CLG-17.
- Four gapped checks recorded, none silenced (CLG-15): role-token custody authorization, deposit value custody (input/own-output value reads), role-payout payment (tx_output/2 is pkh-keyed; declined-partial), continuation relock (no own-output relation).
- Timeout-close path has no accepting clause: the yaml pins no close redeemer form and custody release has no attested relation.
- tx_signer/2 and traversal_bound/2 omitted with LD-D2 justification: source defines no signature requirement (roles, not key hashes); adding signers would be a trust-model invention.
- Datum module zcb_state_v1 is a lane-declared stand-in (schema products unresolvable at base commit, A6); tx_redeemer_constr/1 dispatch is pre-lock, pending-route.

Lane uncertainties for the reviewer: Parse gate NOT run: the ask forbids builds/parsers/compilers; the artifact is declared accepted-pending-route per A6 for controller verification. The Marlowe protocol's applicability edge (lower vs upper validity bound checked against a timeout) is not pinned by the test yaml, which fixes only timeout constants and prepare offsets; fences use the attested lower-bound view with the one-tick class disclosed in the header, not silently resolved. LIMITATIONS.md/SOURCE.md/VERIFICATION.md are per-unit files; the one-artifact lane law bars this lane from writing them, so the complete per-language gap record (A2/A10 material) is embedded in the artifact header for controller assembly. No sibling CU-169 artifacts exist yet (first lane on this unit), so cross-language reconciliation is pending.
