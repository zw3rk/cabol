# LIMITATIONS — CU-092-mesh-gift-card

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- redeem spending validator (oneshot.ak 10-23) is the dropped alternative under the LD-C3 one-purpose boundary; spending invocations reject at the boundary decode; its leg (-1 burn + name match over the mint restricted to the passed policy, 13-17) is recorded in the banner, not rendered, so the full redeem flow (spend + burn in one tx) cannot complete through this artifact alone
- token_name validator parameter relocated to WS-CARD-NAME PIC X(32) VALUE SPACES disclosed placeholder (CBL-30(3)); variable-length ByteArray has no PIC on the locked surface (CBL-25); exact-bytes deployment required; unresolved placeholder makes every arm reject (fail-closed) — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — CARD-NAME as a declared leading Data binder with the token name applied from the sidecar, unbounded; the X(32) width pin is an artifact-level deviation that stands; the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- utxo_ref validator parameter resolves in the SELECT ... UTXO-REFERENCE literal, which carries the TO_BE_FILLED_BY_COMPILER placeholder — placeholder-in-literal spelling unattested verbatim in prior artifacts, disclosed as CBL-30(3) analogue and flagged for review — R4-P2 (2026-10-13): the placeholder rides inside the SELECT ... UTXO-REFERENCE literal, not a declared USAGE DATA name — CBL-41 binds declared leading binders consumed as operands and has no substitution spelling for literal slots; named residual: placeholder-in-literal shape does not parameterize (a parameter-operand form of the probe would be a new surface, not this wave's); the accepted artifact stands as history (goal §0.7).
- Aiken test module (oneshot.ak 52-164, mocktail harness, six tests) is not translated: test harness, not on-chain policy
- INSPECT TALLYING FOR MINT-AUTH-UTXO one-shot census is the FC04/CU-201 locked-surface idiom; DEPLOYMENT.md GAP-H8 records a TxInInfo/TxOutRef tally mismatch on the pre-locked route (locked-surface idiom taken as attested by CU-201:137-141)
- name+amount conjunction (41, 43) spelled as single-name census plus value-of-mint-asset over the parameterized name — exact for the source's destructured single entry; minting under other policies unconstrained in both source (assets.tokens filter) and artifact

Lane uncertainties for the reviewer: Three items flagged for the controller/reviewer. (1) The UTXO-REFERENCE placeholder literal "TO_BE_FILLED_BY_COMPILER" is the CBL-30(3) analogue in a literal position — no prior artifact places a placeholder inside SELECT ... UTXO-REFERENCE; if the compiler parses the literal at compile time it will reject until deployment fills it (fail-closed, disclosed). (2) WS-CARD-NAME PIC X(32): token names are variable-length bytes with no variable-length PIC (CBL-25); deployment must fill exact bytes, and a shorter name space-padded may mismatch the probe comparison (CU-201:126 padding note) — unresolved placeholder reads 0 and rejects all arms. (3) I could not run the parser/compiler (ask forbids it; controller verifies) — all conformance checks were static (columns, tokens, arity, attested-spelling survey).


## pascard

- redeem spending validator (oneshot.ak:10-23) unmapped entirely — a second purpose would be a second program (PAS-01, CU-050 precedent); its mint-field burn check is below the surface regardless (PAS-11, PAS-15(12)) — the source's redemption-burn coupling is not represented
- asset_name == token_name pin (oneshot.ak:17,41,43) dropped — no ByteArray/AssetName field type and no mint-name accessor on this surface (PAS-11 forbids invented MintsToken-style helpers) — Mint leg strictly weaker by this conjunct
- utxo_ref validator parameter instantiated as the disclosed all-zero 64-hex tx id with index 0 inside AuthoritySpent (PAS-21(3), CU-019 zero-const precedent) — parameterization lost; a deployment must substitute the real reference; the placeholder fails closed until then
- Burn branch is a dead-branch bare accept — source demands amount == -1 plus the name pin (oneshot.ak:43); no negative-quantity form exists and MintsExactlyOne would twist the branch (demand a mint on a burn; CU-052 wording) — recorded fail-open, strictly weaker than source on Burn
- policy_id parameter mapped to MintsExactlyOne's own-policy projection (residual_sc_fragment.mli:140-152) — coincides with every deployed instantiation; a degenerate source instantiation with mismatched policy_id is unrepresentable
- mocktail test suite (oneshot.ak:52-164) not translated — off-chain scaffolding, not on-chain policy
- net acceptance relation (stated in header per PAS-19): Mint strictly weaker minus the token-name pin; Burn strictly weaker (accept-all vs exact -1 named burn); redeem unmapped

Lane uncertainties for the reviewer: Parse gate not run: the ask forbids running parsers/builds; surface conformance rests on byte-level form copying from recorded precedents (CU-052 shell-2 minting case dispatch, CU-201 AuthoritySpent/MintsExactlyOne under minting, PAS-17(2)/PAS-06 punctuation) — the controller's parse gate is the actual check. MintsExactlyOne semantics are grounded in residual_sc_fragment.mli:131-160 and CU-201's accepted mapping, not by executing the route. The 64-zero placeholder tx id should satisfy the route's 64-hex authority decoder (CU-201's header records that decoder requirement) but decoding was not exercised. The mint-over-spend subject choice is disclosed per PAS-20 for controller reconciliation; no sibling-language CU-092 artifact exists yet.

## adabasic

- Minting purpose boundary: gift_card (oneshot.ak:30-50) is unwritable (only SPENDING CONTEXT sanctioned, ABA-20); its policy lives in the artifact comment block, not as a validator
- Minted-value inspection (tx.mint, assets.tokens(policy_id), dict.to_pairs exactly-one-pair expect, oneshot.ak:13-16/33-36) inexpressible — the core leg of both validators is untranslated
- Token-name ByteArray literal spelling and equality inexpressible (ABA-20 constants/literals open decision), so the asset_name == token_name legs are untranslatable
- Mint-amount comparisons (== 1 / == -1) have no reachable operand without mint access; untranslatable
- One-shot UTxO guard (list.find over inputs, output_reference == utxo_ref, oneshot.ak:39-40) inexpressible: no transaction-input access (ABA-08), no iteration (ABA-13), no output-reference type/equality spelling
- Validator parameters token_name/policy_id (redeem) and token_name/utxo_ref (gift_card) have no locked construct (no PARAMETER); deliberately NOT datum-relocated — source datum is an ignored Option<Data> with no schema, and a datum naming its own authorization policy would change the trust model (ABA-24(3), CU-020 precedent)
- In-file redeemer type 'pub type Action { Mint, Burn }' (oneshot.ak:25-28) not declarable (in-file type declarations pre-lock only, ABA-20); recorded in comments, moot under the unwritable mint endpoint
- Six mocktail tests and builders (oneshot.ak:52-164) are off-chain test scaffolding, not translated; no test framework exists on this surface
- Net acceptance relation: artifact is strictly stronger than the source — it accepts nothing, while the source accepts redeem spends burning exactly one card (:13-17) and gift_card mints/burns satisfying the owed arms (:33-44)
- Not run per lane law: no parse/build/compile check (dune exec adabasic -- parse) — the controller owns verification; artifact uses only fixture/authority-sanctioned forms (CONTRACT/TARGET/VALIDATOR/SPENDING CONTEXT/REJECT/END) and self-checks for foreign syntax and tabs passed via grep

Lane uncertainties for the reviewer: Two judgment calls for the reviewer: (1) gift_card is recorded comment-only rather than as a CU-201-style fail-closed record VALIDATOR, because a genuine spending validator (redeem) carries the artifact and every accepted adabasic sibling has exactly one VALIDATOR block (grep across all 71 artifacts found none with two); the reviewer may prefer the named-record form. (2) purpose header 'spending/minting' follows the CU-020/CU-061 dual convention in source file order; if the controller wants a single purpose, the written boundary is redeem's spend. Aiken own-policy passing (gift_card's policy_id argument, oneshot.ak:31) and assets.tokens semantics are stated per the source imports at :3-4.

## karda

- Minting endpoint gift_card (oneshot.ak:30-50) has no locked statement (KRD-15(2): no minting combinator); obligations kept as contract comments, no minting entry exported (CU-084/CU-201/CU-050 disposition) — artifact coverage is spending-only.
- Spending body fail-closed (KRD-17(b), bare 0b): the burn-only condition over the mint field (oneshot.ak:12-17) is inexpressible (mint view KRD-15(6), value traversal KRD-15(5)); net acceptance relation: strictly stronger — rejects every spend, accepts nothing the source accepts.
- In-policy Mint/Burn redeemer dispatch (oneshot.ak:25-28,37-44) has no locked form (KRD-15(4)); kept as contract.
- One-shot leg expect Some(_input) = list.find(inputs, output_reference == utxo_ref) (oneshot.ak:39-40) needs input traversal, per-input output-reference access, and an OutputReference parameter literal — all unsanctioned (KRD-15(5), KRD-12/KRD-19(3)); kept as contract.
- Datum axis: source _d: Option<Data> is ignored (Some-of-anything or None accepted); locked combinator requires Just RedeemDatum — strictly stronger, subsumed by the fail-closed posture.
- Validator parameters token_name/policy_id relocate into RedeemDatum's constrType record (KRD-19(3)) — instance/trust-model change; the source's parameter-fixed redeem script address does not survive.
- Byte-array literals/equality have no frozen locked spelling (KRD-12); RedeemDatum's byte-array field types are module-record-owned, unattested on the locked contract.
- Mocktail property tests (oneshot.ak:52-164) are host-side test code, not translated (CU-041 sibling disposition).
- Syntax route not run (ask forbids builds/parsers/compilers); per style-guide verification note the route at base commit rejects locked forms — accepted-pending-route (A6), controller verifies at the integration gate.

Lane uncertainties for the reviewer: gift_card's policy_id: PolicyId (oneshot.ak:31) is read as the endpoint's own policy hash per standard Aiken mint-validator convention; the source text itself does not state this (its tests pass mock_policy_id(0)). RedeemDatumV1's byte-array field types are unattested on the locked contract (only PubKeyHash/POSIXTime attested); module-record ownership follows the adjudicated CU-011/CU-019/CU-144 convention and needs reviewer confirmation. Parameter relocation into the datum is the KRD-19(3) default, disclosed. No syntax route was run: the ask forbids builds/parsers/compilers, and the style guide's verification note records that the route at the campaign base commit rejects locked forms anyway — accepted-pending-route (A6); the controller verifies at the integration gate. The unit directory's pre-existing .clog/.pascard files are sibling lanes' artifacts, untouched.

## cardalog

- Mint validator gift_card (oneshot.ak:30-50) untranslated: no minting-purpose head constructor on the locked surface; fail-closed where the source conditionally accepts — net relation strictly stronger on mint purposes (CLG-17(b)).
- Action redeemer tags Mint=Constr 0/Burn=Constr 1 (oneshot.ak:25-28) recorded in header only; no tag facts instantiated (CU-050 unmapped-validator pattern).
- One-shot guard 'an input consumes utxo_ref' (oneshot.ak:39-40) unexpressible: no tx inputs or OutputReference-equality relation on the locked surface (CLG-15).
- Mint amount/name checks amount==1, amount==-1, asset_name==token_name (oneshot.ak:17,41,43) unexpressible: no tx mint-field or assets.tokens relation (CLG-15).
- Exactly-one-pair expect over the policy's token map (oneshot.ak:13-16,33-36) unexpressible (same missing relations).
- Spend leg net acceptance weaker than source: the exported entry accepts any spending-purpose context over any datum with none of the source's paired-burn guarantee (net-relation sentence in header, CLG-17).
- Source parameters token_name/policy_id/utxo_ref neither relocated into a datum schema (source datum is an ignored Option<Data>; relocation would change the datum ABI) nor instantiated as deployment facts (their only call sites are unexpressible checks; no hex fabricated, CLG-19(3)).
- Mocktail test block oneshot.ak:52-164 not translated — host test scaffolding, not on-chain policy.
- Accepted-pending-route (A6): no check/compile run from this lane per the ask; locked forms fail today's route per HARNESS.md baseline 2026-09-22 (exit 1, CLOG-LC2-E-PARSE).

Lane uncertainties for the reviewer: Entry choice: the unit's title contract is arguably the gift_card mint validator, but accepted family precedent (CU-005/CU-084/CU-050) exports the spending endpoint when a spend validator exists, since only spending_script is a locked head form; CU-201's _ScriptInfo all-purposes widening was rejected here because it would accept minting contexts with no one-shot guard. The locked relation inventory is grounded in the fixture, the Phase 8 authority, and accepted siblings' recorded sweeps — cardano_plutus_v3 is not yet a resolvable product at the base commit, so absence of a mint/inputs relation is evidence-based, not compiler-verified. No check or compile was run from this lane per the ask (the controller verifies); route status is accepted-pending-route (A6). Controller reconciles the subject choice across the unit's sibling languages (CLG-18).
